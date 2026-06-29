#!/usr/bin/env bash
# txn2/mcp-s3 via Docker — read-only S3 MCP for Cursor.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_HOME="$(cd "${SCRIPT_DIR}/.." && pwd)"
export PATH="${HOME}/.local/bin:${PATH:-}"
export AWS_CA_BUNDLE="${AWS_CA_BUNDLE:-${HOME}/.aws/certs/ca-bundle.pem}"
AWS_BIN="${AWS_CLI:-aws-v2}"
PROFILE="${AWS_PROFILE:-payufin-prod-readonly}"
REGION="${AWS_REGION:-ap-south-1}"
CA_MOUNT="${MCP_CA_BUNDLE_HOST:-${SCRIPT_DIR}/aws-ca-bundle.pem}"

if [[ ! -f "${CA_MOUNT}" ]]; then
  mkdir -p "$(dirname "${CA_MOUNT}")"
  cp "${AWS_CA_BUNDLE}" "${CA_MOUNT}"
  chmod 644 "${CA_MOUNT}"
fi

if ! "${AWS_BIN}" sts get-caller-identity --profile "${PROFILE}" &>/dev/null; then
  echo "MCP S3: SSO session expired. Run: ${SCRIPT_DIR}/oncall-shift.sh" >&2
  exit 1
fi

eval "$("${AWS_BIN}" configure export-credentials --profile "${PROFILE}" --format env)"

exec docker run -i --rm \
  -e AWS_REGION="${REGION}" \
  -e AWS_ACCESS_KEY_ID \
  -e AWS_SECRET_ACCESS_KEY \
  -e AWS_SESSION_TOKEN \
  -e AWS_CA_BUNDLE=/certs/ca-bundle.pem \
  -e MCP_S3_EXT_READONLY="${MCP_S3_EXT_READONLY:-true}" \
  -e MCP_S3_MAX_GET_SIZE="${MCP_S3_MAX_GET_SIZE:-100MB}" \
  -v "${CA_MOUNT}:/certs/ca-bundle.pem:ro" \
  ghcr.io/txn2/mcp-s3
