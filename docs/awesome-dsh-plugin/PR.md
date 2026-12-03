# awesome-dsh-plugin 投稿（准备稿，2026-11-05）

目标仓库：<https://github.com/awesome-dsh-plugin/awesome-dsh-plugin>
规则来源：[contributing.md](https://github.com/awesome-dsh-plugin/awesome-dsh-plugin/blob/main/contributing.md)

**要点**：两个 README 是脚本从 `data/plugins/*.yml` 生成的，**不要手工改 README**；一个 PR 就是新增
**一个 YAML 文件**（最多 3 条，我们只要 1 条）。

## 要提交的文件

路径：`data/plugins/aaalzk__dsh2vs.yml`（文件名 = `owner__repo.yml`）

内容见同目录 [`aaalzk__dsh2vs.yml`](aaalzk__dsh2vs.yml)：

```yaml
url: https://github.com/aaalzk/dsh2vs
name: aaalzk/dsh2vs
category: dev
description:
  en: '...'
  zh: '...'
```

分类取 `dev`（Development & Runtime：开发工具/SDK/调试/运行时管理）——它就是 C++ 工程的编译与调试桥。
可选字段 `icon:`（GitHub 托管的 png/jpg/webp，方形约 96px）和 `tarball:` 都没用；截图可以以后在我们
仓库自己放 `screenshots.json`，不用进这个 PR。

## 提交步骤

```powershell
# 1) fork 后克隆（用你自己的 fork 地址）
git clone https://github.com/<你的账号>/awesome-dsh-plugin.git
cd awesome-dsh-plugin
git checkout -b add-aaalzk-dsh2vs

# 2) 放文件
#    把本目录的 aaalzk__dsh2vs.yml 复制到 data/plugins/aaalzk__dsh2vs.yml

git add data/plugins/aaalzk__dsh2vs.yml
git commit -m "Add aaalzk/dsh2vs (dev): VS C++ build+debug bridge"
git push -u origin add-aaalzk-dsh2vs
```

然后开 PR（标题/正文见下）。

## PR 标题

```
Add aaalzk/dsh2vs — VS C++ build & debug bridge (dev)
```

## PR 正文（可直接粘贴）

```markdown
New entry: `data/plugins/aaalzk__dsh2vs.yml` (one file, nothing else touched).

**What it does.** aaalzk/dsh2vs is a Windows-only bridge for Visual Studio C++ projects. The plugin
bundle inserts one `@deepseek-ai/dsh-mcp-client` row pointing at a local service; that separate .NET
bridge (its own repo, same one) loads a `.sln`, builds it with MSBuild, and debugs it through `cdb` —
breakpoints, call stacks, locals, crash dumps. No VSIX, and Visual Studio never has to be running.
Its point of difference: it never touches the VS UI thread, so a modal dialog, an RDP disconnect or a
VS restart cannot block the agent.

**Why `dev`.** It is developer tooling: solution parsing, MSBuild invocation, cdb sessions — the same
bucket as other build/debug/runtime plugins. Change it if you think `tools` fits better.

**Checklist against contributing.md**

- `dsh.bundle` manifest: `package.json` → `"dsh": { "bundle": { "patch": "./cordis.patch.yml" } }` ✅
- Repo age: created 2026-10-27 ✅
- `dsh-plugin` topic: present ✅
- Published to npm: `dsh2vs@0.1.1`, and its `repository` field points back at this repo ✅
- Description accuracy: everything above is in the code — solution loading, MSBuild, cdb, the
  127.0.0.1:8790 endpoint. No tool counts or API names are claimed, so there is nothing to miscount.
- Not a meta-package: it is not a bundle of other plugins. It composes configuration (one MCP client
  row) for its own service, which the "bundle that does something itself" clause allows.
- Duplicate check: no MSBuild/cdb/Visual Studio bridge on the list today.

**Caveats worth knowing as a reader.** The bridge is a separate download and must be running before
the tools appear; if it is not, the profile fails to boot on purpose (`failOnStartupError: true`, so
tool loss is loud, never silent). For CI or a sandbox without the bridge there is an opt-in
`soft-fail.yml` overlay in the same repo.

No screenshots declared yet — storefronts can fall back to README extraction.
```

## 合并后会多得到什么

- README 生成后出现在 **Development & Runtime** 分类；
- 同一份数据发布为 `index.json`（`cdn.jsdelivr.net/npm/dsh-plugin-catalog/index.json`、
  `awesome-dsh-plugin.com/index.json`、`dshmarket.com/index.json`），DSH 0.2.1+ 的
  **Plugins → Discover → Index sources** 加一条源就能搜到并一键安装——等于同时进了「列表 + 内置插件中心」。

## 卡点预案

| 可能的意见 | 回复口径 |
|---|---|
| 「它依赖一个外部 .NET 进程，不算插件」 | bundle 自己做的事是配置 MCP 客户端行并定义端点；真正的功能在本项目的 .NET 服务里，仓库是同一个。contributing 里「composes configuration」明确算插件 |
| 「描述里写了 Windows-only」 | 这是事实（MSBuild / cdb / PE 全是 Windows 侧），写出来比让用户装完才发现好 |
| 「分类不合适」 | 维护者会直接改，不会打回；`dev` 或 `tools` 都讲得通 |
| 「没有 npm 下载量」 | 已发布 `dsh2vs@0.1.1` 且 `repository` 指回仓库，映射会自动采集，无需在 yml 里写 `npm:` |
