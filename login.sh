#!/usr/bin/env bash
# skhub 一键登录：新服务器装完后跑这一条，依次登录 gh / Context7 / agy，
# 以及已可选安装的 Codex / Claude Code（没装的自动跳过）。
# 已登录的自动跳过，重复跑没副作用。全部用设备码，手机浏览器批准即可。
# 用法:
#   bash login.sh          # 全部
#   bash login.sh gh       # 只登录某一个: gh | ctx7 | agy | codex | claude | opencode
# OpenCode 免费模型不用登录，所以默认全部登录里不包含它；
# 要绑自己的模型账号时单独跑 bash login.sh opencode。
set -uo pipefail

export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"
# 网页终端的 TERM 经常是 dumb，gh 的菜单会因此报错；给个正常值
[[ -z "${TERM:-}" || "$TERM" == "dumb" ]] && export TERM=xterm-256color

ONLY="${1:-all}"
log() { printf '\n==> %s\n' "$*"; }
want() { [[ "$ONLY" == "all" || "$ONLY" == "$1" ]]; }

if want gh; then
  if gh auth status >/dev/null 2>&1; then
    log "gh 已登录，跳过"
  else
    log "登录 GitHub CLI（手机打开 github.com/login/device 输码批准）"
    # 带参数跳过方向键菜单，网页终端里选菜单容易报 escape sequence 错误
    gh auth login --hostname github.com --git-protocol https --web \
      || echo "  gh 登录未完成，可重跑 bash login.sh gh" >&2
  fi
fi

if want ctx7; then
  if npx -y ctx7 whoami 2>/dev/null | grep -qi '^logged in'; then
    log "Context7 已登录，跳过"
  else
    log "登录 Context7（手机打开链接输码批准；不登录也能用，只是额度低）"
    npx -y ctx7 setup --antigravity --mcp --yes \
      || echo "  Context7 登录未完成，可重跑 bash login.sh ctx7" >&2
  fi
fi

if want agy; then
  if agy login --status >/dev/null 2>&1; then
    log "agy 已登录，跳过"
  else
    log "登录 Antigravity CLI agy（手机打开链接登录，把授权码粘贴回来）"
    agy login --no-browser \
      || echo "  agy 登录未完成，可重跑 bash login.sh agy" >&2
  fi
fi

if want codex; then
  if ! command -v codex >/dev/null 2>&1; then
    [[ "$ONLY" == "codex" ]] && echo "未安装 Codex，先跑 bash install.sh --codex" >&2
  elif codex login status >/dev/null 2>&1; then
    log "Codex 已登录，跳过"
  else
    log "登录 Muse（手机打开链接输设备码批准）"
    codex login --device-auth \
      || echo "  Codex 登录未完成，可重跑 bash login.sh codex" >&2
  fi
fi

if want claude; then
  if ! command -v claude >/dev/null 2>&1; then
    [[ "$ONLY" == "claude" ]] && echo "未安装 Claude Code，先跑 bash install.sh --claude" >&2
  elif claude auth status >/dev/null 2>&1; then
    log "Claude Code 已登录，跳过"
  else
    log "登录 Claude Code（手机打开链接登录，把授权码粘贴回来）"
    claude auth login \
      || echo "  Claude Code 登录未完成，可重跑 bash login.sh claude" >&2
  fi
fi

if [[ "$ONLY" == "opencode" ]]; then
  if ! command -v opencode >/dev/null 2>&1; then
    echo "未安装 OpenCode，先跑 bash install.sh" >&2
  else
    log "登录 OpenCode（选你要绑的模型服务商；免费模型不用登录）"
    opencode auth login \
      || echo "  OpenCode 登录未完成，可重跑 bash login.sh opencode" >&2
  fi
fi

log "登录状态汇总:"
gh auth status 2>&1 | grep -E 'Logged in|not logged' || true
printf '  Context7: '; npx -y ctx7 whoami 2>/dev/null | head -1
if agy login --status >/dev/null 2>&1; then echo "  agy: 已登录"; else echo "  agy: 未登录"; fi
command -v codex >/dev/null 2>&1 && { codex login status >/dev/null 2>&1 && echo "  codex: 已登录" || echo "  codex: 未登录"; }
command -v claude >/dev/null 2>&1 && { claude auth status >/dev/null 2>&1 && echo "  claude: 已登录" || echo "  claude: 未登录"; }
command -v opencode >/dev/null 2>&1 && { if opencode auth list </dev/null 2>/dev/null | grep -qi 'no authenticated'; then echo "  opencode: 未绑账号（免费模型可用）"; else echo "  opencode: 已绑账号"; fi; }
