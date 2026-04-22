#!/bin/bash
# Tracery MCP ツール利用レポート
# ~/.claude/tracery-usage/tracery-usage.jsonl を集計してレポートを生成する
#
# 使い方:
#   tracery-usage-report.sh                      # 全期間サマリー
#   tracery-usage-report.sh --detail             # 指示→ツール呼び出し対応表示
#   tracery-usage-report.sh --detail --session abc123  # 特定セッションの詳細
#   tracery-usage-report.sh --today              # 今日のみ
#   tracery-usage-report.sh --since 2026-03-01   # 指定日以降
#   tracery-usage-report.sh --project my-project # プロジェクト絞り込み
#   tracery-usage-report.sh --session abc123     # セッション絞り込み（前方一致）
#   tracery-usage-report.sh --writes-only        # 書き込み操作のみ
#   tracery-usage-report.sh --timeline           # 時系列タイムライン表示

set -euo pipefail

LOG_FILE="${HOME}/.claude/tracery-usage/tracery-usage.jsonl"
PROJECTS_DIR="${HOME}/.claude/projects"

if [ ! -f "$LOG_FILE" ]; then
  echo "ログファイルが見つかりません: ${LOG_FILE}"
  echo "Tracery MCPツール使用後に再度お試しください。"
  exit 0
fi

# 引数パース
SINCE=""
PROJECT_FILTER=""
SESSION_FILTER=""
WRITES_ONLY=false
TIMELINE=false
DETAIL=false
TODAY=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --since) SINCE="$2"; shift 2 ;;
    --project) PROJECT_FILTER="$2"; shift 2 ;;
    --session) SESSION_FILTER="$2"; shift 2 ;;
    --writes-only) WRITES_ONLY=true; shift ;;
    --timeline) TIMELINE=true; shift ;;
    --detail) DETAIL=true; shift ;;
    --today) TODAY=true; shift ;;
    *) echo "不明なオプション: $1"; exit 1 ;;
  esac
done

if [ "$TODAY" = true ]; then
  SINCE=$(date '+%Y-%m-%d')
fi

# フィルター構築
build_filter() {
  local filter="."
  if [ -n "$SINCE" ]; then
    filter="${filter} | select(.timestamp >= \"${SINCE}\")"
  fi
  if [ -n "$PROJECT_FILTER" ]; then
    filter="${filter} | select(.project | contains(\"${PROJECT_FILTER}\"))"
  fi
  if [ -n "$SESSION_FILTER" ]; then
    filter="${filter} | select(.session_id | startswith(\"${SESSION_FILTER}\"))"
  fi
  if [ "$WRITES_ONLY" = true ]; then
    filter="${filter} | select(.is_write == true)"
  fi
  echo "$filter"
}

FILTER=$(build_filter)

# フィルター適用したデータを一時ファイルに
TMPFILE=$(mktemp)
TMPFILE2=$(mktemp)
trap 'rm -f "$TMPFILE" "$TMPFILE2"' EXIT
jq -c "$FILTER" "$LOG_FILE" > "$TMPFILE" 2>/dev/null || true

TOTAL=$(wc -l < "$TMPFILE" | tr -d ' ')

if [ "$TOTAL" -eq 0 ]; then
  echo "条件に一致するログがありません。"
  exit 0
fi

# project_path からtranscriptディレクトリ名を生成
encode_project_path() {
  echo "$1" | sed 's/[\/._]/-/g'
}

# セッションIDからtranscriptファイルを探す
find_transcript() {
  local sid="$1"
  local proj_path="$2"

  # まずproject_pathからエンコードされたディレクトリ名を推測
  local encoded
  encoded=$(encode_project_path "$proj_path")
  local candidate="${PROJECTS_DIR}/${encoded}/${sid}.jsonl"
  if [ -f "$candidate" ]; then
    echo "$candidate"
    return
  fi

  # 見つからなければfindで検索
  find "$PROJECTS_DIR" -name "${sid}.jsonl" -type f 2>/dev/null | head -1
}

# transcriptからユーザー指示とtraceryツール呼び出しを時系列抽出
extract_instruction_tool_pairs() {
  local transcript_file="$1"

  # transcriptから「ユーザーの指示テキスト」と「traceryツール呼び出し」を時系列で抽出
  # 出力: TAB区切りで kind\tts\tdetail
  #   USER\t{timestamp}\t{指示テキスト先頭120文字}
  #   TOOL\t{timestamp}\t{操作名}\t{対象名}\t{W/R}
  jq -r '
    if .type == "user" and .userType == "external" then
      (.message.content |
        if type == "string" then .
        elif type == "array" then
          [.[] | select(.type == "text")] | .[0].text // null
        else null end
      ) as $text |
      if $text != null and ($text | test("^<(local-command|command-name|system)") | not) then
        # システム的なメッセージを分かりやすく変換
        ($text | gsub("\n"; " ")) as $clean |
        (if ($clean | test("^This session is being continued")) then
          "(コンテキスト復元からの継続)"
        elif ($clean | test("^<task-notification>")) then
          "(タスク通知からの自動処理)"
        elif ($clean | test("Base directory for this skill:")) then
          # スキル呼び出し: スキル説明部分（# 以降）を抽出
          ($clean | capture("# (?<desc>.{1,80})") | .desc) // ($clean | .[0:120])
        else
          $clean | .[0:120]
        end) as $display |
        "USER\t" + .timestamp + "\t" + $display
      else empty end
    elif .type == "assistant" then
      .timestamp as $ts |
      .message.content[]? |
      select(.type == "tool_use" and (.name | test("tracery"))) |
      (.name | sub("^mcp__(plugin_[a-z_]+)?tracery__"; "")) as $op |
      (if ($op | test("^(create|update|delete)")) then "W" else "R" end) as $wr |
      (.input |
        if .title then .title
        elif .name then .name
        elif .query then .query
        elif .page_id then "ID:" + (.page_id | tostring)
        elif .term_id then "ID:" + (.term_id | tostring)
        elif .table_id then "ID:" + (.table_id | tostring)
        else "-" end
      ) as $target |
      "TOOL\t" + $ts + "\t" + $op + "\t" + $target + "\t" + $wr
    else empty end
  ' < "$transcript_file" 2>/dev/null
}

# ==================== 詳細モード ====================
if [ "$DETAIL" = true ]; then
  echo "# Tracery ツール利用詳細（指示→ツール対応）"
  echo ""

  # セッションごとに処理（session_idでユニーク化、最初のproject/project_pathを使用）
  jq -r '[.session_id, .project, .project_path] | @tsv' "$TMPFILE" | awk -F'\t' '!seen[$1]++ {print}' | while IFS=$'\t' read -r SID PROJ PROJ_PATH; do
    SHORT_SID=$(echo "$SID" | cut -c1-12)
    echo "---"
    echo ""
    echo "## セッション: ${SHORT_SID}... (${PROJ})"
    echo ""

    # transcriptファイルを探す
    TRANSCRIPT=$(find_transcript "$SID" "$PROJ_PATH")

    if [ -z "$TRANSCRIPT" ] || [ ! -f "$TRANSCRIPT" ]; then
      echo "*transcriptファイルが見つかりません*"
      echo ""
      # transcriptなしでもログからタイムラインは出せる
      echo "| 時刻 | 操作 | 対象 | 書込 |"
      echo "|------|------|------|------|"
      jq -r "select(.session_id == \"${SID}\") | [.timestamp, .operation, .target_name, (if .is_write then \"W\" else \"R\" end)] | @tsv" "$TMPFILE" | while IFS=$'\t' read -r TS OP TN WR; do
        echo "| ${TS} | ${OP} | ${TN} | ${WR} |"
      done
      echo ""
      continue
    fi

    # transcriptからペアを抽出して一時ファイルに
    extract_instruction_tool_pairs "$TRANSCRIPT" > "$TMPFILE2"

    # ユーザー指示→ツール呼び出しのグルーピング表示
    CURRENT_INSTRUCTION=""
    IN_TOOL_TABLE=false

    while IFS=$'\t' read -r KIND TS REST; do
      case "$KIND" in
        USER)
          # テーブルが開いていたら閉じる
          if [ "$IN_TOOL_TABLE" = true ]; then
            echo ""
            IN_TOOL_TABLE=false
          fi
          CURRENT_INSTRUCTION="$REST"
          ;;
        TOOL)
          OP=$(echo "$REST" | cut -f1)
          TARGET=$(echo "$REST" | cut -f2)
          WR=$(echo "$REST" | cut -f3)

          # 最初のツール呼び出しの前に指示を表示
          if [ "$IN_TOOL_TABLE" = false ]; then
            if [ -n "$CURRENT_INSTRUCTION" ]; then
              echo "### 指示: ${CURRENT_INSTRUCTION}"
            else
              echo "### 指示: *(セッション開始前の自動処理)*"
            fi
            echo ""
            echo "| 時刻 | 操作 | 対象 | 書込 |"
            echo "|------|------|------|------|"
            IN_TOOL_TABLE=true
          fi
          echo "| ${TS} | ${OP} | ${TARGET} | ${WR} |"
          ;;
      esac
    done < "$TMPFILE2"

    # 最後のテーブルを閉じる
    if [ "$IN_TOOL_TABLE" = true ]; then
      echo ""
    fi
    echo ""

  done
  exit 0
fi

# ==================== タイムラインモード ====================
if [ "$TIMELINE" = true ]; then
  echo "# Tracery ツール利用タイムライン"
  echo ""
  if [ -n "$SESSION_FILTER" ]; then
    echo "セッション: ${SESSION_FILTER}..."
  fi
  if [ -n "$PROJECT_FILTER" ]; then
    echo "プロジェクト: ${PROJECT_FILTER}"
  fi
  echo ""
  echo "| 時刻 | 操作 | 種別 | 対象 | 書込 | プロジェクト |"
  echo "|------|------|------|------|------|-------------|"
  jq -r '[.timestamp, .operation, .target_type, .target_name, (if .is_write then "W" else "R" end), .project] | @tsv' "$TMPFILE" | while IFS=$'\t' read -r TS OP TT TN WR PROJ; do
    echo "| ${TS} | ${OP} | ${TT} | ${TN} | ${WR} | ${PROJ} |"
  done
  exit 0
fi

# ==================== サマリーモード ====================
echo "# Tracery MCP ツール利用レポート"
echo ""
echo "- ログファイル: ${LOG_FILE}"
echo "- 総呼び出し数: ${TOTAL}"
WRITE_COUNT=$(jq 'select(.is_write == true)' "$TMPFILE" | jq -s 'length')
READ_COUNT=$((TOTAL - WRITE_COUNT))
echo "- 書き込み操作: ${WRITE_COUNT}"
echo "- 読み取り操作: ${READ_COUNT}"
if [ -n "$SINCE" ]; then
  echo "- 対象期間: ${SINCE} 以降"
fi
echo ""

# プロジェクト別集計
echo "## プロジェクト別"
echo ""
echo "| プロジェクト | 呼び出し数 | 書込数 | 読取数 |"
echo "|-------------|-----------|--------|--------|"
jq -r '.project' "$TMPFILE" | sort | uniq | while read -r PROJ; do
  P_TOTAL=$(jq -r "select(.project == \"${PROJ}\") | .project" "$TMPFILE" | wc -l | tr -d ' ')
  P_WRITE=$(jq "select(.project == \"${PROJ}\" and .is_write == true)" "$TMPFILE" | jq -s 'length')
  P_READ=$((P_TOTAL - P_WRITE))
  echo "| ${PROJ} | ${P_TOTAL} | ${P_WRITE} | ${P_READ} |"
done
echo ""

# 操作別集計
echo "## 操作別"
echo ""
echo "| 操作 | 呼び出し数 | 書込 |"
echo "|------|-----------|------|"
jq -r '[.operation, (if .is_write then "W" else "R" end)] | @tsv' "$TMPFILE" | sort | uniq -c | sort -rn | while read -r COUNT OP WR; do
  echo "| ${OP} | ${COUNT} | ${WR} |"
done
echo ""

# 対象種別集計
echo "## 対象種別"
echo ""
echo "| 種別 | 呼び出し数 |"
echo "|------|-----------|"
jq -r '.target_type' "$TMPFILE" | sort | uniq -c | sort -rn | while read -r COUNT TT; do
  echo "| ${TT} | ${COUNT} |"
done
echo ""

# セッション別集計
echo "## セッション別"
echo ""
echo "| セッションID | プロジェクト | 呼び出し数 | 書込数 | 期間 |"
echo "|-------------|-------------|-----------|--------|------|"
jq -r '.session_id' "$TMPFILE" | sort -u | while read -r SID; do
  S_TOTAL=$(jq -r "select(.session_id == \"${SID}\") | .session_id" "$TMPFILE" | wc -l | tr -d ' ')
  S_WRITE=$(jq "select(.session_id == \"${SID}\" and .is_write == true)" "$TMPFILE" | jq -s 'length')
  S_PROJ=$(jq -r "select(.session_id == \"${SID}\") | .project" "$TMPFILE" | sort -u | head -1)
  S_FIRST=$(jq -r "select(.session_id == \"${SID}\") | .timestamp" "$TMPFILE" | head -1)
  S_LAST=$(jq -r "select(.session_id == \"${SID}\") | .timestamp" "$TMPFILE" | tail -1)
  SHORT_SID=$(echo "$SID" | cut -c1-12)
  echo "| ${SHORT_SID}... | ${S_PROJ} | ${S_TOTAL} | ${S_WRITE} | ${S_FIRST} 〜 ${S_LAST} |"
done
echo ""

# 書き込み操作の詳細（直近20件）
if [ "$WRITE_COUNT" -gt 0 ]; then
  echo "## 直近の書き込み操作（最新20件）"
  echo ""
  echo "| 時刻 | プロジェクト | 操作 | 対象 |"
  echo "|------|-------------|------|------|"
  jq -r 'select(.is_write == true) | [.timestamp, .project, .operation, .target_name] | @tsv' "$TMPFILE" | tail -20 | while IFS=$'\t' read -r TS PROJ OP TN; do
    echo "| ${TS} | ${PROJ} | ${OP} | ${TN} |"
  done
  echo ""
fi

echo ""
echo "*詳細（指示→ツール対応）を確認するには \`--detail\` オプションを使用してください*"
