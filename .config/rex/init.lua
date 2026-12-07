-- Migrated from tmux, Ghostty and iTerm2

-- tmux (~/.tmux.conf), prefix ctrl+z
rex.bind("ctrl+z>ctrl+z", "pane.send_key", { key = "ctrl+z" })
rex.bind("ctrl+z>r", "client.config.reload")
rex.bind("ctrl+z>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+z>-", "pane.split", { direction = "down" })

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
