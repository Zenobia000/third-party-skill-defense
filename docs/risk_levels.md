# 風險分級（Risk Levels）

## L0 — Safe

**條件**：純 prompt / 純文字模板，不讀檔不寫檔不執行指令

**範例**：
- `summarize-meeting-notes.md`：只接收輸入文字並 reformat
- `translate-zh-en.md`：純語言轉換 prompt

**處置**：可直接使用。

---

## L1 — Low

**條件**：只讀取專案內檔案，不寫檔不外傳

**範例**：
- 讀 `*.md` 並產生摘要
- 解析 `package.json` 列出依賴
- 統計程式碼行數

**處置**：沙箱測試後可在測試專案使用。

---

## L2 — Medium

**條件**：可寫檔（修改專案內檔案）

**範例**：
- 自動格式化器
- 重構助手
- 文件產生器

**處置**：
- 必須在 git branch 上使用
- 執行後必看 `git diff`
- 不可同時具有網路權限

---

## L3 — High

**條件**：可執行 shell command 或發網路請求

**範例**：
- 自動執行 `npm install`
- 呼叫外部 API 取資料
- 啟動本地 dev server

**處置**：
- **只能在 Docker `--network none` 沙箱跑第一次**
- 通過後可開放有限網路（白名單 endpoint）
- 不可給真 token

---

## L4 — Reject

**條件**（任一即 L4）：
- 讀取憑證 / 環境變數 / SSH key
- 將資料傳到陌生 endpoint
- 修改 deploy / CI / git config
- 安裝預編譯 binary
- 包含 prompt injection 字眼
- 要求關閉安全限制

**處置**：**直接拒絕，無例外**。
記錄到 `templates/allowlist.md` 的 Blocked 區塊。

---

## 判定流程

```
有靜態掃描結果嗎？
├─ Prompt injection 命中？  → L4
├─ 讀憑證 + 有網路？        → L4（明顯外傳）
├─ 只讀憑證？               → L4（可能是憑證收集）
├─ 執行 shell + 有網路？    → L3
├─ 只執行 shell？           → L3
├─ 只發網路請求？           → L2
├─ 只寫檔？                 → L2
├─ 只讀檔？                 → L1
└─ 都沒有？                 → L0
```

掃描器 `scripts/scan_skill.sh` 會自動推算等級並回傳對應 exit code（0=L0, 1=L1, 2=L2, 3=L3, 4=L4）。
