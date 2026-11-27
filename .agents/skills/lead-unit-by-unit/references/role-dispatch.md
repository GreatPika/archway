# Independent Role Dispatch

Use this rule whenever a formal workflow requires a fresh worker or independent
reviewer. Confirm that a named role is actually registered in the current Codex
host before selecting it. A role TOML file is an instruction source, not role
registration or a grant of filesystem, tool, or sandbox permissions.

Prefer a fresh registered role with a clean context. When it is unavailable and collaboration supports
clean generic children, start a generic child with a clean context
(`fork_turns="none"` where supported). Supply the matching `.codex/agents/` role TOML as
task instructions, the applicable skill, the exact artifact or diff boundary,
and the dynamic assignment. Request the TOML's model and reasoning effort only
when the host supports those settings; report any unavailable setting instead of
claiming the generic child inherited it. The lead retains ownership of decisions
and verifies the returned evidence.

For a generic child, read the installed role TOML directly from the target
repository Git root. Resolve its `.agents/skills/` paths from that same root
and give the child the role instructions and exact assignment.

If collaboration cannot start a clean child for a required assignment, stop at
that dispatch gate and report it as unclosed. Direct lead work does not replace
the required independent terminal review.

| Assignment | Installed role | Required skill and boundary |
| --- | --- | --- |
| Unit implementation or recovery | `.codex/agents/unit_worker.toml` | `lead-unit-by-unit`; one accepted unit, explicit write scope and evidence obligations, no commit, preserve other workers' edits. |
| Zone review | `.codex/agents/code_reviewer.toml` | `layered-code-review`; one exact zone and revision, read-only and independent of implementation. |
| Full-range lead review | `.codex/agents/lead_code_reviewer.toml` | `layered-code-review`; exact committed range, zone coverage and verified consolidation, read-only. |
| Design terminal review | `.codex/agents/design_reviewer.toml` | `architecture-design` review-only; supplied active design and original user-source evidence, read-only. |
| Contract terminal or amendment review | `.codex/agents/contract_reviewer.toml` | `change-contract` review-only; supplied active contract and declared sources, read-only. |

For a generic reviewer, keep the workflow's closed review prompt intact as its
task payload; supply the role TOML and skill only as the bootstrap required to
perform that task. Do not add an intended verdict, prior findings, repair history,
or implementation instructions. A review is fresh only when its child has not
participated in implementation or a prior terminal cycle. If no independent
child can be started, leave the review gate unclosed and report the blocker.
