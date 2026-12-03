# Contributing

Thanks for helping with `openvino-nim`. This document covers how to build,
check and submit changes. Read [STYLE_GUIDE.md](STYLE_GUIDE.md) before
writing code, and
[OPENVINO_NIM_0.1_DEVELOPMENT_PLAN.md](OPENVINO_NIM_0.1_DEVELOPMENT_PLAN.md)
for the phase-by-phase scope of `0.1.0`.

## Prerequisites

| Component | Requirement | Needed for |
|---|---|---|
| Nim | 2.0.0 or newer; 2.2.12 is the pinned primary version | everything |
| OpenVINO Runtime | Pinned to `2026.5.0` | ABI, integration and example tasks |
| OpenVINO C headers | Matching Runtime `2026.5.0`; optional GenAI `2026.5.0.0` | regenerating bindings, ABI probes |
| `clang-format` | Configuration in `.clang-format`; CI version pin and tool check pending | handwritten C |

Unit tests, linting and formatting do not require OpenVINO. Tasks that do
require it fail with an explicit message naming the missing prerequisite.
They never skip silently and report success.

## Everyday commands

```shell
nimble check         # Nimble's own package validation
nimble lint          # style, whitespace and layering checks
nimble format        # rewrite handwritten Nim with the pinned nimpretty
nimble formatCheck   # fail if anything is not already formatted
nimble test          # unit tests, no OpenVINO runtime required
nimble testGenAiLoader # offline loader checks, no runtime or model
nimble testGenAiContract # call/release contracts, ORC/ARC x Debug/Release
nimble docs          # generate API docs into build/docs
nimble releaseCheck  # verify version metadata consistency
```

`nimble check` is Nimble's built-in package validation and cannot be
overridden by a task of the same name. Strict compiler checking
(`nim check --styleCheck:error`) therefore runs inside `nimble lint`.

### Runtime and release tasks

These entry points are available in the current task set. Tasks that need an
OpenVINO installation fail with an explicit prerequisite message instead of
silently reporting a skip as a pass:

| Task | Introduced with |
|---|---|
| `nimble testAbi` | C ABI probe |
| `nimble testSmoke` | runtime symbol smoke test |
| `nimble testLifecycle` | CPU lifecycle and error paths |
| `nimble testIntegration` | CPU inference closed loop |
| `nimble testGenAiAbi` | Layout, enum and callback probes against pinned headers; no library loading |
| `nimble testGenAiSmoke` | Native GenAI no-model checks, ORC/ARC |
| `nimble testGenAi` | Smoke and real LLM/Whisper CPU inference, ORC/ARC |
| `nimble examples` | runnable public examples |
| `nimble packagingCheck` | clean-directory package consumer |
| `nimble releaseArchive` | release packaging dry run |

`testGenAiAbi` uses `OPENVINO_GENAI_INCLUDE_DIR`, falling back to
`OPENVINO_INCLUDE_DIR` only when unset. Invalid explicit paths or missing
functional headers fail. `CPATH`/`INCLUDE` pass the path to the C compiler.
Run declaration comparison separately:

```shell
python tools/check_genai_headers.py /path/to/runtime/include
```

The tool compares types and pointer depth for 150 declarations and three
constructors across the eight bound headers. It excludes the two new TTS
headers in `2026.5` and does not replace layout probes, dynamic symbol
resolution or real-model tests.

Follow the [technical writing rules](STYLE_GUIDE.md#technical-writing) and
[language boundaries](STYLE_GUIDE.md#documentation-language-boundaries).
Review evidence levels, historical scope, prerequisites and unverified paths;
passing Markdown checks is not a complete writing review. Mark candidates as
unreleased, without speculative dates or artifact links.

## Before you open a change

1. `nimble formatCheck` passes with a zero diff.
2. `nimble lint` passes.
3. `nimble test` passes.
4. `nimble check` passes.
5. Every new public symbol has a doc comment stating ownership, copying,
   blocking behaviour and exceptions.
6. Every new public symbol has at least one success test and at least one
   related failure-path test.
7. `docs/c-api-coverage.md` or the managed API list is updated.
8. `CHANGELOG.md` is updated whenever user-observable behaviour changes.
9. `DEVLOG.md` records any decision, measurement or overturned assumption
   worth remembering. It is bilingual: add the entry to both the `## English`
   and the `## 中文` half in the same commit. `nimble lint` fails when the two
   halves hold a different number of entries.

## Working with the raw layer

The raw layer is not a convenience wrapper. It aims to map the pinned
official C API 1:1, preserving names, values, signatures and contracts.
[Coverage](docs/c-api-coverage.md) distinguishes direct bindings, adapters,
unbound APIs and explicit exclusions; managed convenience is tracked
separately and must not substitute for missing raw coverage.

- Never guess a signature, ownership rule or thread-safety property. Check
  the pinned Runtime `2026.5.0` / GenAI `2026.5.0.0` headers. If they do not
  settle the question, record the blocker and design decision before coding.
- Never rename an upstream symbol to satisfy Nim naming, including upstream
  typos.
- Do not declare C varargs in Nim raw bindings; prefer non-variadic APIs.
  The three GenAI pipeline constructors are a bounded exception through the
  C adapter in `private/genai_bridge.nim`, accepting at most 16 string
  property pairs. See the [GenAI guide](docs/genai.md). Offline
  `tgenai_bridge` tests cover 0–16 pairs and rejection of 17; this is not
  unrestricted varargs support or a complete 1:1 constructor interface.
- Never hand-edit generated bindings. Change the generator and commit the
  regenerated output together.
- `{.push styleChecks: off.}` is permitted only inside `src/openvino/raw`
  and must be closed immediately with `{.pop.}`.

## Commits

- One atomic, explainable change per commit, ideally matching one phase
  sub-goal.
- Keep pure reformatting separate from semantic change.
- Ship a generator change together with its generated output.
- Update tests, documentation and the changelog in the same commit as a
  public API change.
- The commit message answers What, Why, Test and Risk. "Fix issue" is not
  acceptable.
- Prefer small, complete changes. A handwritten semantic diff approaching
  1000 lines should be split. Generated files are counted separately and may
  not be used to disguise handwritten complexity.

Conventional Commit style, with the scope naming the layer:

```text
feat(raw): bind OpenVINO 2026.4 core and property APIs
test(raw): add OpenVINO 2026.4 ABI probe
feat(runtime): add tensor and synchronous inference
docs: document handle ownership rules
```

Branch names: `feat/...`, `fix/...`, `docs/...`, `test/...`, `chore/...`.

## Review order

Reviewers work through a change in this order, because an early problem
makes later comments moot:

1. Scope and layering
2. ABI correctness and ownership
3. API shape and naming
4. Tests
5. Cross-platform behaviour and documentation
6. Formatting and lint

Generated diffs are reviewed through their input version, the generator
change, the coverage diff and the ABI probe results, not by scanning
thousands of lines by eye.

## What does not belong here

`openvino-nim` is a general-purpose binding. The following belong in a
downstream application, not in this package:

- Choosing a default device, ordering device preferences or falling back to
  another device after a failure.
- Cache file naming, cache directories, cache invalidation or
  "import if the blob exists, otherwise compile and export" policies.
- Model discovery, downloading, preprocessing, postprocessing or result
  interpretation.
- Logging, CLI handling, configuration files, task scheduling or infer
  request pooling.

Import and export of a compiled model are offered as explicit operations.
Deciding *when* to use them is the application's job.

## Release actions

Creating tags, pushing, opening pull requests, publishing releases and
publishing to the Nimble package index all require explicit authorisation
from the project owner for that specific action. Nothing in the development
plan or in this document grants that authorisation implicitly.

### Pre-release checks

Preparation does not authorize commits, pushes, tags or publication. Check in
this order:

1. Use the actual repository worktree and verify remote and target branch.
   Compare the candidate against upstream while preserving local changes.
   Do not initialize a history-free replacement inside a source archive.
2. Once authorized, create a traceable candidate commit. The worktree must be
   clean before archiving: `git archive HEAD` excludes uncommitted files.
3. Check CI, minimum Nim and platform results for that exact commit.
   Compiling model tests does not prove inference. Keep unverified scope in
   release notes. The pending C formatter pin and tool check cannot be
   replaced by a successful Nim `formatCheck`.
4. Have the maintainer confirm the release date. Retain candidate status and
   omit download links before publication. Run `nimble releaseCheck` and the
   archive self-test, then
   `python ci/release-archive.py --date YYYY-M-D --dry-run`, replacing
   `YYYY-M-D` with the confirmed date.
5. Verify `.zip`, `.tar.gz` and their `.sha256` files, and byte-identical
   rebuilds from the same commit and date. The tool self-test neither creates
   these artifacts nor proves the release archive reproducible.
6. Trigger remote workflows or publication only with the corresponding
   authorization. Manual release workflows upload Actions artifacts, not a
   GitHub Release. Pushing a `v*` tag triggers publication and is not a dry run.
   The annotated tag message must contain the confirmed release date; the
   expected tag for this candidate is `v0.2.4`.

## License

Contributions are accepted under Apache-2.0, matching
[LICENSE](LICENSE). Every handwritten source file starts with
`SPDX-License-Identifier: Apache-2.0`.
