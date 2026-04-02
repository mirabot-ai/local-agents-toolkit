#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 ]]; then
  cat <<'EOF'
Usage:
  agents/review-draft.sh <source-notes-file> <draft-file>

Reviews a draft against source notes using Sprout and the review recipe.
EOF
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_FILE="$1"
DRAFT_FILE="$2"

PROMPT="$(cat "$SCRIPT_DIR/recipes/review-draft.md")

Source notes:
$(cat "$SOURCE_FILE")

Draft:
$(cat "$DRAFT_FILE")"

"$SCRIPT_DIR/sprout" "$PROMPT"
