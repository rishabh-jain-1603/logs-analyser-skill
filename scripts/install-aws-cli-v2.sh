#!/usr/bin/env bash
# Install AWS CLI v2 to ~/.local/aws-cli-v2 (no sudo). Required for `aws sso login`.
set -euo pipefail

INSTALL_DIR="${HOME}/.local/aws-cli-v2"
BIN_DIR="${HOME}/.local/bin"
PKG="/tmp/AWSCLIV2.pkg"
EXPANDED="/tmp/awscliv2_expanded"

if [[ -x "${INSTALL_DIR}/aws" ]]; then
  echo "✓ AWS CLI v2 already installed: $("${INSTALL_DIR}/aws" --version)"
  exit 0
fi

echo "→ Downloading AWS CLI v2 PKG ..."
curl -fsSL "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "${PKG}"

echo "→ Extracting (no sudo) ..."
rm -rf "${EXPANDED}"
pkgutil --expand-full "${PKG}" "${EXPANDED}"

echo "→ Installing to ${INSTALL_DIR} ..."
rm -rf "${INSTALL_DIR}"
cp -R "${EXPANDED}/aws-cli.pkg/Payload/aws-cli" "${INSTALL_DIR}"

mkdir -p "${BIN_DIR}"
ln -sf "${INSTALL_DIR}/aws" "${BIN_DIR}/aws-v2"

echo "✓ $("${BIN_DIR}/aws-v2" --version)"
echo ""
echo "Add to your shell profile:"
echo "  export PATH=\"\${HOME}/.local/bin:\${PATH}\""
echo ""
echo "Then: aws-v2 sso login --profile payufin-prod-readonly"
