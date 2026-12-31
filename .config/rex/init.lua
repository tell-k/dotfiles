-- Migrated from tmux, Ghostty and iTerm2

-- tmux (~/.tmux.conf), prefix ctrl+z
rex.bind("ctrl+z>ctrl+z", "pane.send_key", { key = "ctrl+z" })
rex.bind("ctrl+z>r", "client.config.reload")
rex.bind("ctrl+z>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+z>-", "pane.split", { direction = "down" })
rex.bind("ctrl+z>c", "client.tab.new")
-- ctrl+z>n / ctrl+z>p は下の session_tab_cycle で定義する
rex.bind("ctrl+z>,", "client.tab.rename")
rex.bind("ctrl+z>w", "pane.go_to")
rex.bind("ctrl+z>s", "session.switch")
-- 今のセッションの中で N 番目のタブに移る
-- (client.tab.goto はセッションをまたいで数えるため)
local function goto_session_tab(session_id, index)
  local view = rex.call("session.view", { session_id = session_id })
  local w = view and view.windows and view.windows[index]
  if w then
    -- session.focus_window はサーバー側の状態しか変えず、アプリの表示は切り替わらない。
    -- アプリの session.select で表示するタブを指定する
    rex.client.queue("session.select", { session_id = session_id, window_id = w.window_id })
  end
end

rex.action{
  name = "session_tab",
  title = "Go to Tab in Session",
  args = { index = "integer" },
  run = function(ctx, args) goto_session_tab(ctx.session_id, args.index) end,
}

rex.action{
  name = "session_tab_prompt",
  title = "Go to Tab in Session…",
  run = function(ctx)
    local n = tonumber(rex.ui.input{ title = "タブ番号" } or "")
    if n then goto_session_tab(ctx.session_id, n) end
  end,
}

-- 今のセッションの中だけで、次 / 前のタブに循環して移る
-- (client.tab.next / previous はセッションをまたぐため)
local function cycle_session_tab(ctx, delta)
  local view = rex.call("session.view", { session_id = ctx.session_id })
  local windows = view and view.windows
  if not windows or #windows == 0 then return end
  -- 今のタブは、キーを押したペイン (ctx.block_id) を含むタブ。見つからなければサーバー側の active
  local current
  for i, w in ipairs(windows) do
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == ctx.block_id then current = i end
      end
    end
  end
  if not current then
    for i, w in ipairs(windows) do
      if w.window_id == view.active_window_id then current = i end
    end
  end
  if not current then return end
  goto_session_tab(ctx.session_id, (current - 1 + delta) % #windows + 1)
end

rex.action{
  name = "session_tab_cycle",
  title = "Next / Previous Tab in Session",
  args = { delta = "integer" },
  run = function(ctx, args) cycle_session_tab(ctx, args.delta) end,
}

rex.bind("ctrl+z>n", "session_tab_cycle", { delta = 1 })
rex.bind("ctrl+z>p", "session_tab_cycle", { delta = -1 })

for i = 1, 9 do
  rex.bind("ctrl+z>" .. i, "session_tab", { index = i })
end
rex.bind("ctrl+z>0", "session_tab", { index = 10 })
rex.bind("ctrl+z>g", "session_tab_prompt") -- 番号を入力して移る (go to)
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
-- Neovim は nvim/init.lua で `nvim -S <file>` を報告する。
-- -S はファイルをスクリプトとして実行するため、セッションの置き場所に限定する。
rex.set("resume.trust.nvim", {
  command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})
-- Codex は自分では報告せず、フックも端末の外 (app-server) で動くので報告に使えない。
-- 動いている codex を Rex に見つけてもらい、同じディレクトリの最新のセッションを開き直す。
-- --yolo は引き継がない。--last は最後のセッションを開くだけなので、--yolo なしで使っていた
-- 別のセッションが、確認なしで動く状態で開くことがある。必要なときは自分で付け直す。
local yolo = { ["--yolo"] = "drop" }
rex.set("resume.trust.codex_new", {
  command = { "codex" }, run = { "codex", "resume", "--last" }, flags = yolo, detect = true, dir = "~/Work",
})
-- 開き直した codex resume ... も、次の再起動で見つけられるようにする
rex.set("resume.trust.codex_last", {
  command = { "codex", "resume", "--last" }, flags = yolo, detect = true, dir = "~/Work",
})
rex.set("resume.trust.codex_id", {
  command = { "codex", "resume", rex.match.uuid }, flags = yolo, detect = true, dir = "~/Work",
})
