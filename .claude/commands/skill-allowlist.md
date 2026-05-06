---
description: 管理個人 Skill allowlist / blocklist — 列出、新增、移除允許或封鎖的第三方 Skill
argument-hint: <list|allow|block> [skill_name] [reason]
---

# /skill-allowlist

管理 `templates/allowlist.md` 內容。

## 用法

| 指令 | 動作 |
|---|---|
| `/skill-allowlist list` | 顯示目前 allowlist 與 blocklist |
| `/skill-allowlist allow <name> [version] [note]` | 將 Skill 加入 allowlist |
| `/skill-allowlist block <name> <reason>` | 將 Skill 加入 blocklist |
| `/skill-allowlist remove <name>` | 從 allowlist / blocklist 移除 |

## 執行邏輯

解析 `$ARGUMENTS`，呼叫：
```bash
bash scripts/allowlist_manage.sh $ARGUMENTS
```

## 輸出

顯示當前 allowlist / blocklist 表格，並提示異動結果。
