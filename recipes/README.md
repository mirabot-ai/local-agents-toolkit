# Recipes

Reusable prompt templates for common lab workflows.

## Available recipes

- `lab-update.md` — internal team updates
- `memo-draft.md` — professional memos  
- `experiment-status.md` — experiment status reports
- `meeting-notes.md` — meeting note cleanup
- `review-draft.md` — draft review instructions

## Usage

Use with `--recipe` in draft-and-audit:

```bash
./draft-and-audit.sh --recipe memo-draft notes.txt
```

Or compose manually:

```bash
./canopy "$(cat recipes/lab-update.md)

Source notes:
$(cat notes.txt)"
```

## Why this helps

Recipes narrow the task and reduce model improvisation. They are especially useful for local models that otherwise add filler or invent context.
