#!/usr/bin/env bash
# Install logs-analyser skill into a pipeline repo (project skill).
#
# Run from the pipeline repo that failed (code already cloned):
#   cd ml-affluence-elig
#   curl -fsSL https://raw.githubusercontent.com/rishabh-jain-1603/logs-analyser-skill/main/install.sh | bash
#
# Or with explicit path:
#   ./install.sh /path/to/ml-affluence-elig
#
# Machine-wide copy (optional, not recommended):
#   ./install.sh --global
#
set -euo pipefail

SKILL_NAME="logs-analyser"
REPO_URL="${LOGS_ANALYSER_REPO:-https://github.com/rishabh-jain-1603/logs-analyser-skill.git}"
BRANCH="${LOGS_ANALYSER_BRANCH:-main}"
INSTALL_GLOBAL=0
PROJECT_DIR=""
SCRIPT_ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --global) INSTALL_GLOBAL=1; shift ;;
    -h|--help)
      echo "Usage: $0 [PIPELINE_REPO_DIR | --global] [--sso-url URL ...]"
      echo "  Default: install into ./.cursor/skills/logs-analyser (current directory)"
      exit 0
      ;;
    --sso-url|--account-id|--role)
      SCRIPT_ARGS+=("$1" "$2"); shift 2 ;;
    -y|--yes)
      SCRIPT_ARGS+=("$1"); shift ;;
    *)
      if [[ -z "${PROJECT_DIR}" && -d "$1" ]]; then
        PROJECT_DIR="$1"
      else
        echo "Unknown option or path: $1" >&2
        exit 1
      fi
      shift
      ;;
  esac
done

if [[ "${INSTALL_GLOBAL}" -eq 1 ]]; then
  SKILL_DEST="${HOME}/.cursor/skills/${SKILL_NAME}"
else
  PROJECT_DIR="${PROJECT_DIR:-${LOGS_ANALYSER_PROJECT_DIR:-$(pwd)}}"
  PROJECT_DIR="$(cd "${PROJECT_DIR}" && pwd)"
  SKILL_DEST="${PROJECT_DIR}/.cursor/skills/${SKILL_NAME}"
fi

if [[ -f "$(dirname "$0")/SKILL.md" ]]; then
  SRC="$(cd "$(dirname "$0")" && pwd)"
  echo "→ Installing from local: ${SRC}"
else
  TMP="$(mktemp -d)"
  trap 'rm -rf "${TMP}"' EXIT
  echo "→ Cloning ${REPO_URL} (${BRANCH}) ..."
  git clone --depth 1 --branch "${BRANCH}" "${REPO_URL}" "${TMP}/repo"
  SRC="${TMP}/repo"
  if [[ ! -f "${SRC}/SKILL.md" ]]; then
    echo "ERROR: logs-analyser skill repo missing SKILL.md"
    exit 1
  fi
fi

mkdir -p "${SKILL_DEST}"
rsync -a --delete \
  --exclude '.agent-ready' \
  --exclude '.welcome-shown' \
  --exclude 'reports/*.md' \
  "${SRC}/" "${SKILL_DEST}/"

chmod +x "${SKILL_DEST}/scripts/"*.sh 2>/dev/null || true

if [[ "${INSTALL_GLOBAL}" -eq 0 && -f "${SKILL_DEST}/registry/pipelines.yaml" ]]; then
  python3 << PY
import re
from pathlib import Path

path = Path("${SKILL_DEST}/registry/pipelines.yaml")
text = path.read_text()
text = re.sub(
    r"(local_code_path:\s*)\.\./[^\n]+",
    r"\1.",
    text,
)
path.write_text(text)
PY
fi

echo "✓ Skill installed: ${SKILL_DEST}"
echo "→ Running MCP + SSO setup ..."
"${SKILL_DEST}/scripts/install.sh" "${SCRIPT_ARGS[@]}"

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║  logs-analyser ready in pipeline repo                        ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║  1. Open this repo in Cursor: ${PROJECT_DIR:-$HOME}          ║"
echo "║  2. Quit/reopen Cursor if MCP was just configured              ║"
echo "║  3. Settings → MCP → verify 's3' is green                    ║"
echo "║  4. Chat: @logs-analyser + paste Teams failure block           ║"
echo "╚══════════════════════════════════════════════════════════════╝"
