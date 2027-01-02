#!/usr/bin/env bash
# skhub 一键安装：换服务器时跑这一条，把常用 AI 编程工具装齐。
# 用法:
#   bash install.sh              # 默认安装，AI CLI 装 Antigravity CLI (agy) + OpenCode v2
#   bash install.sh --codex      # 额外装 Muse（可与 --claude 组合）
#   bash install.sh --claude     # 额外装 Claude Code
#   bash install.sh --all-ai     # agy + OpenCode + Codex + Claude Code 全装
#   bash install.sh --skip-agy --codex  # 不要 agy，只装 Codex（OpenCode 仍默认装）
#   bash install.sh --skip-opencode     # 不要 OpenCode
#   bash install.sh --skip-gh    # 跳过 GitHub CLI
#   bash install.sh --ai codex   # 只为某个工具装 skills: claude|codex|cursor|antigravity|all
# 幂等：重复运行只更新，不重复装。支持 Ubuntu/Debian。
set -Eeuo pipefail

AI="all"
SKIP_GH=0
SKIP_AGY=0
SKIP_OPENCODE=0
WITH_CODEX=0
WITH_CLAUDE=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --ai) AI="${2:?--ai 需要参数}"; shift 2 ;;
    --skip-gh) SKIP_GH=1; shift ;;
    --skip-agy) SKIP_AGY=1; shift ;;
    --agy) SKIP_AGY=0; shift ;;
    --skip-opencode) SKIP_OPENCODE=1; shift ;;
    --opencode) SKIP_OPENCODE=0; shift ;;
    --codex) WITH_CODEX=1; shift ;;
    --claude) WITH_CLAUDE=1; shift ;;
    --all-ai) SKIP_AGY=0; SKIP_OPENCODE=0; WITH_CODEX=1; WITH_CLAUDE=1; shift ;;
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

# ---------- OpenCode v2（默认安装，--skip-opencode 跳过）----------
# 必须用 /v2/install，旧地址 opencode.ai/install 装的是 v1。
# 官方安装器把二进制装到 ~/.opencode/bin。
# 版本锁定 2.5.1：2.6.x 的网页端需要更新的 iOS/Safari，手机打不开；
# 手机支持后再去掉 --version 改回最新版。
# 装不上（网络/地区等）不中断其余工具的安装，只警告。
# 模型服务商配置在下面 Context7 段之后合并写入；密钥不进仓库，
# 装完跑 bash login.sh opencode 逐个粘贴（没有的回车跳过）。
OPENCODE_VERSION="2.5.1"
if [[ $SKIP_OPENCODE -eq 0 ]]; then
  log "安装 OpenCode v$OPENCODE_VERSION（锁定版本，见上注释）"
  if curl -fsSL https://opencode.ai/v2/install | bash -s -- --version "$OPENCODE_VERSION"; then
    export PATH="$HOME/.opencode/bin:$PATH"
    # 安装器只往 ~/.bashrc 写 PATH，而 .bashrc 开头对非交互 shell 直接 return，
    # 脚本/非交互终端里找不到 opencode；.bashrc 和 .profile 都补一份。
    for rc in "$HOME/.bashrc" "$HOME/.profile"; do
      if ! grep -qs '\.opencode/bin' "$rc" 2>/dev/null; then
        echo 'export PATH="$HOME/.opencode/bin:$PATH"' >> "$rc"
      fi
    done
    # 再链一份到 /usr/local/bin，任何 shell 都能直接敲 opencode（尽力而为，失败不中断）
    if [[ -x "$HOME/.opencode/bin/opencode" ]]; then
      $SUDO ln -sfn "$HOME/.opencode/bin/opencode" /usr/local/bin/opencode 2>/dev/null || true
      [[ -x "$HOME/.opencode/bin/opencode2" ]] \
        && $SUDO ln -sfn "$HOME/.opencode/bin/opencode2" /usr/local/bin/opencode2 2>/dev/null || true
    fi
  else
    echo "  警告: OpenCode 安装失败，已跳过，其余工具继续安装" >&2
  fi
fi
export PATH="$HOME/.opencode/bin:$PATH"
have opencode && opencode --version 2>/dev/null | head -1 || true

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
    # OpenCode 全局 skills 目录是 ~/.opencode/skills
    [[ "$AI" == "all" ]] && link_skills "$HOME/.opencode/skills"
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

# ---------- 额外精选技能（单个挑选，不整仓装） ----------
# vercel-react-best-practices / webapp-testing / skill-creator /
# verification-before-completion / ponytail /
# mattpocock 精选 7 个（grill-me/grilling/handoff/domain-modeling/
# codebase-design/triage/improve-codebase-architecture；整仓与现有技能重叠多，不全装）
# 只稀疏克隆用到的技能目录，重复运行拉上游最新。
log "安装额外精选技能 (12 个)"
clone_or_pull_sparse() {
  local dir="$1" url="$2" sub="$3"
  if [[ -d "$SKHUB_HOME/$dir/.git" ]]; then
    git -C "$SKHUB_HOME/$dir" sparse-checkout add "$sub" >/dev/null 2>&1 || true
    git -C "$SKHUB_HOME/$dir" pull --ff-only -q || true
  else
    git clone -q --depth 1 --filter=blob:none --sparse "$url" "$SKHUB_HOME/$dir" \
      && git -C "$SKHUB_HOME/$dir" sparse-checkout set "$sub"
  fi
}
# 格式: 仓库目录|仓库地址|技能子目录|链接名
EXTRA_SKILLS=(
  "vercel-agent-skills|https://github.com/vercel-labs/agent-skills.git|skills/react-best-practices|vercel-react-best-practices"
  "anthropics-skills|https://github.com/anthropics/skills.git|skills/webapp-testing|webapp-testing"
  "anthropics-skills|https://github.com/anthropics/skills.git|skills/skill-creator|skill-creator"
  "obra-superpowers|https://github.com/obra/superpowers.git|skills/verification-before-completion|verification-before-completion"
  "ponytail|https://github.com/DietrichGebert/ponytail.git|skills/ponytail|ponytail"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/productivity/grill-me|grill-me"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/productivity/grilling|grilling"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/productivity/handoff|handoff"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/engineering/domain-modeling|domain-modeling"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/engineering/codebase-design|codebase-design"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/engineering/triage|triage"
  "mattpocock-skills|https://github.com/mattpocock/skills.git|skills/engineering/improve-codebase-architecture|improve-codebase-architecture"
)
link_extra_skills() {
  local dest="$1"; mkdir -p "$dest"
  local entry dir url sub name
  for entry in "${EXTRA_SKILLS[@]}"; do
    IFS='|' read -r dir url sub name <<< "$entry"
    [[ -d "$SKHUB_HOME/$dir/$sub" ]] || continue
    ln -sfn "$SKHUB_HOME/$dir/$sub" "$dest/$name"
  done
  echo "  extra skills -> $dest"
}
for entry in "${EXTRA_SKILLS[@]}"; do
  IFS='|' read -r dir url sub name <<< "$entry"
  clone_or_pull_sparse "$dir" "$url" "$sub" || echo "  $name 拉取失败，跳过"
done
case "$AI" in
  claude)      link_extra_skills "$HOME/.claude/skills" ;;
  cursor)      link_extra_skills "$HOME/.cursor/skills" ;;
  codex|antigravity|all)
    link_extra_skills "$HOME/.agents/skills"
    [[ "$AI" == "antigravity" || "$AI" == "all" ]] && link_extra_skills "$HOME/.gemini/config/skills"
    [[ "$AI" == "all" ]] && link_extra_skills "$HOME/.claude/skills"
    [[ "$AI" == "all" ]] && link_extra_skills "$HOME/.cursor/skills"
    [[ "$AI" == "all" ]] && link_extra_skills "$HOME/.opencode/skills"
    ;;
esac

# ---------- Agent Reach（只读搜/读各平台，技能给 AI CLI 加载）----------
# Panniantong/Agent-Reach：uv 装 GitHub release 包（PyPI 同名包不是它，不要装）。
# setup 开默认渠道（GitHub/YouTube/B站/V2EX/网页）并把技能装到 ~/.agents/skills；
# agy 只读 ~/.gemini/config/skills、OpenCode 读 ~/.opencode/skills，再各链一份。
# 其余平台（小红书/Twitter/Reddit 等）按需 agent-reach add <渠道>，可能要用户本人登录。
# 装不上只警告，不中断其余安装。
log "安装 Agent Reach (只读搜/读各平台)"
if ! have uv; then
  curl -LsSf https://astral.sh/uv/install.sh | sh || echo "  警告: uv 安装失败，跳过 Agent Reach" >&2
  export PATH="/root/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games:/usr/local/games:/snap/bin"
fi
if have uv; then
  if uv tool install --force https://github.com/Panniantong/Agent-Reach/releases/latest/download/agent-reach.zip      && agent-reach setup >/dev/null; then
    mkdir -p "/root/.gemini/config/skills" "/root/.opencode/skills"
    [[ -d "/root/.agents/skills/agent-reach" ]]       && ln -sfn "/root/.agents/skills/agent-reach" "/root/.gemini/config/skills/agent-reach"       && ln -sfn "/root/.agents/skills/agent-reach" "/root/.opencode/skills/agent-reach"
    agent-reach version || true
  else
    echo "  警告: Agent Reach 安装失败，已跳过，其余工具继续安装" >&2
  fi
fi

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
# OpenCode v2: 用它自己的命令写全局配置（mcp.servers 结构），不手写 JSON。
# </dev/null 不能少：opencode 在脚本里不关 stdin 会一直等输入。
if have opencode; then
  opencode mcp add context7 --global -- npx -y @upstash/context7-mcp@latest </dev/null >/dev/null 2>&1 \
    && echo "  context7 -> ~/.config/opencode/opencode.json" \
    || echo "  opencode context7 已存在或添加失败，跳过"
fi

# ---------- OpenCode 模型服务商配置 ----------
# 合并写入 ~/.config/opencode/opencode.json：只更新下面 4 个服务商和默认模型，
# 已有的 MCP、其他服务商等配置保留不动。密钥不在这里，装完跑
# bash login.sh opencode 逐个粘贴（没有的回车跳过）。模型列表只留实测能用的，
# 目录里自动带出的无用模型用 disabled 隐藏，免得列表里一堆用不上的。
if [[ $SKIP_OPENCODE -eq 0 ]]; then
  log "写入 OpenCode 模型服务商配置 (amd / 魔搭 / Gemini / NVIDIA)"
  python3 - <<'PY'
import json, os, time
p = os.path.expanduser("~/.config/opencode/opencode.json")
os.makedirs(os.path.dirname(p), exist_ok=True)
cfg = {}
if os.path.exists(p):
    try:
        cfg = json.load(open(p))
    except Exception:
        bak = p + ".bak-" + time.strftime("%Y%m%d%H%M%S")
        os.rename(p, bak)
        print("  原配置解析失败，已备份到", bak)

def provider(name, env, base_url, models, disabled=()):
    m = {x: {"name": x.rsplit("/", 1)[-1],
             "capabilities": {"input": ["text"]}} for x in models}
    m.update({x: {"disabled": True} for x in disabled})
    return {"name": name,
            "package": "@opencode/ai/providers/openai-compatible",
            "env": [env],
            "settings": {"baseURL": base_url},
            "models": m}

providers = cfg.setdefault("providers", {})
# AMD Token Factory（基础档免费，rc- 开头密钥；12 个聊天模型实测能用：
# 前 7 个 2026-12-18，后 5 个 2026-12-19。带日期后缀的 DeepSeek 显示名
# 不是 API 模型 ID，调用 404，不要加。Gemma 经常满载限流，回复慢）
providers["amd"] = provider(
    "AMD Radeon", "RADEON_API_KEY",
    "https://developer.amd.com.cn/radeon/api/v1",
    ["DeepSeek-V4-Flash", "DeepSeek-V4.1-Flash", "GLM-5.3-Flash",
     "MiMo-V2.6-Flash", "Hy4-flash", "Qwen4-35B-A3B", "Qwen3.8-27B",
     "Gemma-4-31B-IT", "MiniCPM-V-4.7-35B-A3B", "MiniCPM-V-4.7-1B",
     "MiniCPM5-2B", "Qwen3.8-Flash-Next"])
# 魔搭 ModelScope API-Inference（只留实测能调通的 4 个，旗舰模型该通道调不通；
# GLM-5.3-Flash:auto 2027-01-02 旧机 acle 实测调通后加入。注意：仅旧机可用，
# 新机 dclili IP 被魔搭拦、调不通，不要往新机配置加；
# GLM-4.7-Flash 2026-12-22 两次实测超时：75 秒无回复、90 秒重试中报速率限制/
# 访问量过大，按用户要求移除并隐藏，以后通道通了可再加）
providers["modelscope"] = provider(
    "ModelScope 魔搭", "MODELSCOPE_API_KEY",
    "https://api-inference.modelscope.cn/v1",
    ["Qwen/Qwen3.8-27B", "Qwen/Qwen4-35B-A3B",
     "Qwen/Qwen3.8-Flash-Next", "ZhipuAI/GLM-5.3-Flash:auto"],
    disabled=["deepseek-ai/DeepSeek-V4-Pro-0813",
              "deepseek-ai/DeepSeek-V4.1-Flash-1017",
              "deepseek-ai/DeepSeek-V4.1-Flash-1214",
              "Qwen/Qwen3.5-122B-A10B", "Qwen/Qwen3.5-27B",
              "Qwen/Qwen3.5-35B-A3B", "Qwen/Qwen3.5-397B-A17B",
              "ZhipuAI/GLM-5.2", "ZhipuAI/GLM-4.7-Flash"])
providers["gemini"] = provider(
    "Google Gemini", "GEMINI_API_KEY",
    "https://generativelanguage.googleapis.com/v1beta/openai/",
    ["gemini-3-flash-preview", "gemini-3.5-flash-lite", "gemini-3.1-flash-lite"],
    disabled=["gemini-3.8-flash"])
# NVIDIA NIM 免费开发者密钥（build.nvidia.com 生成，nvapi- 开头，需手机号验证；
# 2026-12-20 实测调通（含工具调用）：qwen4-35b-a3b 4 秒、
# nemotron-3.5-lightning 3 秒、laguna-xs 22 秒、
# nemotron-3.5-super-vl-120b 7 秒、inkling-2-mini 6 秒、
# inkling-2-small 39 秒（曾报 overloaded 重试后成功）。
# kimi-k3.1-pro / glm-5.3-flash / minimax-m3.1-flash / step-5-preview /
# nemotron-3.5-bolt 多次排队超时，2027-01-01 按用户要求移除并隐藏
# （删条目会被目录自动带回列表，只能 disabled 隐藏）。
# nemotron-3-ultra-550b 与 nemotron-3-nano-omni 2027-01-01 实测调通
# （各约 1.2 秒），启用；目录带出的审核/翻译等杂模型一并隐藏）
providers["nvidia"] = provider(
    "NVIDIA 英伟达", "NVIDIA_API_KEY",
    "https://integrate.api.nvidia.com/v1",
    ["qwen/qwen4-35b-a3b",
     "nvidia/nemotron-3.5-super-vl-120b-a12b",
     "nvidia/nemotron-3.5-lightning-30b-a3b",
     "poolside/laguna-xs-2.1",
     "thinkingmachines/inkling-2-mini",
     "thinkingmachines/inkling-2-small",
     "nvidia/nemotron-3-ultra-550b-a55b",
     "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning"],
    disabled=["moonshotai/kimi-k3.1-pro", "z-ai/glm-5.3-flash",
              "minimaxai/minimax-m3.1-flash", "stepfun-ai/step-5-preview",
              "nvidia/nemotron-3.5-bolt-e4b",
              "nvidia/ising-calibration-1.5-31b",
              "nvidia/llama-3.1-nemotron-safety-guard-8b-v3",
              "nvidia/riva-translate-4b-instruct-v2"])
# 阿里云百炼配置已于 2026-12-22 按用户要求删除；重跑安装时清掉旧配置
providers.pop("bailian", None)
cfg["disabled_providers"] = []
cfg["provider"] = {"gemini": {"blacklist": ["gemini-3.8-flash"]}}
cfg["model"] = "nvidia/nvidia/nemotron-3.5-super-vl-120b-a12b"
cfg.setdefault("$schema", "https://opencode.ai/config.json")
json.dump(cfg, open(p, "w"), ensure_ascii=False, indent=2)
print("  providers ->", p, "（默认模型 nvidia/nvidia/nemotron-3.5-super-vl-120b-a12b）")
PY
fi

log "完成。验证:"
have gh && echo "  gh: $(gh --version | head -1)"
have agy && echo "  agy: $(agy --version 2>/dev/null | head -1)"
have opencode && echo "  opencode: $(opencode --version 2>/dev/null | head -1)"
have codex && echo "  codex: $(codex --version 2>/dev/null | head -1)"
have claude && echo "  claude: $(claude --version 2>/dev/null | head -1)"
have uipro && echo "  uipro: $(uipro --version 2>/dev/null || echo ok)"
echo "  agent-skills: $SKHUB_HOME/agent-skills"
echo "  Context7: 在提问里加 'use context7' 即可查最新文档"
echo "提示: 登录只跑一条: bash login.sh（gh / Context7 / agy 及已装的 Codex/Claude，已登录自动跳过）"
echo "提示: OpenCode 服务商配置已写好；跑 bash login.sh opencode 逐个粘密钥，没有的回车跳过"
echo "提示: 当前 shell 若找不到 agy/opencode，先跑 export PATH=\"\$HOME/.local/bin:\$HOME/.opencode/bin:\$PATH\" 或重开终端"
