# Agent Profiles

Role definitions for each agent. These set the model, priorities, and style rules.

## Agents

| Agent | Model | Role |
|-------|-------|------|
| Sprout | qwen2.5:latest | Fast first-pass analyst |
| Canopy | llama3.1:latest | Polished research writer |
| Extractor | qwen2.5:latest | Strict structured-output assistant |

## Files

- `sprout.md` — summaries, action items, quick analysis
- `canopy.md` — memos, updates, polished writing
- `extractor.md` — JSON extraction, schema filling

## How they're used

The `run-agent.sh` script loads the appropriate profile and prepends it to your task. The profile tells the model what role to adopt and how to behave.
