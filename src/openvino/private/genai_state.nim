# SPDX-License-Identifier: Apache-2.0

## GenAI Pipeline 的共享同步调用状态；不提供跨线程同步。
## 活跃调用持有此状态，close 立即逻辑关闭，原生释放延迟到调用退出。

import ../errors
import handles

type PipelineState*[T] = ref object
  ## 仅供 Pipeline 内部使用，别名共享活跃和关闭状态。
  handle: Handle[T]
  active: bool
  closeRequested: bool

type PipelineRelease[T] = proc (native: ptr T)
  {.nimcall, raises: [CatchableError].}

proc newPipelineState*[T](native: ptr T; release: PipelineRelease[T];
                          label: string): PipelineState[T] =
  ## 接管成功构造的非空原生对象，继续使用通用 Handle 释放。
  PipelineState[T](handle: newHandle[T](native, ReleaseProc[T](release), label))

proc isClosed*[T](state: PipelineState[T]): bool =
  ## 逻辑关闭立即对所有别名可见，包括尚未释放的活跃调用。
  state == nil or state.closeRequested or state.handle.isClosed()

proc releaseHandle[T](state: PipelineState[T]) {.raises: [].} =
  # invariant: 构造器只接收 PipelineRelease；它最多抛 CatchableError，
  # 通用 Handle 已容纳该异常。此处只收紧效果，不改变通用 Handle 合同。
  {.cast(raises: []).}:
    state.handle.close()

proc close*[T](state: PipelineState[T]) {.raises: [].} =
  ## 不等待、不抛错；活跃调用由 finishCall 完成唯一一次释放。
  if state != nil:
    state.closeRequested = true
    if not state.active:
      state.releaseHandle()

proc beginCall*[T](state: PipelineState[T]): ptr T =
  ## 返回仅在当前调用内借用的指针；调用方必须 finally 配对退出。
  if state.isClosed():
    raiseClosedError("GenAI pipeline")
  if state.active:
    raiseArgumentError("this GenAI pipeline is already executing a call")
  result = state.handle.native()
  state.active = true

proc finishCall*[T](state: PipelineState[T]) {.raises: [].} =
  ## 仅由成功 beginCall 的调用方执行；不在 C 回调中释放原生对象。
  state.active = false
  if state.closeRequested:
    state.releaseHandle()
