#!/usr/bin/env bash
# allowlist_manage.sh — Manage personal Skill allowlist / blocklist.
# Usage:
#   ./allowlist_manage.sh list
#   ./allowlist_manage.sh allow <name> [version] [note]
#   ./allowlist_manage.sh block <name> <reason>
#   ./allowlist_manage.sh remove <name>

set -euo pipefail

PROJECT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
ALLOWLIST_FILE="${PROJECT_ROOT}/allowlist.md"
ALLOWLIST_TEMPLATE="${PROJECT_ROOT}/templates/allowlist.md"

ACTION="${1:-list}"
shift || true

ensure_file() {
    if [[ -f "$ALLOWLIST_FILE" ]]; then
        return 0
    fi
    if [[ -f "$ALLOWLIST_TEMPLATE" ]]; then
        cp "$ALLOWLIST_TEMPLATE" "$ALLOWLIST_FILE"
    else
        cat > "$ALLOWLIST_FILE" <<'EOF'
# Personal Skill Allowlist

## Allowed

| Skill | Source | Version | Permission Tier | Note |
|---|---|---|---|---|

## Blocked

| Skill | Reason | Date |
|---|---|---|
EOF
    fi
}

cmd_list() {
    ensure_file
    cat "$ALLOWLIST_FILE"
}

cmd_allow() {
    local name="${1:?skill name required}"
    local version="${2:-unspecified}"
    local note="${3:-reviewed and approved}"
    ensure_file

    local today
    today=$(date +%Y-%m-%d)

    if grep -qE "^\| ${name} \|" "$ALLOWLIST_FILE"; then
        echo "[*] '${name}' already in allowlist — skipping"
        return 0
    fi

    awk -v n="$name" -v v="$version" -v note="$note" -v d="$today" '
        BEGIN { in_allowed=0; inserted=0 }
        /^## Allowed/ { in_allowed=1; print; next }
        /^## Blocked/ { in_allowed=0; print; next }
        in_allowed && !inserted && /^\|---/ {
            print
            print "| " n " | local | " v " | reviewed | " note " (" d ") |"
            inserted=1
            next
        }
        { print }
    ' "$ALLOWLIST_FILE" > "${ALLOWLIST_FILE}.tmp"
    mv "${ALLOWLIST_FILE}.tmp" "$ALLOWLIST_FILE"

    echo "[*] Added '${name}' to Allowed (${version}, ${today})"
}

cmd_block() {
    local name="${1:?skill name required}"
    local reason="${2:?reason required}"
    ensure_file

    local today
    today=$(date +%Y-%m-%d)

    if grep -qE "^\| ${name} \| ${reason}" "$ALLOWLIST_FILE"; then
        echo "[*] '${name}' already blocked with same reason — skipping"
        return 0
    fi

    echo "| ${name} | ${reason} | ${today} |" >> "$ALLOWLIST_FILE"
    echo "[*] Added '${name}' to Blocked: ${reason}"
}

cmd_remove() {
    local name="${1:?skill name required}"
    ensure_file

    grep -vE "^\| ${name} \|" "$ALLOWLIST_FILE" > "${ALLOWLIST_FILE}.tmp"
    mv "${ALLOWLIST_FILE}.tmp" "$ALLOWLIST_FILE"
    echo "[*] Removed '${name}' from allowlist/blocklist"
}

case "$ACTION" in
    list)   cmd_list ;;
    allow)  cmd_allow "$@" ;;
    block)  cmd_block "$@" ;;
    remove) cmd_remove "$@" ;;
    *)
        echo "Unknown action: $ACTION" >&2
        echo "Usage: $0 {list|allow|block|remove} [args]" >&2
        exit 1
        ;;
esac
