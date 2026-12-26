# Architecture decisions

Before changing an architectural boundary, consult the relevant accepted
decisions via `docs/adr/README.md`. Respect existing project locations and formats.

Record an agreed choice when it constrains future changes, its reason is hard
to recover from code, and it involves a real trade-off or is costly to reverse.
For a standalone ADR, use this rule directly. During design or contract
authoring, plan the transition only. Record it during implementation.

## One decision per ADR

Use `docs/adr/ADR-NNNN-short-slug.md` with the next unused sequential ID.
State each point once. Usually one sentence per section suffices. Aim for
under 200 words including the header. Omit proposals, implementation status,
inventories and verification steps. Link only essential evidence.

```markdown
# ADR-NNNN: <decision>

- Status: accepted
- Date: YYYY-MM-DD

## Context
<What made the choice necessary?>

## Decision
<What must future changes respect?>

## Rationale
<Why this choice over the actual alternative?>

## Consequences
<What cost or constraint did we accept?>
```

## Lifecycle

For an existing ADR, change only lifecycle fields in its header. Preserve
the ID, filename, acceptance date and entire body unchanged.
Replace a decision with a new accepted ADR. Mark the old one `superseded`
and link both headers via `Superseded by` and `Supersedes`. For withdrawal
without replacement, mark it `retired` and add `Retired on: YYYY-MM-DD`.
Omit unused fields. In the same change, keep exactly one ID and title link
per ADR under its current status in the catalog.
