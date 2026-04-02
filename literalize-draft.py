#!/usr/bin/env python3
import re
import sys
from pathlib import Path

if len(sys.argv) != 3:
    print("Usage: ./literalize-draft.py <input-draft> <output-draft>", file=sys.stderr)
    sys.exit(1)

inp = Path(sys.argv[1])
out = Path(sys.argv[2])
text = inp.read_text()

replacements = [
    (r'project has reached a milestone with its completion', 'finished'),
    (r'has completed its run', 'finished'),
    (r'has completed', 'finished'),
    (r'completed last week', 'finished last week'),
    (r'may be affected by noise due to inconsistent irrigation practices', 'may be noisy due to irrigation inconsistency'),
    (r'may be affected by noise due to irrigation inconsistency issues', 'may be noisy due to irrigation inconsistency'),
    (r'we have successfully achieved end-to-end processing', 'it now runs end-to-end'),
    (r'end-to-end processing has been achieved', 'now runs end-to-end'),
    (r'alignment drift remains a challenge', 'alignment drift remains'),
    (r'which requires further investigation and refinement', ''),
    (r'comparing manual scoring methods with canopy temperature readings', 'comparing manual scoring and canopy temperature'),
    (r'provide valuable insights for future research directions and may inform adjustments to our current protocols\.?', ''),
    (r'The team should be aware of this potential issue when interpreting the data\.?', ''),
    (r'Immediate next need or deliverable:', 'Immediate next need:'),
]

for pattern, repl in replacements:
    text = re.sub(pattern, repl, text, flags=re.IGNORECASE)

# collapse repeated whitespace / blank lines
text = re.sub(r'\n{3,}', '\n\n', text)
text = re.sub(r'[ \t]+\n', '\n', text)
text = re.sub(r'\n\*\s*\n', '\n', text)

out.write_text(text.strip() + '\n')
