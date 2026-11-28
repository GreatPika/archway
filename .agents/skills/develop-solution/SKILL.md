---
name: develop-solution
description: Use when choosing an implementation approach for a feature, bug fix or refactor.
---

# Develop a solution

Apply this algorithm to features, bug fixes, refactors, and other changes.
The [shared review contract](handoff.md) owns readiness criteria and review outcomes.

1. **Ground.** Establish the requested outcome, constraints, current behavior,
   and owning boundaries from repository evidence. Delegate missing facts to
   `codebase_researcher`; bring product decisions to the user. If the named role
   is unavailable, use a clean generic subagent instructed from
   `.codex/agents/codebase_researcher.toml` in the target repository. Read the file
   from the Git root and pass its instructions and supported model settings.
   Require read-only, file-and-line evidence.
2. **Propose.** Compare viable approaches by lifecycle cost, then choose the
   simplest sufficient change at its owning layer. Explain affected owners, reuse,
   costs, compatibility and verification. Before selection, prepare the contract's
   bounded coverage record and required Route tradeoff entries from requirements
   and traced owners, including viable
   combinations of ownership, lifetime, data flow and reuse choices. An unknown
   risk keeps an alternative open; a shorter patch retaining the shared defect
   is not viable.
3. **Interview.** Spawn `griller` with `fork_turns: "none"` and only the contract's
   initial JSON. You are the interviewee; solution search and comparisons remain
   yours. Supply current evidence and comparisons in answers to its questions.
   Use the named role when registered. Otherwise initialize a clean generic agent
   from `.codex/agents/griller.toml` and the [grilling skill](../grilling/SKILL.md).
   Read the role from the target repository Git root and pass its instructions
   and supported model settings. This setup carries shared instructions only;
   after its acknowledgement, send the initial JSON in a separate message.
   A role TOML does not itself register a role. If collaboration is unavailable,
   report the missing independent gate and do not claim readiness.
4. **Refine.** Answer every question in the round, verify disputed facts, and
   revise with the same griller. Resolve objections through a change or supporting
   evidence. Apply explicit user priorities to incomparable costs; escalate missing
   decisions through the caller's user-decision procedure and delegated scope.
   Quality requirements cannot be traded away for lower cost.
5. **Converge.** Close the contract's exclusion and Route tradeoff evidence,
   close the questions, confirm current shared understanding, then
   require `READY` under the shared contract. For `NOT_READY`, address every blocker; if evidence
   is unavailable or requirements admit no feasible option, report the exact
   blocker without delivering a solution. `INVALID_HANDOFF` requires a new agent.
6. **Validate.** Deliver only after `READY` from an isolated review in which the
   solution, selection premises and viable candidate set stayed unchanged. If any
   changes during interview, refine with that griller until `READY`, then spawn a
   new one with `fork_turns: "none"` and the same JSON format. Repeat until an
   unchanged review passes; clarifying questions alone continue the interview.
7. **Deliver.** Present the design, bounded coverage, five-criterion evidence,
   resolved tradeoffs and independent verification plan. `READY` establishes design
   readiness; implementation completion still requires the owning verification
   workflow and actual check results. Later material evidence reopens affected
   branches and freshness.
