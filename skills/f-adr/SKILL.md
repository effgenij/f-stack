---
name: f-adr
description: Record a durable architectural decision as an ADR in docs/adr/NNNN-slug.md at the moment it is agreed. Use when a decision is costly to reverse, non-obvious without context, and was chosen among real alternatives.
---

# Record the durable decision

Example: /skill:f-adr Record why we store the filter state in the URL.

- Offer an ADR only when all three hold: the decision is hard to reverse, it
  is non-obvious to a future reader, and real alternatives existed. A reversible
  detail chosen by project convention needs no ADR.
- First find the existing convention: directory (default `docs/adr/`), numbering,
  file names, status values. Replace a superseded ADR with a new number that
  links to the old one; never edit history away.
- Record context, the decision, alternatives considered and why they lost, and
  consequences. Include the date and the status (proposed/accepted/superseded).
- Link from the ADR to the change, and from `proposal.md`/`design.md` to
  the ADR. Terms go to [f-glossary](../f-glossary/SKILL.md).
- Write only after the owner agrees; do not discuss the decision again here.

Return the ADR path, the status and the alternatives recorded.
