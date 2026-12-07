---
name: memo-kirei
description: MEMO.mdの未整理URLをタスクリスト形式に整理する。分野別グルーピング・タイトル取得・説明付与を行う。
user-invocable: true
allowed-tools: Bash, Read, Edit, Write, WebFetch, AskUserQuestion
---

# memo-kirei: MEMO.mdを整理する

MEMO.md に含まれる未整理URLをタスクリスト形式に整理する。

## 定数

- MEMO_PATH: `~/Work/src/github.com/tell-k/todomemo/MEMO.md`

## 出力フォーマット

分野別に見出しでグルーピングし、各URLをタスクリスト形式に変換する:

```markdown
## 分野名（例: AI開発ツール）

- [ ] [ページタイトル](URL)
  - リンク先の内容を1行で簡潔に説明
  - 記録: YYYY-MM-DD
```

## 日時の扱い

- memo-ireruで記録された `記録: YYYY-MM-DD` は整理後もそのまま残す
- `優先: digest` の行(`/memo-ireru --pin` が付ける。`/memo-digest` が優先して紹介する印)も、整理後の項目の `記録` の次にそのまま残す
- 日時情報がないURLは整理実行時の日付を `記録: YYYY-MM-DD` として付与する

## 分類ルール

- 各URLの内容を読み取り、テーマが近いものを分野別にグルーピングする
- 分野名は内容に合わせて自由に命名する（例: AI開発ツール、テクニカルライティング、Claude Code活用 など）
- 1つの分野に1件しかなくても問題ない
- 分類に迷う場合はユーザーに確認する

## URL別の取得方法

### 通常のURL（zenn.dev, note.com, github.com, speakerdeck.com 等）

WebFetch ツールでページを取得し、タイトルと内容を抽出する。

### x.com (Twitter) のURL

x.comはJavaScriptが必須でWebFetchでは取得できない。以下の手順で取得する:

1. **oEmbed API** でツイート本文と投稿者名を取得:
   ```
   curl -s "https://publish.twitter.com/oembed?url=<TWEET_URL>" | python3 -m json.tool
   ```

2. ツイート本文が空（リンクのみ）の場合、**fxtwitter API** で記事情報を取得:
   ```
   curl -s "https://api.fxtwitter.com/<USER>/<STATUS_ID>" | python3 -c "
   import sys,json
   d=json.load(sys.stdin)
   t=d.get('tweet',{})
   a=t.get('article',{})
   print('Author:', t.get('author',{}).get('name'))
   print('Text:', t.get('text'))
   print('Article Title:', a.get('title',''))
   print('Article Preview:', (a.get('preview_text','') or '')[:200])
   "
   ```

3. タイトルは「記事タイトル by 投稿者名」の形式にする

### note.com のURL（ログイン必須・有料記事含む）

WebFetchでログインページにリダイレクトされる場合、note の公開APIで取得する。
独自ドメイン（`digital-gov.note.jp`, `blog.tsubotax.com` 等）でも URL 末尾の `n/<key>` 部分をそのまま使える:

```
curl -s -A "Mozilla/5.0" "https://note.com/api/v3/notes/<key>" | python3 -c "
import sys,json
d=json.load(sys.stdin).get('data',{})
print('Title:', d.get('name'))
print('User:', d.get('user',{}).get('nickname'))
print('Body:', (d.get('body') or '')[:300])
"
```

タイトルは「記事タイトル by 投稿者名」の形式にする。

### 短縮URL（t.co 等）

WebFetchでリダイレクト先を確認し、リダイレクト先URLに応じた取得方法を使う。

## 実行手順

1. MEMO.md を読み込む
2. 未整理URL（箇条書きタスクリスト形式になっていないURL）を抽出する
3. 各URLからタイトルと内容を取得する（並列実行推奨）
4. 整理結果をユーザーに提示する（ファイルへの書き込みはユーザー承認後に行う）
5. ユーザー承認後に MEMO.md を更新する
