#!/usr/bin/env bash
# 通知クリック時に特定のGhosttyウィンドウをフォーカスする
# Usage: ghostty-focus-window.sh <tmux_session_name>
LOG=/tmp/ghostty-focus-debug.log
echo "$(date): called with args: $*" >> "$LOG"

session="${1:-}"
if [ -z "$session" ]; then
  /usr/local/bin/hs -c 'local app = hs.application.get("Ghostty"); if app then app:activate() end' >> "$LOG" 2>&1
  exit 0
fi

/usr/local/bin/hs -c "
-- hs.window.filter で全Spaceのウィンドウを取得
local wf = hs.window.filter.new('Ghostty')
local wins = wf:getWindows()
print('Found ' .. #wins .. ' windows (via filter)')
for _, w in ipairs(wins) do
  local title = w:title() or ''
  print('  Window: ' .. title)
  if title:find('^${session}:') then
    print('  Focusing: ' .. title)
    w:focus()
    return
  end
end
print('No match, activating app')
local app = hs.application.get('Ghostty')
if app then app:activate() end
" >> "$LOG" 2>&1
