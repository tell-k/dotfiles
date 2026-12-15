---
name: update-allowlist
description: 全プロジェクトのsettings.local.jsonから過去に許可したツールを収集し、~/.claude/settings.jsonのallowlist/denylistを更新する。セキュリティ設定の棚卸し時に使用。
user-invocable: true
allowed-tools: Bash, Read, Edit, Write, Glob, Grep
---

# update-allowlist: 許可ツールの棚卸し・更新

全プロジェクトの `settings.local.json` から過去セッションで許可されたツールを収集し、`~/.claude/settings.json` の allowlist / denylist を整理・更新する。

## 実行手順

### Step 1: 全プロジェクトのツール利用履歴を収集

以下のPythonスクリプトをBashで実行して、全プロジェクトの `settings.local.json` からツール利用パターンを抽出する。

```bash
python3 << 'PYEOF'
import json, os, glob

all_allows = set()
files = []

# グローバル settings.local.json
global_file = os.path.expanduser("~/.claude/settings.local.json")
if os.path.exists(global_file):
    files.append(global_file)

# 全プロジェクトの settings.local.json を検索
# ~/.claude/projects/ のディレクトリ名は "/" "." "_" をすべて "-" にしているため、名前からは元のパスに戻せない。
# 各プロジェクトのセッション記録（*.jsonl）に残っている cwd からパスを取る
projects_dir = os.path.expanduser("~/.claude/projects/")
if os.path.isdir(projects_dir):
    for proj_dir in os.listdir(projects_dir):
        cwds = set()
        for jl in glob.glob(os.path.join(projects_dir, proj_dir, "*.jsonl")):
            with open(jl, encoding="utf-8", errors="ignore") as fh:
                for line in fh:
                    if '"cwd"' not in line:
                        continue
                    try:
                        cwd = json.loads(line).get("cwd")
                    except ValueError:
                        continue
                    if cwd:
                        cwds.add(cwd)
                        break
        for cwd in cwds:
            candidate = os.path.join(cwd, ".claude", "settings.local.json")
            if os.path.exists(candidate):
                files.append(candidate)

# 重複除去
files = list(set(files))
print(f"=== 検出した settings.local.json: {len(files)} ファイル ===")
for f in sorted(files):
    print(f"  {f}")

# 全ファイルから allow エントリを収集
for f in files:
    try:
        with open(f) as fh:
            d = json.load(fh)
        allows = d.get('permissions', {}).get('allow', [])
        all_allows.update(allows)
    except Exception as e:
        print(f"  WARN: {f}: {e}")

print(f"\n=== 収集したユニークエントリ: {len(all_allows)} 件 ===\n")

# カテゴリ分類
bash_cmds = sorted([a for a in all_allows if a.startswith('Bash(')])
mcp_tools = sorted([a for a in all_allows if a.startswith('mcp__')])
web_tools = sorted([a for a in all_allows if a.startswith('Web')])
other = sorted([a for a in all_allows if not a.startswith('Bash(') and not a.startswith('mcp__') and not a.startswith('Web')])

# Bashコマンドの先頭トークン抽出（正規化）
bash_prefixes = set()
for a in bash_cmds:
    cmd = a[5:]
    if cmd.endswith(')'):
        cmd = cmd[:-1]
    tokens = cmd.split()
    if tokens:
        prefix = tokens[0]
        if '/' in prefix and not prefix.startswith('-') and not prefix.startswith('$'):
            prefix = os.path.basename(prefix)
        bash_prefixes.add(prefix)

print("--- Bash 先頭コマンド（正規化済み）---")
for p in sorted(bash_prefixes):
    print(f"  Bash({p}:*)")

print("\n--- MCP tools ---")
# MCPツールをプレフィックスで集約
mcp_prefixes = set()
for t in mcp_tools:
    parts = t.split('__')
    if len(parts) >= 2:
        mcp_prefixes.add(f"mcp__{parts[1]}__*")
for p in sorted(mcp_prefixes):
    print(f"  {p}")

print("\n--- WebFetch domains ---")
for t in sorted(web_tools):
    print(f"  {t}")

print("\n--- Other ---")
for t in sorted(other):
    print(f"  {t}")
PYEOF
```

### Step 2: 現在の allowlist / denylist を確認

`~/.claude/settings.json` の現在の `permissions` セクションを読み取り、Step 1 の結果と差分を確認する。

### Step 3: ユーザーに差分を報告

以下の形式で報告する:

```
## 新規追加候補（現在の allowlist にないもの）

### Bash コマンド
- `Bash(xxx:*)` — 使用プロジェクト: yyy

### MCP tools
- `mcp__xxx__*` — 使用プロジェクト: yyy

### WebFetch domains
- `WebFetch(domain:xxx)` — 使用プロジェクト: yyy

## 既存で不要になった可能性があるもの
（現在の allowlist にあるが、どのプロジェクトでも使っていないもの）

## 危険コマンドチェック
（収集したコマンドの中に deny に追加すべきものがないか確認）
```

### Step 4: ユーザーの承認後に更新

**必ずユーザーの承認を得てから** `~/.claude/settings.json` を更新する。

更新時の注意:
- Bash コマンドはパターン形式 `Bash(xxx:*)` に正規化する
- MCP ツールはワイルドカード `mcp__xxx__*` にまとめる（プロジェクト固有の名前空間は汎化）
- deny リストは削除しない。追加のみ行う
- hook スクリプト（`~/.claude/hooks/block-dangerous-commands.sh`）も必要に応じて更新提案する

### Step 5: hook スクリプトの整合性チェック

`~/.claude/hooks/block-dangerous-commands.sh` が存在する場合:
- allow に追加したコマンドが hook でブロックされないか確認
- deny に追加したコマンドが hook にもパターン追加されているか確認
- 偽陽性（正当な利用がブロックされるパターン）がないか確認
