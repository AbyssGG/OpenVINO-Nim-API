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
| OpenVINO Runtime | `2026.4.x` | ABI, integration and example tasks |
| OpenVINO C headers | From the same `2026.4.x` release | regenerating bindings, ABI probes |
| `clang-format` | `.clang-format` 固定配置；当前 CI 未配置版本 pin，工具检查待补 | handwritten C |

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
nimble testGenAiLoader # GenAI 离线加载器回归，无需运行库或模型
nimble testGenAiContract # 同步调用与释放计数，ORC/ARC × Debug/Release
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
| `nimble testGenAiAbi` | 固定真实头文件的布局、枚举和 callback 探针，不加载库 |
| `nimble testGenAiSmoke` | 真实 GenAI C 库的无模型检查，ORC/ARC |
| `nimble testGenAi` | smoke 和真实 LLM/Whisper CPU 推理，ORC/ARC |
| `nimble examples` | runnable public examples |
| `nimble packagingCheck` | clean-directory package consumer |
| `nimble releaseArchive` | release packaging dry run |

`testGenAiAbi` 使用 `OPENVINO_GENAI_INCLUDE_DIR`，未设置时使用
`OPENVINO_INCLUDE_DIR`。显式路径错误或缺少任一功能头文件都失败；路径由
`CPATH`/`INCLUDE` 传入 C 编译器。逐声明对照另行执行：

```shell
python tools/check_genai_headers.py /path/to/runtime/include
```

该工具逐项检查八个固定头文件与 150 个声明及三个构造器的类型和指针层级，
不代替布局探针、动态符号解析或真实模型测试。

文档修改遵循 [Google 技术写作约定](STYLE_GUIDE.md#technical-writing)。
评审时核对证据层次、历史记录、命令前提和未验证范围；Markdown 门禁通过
不等于完成写作规范审查。发布候选必须明确标记未发布，不预填日期或制品链接。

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

The raw layer is not a convenience wrapper. It is an audited transcription
of a pinned C ABI.

- Never guess a signature, ownership rule or thread-safety property. Check
  the pinned `2026.4.x` headers. If the headers do not settle the question,
  record a blocking issue and a decision record rather than implementing a
  guess.
- Never rename an upstream symbol to satisfy Nim naming, including upstream
  typos.
- raw 层不得声明 Nim C varargs；优先使用非可变参数 API。GenAI 三个
  pipeline 构造器是受限例外：仅经 `private/genai_bridge.nim` 的 C 适配器
  调用，最多 16 对字符串属性。设计见 [GenAI 文档](docs/genai.md)，离线
  `tgenai_bridge` 测试验证 0–16 对传递和 17 对拒绝；不能推广为任意 varargs。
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

### 发布前检查

准备发布不等于授权提交、推送、创建 tag 或发布。按以下顺序核对：

1. 使用目标仓库的真实 Git 工作树，核对 remote 和目标分支。将候选改动与上游
   比较，保留本地修改；不要在源码归档目录初始化无历史的替代仓库。
2. 在获得提交授权后，将候选变更形成可追溯提交。归档前工作树必须干净，
   因为 `git archive HEAD` 不包含未提交的文件。
3. 对拟发布的提交核对 CI、最低 Nim 和平台测试结果。真实模型测试仅编译
   不等于推理通过；未验证项须保留在发布说明中。C formatter 的版本固定和
   工具检查尚待补齐，不能用 `nimble formatCheck` 的结果替代。
4. 由维护者确认发布日期；在正式发布前保留候选标记，不预填下载链接。
   执行 `nimble releaseCheck` 和归档工具自检，再用确认的日期执行
   `python ci/release-archive.py --date YYYY-M-D --dry-run`。
   其中 `YYYY-M-D` 必须替换为已确认的真实日期。
5. 核对 `.zip`、`.tar.gz` 及各自的 `.sha256`，并验证从同一提交、相同日期
   重建时字节一致。工具自检不生成这些制品，也不证明归档可复现。
6. 只有取得相应授权后才能触发远程工作流或发布。手动运行 release 工作流
   会构建并上传 Actions artifact，但不会创建 GitHub Release；推送 `v*`
   tag 则会自动进入发布流程，不能把推送 tag 当作预演。附注 tag 的消息必须
   含已确认的发布日期；当前候选对应的预期 tag 是 `v0.2.3`。

## License

Contributions are accepted under Apache-2.0, matching
[LICENSE](LICENSE). Every handwritten source file starts with
`SPDX-License-Identifier: Apache-2.0`.
