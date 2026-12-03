# SPDX-License-Identifier: Apache-2.0

## 固定头文件的布局、常量和回调调用探针，不加载库、不证明模型推理。

import std/unittest

import openvino/raw/genai/common

{.compile: "genai_abi_probe.c".}

proc probeSize(index: cint): csize_t {.importc: "genai_probe_size", cdecl.}
proc probeAlignment(): csize_t {.importc: "genai_probe_alignment", cdecl.}
proc probeOffset(index: cint): csize_t {.importc: "genai_probe_offset", cdecl.}
proc probeConstant(index: cint): cint {.importc: "genai_probe_constant", cdecl.}
proc probeCall(callback: ov_genai_streamer_callback_fn; args: pointer):
  ov_genai_streaming_status_e {.importc: "genai_probe_call", cdecl.}

type CallbackContext = object
  expected: ov_genai_streaming_status_e
  called: bool
  textMatches: bool

proc callback(text: cstring; args: pointer): ov_genai_streaming_status_e
    {.cdecl, raises: [].} =
  # args 指向 probeCall 返回前始终存活的局部 context。
  let context = cast[ptr CallbackContext](args)
  context.called = true
  context.textMatches = $text == "ABI callback"
  result = context.expected

suite "GenAI 固定头文件 ABI 探针":
  test "四类枚举和 callback 的宽度、对齐及字段偏移":
    let sizes = [sizeof(StopCriteria), sizeof(ov_genai_chat_history_status_e),
      sizeof(ov_genai_json_container_status_e),
      sizeof(ov_genai_streaming_status_e), sizeof(ov_genai_streamer_callback)]
    for index, size in sizes:
      check probeSize(cint(index)) == csize_t(size)
    check probeAlignment() == csize_t(alignof(ov_genai_streamer_callback))
    check probeOffset(0) == csize_t(offsetOf(ov_genai_streamer_callback,
      callbackFunc))
    check probeOffset(1) == csize_t(offsetOf(ov_genai_streamer_callback, args))

  test "固定头文件的全部 GenAI 枚举值":
    let values = [EARLY, HEURISTIC, NEVER,
      OV_GENAI_CHAT_HISTORY_OK, OV_GENAI_CHAT_HISTORY_INVALID_PARAM,
      OV_GENAI_CHAT_HISTORY_OUT_OF_BOUNDS, OV_GENAI_CHAT_HISTORY_EMPTY,
      OV_GENAI_CHAT_HISTORY_INVALID_JSON, OV_GENAI_CHAT_HISTORY_ERROR,
      OV_GENAI_JSON_CONTAINER_OK, OV_GENAI_JSON_CONTAINER_INVALID_PARAM,
      OV_GENAI_JSON_CONTAINER_INVALID_JSON,
      OV_GENAI_JSON_CONTAINER_OUT_OF_BOUNDS, OV_GENAI_JSON_CONTAINER_ERROR,
      OV_GENAI_STREAMING_STATUS_RUNNING, OV_GENAI_STREAMING_STATUS_STOP,
      OV_GENAI_STREAMING_STATUS_CANCEL]
    for index, value in values:
      check probeConstant(cint(index)) == value

  test "C 按头文件调用约定传递文本、用户参数和三种返回状态":
    for status in [OV_GENAI_STREAMING_STATUS_RUNNING,
                   OV_GENAI_STREAMING_STATUS_STOP,
                   OV_GENAI_STREAMING_STATUS_CANCEL]:
      var context = CallbackContext(expected: status)
      check probeCall(callback, addr context) == status
      check context.called
      check context.textMatches
