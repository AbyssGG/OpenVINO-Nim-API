# SPDX-License-Identifier: Apache-2.0

## 仅供加载器负向测试的动态库，不实现或模拟 GenAI 推理。

proc loaderProbe*(): cint {.cdecl, exportc, dynlib.} =
  ## 提供一个确定存在的符号，区分缺库和缺少 GenAI 符号。
  42
