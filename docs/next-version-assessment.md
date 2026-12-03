# OpenVINO-Nim-API 下一版本评估

本文主体保留初次评估时的历史状态。用户随后授权安装开发环境和实施稳定性更新。
最新状态见文末“0.2.3 本地候选实施记录”；此前的工具链和 GenAI 库阻塞已解除。
前面各节中的“本轮”仅指相应历史阶段，不代表当前候选状态。

## 结论与评估边界

建议先准备 **v0.2.3 稳定性补丁**，重点是可复现部署、GenAI 错误路径与
ABI/生命周期测试、Windows CPU 和 VLM 验证、示例及文档一致性。
请求池、并发和新的公共 API 留给另行确认的 **v0.3.0**。
当前不建议仅修改版本号后发布，也不建议无证据地升级 OpenVINO 基线。

本轮已取得源码并完成来源校验、环境探测、文本一致性检查和重点源码核查。
**没有运行 Nim 编译、官方 Nimble 检查、ABI 探针或真实推理测试。**
原因是尚未定位到可用 Nim/Nimble、C 编译器和 OpenVINO 运行环境。
下文“已有实现”“仓库历史验证”和“本轮通过”是不同证据，不得混用。
没有将测试覆盖缺口直接认定为运行缺陷，也没有进行全面安全审计。

业务源码、依赖版本、版本号和已有文档均未修改；未初始化 Git、提交、
创建 tag、推送、提交 PR 或发布，也未修改用户批准的计划文件。

## 源码来源与完整性

| 项目 | 本轮记录 |
|---|---|
| 仓库 | https://github.com/AbyssGG/OpenVINO-Nim-API |
| 固定版本 | `v0.2.2` |
| 标签对应提交 | `4fe2b2ea9d9a374236f070e745c5e8a6337dffa4` |
| main 状态 | 规划时查询与上述提交一致；本轮使用固定发布包，不跟随 main |
| 获取方式 | 官方 Release ZIP；不是 Git clone，不含本地提交历史 |
| 解压目录 | `C:\Users\Administrator\Desktop\OpenVINO-Nim-API` |
| 本地归档 | `openvino-v0.2.2-source.zip` |
| 本地校验文件 | `openvino-v0.2.2-source.zip.sha256` |
| 上游原始文件 | 132 个，解压后逐个与 ZIP 条目进行 SHA256 比较，通过 |

官方下载地址：

- [v0.2.2 发布页](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/tag/v0.2.2)
- [官方源码 ZIP](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/download/v0.2.2/openvino-nim-0-2-2-2026-11-15-ov2026-4-1.zip)
- [官方 SHA256 文件](https://github.com/AbyssGG/OpenVINO-Nim-API/releases/download/v0.2.2/openvino-nim-0-2-2-2026-11-15-ov2026-4-1.zip.sha256)

ZIP 实测 SHA256 与官方校验文件及 Release API 的 digest 一致：

```text
f4bd6579291097201b31f3fdb577aac8c4a669023f4d7b1e839deeb08124807c
```

解压前检查了顶层目录、路径越界、重复目标、符号链接和已有文件冲突；
未覆盖已有文件。官方校验文件内保留的是上游归档名，本地 ZIP 采用了短名。
本轮新增评估文档不属于上述 132 个原始文件。

## 环境清单与阻塞项

### 本机探测结果

| 内容 | 结果 | 对评估的影响 |
|---|---|---|
| CPU | Intel Core i5-10210U，64 位 | 具备 CPU 验证候选设备；不代表插件已可用 |
| 显卡 | Intel UHD Graphics | 操作系统识别到显卡；尚未通过 OpenVINO 枚举 |
| 显卡驱动 | `31.0.101.2115` | 仅记录版本，未据此断言兼容或不兼容 |
| Git | 当前进程、加载用户配置的子进程及检查的常见安装路径均未定位 | 已使用官方 ZIP 完成源码获取 |
| Nim/Nimble | 命令解析未定位 | 阻塞所有 Nim/Nimble 任务 |
| C/C++ 编译器、CMake | `gcc`、`clang`、`cl`、`cmake` 未解析到命令 | 无法编译绑定或构建 GenAI C 库 |
| Python | 仅解析到 `WindowsApps\python.exe` 入口 | 未验证为可用解释器，不视作已具备 Python 3.12 |
| OpenVINO 配置 | 当前会话无 `OPENVINO*` 环境变量，未获得可用库/头文件路径 | Runtime 与 GenAI 测试前提未确认 |
| 模型、音频 | 未配置现有 GenAI 测试所需路径 | 不自动下载模型或生成替代音频冒充原测试输入 |
| NPU、Linux 验证环境 | 未确认/未执行 | 不作支持声明 |

上述是有范围的探测，不是“全盘确认未安装”。还检查了当前用户与系统卸载项，
其中的 Visual C++ Redistributable 是运行库，不能代替 C/C++ 编译器。
文件搜索结果不足以证明工具不存在，阻塞判断以命令解析和未获运行环境为准。

关键探测命令及结果摘要：

```powershell
Get-Command git,nim,nimble,python,py,gcc,clang,cl,cmake -ErrorAction SilentlyContinue
Get-CimInstance Win32_Processor | Select-Object Name,AddressWidth
Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion
Get-ChildItem Env:OPENVINO* -ErrorAction SilentlyContinue
```

```text
命令解析：仅 python.exe -> WindowsApps 入口
额外用户配置加载后的命令解析：未找到 Git/Nim/Nimble/编译器/CMake
OPENVINO*：未配置
Nimble 任务：未启动，而非启动后测试失败
```

源码校验临时脚本使用了仅对子进程生效的执行策略参数；没有修改系统或用户
执行策略。Windows PowerShell 5.1 下通过 UTF-8 BOM 处理中文脚本编码。
此过程只服务于源码获取和评估，不是项目新增运行依赖。

### 继续验证所需准备

1. 提供已有工具路径，或单独授权安装 Nim 2.2.12、Nimble 和匹配 C 编译器。
   Nim 2.0.0 是最低支持版本，需要在发布矩阵中保留验证。
2. 提供 OpenVINO Runtime 2026.4.1、匹配 C 头文件、CPU 插件与依赖路径。
   2026.4.0 仅作为已有历史兼容范围，本轮不扩展版本支持声明。
3. 需要复用 Python 工具时，提供可用 Python 3.12。
   [Runtime 安装脚本](../ci/install-openvino.py)已有版本和下载哈希锁定，
   后续应复用；本轮未调用其下载或安装路径。
4. GenAI 使用 2026.4.1.0，配套匹配的 Runtime/Tokenizers，并提供
   `openvino_genai_c`。仓库所测 Linux wheel 不含该 C 库；
   不能推断其他所有发行包都缺失，也不能将 Python import 成功视作 C 库可用。
5. 提供测试模型、来源/修订/校验值、许可证及输入样本。现有 Whisper 测试
   断言包含 `How are you doing today?`，不能用任意 PCM 音频替换后期待通过。
6. GPU/NPU 验证前先由 OpenVINO 枚举设备，再核对模型和驱动；不得把本机显卡
   或仓库其他主机的成功记录等同于本机通过。

Windows 的 `setupvars.bat` 与后续验证应在同一 CMD 会话运行，
不能假定批处理启动的子进程能把环境修改传回父 PowerShell。
参考[部署说明](getting-started.md)和 [GenAI 指南](genai.md)。

## 现有能力与证据矩阵

| 能力 | 源码/历史状态 | 本轮结论 |
|---|---|---|
| Runtime 同步推理、Tensor、属性、profiling、blob I/O | 已实现；仓库记录 Windows/Linux CPU 和指定 Windows GPU/NPU 验证 | 保留已有能力，不重复开发；本机未运行 |
| 异步推理、CompletionQueue、动态形状、预处理 | v0.2.0 已实现，有集成/生命周期测试 | 本机未运行；不把请求池误当作已有能力 |
| GenAI raw 绑定 | 150 个固定签名声明，另有 3 个构造函数通过 C 桥调用 | 本轮文本集合检查通过；不等同于 ABI 正确性证明 |
| GenAI LLM/chat/Whisper | 已有 managed API；仓库记录 Linux CPU、ORC/ARC 真模型通过 | 本轮检查了测试源码，未重跑 |
| GenAI VLM | 已有生成、历史、流式和结果接口 | 现有真模型测试没有调用 VLM；不可宣称真实推理已验证 |
| GenAI Windows/GPU/NPU | 加载候选或接口存在 | 实际执行仍需验证；Runtime 硬件测试不能替代 |
| 缺库/缺符号 | loader 已抛出 `GenAiLibraryError`，带尝试路径/符号信息 | 缺少对应专项负向测试，不是缺少异常实现 |
| 生命周期 | 使用共享 Handle；已有通用重复 close/别名测试 | 需补 GenAI 原生对象、失败路径和长循环验证 |
| CI | 已有 Runtime 静态、单元、ABI、smoke、生命周期、推理、示例、打包、文档和周期内存检查 | 未找到真实模型 `testGenAi` 工作流作业 |

证据：[兼容性矩阵](compatibility.md)、[GenAI 历史验证](genai-audit.md)、
[现有 GenAI 集成测试](../tests/genai/tgenai_integration.nim)、
[无运行时 GenAI 测试](../tests/unit/tgenai_surface.nim)、
[CI 工作流](../.github/workflows/ci.yml)。历史通过记录均来自仓库，
本轮没有重新核验其实际运行日志。

## ABI、所有权与错误路径核查

- [loader](../src/openvino/raw/genai/loader.nim)的选择顺序是编译期
  `openvinoGenAiLib`、环境变量 `OPENVINO_GENAI_C_LIBRARY`、平台默认候选。
  前两者采用单一覆盖路径；未发现则报错，不应擅自改成静默回退。
- [C 桥](../src/openvino/private/genai_bridge.nim)覆盖 0 至 16 对字符串属性，
  对超过 16 对及嵌入 NUL 进行拒绝；传给 C 的属性参数数目为属性对数的两倍。
- 远程对照固定上游提交的 [LLM C 头文件](https://github.com/openvinotoolkit/openvino.genai/blob/ab01d1771e4adaa0e1e08e9d630def170572506c/src/c/include/openvino/genai/c/llm_pipeline.h)，
  抽查了构造函数属性计数、可空生成配置、streamer/results 约束、结果字符串
  长度含终止符，以及 metrics/config 的新分配对象语义。抽查处与当前调用
  方式一致，但未完成八个头文件逐声明对照，也未验证编译器布局和调用约定。
- [managed 实现](../src/openvino/genai.nim)通过
  [共享 Handle](../src/openvino/private/handles.nim)管理 native 指针，
  非空检查、重复关闭及关闭后访问保护已存在；不能将其列为全新功能。
- `invokeStream` 捕获 `CatchableError`，在 C 调用返回后抛出
  `GenAiCallbackError`。现有 LLM 测试已覆盖回调异常、STOP 和 CANCEL；
  VLM、回调重入/关闭对象及跨线程边界仍需针对性验证。
- GenAI loader 使用全局库句柄与符号缓存。当前静态检查不证明多线程首调安全，
  不据此报告已复现竞态；在并发功能设计前需明确共享规则并增加线程测试。
- `tests/abi/` 未找到 GenAI 专项探针。当前符号数量和枚举常量检查不能代替
  `streamer_callback` 的尺寸、字段偏移和真实调用约定验证。

## 建议更新清单

下列均是后续候选工作，本轮没有实施。估算按一名熟悉 Nim/C 绑定的开发者计，
不含工具安装、模型下载、原生库构建等待或上游缺陷修复；不是交付日期承诺。

| 编号/优先级 | 证据与更新内容 | 主要涉及文件 | 验收标准 | 前提/估算 |
|---|---|---|---|---|
| U1 / P0 | 本机工具链与 Runtime 尚不可用；先重建可复现基线，再修复实际发现的问题 | `docs/getting-started.md`、`docs/compatibility.md`、`ci/install-openvino.py` | 记录精确工具/库版本；Runtime 各层检查通过；不把环境失败当绑定缺陷 | 工具/库路径或安装授权；0.5–1 人日，不含修复 |
| U2 / P0 | loader 有缺库/缺符号分支，现有测试仅检查候选非空；解耦模型与加载检查 | `src/openvino/raw/genai/loader.nim`、`tests/unit/tgenai_surface.nim`、`tests/genai/tgenai_integration.nim`、`openvino.nimble` | 隔离进程验证编译期/环境覆盖、不存在路径、缺符号诊断；无 GenAI 时导入仍成功；符号 smoke 不再要求 LLM/Whisper 模型 | Nim/C 编译器；完整库 smoke 另需 GenAI；1–2 人日 |
| U3 / P0 | GenAI 缺少专门 C ABI 探针；C 桥有 17 个属性计数分支 | `tests/abi/`、`src/openvino/raw/genai/common.nim`、`src/openvino/private/genai_bridge.nim`、`openvino.nimble` | 对固定头文件验证 callback 布局/调用约定；测 0、1、16 对属性及第 17 对拒绝；拒绝发生在 native 调用前 | 固定 GenAI 头文件、Nim/C 编译器；1–2 人日 |
| U4 / P0 | 通用 Handle 和部分 LLM 回调测试已有，GenAI 原生生命周期覆盖较薄 | `src/openvino/genai.nim`、`src/openvino/private/handles.nim`、`tests/genai/`、`tests/lifecycle/` | ORC/ARC 下验证别名、重复关闭、关闭后访问、构造失败、结果/metrics 独立存活；定义并测试回调重入/关闭边界；内存检查无非法访问 | 匹配原生库；长循环/内存检查需要合适主机；1–2 人日 |
| U5 / P1 | Windows GenAI 没有真实执行记录 | `tests/genai/tgenai_integration.nim`、`docs/genai.md`、`docs/compatibility.md` | Windows x86_64 CPU 跑通 LLM/Whisper、流式 STOP/CANCEL/异常、153 符号、ORC/ARC；记录非 ASCII 模型路径测试结果 | 匹配 DLL/Tokenizers、模型与指定音频；1–2 人日 |
| U6 / P1 | VLM 已实现但没有真模型测试 | `tests/genai/`、`openvino.nimble`、`docs/genai.md`、`docs/compatibility.md` | 固定模型/图像，覆盖 RGB U8 `[1,H,W,3]`、文本+图像、历史、流式、结果与 metrics；验证图像生命周期；CPU ORC/ARC 通过 | 经确认的 VLM 模型/样本和许可证；1–3 人日 |
| U7 / P1 | CI 仅有 Runtime 原生检查，没有真实模型 GenAI 作业 | `.github/workflows/ci.yml`、`openvino.nimble`、`ci/` | PR 跑无模型/受控 smoke；可信手动或定时任务跑固定 LLM/Whisper/VLM；库/模型按版本与哈希锁定；缺前提不得标记通过；保存诊断 | U2/U5/U6、运行资源与模型许可；1–2 人日 |
| U8 / P1 | GenAI 示例主要在 Markdown；现有 examples 任务会自动运行所有示例 | `examples/`、`examples/README.md`、`openvino.nimble`、`docs/genai.md` | 新增独立 opt-in 模型示例入口；默认 `nimble examples` 仍能只用 Runtime 和内置 fixture 通过；示例显式释放资源且不自动下载模型 | 库与本地模型；0.5–1 人日 |
| U9 / P1 | 贡献规则与现有实现/路线图存在口径冲突，发布需要同步元数据 | `CONTRIBUTING.md`、`docs/roadmap.md`、`docs/c-api-coverage.md`、中英文 README、`CHANGELOG.md`、`RELEASE_NOTES.md`、版本文件 | 明确 GenAI C 桥是经过审计的 varargs 例外；裁决请求池归属；支持声明与实测相符；版本/发布检查通过 | 维护者范围决定；0.5–1 人日 |
| U10 / P2 | 请求池/asyncdispatch/Remote Context/mutable ports 仍为路线图项 | `src/openvino/infer_request.nim`、`src/openvino/private/trampoline.nim`、`docs/decisions/`、`docs/roadmap.md` | 先批准所有权与线程模型 ADR、IOCP/epoll 唤醒验证及设备内存边界；之后单独制定功能实现和验收计划 | API/模块归属确认；设计验证约 2–4 人日，开发另估 |

补充说明：

- U2–U4 是补强测试和验证，不代表已证实 ABI、析构或回调实现存在缺陷。
- U6 的模型输出不能只依赖不固定的自然语言全文比对；记录模型修订、输入、
  生成参数及稳定断言。未经模型实测不得在 README 宣称 VLM 已验证。
- U8 不能只往 `examples/` 添加需要大模型的程序：
  [现有示例任务](../openvino.nimble#L435-L451)会递归收集并执行示例。
- [贡献规则](../CONTRIBUTING.md#L129-L141)排除请求池，
  [路线图](roadmap.md#L54-L62)却把请求池列为下一方向，须先裁决。
  贡献规则还笼统禁止 C varargs，而当前 GenAI 已有受限 C 适配器；应明确例外。
- `docs/genai-audit.md` 已记录 Whisper 独立配置 `validate()` 曾返回 `-17`，
  而转录成功。属于上游记录的行为待复核，本轮未复现，不擅自吞掉该错误。

## 本轮检查与未执行测试

### 已执行检查

临时 PowerShell/.NET 校验输出摘要如下；这些检查没有调用 Nim 编译器：

```text
ArchiveSHA256      : f4bd6579291097201b31f3fdb577aac8c4a669023f4d7b1e839deeb08124807c
VerifiedFiles      : 132
VerifyOnly         : True
StaticDeclarations : 150
StaticSymbols      : 153
BridgePropertyCases: 17
Metadata           : PASS
RuntimeTests       : NOT_RUN
```

检查方法：对 ZIP 和各文件计算 SHA256；提取 raw 顶层函数声明及符号列表，
确认无重复，固定声明与三个构造函数的并集等于 153 个符号；检查 C 桥的
0–16 分支；核对包版本、最低 Nim 版本、Runtime 目标与 Nimble 字面量。
这是文本一致性检查，不是 `nimble releaseCheck` 或 `testAbi` 的替代品。

### 本轮未启动的任务

| 命令 | 状态与阻塞 |
|---|---|
| `nimble check`、`formatCheck`、`lint`、`test`、`releaseCheck` | 未运行：未定位 Nim/Nimble；其中编译执行部分另需 C 编译器 |
| `nimble testAbi` | 未运行：上述工具及匹配 Runtime C 头文件未就绪 |
| `nimble testSmoke`、`testLifecycle`、`testIntegration` | 未运行：工具及 Runtime/CPU 插件未就绪 |
| `nimble examples`、`packagingCheck` | 未运行：工具和 Runtime 未就绪 |
| `nimble testGenAi` | 未运行：工具、匹配 GenAI 库、Tokenizers、模型和指定音频未就绪 |
| `nimble testHardware` | 未运行：工具/Runtime 未就绪，OpenVINO 设备枚举未执行 |
| Linux 复测、`nimble memcheck` | 未运行：未使用 Linux 验证环境；不把仓库历史结果算成本轮通过 |
| 发布归档 dry-run | 未运行：不在本轮发布执行范围，Python/Git 前提也未就绪 |

现有 `testGenAi` 任务要求以下四个环境变量全部存在，
然后在 ORC/ARC 下运行同一 LLM/Whisper 测试文件；库符号检查也被绑定在其中。
参考[任务定义](../openvino.nimble#L467-L479)：

```text
OPENVINO_GENAI_TEST_MODEL
OPENVINO_GENAI_TEST_WHISPER_MODEL
OPENVINO_GENAI_TEST_AUDIO_F32
OPENVINO_TOKENIZERS_PATH_GENAI
```

`OPENVINO_GENAI_C_LIBRARY` 是可选的显式 C 库路径；其依赖 DLL 仍需可被加载。
提供模型时应同时提交元数据、配置文件与校验值，不只提供模型目录名。

## 版本决策与发布门槛

### 建议的 v0.2.3

- 必须先解除 U1 环境阻塞，并完成 U2–U4 的稳定性验证和 U9 文档口径统一。
- U5–U8 为优先补充项；若对应验证未完成，必须继续标注“未验证”，
  不能把它们写成已完成特性或以跳过测试冒充成功。
- 真正复现的缺陷再实施修复，每个修复附成功和失败路径回归；不预设修复内容。
- 不新增主要公共 API，不默认切换设备，不扩展未经验证的 Runtime 版本。

### 独立规划的 v0.3.0

仅在维护者确认 U10 的用途、模块归属和 API/所有权设计后进入开发。
`asyncdispatch`、Remote Context 与请求池不是简单补齐声明，
必须有线程/设备相关证据，不应和稳定补丁捆绑上线。

### 将来发布需要同步的内容

- [版本元数据](../src/openvino/version.nim)与 [Nimble 清单](../openvino.nimble)。
- [CHANGELOG](../CHANGELOG.md)、[发布说明](../RELEASE_NOTES.md)、
  [英文 README](../README.md)、[中文 README](../README_zh-CN.md)。
- [兼容性](compatibility.md)、[C API 覆盖](c-api-coverage.md)、
  [GenAI 文档](genai.md)和[路线图](roadmap.md)。
- 如有实现决策，按现有要求更新中英文 [DEVLOG](../DEVLOG.md)，
  同步新增 API 的所有权、阻塞行为和异常说明。
- 复用[发布归档工具](../ci/release-archive.py)和
  [发布工作流](../.github/workflows/release.yml)，生成 ZIP、TAR.GZ 及各自
  SHA256 四项制品，验证可复现性和独立消费者安装。
- 保留 [LICENSE](../LICENSE)与 [NOTICE](../NOTICE)，不捆绑原生运行库、
  大模型或不具备再分发许可的样本。

本轮交付止于源码和评估。继续运行验证需要工具/库/模型路径或相应安装授权；
开发、提交、推送、tag 和发布分别需要明确授权。

## 后续环境安装与验证

用户随后授权安装编译器和开发环境。本节记录该次执行结果，
不将下列实测结果追溯为初次评估时已经完成的工作。

### 已安装的基础环境

| 组件 | 已安装版本 | 下载来源 |
|---|---|---|
| Nim / Nimble | 2.2.12 / 0.24.1 | Nim 官方 Windows x64 归档 |
| GCC / G++ | MinGW-w64 11.1.0，x86_64-posix-seh | Nim 官方推荐的 mingw64.7z |
| Python / pip | 3.12.16 / 26.3 | Astral python-build-standalone，20261201 构建 |
| OpenVINO Runtime | 2026.4.1，build 22982 | 与仓库 CI 一致的 Windows cp312 wheel |

四个安装归档均通过锁定的 SHA256 校验；来源和校验值保存在
`.nim_runtime/toolchain-downloads.json` 与
`.nim_runtime/runtime-install.json`。
Python 使用 Astral 构建的 CPython 独立发行包，不是 python.org 安装器。
OpenVINO wheel 仅解压用于 C API 开发，没有通过 pip 安装 Python OpenVINO 包。

工具链、运行库和缓存均位于项目的 `.nim_runtime/` 忽略目录，
没有修改系统或用户级 PATH、持久化执行策略、业务源码、版本号或原计划文件。
安装后的逐文件比对确认，官方归档中的 132 个文件仍与下载基线完全一致。
本机不需要 CMake 或 MSVC 即可完成此次 Nim + GCC 的 CPU 验证。

### 进入开发环境

在项目根目录执行：

```powershell
.\dev-env.cmd
```

该入口启动已配置环境的 PowerShell。进入后可直接运行：

```powershell
nim --version
gcc --version
python --version
nimble testIntegration
```

入口只为当前子进程设置工具 PATH、`NIMBLE_DIR`、临时目录及
`OPENVINO_ROOT`、`OPENVINO_INCLUDE_DIR`、`OPENVINO_LIB_DIR`。
关闭该开发终端后，不会留下全局环境修改。

### 实际验证结果

| 检查 | 结果与范围 |
|---|---|
| `nimble check` | 通过，包配置有效 |
| `nimble formatCheck` | 通过 |
| `nimble test` | 通过，无模型单元测试 |
| `nimble releaseCheck` | 通过，版本与发布元数据检查；不是发布动作 |
| `nimble testAbi` | 通过，Runtime C 头文件与 Nim 布局对照 |
| `nimble testSmoke` | 通过，真实运行库加载、符号及原生行为检查 |
| `nimble testLifecycle` | 通过，ORC / ARC 两种内存管理器 |
| `nimble testIntegration` | 通过，Windows CPU，Debug / Release 两种构建 |
| `nimble examples` | 通过，现有示例已编译并运行 |
| `nimble packagingCheck` | 通过，独立安装及外部消费者验证 |
| 当前工作区 `nimble lint` | 未通过，扫描到了 IDE 生成的 `.qoder/repowiki` 文档 |
| 官方归档隔离副本 `nimble lint` | 通过，75 个 Nim 文件、35 个 Markdown 文件及夹具校验 |

工作区 lint 的失败项是生成文档的末尾换行、H1、代码围栏和链接检查。
`tools/mdcheck.nim` 当前没有排除 `.qoder`，本次未修改其规则或 IDE 文档。
隔离源码 lint 通过不等于当前工作区 lint 通过，两种结果分别保留。

逐项退出码和输出位于 `.nim_runtime/logs/`，汇总清单位于
`.nim_runtime/environment-status.json`。

### 仍未覆盖的环境与验证

本轮安装和验证仅确立此 Windows x64 主机上的 Runtime CPU 基线。
未安装 GenAI C 运行库、Tokenizers 或大模型，也未更换 GPU/NPU 驱动。
`testGenAi`、`testHardware`、Linux `memcheck` 和发布归档 dry-run 未执行。
Runtime 验证通过不能替代 GenAI、其他设备、Linux 或最低 Nim 版本的实测。

U1 的本机工具链和 CPU 前提已解除；后续可处理 lint 输入目录边界，
再按 U2–U4 开展 GenAI 稳定性补测。新功能开发和发布仍需另行确认范围。

## 稳定性更新首批结果

用户随后授权开始稳定性更新。本节记录开发后的状态，前面的源码一致性、
环境安装和 lint 失败记录均保留为历史，不再代表当前工作区状态。
包版本仍为 `0.2.2`，Runtime/GenAI pin 未变，未提交或发布。

### 本批实现

- `tools/mdcheck.nim` 排除 `.qoder`，新增临时目录回归，确认普通目录和
  未知隐藏目录仍被检查；不修改 IDE 生成文档，也不放宽文档结构规则。
- `testGenAiLoader` 使用测试动态库和子进程，验证缺库、缺符号、失败后重试、
  编译期路径优先级、显式路径不回退和含空格路径。ORC/ARC × Debug/Release
  共 16 个隔离场景均执行断言，不把程序参数误当成 unittest 测试过滤器。
- C 桥单元测试验证 0–16 对属性的数量、顺序、输出与状态传递，拒绝 17 对
  属性和嵌入 NUL；三种 managed pipeline 均补充参数校验测试。
- `testGenAiSmoke` 拆出真实库的无模型检查，并补配置、JSON/history 的关闭、
  独立复制和失败路径；原 `testGenAi` 入口仍先运行 smoke，再运行真模型测试。
- CI 增加 Windows/Linux、最低/主版本 Nim 的离线加载器任务；同步开发指南、
  GenAI 文档、开发日志和 `CHANGELOG.md` 的 Unreleased 部分。

### 本机回归结果

| 检查 | 开发后的结果 |
|---|---|
| `check`、`formatCheck`、`lint`、`test`、`releaseCheck` | 通过；当前工作区 lint 已恢复 |
| `testGenAiLoader` | 通过；ORC/ARC、Debug/Release 共 16 个场景 |
| C 桥单元测试 | ORC/ARC 的 Debug 和 Release 均通过 |
| `testAbi`、`testSmoke` | 通过，范围是 Runtime，不是 GenAI 上游 ABI |
| `testLifecycle`、`testIntegration` | 通过；ORC/ARC 生命周期及 Debug/Release CPU 推理 |
| `examples`、`packagingCheck` | 通过；现有示例及独立消费者 |
| `testGenAiSmoke` 缺库负向检查 | 指向确定不存在的库，按预期退出 1，报告 `GenAiLibraryError` |
| `testGenAi` 缺模型配置检查 | 清空模型变量后按预期退出 1，提示缺少模型配置 |
| 新 smoke 与拆分后的模型测试 | ARC 编译通过；未执行真实 GenAI 成功路径 |

最新有效日志均在 `.nim_runtime/logs/` 下：

- `baseline-20261202-152651/test.log`：无运行库单元测试。
- `baseline-20261202-153055/testGenAiLoader.log`：实际执行 16 个场景的加载器回归。
- `baseline-20261202-153055/releaseCheck.log`：版本元数据。
- `baseline-20261202-152904/`：Runtime ABI、smoke、生命周期、CPU、示例和打包。
- `baseline-20261202-153948/`：修正新增探针文件换行后的 formatCheck 和完整 lint。
- `baseline-20261202-152940/`：两项预期失败的 GenAI 缺依赖检查，不能计为原生成功。

安装阶段的 `.nim_runtime/environment-status.json` 保留为当时的快照。
上述最新日志取代早期开发轮次中的编译错误、空跑和格式失败结果。

### 后续仍需验证

本批完成 U2 的离线加载器回归和任务拆分、U3 的桥接实参边界；U4 只新增了
部分待真实库执行的 smoke 测试，不能据此标记 U2–U4 全部完成。
仍需匹配的 GenAI C 库与头文件、Tokenizers 和授权模型，完成全量 GenAI ABI、
回调布局/异常/重入、原生释放失败路径及 Windows LLM/Whisper/VLM 实测。
Linux CI、最低 Nim、GPU/NPU 和非 ASCII GenAI 路径也未在本机验证。

## 0.2.3 本地候选实施记录

### 摘要

本轮按批准计划实现 `0.2.3` 稳定性补丁，保留前述评估和首批测试记录。
当前是本地候选，未提交或发布；批准的计划文件没有修改。

### 背景与范围

保留 `Shape`、`ElementType`、异常继承、公共签名和导入路径，以及共享
Handle 别名与独立 JSON copy 的合同。不修改 Resonance，不添加请求池，
不改变设备默认行为。Runtime 仍为 `2026.4.1`，GenAI 为 `2026.4.1.0`；
主 Nim 为 `2.2.12`，最低声明为 `2.0.0`。

本机使用 Windows x64、Nim `2.2.12`、Nimble `0.24.1`、GCC `11.1.0`
和 Python `3.12.16`。官方 GenAI 归档提供匹配的 Runtime、GenAI C 库和
Tokenizers；归档 SHA256 为：

```text
437dc85e0fa60d2231b28f323c9b06ee27bc5eb4d3285fb266f9dd5fb012d0b8
```

开发入口仍是 `dev-env.cmd`，只设置当前进程/子进程环境，变量名使用英文
ASCII。没有改驱动、全局 PATH 或下载模型。

### 实施方案

- 三种 Pipeline 用私有共享状态保护全部原生调用；拒绝同对象/别名重入。
  handler 内关闭立即使别名逻辑关闭，C 返回后最多释放一次；异常路径同样清理。
  局部状态强引用保证 handler 重绑定不提前释放；`close()` 不自动 STOP/CANCEL。
- 字符串共用容量合同：零测量保留空值；正容量可转为 `int`；填充后验证
  `1 <= returned <= capacity` 及末尾 NUL。保留原生状态异常，不自动重试。
- 通用 Handle 只修正注释，补释放重入与失败不重试测试，不改变 Tensor 生命周期。
- C 函数指针收紧 Nim 异常效果，私有 Pipeline 释放适配器只接受已被 Handle
  容纳的可捕获异常；公共 `StreamHandler` 签名不变。
- 新增 GenAI ABI、独立合同 stub 和逐声明对照；扩展真实 smoke 和模型测试。
  CI 的 ORC 项接入内部完整矩阵，未触发远程 CI。
- 元数据、双语 README、变更日志和相关文档同步为候选；`releaseCheck`
  和单测新增中文 README/RELEASE_NOTES 当前版本检查。

### 本轮验证

专项测试已执行：合同 11 场景 × ORC/ARC × Debug/Release；缓冲区七项和
Handle 18 项覆盖同一矩阵；GenAI ABI 三项；真实无模型 smoke 九项 × ORC/ARC。
八个固定头文件的 150 个固定声明及三个构造器对照没有发现签名差异。
声明对照、布局/调用探针和动态符号解析是三类证据，均不称全量 ABI 验证。

本轮验收结果如下，不使用前轮 `baseline-*` 日志替代新代码结果。
所有通过项退出码为 `0`；负向检查按预期退出 `1`，不计为原生成功。

| 检查命令 | 本轮结果与范围 |
|---|---|
| `nimble check`、`nimble formatCheck`、`nimble lint` | 通过；86 个 Nim 文件、36 个 Markdown 文件及四个夹具 |
| `nimble test` | 通过；包含版本文档一致性、字符串和 Handle 回归 |
| `nimble testGenAiLoader` | 通过；离线加载器的 ORC/ARC × Debug/Release 场景 |
| `nimble testGenAiContract` | 通过；44 个隔离场景，包含仅重绑定变量时的状态保活 |
| `nimble testGenAiAbi` | 通过；真实头文件三项布局/调用测试，不加载库 |
| `nimble testGenAiSmoke` | 通过；真实 GenAI 库九项 × ORC/ARC，无模型 |
| `nimble testAbi`、`nimble testSmoke` | 通过；Runtime 真实头文件与运行库 |
| `nimble testLifecycle` | 通过；单测及 Runtime 生命周期，ORC/ARC |
| `nimble testIntegration` | 通过；Windows CPU，Debug/Release |
| `nimble examples` | 通过；编译并运行现有示例 |
| `nimble packagingCheck` | 通过；独立安装 `0.2.3`，外部消费者 CPU 推理正确，GenAI 保持未加载 |
| `nimble releaseCheck` | 通过；版本和元数据一致，不是发布动作 |
| `python ci/release-archive.py --self-test` | 通过；归档工具规则自检，不生成正式归档 |
| `python tools/check_genai_headers.py <include>` | 通过；150 + 3 个声明对照，擦除 const，保留指针层级 |
| `tgenai_integration.nim` 编译 | ORC/ARC × Debug/Release 均通过；没有 `-r`，未运行真实模型 |
| ABI include 路径边界 | 带空格路径任务及强制 C 重编译通过；显式无效路径/缺头文件均按预期退出 `1` |

日志位于 `.nim_runtime/logs/`，各目录均有 `summary.json`，包含完整命令、    
实际/预期退出码和耗时；`environment.json` 记录本机工具及库路径，
`version-*.log` 保存版本输出，每项任务另有同名 `.log`：

- `candidate-023-20261202-165147/`：格式、lint、合同、元数据、归档自检、
  声明对照、模型测试仅编译和 ABI 路径边界。
- `candidate-023-20261202-165258/`：Runtime ABI/smoke/CPU、示例、安装消费、
  真实 GenAI 无模型 smoke。消费者确认 45 个安装文件均为源码或元数据。
- `candidate-023-20261202-165807/`：单测、离线加载器、Runtime 生命周期。
- `candidate-023-20261202-170731/`：收尾格式/lint/元数据/ABI 复查，以及
  声明工具在 Python `-O` 下对真实头文件和故意改名副本的正向/负向检查。
  副本位于日志目录，不修改安装头文件；负向结果不计为声明对照成功。

记录器为本机 `.nim_runtime/run_023_checks.py`，不随 Nimble 包安装。
复跑主验收可在项目根目录执行：

```powershell
. .\.nim_runtime\activate.ps1
python .nim_runtime/run_023_checks.py --extra
```

开发中修正了 cstring 测试写入、C 指针异常效果、Pipeline release 类型转换、
closure 捕获 lent 循环变量及 stub metrics 符号名称等问题，随后重新执行上述
测试。没有把早期失败或只编译的结果计为运行通过。

写作核对保留 README 导航、CHANGELOG 版本历史和 DEVLOG 双语对应；设计记录
区分摘要、背景与范围、方案、验证和限制。证据分层、标题和链接已逐项核对。
Markdown 检查通过不代表获得 Google 规范认证。

### 限制与发布条件

- 同一 Pipeline 跨线程使用不受支持；本版只支持调用线程内同步回调。
  调用中 config、history、images 必须保持打开且不变。
- 原生调用不返回时，延迟关闭无法完成；返回值校验不能防止原生越界写。
- stub 不验证真实 GenAI 结果生命周期；无模型 smoke 不证明真实推理。
  本轮真实模型、最低 Nim、Linux、Valgrind、GPU/NPU 和远程 CI 未执行。
- 未定位 `clang-format`，当前 CI 也没有版本 pin；已修正 `STYLE_GUIDE.md`
  的原有声明。未安装或升级 formatter，C 格式工具检查未执行；Nim 的
  `formatCheck` 通过不能等同于全部格式门禁通过。
- 当前来自源码归档，无 `.git`，未定位 Git。正式归档要求干净 Git 工作树和
  `git archive HEAD`；不初始化替代仓库，也不把工作区 ZIP 冒充发布制品。
- 没有提交、推送、tag、发布或生成正式归档；元数据检查和归档工具自检通过
  也不等于发布就绪。

### 正式发布准备复查

用户选择准备正式发布后，重新执行 `nimble releaseCheck` 和
`python ci/release-archive.py --self-test`，均退出 `0`。本次仅复查发布
前提，没有重跑上方完整测试矩阵，也没有将工具自检计为正式归档通过。

核对当前发布工作流后，补充了
[发布前检查](../CONTRIBUTING.md#发布前检查)，并修正贡献指南中
`clang-format` 已由 CI 固定版本的旧声明，与 `STYLE_GUIDE.md` 保持一致。

该次复查时的阻塞与授权边界（后续进展见下一节）：

- 当前目录没有 `.git`，激活后的开发环境未定位到 Git，无法确定本地候选的
  发布提交。下一步需要确认 Git 工具及真实仓库工作树的建立方式；保留当前
  源码和隔离运行环境，不初始化无历史的替代仓库。
- 发布日期尚未确认；未创建 tag、归档或校验文件。归档预演需要干净、已提交
  的候选工作树；提交动作需单独授权。
- 远程 CI、最低 Nim、真实模型及其他未验证范围仍按前节记录；C formatter
  工具检查仍待补齐，没有将这些限制改为通过。
- 手动 release 工作流会上传 Actions artifact，但不创建 GitHub Release；
  推送 `v*` tag 会自动触发发布。未触发任何远程工作流、推送或发布动作。

### 提交与合并准备

后续已完成 Git `2.56.1.windows.2` 和 GitHub CLI `2.106.0` 的隔离安装及
官方 SHA256 校验。工具版本、匿名公开仓库读取和 `releaseCheck` 均通过。
这些工具及安装收据保留在忽略的 `.nim_runtime` 中，不进入源码提交。

维护者随后完成官方授权，并明确要求提交和合并。Git HTTPS 克隆连接重置或
超时，提交路径因此采用 GitHub Git Data API：以远程最新 `main` 提交为父节点，
保留未修改的文件和已有历史，在独立分支创建 PR，不覆盖其他 PR。

提交前重新核对源码差异和本地门禁；合并以该 PR 的 CI 结果为准。候选仍未
正式发布，不创建 `v*` tag 或 Release，不把源码合并等同于发布制品验证。

### 0.2.3 合并结果

[PR #6](https://github.com/AbyssGG/OpenVINO-Nim-API/pull/6) 的 18 项必需
CI 全部通过后正常合并，main 为 `270050166a3b78754400038eacf98244d5ccab40`。
[合并后 CI](https://github.com/AbyssGG/OpenVINO-Nim-API/actions/runs/47029658368)
也已通过；Valgrind 按条件跳过。未改变 PR #2，没有创建 tag、Release 或正式
归档。上述本地候选阶段的未提交、未运行 CI 记录保留为历史事实。

## 0.2.4 与 OpenVINO 2026.5 迭代

### 摘要

当前本地未发布候选为 `0.2.4`，Runtime 固定 `2026.5.0`，GenAI 固定
`2026.5.0.0`。先执行未修改源码的新 SDK 隔离测试，再更新基线及文档。

### 背景与范围

官方稳定版新增 GenAI TTS C 头文件，但原有 Runtime 18 个头文件、GenAI
八个功能头文件和 `visibility.h` 与旧版一致。本轮升级已有功能的依赖，
不新增 TTS，不下载模型，不修改 Resonance，也不自动提交或发布。

### 方案

- 同步包版本、Runtime 常量、CI wheel URL/SHA256、元数据断言与安装说明。
- 保留原 `isSupported()` 守卫，新 major/minor 为 `2026.5`；Linux 默认
  候选为无版本名及 `.2650`，不跨系列回退。
- 保留既有 GenAI 153 个符号及公共签名，明确它们不覆盖新版 TTS C API。
- 使用隔离 SDK 和 Windows wheel 分别验收，避免混用两套 DLL。

### 验证

更新前共 828 次检查通过，仅四组 CPU 配置中的旧版号守卫失败。源码摘要
前后一致；未删断言或放宽测试。更新后使用新 pin，完整 SDK 的 32 个命令
及独立 Windows wheel 的 22 个命令均退出 `0`，分别有 992 / 811 次检查
通过，包含全部四组版本守卫，没有失败例外。两个官方 CI wheel 均通过完整
摘要及 18 个 Runtime 头文件核验。本机激活入口已切换新版 SDK，旧安装保留，
未修改全局 PATH。结果、命令和日志见
[新版兼容性记录](compatibility.md#024--openvino-20265)。

### 限制

本轮本机为 Windows 10 x64 / Nim 2.2.12；Linux wheel 内容核验不是 Linux
执行。没有新版远程 CI、最低 Nim、GPU/NPU、Valgrind 或 GenAI 真模型结果。
0.2.3 CI 和历史硬件/模型结果不代替本轮回归。TTS 绑定需另行设计所有权、
回调和音频输出测试；本轮也不扩展请求池或 remote context。

## 0.2.4 合并前复查与后续修复方向

### 摘要

复查对象为 `2700501` 到 `cf0adf8` 的 26 个文件，以及相关加载、版本检查、
GenAI 回调与生命周期路径。未发现此次升级引入的高置信度合并阻塞缺陷。
下列优先级表示后续验证或工程补齐顺序，不表示已复现故障，也不表示实现完成。

维护者已授权将候选和本次评估合并。通过现有受保护 PR 流程执行，要求目标
提交的 18 项必需 CI 通过；不绕过检查、不强推、不创建 tag 或 Release。
本文记录合并前证据；实际 CI 和合并状态以对应 PR 为准。

### 背景与边界

Windows SDK 和独立 wheel 已完成前节验收，提交前另行复跑 `check`、
`formatCheck`、`lint`、`test`、`releaseCheck`，全部通过。已测源码摘要
与 `cf0adf8` 候选一致。本次复查没有重新执行真模型或硬件测试。

版本守卫只比较 major/minor，且由调用者显式启用；生成期间输入必须保持
打开且不变；同一 Pipeline 不支持跨线程使用。这些是已声明的合同，不是
本次升级新增的缺陷。TTS 未绑定属于范围排除，不与回归修复混为一谈。

### 方案与优先级

#### P1：完成新基线的 Linux 与最低 Nim 验收

- 证据：[CI 矩阵](../.github/workflows/ci.yml) 已覆盖 Linux/Windows、
  Nim `2.0.0` 和 `2.2.12`；[库名测试](../tests/unit/tlibrary.nim)
  的 Linux 分支验证 `.2650` 及不跨系列回退。此前仅核验了 Linux wheel
  内容，不能据 Windows 结果声称 Linux 执行通过。
- 影响：Linux 部署时的动态依赖解析、CPU 推理及最低编译器兼容性仍需针对
  新候选验证。这是依赖升级后的待验收组合，尚无已确认失败。
- 方向：先执行现有 CI。若失败，再依据日志修复加载路径、依赖或兼容性问题；
  不预先放宽版本断言或修改绑定签名。
- 验收：目标提交的 Linux ABI、smoke、CPU 集成、示例及安装消费通过；
  最低 Nim 对应的编译、单测及离线合同作业通过。最低 Nim 作业通过不等于
  最低 Nim 下的真实 Runtime 推理通过，后者须另行记录。

#### P1：验证新版 GenAI 原生回调与结果生命周期

- 证据：[流式回调](../src/openvino/genai.nim) 使用调用栈上下文；
  [共享状态](../src/openvino/private/genai_state.nim) 管理重入拒绝与延迟
  释放。[离线合同](../tests/genai/tgenai_contract.nim) 已覆盖这些路径，
  但 stub 无法证明新版原生模型生成遵循相同的线程和返回时序。
- 影响：真实流式生成依赖同步回调合同。此处记录验证风险，不声称已经发生
  返回后回调、悬空访问、重复释放或原生线程异常。
- 方向：使用维护者提供且获准使用的模型，核验调用线程、回调时序、
  STOP/CANCEL、回调异常、别名关闭和重入拒绝；不自动下载模型或扩大线程支持。
- 验收：ORC/ARC 下原生返回后不再回调，延迟释放只发生一次；结果及 metrics
  的读取、独立持有和关闭行为符合所有权合同。分别记录 LLM、VLM、Whisper
  的已测模型与路径，未测 Pipeline 不随其他模型的通过结果一并标绿。

#### P2：将原生 GenAI 无模型验证接入可重复的 CI

- 证据：现有 CI 的 GenAI 步骤运行 `testGenAiLoader` 和
  `testGenAiContract`，属于离线验证；原生 GenAI ABI、声明对照和真实库
  smoke 目前依赖本地 SDK 验收，CI 的 Runtime wheel 不代表完整 GenAI SDK。
- 方向：独立固定官方 GenAI SDK 来源与 SHA256，设置匹配的头文件和动态库
  路径，加入声明对照、`testGenAiAbi` 和 `testGenAiSmoke`；保留基础导入
  不加载 GenAI 的测试，不把 SDK 二进制提交或安装进 Nim 包。
- 验收：干净 runner 上原有 150 个声明及三个构造器对照通过，ABI 探针强制
  重编译，153 个符号及无模型 smoke 通过。缺库、缺符号或摘要错误必须失败；
  输出记录 SDK 版本和实际路径，不能将该作业通过称为真模型推理通过。

#### P2：补齐 C formatter 的固定版本与工具检查

- 证据：[贡献指南](../CONTRIBUTING.md#发布前检查) 和
  [风格指南](../STYLE_GUIDE.md) 已记录 `clang-format` 尚无 CI 版本 pin。
  Nim 的 `formatCheck` 不是手写 C 适配器和 ABI 探针的格式检查。
- 方向：选定并固定同一工具版本，依据已有 `.clang-format` 增加只检查、
  不写回的本地/CI 入口；纯格式调整与行为修改分别提交。
- 验收：固定版本可复现检查结果；人为引入格式差异时门禁失败，运行检查
  不改写源码。完成前继续保留发布限制，不能将其写成已通过的格式门禁。

### 验证与限制

以上方向来自代码复查及现有验收记录，不是承诺全部实现的下一版本计划。
本轮仅补充文档、提交和合并；若 CI 报告新的失败，以实际日志重新判断是否
阻塞合并，不以本节“未发现阻塞缺陷”覆盖失败结果。

GPU/NPU、新版 GenAI 真模型、最低 Nim 真实 Runtime 推理及 Valgrind 仍有
独立验证边界。设备发现、头文件一致、符号解析、离线合同和模型推理属于
不同证据层次。加载器并发首调没有在本轮验证，也未据此认定存在已复现竞态。
