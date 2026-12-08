#!/bin/bash
# block-dangerous-commands.sh
# PreToolUse hook: 危険なBashコマンドをブロックする
#
# 使い方: ~/.claude/settings.json の PreToolUse に設定
# exit 0 = 許可, exit 2 = ブロック
#
# stdin から JSON を受け取る:
# { "tool_name": "Bash", "tool_input": { "command": "..." } }

set -euo pipefail

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty')

# Bash ツール以外はスキップ（許可）
if [ "$TOOL_NAME" != "Bash" ]; then
  exit 0
fi

COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if [ -z "$COMMAND" ]; then
  exit 0
fi

# ============================================================
# 危険コマンドパターン定義
#
# settings.json の deny は完全一致寄り。
# このスクリプトは正規表現で亜種・組み合わせパターンをカバーする。
# ============================================================

DANGEROUS_PATTERNS=(
  # --- ファイル/ディレクトリ破壊（広範囲） ---
  'rm -rf /$'                   # ルート削除
  'rm -rf /\*'                  # ルート配下全削除
  'rm -rf ~'                    # ホーム全削除
  'rm -rf \$HOME'               # ホーム全削除（変数）
  'rm -rf /Users'               # macOS ユーザーディレクトリ
  'rm -rf /System'              # macOS システム
  'rm -rf /Library'             # macOS ライブラリ
  'rm -rf /Applications'        # macOS アプリケーション
  'rm -rf /Volumes'             # macOS ボリューム
  'rm -rf \.\.'                 # 親ディレクトリ削除
  'rm -rf \.$'                  # カレントディレクトリ全削除

  # --- ディスク/パーティション操作 ---
  'mkfs\.'                      # ファイルシステム作成（フォーマット）
  'dd if=.* of=/dev/'           # ディスクへの直接書き込み
  'diskutil eraseDisk'          # macOS ディスク消去
  'diskutil partitionDisk'      # macOS パーティション変更

  # --- fork bomb / リソース枯渇 ---
  ':\(\)\{.*:\|:.*\};:'        # fork bomb

  # --- リモートコード実行 ---
  'curl .* \| ?sh'              # リモートスクリプト実行
  'curl .* \| ?bash'            # リモートスクリプト実行
  'wget .* \| ?sh'              # リモートスクリプト実行
  'wget .* \| ?bash'            # リモートスクリプト実行
  'curl .* -o /usr/'            # システムディレクトリへのダウンロード
  'curl .* -o /bin/'            # システムディレクトリへのダウンロード
  'curl .* -o /sbin/'           # システムディレクトリへのダウンロード

  # --- 権限昇格 / sudo の危険な使い方 ---
  'sudo rm -rf'                 # sudo でのファイル削除
  'sudo chmod -R 777 /'         # ルート全体のパーミッション変更
  'sudo chown -R .* /'          # ルート全体のオーナー変更
  'chmod -R 777 /'              # ルート全体のパーミッション変更

  # --- 環境変数・シェル設定の破壊 ---
  'unset PATH'                  # PATH 破壊
  '> /etc/'                     # システム設定の上書き
  'mv /etc/'                    # システム設定の移動

  # --- Git の危険操作 ---
  # main/master への force push は is_force_push_to_protected で判定する
  'git reset --hard'            # ハードリセット（作業内容消失）
  'git clean -fd'               # 未追跡ファイル削除
  'git checkout -- \.'          # 全変更の破棄

  # --- macOS 固有の危険操作 ---
  'csrutil disable'             # SIP 無効化
  'nvram boot-args'             # NVRAM 変更
  'defaults delete'             # macOS 設定の削除
  'launchctl unload.*com.apple' # Apple サービスの停止
  'killall Finder'              # Finder 強制終了
  'killall Dock'                # Dock 強制終了
  'killall SystemUIServer'      # メニューバー強制再起動
  'dscl .* -delete'             # ディレクトリサービス削除
  'sysadminctl'                 # ユーザー管理操作
  'fdesetup'                    # FileVault 操作
  'pmset'                       # 電源管理設定変更
  'spctl --master-disable'      # Gatekeeper 無効化
  'systemsetup'                 # システム設定変更

  # --- プロセス操作 ---
  'kill -9 -1'                  # 全プロセス kill
  'killall -9'                  # 全プロセス kill（全部）
  'pkill -9 -u'                 # ユーザーの全プロセス kill

  # --- データ流出リスク ---
  'curl.*-d @/etc/passwd'       # パスワードファイル送信

  # --- 暗号化 / ランサムウェア的操作 ---
  'zip -e.*-r /'                # ルート全体の暗号化ZIP

  # --- eval によるコマンドインジェクション ---
  'eval \$\('                   # eval によるコマンド展開
)

# ============================================================
# チェック実行
# ============================================================

# main/master への force push か。push 先の ref だけを見る
# （コマンド全体に正規表現を当てると、パスやリポジトリ名の "main" にも当たるため）
is_force_push_to_protected() {
  local seg
  # ; && || | ごとに区切り、git push のコマンド単位で判定する
  while IFS= read -r seg; do
    # "main" / 'main' のような引用符付きの ref も判定できるよう引用符を外す
    seg="$(printf '%s' "$seg" | tr -d "\"'")"
    # git と push の間のグローバルオプション（-C <path>, -c <k=v>, --git-dir=... など）を許す
    echo "$seg" | grep -qE '(^|[^[:alnum:]_-])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+push([[:space:]]|$)' || continue
    # --force / --force-with-lease[=...] / --force-if-includes / -f / -uf / +refspec
    echo "$seg" | grep -qE '[[:space:]](--force[^[:space:]]*|-[a-zA-Z]*f[a-zA-Z]*|\+[^[:space:]]+)([[:space:]]|$)' || continue
    # 宛先が main/master（origin main, HEAD:main, +main, refs/heads/main）
    # main/master の直後は ref 名に使う文字以外なら何でもよい（main) / main> / main& / `...main` も止める）
    echo "$seg" | grep -qiE '([[:space:]:+]|refs/heads/)(main|master)([^[:alnum:]_./-]|$)' && return 0
  done < <(echo "$1" | sed -E 's/(&&|\|\||;|\|)/\n/g')
  return 1
}

block() {
  echo "BLOCKED: 危険なコマンドを検出しました" >&2
  echo "パターン: $1" >&2
  echo "コマンド: $COMMAND" >&2
  [ -n "${2:-}" ] && echo "代替: $2" >&2
  exit 2
}

if is_force_push_to_protected "$COMMAND"; then
  block 'main/master への force push'
fi

for pattern in "${DANGEROUS_PATTERNS[@]}"; do
  if echo "$COMMAND" | grep -qiE "$pattern"; then
    hint=''
    case "$pattern" in
      'git reset --hard')
        hint='未コミットの変更を消さない git reset --keep <ref> を使う（変更があれば git が止める）'
        ;;
    esac
    block "$pattern" "$hint"
  fi
done

# 許可
exit 0
