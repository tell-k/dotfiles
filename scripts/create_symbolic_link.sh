#!/bin/bash

. $(cd $(dirname $0) && pwd)/env.sh

# 公開しない設定と SSH の鍵は、本体を Dropbox に置いてリンクする
# (Dropbox 側の2つのフォルダは、Finder で「オフラインアクセスを許可」にしておく)
link_dropbox() {
  if [ ! -d "$1" ]; then
    echo "skip: $1 がない(Dropbox の同期が終わってから、もう一度実行する)" >&2
  elif [ -e "$2" ] && [ ! -L "$2" ]; then
    echo "skip: $2 はリンクではない。中身を確かめて、どけてから、もう一度実行する" >&2
  else
    ln -sfn "$1" "$2"
  fi
}
link_dropbox ~/Dropbox/dotfiles_private ~/.dotfiles_private
link_dropbox ~/Dropbox/keys ~/.ssh

# vim は nvim に移行済みのため無効化
# ln -fs $SCRIPT_PATH/../.vim/  ~/
# ln -fs $SCRIPT_PATH/../.vimrc ~/
# ln -fs $SCRIPT_PATH/../.vimrc.d/ ~/
# screen は tmux に移行済み
# ln -fs $SCRIPT_PATH/../.screenrc ~/
# .gitconfig は XDG 準拠で ~/.config/git/config に配置
# mercurial はもう使っていない
# ln -fs $SCRIPT_PATH/../.hgrc ~/
# ln -fs $SCRIPT_PATH/../.hgrc.d/ ~/
ln -fs $SCRIPT_PATH/../.bashrc ~/
ln -fs $SCRIPT_PATH/../.bash_profile ~/
ln -fs $SCRIPT_PATH/../.bashrc.d/ ~/
ln -fs $SCRIPT_PATH/../.tmux.conf ~/
# ln -fs $SCRIPT_PATH/../.inputrc ~/
# ln -fs $SCRIPT_PATH/../.pythonstartup.py ~/
# ln -fs $SCRIPT_PATH/switch_vim.sh ~/.switch_vim.sh

mkdir -p ~/.config
ln -fs $SCRIPT_PATH/../.config/peco ~/.config/
ln -fs $SCRIPT_PATH/../.config/nvim ~/.config/
ln -fs $SCRIPT_PATH/../.config/ghostty ~/.config/
mkdir -p ~/.config/rex
ln -fs $SCRIPT_PATH/../.config/rex/init.lua ~/.config/rex/init.lua
mkdir -p ~/.config/git
ln -fs $SCRIPT_PATH/../.config/git/config ~/.config/git/config
# launchd の処理は Dropbox の中を読めず、git ごと失敗する。これだけはリンクでなくコピーにする
[ -f ~/.dotfiles_private/.config/git/config ] && cp ~/.dotfiles_private/.config/git/config ~/.config/git/config.private

# Claude Code グローバル設定
mkdir -p ~/.claude/skills
ln -fs $SCRIPT_PATH/../.claude/CLAUDE.md ~/.claude/CLAUDE.md
ln -fs $SCRIPT_PATH/../.claude/settings.json ~/.claude/settings.json
ln -fs $SCRIPT_PATH/../.claude/hooks ~/.claude/hooks
ln -fs $SCRIPT_PATH/../.claude/scripts ~/.claude/scripts
ln -fs $SCRIPT_PATH/../.claude/guideline ~/.claude/guideline
ln -fs $SCRIPT_PATH/../.claude/skills/memo-ireru ~/.claude/skills/memo-ireru
ln -fs $SCRIPT_PATH/../.claude/skills/memo-kirei ~/.claude/skills/memo-kirei
ln -fs $SCRIPT_PATH/../.claude/skills/update-allowlist ~/.claude/skills/update-allowlist
ln -fs $SCRIPT_PATH/../.claude/skills/update-gitleaks-terms ~/.claude/skills/update-gitleaks-terms
# 公開しない skill は、~/.dotfiles_private/.claude/skills/ で管理する
# ~/.agents/skills は Codex と Antigravity CLI(agy)が読む
mkdir -p ~/.agents/skills
for skill in ~/.dotfiles_private/.claude/skills/*/; do
  [ -d "$skill" ] || continue
  ln -sfn "${skill%/}" ~/.claude/skills/"$(basename "$skill")"
  ln -sfn "${skill%/}" ~/.agents/skills/"$(basename "$skill")"
done
# 別のサブスクリプション用の設定ディレクトリ ~/.claude-ut(エイリアス claude-ut)
$SCRIPT_PATH/create_claude_profile.sh ut

# Codex グローバル設定
mkdir -p ~/.codex
ln -fs $SCRIPT_PATH/../.codex/AGENTS.md ~/.codex/AGENTS.md
ln -fs $SCRIPT_PATH/../.codex/hooks.json ~/.codex/hooks.json
# config.toml は案件のパスを含むので ~/.dotfiles_private/.codex/ で管理する(公開しない)
[ -f ~/.dotfiles_private/.codex/config.toml ] && ln -fs ~/.dotfiles_private/.codex/config.toml ~/.codex/config.toml

# Antigravity CLI(agy)グローバル設定。.claude/CLAUDE.md を agy 向けに書き換えた写しなので、片方を直したらもう片方も直す
mkdir -p ~/.gemini/config
ln -fs $SCRIPT_PATH/../.gemini/config/AGENTS.md ~/.gemini/config/AGENTS.md

# コミット前に gitleaks で秘密と非公開の禁止語(~/.dotfiles_private/gitleaks.toml)を検査する
git -C $SCRIPT_PATH/.. config core.hooksPath scripts/git-hooks

[ ! -d ~/.dotfiles_local/ ] && mkdir ~/.dotfiles_local
touch ~/.dotfiles_local/.bashrc

source ~/.bashrc
