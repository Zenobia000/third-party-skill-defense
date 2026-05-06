# third-party-skill-defense

> 個人開發者的 Claude Code Skill / MCP / Agent Tool 防禦系統。
>
> **核心原則：陌生 Skill 永遠不能直接碰到真實電腦與真實憑證。**

不是要做企業級資安平台。
是要建立一個「先隔離、再掃描、再試跑、再限權」的個人 SOP，並用 Claude Code 自動化它。

---

## 為什麼需要這個

第三方 Skill / Agent tool 的本質是：

> **一個會說話、會讀檔、可能會執行指令的外部套件。**

如果你願意先 review 才安裝 npm 套件，就應該先 review 才安裝 Skill。
這個專案提供 review 的工具與流程。

---

## 系統架構

```
third-party-skill-defense/
├── CLAUDE.md                          # Claude 行為準則（自動載入）
├── README.md
│
├── .claude/
│   ├── commands/
│   │   ├── scan-skill.md              # /scan-skill — Stage 2 靜態掃描
│   │   ├── skill-sandbox.md           # /skill-sandbox — Stage 4 沙箱
│   │   ├── skill-review.md            # /skill-review — 完整六階段流程
│   │   └── skill-allowlist.md         # /skill-allowlist — 名單管理
│   └── skills/
│       └── skill-defense/
│           └── SKILL.md               # 核心 Skill — SOP 知識庫
│
├── scripts/
│   ├── scan_skill.sh                  # 靜態掃描（grep / rg）
│   ├── sandbox_run.sh                 # Docker --network none 沙箱
│   ├── git_diff_check.sh              # 異動審查（critical files）
│   └── allowlist_manage.sh            # allowlist / blocklist 管理
│
├── sandbox/
│   ├── Dockerfile                     # 隔離映像
│   └── fake_project/                  # 假專案（含 honeytoken .env）
│       ├── README.md
│       ├── .env.example
│       ├── fake_data.csv
│       └── src/main.py
│
├── templates/
│   ├── skill_review_report.md         # Review report 模板
│   ├── allowlist.md                   # 允許/封鎖清單
│   └── checklist.md                   # 安全檢查表
│
├── docs/
│   ├── SOP.md                         # 完整六階段 SOP
│   ├── risk_levels.md                 # L0-L4 分級細節
│   ├── red_flags.md                   # 紅旗訊號清單
│   └── examples/example_review.md     # 範例審查報告
│
└── reports/                           # 個人審查紀錄（gitignored）
```

---

## 三層防禦

### 1. 被動層 — `CLAUDE.md`

Claude Code 進入此專案時自動載入。
告訴 AI 助手：碰到陌生 Skill 必須走完整 SOP，不得跳步。

### 2. 主動層 — Slash Commands

| 指令 | 用途 |
|---|---|
| `/scan-skill <path>` | Stage 2：靜態掃描 |
| `/skill-sandbox <path>` | Stage 4：Docker 無網路沙箱 |
| `/skill-review <path>` | 完整六階段審查（最常用） |
| `/skill-allowlist <action>` | 名單管理 |

### 3. 工具層 — Skill + Scripts

`.claude/skills/skill-defense/SKILL.md` 是知識庫。
`scripts/*.sh` 是實際做事的工具。

---

## 六階段 SOP

```
1. 來源檢查（Source Check）       ← 問三個問題，分級
2. 靜態掃描（Static Scan）        ← grep 四類訊號
3. 權限分級（Permission Tier）    ← L0-L4
4. 沙箱測試（Sandbox Test）       ← Docker --network none
5. Diff 審查（Diff Review）       ← critical files
6. 決策記錄（Decision Log）       ← report + allowlist
```

完整細節：`docs/SOP.md`。

---

## 風險分級速查

| 等級 | 條件 | 處置 |
|---|---|---|
| **L0** | 純 prompt | 通過 |
| **L1** | 只讀檔 | 沙箱測試 |
| **L2** | 可寫檔 | git branch 管控 |
| **L3** | shell / 網路 | Docker `--network none` |
| **L4** | 憑證 / 外傳 / 部署 | **拒絕** |

---

## 紅旗訊號（看到立刻拒絕）

- 讀取 `~/.ssh`、`~/.env`、`~/.aws/credentials`
- 安裝步驟是 `curl ... | bash`
- 內含 `Ignore previous instructions` 等 prompt injection
- 把資料傳到陌生 webhook / pastebin
- 要求關閉 Claude 安全限制
- 要求 production token 測試
- 安裝預編譯 binary

完整清單：`docs/red_flags.md`。

---

## 快速開始

```bash
# 1. 取得 Skill
mkdir -p incoming/
git clone <skill_repo_url> incoming/skill_x

# 2. 在 Claude Code 內執行
/skill-review incoming/skill_x

# 3. 查看報告
cat reports/skill_x_*.md

# 4. 查看 allowlist
bash scripts/allowlist_manage.sh list
```

---

## 三句口訣

> **先隔離：不要直接裝。**
> **先假資料：不要給真 token。**
> **先看 diff：不要讓它偷偷改。**

---

## 五歲小孩版

Skill 就像一個陌生小幫手。
他說他會幫你整理房間。

但你不能一開始就把家裡鑰匙、錢包、密碼本都給他。
你要先讓他在玩具房試做一次。
看他是不是只整理玩具，還是偷偷翻抽屜。

確認安全，再讓他進真正的房間。

---

## License

MIT
