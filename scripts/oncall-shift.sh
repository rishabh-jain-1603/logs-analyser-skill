#!/usr/bin/env bash
# Start-of-shift AWS SSO refresh for S3 MCP.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_HOME="$(cd "${SCRIPT_DIR}/.." && pwd)"
export PATH="${HOME}/.local/bin:${PATH:-}"
export AWS_CA_BUNDLE="${AWS_CA_BUNDLE:-${HOME}/.aws/certs/ca-bundle.pem}"
AWS_BIN="${AWS_CLI:-aws-v2}"
PROFILE="${AWS_PROFILE:-payufin-prod-readonly}"

if [[ ! -f "${AWS_CA_BUNDLE}" ]]; then
  "${SCRIPT_DIR}/fix-aws-ssl.sh"
  export AWS_CA_BUNDLE="${HOME}/.aws/certs/ca-bundle.pem"
fi

# Optional: refresh registry from upstream on shift start
if [[ -x "${SCRIPT_DIR}/pull-registry.sh" ]]; then
  "${SCRIPT_DIR}/pull-registry.sh" --quiet || true
fi

if "${AWS_BIN}" sts get-caller-identity --profile "${PROFILE}" &>/dev/null; then
  echo "OK: AWS session active ($("${AWS_BIN}" sts get-caller-identity --profile "${PROFILE}" --query Account --output text))"
  exit 0
fi

echo "→ SSO session expired — opening browser login ..."
"${AWS_BIN}" sso login --profile "${PROFILE}"
"${AWS_BIN}" sts get-caller-identity --profile "${PROFILE}"
