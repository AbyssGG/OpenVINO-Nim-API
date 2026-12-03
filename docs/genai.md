# OpenVINO GenAI

`openvino/genai` is an optional managed API for the OpenVINO GenAI C API. It
loads independently from the core OpenVINO Runtime, so importing `openvino`
does not require the GenAI library to be installed. The first GenAI operation
loads `openvino_genai_c` and reports a `GenAiLibraryError` if it is missing or
incompatible.

The binding tracks OpenVINO GenAI `2026.4.1.0`, upstream tag
[`2026.4.1.0`](https://github.com/openvinotoolkit/openvino.genai/tree/2026.4.1.0),
commit `ab01d1771e4adaa0e1e08e9d630def170572506c`. All 153 functions in its
C headers are represented: 150 fixed-signature functions are dynamically
bound, and the three variadic pipeline constructors use a small C ABI bridge
that accepts up to 16 string property pairs. The corresponding raw bindings are
under `openvino/raw/genai`; they are explicitly imported and do not get
re-exported from `openvino`.

## Runtime requirements

Install matching OpenVINO Runtime, GenAI, and OpenVINO Tokenizers components.
The GenAI C API is a separate shared library, `openvino_genai_c`; check that
your GenAI distribution includes it. The upstream Python wheel used during
implementation did not include this C library, so on Linux you may need a
GenAI distribution that packages it or build the `openvino_genai_c` target
from the matching upstream source. Keep the GenAI C++, Runtime, and Tokenizers
libraries on the platform loader path as well.
The upstream [2026.4.1.0 build guide](https://github.com/openvinotoolkit/openvino.genai/blob/2026.4.1.0/src/docs/BUILD.md)
documents source builds; the C library is installed as the `core_c_genai`
component.

加载器优先使用编译期 `-d:openvinoGenAiLib=/full/path/to/library`，其次是
`OPENVINO_GENAI_C_LIBRARY`，最后才是平台默认候选。显式路径加载失败时不会
自动回退到其他库；缺库与缺符号均抛出 `GenAiLibraryError`。
The Tokenizers plugin is selected by the OpenVINO GenAI runtime through
`OPENVINO_TOKENIZERS_PATH_GENAI`; this package does not download or select a
plugin for you.

| Platform | Default GenAI C library name |
|---|---|
| Windows | `openvino_genai_c.dll` |
| Linux | `libopenvino_genai_c.so`, then `libopenvino_genai_c.so.2641` and earlier `2026.4` patch SONAMEs |
| macOS | `libopenvino_genai_c.dylib` |

历史 `0.2.2` 的真实 LLM/Whisper CPU 推理记录来自 Linux x86_64。
Windows 已验证真实库加载和无模型 smoke；这不证明模型推理成功。`0.2.3`
本轮结果与未验证范围见[兼容性记录](compatibility.md)。macOS 未验证。

## Text generation and chat

```nim
import openvino

let pipeline = newLlmPipeline("models/TinyLlama", "CPU")
let settings = newGenerationConfig()
settings.setMaxNewTokens(64)
settings.setDoSample(false)
settings.validate()

let response = pipeline.generate("Explain OpenVINO in one sentence.", settings)
echo response.text()

let streamed = pipeline.streamGenerate(
  "Give one short example.",
  proc (piece: string): StreamAction =
    stdout.write(piece)
    streamContinue,
  settings)

echo "\nComplete streamed result: ", streamed
```

The synchronous generation call blocks the calling thread. A stream handler
runs synchronously from inside that call. It may return `streamContinue`,
`streamStop`, or `streamCancel`. If the handler raises a Nim `CatchableError`,
the callback contains it at the C boundary, stops generation, and raises a
`GenAiCallbackError` after the native call returns; `callbackMessage` carries
the original message.

### Pipeline 调用与关闭

三种 Pipeline 的别名共享调用状态。回调中可以查询 `isClosed()` 或调用
`close()`；后者立即逻辑关闭所有别名，并在 C 返回后完成一次原生释放。
`close()` 不等价于 `streamStop` 或 `streamCancel`，也不等待 C 返回。

同一对象或别名不能在活跃调用中再次生成、转录、开始/结束 chat 或读写配置。
违规调用在进入 C 前抛 `OpenVinoArgumentError`。handler 可捕获并自行选择
继续或停止；未捕获时按回调异常路径转换。失败且未关闭的对象可再次调用。

仅支持调用线程内的同步回调，不支持同一 Pipeline 跨线程使用。生成期间
config、history、images 必须保持打开且不变；不保证在回调内关闭输入安全。
原生调用不返回时，延迟关闭无法完成。详见[所有权合同](ownership.md)。

### 容器与结果

`ChatHistory` stores messages as `JsonContainer` values. Each message should be
a JSON object with the keys expected by the model's chat template, commonly
`role` and `content`. The history also accepts tool definitions and extra JSON
context. Pass a history to `generate` or `streamGenerate` for structured chat.

`GenerationConfig` exposes every setting from the C API, including token
limits, stop strings and IDs, beam search, sampling, penalties, and assistant
draft controls. Generation results can return their `PerfMetrics` for token
counts, latency, throughput, tokenization and detokenization timings.

## Vision and speech

`VlmPipeline` accepts text and OpenVINO image tensors. The upstream C example
creates RGB images as U8 tensors shaped `[1, height, width, 3]`; keep each
`Tensor` open for the full generation call. `Tensor.unsafeNativeHandle()` is a
borrowed C pointer and does not transfer ownership. VLM generation accepts
multiple images, structured history, generation settings and streaming.

```nim
import openvino

let image = tensorFrom(etU8, initShape(1, height, width, 3), rgbBytes)
let pipeline = newVlmPipeline("models/vision-language", "CPU")
let response = pipeline.generate("Describe this picture.", [image])
echo response.text()
```

See the upstream [C image-loading sample](https://github.com/openvinotoolkit/openvino.genai/blob/2026.4.1.0/samples/c/visual_language_chat/load_image.c)
for its input tensor layout.

`WhisperPipeline.transcribe` accepts audio as `openArray[float32]`. Supply
normalized mono samples at 16 kHz. `WhisperGenerationConfig` supports language,
transcription/translation task, timestamps, prompts, hotwords, token IDs and
suppress-token lists. Results provide text candidates, scores, timestamped
chunks and performance metrics.

```nim
import openvino

let speech = newWhisperPipeline("models/whisper-tiny", "CPU")
let settings = newWhisperGenerationConfig()
settings.setLanguage("en")
settings.setTask("transcribe")
settings.setReturnTimestamps(true)
let result = speech.transcribe(samples, settings)
echo result.transcription()
for index in 0 ..< result.chunkCount():
  let chunk = result.chunkAt(index)
  echo chunk.chunkTimestamps(), " ", chunk.chunkText()
```

The C API accepts already prepared image tensors and audio samples. It does not
provide image-file loading, audio-file decoding, resampling, or normalization;
applications supply those steps.

## C API boundary

This is complete coverage of the pinned upstream **C** API, not of every C++
class in OpenVINO GenAI. The upstream C headers audited here provide text and
chat generation, VLM, Whisper, generation configs, JSON/chat containers and
metrics. Image/video generation, speech generation, embeddings/reranking, and
other C++-only pipeline families have no equivalent in those headers and are
not exposed by this release. The raw layer is available for the C functions
that do not yet have a managed convenience wrapper:

```nim
import openvino/raw/genai
```

C status codes from `GenAiError` retain their numeric value. The upstream C
wrapper catches C++ exceptions and often maps them to `UNKNOW_EXCEPTION`
(`-17`); in those cases the original C++ diagnostic is not available to Nim.

字符串 getter 共用两阶段缓冲区校验：零测量值返回空字符串；正容量必须可
表示为 Nim `int`。成功填充须满足 `1 <= returned <= capacity`，且最后一个
返回字节为 NUL，随后只移除终止符。违约抛 `OpenVinoArgumentError` 并报告
操作、容量及大小；原生错误仍为 `GenAiError`。不自动重试，不能据此防止
原生库越界写。

## Tests

测试入口按依赖分层，均不下载模型，也不把缺少依赖当作通过：

| 入口 | 依赖 | 范围 |
|---|---|---|
| `nimble test` | Nim 和 C 编译器 | 导入、参数校验、C 桥 0–16/17 对属性边界 |
| `nimble testGenAiLoader` | Nim 和 C 编译器 | 子进程隔离的缺库、缺符号、重试、路径优先级 |
| `nimble testGenAiContract` | Nim 和 C 编译器 | 独立 stub 的重入、延迟关闭、异常恢复、释放计数；ORC/ARC × Debug/Release |
| `nimble testGenAiAbi` | 固定真实头文件 | 四类枚举、callback 布局及 C → Nim 调用，不加载库 |
| `nimble testGenAiSmoke` | 匹配的真实 GenAI C 库及其动态依赖 | 153 个符号、Whisper 配置、JSON/history 独立存活、关闭和失败路径 |
| `nimble testGenAi` | smoke 依赖及 LLM/Whisper 模型、音频、Tokenizers | 先 smoke，再真实 CPU 推理 |

离线加载器任务自行编译只导出探针符号的不完整动态库，覆盖 ORC/ARC 和
Debug/Release，包括含空格路径；不使用或修改系统 GenAI 安装。C 桥单元测试
验证实参数量、顺序、输出指针及状态传递，不替代固定上游头文件的 ABI 探针。
CI 的 Windows/Linux、最低/主版本 Nim 的 ORC 项配置了离线加载器和合同任务，
任务内覆盖完整矩阵；配置不等于本轮远程 CI 已执行。

`testGenAiAbi` 优先使用 `OPENVINO_GENAI_INCLUDE_DIR`，未设置时回退
`OPENVINO_INCLUDE_DIR`，错误路径明确失败。八个功能头文件的声明对照使用
`python tools/check_genai_headers.py /path/to/runtime/include`。
声明对照、布局/调用探针和动态符号解析是三类不同证据。
真实 GenAI CI 安装作业和模型下载不属于本补丁。

`testGenAiSmoke` 不要求模型、音频或 `OPENVINO_TOKENIZERS_PATH_GENAI`
环境变量，但真实库自身的全部动态依赖仍须可发现。该任务和 `testGenAi`
均在 ORC/ARC 下运行；缺库或缺符号时失败，不会静默跳过。

真实 LLM 和 Whisper CPU 测试仍通过以下环境变量配置：

```shell
export OPENVINO_GENAI_TEST_MODEL=/path/to/openvino-llm-model
export OPENVINO_GENAI_TEST_WHISPER_MODEL=/path/to/openvino-whisper-model
export OPENVINO_GENAI_TEST_AUDIO_F32=/path/to/mono-16khz-float32-pcm
export OPENVINO_TOKENIZERS_PATH_GENAI=/path/to/libopenvino_tokenizers.so
# Optional when the library is not on the dynamic loader path:
export OPENVINO_GENAI_C_LIBRARY=/path/to/libopenvino_genai_c.so
nimble testGenAi
```

`testGenAi` 保留全部原有检查，包括 LLM text/history/streaming/property
forwarding、回调异常转换和 Whisper transcription/chunks。音频必须为
little-endian、mono、16 kHz raw float32，内容包含
“How are you doing today?”。拆分 smoke 不缩减真模型入口的覆盖范围。

The 0.2.2 real-model integration suite was run on Linux x86_64 with
OpenVINO/GenAI/Tokenizers `2026.4.1` on CPU. It covers LLM and Whisper. The VLM
API is compiled and its C symbols are checked, but has not yet been exercised
against a real VLM model in this project.
