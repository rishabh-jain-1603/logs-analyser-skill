---
name: logs-analyser
description: >-
  PayU Fin ML pipeline failure triage in the engineer's pipeline repo: S3 MCP log
  fetch, workspace code analysis, categorized diagnosis and fix report. Use when
  the user invokes @logs-analyser, pastes a Teams ML PIPELINE FAILURE block,
  says triage/setup/start shift, or debugs Airflow/EMR/K8s batch job failures.
---

# Logs-Analyser

On-call triage for PayU Fin ML batch jobs. **Runs inside the pipeline repo** where the failure occurred — code is already in the workspace.

**Skill home (this repo):** `.cursor/skills/logs-analyser/`  
**Registry:** `.cursor/skills/logs-analyser/registry/pipelines.yaml`  
**Reports:** `.cursor/skills/logs-analyser/reports/`  
**Scripts:** `.cursor/skills/logs-analyser/scripts/` (S3 MCP + SSO — once per machine)

## Workflow (engineer)

1. Open the **pipeline repo** in Cursor (e.g. `ml-affluence-elig`)
2. Install skill once: `curl …/install.sh | bash` (from repo root)
3. On failure: `@logs-analyser` + paste Teams block (`--- ML PIPELINE FAILURE` … `--- end ---`)
4. You fetch S3 logs/infra via MCP, read **workspace source files**, write report

**No GitHub MCP.** No remote repo fetch. Code = files in this workspace.

## Quick triggers

| User says | Action |
|-----------|--------|
| setup / install / first time | `scripts/install.sh` (Docker + SSO + MCP) |
| start shift / refresh AWS | `scripts/oncall-shift.sh` |
| Pastes Teams failure block | [Triage](#triage) immediately |
| register pipeline | Update local `registry/pipelines.yaml` from workspace |

## Triage

1. `scripts/oncall-shift.sh`
2. Parse block: Pipeline, Compute, DAG, Task, Execution, Try, S3 URIs, `Code (workspace):` path
3. **S3 MCP:** fetch all log + infra URIs; `gunzip -c` for `.gz`
4. **Workspace:** read implicated source file(s) and related configs in this repo
5. **Classify:** `data_dependency` | `infra` | `code_error` | `unknown`
6. **Report:** `.cursor/skills/logs-analyser/reports/{pipeline}_{task}_{date}.md`

Report must include: summary, category, root cause, evidence (log lines), ranked fixes, implementation plan, checklist.

Template: [reference.md](reference.md#report-template)

## Compute types

| Type | Operator | Logs |
|------|----------|------|
| **A — emr_spark** | EmrContainerOperator | Airflow + EMR driver stderr.gz |
| **B — k8s_python** | KubernetesPodOperator | Airflow task log only |

## Hard constraints

- **Never** auto-create PRs or commits.
- **Always** S3 MCP for S3 reads — never boto3 in agent terminal for S3.
- **Never** write/delete S3 objects.
- **Never** fetch code from GitHub — use workspace files only.
- Prefer data/infra root causes (~98%).

## Environment

```
PATH=$HOME/.local/bin:$PATH
AWS_CA_BUNDLE=$HOME/.aws/certs/ca-bundle.pem
AWS_PROFILE=payufin-prod-readonly
AWS_REGION=ap-south-1
```

## S3 discovery

See `registry/pipelines.yaml` (`s3`, `discovery_steps`). Grep Airflow log for `Job Id`, `virtual cluster id`. EMR stderr path template in registry.

## Registry (self-evolving in this repo)

Update `.cursor/skills/logs-analyser/registry/pipelines.yaml` when:

- This repo's DAG/tasks differ from registry
- New pipeline registered in this workspace

Scan **this workspace** (`dags/`, operators, `src/`), verify paths in S3 MCP, merge into registry. Optional sync: `scripts/pull-registry.sh`.

## S3 MCP self-heal

1. `scripts/oncall-shift.sh` → 2. `scripts/fix-aws-ssl.sh` → 3. retry list → 4. quit/reopen Cursor

## Code mapping

- Type A: `triage.entry_point_path_map` → workspace path under `src/`
- Type B: `triage.task_script_map` / `runtime_path_map`

Paths are **relative to workspace root** (this repo).

## More detail

[reference.md](reference.md) · [README.md](README.md)
