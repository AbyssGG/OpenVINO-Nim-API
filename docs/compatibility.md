# Compatibility

What has actually been run, and what has not. A combination appears in the
verified table only if a test was executed on it and passed.

## 0.2.4 / OpenVINO 2026.5

### 摘要与环境

当前候选固定 Runtime `2026.5.0`（build `23836`）和 GenAI `2026.5.0.0`。
本轮主机为 Windows 10 专业版 x64（`10.0.19045`）、Nim `2.2.12`、GCC
`11.1.0`，CPU 为 Intel Core i5-10210U。不是下文历史 Windows 11 主机。

Runtime 固定提交为 `f36b4c17f38cabca6d928606a1a0c996698fa5eb`；GenAI 为
`2de7224b8031aaecf173ed98ecb890dbaac5b2b4`。SDK 的 29 个 C 头文件与固定
提交逐项匹配：Runtime 18 个、GenAI 原有八个功能头文件及 `visibility.h`
与旧版逐字节一致；新增两个 TTS 头文件尚未绑定。

### 更新前隔离验证

先保留 `0.2.3` 源码及 `2026.4.1` pin，只为测试子进程设置新版 SDK 路径。
真实 build 为 `2026.5.0-23836-f36b4c17f38-releases/2026/5`；测试前后
源码 SHA256 快照一致。记录中的 `all_tests_passed=false` 保留原始失败。

| 检查 | 实际结果 |
|---|---|
| Runtime ABI / smoke | 30 / 29 项通过，ABI 使用独立缓存强制 C 重编译 |
| GenAI 声明 / ABI | 原有 150 + 3 个声明一致；三项布局/调用探针通过 |
| GenAI 无模型 smoke | 九项 × ORC/ARC 通过，153 个既有符号解析成功 |
| 单测及 Runtime 生命周期 | 320 次检查通过，ORC/ARC |
| CPU 集成矩阵 | ORC/ARC × Debug/Release，共 428 次检查通过；另有四项旧版号守卫失败 |
| 示例与安装消费 | 八个示例编译运行通过；独立安装后的消费者完成真实 CPU 推理 |

四项失败均为 `the pinned baseline is what is installed here`，断言预期
仍是 `2026.4.1`。同步/异步推理、动态形状、预处理及数值校验均通过；没有
删除版本检查或修改源码来获取通过结果。总计 828 次检查通过、四项守卫失败。

日志位于 `.nim_runtime/logs/upgrade-265-preupdate-20261203-115935/`；
`summary.json` 保存每项完整命令、退出码、失败用例及耗时，`environment.json`
保存库路径和源码摘要。它们是本地证据，不随发布源码或 Nimble 包分发。

### 更新后验收

`0.2.4` 源码分别在完整 SDK 和独立 Windows Runtime wheel 环境验收。
SDK 共 32 个命令、992 次用例检查通过；wheel 共 22 个命令、811 次用例
检查通过。次数包含不同配置下的重复用例，不代表互不重复的测试数量。
所有命令退出 `0`，四组 CPU 版本守卫均正常通过，没有预期失败例外。

| 检查 | 完整 SDK | Windows wheel |
|---|---|---|
| Runtime ABI / smoke | 30 / 29 项通过 | 30 / 29 项通过 |
| GenAI 声明 / ABI / 无模型 smoke | 150 + 3 声明一致；3 / 18 项通过 | 未执行，不混入 SDK 的 GenAI 库 |
| 单测及 Runtime 生命周期 | 320 次通过，ORC/ARC | 320 次通过，ORC/ARC |
| CPU 集成 | 432 次通过，ORC/ARC × Debug/Release | 相同矩阵 432 次通过 |
| GenAI 离线加载器 / 合同及缓冲、Handle 回归 | 16 / 144 次通过 | 本轮 wheel 阶段未重复执行 |
| 示例与安装消费 | 八个示例通过；独立消费者真实推理通过 | 八个示例通过；独立消费者真实推理通过 |
| 配置门禁 | `check`、`formatCheck`、`lint`、`releaseCheck`、CI pin 检查通过 | 使用同一份源码与 pins |

两轮 `source_unchanged`、`compatibility_ok`、`all_tests_passed` 均为 `true`，
失败命令集合均为空。安装消费报告包版本 `0.2.4`、Runtime `2026.5.0`、
`matches=true`，输出为 `@[0.0, 2.0, 0.0, 4.0]`；安装目录仅含 45 个源码
或清单元数据文件，没有运行库、模型或本地工具链。

本地日志目录分别为：

- SDK：`.nim_runtime/logs/upgrade-265-postupdate-20261203-124446/`。
- wheel：`.nim_runtime/logs/upgrade-265-postupdate-wheel-20261203-130401/`。

各目录的 `summary.json` 保存完整命令、退出码及计数；`environment.json`
保存实际库路径和源码摘要。两轮均强制重编译 Runtime ABI 探针；SDK 另行
强制重编译 GenAI ABI 探针。隔离辅助脚本可在本机重现，不属于发布包：

```powershell
. .\.nim_runtime\activate.ps1
python .nim_runtime/test_2026_5_before_update.py --post-update
python .nim_runtime/test_2026_5_before_update.py --post-update --runtime-wheel
```

本机激活入口已改为通过验收的新版 SDK；重复点加载后的版本发现及 GenAI
无模型 smoke 通过。只影响当前 shell 和子进程，旧安装保留，未修改全局 PATH。

### 制品来源与限制

Windows 完整 SDK 来自[官方稳定目录](https://storage.openvinotoolkit.org/repositories/openvino_genai/packages/2026.5/windows/openvino_genai_windows_2026.5.0.0_x86_64.zip)，
已核对同目录 `.sha256`：

```text
08315b3a2d94b2aa32a9d8bbf9e06cc2f745c87b01e2155878f790f2c2881514
```

Windows/Linux Runtime wheels 均已通过官方完整 SHA256 校验，各自的 18 个
Runtime 头文件与固定提交匹配。Linux wheel 确认提供 `libopenvino_c.so.2650`。
不可变 URL 与官方摘要保存在 `ci/install-openvino.py`；本地来源收据为
`.nim_runtime/upgrade-2026.5/wheel-validation.json`。Windows 下载经历超时
后恢复，未绕过校验。wheel 制品检查与实际执行是不同的证据。
本轮没有 Linux 执行、远程 CI、最低 Nim、Valgrind、GPU/NPU 推理或
GenAI LLM/VLM/Whisper 真模型结果；设备发现不代表硬件推理通过。

版本守卫仍只认可固定 major/minor：现在是 `2026.5`。历史 `2026.4` 的
头文件兼容证据不代表它仍被 `isSupported()` 接受；Linux 默认候选也不跨
系列回退。`requireSupportedRuntime()` 仍由调用者显式选择，不自动执行。

## 0.2.3 历史候选验证

本轮 Windows x64 使用 Nim `2.2.12`、GCC `11.1.0`、Runtime
`2026.4.1` 和 GenAI `2026.4.1.0`。版本仍是未发布候选。

- 离线合同：11 个子进程场景，覆盖 ORC/ARC × Debug/Release。
- 真实头文件：150 个固定声明和三个构造器对照，以及三项布局/回调探针。
- 真实无模型：九项 GenAI smoke，在 ORC/ARC 下执行，包含 153 个符号解析。
- 本轮完整命令、退出码及未验证项见
  [0.2.3 实施记录](next-version-assessment.md#023-本地候选实施记录)。

离线 stub 不证明原生模型生命周期；无模型 smoke 不证明推理成功。
该次本地阶段未执行最低 Nim、Linux、Valgrind、真实 GenAI 模型、GPU/NPU
或远程 CI。后续 PR #6 的 18 项必需 CI 及 main CI 已通过，Valgrind 跳过；
见[合并结果](next-version-assessment.md#023-合并结果)。下面的多主机记录
属于更早版本，不能代替当前 `0.2.4` 回归。

## Historical verification

Two historical hosts ran the original Runtime task list at the end of this
document; the new GenAI tasks were not part of that run.

| Component | Windows host | Linux host |
|---|---|---|
| Operating system | Windows 11 x86_64 | Ubuntu 26.04.1 LTS x86_64, kernel 7.0.0-34 |
| Nim | 2.2.12 | 2.2.4 (and 2.2.12 / 2.0.0 in CI) |
| OpenVINO Runtime | 2026.4.1 (wheel) and 2026.4.0 (archive) | 2026.4.1 (CI wheel) and 2026.4.0 (pip install) |
| OpenVINO build string | `2026.4.1-22982-e213a147257-releases/2026/4` and `2026.4.0-22959-99c81491cc3-releases/2026/4` | identical |
| C compiler | the one Nim 2.2.12 selects by default | gcc 15 |
| Devices | `CPU`, `GPU` (`GPU.0` Intel iGPU, `GPU.1` NVIDIA RTX 5080 dGPU), `NPU` (`Intel(R) AI Boost`) | `CPU` |
| Memory managers | ORC, ARC | ORC, ARC |
| Build modes | debug, release | debug, release |

What each check produced for `0.2.0`, the same on both hosts unless stated. The
Windows host ran OpenVINO `2026.4.0` for this round and the Linux host the
pinned `2026.4.1` wheel, so between them both runtimes were exercised:

| Check | Result |
|---|---|
| `nimble testAbi` | 30 tests, driven from a C probe compiled against the installed headers, including the `0.2.0` callback, dimension and partial-shape layouts and the three preprocessing enumerations |
| `nimble testSmoke` | 29 tests; 55 + 68 required symbols resolve against the real runtime, and the Phase 0 measurements M-01 to M-10 are pinned as regressions |
| `nimble test` | the runtime-free unit tests, including partial shapes and preprocessing plans |
| `nimble testLifecycle` | the lifetime and error-path suites, including asynchronous request and completion-queue lifetimes, under ORC and then ARC |
| `nimble testIntegration` | 106 tests in debug and 106 in release: static, dynamic and bounded inference, asynchronous inference with a 4-request × 1000-round pipeline, and every preprocessing step checked numerically |
| Async matrix | `tasync_inference` and `tasync_lifetime` pass under ORC and ARC, each in debug and release |
| `nimble testHardware` | Windows host: 61 tests per run across ORC/ARC and debug/release (244 in total) on `GPU`, `GPU.0` (`Intel(R) Graphics (iGPU)`), `GPU.1` (`NVIDIA GeForce RTX 5080 (dGPU)`) and `NPU` (`Intel(R) AI Boost`) |
| `nimble examples` | all eight examples compile and run |
| `nimble packagingCheck` | installs into a clean directory; a consumer compiled outside the checkout, without `--path:src`, runs a real inference |
| `nimble memcheck` | Linux only. valgrind: no definite leak and no invalid access on five targets: our own handle code, one inference, dynamic shapes with reshape, asynchronous inference through a completion queue, and a preprocessing plan |

All 18 C headers in OpenVINO `2026.4.1` (build `22982`, commit `e213a14`) have
identical SHA-256 digests to `2026.4.0` (build `22959`, commit `99c8149`). Both
hosts share the same upstream OpenVINO builds, so the ABI comparison is one ABI
checked against two compilers and two C libraries rather than two versions that
happen to agree. The two Nim versions differ, which is deliberate: 2.2.4 and
2.2.12 are both exercised (plus 2.0.0 in CI).

Host details worth recording because they affected a result. The Windows
installation includes `C:\Program Files (x86)\Intel\openvino_2026` (a symlink
to `openvino_2026.4.0`) and the unpacked `2026.4.1` runtime wheel, on a host
whose active code page is 936. The Linux installation is a pip wheel, which
ships only `libopenvino_c.so.2641` (in `2026.4.1`) or `libopenvino_c.so.2640`
(in `2026.4.0`) and no unversioned symlink; `candidateLibraries()` tries the
unversioned symlink first and then the versioned SONAMEs for the `2026.4`
series in descending patch order.

### Measured GPU and NPU hardware compatibility (Windows 11 x86_64)

On the Windows 11 x86_64 host, `nimble testHardware` exercises every discovered
GPU and NPU device against both OpenVINO `2026.4.1` and `2026.4.0`:

| Device ID | Reported `deviceFullName` | Blob export size | Unprofiled `profilingInfo()` | Profiled `profilingInfo()` (`[enableProfiling()]`) |
|---|---|---|---|---|
| `CPU` | `Intel(R) Core(TM) Ultra 7 270K Plus` | 2,914 bytes | 3 entries (`psNotRun`, `0 us`) | 3 entries (1 executed, `jit_avx2_f32`) |
| `GPU` / `GPU.0` | `Intel(R) Graphics (iGPU)` | 151,336 bytes | Raises `OpenVinoError` (`status = -1`) | 5 entries (2 executed) |
| `GPU.1` | `NVIDIA GeForce RTX 5080 (dGPU)` | 7,389 bytes | Raises `OpenVinoError` (`status = -1`) | 3 entries (2 executed) |
| `NPU` | `Intel(R) AI Boost` | 65,663 bytes | 0 entries (`@[]`) | 3 entries (3 executed, `Shave` / `DPU`) |

Every device above passed model compilation (from `Model` and from file path,
including non-ASCII paths), synchronous ReLU inference (positional, named, and
in-place request tensor), caller-owned zero-copy buffers via
`unsafeTensorFromPointer`, 100-iteration single-request and 200-iteration
multi-request lifetime loops under `--mm:orc` and `--mm:arc`, profiling with
`enableProfiling()`, and compiled-model blob round-tripping (`exportTo` /
`importModel`).

### Dynamic shapes and asynchronous inference on devices (0.2.0, plan item M-11)

Measured on the Windows host with OpenVINO `2026.4.0` by `nimble testHardware`,
identically under ORC/ARC and debug/release:

| Device | Unbounded `[?, 4]` | Bounded `[1..8, 4]` | Async through `CompletionQueue` | `cancel` |
|---|---|---|---|---|
| `CPU` | Batches 1, 3, 7 correct | Batches 1, 3, 7 correct; batch 9 refused | Correct (4 × 1000 pipeline) | Supported |
| `GPU` / `GPU.0` | Batches 1, 3, 7 correct | Batches 1, 3, 7 correct | 100 completions, all correct | Supported |
| `GPU.1` | Batches 1, 3, 7 correct | Batches 1, 3, 7 correct | 100 completions, all correct | Supported |
| `NPU` | **Compile refused** ("Upper bounds are not specified"); the same model reshaped to `[3, 4]` is correct | Batches 1, 3, 7 correct | 100 completions, all correct | **Not supported**: `cancel` raises `OpenVinoError`; `close` on a running request still waits safely |

A preprocessing plan converting `u8` input to the model's `f32` produced the
expected values on every device.

ThreadSanitizer could not be used on Linux: OpenVINO loads `libtbbbind` with
`RTLD_DEEPBIND`, which the sanitizer runtime refuses.

### Optional GenAI verification (0.2.2)

The separate OpenVINO GenAI `2026.4.1.0` C API was tested on Linux x86_64 with
the matching Runtime and Tokenizers libraries under ORC and ARC. Real CPU
generation succeeded with TinyLlama 1.1B INT4 and Whisper Tiny; the suite also
checks all 153 C API symbols, chat history, streaming stop/error handling,
properties, transcription chunks, scores and metrics. VLM execution against a
real model and GenAI on Windows, macOS, GPU or NPU were not tested in that
0.2.2 run. The 0.2.3 Windows no-model evidence is recorded above. See
[the GenAI guide](genai.md) for setup and scope.

## Not verified

These are not claimed. Some are expected to work and simply have not been run;
others are known to be missing.

| Combination | Status |
|---|---|
| macOS | Never run. No claim either way |
| Linux GPU and NPU | Not tested on the Linux host (which was verified on CPU only) |
| Concurrency | Only one Nim thread driving many asynchronous requests is tested. See the Threads section of `docs/ownership.md` for what is claimed and on whose authority |
| `--mm:refc` | Never run. The handle model is written for ORC and ARC; refc is not claimed |
| Nim 2.1.x | The manifest requires `>= 2.0.0`; CI runs `2.0.0` and `2.2.12`, and the Linux host ran `2.2.4` |
| OpenVINO 2026.5 的未测组合及后续版本 | 2026.5 本轮仅声明上文实测范围；后续版本未验证 |
| OpenVINO 2026.3 and earlier | Refused by design, see below |
| 32-bit targets | Never run |
| Multiple threads sharing one `InferRequest` | Not tested and not supported |

## Why 2026.4 is the floor

The package uses the non-variadic property entry points:
`ov_core_compile_model_props`, `ov_core_compile_model_from_file_props`,
`ov_core_set_properties`, `ov_compiled_model_set_properties`. The variadic forms
that older runtimes offer cannot be called safely from Nim, because a C variadic
call has no portable ABI for a caller that is not C.

`ov_core_compile_model_from_file_unicode_props` is in the same family and is
`2026.4` or newer as well.

The package does not fall back. `requireSupportedRuntime()` exists for callers
who would rather fail at startup with a clear message; it is not called
automatically, because a mismatched runtime often works and refusing to start
would be worse than letting the caller decide.

## What a version mismatch looks like

| Situation | What you see |
|---|---|
| No OpenVINO on the loader path | `OpenVinoLibraryError`, naming every library name tried and how to fix the search path |
| Library present, oneTBB missing | `OpenVinoLibraryError` distinguishing "no such file" from "the file exists but failed to load" |
| Library loads, plugins missing | `newCore()` raises `OpenVinoError`; the library alone is not enough |
| Older runtime, missing symbol | `OpenVinoLibraryError` naming the symbol that could not be resolved |
| Newer runtime, unknown element type | `OpenVinoArgumentError` saying the installed runtime is probably newer than the pinned version |

The last one is a deliberate choice. `ElementType` is a real Nim enum in the
managed layer, so an unknown value from a newer runtime is rejected at the
boundary rather than stored as an illegal enumerator that would later break `$`
and `case`.

## How OpenVINO is pinned

CI does not install a floating OpenVINO version; it installs one file whose sha256 is
written down. `ci/install-openvino.py` holds, per Tier 1 platform, the immutable
wheel URL and its published digest, downloads it, verifies the digest, deletes
the file if it does not match, and unpacks it with `zipfile`. Nothing is
installed into a Python environment and pip's dependency resolution is never
involved, because nothing in this package imports OpenVINO from Python.

The script also refuses to run if its pinned version disagrees with
`TargetOpenVinoVersion`, so CI cannot quietly test a version the library does
not claim.

Historically, the 2026.4 wheel was cross-checked against the archive: all 18 C headers
in the wheel are byte-identical to the ones recorded from the Windows archive,
so the pinned ABI does not depend on how OpenVINO was installed.

## How to re-derive this table

```shell
nimble check
nimble formatCheck
nimble lint
nimble test
nimble releaseCheck
nimble checkFixtures
nimble testAbi
nimble testSmoke
nimble testLifecycle
nimble testIntegration
nimble testHardware
nimble examples
nimble packagingCheck
nimble docs
```

On Linux, additionally:

```shell
nimble memcheck
```

`testAbi` needs `OPENVINO_INCLUDE_DIR` or `INTEL_OPENVINO_DIR`. The tasks that
load the runtime need the C API library **and** oneTBB on the loader path; on
Windows that is `runtime/bin/intel64/Release` and `runtime/3rdparty/tbb/bin`.
Missing oneTBB is the failure that looks like a missing `openvino_c.dll`.
