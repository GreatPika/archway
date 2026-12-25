---
name: architecture-design-document
description: "Use when the requested outcome requires creating or editing an architecture design artifact. For read-only work, use only when the user's own message contains 'review' or 'ревью' and names the architecture design artifact as the review target."
---

# Architecture Design

Record selected architecture for future Change Contract authoring; never implement, draft a
Change Contract, or claim implementation evidence.

## Modes

For skill/form maintenance read `references/maintenance.md` and follow its conditional routing.

Start each runtime mode with its procedure, then load shared rules only at the points
and section scopes that procedure specifies:
- create/update: read `references/authoring.md` first;
- terminal review-only or re-review: read `references/reviewing.md` first, run its
  full lint gate, then load the complete shared rules only after lint succeeds;
- explicitly requested review-and-repair: begin with that same `reviewing.md` audit,
  including its active-placement gate before lint and semantic audit. After the audit,
  use `references/authoring.md` §1 and §§5–6 for write boundaries, finding admission
  and permitted repair; do not restart authoring intake before the audit.

## Runtime boundary

Only `authoring.md` permits manual or content-changing artifact edits. In every
runtime mode, `scripts/design_lint.py` may normalize eligible Source Coverage and
Contract Interface index lines. No other artifact writes are allowed.
Otherwise use read-only source queries and only `scripts/design_lint.py`: no
implementation tests, builds, formatters, generators, migrations, installation, or
completion checks. Read
the relevant `references/design-artifact-schema.json` entry when a field's form is unclear.

Use Serena LSP for code discovery and tracing under the
[repository inspection rules](../../rules/repository-inspection.md) when the
active procedure calls for code evidence.
