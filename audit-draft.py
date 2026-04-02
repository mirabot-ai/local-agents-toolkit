#!/usr/bin/env python3
import json
import re
import subprocess
import sys
from pathlib import Path

if len(sys.argv) != 3:
    print("Usage: ./audit-draft.py <source-notes-file> <draft-file>", file=sys.stderr)
    sys.exit(1)

source_path = Path(sys.argv[1])
draft_path = Path(sys.argv[2])
source = source_path.read_text()
draft = draft_path.read_text()
script_dir = Path(__file__).resolve().parent
sprout = script_dir / "sprout"

claim_prompt = f"""Break the draft below into a concise list of distinct factual claims.\nReturn ONLY JSON with this schema: {{\"claims\": [{{\"claim\": string}}]}}\nDo not include commentary.\n\nDraft:\n{draft}"""

proc = subprocess.run([str(sprout), claim_prompt], capture_output=True, text=True)
if proc.returncode != 0:
    print(proc.stderr, file=sys.stderr)
    sys.exit(proc.returncode)
raw = proc.stdout.strip()

# recover JSON if fenced or noisy
match = re.search(r'(\{.*\}|\[.*\])', raw, re.S)
if match:
    raw = match.group(1)
try:
    data = json.loads(raw)
except Exception as e:
    print(f"Failed to parse claims JSON: {e}\nRaw output:\n{proc.stdout}", file=sys.stderr)
    sys.exit(2)

if isinstance(data, dict):
    raw_claims = data.get('claims', [])
elif isinstance(data, list):
    raw_claims = data
else:
    raw_claims = []

claims = []
for c in raw_claims:
    if isinstance(c, dict):
        text = c.get('claim', '').strip()
    else:
        text = str(c).strip()
    if text:
        claims.append(text)

source_lower = source.lower()
source_sentences = [s.strip() for s in re.split(r'(?<=[.!?])\s+', source) if s.strip()]

risk_terms = [
    'development cycle', 'final testing', 'fully operational', 'calibration', 'refinement',
    'impact data reliability', 'exact implications', 'working on', 'investigate', 'causes',
    'optimize', 'maintain', 'microclimate', 'project aims', 'installation', 'root cause',
    'for validation', 'to ensure', 'ongoing issue', 'effectiveness', 'outputs'
]
causal_terms = ['because', 'therefore', 'thus', 'which may impact', 'needed to', 'to resolve', 'due to']

def normalize(text):
    return re.sub(r'[^a-z0-9\s]', '', text.lower()).strip()

def token_overlap(a, b):
    a_tokens = set(normalize(a).split())
    b_tokens = set(normalize(b).split())
    if not a_tokens:
        return 0.0
    return len(a_tokens & b_tokens) / max(1, len(a_tokens))

results = []
for claim in claims:
    claim_l = claim.lower()
    best_sentence = ''
    best_overlap = 0.0
    for sent in source_sentences:
        ov = token_overlap(claim, sent)
        if ov > best_overlap:
            best_overlap = ov
            best_sentence = sent

    flags = []
    for term in risk_terms:
        if term in claim_l and term not in source_lower:
            flags.append(f'added_term:{term}')
    for term in causal_terms:
        if term in claim_l and term not in source_lower:
            flags.append(f'added_causality:{term}')

    if best_overlap >= 0.85 and not flags:
        label = 'supported'
    elif best_overlap >= 0.45:
        label = 'partially_supported' if flags or best_overlap < 0.85 else 'supported'
    else:
        label = 'unsupported'

    note_parts = []
    if flags:
        note_parts.append('Flags: ' + ', '.join(flags))
    note_parts.append(f'Best source overlap: {best_overlap:.2f}')

    results.append({
        'claim': claim,
        'label': label,
        'evidence': best_sentence,
        'note': '; '.join(note_parts)
    })

counts = {
    'supported': sum(r['label'] == 'supported' for r in results),
    'partially_supported': sum(r['label'] == 'partially_supported' for r in results),
    'unsupported': sum(r['label'] == 'unsupported' for r in results),
}

if counts['unsupported'] > 0:
    verdict = 'Draft contains unsupported claims.'
elif counts['partially_supported'] > 0:
    verdict = 'Draft is partly grounded but includes unsupported specificity.'
else:
    verdict = 'Draft claims are supported by the source notes.'

print('Claims review:')
for r in results:
    print(f"- Claim: {r['claim']}")
    print(f"  Label: {r['label']}")
    print(f"  Evidence: \"{r['evidence']}\"")
    print(f"  Note: {r['note']}")
print('\nSummary:')
print(f"- Supported claims: {counts['supported']}")
print(f"- Partially supported claims: {counts['partially_supported']}")
print(f"- Unsupported claims: {counts['unsupported']}")
print(f"- Overall verdict: {verdict}")
