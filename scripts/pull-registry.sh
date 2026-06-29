#!/usr/bin/env bash
# Merge upstream pipeline registry from ml-model-alerts (deployed canonical copy).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_HOME="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOCAL="${SKILL_HOME}/registry/pipelines.yaml"
QUIET="${QUIET:-0}"

UPSTREAM_URL="${REGISTRY_UPSTREAM_URL:-https://raw.githubusercontent.com/payufin-data-services/ml-model-alerts/main/registry/pipelines.yaml}"

if [[ "${1:-}" == "--quiet" ]]; then
  QUIET=1
fi

TMP="$(mktemp)"
if ! curl -fsSL "${UPSTREAM_URL}" -o "${TMP}" 2>/dev/null; then
  [[ "${QUIET}" == "1" ]] || echo "⚠ Could not fetch upstream registry (offline or private repo)"
  rm -f "${TMP}"
  exit 0
fi

if [[ ! -f "${LOCAL}" ]]; then
  cp "${TMP}" "${LOCAL}"
  [[ "${QUIET}" == "1" ]] || echo "✓ Installed registry from upstream"
  rm -f "${TMP}"
  exit 0
fi

# Keep local pipelines the user added; refresh shared s3/discovery + merge known pipelines
python3 << PY
import yaml
from pathlib import Path

local_path = Path("${LOCAL}")
upstream_path = Path("${TMP}")
local = yaml.safe_load(local_path.read_text()) or {}
upstream = yaml.safe_load(upstream_path.read_text()) or {}

local.setdefault("pipelines", {})
upstream_pipes = upstream.get("pipelines") or {}

for key, up in upstream_pipes.items():
    if key not in local["pipelines"]:
        local["pipelines"][key] = up
    else:
        # Refresh triage/alert fields from upstream when local entry is not user-extended
        loc = local["pipelines"][key]
        for section in ("default_channels", "alert_rules", "global_settings", "triage"):
            if section in up and section not in loc:
                loc[section] = up[section]

for section in ("schema_version", "environment", "s3", "discovery_steps"):
    if section in upstream:
        local[section] = upstream[section]

local["validated_at"] = upstream.get("validated_at", local.get("validated_at"))
local_path.write_text(yaml.dump(local, sort_keys=False, default_flow_style=False))
print("✓ Registry merged from upstream")
PY

rm -f "${TMP}"
