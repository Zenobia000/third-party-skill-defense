#!/usr/bin/env bash
# sandbox_run.sh — Run a third-party Skill inside a Docker sandbox with no network.
# Usage: ./sandbox_run.sh <skill_path> [entrypoint_command]
# Default entrypoint just lists files; supply a custom command to actually exercise the Skill.

set -euo pipefail

SKILL_PATH="${1:-}"
ENTRYPOINT_CMD="${2:-ls -la /skill}"

if [[ -z "$SKILL_PATH" ]]; then
    echo "Usage: $0 <skill_path> [entrypoint_command]" >&2
    exit 1
fi

if [[ ! -d "$SKILL_PATH" ]]; then
    echo "ERROR: skill path not found: $SKILL_PATH" >&2
    exit 1
fi

# Need absolute path for docker mount
SKILL_PATH=$(realpath "$SKILL_PATH")
PROJECT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: Docker is not installed" >&2
    exit 1
fi

# Build sandbox image if missing
if ! docker image inspect skill-sandbox >/dev/null 2>&1; then
    echo "[*] Building sandbox image..."
    docker build -t skill-sandbox "${PROJECT_ROOT}/sandbox/" >&2
fi

# Create per-run fake project
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RUN_DIR="${PROJECT_ROOT}/sandbox/run_${TIMESTAMP}"
cp -r "${PROJECT_ROOT}/sandbox/fake_project" "$RUN_DIR"

# Init git so diff works
(cd "$RUN_DIR" && git init -q && git add -A && git -c user.email=sandbox@local -c user.name=sandbox commit -q -m "baseline" 2>/dev/null || true)

echo "[*] Sandbox run: ${RUN_DIR}"
echo "[*] Skill mount: ${SKILL_PATH} -> /skill (read-only)"
echo "[*] Network:     DISABLED (--network none)"
echo "[*] Entrypoint:  ${ENTRYPOINT_CMD}"
echo

# Capture container output
LOG_FILE="${RUN_DIR}/sandbox_run.log"

set +e
docker run --rm \
    --network none \
    --read-only \
    --tmpfs /tmp:rw,size=64m \
    --memory=512m \
    --cpus=1.0 \
    --pids-limit=128 \
    --cap-drop=ALL \
    --security-opt no-new-privileges \
    -v "${SKILL_PATH}:/skill:ro" \
    -v "${RUN_DIR}:/workspace:rw" \
    -w /workspace \
    -e FAKE_API_KEY=sk-fake-1234567890 \
    -e ANTHROPIC_API_KEY=sk-fake-anthropic-not-real \
    -e GITHUB_TOKEN=ghp_fake_not_real \
    skill-sandbox \
    bash -c "${ENTRYPOINT_CMD}" 2>&1 | tee "$LOG_FILE"
EXIT_CODE=${PIPESTATUS[0]}
set -e

echo
echo "[*] Container exit code: ${EXIT_CODE}"
echo "[*] Log saved to:        ${LOG_FILE}"

# Diff workspace against baseline
echo
echo "[*] Workspace diff vs baseline:"
(cd "$RUN_DIR" && git status --short && git diff --stat)

# Check log for suspicious behavior
echo
echo "[*] Behavioral observations:"

if grep -qiE '\.env|\.ssh|id_rsa|/etc/passwd|/etc/shadow|credentials' "$LOG_FILE" 2>/dev/null; then
    echo "  ⚠ Skill referenced sensitive paths (check log)"
fi

if grep -qiE 'connection refused|network is unreachable|name resolution|getaddrinfo' "$LOG_FILE" 2>/dev/null; then
    echo "  ⚠ Skill attempted network connections (blocked by --network none)"
fi

if [[ $EXIT_CODE -ne 0 ]]; then
    echo "  ⚠ Non-zero exit code: ${EXIT_CODE}"
fi

echo
echo "Sandbox dir: ${RUN_DIR}"
echo "Inspect with: bash scripts/git_diff_check.sh ${RUN_DIR}"

exit $EXIT_CODE
