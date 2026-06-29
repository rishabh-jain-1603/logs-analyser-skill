#!/usr/bin/env bash
# Fix AWS CLI SSL errors on PayU/corporate Mac (CERTIFICATE_VERIFY_FAILED).
# Exports macOS system certs to ~/.aws/certs/ca-bundle.pem for AWS_CA_BUNDLE.
set -euo pipefail

CERT_DIR="${HOME}/.aws/certs"
BUNDLE="${CERT_DIR}/ca-bundle.pem"
SHELL_RC="${HOME}/.zshrc"
MARKER="# logs-analyser AWS CA bundle"

mkdir -p "${CERT_DIR}"

echo "→ Building CA bundle from macOS keychains ..."
{
  security find-certificate -a -p /System/Library/Keychains/SystemRootCertificates.keychain 2>/dev/null || true
  security find-certificate -a -p /Library/Keychains/System.keychain 2>/dev/null || true
} > "${BUNDLE}"

if [[ ! -s "${BUNDLE}" ]]; then
  echo "ERROR: Could not export certificates. Ask IT for the corporate root CA."
  exit 1
fi

echo "✓ Wrote ${BUNDLE} ($(grep -c 'BEGIN CERTIFICATE' "${BUNDLE}") certs)"

# Persist for interactive shells
if ! grep -q "${MARKER}" "${SHELL_RC}" 2>/dev/null; then
  cat >> "${SHELL_RC}" << EOF

${MARKER}
export AWS_CA_BUNDLE="\${HOME}/.aws/certs/ca-bundle.pem"
export PATH="\${HOME}/.local/bin:\${PATH}"
EOF
  echo "✓ Added AWS_CA_BUNDLE to ${SHELL_RC}"
else
  echo "✓ AWS_CA_BUNDLE already in ${SHELL_RC}"
fi

export AWS_CA_BUNDLE="${BUNDLE}"
export PATH="${HOME}/.local/bin:${PATH:-}"

echo ""
echo "Test SSO login:"
echo "  aws-v2 sso login --profile payufin-prod-readonly"
