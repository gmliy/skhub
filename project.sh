#!/usr/bin/env bash
# skhub 项目挂载：在项目目录里运行，把 UI/UX Pro Max 挂进当前项目。
# agent-skills 和 Context7 是全局配置，不需要逐项目挂。
# 用法:
#   bash ~/skhub/project.sh            # 默认 --ai antigravity（只生成 .agents/skills）
#   bash ~/skhub/project.sh --ai codex # claude|codex|cursor|antigravity|all
# 前提: 已跑过 install.sh（uipro 已装）
set -Eeuo pipefail

AI="antigravity"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --ai) AI="${2:?--ai 需要参数}"; shift 2 ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

if ! command -v uipro >/dev/null 2>&1; then
  echo "未找到 uipro，先跑 install.sh" >&2; exit 1
fi

echo "==> UI/UX Pro Max 挂载到当前项目: $(pwd) (ai=$AI)"
uipro init --ai "$AI"
echo "==> 完成。agent-skills / Context7 全局可用，提问加 'use context7' 查最新文档。"
