# SPDX-License-Identifier: Apache-2.0

## 检查 Markdown 扫描与语言边界，不读取实际 IDE 内容，也不加载运行库。
## 从仓库根目录运行 nimble test，或单独编译运行本文件。

import std/[algorithm, os, tempfiles, unittest]

import ../../../tools/mdcheck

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

suite "Markdown 语言边界":
  let root = getTempDir() / "openvino-language-fixture"

  test "英文文档接受技术名、重音字母和 Unicode 标点":
    let raw = "# API\nOpenVINO C API: café, naïve, 1:1 — ORC/ARC.\n"
    check checkDocumentLanguage(root / "docs/guide.md", raw, root).len == 0

  test "中文标题、段落、表格和链接标签报告准确行号":
    let raw = "# English\n## 中文标题\n混入段落\n| Key | 中文 |\n" &
      "[中文标签](guide.md)\n"
    let problems = checkDocumentLanguage(root / "docs/guide.md", raw, root)
    require problems.len == 4
    for index, problem in problems:
      check problem.line == index + 2

  test "中文目标锚点与配对行内代码不算英文正文":
    let raw = "# Guide\n[Archive](archive.md#中文锚点) and `中文路径`.\n" &
      "Use ``a`中文`` as an example.\n"
    check checkDocumentLanguage(root / "docs/guide.md", raw, root).len == 0

  test "未配对代码或链接不能隐藏中文正文":
    let raw = "# Guide\n`未闭合\n[Link](中文路径\n"
    check checkDocumentLanguage(root / "docs/guide.md", raw, root).len == 2

  test "围栏示例和缩进围栏允许非 ASCII 测试数据":
    let raw = "# Guide\n  ```text\n中文\n  ```\n" &
      "~~~text\n中文\n~~~\nEnglish.\n"
    check checkDocumentLanguage(root / "docs/guide.md", raw, root).len == 0

  test "不同围栏和较短围栏不会提前结束示例":
    let raw = "# Guide\n````text\n~~~\n```\n中文\n````\n混入正文\n"
    let problems = checkDocumentLanguage(root / "docs/guide.md", raw, root)
    require problems.len == 1
    check problems[0].line == 7

  test "中文白名单仅匹配规定的仓库路径":
    for relative in ["README_zh-CN.md",
                     "OPENVINO_NIM_0.1_DEVELOPMENT_PLAN.md",
                     "OPENVINO_NIM_0.2_DEVELOPMENT_PLAN.md",
                     "docs/resonance-audit.md",
                     "docs/next-version-assessment.md"]:
      let raw = "# 中文记录\n保留中文。\n"
      check checkDocumentLanguage(root / relative, raw, root).len == 0
      check checkDocumentLanguage(root / "nested" / relative, raw, root).len > 0

  test "新增无约定中文文件不会自动获得豁免":
    check checkDocumentLanguage(root / "docs/new_zh-CN.md",
      "# 中文\n", root).len == 1
    check checkDocumentLanguage(root / "docs/DEVLOG.md",
      "# 中文\n", root).len == 1

  test "英文 README 仅豁免完整的语言导航行":
    let selector = "**English** | [简体中文](README_zh-CN.md)"
    check checkDocumentLanguage(root / "README.md",
      "# Project\n" & selector & "\n", root).len == 0
    check checkDocumentLanguage(root / "README.md",
      "# Project\n" & selector & " 混入\n", root).len == 1
    check checkDocumentLanguage(root / "docs/README.md",
      "# Project\n" & selector & "\n", root).len == 1

  test "DEVLOG 只豁免前言和明确的中文区域":
    let raw = "# Log / 日志\n双语前言\n## English\n### Entry\n" &
      "English.\n混入正文\n## 中文\n### 条目\n中文正文\n"
    let problems = checkDocumentLanguage(root / "DEVLOG.md", raw, root)
    require problems.len == 1
    check problems[0].line == 6

  test "代码中的中文分区标题不改变 DEVLOG 语言状态":
    let raw = "# Log\n## English\n```text\n## 中文\n```\n混入正文\n" &
      "## 中文\n中文正文\n"
    let problems = checkDocumentLanguage(root / "DEVLOG.md", raw, root)
    require problems.len == 1
    check problems[0].line == 6
