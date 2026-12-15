#!/usr/bin/env bash
# skhub 一键安装：换服务器时跑这一条，把常用 AI 编程工具装齐。
# 用法:
#   bash install.sh              # 默认安装，AI CLI 只装 Antigravity CLI (agy)
#   bash install.sh --codex      # 额外装 Muse（可与 --claude 组合）
#   bash install.sh --claude     # 额外装 Claude Code
#   bash install.sh --all-ai     # agy + Codex + Claude Code 全装
#   bash install.sh --skip-agy --codex  # 不要 agy，只装 Codex
#   bash install.sh --skip-gh    # 跳过 GitHub CLI
#   bash install.sh --ai codex   # 只为某个工具装 skills: claude|codex|cursor|antigravity|all
# 幂等：重复运行只更新，不重复装。支持 Ubuntu/Debian。
set -Eeuo pipefail

AI="all"
SKIP_GH=0
SKIP_AGY=0
WITH_CODEX=0
WITH_CLAUDE=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --ai) AI="${2:?--ai 需要参数}"; shift 2 ;;
    --skip-gh) SKIP_GH=1; shift ;;
    --skip-agy) SKIP_AGY=1; shift ;;
    --agy) SKIP_AGY=0; shift ;;
    --codex) WITH_CODEX=1; shift ;;
    --claude) WITH_CLAUDE=1; shift ;;
    --all-ai) SKIP_AGY=0; WITH_CODEX=1; WITH_CLAUDE=1; shift ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

SKHUB_HOME="${SKHUB_HOME:-$HOME/.skhub}"
mkdir -p "$SKHUB_HOME"
log() { printf '\n==> %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
SUDO=""; [[ $EUID -ne 0 ]] && SUDO="sudo"

# ---------- 基础依赖 ----------
log "检查基础依赖 (git / curl / python3 / node>=20)"
have git || { $SUDO apt-get update -qq && $SUDO apt-get install -y -qq git; }
have python3 || { $SUDO apt-get update -qq && $SUDO apt-get install -y -qq python3; }
have curl || { $SUDO apt-get update -qq && $SUDO apt-get install -y -qq curl ca-certificates; }
if ! have node || [[ "$(node -v | sed 's/v\([0-9]*\).*/\1/')" -lt 20 ]]; then
  log "安装 Node.js 22 LTS (Context7 / uipro 需要)"
  # root 时 SUDO 为空，不能写 $SUDO -E（会变成直接执行 -E）；非 root 才需要 sudo -E 保留环境
  curl -fsSL https://deb.nodesource.com/setup_22.x | ${SUDO:+$SUDO -E} bash -
  $SUDO apt-get install -y -qq nodejs
fi
node -v; python3 --version

# ---------- GitHub CLI ----------
if [[ $SKIP_GH -eq 0 ]] && ! have gh; then
  log "安装 GitHub CLI (gh)"
  $SUDO mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | $SUDO tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null
  $SUDO chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | $SUDO tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  $SUDO apt-get update -qq && $SUDO apt-get install -y -qq gh
fi
have gh && gh --version | head -1 || true

# ---------- Antigravity CLI (agy) ----------
# 官方安装器把 agy 装到 ~/.local/bin，重复跑即更新到最新版。
# agy 装不上（网络/地区等）不中断其余工具的安装，只警告。
if [[ $SKIP_AGY -eq 0 ]]; then
  log "安装/更新 Antigravity CLI (agy)"
  if curl -fsSL https://antigravity.google/cli/install.sh | bash; then
    export PATH="$HOME/.local/bin:$PATH"
    # 保证以后新开的 shell 也能找到 agy（~/.local/bin 不一定在 PATH 里）
    if ! grep -qs '\.local/bin' "$HOME/.bashrc" 2>/dev/null; then
      echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
    fi
  else
    echo "  警告: agy 安装失败，已跳过，其余工具继续安装" >&2
  fi
fi
export PATH="$HOME/.local/bin:$PATH"
have agy && agy --version 2>/dev/null | head -1 || true

# ---------- Muse（可选，--codex / --all-ai）----------
# 官方独立安装器装到 ~/.local/bin，重复跑即更新。装不上只警告，不中断其余安装。
if [[ $WITH_CODEX -eq 1 ]]; then
  log "安装/更新 Muse"
  if curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_NON_INTERACTIVE=1 sh; then
    export PATH="$HOME/.local/bin:$PATH"
  else
    echo "  警告: Codex 安装失败，已跳过，其余工具继续安装" >&2
  fi
  have codex && codex --version 2>/dev/null | head -1 || true
fi

# ---------- Claude Code（可选，--claude / --all-ai）----------
# 官方原生安装器装到 ~/.local/bin/claude 并自动更新。装不上只警告，不中断其余安装。
if [[ $WITH_CLAUDE -eq 1 ]]; then
  log "安装/更新 Claude Code"
  if curl -fsSL https://claude.ai/install.sh | bash; then
    export PATH="$HOME/.local/bin:$PATH"
  else
    echo "  警告: Claude Code 安装失败，已跳过，其余工具继续安装" >&2
  fi
  have claude && claude --version 2>/dev/null | head -1 || true
fi

# ---------- Addy Osmani agent-skills ----------
log "安装 addyosmani/agent-skills"
if [[ -d "$SKHUB_HOME/agent-skills/.git" ]]; then
  git -C "$SKHUB_HOME/agent-skills" pull --ff-only -q || true
else
  git clone -q --depth 1 https://github.com/addyosmani/agent-skills.git "$SKHUB_HOME/agent-skills"
fi
# 把 skills 链接到各工具的全局 skills 目录
link_skills() {
  local dest="$1"; mkdir -p "$dest"
  for d in "$SKHUB_HOME/agent-skills/skills"/*/; do
    [[ -d "$d" ]] || continue
    ln -sfn "${d%/}" "$dest/$(basename "$d")"
  done
  echo "  skills -> $dest"
}
case "$AI" in
  claude)      link_skills "$HOME/.claude/skills" ;;
  cursor)      link_skills "$HOME/.cursor/skills" ;;
  codex|antigravity|all)
    link_skills "$HOME/.agents/skills"
    # agy 全局只读 ~/.gemini/config/skills（不读 ~/.agents/skills），必须单独链一份
    [[ "$AI" == "antigravity" || "$AI" == "all" ]] && link_skills "$HOME/.gemini/config/skills"
    [[ "$AI" == "all" ]] && link_skills "$HOME/.claude/skills"
    [[ "$AI" == "all" ]] && link_skills "$HOME/.cursor/skills"
    ;;
  *) echo "不支持的 --ai: $AI" >&2; exit 1 ;;
esac

# ---------- UI/UX Pro Max (uipro) ----------
log "安装 UI/UX Pro Max (ui-ux-pro-max-cli)"
# apt 装的 Node 全局目录归 root，非 root 用户直接 npm -g 会因权限失败，失败时用 sudo 重试
npm install -g --silent ui-ux-pro-max-cli || $SUDO npm install -g --silent ui-ux-pro-max-cli
if [[ "$AI" == "all" ]]; then
  uipro init --ai all --global || uipro init --ai universal --global
else
  uipro init --ai "$AI" --global
fi
# uipro --global 把 skills 放进 ~/.gemini/skills，agy 官方全局目录是
# ~/.gemini/config/skills，再链一份过去保证 agy 能读到 UI/UX Pro Max
if [[ -d "$HOME/.gemini/skills" ]]; then
  mkdir -p "$HOME/.gemini/config/skills"
  for d in "$HOME/.gemini/skills"/*/; do
    [[ -d "$d" ]] || continue
    ln -sfn "${d%/}" "$HOME/.gemini/config/skills/$(basename "$d")"
  done
  echo "  uipro skills -> $HOME/.gemini/config/skills"
fi
uipro --version || true

# ---------- Context7 MCP ----------
log "配置 Context7 MCP (查最新框架文档)"
# Claude Code
if have claude; then
  claude mcp add --scope user context7 -- npx -y @upstash/context7-mcp@latest 2>/dev/null \
    || echo "  claude mcp 已存在或添加失败，跳过"
fi
# Cursor (~/.cursor/mcp.json) 和 Antigravity/agy (~/.gemini/config/mcp_config.json)：
# 两者都是 mcpServers JSON 结构，合并写入，不覆盖已有配置。
# Context7 不登录也能用（匿名额度较低）；有免费 API key 时可自行在 args 里加 --api-key，
# key 不要写进这个公开仓库。
python3 - <<'PY'
import json, os
for p in ["~/.cursor/mcp.json", "~/.gemini/config/mcp_config.json"]:
    p = os.path.expanduser(p)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    cfg = {}
    if os.path.exists(p):
        try: cfg = json.load(open(p))
        except Exception: cfg = {}
    cfg.setdefault("mcpServers", {})["context7"] = {
        "command": "npx", "args": ["-y", "@upstash/context7-mcp@latest"]}
    json.dump(cfg, open(p, "w"), indent=2)
    print("  context7 ->", p)
PY
# Codex: 追加 ~/.codex/config.toml（不存在 context7 段才写）
mkdir -p "$HOME/.codex"
if ! grep -q 'mcp_servers.context7' "$HOME/.codex/config.toml" 2>/dev/null; then
  cat >> "$HOME/.codex/config.toml" <<'TOML'

[mcp_servers.context7]
command = "npx"
args = ["-y", "@upstash/context7-mcp@latest"]
TOML
  echo "  context7 -> ~/.codex/config.toml"
fi

log "完成。验证:"
have gh && echo "  gh: $(gh --version | head -1)"
have agy && echo "  agy: $(agy --version 2>/dev/null | head -1)"
have codex && echo "  codex: $(codex --version 2>/dev/null | head -1)"
have claude && echo "  claude: $(claude --version 2>/dev/null | head -1)"
have uipro && echo "  uipro: $(uipro --version 2>/dev/null || echo ok)"
echo "  agent-skills: $SKHUB_HOME/agent-skills"
echo "  Context7: 在提问里加 'use context7' 即可查最新文档"
echo "提示: 登录只跑一条: bash login.sh（gh / Context7 / agy 及已装的 Codex/Claude，已登录自动跳过）"
echo "提示: 当前 shell 若找不到 agy，先跑 export PATH=\"\$HOME/.local/bin:\$PATH\" 或重开终端"
