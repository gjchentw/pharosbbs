# AGENTS.md

本檔是本專案給所有 AI agent 的唯一指示來源，規則對人類貢獻者同樣適用。

## 指示檔

- 給 agent 的指示只寫在 `AGENTS.md`，子目錄可以有自己的 `AGENTS.md`。
- 不得新增工具專屬的指示檔，例如 `CLAUDE.md`、`.claude/rules/`、`GEMINI.md`、`.cursorrules`、`.github/copilot-instructions.md`。有些工具一旦找到自己的專屬指示檔，就不再讀取本檔，所有規則會無聲失效。CI 會檢查。

## 不標註 AI 協作

本專案整體就是 AI 協作的產物，README 已經載明，所以不逐筆標註，也不在任何地方替特定 AI agent 宣傳。

- 不得把 AI agent 列為作者或協作者。不加 `Co-Authored-By`、`Claude-Session`、`Agent-Logs-Url`、`Assisted-by`、`Generated-by` 這類 trailer，不加「Generated with …」這類 footer、工具連結、session 連結或 🤖。工具預設會自動加上的也算，提交前移除。
- 適用於所有會留下紀錄的文字：commit message、PR 標題與內文、issue／PR／review 留言、branch 與 tag 名稱、release notes、程式碼註解與文件。branch 名稱不得以工具名稱作前綴，例如 `claude/`、`codex/`。
- 以環境既有的 git 身分提交。不得用 `--author`、`-c user.name=…`、`-c user.email=…` 或 `GIT_AUTHOR_*`、`GIT_COMMITTER_*` 把身分改成 agent 或 bot。
- 禁的是署名與宣傳，不是主題。變更本身涉及 agent 設定或 AI 功能時，如實寫出檔名、工具與模型名稱。
- 人類之間的 `Co-authored-by` 不受影響。

### 檢查與修正

- 第一次 commit 前確認本機 hook 已啟用：`git config core.hooksPath` 應為 `.githooks`，不是的話執行 `git config core.hooksPath .githooks`。
- 本機 hook 與 CI 都呼叫 `scripts/check-attribution.sh`。檢查沒過就修正內容，不得用 `--no-verify` 略過。
- 發現既有違規時：尚未 push 的 commit 自行修正訊息；已經 push 的停下來回報，由維護者決定，不得自行 force push。
