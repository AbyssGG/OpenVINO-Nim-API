# Roadmap

This is the single source for current priorities and acceptance criteria.
It distinguishes completed, unverified, unimplemented and design-stage work;
it does not promise a release or date. The
[assessment archive (Chinese)](next-version-assessment.md) preserves historical
reasoning; [compatibility](compatibility.md) records executed checks.
Neither maintains a separate current backlog.

## Official C API alignment

The binding aims for a 1:1 mapping to the pinned official Runtime and GenAI
C APIs wherever the Nim FFI can represent them correctly. Upstream headers
and C binding contracts, not the C++ or Python APIs, define the target.

- Preserve raw symbol names, enum values, parameter order, pointer depth,
  struct layout, calling conventions and native return codes.
- Preserve documented ownership, buffer and callback contracts. Where Nim
  cannot express a C qualifier or ABI safely, record the limitation and test
  the adapter; do not silently substitute a different contract.
- Audit every official declaration as directly bound, adapter-backed,
  unbound or intentionally excluded with a reason. Report managed coverage
  separately; a convenience wrapper is not a substitute for a raw binding.
- Prioritize the declaration inventory (A2) and unbound official C API
  families before new abstractions. TTS, remote contexts, mutable ports and
  other gaps need individual ABI and lifetime checks, not blanket deferral
  merely because the managed API does not currently use them.
- Keep managed safety and convenience optional and documented. They may
  return Nim values or raise exceptions, but are not themselves literal C
  declarations. Request pools, scheduling and application policies remain
  outside the core binding.

This is a development objective, not a claim of full coverage. The existing
GenAI constructor adapter still accepts at most 16 string property pairs;
that restriction and excluded Runtime variadic forms remain explicit in
[the coverage contract](c-api-coverage.md). No API is changed by this roadmap.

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
- That historical baseline had no C API for image/video generation, speech
  synthesis, embeddings or reranking. `2026.5` adds speech synthesis C APIs,
  which remain unbound in the current candidate.

## 0.2.3 merged, unreleased

This patch adds Pipeline call guards, deferred close, string validation and
layered regression tests without changing public signatures or the baseline.
Windows no-model GenAI checks ran; see the
[implementation record (Chinese)](next-version-assessment.md#023-本地候选实施记录)
for results and omissions. All 18 required PR #6 checks and the merged main
CI passed; Valgrind was conditionally skipped. No tag or Release was created.
Historical model tests are not results for this patch.

## 0.2.4 / OpenVINO 2026.5 candidate

The candidate pins Runtime `2026.5.0` and GenAI `2026.5.0.0`, preserving public
signatures and the 153 symbols from the original eight GenAI functional
headers. New TTS APIs remain unbound.
[PR #7](https://github.com/AbyssGG/OpenVINO-Nim-API/pull/7) merged as `5c45e90`;
all 18 required checks and the merged main CI passed. The candidate remains
unreleased. Merging source is not release acceptance.

### Completed assessment items

The table consolidates historical U1–U10 items and the pre-merge assessment.
[Original estimates (Chinese)](next-version-assessment.md#建议更新清单) remain
historical evidence, not new release commitments.

| Source | Completed scope | Remaining boundary |
|---|---|---|
| U1–U3 | Isolated toolchain and Runtime, offline GenAI loader, C bridge argument limits, declaration comparison, ABI probes and local native smoke | Declarations and layout do not prove real-model behaviour |
| Offline U4; U9 contracts and metadata | Reentry guards, deferred close, string capacity contracts, offline lifetime regressions and baseline documentation merged | Native model and memory evidence remains R1 |
| Linux / minimum Nim items from the 0.2.4 assessment | Linux Runtime ABI, smoke, CPU integration, examples and installed consumer passed; minimum Nim compilation, unit tests and offline GenAI contracts passed | Excludes minimum Nim native inference, GenAI models and Valgrind |

Commits, commands, results and omissions are recorded in
[compatibility](compatibility.md#remote-ci-and-merge-results). The completed
Linux / minimum Nim scope is not pending work; baseline changes still require
rerunning those checks.

## Next priorities

No high-confidence merge blocker introduced by the baseline upgrade was
identified. These are verification and engineering tasks, not a list of
confirmed defects. Official API alignment adds A2 and the coverage gaps below
to the binding workstream without cancelling R1–R4.

| ID / priority | Direction | Status and prerequisite | Historical source |
|---|---|---|---|
| R1 / P1 | Real-model GenAI callback and result lifetimes | Unverified; needs approved models, inputs and matching SDK | Native U4, U5, U6 |
| R2 / P2 | Native no-model GenAI CI | Unimplemented; pin complete SDK source and digest | Native no-model part of U7 |
| R3 / P2 | Pinned C formatter and check-only gate | Unimplemented; agree on a tool version | 0.2.4 assessment and release-tool limitations |
| R4 / P2 | Separate opt-in GenAI examples | Unimplemented; uses R1 model paths, outside default Runtime examples | U8 |

[Additional candidates](#additional-assessment-directions) extend this list;
they do not authorize implementation of every item.

### R1: Real-model GenAI callback and result lifetimes

- Evidence: [streaming callbacks](../src/openvino/genai.nim) use stack context.
  [Shared state](../src/openvino/private/genai_state.nim) and
  [offline contracts](../tests/genai/offline/tgenai_contract.nim) cover reentry and
  deferred release, but stubs do not prove native callback or result lifetimes.
- Work: use approved models to verify callback threads and timing, STOP/CANCEL,
  handler exceptions, alias close and reentry rejection. Do not download
  models automatically or expand the supported threading contract.
- Acceptance: under ORC/ARC, callbacks stop before native return and deferred
  release occurs once. Results and metrics obey ownership contracts. Record
  long-loop and memory checks separately from a single successful generation.
- Remaining scope: Windows LLM/Whisper, non-ASCII model paths and VLM image
  lifetimes. Pin model revisions, inputs, settings and stable assertions;
  record each tested Pipeline separately, without marking untested ones passed.

### R2: Native no-model GenAI CI

- Evidence: [CI](../.github/workflows/ci.yml) runs offline GenAI loader and
  contract checks. Native declarations, ABI and smoke rely on local SDK runs;
  the Runtime wheel cannot replace a complete GenAI SDK.
- Work: pin official SDK sources and SHA256; configure headers and libraries
  for declaration comparison, `testGenAiAbi` and `testGenAiSmoke`. Keep the
  import-without-GenAI check; distribute no SDK binaries in source or Nimble.
- Acceptance: on a clean runner, compare 150 declarations and three
  constructors, force ABI recompilation, resolve 153 symbols and run no-model
  smoke. Missing libraries, symbols and wrong digests must fail. Record SDK
  versions and actual paths; this does not prove real-model inference.
- Model CI from U7 follows R1 approval of licensing, sources and resources.
  Use controlled manual or scheduled jobs with pinned revisions and digests;
  missing prerequisites are not passes, and ordinary PRs do not fetch models.

### R3: Pinned C formatter and check-only gate

- Evidence: [release checks](../CONTRIBUTING.md#pre-release-checks) and the
  [style guide](../STYLE_GUIDE.md) record the missing `clang-format` version
  pin. Nim `formatCheck` does not check handwritten C adapters or ABI probes.
- Work: pin one version and add local and CI check-only entry points using
  `.clang-format`. Keep mechanical formatting separate from behaviour changes.
- Acceptance: reproducible output, deliberate format drift fails, and checks
  do not rewrite source. Retain the release limitation until this is done.

### R4: Separate opt-in GenAI examples

- Evidence: historical U8 remains open. Default `nimble examples` collects and
  runs examples; adding a model-dependent program there changes prerequisites.
- Work: provide an opt-in entry point with explicit local model arguments,
  verified R1 paths and explicit cleanup. Do not download models.
- Acceptance: default examples still use only Runtime and bundled fixtures.
  The opt-in task diagnoses missing models and records configured runs with
  their model and memory manager.

### Additional assessment directions

These candidates follow inspection of source, tests and documentation. P1
covers priority verification or binding work; P2 covers engineering
improvements; P3 needs usage, platform or ownership evidence first. No new
runtime result or support claim is implied.

| ID / suggested priority | Direction | Status and benefit |
|---|---|---|
| A1 / P2 | Runtime loader failure matrix and deployment diagnostics | Extend existing checks for missing libraries, symbols and dependencies |
| A2 / P1 | Official C declarations and symbol coverage audit | Inventory Runtime and all pinned GenAI headers, then close raw gaps |
| A3 / P2 | Randomized boundary tests and controlled native memory checks | Supplement fixed inputs and call-sequence cases |
| A4 / P2 | Cold-start, steady-state and tensor-copy benchmarks | Establish comparable performance evidence |
| A5 / P2 | Incremental compatibility verification | Minimum Nim native inference and new-baseline hardware runs first |
| A6 / P3 | Lazy first-call and independent-object concurrency contracts | Distinguish independent objects from unsupported handle sharing |
| A7 / P3 | String and packed low-bit tensor access | Map official storage contracts before designing managed views |
| A8 / P3 | Owner-backed CPU zero-copy convenience | Optional managed design, not an official C API coverage requirement |
| A9 / P2 | Documentation anchors and executable examples | Detect stale references and snippets |

#### A1: Runtime loader failure matrix and deployment diagnostics

- Evidence: the [Runtime loader](../src/openvino/raw/loader.nim) has catchable
  errors and diagnostics; [library tests](../tests/unit/runtime/tlibrary.nim) mainly
  cover names and message text. Do not duplicate existing
  [GenAI loader tests](../tests/genai/offline/tgenai_loader.nim).
- Acceptance: isolated fixtures cover missing libraries, functions, data
  symbols, explicit-path non-fallback, wrong architecture, damaged files,
  missing dependencies and plugins. Assert error type, paths and failure
  stage; importing without a library must still work. File existence alone
  does not establish a dependency failure. Test SDK and wheel layouts
  separately, retaining diagnostic redaction.

#### A2: Official C declarations and symbol coverage audit

- Evidence: the [coverage contract](c-api-coverage.md) lists headers and
  exclusions. The [comparison tool](../tools/check_genai_headers.py) covers
  only eight GenAI functional headers, not Runtime or the new TTS headers.
- Acceptance: inventory every declaration in the pinned Runtime and GenAI
  C headers. Distinguish direct bindings, adapter-backed calls, unbound APIs
  and explicit exclusions. Track managed coverage separately. Compare names,
  return types, parameter order, pointer depth, by-value structs, enum values,
  callbacks, platform conditions and data symbols; record C qualifiers that
  Nim cannot express. Mutated signatures or missing symbols must fail, and
  unknown declarations must not be silently ignored. Retain compiler ABI
  probes and native smoke: textual agreement alone proves neither.
- Follow-up: use the inventory to order official API gaps below. Record each
  adapter's restrictions and its reason; never count a bounded adapter as
  unrestricted 1:1 coverage.

#### A3: Randomized boundary tests and controlled native memory checks

- Evidence: [Shape tests](../tests/unit/runtime/tshape.nim), string capacity and Handle
  tests use fixed cases; input combinations and call sequences can be added.
- Acceptance: fixed seeds cover dimensions, integer limits, NUL, returned
  capacities, close and reentry sequences; retain minimized failing inputs.
  Start with pure Nim validators and controlled C stubs, limiting memory and
  time. Never pass random invalid pointers into the real SDK. Optional
  ASan/UBSan runs must identify instrumented components; stub success neither
  proves third-party binaries safe nor replaces R1 native-model evidence.

#### A4: Cold-start, steady-state and tensor-copy benchmarks

- Evidence: the [profiling example](../examples/profiling.nim) demonstrates one
  inference, not a statistical baseline. The
  [symbol-loading ADR](decisions/0001-symbol-loading.md) requires measurement.
- Acceptance: separate loading/compilation, first inference, warm latency,
  throughput and copying. Pin model, input, device, threads, build mode and
  ORC/ARC; report sample counts and percentiles. Bundled fixtures measure
  wrapper overhead, not representative model performance. Archive shared-CI
  results before imposing calibrated thresholds. A8 requires this evidence.

#### A5: Incremental compatibility verification

- Evidence: [compatibility](compatibility.md#remote-ci-and-merge-results)
  distinguishes minimum Nim compilation from native inference; new-baseline
  GPU/NPU and Valgrind remain unverified.
- Acceptance: first run ABI, smoke, CPU inference and installed-consumer tests
  with Nim `2.0.0`. Rerun hardware and memory checks when approved environments
  exist, recording drivers, plugins and limits. Reuse existing tasks; old
  hardware results and skips do not count as new-baseline passes.
- Later: establish official C artifacts, plugins and runners before exploring
  macOS/ARM64 ABI and inference. Library-name candidates do not establish
  support. Do not relax guards, install drivers or fetch models implicitly.

#### A6: Lazy first-call and independent-object concurrency contracts

- Evidence: Runtime and [GenAI loaders](../src/openvino/raw/genai/loader.nim)
  keep process-wide handles and symbol caches. The
  [thread contract](ownership.md#threads) leaves sharing unverified, and
  native last-error storage has global-state limits.
- Acceptance: isolate concurrent first resolution, preloaded calls and
  per-thread objects. Check cache initialization, error attribution and
  release ordering before selecting synchronization. Platform loader reference
  counts alone do not prove cache safety. Do not close in-use handles or
  expand shared Pipeline/InferRequest support. Record incompatible thread
  detectors as limitations, not successful runs.

#### A7: String and packed low-bit tensor access

- Evidence: generic [Tensor copying](../src/openvino/tensor.nim) rejects
  variable-width, sub-byte and Nim-managed-reference types. The
  [coverage contract](c-api-coverage.md#deliberately-deferred) defers string
  views; enum presence does not establish a safe access API.
- Acceptance: first map official construction and access contracts, then
  define encoding, lengths, release rules and bit order separately for strings
  and packed data. Fixed-vector round trips cover empty, boundary and invalid
  inputs. Do not byte-copy Nim strings or treat I4/U4 as ordinary byte arrays.
  Storage access does not imply quantized computation support. New managed
  representations need an ADR; raw coverage is assessed separately under A2.

#### A8: Owner-backed CPU zero-copy convenience

- Evidence: safe construction copies data; `unsafeTensorFromPointer` borrows
  external storage. The [borrowing contract](ownership.md#borrowed-views-into-tensor-storage)
  requires lifetime, address stability, capacity and alignment guarantees.
- Acceptance: consider an optional owner/borrow token only if A4 shows value.
  A strong reference cannot prevent a growing `seq` from moving. Cover reshape,
  aliases, request binding, active async requests and other native references
  under ORC/ARC. Storage must outlive every use; otherwise keep the explicit
  unsafe interface. GPU surfaces remain remote-context work. This helper is
  not required for 1:1 C API alignment and must not delay missing raw bindings.

#### A9: Documentation anchors and executable examples

- Evidence: the [Markdown checker](../tools/mdcheck.nim) checks file links and
  the English README's minimal example, but not anchors or every code block.
- Acceptance: check Chinese and repeated-heading anchors, cross-file fragments
  and English/Chinese getting-started examples. Classify runnable, compile-only
  and illustrative snippets. Report the file and block for failures; preserve
  historical version context instead of compiling old APIs against new ones.
  GenAI examples retain R4's opt-in boundary, with no model download in lint.

#### Suggested order and limits

Prioritize A2 for official API alignment, alongside R1 for existing native
behaviour. Follow the inventory with independently verified raw additions;
A1 and A9 can proceed without models or hardware. A3–A5 add evidence as tools
and devices permit. A6 needs verification; A7–A8 managed designs must not
replace or delay raw coverage. These are candidates, not release promises.
This documentation update implements no binding and adds no runtime result.

### Official C API gaps to assess

These are coverage candidates, not implemented features. A2 establishes the
exact declaration inventory and order. Raw bindings require faithful ABI and
ownership documentation; managed promotion is a separate decision.

| Official C API family | Required assessment |
|---|---|
| GenAI TTS | Bind `speech_generation_config.h` and `text2speech_pipeline.h` only after checking declarations, constructor ABI, handles, output tensors and callback contracts; model behaviour needs separate evidence |
| Remote contexts | Inventory `ov_remote_context.h`, device-specific properties and tensor ownership; preserve native contracts without generic-pointer safety claims |
| Mutable ports | Map `ov_output_port_t`, port release, `reshape_by_ports` and port-based tensor access; existing name/index wrappers do not count as coverage |
| String tensors and cache-encryption callbacks | Inventory official declarations and storage/callback contracts; keep raw ABI distinct from optional managed representations |
| Shutdown and device-version lists | Audit process-wide teardown and multi-result release; lack of managed demand alone is not a reason to omit raw coverage |
| Variadic forms | Record every excluded form and non-variadic alternative; any bridge must document ABI tests and limits, without silently claiming unrestricted coverage |

### Optional abstractions and upstream limits

| Area | Boundary |
|---|---|
| Request pools and concurrency | Downstream application or Resonance policy; needs sharing rules and measurements, with no reverse dependency from this package |
| `asyncdispatch` integration | Optional adapter; requires evidence for waking IOCP/epoll from a non-Nim thread |
| Owner-backed zero-copy views | Optional managed convenience under A8, not a new official C API |
| GenAI C++-only families | Image/video generation, embeddings and reranking have no matching C API in the pinned scope; do not invent C++ bridges to claim C coverage; see the [GenAI guide](genai.md) |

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
