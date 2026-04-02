# Schemas

JSON schema templates for structured extraction.

## Available schemas

- `experiment-status.json` — experiment status fields
- `meeting-update.json` — meeting summary fields
- `issues-deliverables-people.json` — project tracking fields
- `memo-request.json` — memo request fields

## Usage

```bash
./extractor "Extract from this text and return ONLY valid JSON matching:
$(cat schemas/experiment-status.json)

Text: ..."
```

## Why this helps

Extractor works better when the structure is explicit. Instead of asking it to invent a schema each time, give it one of these templates and let it fill the fields conservatively.
