# OpenVINO GenAI implementation audit

This audit records the implementation boundary and evidence for GenAI support
in package version 0.2.2, with a separate 0.2.3 candidate record below.
The pinned upstream release is OpenVINO GenAI
`2026.4.1.0`, tag `2026.4.1.0`, commit
`ab01d1771e4adaa0e1e08e9d630def170572506c`, paired with the OpenVINO Runtime
`2026.4.1` baseline.

## Scope

The eight functional GenAI C headers expose text generation and chat,
generation settings, visual-language generation, Whisper transcription,
JSON/chat containers and performance metrics. All 153 declared function
symbols are listed in `GenAiApiSymbols`; 150 fixed-signature functions use
lazy dynamic bindings, and the three variadic pipeline constructors are
invoked through a private C adapter. The managed API is documented in
[the GenAI guide](genai.md), with raw declarations under
`openvino/raw/genai`.

The C++ GenAI API has additional families without matching functions in these
C headers, including image/video generation, speech generation, embeddings and
reranking. They are outside this release's binding scope. “Complete” in the
release notes refers to the pinned C API surface, not all C++ GenAI features.

## Deployment and ABI

The official Linux `openvino-genai` 2026.4.1.0 Python wheel used during
implementation contains `libopenvino_genai.so.2641` but not a separate
`openvino_genai_c` library. The binding therefore requires a GenAI distribution
that includes `openvino_genai_c`, or a local build of that target from the
matching upstream source. It also requires matching GenAI, Runtime and
OpenVINO Tokenizers libraries. The C runtime loads lazily and independently;
importing `openvino` remains usable without the optional library.

The three upstream pipeline constructors take C varargs. Nim does not declare
these as C varargs: `private/genai_bridge.nim` supplies a small C adapter with
a documented maximum of 16 string property pairs. Managed C strings reject
embedded NUL characters before they reach the native boundary.

The upstream C wrapper often translates caught C++ exceptions to
`UNKNOW_EXCEPTION` (`-17`). The original C++ diagnostic is unavailable in that
case. The new standalone Whisper config's `validate()` also returned `-17`
during local validation even though the same configuration worked in real
transcription; validation behaviour is left to the upstream library and is not
claimed as a tested success.

## Historical verification (0.2.2)

On Linux x86_64, `nimble testGenAi` passed under ORC and ARC using matching
2026.4.1 runtime, GenAI and Tokenizers libraries, a TinyLlama 1.1B INT4 model,
and an OpenVINO Whisper Tiny model. It resolved all 153 symbols, exercised
settings, JSON/chat history, LLM text and streaming generation, callback stop
and error handling, property forwarding, transcription, chunks, scores and
metrics. Whisper returned the expected phrase from the bundled test audio.

VLM symbols and wrappers compiled and resolved, but VLM generation was not
run against a real model. Windows, macOS, GPU and NPU GenAI execution were
not verified in that run. See [C API coverage](c-api-coverage.md) for test detail
and the [GenAI guide](genai.md) for runtime setup.

## 0.2.3 候选实现与验证

本轮新增 Pipeline 共享调用状态、回调重入拒绝和延迟关闭，以及两阶段字符串
容量/NUL 校验。公共调用签名、raw 名称及最多 16 对属性的 C 桥限制不变。

| 证据层 | 本轮结果 | 不覆盖的范围 |
|---|---|---|
| 声明对照 | `tools/check_genai_headers.py` 对照真实八头文件，150 个固定声明和三个构造器一致 | 擦除 const 后比较类型和指针层级，不验证布局或运行库 |
| 布局与调用 | `testGenAiAbi` 三项通过：四种枚举宽度/常量、callback 布局和 C→Nim 调用 | 不加载动态库，不证明完整 ABI |
| 离线合同 | `testGenAiContract` 11 场景 × 四种配置通过 | stub 不模拟推理，也不证明真实结果的生命周期 |
| 真实无模型 | `testGenAiSmoke` 九项 × ORC/ARC 通过，解析 153 个符号 | 无模型，不证明生成或转录成功 |
| 真实模型 | 扩展 LLM 回调和 LLM/Whisper 结果生命周期测试 | 本轮没有模型/音频，未执行 |

[本轮实施记录](next-version-assessment.md#023-本地候选实施记录)保存完整验收
命令与日志位置。仅支持调用线程内的同步回调；同一 Pipeline 不得跨线程共享。
生成期间输入配置、history 和 images 必须保持打开且不变。返回值校验不能
防止原生库越界写；原生调用不返回时，延迟关闭无法完成。
