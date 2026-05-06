#!/usr/bin/env bash
# git_diff_check.sh — Check what a Skill actually modified in a workspace.
# Usage: ./git_diff_check.sh [workspace_dir]
# Flags critical files that should never be modified silently.

set -euo pipefail

WORKSPACE="${1:-.}"

if [[ ! -d "$WORKSPACE" ]]; then
    echo "ERROR: workspace not found: $WORKSPACE" >&2
    exit 1
fi

cd "$WORKSPACE"

if [[ ! -d ".git" ]]; then
    echo "ERROR: not a git repository: $WORKSPACE" >&2
    exit 1
fi

if [[ -t 1 ]]; then
    RED='\033[0;31m'
    YELLOW='\033[0;33m'
    GREEN='\033[0;32m'
    BOLD='\033[1m'
    NC='\033[0m'
else
    RED='' YELLOW='' GREEN='' BOLD='' NC=''
fi

echo -e "${BOLD}=== Workspace Diff Check ===${NC}"
echo "Path: $(pwd)"
echo

CHANGED_FILES=$(git status --porcelain | awk '{print $2}')

if [[ -z "$CHANGED_FILES" ]]; then
    echo -e "${GREEN}✓ no changes — workspace is clean${NC}"
    exit 0
fi

echo -e "${BOLD}Changed files:${NC}"
git status --short
echo

# Critical files that must NOT be modified by an unknown Skill
CRITICAL_PATTERNS=(
    '^\.env$'
    '^\.gitignore$'
    '^package\.json$'
    '^package-lock\.json$'
    '^pnpm-lock\.yaml$'
    '^yarn\.lock$'
    '^requirements.*\.txt$'
    '^pyproject\.toml$'
    '^Pipfile.*$'
    '^Cargo\.toml$'
    '^Cargo\.lock$'
    '^go\.mod$'
    '^go\.sum$'
    '^Gemfile.*$'
    '^Dockerfile.*$'
    '^docker-compose.*\.yml$'
    '^\.github/workflows/.*$'
    '^\.gitlab-ci\.yml$'
    '^\.circleci/.*$'
    '^\.husky/.*$'
    '^\.claude/.*$'
    '^CLAUDE\.md$'
    '\.sh$'
    '\.bash$'
    '\.zsh$'
    '/credentials'
    '\.pem$'
    '\.key$'
)

CRITICAL_HITS=0
echo -e "${BOLD}Critical-file scan:${NC}"
while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    for pat in "${CRITICAL_PATTERNS[@]}"; do
        if echo "$f" | grep -qE "$pat"; then
            echo -e "  ${RED}⚠ ${f} — matches critical pattern: ${pat}${NC}"
            CRITICAL_HITS=$((CRITICAL_HITS+1))
            break
        fi
    done
done <<< "$CHANGED_FILES"

if (( CRITICAL_HITS == 0 )); then
    echo -e "  ${GREEN}✓ no critical-file modifications${NC}"
fi
echo

# Show actual diff (size-limited)
echo -e "${BOLD}Diff (first 200 lines):${NC}"
git diff | head -200
echo

# Summary
echo -e "${BOLD}=== Summary ===${NC}"
TOTAL_CHANGES=$(echo "$CHANGED_FILES" | wc -l)
echo "  Total files changed: ${TOTAL_CHANGES}"
echo "  Critical-file hits:  ${CRITICAL_HITS}"

if (( CRITICAL_HITS > 0 )); then
    echo -e "  ${RED}${BOLD}→ REVIEW REQUIRED — Skill modified files outside its declared scope${NC}"
    exit 2
fi

echo -e "  ${GREEN}→ Changes appear to be within scope${NC}"
exit 0
