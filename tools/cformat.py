#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""固定 C formatter；默认只检查，安装与写回必须显式启用。"""

from __future__ import annotations

import argparse
import hashlib
import io
import os
from pathlib import Path
import platform
import re
import subprocess
import sys
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = "23.1.5"
# PyPI clang-format 23.1.5 的不可变 wheel URL 和发布摘要；不使用浮动版本。
ARTIFACTS = {
    "win32": (
        "https://files.pythonhosted.org/packages/7b/67/b91fb3483ca5cdb468fa5e72d836736de5ec29154cc3f58718de6192bc12/clang_format-23.1.5-py2.py3-none-win_amd64.whl",
        "18a4a1a698dd52ed4e288c97d99e93910f8f9d0128b266f65021ecf39c85d034",
    ),
    "linux": (
        "https://files.pythonhosted.org/packages/0e/cc/06adcfb7dfaea4d2c1929202021d4afcdc26915dc75fc0c72d63855da553/clang_format-23.1.5-py2.py3-none-manylinux_2_27_x86_64.manylinux_2_28_x86_64.whl",
        "d97ce49911ba8c89ef3f3c0735a9c7818e4780ab4812c67d1c5fcd829d16ae52",
    ),
}
SOURCE_DIRS = ("src", "tests", "examples", "tools", "ci")
SKIPPED_DIRS = {".git", ".nim_runtime", ".qoder", "build", "nimcache",
                "nimblecache", "__pycache__"}
EMIT_MARKER = re.compile(r"\{\.\s*emit\s*:")
EMIT_BLOCK = re.compile(
    r'(?m)^[ \t]*\{\.emit:\s*"""\n(?P<body>[\s\S]*?)^[ \t]*"""\.\}'
)


def binary_path(root: Path = ROOT) -> Path:
    """工具只安装到仓库忽略目录，不修改全局 PATH。"""
    name = "clang-format.exe" if sys.platform == "win32" else "clang-format"
    return root / ".nim_runtime" / "clang-format" / VERSION / name


def verify_version(executable: Path) -> None:
    """每次运行都核对完整版本，不能用系统中的其他版本替代。"""
    if not executable.is_file():
        raise ValueError("Pinned clang-format is missing; run python tools/cformat.py --install")
    completed = subprocess.run([str(executable), "--version"], capture_output=True,
                               check=True, timeout=30)
    reported = completed.stdout.decode("utf-8").strip()
    match = re.fullmatch(r"clang-format version (\d+\.\d+\.\d+)(?:\s.*)?", reported)
    if match is None or match.group(1) != VERSION:
        raise ValueError(f"Expected clang-format {VERSION}, got {reported!r}")


def checked_payload(data: bytes, expected: str) -> bytes:
    """先校验完整摘要，再允许读取或执行归档中的程序。"""
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError("clang-format wheel SHA256 mismatch; refusing installation")
    return data


def install(root: Path = ROOT) -> Path:
    """显式下载并提取已固定的单个二进制，不执行 wheel 安装脚本。"""
    if sys.platform not in ARTIFACTS or platform.machine().lower() not in {"amd64", "x86_64"}:
        raise ValueError("Pinned installer supports Windows/Linux x86_64 only; use --clang-format for another verified build")
    url, expected = ARTIFACTS[sys.platform]
    target = binary_path(root)
    cache = target.parent / "downloads" / url.rsplit("/", 1)[-1]
    if cache.is_file():
        data = checked_payload(cache.read_bytes(), expected)
    else:
        with urllib.request.urlopen(url, timeout=60) as response:
            data = response.read(32 * 1024 * 1024 + 1)
        if len(data) > 32 * 1024 * 1024:
            raise ValueError("clang-format wheel exceeds the download limit")
        checked_payload(data, expected)
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.write_bytes(data)
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        binaries = [entry for entry in archive.infolist()
                    if not entry.is_dir() and Path(entry.filename).name == target.name]
        if len(binaries) != 1 or binaries[0].file_size > 64 * 1024 * 1024:
            raise ValueError("Pinned wheel must contain one bounded clang-format binary")
        # 只写入固定目标路径，不使用 extractall 或归档提供的相对路径。
        executable = archive.read(binaries[0])
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(target.name + ".installing")
    temporary.write_bytes(executable)
    if sys.platform != "win32":
        temporary.chmod(0o755)
    temporary.replace(target)
    verify_version(target)
    print(f"Installed clang-format {VERSION}: {target}")
    print(f"Verified wheel SHA256: {expected}")
    return target


def emit_spans(source: str, label: str) -> list[tuple[int, int]]:
    """只支持独立三引号 C 字面量；其他 emit 形式必须明确失败，不能漏检。"""
    matches = list(EMIT_BLOCK.finditer(source))
    if len(matches) != len(EMIT_MARKER.findall(source)):
        raise ValueError(f"Unsupported emit form in {label}; use a standalone triple-quoted C block")
    return [match.span("body") for match in matches]


def sources(root: Path) -> list[Path]:
    """发现手写 C/header 与 Nim 源码；排除工具链、生成目录和符号链接。"""
    found = []
    for directory in SOURCE_DIRS:
        for current, folders, files in os.walk(root / directory, followlinks=False):
            folders[:] = [name for name in folders if name not in SKIPPED_DIRS
                          and not (Path(current) / name).is_symlink()]
            for name in files:
                path = Path(current) / name
                if path.suffix in {".c", ".h", ".nim"} and not path.is_symlink():
                    found.append(path)
    return sorted(found)


def formatted(executable: Path, config: Path, path: Path, content: str) -> str:
    """通过 stdin/stdout 格式化；调用时从不传入 -i。"""
    command = [str(executable), "--style=file:" + str(config),
               "--assume-filename=" + str(path.with_suffix(".c"))]
    completed = subprocess.run(command, input=content.encode("utf-8"),
                               capture_output=True, timeout=60)
    if completed.returncode:
        raise ValueError(completed.stderr.decode("utf-8", errors="replace"))
    return completed.stdout.decode("utf-8")


def check(root: Path, executable: Path, write: bool = False) -> tuple[int, list[str]]:
    """先计算全部差异；只检查模式不写源码，显式写回也不接受部分解析成功。"""
    root = root.resolve()
    executable = executable.resolve()
    config = root / ".clang-format"
    if not config.is_file():
        raise ValueError("Repository .clang-format is missing")
    verify_version(executable)
    updates = []
    count = 0
    for path in sources(root):
        original = path.read_bytes().decode("utf-8")
        label = path.relative_to(root).as_posix()
        if path.suffix in {".c", ".h"}:
            spans = [(0, len(original))]
        else:
            spans = emit_spans(original, label)
        replacements = []
        for start, end in spans:
            count += 1
            output = formatted(executable, config, path, original[start:end])
            replacements.append((start, end, output))
        updated = original
        for start, end, output in reversed(replacements):
            updated = updated[:start] + output + updated[end:]
        if updated != original:
            updates.append((path, updated))
    if count == 0:
        raise ValueError("No C files or literal emit blocks found; refusing an empty pass")
    if write:
        for path, updated in updates:
            path.write_bytes(updated.encode("utf-8"))
    return count, [path.relative_to(root).as_posix() for path, _ in updates]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    operation = parser.add_mutually_exclusive_group()
    operation.add_argument("--install", action="store_true")
    operation.add_argument("--write", action="store_true")
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--clang-format", type=Path)
    args = parser.parse_args(argv)
    try:
        if args.install:
            install(args.root)
            return 0
        count, changed = check(args.root, args.clang_format or binary_path(args.root), args.write)
        for path in changed:
            print(("Formatted: " if args.write else "Unformatted: ") + path)
        print(f"Checked {count} C files/emit blocks with clang-format {VERSION}.")
        if changed and not args.write:
            print("Run nimble formatC to apply the pinned style.", file=sys.stderr)
            return 1
        return 0
    except (OSError, ValueError, subprocess.SubprocessError, zipfile.BadZipFile) as error:
        print(f"C format check failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
