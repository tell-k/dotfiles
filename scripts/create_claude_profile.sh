#!/bin/bash
# Claude Code を別のサブスクリプションで使うための設定ディレクトリ ~/.claude-<name> を作る。
# ログイン情報とアカウントごとの状態だけを分け、それ以外は ~/.claude へのリンクにして共有する。
#   使い方: create_claude_profile.sh <name>
#   起動:   CLAUDE_CONFIG_DIR=~/.claude-<name> claude  (エイリアスは .bashrc)

set -eu

name=${1:?usage: $0 <name>}
src="$HOME/.claude"
dst="$HOME/.claude-$name"

# 共有するもの。ログイン情報・ポリシー・セッション・キャッシュなどは共有しない
shared="CLAUDE.md settings.json settings.local.json hooks scripts guideline skills commands agents plugins memory projects history.jsonl"

mkdir -p "$dst"
for item in $shared; do
  [ -e "$src/$item" ] || continue
  if [ -e "$dst/$item" ] && [ ! -L "$dst/$item" ]; then
    echo "skip: $dst/$item はリンクではないので残す" >&2
    continue
  fi
  ln -sfn "$src/$item" "$dst/$item"
done

# ~/.claude.json から、アカウントに依存しない設定(MCP サーバー・プロジェクトごとの信頼設定など)だけをコピーする。
# リンクにするとログイン中のアカウント情報(oauthAccount)まで共有されるため、コピーにする。既にあれば上書きしない
if [ ! -e "$dst/.claude.json" ] && [ -f "$HOME/.claude.json" ]; then
  jq '{mcpServers, projects, theme, editorMode, autoUpdates, installMethod, hasCompletedOnboarding} | with_entries(select(.value != null))' \
    "$HOME/.claude.json" >"$dst/.claude.json"
  chmod 600 "$dst/.claude.json"
fi
