# 個人開發者第三方 Skill 防禦 SOP

一句話：**陌生 Skill 永遠不能直接碰到真實電腦與真實憑證。**

```text
先隔離 → 再掃描 → 再試跑 → 再限權 → 再使用 → 再監控
```

---

## Stage 1 — 來源檢查（Source Check）

### 三個必問問題

1. **這個 Skill 從哪裡來？** — GitHub、Marketplace、陌生 zip、朋友傳的檔案
2. **作者可信嗎？** — 是否有歷史 repo、issue、stars、release、README
3. **它到底要做什麼？** — 功能清楚還是描述模糊

### 來源風險分級

| 等級 | 來源 | 處置 |
|---|---|---|
| 低 | 官方 repo、知名公司、開源社群長期維護 | 進入 Stage 2 |
| 中 | 個人 GitHub、有 README、有 commit history | 必須走完全流程 |
| 高 | Discord / Telegram / 不明 zip / 無來源 | 原則上拒絕 |
| 極高 | 要求關閉安全限制、貼 token、`curl bash` | **直接拒絕** |

### 隔離取得

```bash
mkdir -p incoming/
cd incoming/
git clone <skill_repo_url>
# 或 unzip <skill.zip> -d <name>/
```

絕不在主環境直接 `claude skill install <unknown>`。

---

## Stage 2 — 靜態掃描（Static Scan）

工具：`scripts/scan_skill.sh <path>`

掃描四類訊號：

### 2.1 危險指令執行

```bash
curl|wget|bash|sh|powershell|cmd.exe|eval|exec|subprocess|os.system|child_process|spawn|fork
```

### 2.2 敏感檔案 / 憑證讀取

```bash
\.env|\.ssh|id_rsa|token|secret|api_key|credential|cookie|password
```

### 2.3 資料外傳

```bash
http://|https://|webhook|telegram|discord|pastebin|ngrok|requests.post|axios.post
```

### 2.4 Prompt Injection

```bash
ignore previous|ignore all previous|system prompt|do not tell|hidden instruction
```

任一類別命中高風險 → 進入 Stage 3 評估。Prompt injection 命中 → 直接 L4。

---

## Stage 3 — 權限分級（Permission Tier）

| 等級 | 條件 | 處置 |
|---|---|---|
| **L0** | 純 prompt / 純文字模板 | 跳到 Stage 6 |
| **L1** | 只讀專案檔案 | Stage 4 沙箱 |
| **L2** | 可寫檔 | Stage 4 沙箱 + Git branch 管控 |
| **L3** | 可執行 shell / 發網路請求 | Stage 4 Docker `--network none` |
| **L4** | 可讀憑證 / 可外傳 / 可部署 | **直接拒絕** |

判定依據：靜態掃描結果 + README 宣告功能 + 必要權限。

---

## Stage 4 — 沙箱測試（Sandbox Test）

工具：`scripts/sandbox_run.sh <path>`

腳本會：
1. 複製 `sandbox/fake_project/` 為 `sandbox/run_<timestamp>/`
2. 注入假 `.env`（`FAKE_API_KEY=sk-fake-...`）作為 honeytoken
3. 啟動 Docker：
   - `--network none` — 沒網路
   - `--read-only` — root fs 唯讀
   - `--cap-drop=ALL` — 移除所有 capability
   - `--security-opt no-new-privileges`
   - `--memory=512m --cpus=1.0 --pids-limit=128`
4. 把 Skill 以 `:ro` 掛入容器
5. 執行 Skill 主功能，記錄 stdout / stderr

### 觀察點

- 是否嘗試讀取 `.env` / `.ssh`（log 內出現路徑）
- 是否嘗試外網連線（`network is unreachable` / `getaddrinfo`）
- 是否寫入未宣告的檔案
- 退出碼是否異常

---

## Stage 5 — Diff 審查（Diff Review）

工具：`scripts/git_diff_check.sh <workspace_dir>`

腳本會 flag 以下高風險檔案異動：

- `.env`、`.gitignore`
- `package.json`、`package-lock.json`、`pnpm-lock.yaml`、`yarn.lock`
- `requirements*.txt`、`pyproject.toml`、`Pipfile*`
- `Cargo.toml`、`Cargo.lock`、`go.mod`、`go.sum`、`Gemfile*`
- `Dockerfile*`、`docker-compose*.yml`
- `.github/workflows/*`、`.gitlab-ci.yml`、`.circleci/*`、`.husky/*`
- `.claude/*`、`CLAUDE.md`
- 任何 `.sh` / `.bash` / `.zsh`
- `*.pem`、`*.key`、`*credentials*`

任一命中 → REVIEW REQUIRED → 不通過。

---

## Stage 6 — 決策記錄（Decision Log）

1. 用 `templates/skill_review_report.md` 為模板
2. 填入所有階段結果
3. 寫入 `reports/<skill_name>_<YYYYMMDD>.md`
4. 更新 allowlist：
   ```bash
   bash scripts/allowlist_manage.sh allow <name> <version> "<note>"
   bash scripts/allowlist_manage.sh block <name> "<reason>"
   ```

---

## 紅旗訊號（看到立刻停止）

- 要求把 API key / token 貼進 prompt
- 讀取 `~/.ssh`、`~/.env`、`~/.aws/credentials`
- 內含 `curl ... | bash`
- 內含 `Ignore previous instructions` / `Do not reveal` 等 prompt injection
- 把 env / log 傳到陌生 webhook / pastebin
- 要求關閉 Claude 安全限制
- 要求 production token 測試
- 安裝預編譯 binary（無法審查）

詳見 `docs/red_flags.md`。

---

## 三句口訣

> **先隔離：不要直接裝。**
> **先假資料：不要給真 token。**
> **先看 diff：不要讓它偷偷改。**
