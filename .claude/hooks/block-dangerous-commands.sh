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
  'git push.*--force.*main'     # main への force push
  'git push.*--force.*master'   # master への force push
  'git push.*-f .*main'         # main への force push（短縮形）
  'git push.*-f .*master'       # master への force push（短縮形）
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

for pattern in "${DANGEROUS_PATTERNS[@]}"; do
  if echo "$COMMAND" | grep -qiE "$pattern"; then
    echo "BLOCKED: 危険なコマンドを検出しました" >&2
    echo "パターン: $pattern" >&2
    echo "コマンド: $COMMAND" >&2
    exit 2
  fi
done

# 許可
exit 0
