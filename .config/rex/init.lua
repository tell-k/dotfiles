-- Migrated from tmux, Ghostty and iTerm2

-- tmux (~/.tmux.conf), prefix ctrl+z
rex.bind("ctrl+z>ctrl+z", "pane.send_key", { key = "ctrl+z" })
rex.bind("ctrl+z>r", "client.config.reload")
rex.bind("ctrl+z>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+z>-", "pane.split", { direction = "down" })
rex.bind("ctrl+z>c", "client.tab.new")
rex.bind("ctrl+z>n", "client.tab.next")
rex.bind("ctrl+z>p", "client.tab.previous")
rex.bind("ctrl+z>,", "client.tab.rename")
rex.bind("ctrl+z>w", "pane.go_to")
rex.bind("ctrl+z>s", "session.switch")
for i = 1, 9 do
  rex.bind("ctrl+z>" .. i, "client.tab.goto", { index = i })
end
rex.bind("ctrl+z>z", "pane.zoom")
rex.bind("ctrl+z>[", "pane.copy_mode.enter")
rex.bind("ctrl+z>]", "pane.paste")
rex.bind("ctrl+z>h", "pane.focus.left")
rex.bind("ctrl+z>j", "pane.focus.down")
rex.bind("ctrl+z>k", "pane.focus.up")
rex.bind("ctrl+z>l", "pane.focus.right")

-- Ghostty (~/.config/ghostty/config)
rex.bind("shift+enter", "pane.send_key", { key = "enter" })
rex.bind("ctrl+enter", "pane.send_key", { key = "enter" })

-- iTerm2 (profile "Default" Keyboard Map, hex code of one key)
rex.bind("ctrl+2", "pane.send_key", { key = "ctrl+space" })
rex.bind("ctrl+3", "pane.send_key", { key = "esc" })
rex.bind("ctrl+4", "pane.send_key", { key = "ctrl+\\" })
rex.bind("ctrl+5", "pane.send_key", { key = "ctrl+]" })
rex.bind("ctrl+6", "pane.send_key", { key = "ctrl+shift+6" })
rex.bind("ctrl+7", "pane.send_key", { key = "ctrl+shift+-" })
rex.bind("ctrl+8", "pane.send_key", { key = "backspace" })
rex.bind("ctrl+-", "pane.send_key", { key = "ctrl+shift+-" })

-- Session restore
-- Claude Code は組み込みルール (claude --resume <uuid>) で復元される。
-- 復元してよいディレクトリを ~/Work 配下に限定する。
rex.set("resume.trust.claude.dir", "~/Work")
