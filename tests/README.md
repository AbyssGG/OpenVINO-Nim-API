# Tests

The suite is organized by test layer, then by component or prerequisite.
All maintained test sources and C probes live here; tool implementations
remain in `tools/`. Local `.nim_runtime/` acceptance scripts and logs are not
part of the formal suite.

## Directory map

| Directory | Coverage | Entry point and prerequisite |
|---|---|---|
| `unit/runtime/` | Shapes, conversions, C strings, paths, loader candidates, Handle lifetime and tensor-copy safety | `nimble test`; no runtime |
| `unit/genai/` | Public surface, bridge arguments and string-buffer contracts | `nimble test`; no runtime or model |
| `unit/package/` | Package metadata and release-document consistency | `nimble test`; no runtime |
| `unit/tooling/` | Markdown scanning and language boundaries | `nimble test`; no runtime |
| `abi/runtime/` | Runtime C layouts, enum values, calls and native symbol smoke; includes matching C probes | `nimble testAbi` needs headers; `nimble testSmoke` needs Runtime |
| `abi/genai/` | GenAI header layouts, enums and callback ABI; includes the matching C probe | `nimble testGenAiAbi`; real headers, no library or model |
| `genai/offline/` | Isolated loader and call/lifetime contracts, with their Nim/C stubs | `nimble testGenAiLoader`, `nimble testGenAiContract`; no native SDK or model |
| `genai/native/` | Native no-model smoke and opt-in real-model inference | `nimble testGenAiSmoke` needs native libraries; `nimble testGenAi` also needs approved models, audio and Tokenizers |
| `lifecycle/` | Runtime error paths and native-handle release under ORC/ARC | `nimble testLifecycle`; Runtime; also reruns unit tests |
| `integration/` | Real CPU ReLU inference in debug/release | `nimble testIntegration`; Runtime |
| `hardware/` | GPU/NPU inference, external buffers, paths, profiling and blob round trips under ORC/ARC and debug/release | `nimble testHardware`; Runtime and hardware |
| `packaging/` | Independently installed package consumer | `nimble packagingCheck`; Runtime |
| `fixtures/` | Small deterministic models and provenance/checksums | `nimble checkFixtures`; no runtime |

`nimble test` recursively collects all four `unit/` groups. Moving tests does
not remove them from default unit CI or the ORC/ARC lifecycle matrix. Existing
Nimble task names and their prerequisites are unchanged.

## Naming and placement

- `t*.nim` files are runnable test entry points. Put support-only `m*.nim`
  modules and C stubs beside their explicit offline task, outside `unit/`,
  whose Nim files are all executed by `nimble test`.
- Keep ABI probes beside the Nim tests that compile them. Do not mix native
  SDK or model prerequisites into runtime-free unit tests.
- Package metadata checks belong to `unit/package/`; `packaging/` is reserved
  for the external installed consumer. Markdown tests belong to
  `unit/tooling/`, not alongside tool implementations.
- Do not commit compiled executables, downloaded models or local environment
  logs. Historical records retain their original command/path spellings;
  use this map and current Nimble tasks for today's paths.

## Running tests

From the repository root:

```shell
nimble test
nimble testAbi
nimble testSmoke
nimble testGenAiAbi
nimble testGenAiLoader
nimble testGenAiContract
nimble testGenAiSmoke
nimble testLifecycle
nimble testIntegration
nimble testHardware
nimble packagingCheck
```

Run one runtime-free tool regression from the repository root:

```shell
nim c -r --hints:off --path:src tests/unit/tooling/tmarkdown_scope.nim
```

Real-model GenAI remains opt-in; configure its prerequisites using the
[GenAI guide](../docs/genai.md) before running `nimble testGenAi`. Missing
prerequisites are failures, not successful skips.

The fixture is intentionally tiny and is not a model-quality benchmark. A
test that needs a larger model must document its source, license, checksum and
why it cannot be expressed with the existing fixture.
