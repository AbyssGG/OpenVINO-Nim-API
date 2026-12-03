# SPDX-License-Identifier: Apache-2.0

## 用独立进程隔离惰性加载缓存。无需 OpenVINO、GenAI 或模型。

import std/[os, osproc, strtabs, strutils, tempfiles]

import openvino
import openvino/raw/genai as rawGenAi

const missingSymbol = "ov_genai_generation_config_create"

proc checkMissingLibrary(expected: string) =
  ## 必须是加载失败，而不是缺符号或其他异常。
  doAssert rawGenAi.candidateGenAiLibraries() == @[expected]
  for attempt in 0 .. 1:
    try:
      discard newGenerationConfig()
      doAssert false, "缺库调用意外成功"
    except rawGenAi.GenAiLibraryError as error:
      doAssert error.attempted == @[expected]
      doAssert error.symbol.len == 0
      doAssert expected in error.msg

proc runChild(scenario, stub, missing: string) =
  ## 父进程已设置覆盖路径；导入模块不会主动加载不存在的库。
  doAssert PackageVersion.len > 0
  case scenario
  of "missing":
    checkMissingLibrary(missing)
  of "override":
    doAssert rawGenAi.openvinoGenAiLib == missing
    doAssert getEnv("OPENVINO_GENAI_C_LIBRARY") == stub
    checkMissingLibrary(missing)
  of "symbols", "retry":
    if scenario == "retry":
      checkMissingLibrary(missing)
      putEnv("OPENVINO_GENAI_C_LIBRARY", stub)
    doAssert rawGenAi.candidateGenAiLibraries() == @[stub]
    doAssert rawGenAi.genAiFunctionSymbol("loaderProbe") != nil
    doAssert rawGenAi.missingGenAiSymbols(["loaderProbe", missingSymbol]) ==
      @[missingSymbol]
    doAssert rawGenAi.missingGenAiSymbols(["loaderProbe"]).len == 0
    for attempt in 0 .. 1:
      try:
        discard newGenerationConfig()
        doAssert false, "不完整动态库意外创建了配置"
      except rawGenAi.GenAiLibraryError as error:
        doAssert error.symbol == missingSymbol
        doAssert error.attempted == @[stub]
        doAssert missingSymbol in error.msg
  else:
    quit("未知子进程场景：" & scenario, 2)
  echo "loader scenario passed: ", scenario

proc runIsolated(scenario, stub, missing: string): tuple[code: int,
                                                       output: string] =
  ## 只修改子进程环境，且不借助 shell 解析路径。
  let environment = newStringTable(modeCaseSensitive)
  for key, value in envPairs():
    when defined(windows):
      if key.toUpperAscii() == "OPENVINO_GENAI_C_LIBRARY":
        continue
    environment[key] = value
  environment["OPENVINO_GENAI_C_LIBRARY"] =
    if scenario in ["symbols", "override"]: stub else: missing
  let child = startProcess(getAppFilename(), args = @[
    "--child", scenario, stub, missing], env = environment,
    options = {poStdErrToStdOut})
  defer: child.close()
  let (lines, code) = child.readLines()
  result = (code, lines.join("\n"))

proc runTests(source: string) =
  ## 临时目录名含空格，检查子进程参数和 DLL 路径的完整传递。
  let directory = createTempDir("genai loader ", "")
  defer: removeDir(directory)
  let stub = directory / extractFilename(source)
  copyFile(source, stub)
  let missing = if rawGenAi.openvinoGenAiLib.len > 0:
                  rawGenAi.openvinoGenAiLib
                else: stub & ".not-installed"
  doAssert fileExists(stub)
  doAssert not fileExists(missing)
  # 本程序有自己的命令行协议；不用 unittest，避免库路径被误当测试过滤器。
  # doAssert 在 Release 下仍执行，并要求每个子进程返回成功标记。
  when rawGenAi.openvinoGenAiLib.len > 0:
    let scenarios = @["override"]
  else:
    let scenarios = @["missing", "symbols", "retry"]
  for scenario in scenarios:
    let child = runIsolated(scenario, stub, missing)
    doAssert child.code == 0, scenario & "\n" & child.output
    doAssert "loader scenario passed: " & scenario in child.output,
      "缺少子进程完成标记：" & scenario & "\n" & child.output
    echo "[OK] GenAI loader: ", scenario

if paramCount() == 4 and paramStr(1) == "--child":
  runChild(paramStr(2), paramStr(3), paramStr(4))
else:
  if paramCount() != 1:
    quit("需要传入测试动态库路径", 2)
  runTests(absolutePath(paramStr(1)))
