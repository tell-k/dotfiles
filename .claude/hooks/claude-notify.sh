#!/usr/bin/env bash
# Claude Code の完了・入力待ち通知
# Rex 上では Claude Code 本体が OSC 7501 (Program Status) で状態を伝え、
# Rex が macOS 通知・タブ表示・クリック時のタブ移動を行うので何もしない。
# Rex 以外のターミナルで動かしたときだけ terminal-notifier で通知する。
set -euo pipefail

payload="$(cat)"

if [ -n "${REX_BLOCK:-}" ]; then
  exit 0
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
  >/dev/null 2>&1
