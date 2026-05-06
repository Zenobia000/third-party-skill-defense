# Skill Review Report

> Copy this template to `reports/<skill_name>_<YYYYMMDD>.md` and fill it in.

## 1. Basic Info

- Skill name:
- Source URL:
- Author:
- Version / commit hash:
- Review date:
- Reviewer:
- Final verdict: ✅ Allow / ⚠️ Conditional / ❌ Block

## 2. Stage 1 — Source Check

- Source tier: Low / Medium / High / Extreme
- Author signals (stars, commit history, releases, public identity):
- Functional description from README:
- Initial concerns:

## 3. Stage 2 — Static Scan

Run: `bash scripts/scan_skill.sh <path>`

| Bucket | Hits | Notes |
|---|---|---|
| Dangerous commands | | |
| Sensitive credentials | | |
| Network exfiltration | | |
| Prompt injection | | |
| Install scripts | | |
| Pre-built binaries | | |

Inferred tier from scanner: L?

## 4. Stage 3 — Permission Tier

| Capability | Required? | Risk |
|---|---|---|
| Read project files | | |
| Write project files | | |
| Network access | | |
| Shell execution | | |
| Credential read | | |
| Deploy / push | | |

Final tier: L?

## 5. Stage 4 — Sandbox Test

Run: `bash scripts/sandbox_run.sh <path>`

- Sandbox dir:
- Network: disabled (`--network none`)
- Container exit code:
- Tried to read sensitive paths: yes / no — list:
- Tried network connections: yes / no — endpoints:
- Unexpected file changes: yes / no — list:

## 6. Stage 5 — Diff Review

Run: `bash scripts/git_diff_check.sh <sandbox_dir>`

- Total files changed:
- Critical-file modifications: yes / no — list:
- Modifications outside declared scope: yes / no — list:

## 7. Stage 6 — Decision

- Verdict: ✅ Allow / ⚠️ Conditional / ❌ Block
- Reason:
- Usage restrictions (if conditional):
  - Permitted scope (folders, repos):
  - Token policy:
  - Network policy:
- Allowlist update: `bash scripts/allowlist_manage.sh allow <name> <version> "<note>"`
                   or `bash scripts/allowlist_manage.sh block <name> "<reason>"`

## 8. Reviewer Notes

Anything else worth recording for future review.
