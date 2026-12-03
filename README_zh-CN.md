# OpenVINO Nim API

[English](README.md) | **简体中文**

OpenVINO Runtime 与 GenAI C API 的 Nim 绑定。项目主文档以英文维护，本页提供中文
入口和关键说明；API 名称、代码示例和兼容性结论以英文文档为准。
中文历史评估单独列在[文档导航](docs/README.md#chinese-historical-records)，
`DEVLOG.md` 按中英文两区维护，不向英文指南混入中文段落。

绑定目标是尽量 1:1 对齐固定版本的官方 C API：raw 层保留名称、参数、数值、
ABI 和所有权合同，managed 便捷封装单独统计。先核对并补齐官方声明覆盖，
再评估额外抽象；受限 C 桥和未绑定接口不算完整覆盖。详见英文
[路线原则](docs/roadmap.md#official-c-api-alignment)。

**本项目由社区维护，不是 Intel 或 OpenVINO 官方项目，也没有得到 Intel
Corporation 的认可或附属关系。** OpenVINO 是 Intel Corporation 的商标。

## 项目状态

版本 `0.2.4` 是未发布候选，基线更新为 Runtime `2026.5.0` / GenAI
`2026.5.0.0`。保留 `0.2.3` 的 Pipeline 重入保护、延迟关闭和字符串校验，
公共调用签名不变。升级前先在不改源码的隔离环境验证新版 SDK：Windows CPU
推理、ABI、生命周期、示例、安装消费及 GenAI 无模型功能通过；四项旧版号
守卫失败单独记录，不记为全绿。升级后 SDK 的 32 个验收命令和独立 Windows
wheel 的 22 个验收命令全部通过，版本守卫无例外。随后 PR #7 及合并后的
main CI 通过，补充 Linux Runtime 与最低 Nim 编译、单测证据；不代表最低
Nim 的原生推理或 GenAI 真模型通过。详见[本轮兼容性记录](docs/compatibility.md)。

GenAI 仍覆盖原有八头文件、153 个符号；新版 TTS C API 尚未绑定。
无模型检查不等于真实生成；历史 `0.2.2` 的 Linux LLM/Whisper 结果不能替代
本候选真模型回归。本次未创建 tag、发布制品、下载模型或修改 Resonance。
详见[发布说明](RELEASE_NOTES.md)和 [GenAI 指南](docs/genai.md)。

版本 `0.2.1` 已于 2026-11-15 发布，包含正确性和内存安全修复，详见[GitHub Release](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.2.1) 和[0.2.1 变更记录](CHANGELOG.md#021)。

版本 `0.2.0` 已于 2026-10-18 发布（[GitHub Release](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.2.0)），新增异步推理（`startAsync`、`wait`、
`waitFor`、`cancel` 与 `CompletionQueue`，Runtime trampoline 不执行 Nim
用户回调；GenAI 同步回调使用独立合同）、动态与部分形状（`PartialShape`、`Port.partialShape`、
`Model.reshape`）以及声明式 Layout 与预处理（`PreprocessPlan`、
`applyPreprocessing`）。开发记录见
[OPENVINO_NIM_0.2_DEVELOPMENT_PLAN.md](OPENVINO_NIM_0.2_DEVELOPMENT_PLAN.md)，
设计决定见 ADR [0003](docs/decisions/0003-async-completion.md)、
[0004](docs/decisions/0004-partial-shape-representation.md)、
[0005](docs/decisions/0005-preprocessing-api.md)。0.2.0 实测要点：NPU 插件要求
有界或静态形状，且不支持 `cancel`（关闭运行中的请求仍然安全）。

版本 `0.1.1` 已于 2026-10-18 发布，针对 OpenVINO `2026.4.1`（同时兼容并已验证
`2026.4.0`）。请从
[GitHub Release](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.1.1)
下载该历史版本的源码资产。以下是历史验证范围，不代表本候选重新执行：

- Windows 11 x86_64（Nim 2.2.12）与 Ubuntu 26.04 x86_64（Nim 2.2.4）；
- OpenVINO Runtime `2026.4.1`（build `22982`）与 `2026.4.0`（build `22959`）；
- **CPU**（`Intel(R) Core(TM) Ultra 7 270K Plus`）、**GPU.0**（`Intel(R)
  Graphics (iGPU)`）、**GPU.1**（`NVIDIA GeForce RTX 5080 (dGPU)`）与 **NPU**
  （`Intel(R) AI Boost`）上的模型编译、同步推理（位置参数、按名称绑定、请求内
  置输入 tensor）、外部零拷贝缓冲区（`unsafeTensorFromPointer`）、非 ASCII 模
  型路径、性能剖析（`enableProfiling()`）以及显式编译模型 Blob 导出/导入
  （`exportTo` / `importModel`），均在 `--mm:orc` 与 `--mm:arc`（debug 与
  release）下通过测试（`nimble testIntegration` 与 `nimble testHardware`）。

需要注意一处实测的插件差异：当编译模型时**未启用** `enableProfiling()`，调用
`request.profilingInfo()` 在 `CPU` 上返回耗时为 0 的节点列表，在 `NPU` 上返回空
列表 `@[]`，而在 `GPU`（`GPU`、`GPU.0`、`GPU.1`）上会抛出 `OpenVinoError`；当使
用 `[enableProfiling()]` 编译时，三类硬件插件均正常返回带计时的执行节点。

macOS 尚未验证。请求池与 remote context 仍在路线图中。请查看英文的
[兼容性矩阵](docs/compatibility.md)和[路线图](docs/roadmap.md)。

## 快速开始

`0.2.4` 尚无发布 tag。测试候选时，检出对应分支或提交，配置 Runtime 环境，
再在候选源码目录运行 `nimble install`。包索引和仓库 URL 安装可能选择已发布
的 tag；安装后须核对版本。

1. 安装 OpenVINO Runtime `2026.5.0`。Windows 使用 CMD 调用 `setupvars.bat`；
   Linux 在 Bash 中使用 `source` 加载 `setupvars.sh`。后续命令在同一会话执行。
2. 使用 Nimble 安装包（或克隆仓库至本地以运行自带示例与测试套件）：

   ```shell
   # 通过 Nimble 官方包索引安装（nim-lang/packages #3578）：
   nimble refresh
   nimble install openvino

   # 或直接通过 GitHub 仓库 URL 安装：
   nimble install https://github.com/AbyssGG/OpenVINO-Nim-API

   # 或克隆仓库并在本地安装：
   git clone https://github.com/AbyssGG/OpenVINO-Nim-API.git
   cd OpenVINO-Nim-API
   nimble install
   ```

3. 在本地仓库目录中运行验证示例（若有 GPU/NPU 硬件，还可运行硬件兼容性套件）：

   ```shell
   nimble examples
   nimble testHardware
   ```

英文[入门指南](docs/getting-started.md)包含 Windows/Linux 的动态库检查、
测试命令和常见故障处理。

Nimble 官方包索引条目已提交（[nim-lang/packages #3578](https://github.com/nim-lang/packages/pull/3578)）。
安装后的包名和导入名均为 `openvino`，代码中使用 `import openvino`。

示例使用仓库自带的无权重 ReLU 模型，预期输出为 `@[0.0, 2.0, 0.0, 4.0]`。
接入自己的模型时，需要修改输入个数、元素类型、形状、数据准备和结果校验；
仅替换模型路径不足以完成适配。有权重的 IR 模型还需要对应的 `.bin` 文件。

## 名称约定

| 名称 | 用途 |
|---|---|
| `OpenVINO Nim API` | 项目显示名 |
| `OpenVINO-Nim-API` | GitHub 仓库名 |
| `openvino-nim` | 发布归档前缀 |
| `openvino` | Nimble 包标识和 `import` 根模块 |
| `openvino.nimble` | Nimble 清单文件 |

名称的详细约束、发布归档命名和 ABI 说明请阅读英文
[README](README.md)。

## 文档入口

- [英文 README](README.md)
- [英文入门指南](docs/getting-started.md)
- [英文 API 概览](docs/api-overview.md)
- [英文 C API 覆盖说明](docs/c-api-coverage.md)
- [英文 GenAI 指南](docs/genai.md)
- [英文兼容性矩阵](docs/compatibility.md)
- [英文故障排查](docs/troubleshooting.md)
- [英文统一路线图](docs/roadmap.md)
- [中文历史评估与实施记录](docs/next-version-assessment.md)
- [英文贡献指南](CONTRIBUTING.md)
- [英文安全策略](SECURITY.md)

## 许可证

Apache-2.0，详见 [LICENSE](LICENSE) 和 [NOTICE](NOTICE)。
