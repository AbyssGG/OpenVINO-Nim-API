# OpenVINO GenAI

`openvino/genai` is an optional managed API for the OpenVINO GenAI C API. It
loads independently from the core OpenVINO Runtime, so importing `openvino`
does not require the GenAI library to be installed. The first GenAI operation
loads `openvino_genai_c` and reports a `GenAiLibraryError` if it is missing or
incompatible.

The baseline is OpenVINO GenAI
[`2026.5.0.0`](https://github.com/openvinotoolkit/openvino.genai/tree/2026.5.0.0),
commit `2de7224b8031aaecf173ed98ecb890dbaac5b2b4`. The eight original
functional headers are byte-identical to `2026.4.1.0`, retaining 153 functions:
150 fixed declarations use dynamic bindings, and three variadic constructors
use a C bridge limited to 16 string property pairs. The new
`speech_generation_config.h` and `text2speech_pipeline.h` remain unbound;
this is not the complete new C API. Import `openvino/raw/genai` explicitly
for raw access; `openvino` does not re-export it.

## Runtime requirements

Install matching OpenVINO Runtime, GenAI, and OpenVINO Tokenizers components.
The GenAI C API is a separate shared library, `openvino_genai_c`; check that
your GenAI distribution includes it. The upstream Python wheel used during
implementation did not include this C library, so on Linux you may need a
GenAI distribution that packages it or build the `openvino_genai_c` target
from the matching upstream source. Keep the GenAI C++, Runtime, and Tokenizers
libraries on the platform loader path as well.
The upstream [2026.5.0.0 build guide](https://github.com/openvinotoolkit/openvino.genai/blob/2026.5.0.0/src/docs/BUILD.md)
documents source builds; the C library is installed as the `core_c_genai`
component.

The Windows run used the
[official complete SDK](https://storage.openvinotoolkit.org/repositories/openvino_genai/packages/2026.5/windows/openvino_genai_windows_2026.5.0.0_x86_64.zip),
including Runtime, GenAI C/C++, Tokenizers and oneTBB. Source digests and
executed scope are in [compatibility](compatibility.md). Historical Python
wheel layouts do not describe every new distribution; verify that the actual
C library and dependencies are present.

Loader precedence is compile-time `-d:openvinoGenAiLib=/full/path/to/library`,
then `OPENVINO_GENAI_C_LIBRARY`, then platform defaults. A failed explicit
path does not fall back to another library. Missing libraries and symbols
raise `GenAiLibraryError`.
The Tokenizers plugin is selected by the OpenVINO GenAI runtime through
`OPENVINO_TOKENIZERS_PATH_GENAI`; this package does not download or select a
plugin for you.

| Platform | Default GenAI C library name |
|---|---|
| Windows | `openvino_genai_c.dll` |
| Linux | `libopenvino_genai_c.so`, then `libopenvino_genai_c.so.2650`; loading not rerun for this baseline |
| macOS | `libopenvino_genai_c.dylib` |

Historical `0.2.2` LLM/Whisper CPU inference ran on Linux x86_64. The new
Windows SDK passed native loading and no-model smoke, not model inference.
See [compatibility](compatibility.md) for `0.2.4` results and omissions.
macOS remains unverified.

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

### Pipeline calls and close

Aliases of all three Pipeline types share call state. A callback may query
`isClosed()` or call `close()`. The latter logically closes every alias at
once and performs one native release after C returns. `close()` is neither
`streamStop` nor `streamCancel`, and does not wait for C to return.

During an active call, the same object or alias cannot reenter generation,
transcription, chat start/finish or configuration access. Such calls raise
`OpenVinoArgumentError` before C. Handlers may catch it and choose whether to
continue; otherwise it follows callback exception conversion. A failed but
unclosed object can be called again.

Only synchronous callbacks on the calling thread are supported. Do not share
a Pipeline across threads. Config, history and images must remain open and
unchanged throughout generation; closing inputs inside a callback is not
promised safe. Deferred close cannot finish if the native call never returns.
See the [ownership contract](ownership.md).

### Containers and results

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

See the upstream [C image-loading sample](https://github.com/openvinotoolkit/openvino.genai/blob/2026.5.0.0/samples/c/visual_language_chat/load_image.c)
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

Current coverage is the original eight C headers: text/chat, VLM, Whisper,
settings, JSON/history and metrics. `2026.5.0.0` adds TTS C APIs, but this
package has not implemented their settings, Pipeline, output tensor ownership
or constructor adaptation, and has no TTS model tests. Image/video generation,
embeddings and reranking are also outside the current scope. Functions that
are bound but lack managed convenience wrappers remain explicitly accessible
through the raw layer:

```nim
import openvino/raw/genai
```

C status codes from `GenAiError` retain their numeric value. The upstream C
wrapper catches C++ exceptions and often maps them to `UNKNOW_EXCEPTION`
(`-17`); in those cases the original C++ diagnostic is not available to Nim.

String getters share two-stage buffer validation. A zero measured size
returns an empty string; positive capacity must fit Nim `int`. Successful
fills require `1 <= returned <= capacity` and a trailing NUL; only the
terminator is removed. Violations raise `OpenVinoArgumentError` with the
operation, capacity and size. Native errors remain `GenAiError`. There is no
automatic retry, and validation cannot prevent native out-of-bounds writes.

## Tests

Tasks are separated by prerequisites. None downloads models or treats missing
dependencies as a pass.

| Entry point | Prerequisites | Scope |
|---|---|---|
| `nimble test` | Nim and C compiler | Imports, arguments and C bridge 0–16/17 property-pair boundaries |
| `nimble testGenAiLoader` | Nim and C compiler | Subprocess isolation of missing libraries/symbols, retries and path precedence |
| `nimble testGenAiContract` | Nim and C compiler | Independent stub: reentry, deferred close, error recovery and release counts; ORC/ARC × Debug/Release |
| `nimble testGenAiAbi` | Pinned real headers | Four enum families, callback layout and C-to-Nim calls; no library loading |
| `nimble testGenAiSmoke` | Matching native GenAI C library and dependencies | 153 symbols, Whisper settings, independent JSON/history lifetimes, close and failure paths |
| `nimble testGenAi` | Smoke prerequisites plus LLM/Whisper models, audio and Tokenizers | Smoke followed by real CPU inference |

The offline loader task builds an incomplete shared library exporting only
probe symbols. It covers ORC/ARC and Debug/Release, including paths with
spaces, without using or changing a system GenAI installation. C bridge tests
check argument count/order, output pointers and status forwarding; they do
not replace ABI probes against pinned upstream headers. Windows/Linux ORC CI
jobs for minimum and primary Nim run loader and contract tasks, each with its
internal matrix. Actual run evidence is recorded in
[compatibility](compatibility.md#remote-ci-and-merge-results), separately from
workflow configuration.

`testGenAiAbi` prefers `OPENVINO_GENAI_INCLUDE_DIR`, falling back to
`OPENVINO_INCLUDE_DIR` only when unset; invalid paths fail explicitly.
Compare the eight functional headers with
`python tools/check_genai_headers.py /path/to/runtime/include`.
Declaration comparison, layout/call probes and symbol resolution are
separate evidence. Native GenAI CI installation and model downloads are not
part of the stability patch.

`testGenAiSmoke` requires no models, audio or `OPENVINO_TOKENIZERS_PATH_GENAI`,
but all of the native library's dynamic dependencies must be discoverable.
This task and `testGenAi` run under ORC/ARC. Missing libraries or symbols fail
rather than silently skip.

Configure real LLM and Whisper CPU tests with these environment variables:

```shell
export OPENVINO_GENAI_TEST_MODEL=/path/to/openvino-llm-model
export OPENVINO_GENAI_TEST_WHISPER_MODEL=/path/to/openvino-whisper-model
export OPENVINO_GENAI_TEST_AUDIO_F32=/path/to/mono-16khz-float32-pcm
export OPENVINO_TOKENIZERS_PATH_GENAI=/path/to/libopenvino_tokenizers.so
# Optional when the library is not on the dynamic loader path:
export OPENVINO_GENAI_C_LIBRARY=/path/to/libopenvino_genai_c.so
nimble testGenAi
```

`testGenAi` retains all original checks, including LLM text/history/streaming,
property forwarding, callback exception conversion and Whisper transcription
and chunks. Audio must be little-endian, mono, 16 kHz raw float32 containing
“How are you doing today?”. Splitting smoke does not reduce model coverage.

The 0.2.2 real-model integration suite was run on Linux x86_64 with
OpenVINO/GenAI/Tokenizers `2026.4.1` on CPU. It covers LLM and Whisper. The VLM
API is compiled and its C symbols are checked, but has not yet been exercised
against a real VLM model in this project.
