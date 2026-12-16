==============================
My Dot Files
==============================

bash / tmux / neovim / ghostty / git 向けの個人用 dotfiles。

Initial Setting
------------------

::

 $ git clone https://github.com/tell-k/dotfiles
 $ cd dotfiles
 $ make setup

管理対象
------------------

* ``.bashrc`` / ``.bash_profile`` / ``.bashrc.d/``
* ``.tmux.conf``
* ``.config/nvim/``
* ``.config/peco/``
* ``.config/ghostty/``
* ``.config/rex/init.lua`` (Rex terminal)
* ``.config/git/config`` (XDG 準拠で ``~/.gitconfig`` ではなくこちら)
* ``.claude/`` (Claude Code グローバル設定。CLAUDE.md / settings.json / hooks / scripts / guideline / 一部 skills)
* ``.codex/`` (Codex グローバル設定。 ``AGENTS.md`` は ``.claude/CLAUDE.md`` へのリンクで同じ内容 / ``hooks.json``)

非公開の設定は ``~/.dotfiles_private/`` に置く(このリポジトリには入れない)。

* ``~/.dotfiles_private/.bashrc`` : ``.bashrc`` から読み込む
* ``~/.dotfiles_private/.codex/config.toml`` : Codex の ``config.toml`` 。案件のパスを含むので非公開にしている。
  ファイルがあれば ``make setup`` で ``~/.codex/config.toml`` にリンクする

vim / screen / mercurial / 各種辞書生成スクリプトは過去の遺物として
リポジトリ内には残してあるが、 ``scripts/create_symbolic_link.sh`` 内で
コメントアウトしており現在は利用していない。

Help
-----

::

 $ make help

Author
----------------------------------

tell-k <ffk2005@gmail.com>
