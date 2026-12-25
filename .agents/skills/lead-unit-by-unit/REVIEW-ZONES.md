# Review Zones

Use Serena LSP under the
[repository inspection rules](../../rules/repository-inspection.md) to trace
relationships within and across zones.

- Before assigning reviewers, count additions plus deletions, including
  untracked files, for the full diff and each new or reopened zone.
  Use one zone for up to 800 total changed lines across all files.
  For larger diffs use ceil(total / 800) zones, reduced to ceil(total / 900)
  when that keeps logical groups intact within 900 lines each.
  Assign each changed line and cross-zone interaction exactly once.
  Repartition affected zones that outgrow their limits.
- After sizing, spawn one `code_reviewer` per new zone in parallel
  with `fork_turns="none"`. Only that child reviews the zone.
- Send only these fields directly. Use facts, not instructions, and none for missing data.
  `Diff=<range or target> | Zone=<boundary, lines/limit (+ and -)> | Context=<interactions, constraints> | Criteria=<Worker: absolute PLAN_FILE; lead_code_reviewer: copy incoming Criteria verbatim> | Stage=<unit, final before closure, or assigned stage> | Evidence=<results or references (include required RED expected vs actual), decisions, findings and dispositions>`
- While idle with agents pending, use `wait_agent(timeout_ms=600000)`.
- Keep review inputs frozen until all reviewers finish. Apply stop-hook
  corrections before accepting coverage or starting repairs.
- Record child task name, boundary, revision or tree state, result, full or
  partial coverage, unresolved checks and verified findings, including empty
  results. Unresolved checks make coverage partial even without findings.
  Give unresolved checks no disposition. Consolidate duplicate findings with all
  impacts and zone references.
- On repeats retain current full results and dispositions. Reopen only zones
  with missing coverage or changed code, dependencies, decisions or evidence.
  Advisory or rejected findings alone need no rerun.
