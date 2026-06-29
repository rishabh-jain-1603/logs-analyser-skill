#!/usr/bin/env bash
# Write user-level ~/.cursor/mcp.json pointing at logs-analyser S3 MCP wrapper.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_HOME="$(cd "${SCRIPT_DIR}/.." && pwd)"
HOME_DIR="${HOME}"
TEMPLATE="${SKILL_HOME}/templates/mcp.json.template"
GLOBAL_MCP="${HOME_DIR}/.cursor/mcp.json"

docker pull ghcr.io/txn2/mcp-s3

mkdir -p "${HOME_DIR}/.cursor"
sed -e "s|__HOME__|${HOME_DIR}|g" -e "s|__SKILL_HOME__|${SKILL_HOME}|g" "$TEMPLATE" > "$GLOBAL_MCP"
chmod +x "${SCRIPT_DIR}/mcp-s3-wrapper.sh"
cp "${HOME_DIR}/.aws/certs/ca-bundle.pem" "${SCRIPT_DIR}/aws-ca-bundle.pem" 2>/dev/null || true
chmod 644 "${SCRIPT_DIR}/aws-ca-bundle.pem" 2>/dev/null || true

echo "✓ Wrote ${GLOBAL_MCP}"
echo "  Quit and reopen Cursor → Settings → MCP → s3 should be green"
