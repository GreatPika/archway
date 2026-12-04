---
name: develop-solution
description: Use when choosing an implementation approach for a feature, bug fix or refactor.
---

# Develop a solution

Apply this algorithm to features, bug fixes, refactors, and other changes.
The [shared review contract](handoff.md) owns readiness criteria and review outcomes.

1. **Ground.** Establish the requested outcome, constraints, current behavior,
   and owning boundaries from repository evidence. Trace code with Serena LSP
   under the [repository inspection rules](../../rules/repository-inspection.md).
   Delegate missing facts to `codebase_researcher`; bring product decisions to
   the user.
2. **Propose.** Establish the contract's complete baseline before comparing viable
   approaches by lifecycle cost and choosing the simplest sufficient change at its
   owning layer. Explain affected owners, reuse, costs, compatibility and
   verification. Before selection, prepare the contract's bounded coverage record
   and required Route tradeoff entries from requirements and traced owners,
   including viable combinations of ownership, lifetime, data flow and reuse
   choices. An unknown risk keeps an alternative open; a shorter patch retaining
   the shared defect is not viable.
3. **Interview.** Spawn `griller` with `fork_turns: "none"` and only the contract's
   initial JSON. You are the interviewee; solution search and comparisons remain
   yours. Supply current evidence and comparisons in answers to its questions.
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
