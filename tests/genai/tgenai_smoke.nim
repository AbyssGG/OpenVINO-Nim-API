# SPDX-License-Identifier: Apache-2.0

## 真实 GenAI C 库的无模型检查；缺库或缺符号就是失败，不静默跳过。
## 覆盖配置和容器的原生行为，不加载 LLM、Whisper 或 VLM 模型。

import std/[strutils, unittest]

import openvino
import openvino/raw/genai as rawGenAi

suite "OpenVINO GenAI 无模型 smoke":
  test "all pinned C header symbols are exported by the installed library":
    let missing = rawGenAi.missingGenAiSymbols(rawGenAi.GenAiApiSymbols)
    checkpoint("missing symbols: " & $missing)
    check missing.len == 0

  test "JSON and chat history manage owned C handles":
    let message = jsonFromString("""{"role":"user","content":"hello"}""")
    check "hello" in message.toJson()
    check newJsonObject().toJson() == "{}"
    check newJsonArray().toJson() == "[]"
    check message.copy().toJson() == message.toJson()
    let history = newChatHistory()
    history.pushBack(message)
    check history.len() == 1
    check not history.isEmpty()
    check "hello" in history.firstMessage().toJson()
    check "hello" in history.messageAt(0).toJson()
    check "hello" in history.messages().toJson()
    check "hello" in history.lastMessage().toJson()
    let tools = jsonFromString("""[{"type":"function"}]""")
    history.setTools(tools)
    check history.tools().toJson() == tools.toJson()
    let context = jsonFromString("""{"trace":"test"}""")
    history.setExtraContext(context)
    check history.extraContext().toJson() == context.toJson()
    let fromJson = chatHistoryFromJson(jsonFromString(
      """[{"role":"user","content":"from array"}]"""))
    check fromJson.len() == 1
    check "from array" in fromJson.firstMessage().toJson()
    history.popBack()
    check history.isEmpty()
    history.pushBack(message)
    history.clear()
    check history.isEmpty()

  test "generation configuration accepts and validates settings":
    let config = newGenerationConfig()
    config.setMaxNewTokens(8)
    config.setDoSample(false)
    config.setTemperature(0.0)
    config.setStopStrings(["<END>", "###"])
    config.setStopStrings([]) # 清空数组时仍需传递非空 C 指针。
    config.setStopCriteria(scEarly)
    config.validate()
    check config.maxNewTokens() == 8

    let allSettings = newGenerationConfig()
    allSettings.setMaxLength(128)
    allSettings.setMinNewTokens(1)
    allSettings.setIgnoreEos(false)
    allSettings.setEcho(false)
    allSettings.setLogprobs(1)
    allSettings.setIncludeStopString(true)
    allSettings.setStopTokenIds([2'i64])
    allSettings.setNumBeamGroups(1)
    allSettings.setNumBeams(1)
    allSettings.setDiversityPenalty(0.0)
    allSettings.setLengthPenalty(1.0)
    allSettings.setNumReturnSequences(1)
    allSettings.setNoRepeatNgramSize(0)
    allSettings.setTopP(1.0)
    allSettings.setTopK(40)
    allSettings.setMinP(0.0)
    allSettings.setRepetitionPenalty(1.0)
    allSettings.setPresencePenalty(0.0)
    allSettings.setFrequencyPenalty(0.0)
    allSettings.setRngSeed(42)
    allSettings.setAssistantConfidenceThreshold(0.5)
    allSettings.setNumAssistantTokens(3)
    allSettings.setMaxNgramSize(3)
    allSettings.setEosTokenId(2)

  test "配置的别名共享关闭状态，重复关闭安全，关闭后拒绝访问":
    let config = newGenerationConfig()
    let alias = config
    alias.close()
    check config.isClosed()
    config.close()
    expect OpenVinoArgumentError:
      discard config.maxNewTokens()

  test "JSON 显式复制独立存活，赋值别名共享关闭":
    let original = jsonFromString("""{"content":"独立副本"}""")
    let alias = original
    let copied = original.copy()
    original.close()
    alias.close()
    check alias.isClosed()
    expect OpenVinoArgumentError:
      discard alias.toJson()
    check "独立副本" in copied.toJson()
    copied.close()
    copied.close()
    check copied.isClosed()

  test "历史容器重复关闭安全，关闭后拒绝读取":
    let history = newChatHistory()
    let alias = history
    history.close()
    alias.close()
    check alias.isClosed()
    expect OpenVinoArgumentError:
      discard history.len()

  test "history 返回的 JSON 在关闭父对象后独立存活":
    let history = newChatHistory()
    let message = jsonFromString("""{"role":"user","content":"独立消息"}""")
    history.pushBack(message)
    let tools = jsonFromString("""[{"type":"function"}]""")
    let context = jsonFromString("""{"trace":"independent"}""")
    history.setTools(tools)
    history.setExtraContext(context)
    let children = [history.firstMessage(), history.lastMessage(),
      history.messageAt(0), history.messages(), history.tools(),
      history.extraContext()]
    let expected = [message.toJson(), message.toJson(), message.toJson(),
      history.messages().toJson(), tools.toJson(), context.toJson()]
    message.close()
    tools.close()
    context.close()
    history.close()
    for index, child in children:
      check child.toJson() == expected[index]
      child.close()
      child.close()

  test "先关闭返回的 JSON 不影响 history，非法 JSON 后继续操作":
    let history = newChatHistory()
    defer: history.close()
    history.pushBack(jsonFromString("""{"role":"user","content":"alive"}"""))
    let child = history.messageAt(0)
    child.close()
    expect GenAiError:
      discard jsonFromString("{invalid json")
    check history.len() == 1
    check "alive" in history.firstMessage().toJson()
    check newJsonObject().toJson() == "{}"

  test "Whisper 配置的字符串、别名关闭及子配置独立存活":
    let config = newWhisperGenerationConfig()
    config.setLanguage("en")
    config.setTask("transcribe")
    config.setInitialPrompt("清晰的 UTF-8 提示")
    config.setHotwords("OpenVINO")
    config.setReturnTimestamps(true)
    check config.language() == "en"
    check config.task() == "transcribe"
    check config.initialPrompt() == "清晰的 UTF-8 提示"
    check config.hotwords() == "OpenVINO"
    check config.returnTimestamps()
    config.setInitialPrompt("")
    check config.initialPrompt() == ""
    let child = config.generationConfig()
    child.setMaxNewTokens(8)
    let alias = config
    alias.close()
    config.close()
    expect OpenVinoArgumentError:
      discard config.language()
    check child.maxNewTokens() == 8
    child.close()
    let another = newWhisperGenerationConfig()
    another.generationConfig().close()
    another.setHotwords("still alive")
    check another.hotwords() == "still alive"
    another.close()
