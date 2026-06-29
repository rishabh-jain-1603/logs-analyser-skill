#!/usr/bin/env bash
# Write AWS SSO profile for Cursor S3 MCP (non-interactive).
# Usage: ./scripts/configure-aws-sso.sh <sso_start_url> <sso_account_id> <sso_role_name> [sso_region]
set -euo pipefail

if [[ $# -lt 3 ]]; then
  echo "Usage: $0 <sso_start_url> <sso_account_id> <sso_role_name> [sso_region]"
  echo "Example: $0 https://payufin.awsapps.com/start 123456789012 ML-ReadOnly ap-south-1"
  exit 1
fi

SSO_URL="$1"
ACCOUNT_ID="$2"
ROLE_NAME="$3"
SSO_REGION="${4:-ap-south-1}"
PROFILE="payufin-prod-readonly"
AWS_DIR="${HOME}/.aws"

mkdir -p "$AWS_DIR"

# Backup existing config
if [[ -f "${AWS_DIR}/config" ]]; then
  cp "${AWS_DIR}/config" "${AWS_DIR}/config.bak.$(date +%s)"
fi

# Append or replace profile block
python3 << PY
from pathlib import Path
import re

config_path = Path("${AWS_DIR}/config")
existing = config_path.read_text() if config_path.exists() else ""
profile = "${PROFILE}"
block = f"""
[profile {profile}]
sso_start_url = ${SSO_URL}
sso_region = ${SSO_REGION}
sso_account_id = ${ACCOUNT_ID}
sso_role_name = ${ROLE_NAME}
region = ap-south-1
output = json
"""
pattern = rf"\\[profile {re.escape(profile)}\\][^\\[]*"
if re.search(pattern, existing, re.DOTALL):
    existing = re.sub(pattern, block.strip() + "\\n\\n", existing, count=1)
else:
    existing = existing.rstrip() + "\\n" + block
config_path.write_text(existing)
print(f"Wrote [profile {profile}] to {config_path}")
PY

echo ""
echo "Next: aws sso login --profile ${PROFILE}"
