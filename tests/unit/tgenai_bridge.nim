# SPDX-License-Identifier: Apache-2.0

## 离线检查私有适配器到 C varargs 的实参传递，不替代上游头文件 ABI 检查。
## C 探针只读入参并返回静态标记，不实现 GenAI，也不分配原生资源。

import std/unittest

import openvino/errors
import openvino/private/genai_bridge

{.emit: """
#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

static int probe_calls = 0;
static size_t probe_count = 0;
static int probe_marker = 0;

static int probe_create(const char* model, const char* device, size_t count,
                        void** output, ...) {
  va_list args;
  size_t i;
  int valid = strcmp(model, "model") == 0 && strcmp(device, "CPU") == 0;
  ++probe_calls;
  probe_count = count;
  if (count > 32 || count % 2 != 0) return -1;
  va_start(args, output);
  for (i = 0; i < count / 2; ++i) {
    char key[32];
    char value[32];
    snprintf(key, sizeof(key), "key%u", (unsigned)i);
    snprintf(value, sizeof(value), "value%u", (unsigned)i);
    if (strcmp(va_arg(args, const char*), key) != 0) valid = 0;
    if (strcmp(va_arg(args, const char*), value) != 0) valid = 0;
  }
  va_end(args);
  *output = &probe_marker;
  return valid ? -17 : -1;
}

void* probe_create_address(void) { return (void*)probe_create; }
void* probe_output_address(void) { return &probe_marker; }
int probe_call_count(void) { return probe_calls; }
size_t probe_argument_count(void) { return probe_count; }
""".}

proc probeAddress(): pointer {.importc: "probe_create_address", cdecl.}
proc probeOutput(): pointer {.importc: "probe_output_address", cdecl.}
proc probeCalls(): cint {.importc: "probe_call_count", cdecl.}
proc probeCount(): csize_t {.importc: "probe_argument_count", cdecl.}

type ProbeHandle = object

suite "GenAI C 适配器离线边界":
  test "0 到 16 对属性依序传递，数量乘二，保留输出指针和失败状态":
    for count in 0 .. 16:
      var properties: seq[(string, string)] = @[]
      for index in 0 ..< count:
        properties.add(("key" & $index, "value" & $index))
      var output: ptr ProbeHandle = nil
      let before = probeCalls()
      let status = createGenAiPipeline(probeAddress(), "model", "CPU",
                                       properties, addr output)
      check status == -17
      check probeCalls() == before + 1
      check probeCount() == csize_t(count * 2)
      check cast[pointer](output) == probeOutput()

  test "第 17 对属性在进入 C 前拒绝，输出不变":
    var output: ptr ProbeHandle = nil
    let before = probeCalls()
    expect OpenVinoArgumentError:
      discard createGenAiPipeline(probeAddress(), "model", "CPU",
        newSeq[(string, string)](17), addr output)
    check probeCalls() == before
    check output == nil

  test "模型、设备、属性键和值中的 NUL 均在进入 C 前拒绝":
    for entry in [("model\0suffix", "CPU", "key", "value"),
                  ("model", "CPU\0suffix", "key", "value"),
                  ("model", "CPU", "key\0suffix", "value"),
                  ("model", "CPU", "key", "value\0suffix")]:
      var output: ptr ProbeHandle = nil
      let before = probeCalls()
      expect OpenVinoArgumentError:
        discard createGenAiPipeline(probeAddress(), entry[0], entry[1],
          [(entry[2], entry[3])], addr output)
      check probeCalls() == before
      check output == nil
