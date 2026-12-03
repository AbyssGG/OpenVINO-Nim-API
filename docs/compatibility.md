# Compatibility

What has actually been run, and what has not. A combination appears in the
verified table only if a test was executed on it and passed.

## 0.2.4 / OpenVINO 2026.5

### Summary and environment

The candidate pins Runtime `2026.5.0` (build `23836`) and GenAI `2026.5.0.0`.
Local SDK/wheel acceptance used Windows 10 Pro x64 (`10.0.19045`), Nim
`2.2.12`, GCC `11.1.0` and an Intel Core i5-10210U. This is not the historical
Windows 11 host below.

The pinned Runtime commit is `f36b4c17f38cabca6d928606a1a0c996698fa5eb`; GenAI
is `2de7224b8031aaecf173ed98ecb890dbaac5b2b4`. All 29 SDK C headers match
those commits. The 18 Runtime headers, eight original GenAI functional
headers and `visibility.h` are byte-identical to the previous baseline.
The two new TTS headers remain unbound.

### Isolated validation before the update

The `0.2.3` source and `2026.4.1` pin were retained; only test subprocesses
received the new SDK paths. The actual build was
`2026.5.0-23836-f36b4c17f38-releases/2026/5`. Source SHA256 snapshots matched
before and after testing; `all_tests_passed=false` preserves the failures.

| Check | Actual result |
|---|---|
| Runtime ABI / smoke | 30 / 29 passed; isolated cache forced C recompilation for ABI |
| GenAI declarations / ABI | Original 150 + 3 declarations matched; three layout/call probes passed |
| GenAI no-model smoke | Nine checks under each of ORC/ARC passed; 153 existing symbols resolved |
| Unit tests and Runtime lifetimes | 320 successful checks, ORC/ARC |
| CPU integration matrix | ORC/ARC × Debug/Release: 428 successful checks and four old-version guard failures |
| Examples and installed consumer | Eight examples compiled and ran; independently installed consumer completed real CPU inference |

All four failures were `the pinned baseline is what is installed here`, still
expecting `2026.4.1`. Synchronous/asynchronous inference, dynamic shapes,
preprocessing and numerical checks passed. No version assertion was removed
and no source was edited to obtain success: 828 checks passed and four guards
failed.

Logs are in `.nim_runtime/logs/upgrade-265-preupdate-20261203-115935/`.
`summary.json` records commands, exit codes, failed cases and durations;
`environment.json` records library paths and source digests. These are local
receipts, not distributed release or Nimble package files.

### Acceptance after the update

The `0.2.4` source was tested separately with the complete SDK and an isolated
Windows Runtime wheel. The SDK passed 32 commands and 992 case executions;
the wheel passed 22 commands and 811 executions. Counts include repeated
cases across configurations, not distinct tests. Every command exited `0`;
all four CPU version guards passed, with no expected-failure exception.

| Check | Complete SDK | Windows wheel |
|---|---|---|
| Runtime ABI / smoke | 30 / 29 passed | 30 / 29 passed |
| GenAI declarations / ABI / no-model smoke | 150 + 3 declarations matched; 3 / 18 checks passed | Not run; no SDK GenAI library mixed into the wheel environment |
| Unit tests and Runtime lifetimes | 320 passed, ORC/ARC | 320 passed, ORC/ARC |
| CPU integration | 432 passed, ORC/ARC × Debug/Release | Same matrix, 432 passed |
| Offline GenAI loader / contract, buffer and Handle regressions | 16 / 144 passed | Not repeated in the wheel phase |
| Examples and installed consumer | Eight examples and independent consumer inference passed | Eight examples and independent consumer inference passed |
| Configuration gates | `check`, `formatCheck`, `lint`, `releaseCheck` and CI pin checks passed | Same source and pins |

Both runs report `source_unchanged`, `compatibility_ok` and
`all_tests_passed` as `true`, with no failed commands. The installed consumer
reported package `0.2.4`, Runtime `2026.5.0`, `matches=true` and output
`@[0.0, 2.0, 0.0, 4.0]`. Its installation contained only 45 source/manifest
files, without runtimes, models or local toolchains.

Local log directories:

- SDK: `.nim_runtime/logs/upgrade-265-postupdate-20261203-124446/`.
- Wheel: `.nim_runtime/logs/upgrade-265-postupdate-wheel-20261203-130401/`.

Each `summary.json` records commands, exit codes and counts; each
`environment.json` records actual library paths and source digests. Both runs
forced Runtime ABI recompilation; the SDK run also rebuilt the GenAI ABI
probe. These local reproduction helpers are not part of the release package:

```powershell
. .\.nim_runtime\activate.ps1
python .nim_runtime/test_2026_5_before_update.py --post-update
python .nim_runtime/test_2026_5_before_update.py --post-update --runtime-wheel
```

The local activation entry now selects the accepted SDK. Version discovery
and GenAI no-model smoke passed after repeated dot-sourcing. Changes affect
only the current shell and children; old installations and global PATH remain
unchanged.

### Remote CI and merge results

[PR #7](https://github.com/AbyssGG/OpenVINO-Nim-API/pull/7), candidate commit
`0a5583be1813e2da7cf2b430f32ad47bcafcca5f`, passed all 18 required CI checks
and merged normally as `5c45e90c990d11a4002c90ff7f5ade07d7d71c68`. The merged
main CI also completed successfully. No tag or Release was created.

- [Candidate CI](https://github.com/AbyssGG/OpenVINO-Nim-API/actions/runs/47046138417).
- [Merged main CI](https://github.com/AbyssGG/OpenVINO-Nim-API/actions/runs/47046669981).

| Executed scope | Actual result and boundary |
|---|---|
| Linux `ubuntu-24.04` / Windows `windows-2022` Runtime | Pinned `2026.5.0` wheel; ABI, smoke, ORC/ARC lifetimes, Debug/Release CPU integration, examples and independent installed consumer passed; native tasks use Nim `2.2.12` |
| Nim `2.0.0` / `2.2.12` | Public entry-point Debug/Release compilation and unit tests passed on both platforms; primary Nim also has ARC jobs |
| Offline GenAI regressions | Loader and call contracts passed, internally covering ORC/ARC × Debug/Release; not native SDK loading or model execution |
| Static and documentation tasks | Formatting, style, layering, Markdown, fixtures, metadata and API documentation builds passed |
| Valgrind | Conditionally skipped, not counted as passed |

This adds Linux Runtime and minimum Nim evidence absent from local runs. It
does not prove minimum Nim native inference, new-baseline GPU/NPU, GenAI
models or native GenAI CI. Current work is listed only in the
[roadmap](roadmap.md#next-priorities).

### Artifact sources and limitations

The complete Windows SDK came from the
[official stable directory](https://storage.openvinotoolkit.org/repositories/openvino_genai/packages/2026.5/windows/openvino_genai_windows_2026.5.0.0_x86_64.zip).
Its adjacent `.sha256` matched:

```text
08315b3a2d94b2aa32a9d8bbf9e06cc2f745c87b01e2155878f790f2c2881514
```

Windows/Linux Runtime wheels passed full official SHA256 verification, and
all 18 headers in each matched the pinned commit. The Linux wheel supplies
`libopenvino_c.so.2650`. Immutable URLs and digests are in
`ci/install-openvino.py`; the local receipt is
`.nim_runtime/upgrade-2026.5/wheel-validation.json`. The Windows download
resumed after a timeout without bypassing verification. Artifact inspection
and actual execution are separate evidence.

The local phase did not run Linux or minimum Nim. Later remote evidence is
recorded above, not retroactively counted as local execution. New-baseline
GPU/NPU, GenAI LLM/VLM/Whisper models, minimum Nim native inference and
Valgrind remain unverified. Device discovery does not prove inference.

The version guard accepts only the pinned major/minor, now `2026.5`.
Historical `2026.4` header compatibility does not mean `isSupported()` still
accepts it; Linux defaults do not fall back across series.
`requireSupportedRuntime()` remains an explicit caller choice, not automatic.

## 0.2.3 historical candidate verification

The Windows x64 run used Nim `2.2.12`, GCC `11.1.0`, Runtime `2026.4.1` and
GenAI `2026.4.1.0`. The version remained an unpublished candidate.

- Offline contracts: 11 subprocess scenarios, ORC/ARC × Debug/Release.
- Real headers: 150 fixed declarations, three constructors and three
  layout/callback probes.
- Native no-model checks: nine GenAI smoke tests under ORC/ARC, including
  resolution of 153 symbols.
- Commands, exit codes and omissions are in the
  [0.2.3 implementation record (Chinese)](next-version-assessment.md#023-本地候选实施记录).

Offline stubs do not prove native model lifetimes; no-model smoke does not
prove inference. That local phase did not run minimum Nim, Linux, Valgrind,
GenAI models, GPU/NPU or remote CI. Later, all 18 required PR #6 checks and
main CI passed, with Valgrind skipped; see the
[merge record (Chinese)](next-version-assessment.md#023-合并结果). The multi-host
records below concern earlier versions, not current `0.2.4` regressions.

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
| Untested OpenVINO 2026.5 combinations and later versions | Only the measured 2026.5 scope above is claimed; later versions are unverified |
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
