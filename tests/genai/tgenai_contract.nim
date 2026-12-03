# SPDX-License-Identifier: Apache-2.0

## 经生产 loader 加载独立 stub，验证同步调用合同，不证明真实推理。

import std/[os, osproc, strtabs, strutils, tempfiles]

import openvino
import openvino/raw/genai as rawGenAi

type
  Probe = proc (index: cint): cint {.cdecl, raises: [].}
  FailNext = proc () {.cdecl, raises: [].}
  Hook = proc () {.cdecl, raises: [].}
  SetHook = proc (hook: Hook) {.cdecl, raises: [].}

var probe: Probe
var failNext: FailNext
var setHook: SetHook

template rejectsArgument(body: untyped) =
  block:
    var rejected = false
    try:
      body
    except OpenVinoArgumentError:
      rejected = true
    doAssert rejected, "操作必须在进入 C 前拒绝"

template rejectsNative(body: untyped) =
  block:
    var rejected = false
    try:
      body
    except GenAiError as error:
      rejected = true
      doAssert error.status == -1
    doAssert rejected, "必须保留原生失败状态"

proc makePipeline[T](kind: typedesc[T]; path = "ok"): T =
  when T is LlmPipeline:
    result = newLlmPipeline(path)
  elif T is VlmPipeline:
    result = newVlmPipeline(path)
  else:
    result = newWhisperPipeline(path)

proc runGenerate[T](pipeline: T) =
  when T is LlmPipeline:
    let value = pipeline.generate("prompt")
  elif T is VlmPipeline:
    let value = pipeline.generate("prompt", [])
  else:
    let value = pipeline.transcribe([0'f32])
  doAssert value.text() == "text"
  value.close()

proc runStream[T](pipeline: T; history: ChatHistory; structured: bool;
                  handler: StreamHandler): string =
  when T is LlmPipeline:
    if structured:
      result = pipeline.streamGenerate(history, handler)
    else:
      result = pipeline.streamGenerate("prompt", handler)
  else:
    if structured:
      result = pipeline.streamGenerate(history, [], handler)
    else:
      result = pipeline.streamGenerate("prompt", [], handler)

proc lifecycle[T](kind: typedesc[T]) =
  var empty: T
  doAssert empty.isClosed()
  empty.close()
  rejectsArgument: runGenerate(empty)
  rejectsArgument: discard empty.generationConfig()
  rejectsNative: discard makePipeline(kind, "fail")
  rejectsArgument: discard makePipeline(kind, "null")
  doAssert probe(0) == 0
  block:
    let abandoned = makePipeline(kind)
    doAssert not abandoned.isClosed()
  GC_fullCollect()
  doAssert probe(1) == 1
  let pipeline = makePipeline(kind)
  let alias = pipeline
  let config = pipeline.generationConfig()
  pipeline.setGenerationConfig(config)
  failNext()
  rejectsNative: runGenerate(pipeline)
  doAssert not pipeline.isClosed()
  runGenerate(alias)
  when T isnot WhisperPipeline:
    for attempt in 0 .. 1:
      try:
        pipeline.finishChat()
        doAssert false
      except rawGenAi.GenAiLibraryError as error:
        doAssert error.symbol.endsWith("_finish_chat")
      pipeline.startChat()
  config.close()
  pipeline.close()
  alias.close()
  doAssert alias.isClosed()
  let calls = probe(3)
  rejectsArgument: runGenerate(alias)
  rejectsArgument: discard alias.generationConfig()
  doAssert probe(3) == calls
  doAssert probe(0) == 2 and probe(1) == 2
  doAssert probe(2) == 0

proc rejectedGenerate[T](pipeline: T) =
  when T is LlmPipeline:
    rejectsArgument: discard pipeline.generate("prompt")
  elif T is VlmPipeline:
    rejectsArgument: discard pipeline.generate("prompt", [])
  else:
    rejectsArgument: discard pipeline.transcribe([0'f32])

proc reentry[T](pipeline: T; history: ChatHistory; config: GenerationConfig)
    {.raises: [CatchableError].} =
  let alias = pipeline
  let calls = probe(3)
  rejectedGenerate(pipeline)
  rejectedGenerate(alias)
  rejectsArgument: alias.startChat()
  rejectsArgument: pipeline.finishChat()
  rejectsArgument: discard alias.generationConfig()
  rejectsArgument: alias.setGenerationConfig(config)
  for structured in [false, true]:
    rejectsArgument:
      discard runStream(alias, history, structured,
        proc (piece: string): StreamAction = streamStop)
    when T is LlmPipeline:
      rejectsArgument: discard alias.generate(history)
    else:
      rejectsArgument: discard alias.generate(history, [])
  doAssert probe(3) == calls

proc streaming[T](kind: typedesc[T]; structured: bool) =
  let history = newChatHistory()
  defer: history.close()
  let config = newGenerationConfig()
  defer: config.close()
  var pipeline = makePipeline(kind)
  for nextAction in [streamContinue, streamStop, streamCancel]:
    let action = nextAction
    let before = probe(7)
    let text = runStream(pipeline, history, structured,
      proc (piece: string): StreamAction =
      reentry(pipeline, history, config)
      result = action)
    doAssert probe(6) == cint(ord(action))
    doAssert probe(7) - before == (if action == streamContinue: 2 else: 1)
    doAssert text == (if action == streamContinue: "piecepiece" else: "piece")
  for reenter in [false, true]:
    let uncaughtReentry = reenter
    try:
      discard runStream(pipeline, history, structured,
        proc (piece: string): StreamAction =
        if uncaughtReentry:
          pipeline.startChat()
        raise newException(ValueError, "handler failure"))
      doAssert false
    except GenAiCallbackError as error:
      doAssert error.callbackMessage.len > 0
    doAssert probe(6) == 1
    runGenerate(pipeline)
  failNext()
  rejectsNative:
    discard runStream(pipeline, history, structured,
      proc (piece: string): StreamAction = streamContinue)
  runGenerate(pipeline)
  let alias = pipeline
  let before = probe(1)
  doAssert runStream(pipeline, history, structured,
    proc (piece: string): StreamAction =
    alias.close()
    pipeline.close()
    doAssert pipeline.isClosed() and alias.isClosed()
    doAssert probe(1) == before and probe(2) == 0
    doAssert probe(8) == 1
    rejectsArgument: pipeline.startChat()
    result = streamContinue) == "piecepiece"
  doAssert probe(1) == before + 1
  alias.close()
  pipeline = makePipeline(kind)
  let second = probe(1)
  discard runStream(pipeline, history, structured,
    proc (piece: string): StreamAction =
    pipeline.close()
    pipeline = default(T)
    doAssert probe(1) == second
    result = streamStop)
  doAssert probe(1) == second + 1
  pipeline = makePipeline(kind)
  let third = probe(1)
  try:
    discard runStream(pipeline, history, structured,
      proc (piece: string): StreamAction =
      pipeline.close()
      raise newException(ValueError, "close and fail"))
    doAssert false
  except GenAiCallbackError:
    discard
  doAssert probe(1) == third + 1 and probe(2) == 0
  pipeline = makePipeline(kind)
  let fourth = probe(1)
  discard runStream(pipeline, history, structured,
    proc (piece: string): StreamAction =
    # 不调用 close；外层调用的状态强引用必须独立保持 native 存活。
    pipeline = default(T)
    doAssert probe(1) == fourth and probe(8) == 1
    result = streamContinue)
  GC_fullCollect()
  doAssert pipeline.isClosed()
  doAssert probe(1) == fourth + 1 and probe(2) == 0

var whisper: WhisperPipeline
var whisperConfig: WhisperGenerationConfig
var closeWhisper: bool
var hookChecked: bool

proc whisperHook() {.cdecl, raises: [].} =
  # stub 在 transcribe 的 C 调用内同步执行；异常在本边界内消化。
  try:
    let before = probe(3)
    rejectedGenerate(whisper)
    rejectsArgument: discard whisper.generationConfig()
    rejectsArgument: whisper.setGenerationConfig(whisperConfig)
    doAssert probe(3) == before
    if closeWhisper:
      let released = probe(1)
      let alias = whisper
      alias.close()
      doAssert whisper.isClosed()
      doAssert probe(1) == released
    hookChecked = true
  except CatchableError:
    hookChecked = false

proc whisperCall() =
  whisper = newWhisperPipeline("ok")
  whisperConfig = newWhisperGenerationConfig()
  defer:
    setHook(nil)
    whisper.close()
    whisperConfig.close()
  setHook(whisperHook)
  runGenerate(whisper)
  doAssert hookChecked
  closeWhisper = true
  hookChecked = false
  runGenerate(whisper)
  doAssert hookChecked and whisper.isClosed()
  doAssert probe(1) == 1 and probe(2) == 0

proc resultLifetime[T](kind: typedesc[T]) =
  for reverseOrder in [false, true]:
    let pipeline = makePipeline(kind)
    when T is LlmPipeline:
      let value = pipeline.generate("prompt")
    elif T is VlmPipeline:
      let value = pipeline.generate("prompt", [])
    else:
      let value = pipeline.transcribe([0'f32])
    let metrics = value.generationMetrics()
    pipeline.close()
    doAssert value.text() == "text"
    if reverseOrder:
      metrics.close()
      doAssert value.text() == "text"
      value.close()
    else:
      value.close()
      doAssert metrics.loadTime() == 12.5'f32
      metrics.close()
    value.close()
    metrics.close()
  doAssert probe(1) == 2 and probe(4) == 2 and probe(5) == 2

proc runChild(scenario: string) =
  probe = cast[Probe](rawGenAi.genAiFunctionSymbol("contract_probe"))
  failNext = cast[FailNext](rawGenAi.genAiFunctionSymbol("contract_fail_next"))
  setHook = cast[SetHook](rawGenAi.genAiFunctionSymbol("contract_set_hook"))
  case scenario
  of "llm-life": lifecycle(LlmPipeline)
  of "vlm-life": lifecycle(VlmPipeline)
  of "whisper-life": lifecycle(WhisperPipeline)
  of "llm-prompt": streaming(LlmPipeline, false)
  of "llm-history": streaming(LlmPipeline, true)
  of "vlm-prompt": streaming(VlmPipeline, false)
  of "vlm-history": streaming(VlmPipeline, true)
  of "whisper-call": whisperCall()
  of "llm-result": resultLifetime(LlmPipeline)
  of "vlm-result": resultLifetime(VlmPipeline)
  of "whisper-result": resultLifetime(WhisperPipeline)
  else: quit("未知合同场景：" & scenario, 2)
  echo "contract scenario passed: ", scenario

proc runTests(source: string) =
  let directory = createTempDir("genai contract ", "")
  defer: removeDir(directory)
  let stub = directory / extractFilename(source)
  copyFile(source, stub)
  for scenario in ["llm-life", "vlm-life", "whisper-life", "llm-prompt",
                   "llm-history", "vlm-prompt", "vlm-history", "whisper-call",
                   "llm-result", "vlm-result", "whisper-result"]:
    let environment = newStringTable(modeCaseSensitive)
    for key, value in envPairs():
      if key.toUpperAscii() != "OPENVINO_GENAI_C_LIBRARY":
        environment[key] = value
    environment["OPENVINO_GENAI_C_LIBRARY"] = stub
    let child = startProcess(getAppFilename(), args = @["--child", scenario],
      env = environment, options = {poStdErrToStdOut})
    let (lines, code) = child.readLines()
    child.close()
    let output = lines.join("\n")
    doAssert code == 0, scenario & "\n" & output
    doAssert "contract scenario passed: " & scenario in output, output
    echo "[OK] GenAI contract: ", scenario

if paramCount() == 2 and paramStr(1) == "--child":
  runChild(paramStr(2))
else:
  if paramCount() != 1:
    quit("需要传入合同测试动态库路径", 2)
  runTests(absolutePath(paramStr(1)))
