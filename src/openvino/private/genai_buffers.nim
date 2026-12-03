# SPDX-License-Identifier: Apache-2.0

## 校验 GenAI 两阶段字符串读取的容量合同，不负责解释原生状态码。
## getter 必须先检查其原生状态；本模块无法阻止原生代码越界写。

import ../errors

type CheckedStringGetter* = proc (buffer: cstring; size: ptr csize_t)
  {.closure.}
  ## 同步填充或测量；失败时抛出调用方原有异常。

proc readGenAiString*(getter: CheckedStringGetter; operation: string): string =
  ## 成功结果含一个终止符；返回 Nim 拥有的文本，不保留原生借用。
  var size: csize_t = 0
  getter(nil, addr size)
  if size == 0:
    return ""
  if size > csize_t(high(int)):
    raiseArgumentError(operation & ": string capacity exceeds int: " & $size)
  let capacity = size
  result = newString(int(capacity))
  # 使用非零哨兵，避免未写入终止符被 newString 的零初始化掩盖。
  for index in 0 ..< result.len:
    result[index] = '\x7f'
  getter(result.cstring, addr size)
  if size == 0 or size > capacity:
    raiseArgumentError(operation & ": invalid string size " & $size &
      ", capacity " & $capacity)
  if result[int(size) - 1] != '\0':
    raiseArgumentError(operation & ": missing NUL at size " & $size &
      ", capacity " & $capacity)
  result.setLen(int(size) - 1)
