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
alias claude='command claude --plugin-dir="$HOME/Work/src/github.com/tell-k/claude-yare-plugin" --plugin-dir="$HOME/Work/src/github.com/tell-k/claude-rev-plugin" --plugin-dir="$HOME/Work/src/github.com/beproud/claude-q23-plugin" --plugin-dir="$HOME/Work/src/github.com/tell-k/digesta"'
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
