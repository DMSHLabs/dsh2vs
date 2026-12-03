# dsh-plugin.org 收录申请（存档）

提交于 dsh-plugin.org 的插件市场，issue：<https://github.com/dshplugin/dsh-plugin-hub/issues/502>

状态：**已收录**（2026-10-29）。详情页：<https://dsh-plugin.org/zh/plugins/aaalzk/dsh2vs> ·
英文版 <https://dsh-plugin.org/plugins/aaalzk/dsh2vs>。收录后按本站惯例给了一枚
`https://dsh-plugin.org/badges/listed.svg` 徽章，已回填到两个 README 的徽章行。

## 本站要求 → 本仓库对应物

| dsh-plugin.org 要求 | 本仓库 |
|---|---|
| 公开仓库 | <https://github.com/aaalzk/dsh2vs> |
| GitHub topic `dsh-plugin` | 已添加（另有 mcp / visual-studio / cpp / msbuild / debugger / windows） |
| README 含安装命令 | `dsh plugin --profile web add dsh2vs` |
| 导出 `apply(ctx)` | `index.js`（配置型 bundle，`apply` 为空实现，业务在 .NET 桥进程） |
| 根目录 `package.json` | 已添加，声明 `dsh.bundle.patch` |
| 能力分类（11 类选一） | 集成与连接 |
| 许可证 | MIT |
| 信任信号 | README 的「作为 DSH 插件安装」表格 + 真实 JSON 输出 + 权限/外部服务说明 |

## 提交正文（与 issue #502 一致）

### 仓库地址
https://github.com/aaalzk/dsh2vs

### 一句话价值
装完之后 DSH 能直接加载 VS 的 C++ 解决方案、用 MSBuild 编译、用 cdb 下断点看调用栈与变量，
并在崩溃或启动失败时自己给出结论（缺哪个 DLL / 是不是 CRT 断言）；不需要装 VSIX、不需要
Visual Studio 开着、不会被「项目已过期，是否重新生成」这类模态框卡死。

### 能力分类
集成与连接

### 安装命令
```
dsh plugin --profile web add dsh2vs
```

### 兼容与运行要求
- DSH：任意近期版本（配置型 bundle，注入 `@deepseek-ai/dsh-mcp-client` 指向 `http://127.0.0.1:8790/mcp`）
- 平台：Windows 10/11 x64（依赖 cdb.exe 与 MSBuild）
- 运行环境：.NET 9 SDK；VS 2022 C++ 工具链；Windows SDK 的 Debugging Tools for Windows
- **桥要先启动**：`.\scripts\start.ps1 -Workspace <你的C++工程目录>`，默认监听 127.0.0.1:8790

### 补充说明
- **插件形态**：配置型 bundle。业务在独立的 .NET 桥进程里（刻意不进程内：进程内的 VS 方案会阻塞在
  VS UI 线程，一弹模态框就废了）。`apply(ctx)` 空实现是官方 mcp-bundle 规范的做法。
- **权限**：读写工作区内的工程与构建产物；以子进程方式启动 `MSBuild.exe` 与 `cdb.exe`
- **外部服务**：只连本机 `127.0.0.1:8790`；无遥测、不上传代码；默认不连符号服务器
- **已知限制**：仅 Windows + C++/MSBuild；托管 .NET、混合模式调试未覆盖
- 若之前手动配置过 `serverName: vs` 的 MCP，请先删除该条再装插件，避免重复注册

## 待办

- [x] 已收录，详情页地址已回填到 README 徽章（中文页用 `/zh`，英文页用不带的）——见上方状态行
- [x] NPM 包已发布（`dsh2vs@0.1.1`），安装命令已是 `dsh plugin --profile web add dsh2vs`，
      才会出现在 DSH 内的「插件中心」
- [ ] 补一张真实截图或 GIF（Plugin Manager 里的插件条目 + 一次 build→debug 会话）

## 收录页与我们的口径差异（存档）

- 站点的「仓库简介 / FAQ」是**独立重写**的，不是从本仓库抓的：事实层面（端口 8790、安装命令、
  `mcp__vs__*` 40+ 工具、MIT、仅 Windows+C++）与 README 一致，可放心引用。
- 唯一一处偏差：FAQ 把 **.NET 9 SDK** 写成始终必需；实际只有源码构建（README 第 1 步 B、MCPB 之外）
  需要，绿色版自带运行时。README 侧已补注这一点，站点文案如在意可提 issue 更正。
- 站点标注 `已验证` / `已确认` 是他们对仓库的审核结论，不是我们的自称——README 仍保持「非官方、
  独立第三方」的表述，两者不冲突。

## 其他渠道调研（2026-11-05）

DSH 插件目录不止 dsh-plugin.org。实测规模与状态：

| 渠道 | 规模（实测） | 我们的状态 | 提交方式 |
|---|---|---|---|
| [dsh.so](https://www.dsh.so/) | 25,482 artifacts（npm 包 + 仓库 + 桌面应用，口径最宽） | **已自动收录**，但 L5 失败 | 打 `dsh-plugin` topic 自动索引；[投稿页](https://www.dsh.so/submit/)可补/纠 |
| [dsh-plugin.org](https://dsh-plugin.org/zh/plugins) | 20,593 topic 仓库 / 10,000+ 精选 | 已收录（已验证） | 已办完，见本文上半 |
| [dshpacks.com](https://dshpacks.com/) | 4,452（3,170 深审） | 未收录（页面 404） | 邮件投稿，主题 `dshpacks plugin submission`（地址在 Submit 页，Cloudflare 遮挡需浏览器打开）；**明确排除非英文条目**，投稿要点明 `README_EN.md` |
| [dsh-meme-hub](https://dsh-meme-hub.cdqyfdbymn.me/) | 2,863 | 未收录 | `/submit` 表单，偏娱乐向，优先级低 |
| [dshopen.org](https://dshopen.org/) | 1,031 | 未收录 | 索引仓库 `polang233/dsh-plugin-index`，带审核记录 |
| [deepseek-harness-plugin.com](https://deepseek-harness-plugin.com/) | 501 精选 | 未收录 | [表单](https://deepseek-harness-plugin.com/submit/)，人工审、通常几天，门槛最低 |
| [awesome-dsh-plugin](https://github.com/awesome-dsh-plugin/awesome-dsh-plugin) | 精选列表（10.6k★）+ 自带 `index.json` | **准备中** | PR 加 `data/plugins/aaalzk__dsh2vs.yml`，稿件见 [awesome-dsh-plugin/](awesome-dsh-plugin/PR.md) |
| 官方 MCP Registry | MCP 生态最大目录 | 已收录 `io.github.aaalzk/dsh2vs@0.1.0` | 见 [registry-publish.md](registry-publish.md) |

口径提醒：dsh-plugin.org 数「topic 仓库」，dsh.so 数「artifacts」，两者不能直接比大小；按人工精选，
dsh-plugin.org（10,000+）仍是最大的。

### dsh.so 的 L5 失败：原因与处置

[dsh.so 页面](https://www.dsh.so/artifact/dsh2vs/)公开显示：Trust Silver、Risk Low、安全扫描
0 critical / 0 high，L1–L4 全过（沙箱里 `dsh plugin --profile web add dsh2vs@0.1.1` 真装成功），
**L5 失败**（`plugin tree failed to load` / `HTTP endpoint served ✗`）。

原因是设计使然而非缺陷：bundle 里 `failOnStartupError: true`，沙箱没有 .NET 桥 → mcp-client 连
`127.0.0.1:8790` 失败 → 整个 profile 起不来。任何没有桥的自动化冒烟测试都会这样判。

处置（C 方案，2026-11-05 定）：

- **默认保持硬失败**——桥没起就明确报错，不静默丢工具；这是产品判断，不因榜单分数改。
- **另发一个可选覆盖补丁** [`soft-fail.yml`](../soft-fail.yml)：`- id: dsh2vs` 把该行 `config` 整体替换成
  `failOnStartupError: false`。用法 `dsh --profile web --patch ...\node_modules\dsh2vs\soft-fail.yml`，
  或把那段贴进 profile 的 `cordis.patch.yml`。已在 0.2.1-rc.5 上实测：`--dump-config` 显示
  `# == dsh2vs, patched by ...soft-fail.yml`、只有一行、`failOnStartupError: false`。
- 已在 README、README_EN、FAQ Q14 写明，供 CI / 沙箱 / 还没装桥的机器使用。
- 版本：`soft-fail.yml` 随 **0.1.2** 打进 npm 包（`files` 字段已加）；0.1.1 及更早只能走「贴进
  profile 的 `cordis.patch.yml`」这一种方式。
- dsh.so 的 L5 仍会失败（他们测的是默认配置）——若有人问，口径是「L5 需要本机 .NET 桥，沙箱没有；
  主配置故意硬失败，另提供 soft-fail 变体」。



