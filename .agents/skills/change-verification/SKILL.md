---
name: change-verification
description: Use before declaring a repository change complete; close affected owners, run the target project's checks, and report every selected result.
---

# Change Verification

Prove the requested outcome and every affected owner before reporting completion.
The target repository owns its requirements, architecture, commands, and test
runners. Read those authorities; do not infer a check command from a language or
directory name.

## Verification flow

1. Start from the exact changed files, intended outcome, and findings discovered
   during research, implementation, review, and testing. Find each changed
   concern's owner in the target repository and inspect its direct consumers.
2. Add discovered impacts to the same queue. Repeat until every affected owner
   and consumer is updated or explicitly inapplicable. For mixed changes, take
   the union of applicable checks. Record each selected check instance.
3. Run the target's established focused checks for every affected owner. Compare
   changed prose and behavior with their owning sources; passing links or tests
   alone cannot establish semantic agreement. Run `git diff --check` for the
   final diff.
4. Apply Finding disposition below. Put every selected check instance under
   `Passed`, `Failed`, or `Blocked`, with its scope and exact evidence. Completion
   requires every selected check to pass.

## Artifact and route checks

From the target repository Git root, for a planning map, active design/plan
placement, or standard artifact route change, run:

```text
python3 .agents/scripts/verify_artifacts.py --root .
```

This checks the planning map's local Markdown links, its exact `Current work`
membership for `designs/` and `plans/`, and direct active Markdown filenames
with valid calendar dates. It does not validate historical contents, archive
transitions, acceptance state, or inbound links.

For active formal artifacts, use the installed content linters from the Git root:

```text
python3 .agents/skills/architecture-design/scripts/design_lint.py <active-design>
python3 .agents/skills/change-contract/scripts/contract_lint.py <active-contract>
```

Select the first for each changed active design and the second for each changed
active Change Contract. The formal artifact skills own their content rules and
review gates. Run their applicable modes and fresh reviews before treating lint
as acceptance. A general plan does not acquire contract requirements.

Review planning lifecycle manually against `docs/planning/README.md`: research
goes directly to `docs/history/research/`; active designs and plans are direct
children of their planning directories; completed or explicitly removed work
moves to matching history with its filename; a related design follows its own
lifecycle; resumed work starts a new active file. Historical evidence does not
become current authority. Check each changed or relocated artifact and its
actual references. Report any conflicting existing standard document as an
installation or verification conflict; preserve its content until reconciled.

## Finding disposition

Every concrete finding must have one outcome:

1. If the requested outcome needs its fix, fix it or report the exact blocker.
2. If an active plan, accepted contract, current authority, or existing
   follow-up already owns it, cite that owner and avoid a duplicate.
3. If it is durable, evidence-backed, and outside the current outcome, add one
   concise item with a stable `FU-###` ID to `docs/planning/FOLLOW_UPS.md`.
   State the change, trigger, reason for deferral, and evidence. Report the ID.
4. Leave speculation, style preferences, and transient notes out of follow-ups.

Finding disposition is always selected. It passes only when every discovered
finding is fixed, blocked, deduplicated under an owner, recorded, or rejected as
non-durable. A required fix cannot be deferred.

## Check selection

| Changed concern | Select and close |
| --- | --- |
| Production code, tools, configuration, or tests | Target-owned focused tests, static checks, build or schema checks where applicable; inspect public and persisted compatibility. |
| Requirements, architecture, policy, or other authority | Its established integrity checks and direct consumer review. |
| Public boundary, source/test topology, or proof ownership | Target-owned review gates and checks for the final diff and affected behavior. |
| Documentation, navigation, or workflow route | Diff hygiene, semantic comparison with the owner, route/placement checks where applicable. |
| Active design, contract, planning, or history transition | Placement check, applicable formal content linter and review, and manual lifecycle/reference review. |
| Skill or repository tool | Inspect all paths, metadata, examples, and documented invocations; run its focused evidence and checks named by its own procedure. |

Rows select individual checks, not a single category status. A later edit to a
reviewed surface or its relevant dependencies invalidates affected review
coverage. Fresh review must cover the final diff or exact final range.

## Completion report

Begin with `Verification failed` if any check failed, otherwise `Verification
blocked` if any selected check is blocked, otherwise `Verification passed` only
when all selected checks passed. Include only nonempty groups:

```text
Passed:
- <check — scope> — <command and pass signal, or manual evidence>

Failed:
- <check — scope> — <command>
  Failure: <evidence>

Blocked:
- <check — scope> — <intended command or manual check>
  Could not run: <actual blocker>
```

Name every selected instance, including tests, formal linters, route checks,
semantic comparisons, review coverage, diff hygiene, and finding disposition.
An omitted selected check makes the report incomplete. State any new follow-up
ID and its reason, or state that none was needed.
