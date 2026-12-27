# .bashrc

# basic settings
[ -f ~/.bashrc.d/basic ] && source ~/.bashrc.d/basic
# alias settings
[ -f ~/.bashrc.d/alias ] && source ~/.bashrc.d/alias

# misc settings
[ -f ~/.bashrc.d/misc ] && source ~/.bashrc.d/misc

# mac or linux settings
case "${OSTYPE}" in
darwin*)
    [ -f ~/.bashrc.d/osx ] && source ~/.bashrc.d/osx
    ;;
linux*)
    [ -f ~/.bashrc.d/linux ] && source ~/.bashrc.d/linux
    ;;
esac

# peco settings
[ -f ~/.bashrc.d/peco ] && source ~/.bashrc.d/peco

# private settings
[ -f ~/.dotfiles_private/.bashrc ] && source ~/.dotfiles_private/.bashrc

# local settings
[ -f ~/.dotfiles_local/.bashrc ] && source ~/.dotfiles_local/.bashrc

# Claude Code plugins
alias claude='command claude --plugin-dir="$HOME/Work/src/github.com/tell-k/claude-yare-plugin" --plugin-dir="$HOME/Work/src/github.com/tell-k/claude-rev-plugin" --plugin-dir="$HOME/Work/src/github.com/beproud/claude-q23-plugin" --plugin-dir="$HOME/Work/src/github.com/tell-k/digesta" --plugin-dir="$HOME/Work/src/github.com/tell-k/sciolist"'
# 別のサブスクリプション用。設定は ~/.claude と共有する(scripts/create_claude_profile.sh)
alias claude-ut='CLAUDE_CONFIG_DIR="$HOME/.claude-ut" claude'
# alias claude='command claude --plugin-dir="$HOME/Work/src/github.com/tell-k/claude-rev-plugin"'
# alias claude='claude'

cd() {
  builtin cd "$@" || return
  [ "$OLDPWD" = "$PWD" ] || case $PWD in
      (*/public_html) echo "Hello! here is public_html!!!!"
    esac
}
export PATH="$HOME/.local/bin:$PATH"


# Added by Antigravity CLI installer
export PATH="/Users/tell_k/.local/bin:$PATH"

# Rex: タブ名を「W<タブ番号>:<今のディレクトリ名>」にする（ディレクトリが変わったときだけ更新）
__rex_tab_title() {
  [ -n "${REX_BLOCK:-}" ] || return
  [ "$PWD" = "${__rex_last_pwd:-}" ] && return
  __rex_last_pwd=$PWD
  local w i
  w=$(rex block inspect "$REX_BLOCK" --json 2>/dev/null | jq -r .block.window_id) || return
  i=$(rex window ls --json 2>/dev/null | jq -r --arg w "$w" '[.windows[].window_id] | index($w) + 1')
  rex window rename "W${i}:${PWD##*/}" >/dev/null 2>&1
}
if command -v rex >/dev/null && command -v jq >/dev/null; then
  PROMPT_COMMAND="__rex_tab_title${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
fi
