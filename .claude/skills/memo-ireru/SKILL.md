---
name: memo-ireru
description: URL・メモ・テキストをMEMO.mdにサッと放り込む。後でmemo-kireiで整理する前提の雑投入用。
user-invocable: true
allowed-tools: Bash, Read, Edit, Write, AskUserQuestion
---

# memo-ireru: MEMO.mdに放り込む

URL・メモ・テキストをtodomemoリポジトリのMEMO.mdの末尾に追加する。
整理はせず、とにかく放り込むだけ。整理は `/memo-kirei` で後からやる。

## 定数

- MEMO_PATH: `~/Work/src/github.com/tell-k/todomemo/MEMO.md`

## 実行手順

### Step 1: 入力の取得

以下のいずれかで入力を受け取る:

1. **スキル呼び出し時の引数がある場合** — そのまま使う
   - 例: `/memo-ireru https://example.com`
   - 例: `/memo-ireru GraphRAGについて調べる`
   - 例: `/memo-ireru --pin https://example.com`(次の `/memo-digest` で優先して紹介する。`--pin` は入力内容から取り除く)
2. **引数がない場合** — AskUserQuestion で入力を求める
   ```
   MEMO.mdに追加する内容を入力してください（URL、メモ、なんでもOK）:
   ```

### Step 2: 入力の判定と最低限の整形

入力内容を判定して最低限の整形だけ行う:

- **URLが含まれる場合**: そのまま追記。`youtube.com/…` のようにスキームがなければ `https://` を付ける（毎晩の整理は http(s) の URL だけを読む）（タイトル取得などはしない。それは `/memo-kirei` の仕事）
- **テキストのみの場合**: そのまま追記
- **複数行の場合**: そのまま追記

### Step 2.5: 重複チェック

入力にURLが含まれる場合、追記前に URL ごとに MEMO_PATH を固定文字列で検索する。

```bash
grep -nF '<URL>' ~/Work/src/github.com/tell-k/todomemo/MEMO.md
```

- **ヒットなし**、または `親:` の行だけにヒット: Step 3 へ進む
- **ヒットあり**: 追記せず、ヒットした行番号と内容を表示し、AskUserQuestion で「追記する / スキップする」を確認する。スキップなら Step 4 で「既に登録済みのためスキップしました: <行番号>」と報告して終了する

URLを含まないテキストのみの入力は重複チェックしない。

### Step 3: MEMO.mdの末尾に追記

MEMO_PATH を読み込み、末尾に追記する。

追記フォーマット:
```
<空行>
- <入力内容>
  - 記録: YYYY-MM-DD
```

`--pin` が付いていたら、`記録` の次に `優先: digest` の行を足す(この文字列のとおりに書く。`/memo-digest` の `pick_urls.py` が読む):
```
<空行>
- <入力内容>
  - 記録: YYYY-MM-DD
  - 優先: digest
```

`--pin` 付きで Step 2.5 の重複チェックに当たったら、選択肢に「既存の項目に `優先: digest` の行を足す」を加える。

URL に親子関係があるとき(URL B が、投稿や記事 A に載っていたもの)は、子の項目の `記録` の前に `親` の行を足す:
```
<空行>
- <B の URL>
  - 親: <A の URL。URL がなければタイトル>
  - 記録: YYYY-MM-DD
```

- 親子と分かるのは、入力にそう書いてあるとき(`B 親: A`、「A に載っていた B」、A の下に B を字下げ、など)と、この会話で B を A の中から見つけたとき。URL が並んでいるだけなら親子とみなさない。推測で付けず、親を調べるためにページを開かない
- A も入力に含まれていれば、A も自分の項目として先に足す(登録済みなら足さない)

日時は追記時点の日付を子要素の箇条書きで記録する。
余計な整形・分類・見出し付けはしない。放り込むだけ。

### Step 4: 完了報告

追加した内容を簡潔に表示する。
```
MEMO.mdに追加しました: <内容の先頭50文字>
```
