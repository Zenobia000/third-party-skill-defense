---
description: 對指定 Skill 執行完整六階段審查流程（來源檢查 → 掃描 → 分級 → 沙箱 → diff → 報告）
argument-hint: <skill_path>
---

# /skill-review

對 `$ARGUMENTS` 執行完整六階段 SOP，產生最終 Review Report。

## Stage 1 — 來源檢查

向使用者確認：來源 URL / 作者 / README 描述的功能。
判定：低 / 中 / 高 / 極高（極高直接拒絕）。

## Stage 2 — 靜態掃描

`bash scripts/scan_skill.sh "$ARGUMENTS"`

記錄：危險指令、敏感檔案讀取、外傳行為、prompt injection。

## Stage 3 — 權限分級

L0-L4。L4 → 跳 Stage 6 拒絕。

## Stage 4 — 沙箱測試（L1-L3 必須）

`bash scripts/sandbox_run.sh "$ARGUMENTS"`

收集：退出碼、試圖讀取的敏感路徑、試圖連線的網址、異動檔案清單。

## Stage 5 — Diff 審查

`bash scripts/git_diff_check.sh sandbox/run_<timestamp>/`

檢查是否異動 `.env`、`.gitignore`、`package.json`、`requirements.txt`、`.github/workflows/`。

## Stage 6 — 決策記錄

1. 取 `templates/skill_review_report.md` 為模板
2. 填入結果，寫入 `reports/<skill_name>_<YYYYMMDD>.md`
3. 更新 allowlist：
   - 通過 → `bash scripts/allowlist_manage.sh allow <skill_name>`
   - 拒絕 → `bash scripts/allowlist_manage.sh block <skill_name> "<reason>"`

## 輸出格式

```
## Skill Review 完成

- Skill：<name>
- 結論：✅ 允許 / ⚠️ 限制使用 / ❌ 拒絕
- 報告：reports/<skill_name>_<date>.md
- Allowlist：已更新

關鍵發現：
- ...

使用限制：
- ...
```
