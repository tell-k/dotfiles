source ~/.bashrc

export PATH="$HOME/.cargo/bin:$PATH"

. "$HOME/.cargo/env"

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init.bash 2>/dev/null || :

# Added by `rbenv init` on Tue Mar 31 10:37:46 JST 2026
eval "$(rbenv init - --no-rehash bash)"


# Added by Antigravity CLI installer
export PATH="/Users/tell_k/.local/bin:$PATH"
