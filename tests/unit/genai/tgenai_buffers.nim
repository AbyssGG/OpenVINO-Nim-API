# SPDX-License-Identifier: Apache-2.0

## 离线缓冲区合同测试；getter 仅写声明容量内的字节，不模拟原生推理。

import std/[strutils, unittest]

import openvino/errors
import openvino/genai
import openvino/private/genai_buffers

proc readProbe(measured, returned: csize_t; payload: string): string =
  readGenAiString(proc (buffer: cstring; size: ptr csize_t) =
    if buffer == nil:
      size[] = measured
    else:
      doAssert size[] == measured
      doAssert csize_t(payload.len) <= measured
      # 容量已校验；仅复制 payload 的字节，保留未写区域的哨兵。
      if payload.len > 0:
        copyMem(buffer, payload.cstring, payload.len)
      size[] = returned, "probe")

suite "GenAI 字符串容量合同":
  test "测量为零时不执行填充":
    var calls = 0
    let value = readGenAiString(proc (buffer: cstring; size: ptr csize_t) =
      inc calls
      doAssert buffer == nil
      size[] = 0, "empty")
    check value == ""
    check calls == 1

  test "保留空字符串、UTF-8 和内嵌 NUL，只移除最后一个终止符":
    check readProbe(1, 1, "\0") == ""
    let value = "你好"
    check readProbe(csize_t(value.len + 1), csize_t(value.len + 1),
      value & "\0") == value
    check readProbe(4, 4, "a\0b\0") == "a\0b"

  test "填充可合法缩短结果":
    check readProbe(8, 3, "ok\0") == "ok"

  test "不可表示的测量大小在分配前拒绝":
    expect OpenVinoArgumentError:
      discard readProbe(csize_t(high(int)) + 1, 0, "")

  test "成功填充返回零或超过容量时拒绝":
    for returned in [0.csize_t, 5.csize_t]:
      try:
        discard readProbe(4, returned, "ok\0")
        check false
      except OpenVinoArgumentError as error:
        check "probe" in error.msg
        check "capacity 4" in error.msg
        check $returned in error.msg

  test "缺少或未写入 NUL 时拒绝":
    expect OpenVinoArgumentError:
      discard readProbe(3, 3, "abc")
    expect OpenVinoArgumentError:
      discard readProbe(3, 3, "ab")

  test "测量和填充的原有异常对象及状态不被替换":
    for failAt in [1, 2]:
      var calls = 0
      let original = newException(GenAiError, "native failure")
      original.operation = "native probe"
      original.status = -17
      try:
        discard readGenAiString(proc (buffer: cstring; size: ptr csize_t) =
          inc calls
          if calls == failAt:
            raise original
          size[] = 3, "probe")
        check false
      except GenAiError as error:
        check error == original
        check error.status == -17
        check error.operation == "native probe"
      check calls == failAt
