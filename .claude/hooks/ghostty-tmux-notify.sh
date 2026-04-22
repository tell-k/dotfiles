#!/usr/bin/env bash
set -euo pipefail

payload="$(cat)"

# Ghosttyが最前面かつ自分のセッションのウィンドウが表示されている場合のみ通知不要
frontmost="$(osascript -e 'tell application "System Events" to get name of first application process whose frontmost is true' 2>/dev/null || true)"
tmux_session="$(tmux display-message -p '#S' 2>/dev/null || true)"
if [ "$frontmost" = "ghostty" ] || [ "$frontmost" = "Ghostty" ]; then
  if [ -n "$tmux_session" ]; then
    focused_title="$(osascript -e 'tell application "System Events" to get name of first window of process "ghostty"' 2>/dev/null || true)"
    case "$focused_title" in
      "${tmux_session}:"*) exit 0 ;;
    esac
  else
    exit 0
  fi
fi

event="$(printf '%s' "$payload" | jq -r '.hook_event_name // ""')"
title="Claude Code"

if [ "$event" = "Stop" ]; then
  last_msg="$(printf '%s' "$payload" | jq -r '.last_assistant_message // ""' | head -c 200)"
  if [ -z "$last_msg" ]; then
    message="応答が完了しました"
  else
    message="$last_msg"
  fi
elif [ "$event" = "PreToolUse" ]; then
  tool_name="$(printf '%s' "$payload" | jq -r '.tool_name // ""')"
  if [ "$tool_name" = "AskUserQuestion" ]; then
    message="質問があります - 入力待ちです"
  else
    message="パーミッション許可を求めています"
  fi
else
  message="$(printf '%s' "$payload" | jq -r '.message // "確認が必要です"')"
fi

terminal-notifier \
  -title "$title" \
  -message "$message" \
  -sound Funk \
  -activate com.mitchellh.ghostty \
  >/dev/null 2>&1
