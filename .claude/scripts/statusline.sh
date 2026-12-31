#!/bin/bash
# Claude Code の statusLine。標準入力の JSON から、背景色つきの 1 行を作る (上下に 1/4 行ずつの余白つき)
#   親/フォルダ名 (ブランチ) PR | モデル 推論の強さ | コンテキスト使用率 | 5 時間枠の使用率とリセット時刻 | 7 日枠の使用率とリセット日 | 費用
# フィールド: https://code.claude.com/docs/en/statusline.md

input=$(cat)

# 存在しないフィールドは空文字にする (pr, effort, rate_limits は無いことがある)
IFS=$'\t' read -r dir model effort ctx five_pct five_reset seven_pct seven_reset cost pr_num pr_state < <(
  echo "$input" | jq -r '[
    .workspace.current_dir // .cwd // "",
    .model.display_name // "",
    .effort.level // "",
    (.context_window.used_percentage // 0 | floor),
    (.rate_limits.five_hour.used_percentage // "" | if . == "" then "" else floor end),
    .rate_limits.five_hour.resets_at // "",
    (.rate_limits.seven_day.used_percentage // "" | if . == "" then "" else floor end),
    .rate_limits.seven_day.resets_at // "",
    .cost.total_cost_usd // 0,
    .pr.number // "",
    .pr.review_state // ""
  ] | map(tostring | if . == "" then "-" else . end) | @tsv'
)
# read は連続したタブを 1 つに潰すので、空は "-" で受けてから戻す
for v in dir model effort five_pct five_reset seven_pct seven_reset pr_num pr_state; do
  # macOS の bash 3.2 は printf -v で空文字を代入できないので eval を使う
  [ "${!v}" = "-" ] && eval "$v="
done

# 背景色を 1 行の端まで敷く。途中で \033[0m を使うと背景も消えるので、文字色だけを戻す
bg=$'\033[48;5;240m' fg=$'\033[38;5;252m' dim=$'\033[38;5;249m'
cyan=$'\033[38;5;80m' yellow=$'\033[38;5;221m' green=$'\033[38;5;114m' red=$'\033[38;5;203m'
reset=$'\033[0m'

# 使用率の色: 80% 以上は赤、50% 以上は黄、それ未満は緑
pct_color() {
  if [ "$1" -ge 80 ]; then printf '%s' "$red"
  elif [ "$1" -ge 50 ]; then printf '%s' "$yellow"
  else printf '%s' "$green"; fi
}

# line は色付き、plain は幅を数えるための色なしの文字列
line="" plain=""
add() { line+="$1$2"; plain+="$2"; }

# 親ディレクトリ/フォルダ名 (例: tell-k/todomemo)
parent=${dir%/*}
add "$cyan" "${parent##*/}/${dir##*/}"
branch=$(git -C "$dir" branch --show-current 2>/dev/null)
[ -n "$branch" ] && add "$yellow" " (${branch})"
if [ -n "$pr_num" ]; then
  add "$fg" " PR #${pr_num}"
  [ -n "$pr_state" ] && add "$fg" " ${pr_state}"
fi
add "$dim" " | "
add "$fg" "$model"
[ -n "$effort" ] && add "$dim" " ${effort}"
add "$dim" " | "
add "$fg" "ctx "
add "$(pct_color "$ctx")" "${ctx}%"
if [ -n "$five_pct" ]; then
  add "$dim" " | "
  add "$fg" "5h "
  add "$(pct_color "$five_pct")" "${five_pct}%"
  [ -n "$five_reset" ] && add "$dim" " →$(date -r "$five_reset" +%H:%M)"
fi
if [ -n "$seven_pct" ]; then
  add "$dim" " | "
  add "$fg" "7d "
  add "$(pct_color "$seven_pct")" "${seven_pct}%"
  [ -n "$seven_reset" ] && add "$dim" " →$(date -r "$seven_reset" +%-m/%-d)"
fi
add "$dim" " | "
add "$yellow" "$(printf '$%.2f' "$cost")"

# 端末の幅まで空白で埋める (Claude Code が左右に足す余白の 4 桁を引く)
width=$(( ${COLUMNS:-80} - 4 ))
pad=$(( width - ${#plain} - 2 ))
[ "$pad" -lt 0 ] && pad=0 && width=$(( ${#plain} + 2 ))

# 上下に 1/4 行ずつの余白を足す。上は帯と同じ色の ▂ (下 1/4 のブロック) を並べる。
# 上 1/4 のブロック文字は無いので、下は ▆ (下 3/4) を反転表示して、上 1/4 だけ帯の色にする
printf -v fill '%*s' "$width" ''
barfg=$'\033[38;5;240m'
printf '%s%s%s\n' "$barfg" "${fill// /▂}" "$reset"
printf '%s %s%*s %s\n' "$bg" "$line" "$pad" "" "$reset"
printf '%s\033[7m%s%s\n' "$barfg" "${fill// /▆}" "$reset"
