#!/usr/bin/env bash
# Claude Code の完了・入力待ち通知(terminal-notifier)
# Rex 上では、Rex が最前面でそのタブを表示しているとき以外は毎回通知し、クリックでそのタブを前面に出す。
# (Rex 標準の macOS 通知はオフにしてある。2026-12-16)
# 同じタブの通知は -group で置き換わる。
set -euo pipefail

payload="$(cat)"
field() { printf '%s' "$payload" | jq -r "$1"; }

event="$(field '.hook_event_name // ""')"

# Notification の idle_prompt は、Stop の通知から 60 秒後に出る「まだ入力待ち」の再通知なので出さない
if [ "$event" = "Notification" ] && [ "$(field '.notification_type // ""')" = "idle_prompt" ]; then
  exit 0
fi

# 本文: 改行や連続する空白を 1 つにまとめ、文字単位で 150 字に切る(バイトで切ると日本語が化ける)
squash='gsub("\\s+"; " ") | if length > 150 then .[0:150] + "…" else . end'
if [ "$event" = "Stop" ]; then
  message="$(field ".last_assistant_message // \"\" | $squash")"
  [ -n "$message" ] || message="応答が完了しました"
  sound="Glass"
elif [ "$event" = "PreToolUse" ]; then
  if [ "$(field '.tool_name // ""')" = "AskUserQuestion" ]; then
    message="$(field ".tool_input.questions[0].question // \"質問があります - 入力待ちです\" | $squash")"
  else
    message="パーミッション許可を求めています"
  fi
  sound="Funk"
else
  message="$(field ".message // \"確認が必要です\" | $squash")"
  sound="Funk"
fi

title="Claude Code"
subtitle="$(basename "$(field '.cwd // ""')")"
[ "$event" = "Stop" ] || subtitle="入力待ち${subtitle:+ · $subtitle}"

# 音は通知に付けず afplay で鳴らす(terminal-notifier の -sound は音量を変えられない)。音量は 0〜1、既定 0.15
args=(-title "$title" -subtitle "$subtitle" -message "$message")

if [ -n "${REX_BLOCK:-}" ]; then
  # クリックで、このタブ(Rex の window)を前面に出し、Claude Code のペインにフォーカスする。
  # -execute は最小限の PATH で動くので、rex は絶対パスで呼ぶ。クライアントは Mac アプリのラベル
  rex="$(command -v rex || echo /usr/local/bin/rex)"
  client="${REX_NOTIFY_CLIENT:-mymac}"
  who="$("$rex" whoami --json 2>/dev/null || echo '{}')"
  sid="$(printf '%s' "$who" | jq -r '.session_id // ""')"
  wid="$(printf '%s' "$who" | jq -r '.window_id // ""')"
  # Rex が最前面で、このタブを表示しているときは通知しない(画面で見えているので)
  front="$(lsappinfo info -only name "$(lsappinfo front)" 2>/dev/null || true)"
  if [[ "$front" == *'"Rex"'* ]] && [ -n "$wid" ]; then
    active="$("$rex" api call -s "$REX_BLOCK" session.view 2>/dev/null | jq -r '.active_window_id // ""' || true)"
    [ "$active" != "$wid" ] || exit 0
  fi
  q() { printf '%q' "$1"; }
  click="$(q "$rex") -C $(q "$client") do session.select session_id=$(q "$sid") window_id=$(q "$wid");"
  click+=" $(q "$rex") focus $(q "$REX_BLOCK"); open -a Rex"
  args+=(-group "$REX_BLOCK" -execute "$click")
fi

terminal-notifier "${args[@]}" >/dev/null 2>&1 || true
# 終わるのを待たない(hook を止めない)
nohup afplay -v "${CLAUDE_NOTIFY_VOLUME:-0.15}" "/System/Library/Sounds/$sound.aiff" >/dev/null 2>&1 &
