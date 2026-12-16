---
name: update-gitleaks-terms
description: dotfiles の pre-commit(gitleaks)で使う非公開の禁止語(案件・顧客・社内の名前とドメイン)を、手元のリポジトリから抜き出し直して更新し、dotfiles の全履歴を検査し直す。「禁止語を更新して」「gitleaks の禁止ワードを見直して」「dotfiles に機密が入っていないか確認して」のときに使う。
user-invocable: true
allowed-tools: Bash, Read, Edit, Write, AskUserQuestion
---

# update-gitleaks-terms: dotfiles の禁止語を更新する

dotfiles は公開リポジトリなので、コミット前に gitleaks で秘密と禁止語を検査している(`scripts/git-hooks/pre-commit`)。
禁止語は公開しないために `~/.dotfiles_private/` に置く。この skill は、新しく増えたリポジトリやドメインを禁止語に足す。

**このリポジトリ(dotfiles)には、組織名・案件名・ドメインを一切書かない。** 書いてよいのは `~/.dotfiles_private/` の中だけ。報告の文にも、公開する場所(コミットメッセージ、PR、Issue)には書かない。

## ファイル

| ファイル | 中身 |
|---|---|
| `~/.dotfiles_private/gitleaks.toml` | gitleaks の設定。既定のルールに、禁止語のルール(regex)を足したもの |
| `~/.dotfiles_private/gitleaks-sources.txt` | 候補を探すフォルダ(組織ごとのリポジトリ置き場)の一覧 |
| `~/.dotfiles_private/gitleaks-ignore.txt` | 禁止語にしないと決めた語(一般的すぎる語、公開してよいもの) |
| `scripts/find_candidates.py`(この skill のフォルダ) | 上の一覧からリポジトリ名とドメインを集め、どのルールにも ignore にも当たらない新しい候補だけを出す |

## 手順

### 1. 候補を出す

```bash
python3 ~/.claude/skills/update-gitleaks-terms/scripts/find_candidates.py
```

`gitleaks-sources.txt` に無い組織が増えていれば、ユーザーに聞いて足してから実行し直す。

### 2. 候補を振り分ける

方針は**厳しめ**(ユーザー指示 2026-12-16)。迷ったら禁止語に入れる。外すのは次だけ。

- 一般的すぎて、入れるとほぼ何でも止まる語(test、env、webapp など) → `gitleaks-ignore.txt`
- 公開しているサイトやサービスのドメイン、公開してよいと決めたもの → `gitleaks-ignore.txt`
- 公開サービス(SaaS や CDN)のドメインで、顧客のものではないもの → script の `PUBLIC` に足す(公開してよい一般の語なので、dotfiles に書いてよい)

それ以外は `gitleaks.toml` の該当するルールの `regex` と `keywords` に足す。

| ルール | 入れるもの |
|---|---|
| `client-project-name` | 顧客・案件のリポジトリ名 |
| `client-domain` | 顧客のドメイン |
| `internal-project-name` | 社内のリポジトリ名 |
| `internal-domain` | 社内のホスト |
| `tracery-tenant` | Tracery のテナントのサブドメイン(regex で全部当たるので、ふつうは足さない) |

regex は `\b` で語の境界を取る(短い語が別の単語の一部に当たらないように)。`keywords` には regex に当たる文字列の一部を小文字で入れる(gitleaks はこれを含む行だけを regex で調べる)。

### 3. 確かめる

```bash
# 足したルールが当たること(一時フォルダに試しのファイルを置いて)
gitleaks dir --config ~/.dotfiles_private/gitleaks.toml --no-banner --redact <一時フォルダ>
# dotfiles の全履歴に禁止語が入っていないこと
cd ~/Work/src/github.com/tell-k/dotfiles && gitleaks git --config ~/.dotfiles_private/gitleaks.toml --redact --no-banner .
# 候補が 0 件になったこと
python3 ~/.claude/skills/update-gitleaks-terms/scripts/find_candidates.py
```

全履歴で見つかったら、ファイル・行・コミットを報告し、直し方(今のファイルから外す / 履歴を書き換える / 許可して ignore に足す)をユーザーに聞く。勝手に履歴を書き換えない。

### 4. 報告する

足した語(ルールごと)、ignore に回した語とその理由、全履歴の検査結果。`~/.dotfiles_private/` はコミットしない(git 管理ではない)。script の `PUBLIC` を直したときだけ dotfiles の変更になる。
