# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project
follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

Two kinds of change are tracked separately, because the Nim package version
and the OpenVINO runtime baseline evolve independently:

- **Nim API** changes to this package's own public surface.
- **OpenVINO compatibility** changes to the pinned runtime and header
  baseline.

## Unreleased

### Documentation and developer checks

- Classify formal test sources by component and prerequisites: Runtime,
  GenAI, package metadata and tooling unit groups; separate Runtime/GenAI
  ABI probes and offline/native GenAI tests. Preserve task names and cases,
  update imports and fixture paths, and document placement in `tests/README.md`.
- Restore English prose in maintained guides, keep Chinese records and DEVLOG
  regions explicit, and add a language-boundary regression guard to Markdown
  lint. Consolidate current priorities in the roadmap.
- Make near-1:1 official C API alignment the binding objective, with declaration
  auditing before optional managed abstractions. No binding is added here.

## 0.2.4 — Unreleased candidate

### OpenVINO compatibility

- Update Runtime to `2026.5.0` (build `23836`) and GenAI to `2026.5.0.0`,
  including CI wheel URLs/SHA256, version checks, Linux `2650` library
  candidates and deployment documentation.
- Test the new SDK in isolation against unchanged `0.2.3` source first:
  828 checks passed; four failed only on the old-version guard. Real CPU
  inference, GenAI no-model paths, examples and installed consumers passed.
  After updating, all 32 SDK and 22 independent Windows wheel acceptance
  commands passed, as did official wheel digests and header comparison.
  See [compatibility](docs/compatibility.md).
- Retain the 18 Runtime and eight original GenAI functional headers without
  signature changes. New TTS C APIs remain unbound; the 153 symbols describe
  the original subset, not full coverage of the new baseline.
- Preserve public signatures, ownership contracts and Nim requirements;
  perform no model download or formal release.

## 0.2.3 — Merged, unreleased

### Nim API stability

- Share active-call state across three GenAI Pipeline types. Reject reentrant
  generation, transcription, chat and configuration through objects or aliases
  before entering C. Callback close takes effect logically at once and frees
  the native object once after C returns.
- Preserve `CatchableError` → STOP → `GenAiCallbackError` conversion in four
  streaming overloads. Unclosed objects become callable again after native
  failures, missing symbols or callback exceptions.
- Validate `int` capacity, returned size and trailing NUL in two-stage string
  reads. Preserve native status errors without automatic retries. Return-value
  checks cannot prevent native out-of-bounds writes.
- Correct Handle release-order comments and add reentrant-release and
  no-retry-after-failure regressions without changing ownership.
- Preserve public types, signatures, default devices and import paths;
  do not modify Resonance.

### Verification and compatibility

- Add `testGenAiContract`: independent stubs cover three Pipelines, four
  streaming overloads, callback close/reentry, error recovery and
  result/metrics release counts across memory managers and build modes.
- Add `testGenAiAbi` for four enum families and callback layout/invocation
  against pinned real headers. A separate tool compares 150 fixed functions
  and three constructors, with no signature differences found.
- Extend native no-model smoke with Whisper settings and independent
  history/JSON lifetimes. Add real-model lifetime/callback regressions,
  compiled but not counted as successful inference in that round.
- Retain Runtime `2026.4.1`, GenAI `2026.4.1.0`, minimum Nim `2.0.0` and
  primary Nim `2.2.12`. See the
  [implementation record (Chinese)](docs/next-version-assessment.md#023-本地候选实施记录)
  for results and omissions.
- Adopt Google technical writing conventions; metadata checks include both
  READMEs and release notes. Later, all 18 required PR #6 checks and merged
  main CI passed, with Valgrind skipped. Merge commit: `2700501`; no tag,
  archive or formal release artifact was created.

### Carried-forward stability and developer checks

- Exclude generated `.qoder` content from Markdown scanning while retaining
  strict project and other hidden-directory checks; add temporary-tree tests.
- Add `nimble testGenAiLoader`: isolated subprocesses cover missing libraries,
  missing symbols, retries, compile-time precedence and explicit-path
  non-fallback under ORC/ARC and Debug/Release, integrated into CI.
- Add offline C adapter tests for ordering/counts at 0–16 property pairs,
  output/status forwarding, rejection of 17 pairs and embedded NULs, plus
  argument validation for all three managed Pipelines.
- Split native no-model checks into `nimble testGenAiSmoke`, extending config
  and JSON/history close/failure paths. `nimble testGenAi` still runs smoke
  before real-model tests.
- The first changes retained `0.2.2` at that stage and now belong to the
  `0.2.3` candidate, without OpenVINO/GenAI baseline changes. Offline probes
  do not prove native inference or complete upstream C ABI verification.

## 0.2.2

Release focused on the optional OpenVINO GenAI C API and remaining correctness
fixes.

### Nim API

- Added 150 fixed-signature raw declarations from the OpenVINO GenAI
  `2026.4.1.0` C headers, tracked all 153 C symbols, and added a managed API
  for LLM text and chat generation, VLM, Whisper, generation settings,
  JSON/chat containers, results, synchronous streaming callbacks and
  performance metrics. Raw declarations are available from
  `openvino/raw/genai`; importing `openvino` does not load the optional GenAI
  library.
- Added a private C adapter for the three variadic pipeline constructors. It
  forwards at most 16 string property pairs without a Nim C-varargs ABI.
- Added GenAI loader configuration, runtime and model setup documentation, and
  real-model LLM and Whisper integration checks under ORC and ARC.
- Reject embedded NUL characters in GenAI model paths, device names, prompts,
  JSON, settings and pipeline properties before passing strings to C.
- Clear an empty stop-string list through a non-null sentinel pointer required
  by the upstream C implementation.
- Report request-returned tensor storage ownership as unknown rather than
  incorrectly claiming OpenVINO owns a potentially caller-provided buffer.
  `storageOwnership` distinguishes unknown, OpenVINO-owned and caller-owned;
  `ownsStorage` returns true only when ownership is known.

### OpenVINO compatibility

- GenAI declarations target OpenVINO GenAI `2026.4.1.0`, paired with Runtime
  `2026.4.1`. Real LLM and Whisper generation was verified on Linux x86_64
  with CPU; VLM, Windows/macOS, GPU and NPU GenAI execution remain unverified.
- The scope is the complete pinned GenAI C API. C++-only image/video
  generation, speech generation, embeddings and reranking are not exposed.

## 0.2.1

Patch release with correctness and memory safety fixes.

### Nim API

- Reject tensor copies involving types that contain Nim-managed references.
  Raw byte copies of these values can corrupt ownership and memory.
- Reject negative shape dimensions even when another dimension is zero.
- Reject embedded NUL characters in C-bound names, properties, device names
  and paths instead of silently truncating them.
- Avoid a deadline overflow when a completion queue has a long timeout.

## 0.2.0

Released on 2026-10-18 as
[`v0.2.0`](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.2.0).

### Nim API

- Added asynchronous inference: `InferRequest.startAsync`, `wait`,
  `waitFor(Duration): bool` (a timeout returns `false`) and `cancel`, and
  `CompletionQueue` (`newCompletionQueue`, `attach`, `next`, `pending`,
  `capacity`, `close`) for completion notification. The only callback
  OpenVINO calls is a package-internal trampoline that runs no Nim runtime
  code; users cannot register Nim callbacks
  ([ADR 0003](docs/decisions/0003-async-completion.md)).
- Added `OpenVinoBusyError` (`REQUEST_BUSY`) and `OpenVinoCancelledError`
  (`INFER_CANCELLED`), both subtypes of `OpenVinoError`, raised wherever those
  statuses occur, so existing `except OpenVinoError` handlers keep working.
- Changed `InferRequest.close` and its destructor to be safe on a running
  request: cancel where the device supports it, wait, then release.
- Added `Dimension`, `PartialShape` and their constructors (`staticDim`,
  `dynamicDim`, `boundedDim`, `atLeastDim`, `initPartialShape`,
  `dynamicRankShape`), `Port.partialShape`, `Port.isDynamic`, and
  `Model.reshape` by single input, index, name, or several names in one atomic
  call. A scalar or dynamic-rank reshape is refused because the C API would
  silently produce `[?]`
  ([ADR 0004](docs/decisions/0004-partial-shape-representation.md)).
- `Port.shape` on a dynamic port still raises `OpenVinoError`; its message now
  points to `partialShape`.
- Added `Layout` (`initLayout`), `ColorFormat`, `ResizeAlgorithm`,
  `PaddingMode`, the declarative `PreprocessPlan` with chained builders, and
  `applyPreprocessing`, which builds a new `Model` and modifies the source
  model as OpenVINO does ([ADR 0005](docs/decisions/0005-preprocessing-api.md)).
- `import openvino` now also exports `Duration`, `initDuration`, `Option`,
  `isSome`, `isNone` and `get`, as needed for `waitFor` and `next`.
- Added raw declarations for `ov_dimension.h`, `ov_rank.h`,
  `ov_partial_shape.h`, `ov_layout.h`, the 39 non-variadic functions of
  `ov_prepostprocess.h`, `ov_port_get_partial_shape`, four reshape functions,
  the asynchronous request functions with `ov_callback_t`, and six single-port
  tensor accessors. The variadic color-format setter is not bound.
- Added fixtures `relu_dyn_x4_f32.xml`, `relu_bounded_f32.xml` and
  `relu_1x3x4x4_f32.xml`; tests `tpartial_shape`, `tpreprocess_plan`,
  `tdynamic_shape`, `tasync_inference`, `tpreprocess` and `tasync_lifetime`;
  M-series runtime regressions in `tsmoke_runtime`; new ABI probe suites; and
  examples `dynamic_shape.nim`, `async_infer.nim` and `preprocess.nim`.
- `nimble lint` now rejects `varargs` in the raw layer and allocation, strings,
  `echo` and exceptions in the completion trampoline. `nimble memcheck` also
  covers the dynamic-shape, asynchronous and preprocessing examples.
  `nimble testHardware` covers dynamic shapes, asynchronous inference and
  preprocessing on GPU and NPU.

### OpenVINO compatibility

- No baseline change: OpenVINO `2026.4.1`, compatible with `2026.4.0`.
- Measured and documented upstream behaviour the API works around: the
  partial-shape constructors reject `{0, -1}`; reshape turns rank 0 and a
  dynamic rank into `[?]`; `wait_for` reports a timeout on a never-started
  request; preprocessing `build` modifies the source model.
- Measured on hardware: the Intel NPU plugin refuses unbounded dynamic
  dimensions (bounded ones work) and does not support cancellation.

## 0.1.1

Released on 2026-10-18 as
[`v0.1.1`](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.1.1).

### Nim API

- Added `tests/hardware/thardware_inference.nim` and `nimble testHardware` to
  verify GPU and NPU compatibility across `--mm:orc` and `--mm:arc` in both
  debug and release builds (model compilation from `Model` and path, non-ASCII
  model paths, positional/named/in-place input binding, caller-owned external
  buffers via `unsafeTensorFromPointer`, 100x single-request and 200x
  multi-request lifetime loops, profiling with and without `enableProfiling()`,
  and compiled-model blob round-tripping).
- Extended Linux `candidateLibraries()` in `src/openvino/private/library.nim`
  to try the unversioned symlink first, followed by the pinned patch SONAME
  (`libopenvino_c.so.2641`) and earlier verified patches in the `2026.4` series
  (`libopenvino_c.so.2640`), so pip installations of both `2026.4.1` and
  `2026.4.0` load out of the box on Linux.
- Updated `nimble packagingCheck` to seed an empty local package list in the
  isolated Nimble directory and run the external consumer through `nim c -r`,
  removing network and relative-path execution issues on Windows.
- Changed the human-readable project title to `OpenVINO Nim API` while keeping
  the public repository name `OpenVINO-Nim-API` and release prefix
  `openvino-nim` unchanged.
- Updated the development-plan evidence with the final `v0.1.0` workflow,
  commit and independently verified published checksums.

### OpenVINO compatibility

- Updated the pinned baseline to OpenVINO `2026.4.1` (upstream tag `2026.4.1`,
  release commit `e213a14`, build `22982`) and verified that all 18 C headers
  in `2026.4.1` have identical SHA-256 digests to `2026.4.0`.
- Verified end-to-end compatibility on Windows 11 x86_64 (Nim 2.2.12) against
  both OpenVINO `2026.4.1` and `2026.4.0` across `CPU` (`Intel(R) Core(TM)
  Ultra 7 270K Plus`), `GPU` / `GPU.0` (`Intel(R) Graphics (iGPU)`), `GPU.1`
  (`NVIDIA GeForce RTX 5080 (dGPU)` via OpenCL), and `NPU` (`Intel(R) AI
  Boost`), and documented plugin differences in `profilingInfo()` when
  `enableProfiling()` is not set.
- Updated `ci/install-openvino.py` to pin the `2026.4.1` build `22982` Linux
  and Windows wheels by immutable URL and SHA-256.

## 0.1.0

Released on 2026-09-25 as
[`v0.1.0`](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.1.0).

The release also includes the English-first README and Chinese companion,
generated API pages, community health files, the manual Pages workflow, strict
release-date validation, and the four checksummed source assets.

### Nim API

- Added the `openvino` Nimble package with `import openvino` as its stable
  entry point. The entry point exports managed API only and never re-exports
  the raw C ABI layer.
- Added `openvino/version` as the single source of truth for the package
  version, the minimum supported Nim version and the pinned OpenVINO
  baseline. The Nimble manifest repeats parser-compatible literals and
  `nimble releaseCheck` verifies that they cannot drift from this module.
- Added the error hierarchy: `OpenVinoError` carrying the operation name, the
  numeric status, the stable status description and the native detail captured
  at the moment of failure, plus `OpenVinoLibraryError`,
  `OpenVinoVersionError` and `OpenVinoArgumentError`. Argument mistakes are
  refused in Nim before entering the C layer.
- Added the handle model. Every managed type owns exactly one native handle
  behind a shared `ref`, offers an idempotent `close()`, refuses use after
  close with a message naming the type, and keeps a destructor as a backstop
  for an abandoned handle rather than as the normal release path.
- Added `Core` with device discovery, `readModel`, `compileModel` from a
  `Model` or from a path, `importModel` from a blob, and per-device
  properties. No default device, no fallback after a failure, no implicit
  cache and no directory creation.
- Added `Model` and `Port` with input and output counts, names, element types,
  shapes and a dynamic-shape query. Port indices are range-checked before
  conversion to `csize_t`.
- Added `CompiledModel` with properties, `createInferRequest` and `exportTo`
  for an explicit blob. Export and import are separate operations; there is no
  entry point that decides between compiling and importing for you.
- Added `InferRequest` with positional and by-name input binding, output
  tensors, a synchronous `infer`, and `profilingInfo` returning Nim-owned
  copies.
- Added `Shape` and `ElementType`. A shape is validated when built, so a
  negative dimension or an element count that would overflow `int64` is
  rejected once rather than at some later call. `ElementType` is a real Nim
  enum, and a value an installed runtime reports that this build does not know
  is refused at the boundary instead of stored as an illegal enumerator.
- Added `Tensor` with three constructors separated by ownership:
  `newTensor` for OpenVINO-allocated storage, `tensorFrom` for a checked copy
  of Nim data, and `unsafeTensorFromPointer` for a caller-owned buffer. Typed
  access checks element width and refuses sub-byte types rather than rounding
  a byte size.
- Added `Property` with `enableProfiling`, `cacheDirectory`,
  `inferenceThreadCount`, `streamCount` and `logLevel`. Keys are resolved from
  the runtime's own exported symbols rather than written as string literals.
- **Fixed** the Linux library search, which could not find a pip-installed
  OpenVINO. The only Linux candidate name was `libopenvino_c.so`; a pip wheel
  ships `libopenvino_c.so.2640` as its SONAME with no unversioned symlink, so
  the package raised `OpenVinoLibraryError` against a complete, working
  installation. Two candidates are now tried, unversioned first, and the
  versioned suffix is derived from `TargetOpenVinoMajor`, `TargetOpenVinoMinor`
  and the new `TargetOpenVinoPatch` so it cannot go stale. `nimble releaseCheck`
  asserts all three components against `TargetOpenVinoVersion`.
- The Linux loader hint now says that a pip installation keeps its libraries in
  `<site-packages>/openvino/libs` and ships no unversioned name, which is the
  case most likely to look like a missing installation.
- `openvino/core` imports `private/paths` only under `when defined(windows)`.
  Everything it needs from that module is Windows-only, so the unconditional
  import made every Linux and macOS build report an unused import.
- Non-ASCII model paths on Windows go through OpenVINO's wide-character entry
  points, so the result cannot depend on the process's active code page.
  Measured: `2026.4` also accepts UTF-8 through the narrow entry point on a
  host with code page 936, so this is insurance against an undocumented
  behaviour rather than a fix for a reproduced failure.

### OpenVINO compatibility

- Established `2026.4.0` as the first verified baseline, pinned to upstream
  tag `2026.4.0` and release commit `99c8149`.
- Declared no compatibility with `2026.3`, `2027.x` or any patch release
  that has not been verified end to end.

### Project

- Added the Apache-2.0 `LICENSE` file. Previously the license was declared
  only in package metadata.
- Added `NOTICE`, recording how this package relates to the OpenVINO C headers
  and why no upstream text is copied: what the raw layer reproduces is the set
  of names and numbers an ABI consists of, which a binding cannot differ from
  and still be a binding. It also states that no third-party source is bundled
  and that the runtime is loaded at run time and never shipped.
  `nimble releaseCheck` requires both `LICENSE` and `NOTICE` to exist.
- Added the full CI workflow: nine jobs covering static checks, unit tests, the
  ABI comparison, the runtime smoke test, lifetimes under ORC and ARC, CPU
  inference in debug and release, examples plus a packaging consumption test,
  documentation, and a scheduled valgrind job. Six of them run on both
  Windows and Linux.
- Every third-party GitHub Action is pinned to a commit SHA rather than a tag,
  with the tag it corresponded to recorded beside it.
- Updated `actions/checkout`, `actions/setup-python` and
  `actions/upload-artifact` to their Node.js 24 releases after GitHub warned
  that the previous Node.js 20 actions were deprecated. The new versions stay
  pinned to full commit SHAs.
- Added `ci/install-openvino.py`, which installs OpenVINO for CI from an
  immutable wheel URL verified against a published sha256, on both platforms
  from one implementation. It refuses to run if its pinned version disagrees
  with `TargetOpenVinoVersion`, so CI cannot test a version the library does
  not claim.
- Added `ci/collect-diagnostics.py`, uploaded on failure by every job that
  needs a runtime. It reports the platform, the OpenVINO layout and what the
  runtime sees through this package's own `list_devices` example. It never
  dumps the environment: values are printed only for an allowlist of path and
  version variables, everything else appears as a name and a length, and
  anything whose name suggests a credential is withheld entirely.
- Added the release workflow and `ci/release-archive.py`. The archive base name
  is derived from the package version, an explicitly supplied release date and
  the pinned OpenVINO version; the date has no default and the runner's clock is
  never read. Archives come from `git archive`, are read back to check that they
  contain exactly one top-level directory and no runtime or model files, carry
  `.sha256` sidecars that are re-verified, and are built twice and compared to
  show they are reproducible from a commit. A manual run is a dry run;
  `contents: write` is granted only to the publishing job, which only a pushed
  tag can reach.
- Completed the tag-triggered publish job. It downloads only the four archives
  and checksum sidecars produced by the verified archive job, validates their
  exact names and count, then creates or idempotently updates the GitHub
  Release from `RELEASE_NOTES.md`. It still never creates a tag or publishes a
  Nimble package.
- Added `nimble packagingCheck`, `nimble memcheck` and `nimble releaseArchive`.
- `nimble lint` now requires every `cast` in `src` and `examples` to have an
  invariant written within ten lines above it. The first version of the rule
  looked three lines back and reported every site that was in fact documented,
  because a real invariant takes several sentences; that is recorded next to
  the rule.
- Added `README.md`, `CONTRIBUTING.md`, `STYLE_GUIDE.md`, `.editorconfig`,
  `.clang-format` and `.gitignore`.
- Added `docs/resonance-audit.md` recording the audit of the Resonance
  prototype this package replaces, including the ABI defects that must not
  be carried forward.
- Added `nimble format`, `formatCheck`, `lint`, `test`, `docs` and
  `releaseCheck` tasks, plus a blocking CI workflow for Windows x86_64 and
  Linux x86_64.
- Added `tools/mdcheck.nim`, a Nim implementation of the mechanically
  checkable Markdown rules, wired into `nimble lint` so documentation style
  is enforced without adding a non-Nim toolchain dependency. It also requires
  the README's Nim example to be the same code as `examples/minimal.nim`, which
  `nimble examples` compiles and runs, so the first thing a reader tries cannot
  rot.
- Added `nimble testLifecycle`, running the lifetime and error-path suites
  under both ORC and ARC, because a destructor that fires at a different time
  is exactly the kind of difference that turns into a double free.
- Added `nimble testIntegration`, running the CPU inference suite in debug and
  release. Release changes bounds checking and object layout, which is where an
  ownership mistake starts behaving differently.
- Added `nimble examples`, which compiles **and runs** every example. An
  example that builds but fails at run time is worse than none, because it
  looks like a working reference.
- Added `nimble checkFixtures`, plus `tools/sha256.nim` and
  `tools/fixturecheck.nim`. The checker verifies its own SHA-256 implementation
  against published FIPS 180-4 vectors, then recomputes every digest recorded
  in `tests/fixtures/README.md` and fails on an undocumented fixture or a
  documented file that is absent. It exists because the first digest written
  into that file had never been computed and was wrong.
- Added `tests/unit/tlibrary.nim`, covering the shared-library version suffix,
  the per-platform candidate list and its order, and the text of both
  diagnostics. It needs no runtime, so a wrong library name fails on every
  platform's CI rather than only where OpenVINO is installed.
- Added `tests/fixtures/relu_1x4_f32.xml`, a hand-written IR model computing
  `max(0, x)` over shape `[1, 4]`. Hand-written so the licence is unambiguous,
  the expected output is obvious by inspection, and reproducing it needs no
  tooling. ReLU rather than an identity model, because an identity model cannot
  distinguish "inference ran" from "the output happens to hold the input".
- Added `examples/minimal.nim`, `list_devices.nim`, `sync_infer.nim`,
  `tensor_basics.nim` and `profiling.nim`. All use the public managed API only.
- Added `.gitattributes` declaring `* text=auto eol=lf`. The LF requirement
  now travels with the repository instead of depending on each contributor's
  `core.autocrlf` setting, which would otherwise produce CRLF working trees
  that fail `nimble lint`.
- Package metadata is declared as literals in `openvino.nimble` rather than
  derived from `openvino/version.nim` at manifest evaluation time. Nimble
  copies the manifest into the installed package, where `srcDir` has been
  flattened, so reading a file under `src/` broke `nimble install` for every
  consumer. `nimble releaseCheck` asserts each literal against the version
  module instead, and rejects any manifest that reads files while being
  evaluated.
- `openvino.nimble` excludes the Resonance prototype from installation via
  `skipDirs` and `skipFiles`, so the installed package cannot hand a consumer
  the prototype binding. The exclusions are removed when `src/resonance` is
  deleted.
- Added `openvino/raw` as the explicit entry point for the C ABI layer, with
  modules for common, error, property, shape, node, model, tensor, compiled
  model, infer request, core and the symbol loader. Bindings cover the
  synchronous `0.1.0` surface and no variadic entry point.
- Added `nimble testSmoke`, which loads a real runtime and checks the library
  load, 55 required symbols, every bound property key, the runtime version,
  Core lifetime, device enumeration and the by-value shape regression.
- The OpenVINO library loader reports a missing library and a missing symbol
  as `OpenVinoLibraryError` with a diagnostic naming the platform, the expected
  OpenVINO version, the names tried and how to fix the search path. It
  distinguishes a file that is absent from one that exists but cannot be
  loaded, because the latter means a dependency such as the bundled oneTBB is
  missing and needs a different fix.

### Removed

- Removed the Resonance prototype: `src/resonance/`, `src/resonance.nim`,
  `examples/basic_infer.nim` and `perf_count_wrapper.c`. The wrapper bridged
  MinGW to MSVC varargs so profiling could be enabled; the non-variadic
  `ov_compiled_model_set_properties` together with the exported
  `ov_property_key_enable_profiling` data symbol replaces it. The prototype
  remains available from the `archive/resonance-before-openvino-nim` tag.
- Removed the `skipDirs` and `skipFiles` install exclusions, which existed only
  to keep the prototype out of the installed package.

- Added `openvino/raw/common`, binding `ov_status_e` and `ov_element_type_e`
  from the pinned `2026.4.0` headers. Both are `cint` aliases with constants
  rather than Nim enums, so a value the runtime returns and the binding does
  not know stays representable instead of becoming an illegal enum value.
- Added a C ABI probe and the `nimble testAbi` entry point. The probe is
  compiled against the pinned headers and linked into the test, so every
  comparison is against a value the C compiler produced. The task fails with
  an explicit message when the headers cannot be found, and never skips.
- Added the `-d:openvinoLib=...` compile-time option, which overrides the
  name or full path of the OpenVINO C API library. It changes only which file
  is opened, never an API signature, and it is not a way to target an
  OpenVINO version other than the pinned baseline.

### Documentation

- Added `DEVLOG.md`, a bilingual English and Chinese development log recording
  decisions, measurements and overturned assumptions. `tools/mdcheck.nim`
  requires the file to exist and requires both language halves to carry the
  same number of entries, so one half cannot silently fall behind.
- Added `docs/c-api-coverage.md`, recording the pinned `2026.4.0` headers with
  their checksums and classifying every C entry point as bound, planned or out
  of scope, together with its ownership and by-value facts.
- Added `docs/decisions/0001-symbol-loading.md`, recording why the raw layer
  resolves symbols explicitly instead of using Nim's `dynlib` pragma.
- Added `docs/decisions/0002-handle-model.md`, recording why handles are shared
  `ref` objects rather than non-copyable value types: a copy that slipped
  through a value type would produce two owners of one pointer, and the `ref`
  makes a double free inexpressible.
- Added `docs/ownership.md`, listing per function what is owned, borrowed or
  static, which function releases it, how long it is valid, and the order in
  which a last-error message must be read and released.
- Added `docs/architecture.md`, describing the two layers, the direction of
  every dependency, where the boundary conversions live, what is deliberately
  absent and which task enforces each of those rules.
- Added `docs/compatibility.md`, separating combinations that were actually run
  from those that were not. Linux, macOS, GPU, NPU and `--mm:refc` are listed
  as unverified rather than claimed.
- Added `docs/troubleshooting.md`, ordered by how early each failure happens.
  It leads with the oneTBB search path, which is the dependency that makes a
  present `openvino_c.dll` look missing.
- Added `docs/resonance-migration.md`, mapping the prototype's API onto this
  one, listing the three behaviours that were deliberately not carried over,
  and naming the ABI defects the rewrite fixed.
- Added `tests/fixtures/README.md`, recording each fixture's format, shapes,
  computation, checksum, origin and licence, and the exact expected output for
  the input the tests use.
