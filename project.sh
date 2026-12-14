#!/usr/bin/env bash
# skhub 项目挂载：在项目目录里运行，把 UI/UX Pro Max + agent-skills 挂进当前项目。
# 用法:
#   cd /path/to/your/project && ~/skhub/project.sh            # 默认 --ai all
#   ~/skhub/project.sh --ai codex                             # claude|codex|cursor|antigravity|all
# 前提: 已跑过 install.sh（uipro 已装、agent-skills 在 ~/.skhub/agent-skills）
set -Eeuo pipefail

AI="all"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --ai) AI="${2:?--ai 需要参数}"; shift 2 ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

SKHUB_HOME="${SKHUB_HOME:-$HOME/.skhub}"
PROJECT_DIR="$(pwd)"
echo "==> 挂载到项目: $PROJECT_DIR (ai=$AI)"

# ---------- UI/UX Pro Max 项目级安装 ----------
if ! command -v uipro >/dev/null 2>&1; then
  echo "未找到 uipro，先跑 install.sh" >&2; exit 1
fi
echo "==> UI/UX Pro Max 项目级 init"
uipro init --ai "$AI"

# ---------- agent-skills 链接进项目 ----------
if [[ -d "$SKHUB_HOME/agent-skills/skills" ]]; then
  link_skills() {
    local dest="$1"; mkdir -p "$dest"
    for d in "$SKHUB_HOME/agent-skills/skills"/*/; do
      [[ -d "$d" ]] || continue
      ln -sfn "${d%/}" "$dest/$(basename "$d")"
    done
    echo "  agent-skills -> $dest"
  }
  case "$AI" in
    claude) link_skills "$PROJECT_DIR/.claude/skills" ;;
    cursor) link_skills "$PROJECT_DIR/.cursor/skills" ;;
    codex|antigravity) link_skills "$PROJECT_DIR/.agents/skills" ;;
    all)
      link_skills "$PROJECT_DIR/.claude/skills"
      link_skills "$PROJECT_DIR/.agents/skills"
      ;;
    *) echo "不支持的 --ai: $AI" >&2; exit 1 ;;
  esac
else
  echo "提示: ~/.skhub/agent-skills 不存在，跳过 agent-skills（先跑 install.sh）"
fi

echo "==> 完成。Context7 是全局 MCP 配置，项目里提问加 'use context7' 即可。"
echo "提示: .claude/ .agents/ 里的 skills 是符号链接，提交 git 时注意别把链接目标一起提交；"
echo "      不想提交就把 .claude/skills/ .agents/skills/ 加进 .gitignore。"
