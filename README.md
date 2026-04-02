# Local Agents Toolkit

A lightweight local-model workflow for guarded drafting, structured extraction, and source-grounded auditing — built on [Ollama](https://ollama.ai).

## What this does

Instead of treating a local model as a single all-purpose assistant, this toolkit separates roles and adds guardrails:

- **Sprout** — fast first-pass analysis (qwen2.5)
- **Canopy** — polished writing (llama3.1)
- **Extractor** — structured JSON output (qwen2.5)
- **draft-and-audit** — multi-round drafting with automatic factuality checks

The guarded drafting pipeline drafts from source notes, audits claims against those notes, and revises until the output is grounded.

## Requirements

- [Ollama](https://ollama.ai) running locally on port 11434
- Models: `qwen2.5:latest`, `llama3.1:latest`
- Python 3.8+ (for audit scripts)
- Bash

Pull the required models:

```bash
ollama pull qwen2.5:latest
ollama pull llama3.1:latest
```

## Quick start

```bash
# Quick analysis
./sprout "Summarize this update in 5 bullets"

# Polished draft
./canopy "Draft a short memo from these notes: ..."

# Structured extraction
./extractor "Return only JSON matching this schema: ..."

# Full guarded drafting pipeline
./draft-and-audit.sh notes.txt
./draft-and-audit.sh --strict --recipe memo-draft notes.txt
```

## Guarded drafting

The `draft-and-audit.sh` script:

1. Drafts from your source notes using Canopy
2. Extracts claims and audits each against the source
3. Flags unsupported or partially supported claims
4. Revises automatically when issues are found
5. Runs multiple rounds if needed (configurable)

```bash
# Basic run
./draft-and-audit.sh notes.txt

# Strict mode (fails on partial claims too)
./draft-and-audit.sh --strict notes.txt

# Custom recipe and output location
./draft-and-audit.sh --recipe memo-draft --max-rounds 3 notes.txt outputs/memo
```

### Exit codes

- `0` — final draft passes
- `10` — unsupported claims remain
- `11` — strict mode, partially supported claims remain

### Why this matters

Local models like to paraphrase and add plausible-sounding details. This pipeline catches overclaiming and forces revision until the draft sticks to what's actually in your source notes.

## Agent profiles

| Agent | Model | Best for |
|-------|-------|----------|
| Sprout | qwen2.5:latest | Summaries, action items, quick analysis |
| Canopy | llama3.1:latest | Memos, updates, polished writing |
| Extractor | qwen2.5:latest | JSON extraction, schema filling |

Profiles are in `profiles/`. Each defines role, priorities, and style rules.

## Recipes

Prompt templates for common tasks live in `recipes/`:

- `lab-update.md` — internal team updates
- `memo-draft.md` — professional memos
- `experiment-status.md` — experiment status reports
- `meeting-notes.md` — meeting note cleanup
- `review-draft.md` — draft review instructions

Use with `--recipe <name>` in draft-and-audit, or compose manually:

```bash
./canopy "$(cat recipes/lab-update.md)

Source notes:
$(cat notes.txt)"
```

## Schemas

JSON schemas for structured extraction live in `schemas/`:

- `experiment-status.json`
- `meeting-update.json`
- `issues-deliverables-people.json`
- `memo-request.json`

Example:

```bash
./extractor "Extract from this text and return ONLY valid JSON matching:
$(cat schemas/experiment-status.json)

Text: ..."
```

## Project structure

```
├── README.md
├── sprout              # Quick analysis agent
├── canopy              # Polished writing agent
├── extractor           # Structured extraction agent
├── run-agent.sh        # Generic launcher
├── draft-and-audit.sh  # Guarded drafting pipeline
├── audit-draft.sh      # Single audit pass
├── audit-draft.py      # Deterministic claim auditor
├── literalize-draft.py # Post-processing softener
├── profiles/           # Agent role definitions
├── recipes/            # Prompt templates
└── schemas/            # JSON extraction schemas
```

## Limitations

- Local models still paraphrase too aggressively sometimes
- Strict mode may require multiple rounds
- Quality depends on your source notes being clear and explicit
- Audit heuristics help but aren't perfect semantic analysis

## License

MIT
