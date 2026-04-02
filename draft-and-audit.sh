#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ./draft-and-audit.sh [--strict] [--recipe <name>] [--max-rounds <n>] <source-notes-file> [output-prefix]

Creates a draft from source notes using Canopy, audits it using the hybrid audit workflow,
and performs automatic revision passes when needed.

Options:
  --strict           fail if partially supported claims remain
  --recipe <name>    recipe file in recipes/ without .md (default: lab-update)
  --max-rounds <n>   maximum total draft rounds, including the initial draft (default: 2)

Outputs:
  <prefix>.draft.txt
  <prefix>.audit.txt
  <prefix>.round2.draft.txt       (if revision round 2 is attempted)
  <prefix>.round2.audit.txt
  <prefix>.round3.draft.txt       (if revision round 3 is attempted)
  <prefix>.round3.audit.txt
  ...

Exit codes:
  0  final draft passes selected policy
  10 final draft still has unsupported claims
  11 strict mode enabled and partially supported claims remain

If output-prefix is omitted, files are written next to the source file.
EOF
}

STRICT=0
RECIPE_NAME="lab-update"
MAX_ROUNDS=2
while [[ $# -gt 0 ]]; do
  case "$1" in
    --strict)
      STRICT=1
      shift
      ;;
    --recipe)
      RECIPE_NAME="$2"
      shift 2
      ;;
    --max-rounds)
      MAX_ROUNDS="$2"
      shift 2
      ;;
    --)
      shift
      break
      ;;
    *)
      break
      ;;
  esac
done

if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RECIPE_FILE="$SCRIPT_DIR/recipes/${RECIPE_NAME}.md"
if [[ ! -f "$RECIPE_FILE" ]]; then
  echo "Recipe file not found: $RECIPE_FILE" >&2
  exit 3
fi
if ! [[ "$MAX_ROUNDS" =~ ^[1-9][0-9]*$ ]]; then
  echo "--max-rounds must be a positive integer" >&2
  exit 4
fi

SOURCE_FILE="$1"
if [[ ! -f "$SOURCE_FILE" ]]; then
  echo "Source file not found: $SOURCE_FILE" >&2
  exit 2
fi

if [[ $# -eq 2 ]]; then
  PREFIX="$2"
else
  PREFIX="${SOURCE_FILE%.*}"
fi

DRAFT_FILE="${PREFIX}.draft.txt"
AUDIT_FILE="${PREFIX}.audit.txt"

make_draft() {
  local out_file="$1"
  local prompt="$2"
  local agent="${3:-canopy}"
  "$SCRIPT_DIR/$agent" --output "$out_file" "$prompt"
  python3 "$SCRIPT_DIR/literalize-draft.py" "$out_file" "$out_file"
}

audit_draft() {
  local draft_file="$1"
  local audit_file="$2"
  "$SCRIPT_DIR/audit-draft.sh" "$SOURCE_FILE" "$draft_file" > "$audit_file"
}

unsupported_count() {
  local audit_file="$1"
  grep '^- Unsupported claims:' "$audit_file" | awk -F': ' '{print $2}'
}

partial_count() {
  local audit_file="$1"
  grep '^- Partially supported claims:' "$audit_file" | awk -F': ' '{print $2}'
}

BASE_PROMPT="$(cat "$RECIPE_FILE")

Source notes:
$(cat "$SOURCE_FILE")"

make_draft "$DRAFT_FILE" "$BASE_PROMPT"
audit_draft "$DRAFT_FILE" "$AUDIT_FILE"

FINAL_DRAFT_FILE="$DRAFT_FILE"
FINAL_AUDIT_FILE="$AUDIT_FILE"
ROUND=1
while (( ROUND < MAX_ROUNDS )); do
  CURRENT_UNSUPPORTED="$(unsupported_count "$FINAL_AUDIT_FILE")"
  CURRENT_PARTIAL="$(partial_count "$FINAL_AUDIT_FILE")"
  if [[ "${CURRENT_UNSUPPORTED:-0}" == "0" ]]; then
    if [[ "$STRICT" == "1" && "${CURRENT_PARTIAL:-0}" != "0" ]]; then
      :
    else
      break
    fi
  fi

  NEXT_ROUND=$((ROUND + 1))
  NEXT_DRAFT_FILE="${PREFIX}.round${NEXT_ROUND}.draft.txt"
  NEXT_AUDIT_FILE="${PREFIX}.round${NEXT_ROUND}.audit.txt"

  REVISION_AGENT="canopy"
  if (( NEXT_ROUND == MAX_ROUNDS )); then
    REVISION_AGENT="sprout"
  fi

  REVISION_PROMPT="$(cat "$RECIPE_FILE")

Revise the draft so that every factual claim is supported directly by the source notes.
Prefer literal wording from the source notes when possible.
Compress and simplify rather than paraphrasing expansively.
Do not add interpretation, causality, implied motivations, process language, or extra specificity.
Do not include meta-commentary about revising, editing, source notes, audit findings, or your own process.
Do not add notes like 'revised version', 'I removed unsupported claims', or similar commentary.
Avoid these phrases unless they appear verbatim in the source notes: fully operational, investigate, root cause, for validation, to ensure, ongoing issue, effectiveness, outputs.
If a detail is not explicitly present in the source notes, leave it out.
Keep the update concise and usable.
Return only the revised draft.

Source notes:
$(cat "$SOURCE_FILE")

Prior draft:
$(cat "$FINAL_DRAFT_FILE")

Audit findings:
$(cat "$FINAL_AUDIT_FILE")"

  make_draft "$NEXT_DRAFT_FILE" "$REVISION_PROMPT" "$REVISION_AGENT"
  audit_draft "$NEXT_DRAFT_FILE" "$NEXT_AUDIT_FILE"
  FINAL_DRAFT_FILE="$NEXT_DRAFT_FILE"
  FINAL_AUDIT_FILE="$NEXT_AUDIT_FILE"
  ROUND=$NEXT_ROUND
done

echo "Recipe used: $RECIPE_NAME"
echo "Final draft written to: $FINAL_DRAFT_FILE"
echo "Final audit written to: $FINAL_AUDIT_FILE"
if [[ "$FINAL_DRAFT_FILE" != "$DRAFT_FILE" ]]; then
  echo "Initial draft written to: $DRAFT_FILE"
  echo "Initial audit written to: $AUDIT_FILE"
fi
echo
printf '%s\n' 'Final audit summary:'
grep -E '^- Overall verdict:|^- Supported claims:|^- Partially supported claims:|^- Unsupported claims:' "$FINAL_AUDIT_FILE" || true

FINAL_UNSUPPORTED="$(unsupported_count "$FINAL_AUDIT_FILE")"
FINAL_PARTIAL="$(partial_count "$FINAL_AUDIT_FILE")"
if [[ "${FINAL_UNSUPPORTED:-0}" != "0" ]]; then
  exit 10
fi
if [[ "$STRICT" == "1" && "${FINAL_PARTIAL:-0}" != "0" ]]; then
  exit 11
fi
