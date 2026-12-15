# skhub 🧰

个人 AI 编程工具箱。换服务器时一条命令装齐，全部拉上游最新版。

## 包含

| 工具 | 用途 |
|---|---|
| [agent-skills](https://github.com/addyosmani/agent-skills) | Addy Osmani 工程技能集：spec / plan / build / test / review / ship |
| [Context7 MCP](https://github.com/upstash/context7) | 查最新框架文档，不用过期 API |
| [UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | 前端设计系统与 UI 规范 |
| [GitHub CLI](https://cli.github.com) | 命令行操作 GitHub |
| [Antigravity CLI](https://antigravity.google/docs/getting-started/) | Google 终端 AI 编程工具，命令 `agy` |

## 新服务器安装

```bash
git clone https://github.com/gmliy/skhub.git
cd skhub
bash install.sh
```

注意：克隆后必须先 `cd skhub` 再跑 `bash install.sh`，在克隆目录外面跑会报 `No such file or directory`。脚本用 `bash install.sh` 跑，不依赖可执行权限。
已经克隆过的机器不用重新克隆，直接更新再装：

```bash
cd ~/skhub && git pull && bash install.sh
```

装完登录一次（都用设备码，手机浏览器打开链接输码批准即可）：

```bash
TERM=xterm-256color gh auth login --hostname github.com --git-protocol https --web
npx -y ctx7 setup --antigravity --mcp --yes   # Context7 登录（可选，不登录也能用）
agy                                            # 首次运行按提示登录
```

gh 那条带参数是为了跳过方向键菜单，网页终端里选菜单容易报 escape sequence 错误。
脚本幂等，重复跑只更新。

可选参数：

```bash
bash install.sh --ai codex     # 只为某个工具装 skills：claude | codex | cursor | antigravity
bash install.sh --skip-gh      # 跳过 GitHub CLI
bash install.sh --skip-agy     # 跳过 Antigravity CLI (agy)
```

## 挂载到项目

自己进项目目录后跑：

```bash
uipro init --ai all         # UI/UX Pro Max 挂进当前项目
bash ~/skhub/project.sh          # 同上（脚本版，可加 --ai codex 等参数）
```

agent-skills 和 Context7 已是全局配置，所有项目通用，不用逐个挂。
Context7 已写入 agy / Cursor / Codex 的 MCP 配置，不登录也能用（匿名额度较低，
免费账号的 API key 额度更高，key 不要写进这个公开仓库）。
提问时加 `use context7` 即可查最新文档，agy 里可用 `/mcp` 查看连接状态。

## 更新

在 skhub 目录里重跑 `bash install.sh`。
