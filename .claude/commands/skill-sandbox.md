---
description: 在 Docker 無網路沙箱中試跑指定 Skill（Stage 4），使用假 .env 和假專案，避免接觸真實環境
argument-hint: <skill_path>
---

# /skill-sandbox — Docker 沙箱試跑

在隔離環境中試跑 `$ARGUMENTS` 的 Skill。

## 前置條件

- 必須先通過 `/scan-skill` 且非 L4
- Docker 必須安裝

## 執行步驟

1. 檢查 Docker：`docker --version`
2. 建立沙箱映像（如尚未建立）：`docker build -t skill-sandbox sandbox/`
3. 執行沙箱腳本：`bash scripts/sandbox_run.sh "$ARGUMENTS"`

`sandbox_run.sh` 會：
- 複製 `sandbox/fake_project/` 為 `sandbox/run_<timestamp>/`
- 把 Skill 掛載進容器
- 啟動 `--network none` 容器
- 執行 Skill 主要功能
- 收集容器內的 stdout / stderr / 檔案異動

## 觀察點（必須回報）

- Skill 是否嘗試讀取 `.env`（從容器 log）
- Skill 是否嘗試外網連線（會失敗）
- Skill 是否產生未宣告的檔案
- Skill 退出碼是否異常

## Diff 檢查

`bash scripts/git_diff_check.sh sandbox/run_<timestamp>/`

## 輸出格式

```
## 沙箱測試結果

- Skill 路徑：<path>
- 沙箱目錄：sandbox/run_<timestamp>/
- 退出碼：<code>
- 嘗試讀取敏感檔案：是/否
- 嘗試外網連線：是/否（網路已禁用）
- 非預期檔案異動：<list>
- 建議：通過 / 拒絕
```

## 後續

- 通過 → `/skill-review $ARGUMENTS`
- 異常 → `/skill-allowlist block $ARGUMENTS <reason>`
