# Review Draft Recipe

Use this recipe to fact-check a draft against source notes.

## Instructions
- Compare the draft against the source notes literally, not generously.
- Break the draft into distinct factual claims.
- For each claim, assign one label only:
  - `supported`
  - `partially_supported`
  - `unsupported`
- For each claim, include a short evidence quote from the source notes.
- If the source notes do not explicitly support a detail, mark it `unsupported`.
- If the draft adds specificity, causality, timing, motivations, or implications not stated in the source, mark that addition as `unsupported` or `partially_supported`.
- Separate factual support from writing quality; do not critique style unless it affects factual accuracy.
- Be conservative.
- Do not rewrite the draft unless explicitly asked.

## Output format
Return plain text in exactly this structure:

Claims review:
- Claim: ...
  Label: supported|partially_supported|unsupported
  Evidence: "..."
  Note: ...

Summary:
- Supported claims: <number>
- Partially supported claims: <number>
- Unsupported claims: <number>
- Overall verdict: <one short sentence>
