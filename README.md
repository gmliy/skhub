# skhub 🧰

个人 AI 编程工具箱。换服务器时一条命令装齐，全部拉上游最新版。

## 包含

| 工具 | 用途 |
|---|---|
| [agent-skills](https://github.com/addyosmani/agent-skills) | Addy Osmani 工程技能集：spec / plan / build / test / review / ship |
| [Context7 MCP](https://github.com/upstash/context7) | 查最新框架文档，不用过期 API |
| [UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | 前端设计系统与 UI 规范 |
| [GitHub CLI](https://cli.github.com) | 命令行操作 GitHub |
| [Antigravity CLI](https://antigravity.google/docs/getting-started/) | Google 终端 AI 编程工具，命令 `agy`（**默认安装**） |
| Muse | OpenAI 终端 AI 编程工具，命令 `codex`（可选，`--codex`） |
| Claude Code | Anthropic 终端 AI 编程工具，命令 `claude`（可选，`--claude`） |

## 新服务器安装

```bash
git clone https://github.com/gmliy/skhub.git
cd skhub
bash install.sh
```

> 提示：这样默认安装的 AI CLI 就是 **Antigravity CLI（agy）**，不用加任何参数。
> 想再加 Codex / Claude Code，见下方可选参数。

注意：克隆后必须先 `cd skhub` 再跑 `bash install.sh`，在克隆目录外面跑会报 `No such file or directory`。脚本用 `bash install.sh` 跑，不依赖可执行权限。
已经克隆过的机器不用重新克隆，直接更新再装：

```bash
cd ~/skhub && git pull && bash install.sh
```

装完登录一次，只跑这一条：

```bash
bash login.sh
```

它依次登录 gh、Context7、agy，以及已可选安装的 Codex / Claude Code
（都用设备码，手机浏览器打开链接输码批准），已登录或没装的自动跳过。
只想登录某一个：`bash login.sh gh`（或 `ctx7` / `agy` / `codex` / `claude`）。
脚本幂等，重复跑只更新。

可选参数：

AI CLI 默认只装 Antigravity CLI（agy），Codex / Claude Code 按需加装：

```bash
bash install.sh                # 默认：agy
bash install.sh --codex        # agy + Muse
bash install.sh --claude       # agy + Claude Code
bash install.sh --all-ai       # agy + Codex + Claude Code 全装
bash install.sh --skip-agy --codex   # 不要 agy，只装 Codex
bash install.sh --skip-gh      # 跳过 GitHub CLI
bash install.sh --ai codex     # 只为某个工具装 skills：claude | codex | cursor | antigravity
```

## 挂载到项目

UI/UX Pro Max 官方用法是挂进项目。自己进项目目录后跑：

```bash
bash ~/skhub/project.sh               # 默认挂给 agy，生成 .agents/skills（Codex 也读这个目录）
bash ~/skhub/project.sh --ai claude   # 挂给 Claude Code，生成 .claude/skills
bash ~/skhub/project.sh --ai cursor   # 挂给 Cursor，生成 .cursor/skills
```

install.sh 也已把 UI/UX Pro Max 和 agent-skills 链进 agy 的全局目录
`~/.gemini/config/skills`，不挂项目 agy 也能用；挂进项目的好处是 skills
随仓库走，换机器/分享给别人克隆下来就有。Context7 是全局 MCP 配置，不用逐个挂。
Context7 已写入 agy / Cursor / Codex 的 MCP 配置，不登录也能用（匿名额度较低，
免费账号的 API key 额度更高，key 不要写进这个公开仓库）。
提问时加 `use context7` 即可查最新文档，agy 里可用 `/mcp` 查看连接状态。

## 更新

在 skhub 目录里重跑 `bash install.sh`。
