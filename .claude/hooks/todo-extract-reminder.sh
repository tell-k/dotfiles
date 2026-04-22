#!/bin/bash
# Stop hook: セッション終了時にtodo-extract実行をリマインド
# PPIDベースで1セッション1回だけ発火

FLAG="/tmp/claude-todo-extract-${PPID}"

# 既にリマインド済みならスキップ
if [ -f "$FLAG" ]; then
    exit 0
fi

# フラグ作成（24時間で自動削除されるようtmpに置く）
touch "$FLAG"

# Claudeへフィードバック（stdoutに出力するとClaudeが読む）
cat << 'EOF'
[todo-dasu] セッション完了。このセッションの会話を分析し、タスクとして記録すべき内容があれば /todo-dasu スキルを実行してください。明らかにタスクが発生していない会話（単純な質問応答など）ではスキップしてください。
EOF
