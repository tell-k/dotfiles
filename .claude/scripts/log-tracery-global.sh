#!/bin/bash
# Tracery MCP ツール利用のグローバルログ記録
# PostToolUse hookから呼び出される
# stdinからHook入力JSON（session_id, tool_name, tool_input, tool_output, cwd）を読み取り、
# ~/.claude/tracery-usage/tracery-usage.jsonl にJSONL形式で追記する

set -euo pipefail

INPUT=$(cat)

TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // "unknown"')

# tracery系ツール以外は無視
case "$TOOL_NAME" in
  mcp__tracery__*|mcp__plugin_*tracery__*)
    ;;
  *)
    exit 0
    ;;
esac
TOOL_INPUT=$(echo "$INPUT" | jq -c '.tool_input // {}')
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // "unknown"')
CWD=$(echo "$INPUT" | jq -r '.cwd // "."')
TIMESTAMP=$(date '+%Y-%m-%dT%H:%M:%S')

LOG_DIR="${HOME}/.claude/tracery-usage"
LOG_FILE="${LOG_DIR}/tracery-usage.jsonl"
mkdir -p "$LOG_DIR"

# プロジェクト名をcwdから推定（最後の2階層）
PROJECT=$(echo "$CWD" | awk -F'/' '{print $(NF-1)"/"$NF}')

# 操作名を抽出（mcp__tracery__create_page → create_page, mcp__plugin_rev_tracery__create_page → create_page）
OPERATION=$(echo "$TOOL_NAME" | sed -E 's/^mcp__(plugin_[a-z_]+)?tracery__//')

# 対象種別と対象名を判定
TARGET_TYPE=""
TARGET_NAME=""
IS_WRITE=false
KEY_PARAMS="{}"

case "$OPERATION" in
  create_page)
    TARGET_TYPE="page"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.title // "不明"')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{page_category_id: .page_category_id, title: .title}')
    ;;
  update_page)
    TARGET_TYPE="page"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.title // ("ID:" + (.page_id // "不明" | tostring))')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{page_id: .page_id, title: .title}')
    ;;
  get_page)
    TARGET_TYPE="page"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '"ID:" + (.page_id // "不明" | tostring)')
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{page_id: .page_id}')
    ;;
  list_pages)
    TARGET_TYPE="page"
    TARGET_NAME="一覧"
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{page_category_id: .page_category_id}')
    ;;
  delete_page)
    TARGET_TYPE="page"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '"ID:" + (.page_id // "不明" | tostring)')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{page_id: .page_id}')
    ;;
  create_term)
    TARGET_TYPE="term"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.name // "不明"')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{term_category_id: .term_category_id, name: .name}')
    ;;
  update_term)
    TARGET_TYPE="term"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.name // ("ID:" + (.term_id // "不明" | tostring))')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{term_id: .term_id, name: .name}')
    ;;
  get_term|list_terms)
    TARGET_TYPE="term"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.term_id // .term_category_id // "一覧" | tostring')
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '.')
    ;;
  delete_term)
    TARGET_TYPE="term"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '"ID:" + (.term_id // "不明" | tostring)')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{term_id: .term_id}')
    ;;
  create_table)
    TARGET_TYPE="table"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.name // "不明"')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{database_id: .database_id, name: .name}')
    ;;
  update_table)
    TARGET_TYPE="table"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.name // ("ID:" + (.table_id // "不明" | tostring))')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{table_id: .table_id, name: .name}')
    ;;
  create_column)
    TARGET_TYPE="column"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.name // "不明"')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{table_id: .table_id, name: .name, data_type: .data_type}')
    ;;
  update_column)
    TARGET_TYPE="column"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.name // ("ID:" + (.column_id // "不明" | tostring))')
    IS_WRITE=true
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{column_id: .column_id, name: .name}')
    ;;
  search_text)
    TARGET_TYPE="search"
    TARGET_NAME=$(echo "$TOOL_INPUT" | jq -r '.query // "不明"')
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '{query: .query}')
    ;;
  *)
    TARGET_TYPE="other"
    TARGET_NAME="$OPERATION"
    KEY_PARAMS=$(echo "$TOOL_INPUT" | jq -c '.' | head -c 500)
    ;;
esac

# JSONL形式で追記
jq -n -c \
  --arg ts "$TIMESTAMP" \
  --arg sid "$SESSION_ID" \
  --arg proj "$PROJECT" \
  --arg proj_path "$CWD" \
  --arg tool "$TOOL_NAME" \
  --arg op "$OPERATION" \
  --arg tt "$TARGET_TYPE" \
  --arg tn "$TARGET_NAME" \
  --argjson iw "$IS_WRITE" \
  --argjson kp "$KEY_PARAMS" \
  '{timestamp: $ts, session_id: $sid, project: $proj, project_path: $proj_path, tool: $tool, operation: $op, target_type: $tt, target_name: $tn, is_write: $iw, params: $kp}' \
  >> "$LOG_FILE"

exit 0
