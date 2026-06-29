#!/usr/bin/env bash
# One-command laptop setup for logs-analyser skill (Docker S3 MCP + AWS SSO).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_HOME="$(cd "${SCRIPT_DIR}/.." && pwd)"
HOME_DIR="${HOME}"
NONINTERACTIVE="${NONINTERACTIVE:-0}"

SSO_URL=""
SSO_ACCOUNT=""
SSO_ROLE="${SSO_ROLE:-PayUDataEngSAMLRole}"
SSO_REGION="${SSO_REGION:-ap-south-1}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sso-url) SSO_URL="$2"; shift 2 ;;
    --account-id) SSO_ACCOUNT="$2"; shift 2 ;;
    --role) SSO_ROLE="$2"; shift 2 ;;
    -y|--yes) NONINTERACTIVE=1; shift ;;
    -h|--help)
      echo "Usage: $0 [--sso-url URL] [--account-id ID] [--role ROLE] [-y]"
      exit 0
      ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  logs-analyser — Cursor skill setup (Docker S3 MCP + SSO)    ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo "Skill home: ${SKILL_HOME}"
echo ""

if ! command -v docker &>/dev/null; then
  echo "ERROR: Docker Desktop required — https://docker.com/products/docker-desktop"
  exit 1
fi
if ! docker info &>/dev/null 2>&1; then
  echo "ERROR: Docker daemon not running"
  exit 1
fi
echo "✓ Docker running"

if [[ ! -x "${HOME_DIR}/.local/bin/aws-v2" ]]; then
  echo "→ Installing AWS CLI v2 ..."
  "${SCRIPT_DIR}/install-aws-cli-v2.sh"
else
  echo "✓ AWS CLI v2"
fi
export PATH="${HOME_DIR}/.local/bin:${PATH}"

if [[ ! -f "${HOME_DIR}/.aws/certs/ca-bundle.pem" ]]; then
  "${SCRIPT_DIR}/fix-aws-ssl.sh"
else
  echo "✓ AWS CA bundle"
fi

mkdir -p "${HOME_DIR}/.aws"
if [[ -n "${SSO_URL}" && -n "${SSO_ACCOUNT}" ]]; then
  "${SCRIPT_DIR}/configure-aws-sso.sh" "${SSO_URL}" "${SSO_ACCOUNT}" "${SSO_ROLE}" "${SSO_REGION}"
elif [[ ! -f "${HOME_DIR}/.aws/config" ]] || ! grep -q 'payufin-prod-readonly' "${HOME_DIR}/.aws/config" 2>/dev/null; then
  "${SCRIPT_DIR}/configure-aws-sso.sh" \
    "https://d-9f67750fc2.awsapps.com/start" \
    "593537320251" \
    "${SSO_ROLE}" \
    "${SSO_REGION}"
else
  echo "✓ AWS SSO profile payufin-prod-readonly"
fi

mkdir -p "${SKILL_HOME}/reports"
"${SCRIPT_DIR}/setup-mcp.sh"
"${SCRIPT_DIR}/pull-registry.sh" || true

export AWS_CA_BUNDLE="${HOME_DIR}/.aws/certs/ca-bundle.pem"
if ! aws-v2 sts get-caller-identity --profile payufin-prod-readonly &>/dev/null; then
  echo "→ AWS SSO login (browser) ..."
  aws-v2 sso login --profile payufin-prod-readonly || true
fi

if aws-v2 sts get-caller-identity --profile payufin-prod-readonly &>/dev/null; then
  echo "✓ AWS session active"
else
  echo "⚠ Run: aws-v2 sso login --profile payufin-prod-readonly"
fi

date -u +"%Y-%m-%dT%H:%M:%SZ" > "${SKILL_HOME}/.agent-ready"
echo ""
echo "Done. Open this pipeline repo in Cursor → @logs-analyser → paste Teams block."
echo "Each shift: ${SCRIPT_DIR}/oncall-shift.sh"
