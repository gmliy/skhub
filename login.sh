#!/usr/bin/env bash
# skhub 一键登录：新服务器装完后跑这一条，依次登录 gh / Context7 / agy，
# 以及已可选安装的 Codex / Claude Code（没装的自动跳过）。
# 已登录的自动跳过，重复跑没副作用。全部用设备码，手机浏览器批准即可。
# 用法:
#   bash login.sh          # 全部
#   bash login.sh gh       # 只登录某一个: gh | ctx7 | agy | codex | claude | opencode
# OpenCode 不在默认全部登录里；单独跑 bash login.sh opencode 逐个绑定
# amd / 魔搭 / Gemini / NVIDIA 的密钥，已绑自动跳过，没有的回车跳过。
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
  elif [[ ! -t 0 ]]; then
    echo "  非交互终端，跳过 OpenCode 密钥绑定；在终端里跑 bash login.sh opencode" >&2
  else
    log "绑定 OpenCode 模型服务商密钥（已绑自动跳过；没有的回车跳过，以后可重跑补绑）"
    # 服务商配置由 install.sh 写好，这里只逐个粘密钥，密钥不进仓库。
    bind_provider() {
      local id="$1" label="$2" hint="$3" ans=""
      if opencode auth list </dev/null 2>/dev/null | grep -F "$label" | grep -qi 'stored'; then
        echo "  $label 已绑定，跳过"
        return
      fi
      read -r -p "  绑定 $label？$hint [y=绑定 / 回车=跳过] " ans
      case "$ans" in
        y|Y)
          opencode auth login "$id" \
            || echo "  $label 绑定未完成，可重跑 bash login.sh opencode" >&2
          ;;
        *) echo "  跳过 $label" ;;
      esac
    }
    bind_provider amd        "AMD Radeon"    "密钥在 developer.amd.com.cn 的 Token Factory 页复制，rc- 开头。"
    bind_provider modelscope "ModelScope"    "密钥是魔搭个人中心的访问令牌。"
    bind_provider gemini     "Google Gemini" "密钥在 Google AI Studio 创建。"
    bind_provider bailian    "Bailian"       "密钥在阿里云百炼控制台 API Key 页创建（华北2北京，sk- 开头，只显示一次）；绑前先给模型开用完即停。"
    bind_provider nvidia     "NVIDIA"        "密钥在 build.nvidia.com 生成，nvapi- 开头，需先过手机号验证。"
  fi
fi

log "登录状态汇总:"
gh auth status 2>&1 | grep -E 'Logged in|not logged' || true
printf '  Context7: '; npx -y ctx7 whoami 2>/dev/null | head -1
if agy login --status >/dev/null 2>&1; then echo "  agy: 已登录"; else echo "  agy: 未登录"; fi
command -v codex >/dev/null 2>&1 && { codex login status >/dev/null 2>&1 && echo "  codex: 已登录" || echo "  codex: 未登录"; }
command -v claude >/dev/null 2>&1 && { claude auth status >/dev/null 2>&1 && echo "  claude: 已登录" || echo "  claude: 未登录"; }
if command -v opencode >/dev/null 2>&1; then
  bound="$(opencode auth list </dev/null 2>/dev/null | grep -i 'stored' || true)"
  if [[ -n "$bound" ]]; then
    echo "  opencode 已绑服务商:"
    echo "$bound" | sed 's/^/    /'
  else
    echo "  opencode: 未绑服务商（跑 bash login.sh opencode 逐个绑定，没有的回车跳过）"
  fi
fi
