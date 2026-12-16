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
* ``~/.dotfiles_private/gitleaks.toml`` : コミット前の検査で使う禁止語(案件・顧客の名前とドメイン)

秘密と機密のチェック
--------------------------------

* コミット前: ``scripts/git-hooks/pre-commit`` が gitleaks で、秘密(API キーやトークン)と
  ``~/.dotfiles_private/gitleaks.toml`` の禁止語を探し、見つかればコミットを止める。
  ``make setup`` で ``core.hooksPath`` をこのフォルダにする。 ``brew install gitleaks`` が要る
* push のとき: GitHub の secret scanning とプッシュ保護
* 全履歴を検査するときは ``gitleaks git --config ~/.dotfiles_private/gitleaks.toml --redact .``
* 禁止語の更新: Claude Code の skill ``/update-gitleaks-terms`` (手元のリポジトリから候補を抜き出し、
  ``~/.dotfiles_private/gitleaks.toml`` に足して、全履歴を検査し直す)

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
