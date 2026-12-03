# Roadmap

This roadmap separates work that is already usable from work that needs a
design and tests. It is not a promise of a release date.

## Available in 0.2.0

Released on 2026-10-18 as `v0.2.0`.

- Dynamic and partial shapes: `Dimension`, `PartialShape`,
  `Port.partialShape`, and `Model.reshape` by input, index, name or several
  names at once; one compiled dynamic model infers several batch sizes.
- Asynchronous inference: `startAsync`, `wait`, `waitFor`, `cancel`,
  `OpenVinoBusyError`, `OpenVinoCancelledError`, and `CompletionQueue` for
  completion notification without running Nim code on OpenVINO threads.
- Layout and preprocessing: `Layout` and a declarative `PreprocessPlan`
  applied in one call, covering element type, layout, color, resize, mean,
  scale, crop, pad and channel reversal.
- Raw declarations for `ov_dimension.h`, `ov_rank.h`, `ov_partial_shape.h`,
  `ov_layout.h`, the non-variadic `ov_prepostprocess.h`, reshape and the
  asynchronous request functions, all covered by ABI probes and smoke tests.
- Verified on CPU (Windows and Linux) and on Windows GPU (`GPU.0`, `GPU.1`)
  and NPU; the NPU plugin needs bounded or static shapes and cannot cancel.

## Available in 0.1.1

- Windows x86_64 and Linux x86_64 CPU inference with OpenVINO `2026.4.1` and
  `2026.4.0`.
- Verified Windows x86_64 GPU (`GPU`, `GPU.0` Intel iGPU, `GPU.1` NVIDIA dGPU)
  and NPU (`Intel(R) AI Boost`) inference, profiling and blob export/import via
  `nimble testHardware`.
- Managed Core, Model, CompiledModel, InferRequest, Tensor, Shape and Property
  types with explicit ownership and exceptions.
- Raw declarations for the verified synchronous C ABI path.
- Runtime version/device discovery, profiling and explicit compiled-model blob
  export/import.
- ABI probes, smoke tests, lifecycle tests under ORC and ARC, debug/release
  integration and hardware tests, examples and clean-directory packaging
  checks.
- Official GitHub Releases (`v0.1.0`, `v0.1.1`) and Nimble package index entry
  (`openvino`, [nim-lang/packages #3578](https://github.com/nim-lang/packages/pull/3578)).

## Available in 0.2.2

- Optional raw bindings for all 153 symbols in the OpenVINO GenAI
  `2026.4.1.0` C headers, with lazy library loading.
- Managed LLM/chat, VLM and Whisper APIs, generation settings, JSON containers,
  streaming callbacks, results and metrics.
- Historical 0.2.2 real-model CPU validation covers LLM and Whisper on Linux
  x86_64. That run did not cover VLM or Windows/macOS/GPU/NPU GenAI.
- 在该历史基线中，图像/视频、语音合成、嵌入和重排没有对应 C 接口，未绑定。
  `2026.5` 已新增语音合成 C 接口，当前候选仍未绑定。

## 0.2.3 已合并，未发布

本补丁实现 Pipeline 调用保护、延迟关闭、字符串边界校验和分层回归，保持
现有公共类型、签名与 Runtime/GenAI 基线。Windows 无模型 GenAI 验证已执行；
本轮完整结果和未验证项见
[实施记录](next-version-assessment.md#023-本地候选实施记录)。
PR #6 的 18 项必需 CI 和合并后 main CI 已通过；Valgrind 按条件跳过。
没有创建 tag 或 Release，不把历史模型验证视为本轮执行结果。

## 0.2.4 / OpenVINO 2026.5 候选

固定 Runtime `2026.5.0` / GenAI `2026.5.0.0`，同步版本守卫、CI 制品
摘要和 Linux `.2650` 加载候选。升级前先对未修改源码执行新版 SDK 测试。
现有公共签名和八个 GenAI 功能头文件的绑定范围不变；验证结果和未测范围见
[兼容性记录](compatibility.md#024--openvino-20265)。候选尚未正式发布；
源码合并不代表发布验收完成。后续验证和工程补齐方向见
[合并前复查](next-version-assessment.md#024-合并前复查与后续修复方向)。

## Next priorities

| Area | Why it needs design work |
|---|---|
| Request pools and concurrency | Resonance/上层应用策略候选，不在 0.2.3 实现；基于 `CompletionQueue` 的请求池仍需明确共享规则并实测线程行为，核心包不反向依赖 Resonance |
| `asyncdispatch` integration | Needs evidence that waking an event loop from a non-Nim thread is safe on IOCP and epoll |
| Remote contexts | Device-specific memory ownership cannot be represented by a generic pointer |
| Mutable ports | Needed only for `reshape_by_ports` and port-based tensor binding |
| GenAI TTS | `2026.5` 已有 C API；仍需设计句柄所有权、回调、音频输出及真实模型测试，不在本轮绑定 |
| GenAI C++-only pipeline families | 图像/视频生成、嵌入和重排仍缺少对应 C 接口；见 [GenAI 指南](genai.md) |

## Non-goals

The core package will not choose a default device, download models, manage an
application cache directory, provide a CLI, or interpret model outputs. Those
features can live in downstream examples or companion packages without making
the base binding opinionated.

## How to propose work

Open an issue with the use case, the relevant OpenVINO C header and a proposed
ownership model. A pull request should include a test, documentation and an
entry in `CHANGELOG.md` when the public surface changes. See
[CONTRIBUTING.md](../CONTRIBUTING.md).
