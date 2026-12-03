# OpenVINO Nim API 0.2.3

稳定性候选，尚未正式发布；没有本版发布日期、tag 或下载制品。

## 摘要与范围

本版保持公共调用兼容，增加 GenAI Pipeline 重入拒绝、同步回调期间的延迟关闭
和两阶段字符串读取校验。通用 Handle 所有权不变，继续使用共享别名和幂等关闭。
Runtime `2026.4.1`、GenAI `2026.4.1.0`、最低 Nim `2.0.0` 和主版本
`2.2.12` 不变。不修改 Resonance，不新增设备策略或模型下载。

## 验证

新增真实头文件 ABI 探针、独立 stub 生命周期合同和逐声明对照工具；扩展真实
无模型 smoke 与真模型回归。已执行、仅编译及未执行项分别记录在
[0.2.3 实施记录](docs/next-version-assessment.md#023-本地候选实施记录)。
历史 `0.2.2` 的 Linux 真模型结果不代表本版真模型测试通过。

## 限制与发布条件

- 仅支持调用线程内的同步 GenAI 回调；同一 Pipeline 不支持跨线程使用。
- 生成期间 config/history/images 必须保持打开且不变。
- 原生调用不返回时无法完成延迟关闭；`close()` 不自动请求 STOP/CANCEL。
- 字符串返回值检查不能防止原生库越界写。
- 本地验收未运行最低 Nim、Linux/Valgrind、真实模型及 GPU/NPU 测试。
  远程 CI 的结果以候选提交关联的检查为准，不与本地验收记录混用。
- 未定位 `clang-format`，当前 CI 未配置版本 pin，C 格式工具检查未执行。
- 本地验收使用源码归档目录；正式归档、tag 和发布尚未执行。
  源码提交或合并不等于正式发布，`releaseCheck` 和工具自检也不等于发布就绪。

## 0.2.2 历史发布说明

This release adds optional GenAI support and fixes correctness issues in the
community-maintained Nim bindings for the OpenVINO Runtime and GenAI C APIs.

### 0.2.2 Added

- Raw declarations for all 150 fixed-signature functions in OpenVINO GenAI
  `2026.4.1.0` C headers, tracking of all 153 C symbols, and a C adapter for
  the three variadic pipeline constructors.
- Managed LLM text/chat generation, synchronous streaming, VLM generation,
  Whisper transcription, generation settings, JSON/chat history, results and
  performance metrics.
- Lazy GenAI library loading and a C adapter for its variadic pipeline
  constructors. Core `import openvino` continues to work without GenAI installed.
- Real-model integration tests for LLM and Whisper under ORC and ARC.
- Correct handling of an empty stop-string list and embedded NUL strings.

### 0.2.2 Fixes

- Report request-returned tensor storage ownership as unknown unless the
  runtime contract guarantees ownership.
- Reject embedded NUL characters across GenAI inputs instead of silently
  truncating strings at the C boundary.
- Carry forward the 0.2.1 fixes: reject tensor byte copies containing Nim
  references, validate negative shape dimensions even with zero dimensions,
  reject embedded NUL in existing C-bound strings, and guard long timeout
  deadline arithmetic.

### 0.2.2 Compatibility

The package targets OpenVINO Runtime `2026.4.1` and GenAI `2026.4.1.0`, and
requires Nim `2.0.0` or newer. Real GenAI execution was tested on Linux x86_64
CPU for LLM and Whisper. VLM, Windows/macOS, GPU and NPU GenAI remain unverified.
This release covers the upstream GenAI **C API**; C++-only image/video
generation, speech generation, embeddings and reranking are outside its scope.
See [the compatibility matrix](docs/compatibility.md) and [GenAI guide](docs/genai.md).

For the complete change list, see [CHANGELOG.md](CHANGELOG.md).
