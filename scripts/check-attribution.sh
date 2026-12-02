#!/bin/sh
# 檢查 AI agent 的署名與宣傳樣式。規則見 AGENTS.md「不標註 AI 協作」。
# 本機 hook（.githooks/commit-msg）與 CI 共用，樣式只維護在這裡。
#
# 用法：
#   check-attribution.sh msg <檔案>              檢查 commit message 檔
#   check-attribution.sh text                    從 stdin 檢查任意文字
#   check-attribution.sh commits <rev-list 參數>  逐一檢查 commit message
#   check-attribution.sh branch <名稱>           檢查 branch 名稱前綴
#   check-attribution.sh files                   檢查被禁的工具專屬指示檔
#
# 結束碼：0 通過，1 有違規，2 用法或執行錯誤。

set -u

# 以位元組比對，結果不受執行環境的語系影響。
LC_ALL=C
export LC_ALL

# 詞首與詞尾。避免工具名稱只是某個人名或單字的一部分時被誤判。
B='(^|[^[:alnum:]_])'
E='([^[:alnum:]_]|$)'

# 專門用來標註 AI 的 trailer，只比對行首，句中提到這些字樣不算。
TRAILER='^[[:space:]]*(claude-session|agent-logs-url|assisted-by|generated-by)[[:space:]]*:'

# Co-authored-by 本身是正當用法，只有指向 AI 身分時才算違規。
COAUTHOR='^[[:space:]]*co-authored-by[[:space:]]*:'
AI_EMAIL='@anthropic\.com|@openai\.com|@cursor\.com|@aider\.chat|copilot@users\.noreply\.github\.com'
AI_NAME="\\[bot\\]|${B}(claude[[:space:]]+(code|opus|sonnet|haiku|fable|mythos|[0-9])|copilot|cursor[[:space:]]*agent|codex|chatgpt|gemini|devin[[:space:]-]*ai|windsurf)${E}"

# 「Generated with …」這類 footer：行首是產生動詞，同一行又出現工具名稱。
# 行首只容許空白與 ASCII 標點，句子中間提到這類字樣不算。
FOOTER="^[[:space:][:punct:]]*(generated|created|written|authored|made)[[:space:]]+(with|by)[[:space:]]+(.*[^[:alnum:]_])?(claude|anthropic|copilot|cursor|codex|openai|chatgpt|gemini|devin|aider|windsurf|ai|llm)${E}"

# 工具宣傳連結與 session 連結。
LINK='claude\.com/claude-code|claude\.ai/code/'

ROBOT='🤖'

# 以工具名稱作前綴的 branch。
BRANCH='^(claude|codex|copilot|cursor|gemini|devin|aider)/'

# 會取代或分散 AGENTS.md 的工具專屬指示檔，任何目錄層級都算。
INSTRUCTION_FILES='(^|/)CLAUDE\.md$|(^|/)CLAUDE\.local\.md$|(^|/)\.claude/rules/|(^|/)GEMINI\.md$|(^|/)\.cursorrules$|(^|/)\.cursor/rules/|(^|/)\.windsurfrules$|(^|/)\.clinerules(/|$)|(^|/)\.github/copilot-instructions\.md$|(^|/)\.github/instructions/'

usage() {
	sed -n '5,10s/^# \{0,1\}//p' "$0" >&2
	exit 2
}

explain() {
	cat >&2 <<'EOF'

以上內容帶有 AI agent 的署名或宣傳樣式，本專案不接受。
請移除後再提交。規則見 AGENTS.md「不標註 AI 協作」。
EOF
}

# 從 stdin 讀文字。有違規時在 stderr 印出標題與違規的行，並回傳 1。
scan() {
	label=$1
	input=$(cat)
	hits=$(
		{
			printf '%s\n' "$input" | grep -iE "$TRAILER"
			printf '%s\n' "$input" | grep -iE "$COAUTHOR" | grep -iE "$AI_EMAIL|$AI_NAME"
			printf '%s\n' "$input" | grep -iE "$FOOTER"
			printf '%s\n' "$input" | grep -iE "$LINK"
			printf '%s\n' "$input" | grep -F "$ROBOT"
		} | sort -u
	)
	[ -z "$hits" ] && return 0
	printf '%s：\n' "$label" >&2
	printf '%s\n' "$hits" | sed 's/^/    /' >&2
	return 1
}

[ $# -ge 1 ] || usage

case $1 in
msg)
	[ $# -eq 2 ] || usage
	[ -r "$2" ] || { printf '讀不到檔案：%s\n' "$2" >&2; exit 2; }
	# 去掉 git 自己放進訊息檔的內容：scissors 行之後的 diff，以及註解行。
	sed -e '/^# -* >8 -*$/,$d' -e '/^#/d' "$2" | scan 'commit message' || {
		explain
		exit 1
	}
	;;
text)
	[ $# -eq 1 ] || usage
	scan '文字內容' || {
		explain
		exit 1
	}
	;;
commits)
	shift
	[ $# -ge 1 ] || usage
	revs=$(git rev-list "$@") || {
		printf '無法列出 commit：%s\n' "$*" >&2
		exit 2
	}
	status=0
	for sha in $revs; do
		git log -1 --format=%B "$sha" |
			scan "commit $(git log -1 --format='%h %s' "$sha")" || status=1
	done
	if [ "$status" -ne 0 ]; then
		explain
		exit 1
	fi
	;;
branch)
	[ $# -eq 2 ] || usage
	if printf '%s\n' "$2" | grep -qiE "$BRANCH"; then
		printf 'branch 名稱「%s」以 AI 工具名稱作前綴，本專案不接受。\n' "$2" >&2
		printf '請改用描述變更內容的名稱。規則見 AGENTS.md「不標註 AI 協作」。\n' >&2
		exit 1
	fi
	;;
files)
	[ $# -eq 1 ] || usage
	listed=$(git -c core.quotePath=false ls-files) || {
		printf '無法列出 repo 內的檔案。\n' >&2
		exit 2
	}
	found=$(printf '%s\n' "$listed" | grep -iE "$INSTRUCTION_FILES")
	if [ -n "$found" ]; then
		printf '%s\n' 'repo 內有工具專屬的指示檔：' >&2
		printf '%s\n' "$found" | sed 's/^/    /' >&2
		printf '\n給 agent 的指示只寫在 AGENTS.md。規則見 AGENTS.md「指示檔」。\n' >&2
		exit 1
	fi
	;;
*)
	usage
	;;
esac
