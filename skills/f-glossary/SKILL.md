---
name: f-glossary
description: Check a domain term against GLOSSARY.md, clarify it with the owner and update the file. Use when a term is ambiguous or the user's words differ from the recorded definition.
---

# Keep the domain language exact

Example: /skill:f-glossary Is "report" the same as "export" here?

- Read the existing `GLOSSARY.md` (and `GLOSSARY-MAP.md` for several bounded
  contexts) before proposing a definition. Create the file only for the first
  real term.
- When the user's word differs from a recorded definition, ask which meaning
  is correct before editing anything.
- Sharpen a fuzzy term into one precise name and test its boundaries on a
  concrete edge case. Cross-check the claim against the code and raise
  contradictions.
- Update `GLOSSARY.md` only after the owner agrees. A glossary is not
  a plan, a spec or an implementation description.
- Offer an ADR separately through [f-adr](../f-adr/SKILL.md) for decisions,
  not for definitions.

Return the term, its definition, its source and the changed file.
