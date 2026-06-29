# logs-analyser — Cursor Skill

PayU Fin ML pipeline on-call triage. Install into the **pipeline repo** where you fix code. All scripts live in this repo under `scripts/`.

**Separate from [ml-model-alerts](https://github.com/payufin-data-services/ml-model-alerts)** (deployed alert service only).

## Install (once per pipeline repo)

```bash
cd ml-affluence-elig   # or ml-predue, etc.
curl -fsSL https://raw.githubusercontent.com/payufin-data-services/logs-analyser/main/install.sh | bash
```

Or from a local clone of this repo:

```bash
cd ml-affluence-elig
/path/to/logs-analyser-skill/install.sh
```

Copies into `.cursor/skills/logs-analyser/` in the pipeline repo. Configures `~/.cursor/mcp.json` (S3 MCP) once per laptop.

## Triage

1. Open pipeline repo in Cursor  
2. `@logs-analyser` + paste Teams failure block  
3. Agent: S3 logs/infra + workspace code → report  

## Package layout

```
logs-analyser-skill/
├── SKILL.md                 # Cursor skill (agent instructions)
├── install.sh               # Install into pipeline repo
├── reference.md             # Full triage playbook
├── registry/pipelines.yaml  # Pipeline/log map (evolves per project)
├── scripts/
│   ├── install.sh           # Docker + AWS SSO + MCP setup
│   ├── oncall-shift.sh      # Shift SSO refresh
│   ├── mcp-s3-wrapper.sh    # S3 MCP Docker launcher
│   ├── setup-mcp.sh         # Write ~/.cursor/mcp.json
│   ├── pull-registry.sh     # Sync registry from ml-model-alerts deploy
│   ├── fix-aws-ssl.sh
│   ├── configure-aws-sso.sh
│   └── install-aws-cli-v2.sh
└── templates/mcp.json.template
```

## Reports

`.cursor/skills/logs-analyser/reports/{pipeline}_{task}_{date}.md` in the pipeline repo.

## Publish / update

This repo is the distribution source. Push to `payufin-data-services/logs-analyser` (or your fork) so the `curl` install URL works.

Re-install to update scripts without losing local registry/reports:

```bash
cd ml-affluence-elig
curl -fsSL https://raw.githubusercontent.com/payufin-data-services/logs-analyser/main/install.sh | bash
```

## Related

- **ml-model-alerts** — Airflow → Teams copy block (EKS, no Cursor files)
