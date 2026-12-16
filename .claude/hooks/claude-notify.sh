#!/usr/bin/env bash
# Claude Code の完了・入力待ち通知
# Rex 上: hook の出力 terminalSequence で OSC 777 を返し、Claude Code にターミナルへ書かせる。
#   Rex が自分の通知(アイコンは Rex、クリックでそのタブに移る)として出す。音も Rex に任せる。
#   Rex が最前面でそのタブを表示しているときは出さない(画面で見えているので)。
#   (Rex の設定: 状態の通知 Show System Notifications はオフ、Terminal Notifications はオン。2026-12-16)
# Rex 以外: terminal-notifier で通知し、afplay で小さめの音を鳴らす。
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

subtitle="$(basename "$(field '.cwd // ""')")"
[ "$event" = "Stop" ] || subtitle="入力待ち${subtitle:+ · $subtitle}"

if [ -n "${REX_BLOCK:-}" ]; then
  rex="$(command -v rex || echo /usr/local/bin/rex)"
  # Rex が最前面で、このタブを表示しているときは通知しない
  front="$(lsappinfo info -only name "$(lsappinfo front)" 2>/dev/null || true)"
  if [[ "$front" == *'"Rex"'* ]]; then
    wid="$("$rex" whoami --json 2>/dev/null | jq -r '.window_id // ""' || true)"
    active="$("$rex" api call -s "$REX_BLOCK" session.view 2>/dev/null | jq -r '.active_window_id // ""' || true)"
    [ -z "$wid" ] || [ "$active" != "$wid" ] || exit 0
  fi
  # OSC 777 は「notify;題;本文」。区切りの ; と、制御文字を除く。
  # C0(ESC・BEL など)と DEL に加え、UTF-8 で 2 バイトになる C1(U+0080〜U+009F。ST や CSI として扱う端末がある)も消す
  clean() { jq -rn --arg s "$1" '$s | gsub("[\u0000-\u001f\u007f-\u009f]"; "") | gsub(";"; "；")'; }
  seq="$(printf '\033]777;notify;%s;%s\007' "$(clean "Claude Code · $subtitle")" "$(clean "$message")")"
  jq -nc --arg seq "$seq" '{terminalSequence: $seq}'
  exit 0
fi

# Rex 以外: terminal-notifier。-sound は音量を変えられないので、音は afplay で鳴らす(既定 0.15)
terminal-notifier -title "Claude Code" -subtitle "$subtitle" -message "$message" >/dev/null 2>&1 || true
nohup afplay -v "${CLAUDE_NOTIFY_VOLUME:-0.15}" "/System/Library/Sounds/$sound.aiff" >/dev/null 2>&1 &
