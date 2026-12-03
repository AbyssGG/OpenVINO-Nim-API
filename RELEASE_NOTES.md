# OpenVINO Nim API 0.2.4

Unreleased OpenVINO baseline-upgrade candidate. No tag or downloadable
release artifacts exist for this version.

## Summary

Runtime moves to `2026.5.0` (build `23836`), with GenAI `2026.5.0.0`.
CI pins official Windows/Linux cp312 wheel URLs and SHA256 digests; loader
candidates and version checks are updated together. Minimum Nim `2.0.0`,
primary Nim `2.2.12` and public call signatures remain unchanged.

## Verification and limitations

Before the update, the new complete SDK ran in isolation against unchanged
`0.2.3` source and the `2026.4.1` pin: 828 checks passed, while each of four
CPU configurations failed its old-version guard. All inference checks passed;
this was not an all-green post-update run. After the update, independent SDK
acceptance passed 32 commands/992 checks and Windows wheel acceptance passed
22 commands/811 checks. All commands exited `0`, without version-guard
exceptions. Official full digests and headers of both CI wheels matched.

PR #7 and merged main CI subsequently passed, adding Linux Runtime and
minimum Nim compile/unit evidence. These are separate from the local runs;
see [compatibility](docs/compatibility.md#remote-ci-and-merge-results).

The original 18 Runtime C headers and eight GenAI functional headers are
byte-identical to the previous baseline. GenAI retains 150 fixed declarations
and three constructor adapters, not the complete new C API:
`speech_generation_config.h` and `text2speech_pipeline.h` remain unbound.
New-baseline GPU/NPU, GenAI models, minimum Nim native inference and Valgrind
remain unverified. No models were downloaded and Resonance was not changed;
historical CI is not counted as verification of this candidate.

## 0.2.3 historical stability candidate

PR #6 merged the source as `2700501` on main; it was not formally released.
The following preserves that round's Runtime `2026.4.1` / GenAI `2026.4.1.0`
scope and evidence.

### Summary and scope

The patch preserves public call compatibility while adding GenAI Pipeline
reentry rejection, deferred close during synchronous callbacks and two-stage
string validation. Generic Handle ownership remains shared-alias and
idempotent-close based. Runtime `2026.4.1`, GenAI `2026.4.1.0`, minimum Nim
`2.0.0` and primary Nim `2.2.12` are unchanged. It adds no device policy or
model download and does not modify Resonance.

### Verification

The patch adds real-header ABI probes, independent stub lifetime contracts
and declaration comparison, and extends native no-model and real-model tests.
Executed, compile-only and unexecuted checks are distinguished in the
[0.2.3 implementation record (Chinese)](docs/next-version-assessment.md#023-本地候选实施记录).
Historical `0.2.2` Linux model results do not prove this patch's model tests.

### Limitations and release conditions

- GenAI callbacks are supported only synchronously on the calling thread;
  a Pipeline cannot be shared across threads.
- Config/history/images must remain open and unchanged during generation.
- Deferred close cannot complete if the native call never returns;
  `close()` does not automatically request STOP/CANCEL.
- String result validation cannot prevent native out-of-bounds writes.
- Local acceptance did not run minimum Nim, Linux/Valgrind, models or GPU/NPU.
  Remote CI evidence belongs to its exact candidate commit, not local runs.
- `clang-format` was not found; CI has no version pin and C formatting tool
  checks were not executed.
- Local acceptance used a source archive. Formal archives, tags and release
  publication were not performed. Commits, merges, `releaseCheck` and tool
  self-tests do not by themselves establish release readiness.

## 0.2.2 historical release notes

This release adds optional GenAI support and fixes correctness issues in the
community-maintained Nim bindings for the OpenVINO Runtime and GenAI C APIs.

### 0.2.2 Added

- Raw declarations for all 150 fixed-signature functions in OpenVINO GenAI
  `2026.4.1.0` C headers, tracking of all 153 C symbols, and a C adapter for
  the three variadic pipeline constructors.
- Managed LLM text/chat generation, synchronous streaming, VLM generation,
  Whisper transcription, generation settings, JSON/chat history, results and
  performance metrics.
- Lazy GenAI library loading and a C adapter for its variadic pipeline
  constructors. Core `import openvino` continues to work without GenAI installed.
- Real-model integration tests for LLM and Whisper under ORC and ARC.
- Correct handling of an empty stop-string list and embedded NUL strings.

### 0.2.2 Fixes

- Report request-returned tensor storage ownership as unknown unless the
  runtime contract guarantees ownership.
- Reject embedded NUL characters across GenAI inputs instead of silently
  truncating strings at the C boundary.
- Carry forward the 0.2.1 fixes: reject tensor byte copies containing Nim
  references, validate negative shape dimensions even with zero dimensions,
  reject embedded NUL in existing C-bound strings, and guard long timeout
  deadline arithmetic.

### 0.2.2 Compatibility

The package targets OpenVINO Runtime `2026.4.1` and GenAI `2026.4.1.0`, and
requires Nim `2.0.0` or newer. Real GenAI execution was tested on Linux x86_64
CPU for LLM and Whisper. VLM, Windows/macOS, GPU and NPU GenAI remain unverified.
This release covers the upstream GenAI **C API**; C++-only image/video
generation, speech generation, embeddings and reranking are outside its scope.
See [the compatibility matrix](docs/compatibility.md) and [GenAI guide](docs/genai.md).

For the complete change list, see [CHANGELOG.md](CHANGELOG.md).
