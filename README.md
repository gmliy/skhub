# skhub

个人 AI 编程工具箱。经常换服务器，每次都要重装这几样，所以收进一个私有仓库，
新服务器上一条命令装齐。全部从上游拉最新版，不存过期副本。

## 包含

| 工具 | 用途 | 上游 |
|---|---|---|
| agent-skills | Addy Osmani 的工程技能集（spec/plan/build/test/review/ship） | https://github.com/addyosmani/agent-skills |
| Context7 MCP | 查最新框架文档，避免用过期 API | https://github.com/upstash/context7 |
| UI/UX Pro Max (uipro) | 前端设计系统与 UI 规范技能 | https://github.com/nextlevelbuilder/ui-ux-pro-max-skill |
| GitHub CLI (gh) | 命令行操作 GitHub | https://cli.github.com |

## 新服务器安装

```bash
git clone https://github.com/gmliy/skhub.git && cd skhub && ./install.sh
```

只为某个 AI 工具装 skills：

```bash
./install.sh --ai codex        # claude | codex | cursor | antigravity | all（默认）
./install.sh --skip-gh         # 跳过 GitHub CLI
```

脚本幂等，重复运行只更新。自动处理：git/python3/Node 22 依赖、gh 官方 apt 源、
agent-skills 克隆并链接到各工具的全局 skills 目录、uipro 全局安装、
Context7 写入 Claude Code / Cursor / Codex 的 MCP 配置。

## 挂载到某个项目

全局装好后，进项目目录再挂载一遍（UI/UX Pro Max 项目级 init + agent-skills 链接进项目）：

```bash
cd /path/to/your/project && ~/skhub/project.sh            # 默认 --ai all
~/skhub/project.sh --ai codex                             # claude | codex | cursor | antigravity | all
```

等价于在项目里手动跑 `uipro init --ai <工具>`，外加把 agent-skills 链进
`.claude/skills/` 和 `.agents/skills/`。Context7 是全局 MCP，不用逐项目挂。

## 装完要手动做一次的

- `gh auth login` 登录 GitHub
- Context7 免费可用；想要更高限额去 context7.com/dashboard 拿 API key，
  加到 MCP 配置的 `--api-key` 参数（key 不要提交进仓库）

## 更新

重跑 `./install.sh` 即可（agent-skills git pull、uipro 和 Context7 都是 latest）。
