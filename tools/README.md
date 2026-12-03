# Development tools

Tools used by `nimble` tasks and CI. They are development aids, not part of
the published package surface, and nothing under `src/` may import them.

Markdown and fixture checks use Nim. The separate GenAI header auditor uses
Python and does not replace ABI probes or native tests. Tool regression tests
live in [tests/unit/tooling](../tests/unit/tooling/tmarkdown_scope.nim), not
beside the implementations; see the [test directory map](../tests/README.md).

| Tool | Purpose | Invoked by |
|---|---|---|
| `mdcheck.nim` | Markdown structure, local file links, English/Chinese boundaries, DEVLOG entry parity and README example consistency; not a complete language or anchor checker | `nimble lint` |
| `fixturecheck.nim` | Fixture SHA-256 and documented provenance checks | `nimble checkFixtures`, `nimble lint` |
| `check_genai_headers.py` | Declaration comparison for eight pinned GenAI functional headers | Explicit Python command in the [GenAI guide](../docs/genai.md) |

Run a tool directly during development:

```shell
nim r --hints:off tools/mdcheck.nim
```

Run the tool's regression tests through `nimble test`, or directly:

```shell
nim c -r --hints:off --path:src tests/unit/tooling/tmarkdown_scope.nim
```

Nim tools follow the same style rules as production code. They are formatted
by `nimble format` and type-checked with `--styleCheck:error` by `nimble lint`.

If a binding generator is adopted later, it lands here together with its
pinned input version and a note stating that its output must never be
hand-edited.
