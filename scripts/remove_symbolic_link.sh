#!/bin/bash

. $(cd $(dirname $0) && pwd)/env.sh

# rm -fr ~/.vimrc
# rm -fr ~/.vimrc.d
# rm -fr ~/.vim
# rm -fr ~/.screenrc
# rm -fr ~/.gitconfig  # XDG に移行済み
rm -fr ~/.config/git/config
# rm -fr ~/.hgrc
# rm -fr ~/.hgrc.d
rm -fr ~/.bashrc
rm -fr ~/.bash_profile
rm -fr ~/.bashrc.d
rm -fr ~/.tmux.conf
# rm -fr ~/.inputrc
# rm -fr ~/.pythonstartup.py
# rm -fr ~/.switch_vim.sh
rm -fr ~/.config/peco
rm -fr ~/.config/nvim
rm -fr ~/.config/ghostty
rm -fr ~/.config/rex/init.lua

# Claude Code
rm -fr ~/.claude/CLAUDE.md
rm -fr ~/.claude/settings.json
rm -fr ~/.claude/hooks
rm -fr ~/.claude/scripts
rm -fr ~/.claude/guideline
rm -fr ~/.claude/skills/memo-ireru
rm -fr ~/.claude/skills/memo-kirei
rm -fr ~/.claude/skills/update-allowlist
rm -fr ~/.claude/skills/update-gitleaks-terms
for skill in ~/.dotfiles_private/.claude/skills/*/; do
  for link in ~/.claude/skills/"$(basename "$skill")" ~/.agents/skills/"$(basename "$skill")"; do
    if [ -L "$link" ]; then rm -f "$link"; fi
  done
done

# Codex
rm -fr ~/.codex/AGENTS.md
rm -fr ~/.codex/hooks.json
if [ -L ~/.codex/config.toml ]; then rm -f ~/.codex/config.toml; fi

# Antigravity CLI(agy)
if [ -L ~/.gemini/config/AGENTS.md ]; then rm -f ~/.gemini/config/AGENTS.md; fi
