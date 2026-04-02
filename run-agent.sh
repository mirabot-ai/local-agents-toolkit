#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ./run-agent.sh <agent> <task>
  ./run-agent.sh <agent> --file <path>
  ./run-agent.sh <agent> --stdin
  ./run-agent.sh <agent> [--output <path>] <task|--file <path>|--stdin>

Agents:
  sprout    Fast first-pass analyst (qwen2.5:latest)
  canopy    Polished research writer (llama3.1:latest)
  extractor Strict structured-output assistant (qwen2.5:latest)

Examples:
  ./sprout "Summarize this lab update in 5 bullets"
  ./canopy --output draft.txt "Draft a short memo from these notes: ..."
  cat notes.txt | ./extractor --stdin
EOF
}

if [[ $# -lt 2 ]]; then
  usage
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENT="$1"
shift

OUTPUT_PATH=""
if [[ $# -ge 2 && "$1" == "--output" ]]; then
  OUTPUT_PATH="$2"
  shift 2
fi

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

case "$AGENT" in
  sprout)
    MODEL="qwen2.5:latest"
    PROFILE="$SCRIPT_DIR/profiles/sprout.md"
    ;;
  canopy)
    MODEL="llama3.1:latest"
    PROFILE="$SCRIPT_DIR/profiles/canopy.md"
    ;;
  extractor)
    MODEL="qwen2.5:latest"
    PROFILE="$SCRIPT_DIR/profiles/extractor.md"
    ;;
  *)
    echo "Unknown agent: $AGENT" >&2
    exit 2
    ;;
esac

TASK=""
if [[ "$1" == "--file" ]]; then
  if [[ $# -lt 2 ]]; then
    echo "Missing file path after --file" >&2
    exit 3
  fi
  FILE_PATH="$2"
  TASK="$(cat "$FILE_PATH")"
elif [[ "$1" == "--stdin" ]]; then
  TASK="$(cat)"
else
  TASK="$*"
fi

if [[ -z "$TASK" ]]; then
  echo "Task input is empty" >&2
  exit 4
fi

call_ollama() {
  local model="$1"
  local prompt="$2"
  local payload
  payload=$(python3 - <<'PY' "$model" "$prompt"
import json, sys
model = sys.argv[1]
prompt = sys.argv[2]
print(json.dumps({
    'model': model,
    'prompt': prompt,
    'stream': False,
    'keep_alive': '0s'
}))
PY
)

  curl -s http://127.0.0.1:11434/api/generate \
    -H 'Content-Type: application/json' \
    -d "$payload"
}

extract_response() {
  python3 - <<'PY' "$1"
import json, sys
raw = sys.argv[1]
obj = json.loads(raw)
if obj.get('error'):
    raise SystemExit(obj['error'])
print(obj.get('response', '').rstrip())
PY
}

validate_json_output() {
  python3 - <<'PY' "$1"
import json, sys
text = sys.argv[1].strip()

# Strip fenced code blocks if present
if text.startswith('```'):
    lines = text.splitlines()
    if len(lines) >= 3 and lines[0].startswith('```') and lines[-1].startswith('```'):
        text = '\n'.join(lines[1:-1]).strip()
        if text.lower().startswith('json\n'):
            text = text[5:].strip()

# Try raw parse first
try:
    obj = json.loads(text)
    print(json.dumps(obj, indent=2))
    raise SystemExit(0)
except Exception:
    pass

# Try to recover first JSON object/array span
start_candidates = [i for i in [text.find('{'), text.find('[')] if i != -1]
if not start_candidates:
    raise SystemExit(1)
start = min(start_candidates)
for end in range(len(text), start, -1):
    chunk = text[start:end].strip()
    try:
        obj = json.loads(chunk)
        print(json.dumps(obj, indent=2))
        raise SystemExit(0)
    except Exception:
        continue
raise SystemExit(1)
PY
}

PROMPT="$(cat "$PROFILE")

Task:
$TASK"

RESPONSE=$(call_ollama "$MODEL" "$PROMPT")
OUTPUT=$(extract_response "$RESPONSE")

if [[ "$AGENT" == "extractor" ]]; then
  if validate_json_output "$OUTPUT" >/tmp/extractor_validated.json 2>/dev/null; then
    FINAL_OUTPUT="$(cat /tmp/extractor_validated.json)"
  else
    RETRY_PROMPT="$(cat "$PROFILE")

Your previous response was not valid JSON. Return ONLY valid JSON. Do not use markdown fences. Do not add commentary.

Task:
$TASK"
    RETRY_RESPONSE=$(call_ollama "$MODEL" "$RETRY_PROMPT")
    RETRY_OUTPUT=$(extract_response "$RETRY_RESPONSE")

    if validate_json_output "$RETRY_OUTPUT" >/tmp/extractor_validated.json 2>/dev/null; then
      FINAL_OUTPUT="$(cat /tmp/extractor_validated.json)"
    else
      echo "$RETRY_OUTPUT" >&2
      echo "Extractor failed to return valid JSON after retry." >&2
      exit 5
    fi
  fi
else
  FINAL_OUTPUT="$OUTPUT"
fi

if [[ -n "$OUTPUT_PATH" ]]; then
  printf '%s\n' "$FINAL_OUTPUT" > "$OUTPUT_PATH"
else
  printf '%s\n' "$FINAL_OUTPUT"
fi
