# SPDX-License-Identifier: Apache-2.0

## 使用 Nim 当前配置的 C 编译器构建合同测试动态库；不依赖真实头文件。

{.compile: "genai_contract_stub.c".}
