# SPDX-License-Identifier: Apache-2.0

## 检查扫描边界，不放宽项目文档的结构规则，也不读取实际 IDE 内容。

import std/[algorithm, os, tempfiles, unittest]

import ../../tools/mdcheck

suite "Markdown 扫描边界":
  test "排除生成目录，但保留普通目录和未知隐藏目录":
    let root = createTempDir("openvino-mdcheck-", "")
    defer: removeDir(root)
    for directory in [".qoder/repowiki", ".git", ".nim_runtime", "build",
                      "nimcache", "htmldocs", "docs/nested", ".custom"]:
      createDir(root / directory)
      writeFile(root / directory / "invalid.md", "没有标题和末尾换行")
    writeFile(root / "README.md", "# 有效文档\n")
    var found: seq[string] = @[]
    collectMarkdown(root, found)
    found.sort()
    var expected = @[root / "README.md", root / "docs/nested/invalid.md",
                     root / ".custom/invalid.md"]
    expected.sort()
    check found == expected
    check checkMarkdown(root / "README.md").len == 0
    check checkMarkdown(root / "docs/nested/invalid.md").len > 0
    check checkMarkdown(root / ".custom/invalid.md").len > 0
