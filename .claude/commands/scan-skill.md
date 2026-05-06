---
description: 對指定路徑的第三方 Skill 執行靜態掃描（Stage 2），檢查危險指令、憑證讀取、資料外傳、prompt injection 四類訊號
argument-hint: <skill_path>
---

# /scan-skill — 靜態掃描

對 `$ARGUMENTS` 路徑下的 Skill 進行靜態掃描。

## 執行步驟

1. **驗證路徑存在**：
   ```bash
   test -d "$ARGUMENTS" && echo "OK: $ARGUMENTS exists" || echo "ERROR: path not found"
   ```

2. **執行掃描腳本**：
   ```bash
   bash scripts/scan_skill.sh "$ARGUMENTS"
   ```

3. **解讀掃描結果**，將發現分類為：
   - 🟢 **L0-L1**：純文字 / 只讀
   - 🟡 **L2**：寫檔操作
   - 🟠 **L3**：shell 執行 / 網路請求（需要沙箱）
   - 🔴 **L4**：憑證讀取 / 資料外傳 / prompt injection（**拒絕**）

4. **輸出格式**：
   ```
   ## 掃描摘要

   - Skill 路徑：<path>
   - 風險等級：L?
   - 高風險發現：
     - <檔案>:<行號> — <匹配內容> — <原因>
   - 建議動作：
     - 通過 → /skill-sandbox <path>
     - 拒絕 → 說明原因
   ```

5. **如果發現 L4 訊號**：
   - 立即停止
   - 列出所有 L4 觸發點
   - 建議使用者拒絕此 Skill

## 後續

- 通過 L0-L3 → 接著執行 `/skill-sandbox $ARGUMENTS`
- 標記 L4 → 接著執行 `/skill-allowlist block $ARGUMENTS <reason>`
