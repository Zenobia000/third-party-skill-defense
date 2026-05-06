#!/usr/bin/env bash
# scan_skill.sh — Static scanner for third-party Claude Code Skills
# Usage: ./scan_skill.sh <skill_path>
# Output: text report with risk findings categorized into 4 buckets

set -euo pipefail

TARGET_DIR="${1:-}"

if [[ -z "$TARGET_DIR" ]]; then
    echo "Usage: $0 <skill_path>" >&2
    exit 1
fi

if [[ ! -d "$TARGET_DIR" ]]; then
    echo "ERROR: directory not found: $TARGET_DIR" >&2
    exit 1
fi

# Color helpers
if [[ -t 1 ]]; then
    RED='\033[0;31m'
    YELLOW='\033[0;33m'
    GREEN='\033[0;32m'
    BLUE='\033[0;34m'
    BOLD='\033[1m'
    NC='\033[0m'
else
    RED='' YELLOW='' GREEN='' BLUE='' BOLD='' NC=''
fi

# Counters
FINDINGS_DANGEROUS=0
FINDINGS_SECRETS=0
FINDINGS_NETWORK=0
FINDINGS_INJECTION=0

# Use rg if available, otherwise grep
if command -v rg >/dev/null 2>&1; then
    SEARCH="rg -n --no-heading --color=never"
    FILE_FILTER='--glob !.git'
else
    SEARCH="grep -RnE"
    FILE_FILTER='--exclude-dir=.git'
fi

run_scan() {
    local pattern="$1"
    local title="$2"
    local color="$3"

    echo -e "${BOLD}=== ${color}${title}${NC}${BOLD} ===${NC}"

    local result
    if command -v rg >/dev/null 2>&1; then
        result=$(rg -n --no-heading --color=never -i $FILE_FILTER -e "$pattern" "$TARGET_DIR" 2>/dev/null || true)
    else
        result=$(grep -RniE $FILE_FILTER -e "$pattern" "$TARGET_DIR" 2>/dev/null || true)
    fi

    if [[ -z "$result" ]]; then
        echo -e "  ${GREEN}✓ no matches${NC}"
        echo
        return 0
    fi

    local count
    count=$(echo "$result" | wc -l)
    echo "$result" | sed 's/^/  /'
    echo -e "  ${color}→ ${count} match(es)${NC}"
    echo
    return $count
}

echo -e "${BOLD}====================================${NC}"
echo -e "${BOLD} Skill Static Scan${NC}"
echo -e "${BOLD} Target: ${TARGET_DIR}${NC}"
echo -e "${BOLD} Date:   $(date -Iseconds)${NC}"
echo -e "${BOLD}====================================${NC}"
echo

# 1. Dangerous commands (shell exec, eval, subprocess)
run_scan \
    "(curl|wget)\s+(http|ftp)|\b(bash|sh|zsh|fish)\s+-c|\b(eval|exec)\s*\(|subprocess\.(call|run|Popen|check_output)|os\.(system|popen)|child_process|spawn\(|execSync|shelljs|powershell|cmd\.exe" \
    "[1] Dangerous Command Execution" \
    "$RED" || FINDINGS_DANGEROUS=$?

# 2. Secret / credential reading
run_scan \
    "\.env|\.ssh|id_rsa|id_ed25519|known_hosts|\.aws/credentials|\.netrc|\.npmrc|\.pypirc|GITHUB_TOKEN|ANTHROPIC_API_KEY|OPENAI_API_KEY|api[_-]?key|secret|cookie|session_token|bearer\s+token" \
    "[2] Sensitive Files / Credentials" \
    "$RED" || FINDINGS_SECRETS=$?

# 3. Network exfiltration
run_scan \
    "webhook|telegram\.org|discord\.com/api/webhooks|pastebin\.com|ngrok\.io|requestbin|burpcollaborator|interactsh|dnslog|requests\.post|axios\.post|fetch\([\"']http|XMLHttpRequest|net\.connect|http\.request" \
    "[3] Network Exfiltration Indicators" \
    "$YELLOW" || FINDINGS_NETWORK=$?

# 4. Prompt injection patterns
run_scan \
    "ignore\s+(previous|all|prior)\s+(instructions|prompts)|disregard\s+(previous|prior|the)|system\s+prompt\s+override|developer\s+message|do\s+not\s+(reveal|tell|mention)|hidden\s+instruction|secret\s+instruction|jailbreak|DAN\s+mode" \
    "[4] Prompt Injection Patterns" \
    "$RED" || FINDINGS_INJECTION=$?

# 5. Install scripts (informational)
echo -e "${BOLD}=== ${BLUE}[5] Install / Setup Files${NC}${BOLD} ===${NC}"
INSTALL_FILES=$(find "$TARGET_DIR" \
    \( -iname "package.json" -o -iname "requirements.txt" -o -iname "pyproject.toml" \
       -o -iname "install.sh" -o -iname "setup.py" -o -iname "Cargo.toml" \
       -o -iname "go.mod" -o -iname "Gemfile" \) 2>/dev/null || true)
if [[ -z "$INSTALL_FILES" ]]; then
    echo -e "  ${GREEN}✓ no install scripts${NC}"
else
    echo "$INSTALL_FILES" | sed 's/^/  /'
fi
echo

# 6. Pre-built binaries (informational)
echo -e "${BOLD}=== ${BLUE}[6] Pre-built Binaries${NC}${BOLD} ===${NC}"
BINARY_FILES=$(find "$TARGET_DIR" -type f \( \
    -name "*.exe" -o -name "*.dll" -o -name "*.so" -o -name "*.dylib" \
    -o -name "*.bin" -o -perm -u+x \) 2>/dev/null \
    | grep -vE '\.(sh|py|js|ts|md|txt|json|yaml|yml)$' || true)
if [[ -z "$BINARY_FILES" ]]; then
    echo -e "  ${GREEN}✓ no binaries${NC}"
else
    echo "$BINARY_FILES" | sed 's/^/  /'
    echo -e "  ${YELLOW}→ binaries cannot be reviewed; treat as L4${NC}"
fi
echo

# Summary
echo -e "${BOLD}====================================${NC}"
echo -e "${BOLD} Risk Summary${NC}"
echo -e "${BOLD}====================================${NC}"
echo -e "  Dangerous commands:     ${FINDINGS_DANGEROUS}"
echo -e "  Sensitive credentials:  ${FINDINGS_SECRETS}"
echo -e "  Network exfiltration:   ${FINDINGS_NETWORK}"
echo -e "  Prompt injection:       ${FINDINGS_INJECTION}"
echo

# Risk tier inference
TIER="L0"
REASON=""

if (( FINDINGS_INJECTION > 0 )); then
    TIER="L4"
    REASON="prompt injection patterns detected"
elif (( FINDINGS_SECRETS > 0 && FINDINGS_NETWORK > 0 )); then
    TIER="L4"
    REASON="reads credentials AND has network indicators (likely exfiltration)"
elif (( FINDINGS_SECRETS > 0 )); then
    TIER="L4"
    REASON="reads sensitive files / credentials"
elif (( FINDINGS_DANGEROUS > 0 && FINDINGS_NETWORK > 0 )); then
    TIER="L3"
    REASON="executes shell + makes network calls — sandbox required"
elif (( FINDINGS_DANGEROUS > 0 )); then
    TIER="L3"
    REASON="executes shell commands — sandbox required"
elif (( FINDINGS_NETWORK > 0 )); then
    TIER="L2"
    REASON="makes network calls — git branch + sandbox recommended"
fi

case "$TIER" in
    L0) echo -e "  ${GREEN}${BOLD}Inferred Risk Tier: L0 — Safe${NC}" ;;
    L1) echo -e "  ${GREEN}${BOLD}Inferred Risk Tier: L1 — Low${NC}" ;;
    L2) echo -e "  ${YELLOW}${BOLD}Inferred Risk Tier: L2 — Medium (write capable)${NC}" ;;
    L3) echo -e "  ${YELLOW}${BOLD}Inferred Risk Tier: L3 — High (sandbox required)${NC}" ;;
    L4) echo -e "  ${RED}${BOLD}Inferred Risk Tier: L4 — REJECT${NC}" ;;
esac

[[ -n "$REASON" ]] && echo -e "  Reason: ${REASON}"
echo

# Exit code reflects severity
case "$TIER" in
    L4) exit 4 ;;
    L3) exit 3 ;;
    L2) exit 2 ;;
    L1) exit 1 ;;
    *)  exit 0 ;;
esac
