# Logs-Analyser — Reference

## Paths (project skill)

| Path | Purpose |
|------|---------|
| `.cursor/skills/logs-analyser/SKILL.md` | Agent instructions |
| `.cursor/skills/logs-analyser/registry/pipelines.yaml` | Pipeline/log map (evolves in this repo) |
| `.cursor/skills/logs-analyser/reports/` | Triage reports |
| `.cursor/skills/logs-analyser/scripts/` | S3 MCP wrapper, SSO, install |
| `~/.cursor/mcp.json` | User-level S3 MCP (shared across repos) |

## End-to-end flow

```
Teams alert (copy block from ml-model-alerts service)
    → Engineer opens pipeline repo in Cursor
    → @logs-analyser + paste block
    → Skill: SSO shift → S3 MCP logs/infra → read workspace code
    → Report: category + root cause + fixes
    → Engineer implements fix + PR manually
```

**Code access:** workspace only. The failing repo is already open — read `Code (workspace):` path from the block or `task_script_map` in registry.

**Extra context:** S3 MCP fetches Airflow logs, EMR driver stderr, pod templates, data path hints from the block.

## Setup (first time in this repo)

Run `.cursor/skills/logs-analyser/scripts/install.sh` — Docker, AWS CLI v2, SSO profile, `~/.cursor/mcp.json`.

Defaults: SSO `https://d-9f67750fc2.awsapps.com/start`, account `593537320251`, role `PayUDataEngSAMLRole`.

## Parse logs

**Type A (emr_spark):** Airflow log for job IDs → EMR `stderr.gz` for root cause. Skip K8s bootstrap noise.  
**Type B (k8s_python):** Traceback in Airflow `attempt=N.log`.

```bash
gunzip -c /tmp/driver.stderr.gz | tail -200
```

## Issue categories

| Category | Typical signals |
|----------|-----------------|
| `data_dependency` | Missing S3 partition, empty upstream table, path not found |
| `infra` | Spark executor loss, OOM, SSO/IAM, pod eviction, shuffle failure |
| `code_error` | Python traceback in driver or pod log pointing at app code |
| `unknown` | Insufficient logs — list more S3 paths |

## Report template

```markdown
# Triage Report — {pipeline} / {task}

| Field | Value |
|-------|-------|
| Execution date | {date} |
| Try | {N} |
| Compute | emr_spark \| k8s_python |
| Category | data_dependency \| infra \| code_error \| unknown |

## Summary
What failed and why (one paragraph).

## Evidence
- Airflow log URI + key lines
- EMR stderr URI + key errors (Type A)
- Infra YAML reviewed
- Workspace files read: {paths}

## Root cause

## Ranked fixes (most likely first)
1. ...

## Implementation plan

## What I checked
- [ ] Airflow log
- [ ] EMR driver stderr/stdout (Type A)
- [ ] S3 infra templates
- [ ] Workspace source files
- [ ] Upstream data paths (if data_dependency)
```

## Registry maintenance

When this workspace's DAG differs from registry, update `.cursor/skills/logs-analyser/registry/pipelines.yaml`:

- Set `local_code_path: .` (workspace root)
- `task_script_map` / `entry_point_path_map` → paths under `src/`, etc.
- Verify `dag_id` folders exist in S3 before adding paths

## Sync from deployed service

```bash
.cursor/skills/logs-analyser/scripts/pull-registry.sh
```

Merges `ml-model-alerts/registry/pipelines.yaml` without wiping entries you added locally.
