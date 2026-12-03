# SPDX-License-Identifier: Apache-2.0

"""对照已绑定的八个 GenAI C 头文件；不覆盖新增 TTS，也不替代 ABI 探针。"""

import argparse
from pathlib import Path
import re


HEADERS = (
    "chat_history", "generation_config", "json_container", "llm_pipeline",
    "perf_metrics", "vlm_pipeline", "whisper_generation_config",
    "whisper_pipeline",
)
ROOT = Path(__file__).resolve().parents[1]


def require(condition, detail):
    """校验不可被 Python -O 关闭，避免错误声明被报告为通过。"""
    if not condition:
        raise ValueError(detail)


def without_comments(text):
    """仅处理本版头文件使用的块注释和行注释。"""
    return re.sub(r"/\*.*?\*/|//[^\n]*", "", text, flags=re.S)


def c_type(text):
    """擦除 Nim 不表达的 const，保留所有指针层级和基础类型。"""
    text = re.sub(r"\bconst\b", "", text).strip()
    depth = text.count("*")
    base = text.replace("*", "").strip()
    names = {
        "void": "void", "int": "cint", "size_t": "csize_t",
        "int64_t": "int64", "uint64_t": "uint64", "float": "cfloat",
        "double": "cdouble", "bool": "bool",
        "streamer_callback": "ov_genai_streamer_callback",
    }
    if base == "char" and depth:
        base, depth = "cstring", depth - 1
    else:
        base = names.get(base, base)
    return "ptr " * depth + base


def header_declarations(include):
    declarations = {}
    for name in HEADERS:
        path = include / "openvino/genai/c" / (name + ".h")
        text = without_comments(path.read_text(encoding="utf-8"))
        pattern = r"OPENVINO_GENAI_C_EXPORTS\s+([\w\s*]+?)\s+(ov_genai_\w+)\s*\((.*?)\)\s*;"
        matches = list(re.finditer(pattern, text, re.S))
        require(len(matches) == text.count("OPENVINO_GENAI_C_EXPORTS"), path)
        for match in matches:
            returned, symbol, parameters = match.groups()
            args = []
            for parameter in parameters.split(","):
                parameter = parameter.strip()
                if parameter in ("", "void"):
                    continue
                if parameter == "...":
                    args.append("...")
                    continue
                typed = re.sub(r"\b\w+\s*$", "", parameter).strip()
                args.append(c_type(typed))
            require(symbol not in declarations, symbol)
            declarations[symbol] = (c_type(returned), args, path.name)
    return declarations


def nim_declarations():
    text = (ROOT / "src/openvino/raw/genai/api.nim").read_text(encoding="utf-8")
    pattern = r"proc\s+(ov_genai_\w+)\*\s*\((.*?)\)\s*(?::\s*([\w ]+?))?\s*\{\.genaiImport\.\}"
    declarations = {}
    for match in re.finditer(pattern, text, re.S):
        symbol, parameters, returned = match.groups()
        args = []
        for parameter in parameters.split(","):
            _, value = parameter.split(":", 1)
            args.append(" ".join(value.split()))
        declarations[symbol] = ((returned or "void").strip(), args)
    require(len(declarations) == 150, len(declarations))
    return declarations


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("include", type=Path)
    args = parser.parse_args()
    native = header_declarations(args.include)
    bound = nim_declarations()
    require(len(native) == 153, len(native))
    for kind in ("llm", "vlm", "whisper"):
        name = f"ov_genai_{kind}_pipeline_create"
        expected = ("ov_status_e", ["cstring", "cstring", "csize_t",
                                    f"ptr ptr ov_genai_{kind}_pipeline", "..."])
        require(native[name][:2] == expected, (name, native[name], expected))
        print(f"[bridge] {native[name][2]} {name}: {expected}")
    constructors = {f"ov_genai_{kind}_pipeline_create"
                    for kind in ("llm", "vlm", "whisper")}
    require(set(native) - constructors == set(bound),
            "GenAI header and raw symbol sets differ")
    for name, expected in sorted(bound.items()):
        require(native[name][:2] == expected, (name, native[name], expected))
        print(f"[fixed] {native[name][2]} {name}: {expected}")
    print("PASS: 150 fixed declarations + 3 variadic constructors; 8 bound headers.")
    print("范围不含 2026.5 新增的 speech_generation_config.h 和 text2speech_pipeline.h。")
    print("Const qualifiers erased for Nim comparison; no layout or library check.")


if __name__ == "__main__":
    main()
