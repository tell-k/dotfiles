local options = {
	encoding = "utf-8",
	fileencoding = "utf-8",
	title = true,
	backup = false,
	clipboard = "unnamedplus",
	cmdheight = 2,
	completeopt = { "menuone", "noselect" },
	conceallevel = 0,
	hlsearch = true,
	ignorecase = true,
	mouse = "a",
	pumheight = 10, showmode = false,
	showtabline = 2,
	smartcase = true,
	smartindent = true,
	swapfile = true, -- 未保存の変更をクラッシュや Rex の再起動から復元するため
	termguicolors = true,
	timeoutlen = 300,
	undofile = true,
	updatetime = 300,
	writebackup = false,
	shell = "fish",
	backupskip = { "/tmp/*", "/private/tmp/*" },
	expandtab = true,
	shiftwidth = 2,
	tabstop = 2,
	cursorline = true,
	number = true,
	relativenumber = false,
	numberwidth = 4,
	signcolumn = "yes",
	wrap = false,
	winblend = 0,
	wildoptions = "pum",
	pumblend = 5,
	background = "dark",
	scrolloff = 8,
	sidescrolloff = 8,
	guifont = "monospace:h17",
	splitbelow = false, -- オンのとき、ウィンドウを横分割すると新しいウィンドウはカレントウィンドウの下に開かれる
	splitright = false, -- オンのとき、ウィンドウを縦分割すると新しいウィンドウはカレントウィンドウの右に開かれる
}

vim.opt.shortmess:append("c")

for k, v in pairs(options) do
	vim.opt[k] = v
end

---- color schema ----

vim.cmd [[
colorscheme darkblue
]]


---- setup lazy.vim ----

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "github/copilot.vim",
    lazy=false,
  },
  { 
    'akinsho/bufferline.nvim', 
    version="*",
    dependencies='nvim-tree/nvim-web-devicons' 
  },
  {
    'stevearc/oil.nvim',
    opts = {},
    -- Optional dependencies
    dependencies = { "nvim-tree/nvim-web-devicons" },
  }
})

---- Rex のセッション復元 ----
-- Rex の中で起動したときだけ、ウィンドウとバッファの配置をセッションファイルに自動保存し、
-- Rex の再起動後に `nvim -S <file>` で開き直すよう Rex に報告する (OSC 7577)。
-- 未保存の変更はセッションには入らない。swap ファイルから復元する (開き直したときの E325 で R)。
do
  local token = vim.env.OSC7577_TOKEN
  vim.env.OSC7577_TOKEN = nil -- 子プロセスにトークンを渡さない
  if token then
    local dir = vim.fn.stdpath("state") .. "/sessions"
    local file
    local ready = false
    vim.opt.sessionoptions:remove({ "blank", "terminal" })

    local function report(kv)
      -- このプロセスは Neovim のサーバー。Rex が動かしているのは親の TUI
      local body = ("pid=%d:time=%d:%s"):format(vim.uv.os_getppid(), os.time(), kv)
      local mac = vim.fn.sha256(body .. ":" .. token)
      io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\")
    end

    local function save()
      if not ready then return end
      vim.cmd("silent! mksession! " .. vim.fn.fnameescape(file))
    end

    local group = vim.api.nvim_create_augroup("rex_resume", { clear = true })
    vim.api.nvim_create_autocmd("VimEnter", {
      group = group,
      callback = function()
        -- Rex に `nvim -S` で開き直されたときは、同じファイルに保存し続ける
        if vim.startswith(vim.v.this_session, dir .. "/") then
          file = vim.v.this_session
        else
          vim.fn.mkdir(dir, "p")
          file = ("%s/rex-%d-%d.vim"):format(dir, os.time(), vim.uv.os_getpid())
        end
        ready = true
        save()
      end,
    })
    vim.api.nvim_create_autocmd(
      { "BufEnter", "BufWritePost", "WinNew", "WinClosed", "TabNew", "TabClosed", "VimResized", "FocusLost" },
      { group = group, callback = function() vim.schedule(save) end }
    )
    vim.api.nvim_create_autocmd("SessionWritePost", {
      group = group,
      callback = function()
        if vim.v.this_session ~= file then return end
        local argv = { "nvim", "-S", file }
        for i, arg in ipairs(argv) do argv[i] = vim.base64.encode(arg) end
        report("argv=" .. table.concat(argv, ","))
      end,
    })
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = group,
      callback = function()
        -- Rex の停止や再起動では、SIGHUP / SIGTERM で v:dying が立つか、先に TUI が落ちて
        -- UI がなくなる。どちらでもないとき (ユーザーが :q した) だけ記録を消す
        if vim.v.dying > 0 or #vim.api.nvim_list_uis() == 0 or not file then return end
        ready = false
        report("clear=1")
        os.remove(file)
      end,
    })
  end
end
