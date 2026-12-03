# SPDX-License-Identifier: Apache-2.0

## Compile-only contract tests for the optional GenAI surface.
##
## Importing either public entry point must not attempt to load optional native
## libraries. Native behaviour is covered by `nimble testGenAi`.

import std/unittest

import openvino
import openvino/raw/genai as rawGenAi

suite "optional GenAI public surface":
  test "the managed import remains available without GenAI loading":
    check PackageVersion.len > 0

  test "the streaming statuses match the C ABI values":
    check int(rawGenAi.OV_GENAI_STREAMING_STATUS_RUNNING) == 0
    check int(rawGenAi.OV_GENAI_STREAMING_STATUS_STOP) == 1
    check int(rawGenAi.OV_GENAI_STREAMING_STATUS_CANCEL) == 2

  test "已绑定八个头文件的符号集合包含三种构造器":
    check rawGenAi.GenAiApiSymbols.len == 153
    check "ov_genai_llm_pipeline_create" in rawGenAi.GenAiApiSymbols
    check "ov_genai_vlm_pipeline_create" in rawGenAi.GenAiApiSymbols
    check "ov_genai_whisper_pipeline_create" in rawGenAi.GenAiApiSymbols
    # 2026.5 新增的语音合成 C API 不属于当前绑定范围。
    check "ov_genai_text2speech_pipeline_create" notin rawGenAi.GenAiApiSymbols

  test "the optional loader has platform candidates without loading them":
    check rawGenAi.candidateGenAiLibraries().len > 0

  test "三种 pipeline 构造器均在加载前拒绝无效 C 字符串":
    for entry in [("model\0suffix", "CPU", "key", "value"),
                  ("model", "CPU\0suffix", "key", "value"),
                  ("model", "CPU", "key\0suffix", "value"),
                  ("model", "CPU", "key", "value\0suffix")]:
      let properties = @[(entry[2], entry[3])]
      expect OpenVinoArgumentError:
        discard newLlmPipeline(entry[0], entry[1], properties)
      expect OpenVinoArgumentError:
        discard newVlmPipeline(entry[0], entry[1], properties)
      expect OpenVinoArgumentError:
        discard newWhisperPipeline(entry[0], entry[1], properties)

  test "三种 pipeline 构造器均在加载前拒绝第 17 对属性":
    let properties = newSeq[(string, string)](17)
    expect OpenVinoArgumentError:
      discard newLlmPipeline("model", "CPU", properties)
    expect OpenVinoArgumentError:
      discard newVlmPipeline("model", "CPU", properties)
    expect OpenVinoArgumentError:
      discard newWhisperPipeline("model", "CPU", properties)

  test "managed GenAI rejects embedded NUL before loading native libraries":
    expect OpenVinoArgumentError:
      discard newLlmPipeline("model\0truncated")
    expect OpenVinoArgumentError:
      discard newLlmPipeline("model", "CPU", @[("bad\0key", "value")])
    expect OpenVinoArgumentError:
      discard newLlmPipeline("model", "CPU",
        newSeq[(string, string)](17))
    expect OpenVinoArgumentError:
      discard default(LlmPipeline).generate("prompt\0truncated")
    expect OpenVinoArgumentError:
      discard jsonFromString("{}\0truncated")
    expect OpenVinoArgumentError:
      default(WhisperGenerationConfig).setLanguage("en\0truncated")
    expect OpenVinoArgumentError:
      default(GenerationConfig).setStopStrings(["bad\0stop"])
