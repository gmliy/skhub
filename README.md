# skhub 🧰

个人 AI 编程工具箱。换服务器时一条命令装齐，拉上游最新版（OpenCode 锁定 2.5.1，原因见下）。

## 包含

| 工具 | 用途 |
|---|---|
| [agent-skills](https://github.com/addyosmani/agent-skills) | Addy Osmani 工程技能集：spec / plan / build / test / review / ship |
| [Context7 MCP](https://github.com/upstash/context7) | 查最新框架文档，不用过期 API |
| [UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | 前端设计系统与 UI 规范 |
| 额外精选技能 | 单个挑选、稀疏克隆：vercel-react-best-practices（Vercel React/Next.js 性能规范）、webapp-testing + skill-creator（Anthropic 官方）、verification-before-completion（obra/superpowers）、ponytail（最小改动）、mattpocock/skills 精选 7 个（grill-me/grilling/handoff/domain-modeling/codebase-design/triage/improve-codebase-architecture） |
| [Agent Reach](https://github.com/Panniantong/Agent-Reach) | 只读搜/读各平台（GitHub/YouTube/B站/V2EX/网页默认开，小红书/Twitter/Reddit 等按需 agent-reach add 渠道），技能装给各 AI CLI |
| [GitHub CLI](https://cli.github.com) | 命令行操作 GitHub |
| [Antigravity CLI](https://antigravity.google/docs/getting-started/) | Google 终端 AI 编程工具，命令 `agy`（**默认安装**） |
| [OpenCode](https://opencode.ai) | 终端 AI 编程工具 v2，命令 `opencode`（**默认安装**，锁定 2.5.1，预置 AMD / 魔搭 / Gemini / NVIDIA 四个模型服务商配置） |
| Muse | OpenAI 终端 AI 编程工具，命令 `codex`（可选，`--codex`） |
| Claude Code | Anthropic 终端 AI 编程工具，命令 `claude`（可选，`--claude`） |

## 新服务器安装

```bash
git clone https://github.com/gmliy/skhub.git
cd skhub
bash install.sh
```

> 提示：这样默认安装的 AI CLI 是 **Antigravity CLI（agy）+ OpenCode v2**，不用加任何参数。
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
只想登录某一个：`bash login.sh gh`（或 `ctx7` / `agy` / `codex` / `claude` / `opencode`）。
脚本幂等，重复跑只更新。

## OpenCode 模型服务商

install.sh 已把四个服务商的配置合并写入 `~/.config/opencode/opencode.json`
（已有的 MCP 等配置保留不动），默认模型是 nvidia/nvidia/nemotron-3.5-super-vl-120b-a12b（需绑定 NVIDIA 密钥；备用 amd/DeepSeek-V4.1-Flash）：

| 服务商 | 模型 | 密钥在哪拿 |
|---|---|---|
| AMD Radeon | DeepSeek-V4-Flash / V4.1-Flash、GLM-5.3-Flash、MiMo-V2.6-Flash、Hy4-flash、Qwen4-35B-A3B、Qwen3.8-27B | developer.amd.com.cn 的 Token Factory 页复制，`rc-` 开头 |
| 魔搭 ModelScope | Qwen3.8-27B、Qwen4-35B-A3B、Qwen3.8-Flash-Next、GLM-5.3-Flash（2027-01-02 旧机实测调通加入；仅旧机 acle 可用，新机 dclili IP 被魔搭拦） | 魔搭个人中心的访问令牌 |
| Google Gemini | gemini-3-flash-preview、gemini-3.5-flash-lite、gemini-3.1-flash-lite | Google AI Studio 创建 |
| NVIDIA 英伟达 | qwen4-35b-a3b、nemotron-3.5-super-vl-120b、nemotron-3.5-lightning、laguna-xs-2.1、inkling-2-mini/small、nemotron-3-ultra-550b、nemotron-3-nano-omni（实测调通的 8 个；Kimi/GLM/MiniMax/Step/Bolt 多次排队超时，2027-01-01 移除隐藏） | build.nvidia.com 生成，nvapi- 开头，需先过手机号验证 |

密钥不进这个公开仓库。装完单独跑一条，逐个粘贴：

```bash
bash login.sh opencode
```

已绑定的自动跳过；没有密钥或不想绑的，回车跳过即可，不影响其他服务商，
以后拿到密钥重跑这一条补绑。OpenCode 版本锁定 2.5.1，因为 2.6.x 的网页端
需要更新的 iOS/Safari，手机打不开；手机支持后再放开锁定。

可选参数：

AI CLI 默认装 Antigravity CLI（agy）+ OpenCode v2，Codex / Claude Code 按需加装：

```bash
bash install.sh                # 默认：agy + OpenCode v2
bash install.sh --codex        # 再加 Muse
bash install.sh --claude       # 再加 Claude Code
bash install.sh --all-ai       # agy + OpenCode + Codex + Claude Code 全装
bash install.sh --skip-agy --codex   # 不要 agy，只装 Codex（OpenCode 仍默认装）
bash install.sh --skip-opencode      # 不要 OpenCode
bash install.sh --skip-gh      # 跳过 GitHub CLI
bash install.sh --ai codex     # 只为某个工具装 skills：claude | codex | cursor | antigravity
```

## 挂载到项目

UI/UX Pro Max 官方用法是挂进项目。自己进项目目录后跑：

UI/UX Pro Max 挂给 agy（默认，Codex 也读这个目录）：

```bash
bash ~/skhub/project.sh
```

UI/UX Pro Max 挂给 Claude Code：

```bash
bash ~/skhub/project.sh --ai claude
```

UI/UX Pro Max 挂给 Cursor：

```bash
bash ~/skhub/project.sh --ai cursor
```

install.sh 也已把 UI/UX Pro Max 和 agent-skills 链进 agy 的全局目录
`~/.gemini/config/skills`，不挂项目 agy 也能用；挂进项目的好处是 skills
随仓库走，换机器/分享给别人克隆下来就有。Context7 是全局 MCP 配置，不用逐个挂。
Context7 已写入 agy / Cursor / Codex / OpenCode 的 MCP 配置，不登录也能用（匿名额度较低，
免费账号的 API key 额度更高，key 不要写进这个公开仓库）。
提问时加 `use context7` 即可查最新文档，agy 里可用 `/mcp` 查看连接状态。

## 更新

在 skhub 目录里重跑 `bash install.sh`。

