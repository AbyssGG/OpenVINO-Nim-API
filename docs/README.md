# Documentation

The maintained guides in this directory are written in English.
[The Chinese README](../README_zh-CN.md) is a separate Chinese entry point.
Existing Chinese historical records are listed separately below; they do not
change the language of the public guides. See the
[language rules](../STYLE_GUIDE.md#documentation-language-boundaries).

## Choose a path

| Question | Document |
|---|---|
| I am new to the project | [Getting started](getting-started.md) |
| I need the public types and functions | [API overview](api-overview.md) |
| I need text generation, vision-language generation or transcription (not TTS) | [GenAI guide](genai.md) |
| I need the generated symbol pages | [API index](api-index.html) after `nimble docs` |
| I need to know what really works | [Compatibility](compatibility.md) |
| I need to diagnose a loader or runtime failure | [Troubleshooting](troubleshooting.md) |
| I need the C binding boundary | [C API coverage](c-api-coverage.md) |
| I need current priorities and acceptance criteria | [Roadmap](roadmap.md#next-priorities) |
| I need the official C API alignment objective | [Binding direction](roadmap.md#official-c-api-alignment) |
| I need ownership details | [Ownership](ownership.md) |
| I am migrating from the prototype | [Migration guide](resonance-migration.md) |

## Chinese historical records

These records retain their original language, paths and historical evidence.
Use the English roadmap for current work and compatibility for executed checks.

| Record | Scope |
|---|---|
| [Assessment and implementation archive (Chinese)](next-version-assessment.md) | Historical U1–U10 assessment and staged implementation results |
| [Prototype audit (Chinese)](resonance-audit.md) | Phase 0 evidence, not a current support statement |
| [0.1 development plan (Chinese)](../OPENVINO_NIM_0.1_DEVELOPMENT_PLAN.md) | Historical foundation and execution checklist |
| [0.2 development plan (Chinese)](../OPENVINO_NIM_0.2_DEVELOPMENT_PLAN.md) | Historical async, shape and preprocessing plan |

[DEVLOG](../DEVLOG.md) is bilingual, with separate English and Chinese regions.
Do not insert translated paragraphs into an English guide or mix languages
inside a table; use the designated language file or region.

## Documentation commands

From the repository root:

```shell
nimble docs
```

The task generates a page for every public managed module, including optional
GenAI, both explicit raw entry points, and a merged symbol index under
`build/docs`. The output is an
artifact in CI and can also be opened locally at `build/docs/index.html`.

## Optional GitHub Pages deployment

The manual `docs-pages` workflow builds the same output and deploys it to
GitHub Pages. A maintainer must first enable Pages for GitHub Actions and allow
the `github-pages` environment; until then, the normal CI artifact remains the
supported hosted copy. The workflow is deliberately manual so an unopened
Pages setting cannot break the required test workflow.

Markdown is checked by `nimble lint`. New documents need one H1 heading,
language-tagged fenced blocks, descriptive links and a final newline.

## Scope rule

Documentation distinguishes three states: implemented and tested, available in
the raw layer but not wrapped by the managed API, and planned. Device discovery
or a successful compile is never treated as proof of inference support on a
device that has not been tested.
