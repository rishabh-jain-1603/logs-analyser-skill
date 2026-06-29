# logs-analyser — Cursor Skill

PayU Fin ML pipeline on-call triage. Install into the **pipeline repo** where you fix code. All scripts live in this repo under `scripts/`.

**Repo:** https://github.com/rishabh-jain-1603/logs-analyser-skill  
**Separate from [ml-model-alerts](https://github.com/payufin-data-services/ml-model-alerts)** (deployed alert service only).

## Install (once per pipeline repo)

```bash
cd ml-affluence-elig   # or ml-predue, etc.
curl -fsSL https://raw.githubusercontent.com/rishabh-jain-1603/logs-analyser-skill/main/install.sh | bash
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
├── SKILL.md
├── install.sh
├── reference.md
├── registry/pipelines.yaml
├── scripts/          # install, oncall-shift, mcp-s3-wrapper, pull-registry, …
└── templates/mcp.json.template
```

## Reports

`.cursor/skills/logs-analyser/reports/{pipeline}_{task}_{date}.md` in the pipeline repo.

## Update skill

```bash
cd ml-affluence-elig
curl -fsSL https://raw.githubusercontent.com/rishabh-jain-1603/logs-analyser-skill/main/install.sh | bash
```

## Related

- **ml-model-alerts** — Airflow → Teams copy block (registry canonical source for `pull-registry.sh`)
