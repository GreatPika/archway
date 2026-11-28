# Griller review contract

Shared by Develop Solution and griller's developer instructions. Update this owner
when admission, evidence or outcomes change. Read this contract before preparing
or reviewing an interview packet.

## Initial message

Send every new interviewer one JSON object, without inherited chat context.
All interviews use the same contract; there is no externally selected fresh mode.

```json
{"task":"Verbatim user outcome/constraints.","solution":"Proposed actions, ownership and lifetime.","sources":["current/source/path"]}
```

For a generic fallback, shared role/skill initialization precedes this message
and carries no task, proposed solution or prior review content.

The sender supplies each field once: text task/solution and a list of source paths.
Task quotes user requirements; solution contains
implementation actions only; source paths provide current code and authoritative
constraints. Initial packets contain no surrounding prose, author-added constraints,
assumptions, rationale, alternatives, rankings or confidence claims.
Replies may supply current facts, evidence, comparisons and confirmation of current
understanding. Source/protocol descriptions, factual reports and reproducible probe
outputs are technical evidence, not another selection review.
Deliberations or conclusions from other reviews of this selection are inadmissible through
every route, including disclaimers; never retrieve them. Agreement proves no criterion.
Current user requirements and authoritative constraints retain their force.
The receiver reads the entire message, including surrounding text. Missing or
ambiguous task, proposal or sources mean `NOT_READY` with the clarification needed;
formatting alone neither proves readiness nor contaminates the context.

## Readiness record

The lead keeps one working record in the conversation, not another artifact:
- State the requirement/code boundary and finite choice values from traced owners,
  lifetime, data flow, reuse and API routes. Each value/combination maps to a
  candidate or an exclusion with its exact obligation, source and applicability,
  or the evidenced comparison it loses. Group combinations only with equivalent
  demonstrated effects. A proposed design cannot define its own constraints.
- Give each candidate's full impact and disposition. Trace callees/data access,
  repeated work and retained state over owner lifetimes. Compare complete fixes
  with and without bounded reductions of evidenced recurring cost; an addition
  need not fix the defect alone or await a separate performance failure.
  New viable choices or counterexamples expand the record and reopen closure.
- For a material option excluded by a binding implementation route, complete a
  **Route tradeoff** entry in this same record before selection:
  - **Selected:** the authorized actions and recurring work they retain.
  - **Alternative:** the complete fix with the bounded reduction; its sourced
    gain and relevant implementation, state/lifetime and maintenance costs.
  - **Boundary:** the exact route constraint and source, the scope change needed
    for the alternative, and the selection that stays authorized.
  All three parts close the entry. Supplied code or a plan alone does not
  establish a binding route. If the comparison establishes a better option under
  the task's criteria, reopen the choice before READY. Present the comparison to
  the user; if adoption conflicts with an explicit constraint, keep NOT_READY
  until the user chooses whether to retain or relax it. Stay within existing
  authorization while waiting. A prior route stays settled only if the user chose
  it with the material tradeoff known and no new material evidence changes that
  comparison.
- For each criterion below, record the claim, supporting source/derivation/probe,
  attempted counterexample or reduction, and result. Griller checks that decisive
  evidence supports the claim; a path, assertion or planned test is insufficient.

| Criterion | Required witness |
|---|---|
| Sufficient minimum | Requirements covered; complete scoped choice/impact record; removal, reuse and relocation attempts fail a requirement or lose the evidenced comparison. |
| No overengineering | Each added mechanism/state/dependency addresses a current requirement, demonstrated failure or evidenced lifecycle cost; no speculative necessity. |
| Efficiency | Compare initial implementation with cumulative runtime/resources, state/synchronization, structure, migration, maintenance/verification and later adoption costs over the expected workload and lifetime. Justify premises, selection, deferral and inapplicable axes; unknown decisive costs keep alternatives open. Exclude dominated options; incomparable costs require explicit user priorities. |
| Clean architecture | Owners, contracts, single truth and relevant lifetime/failure/change scenarios traced to current sources; no shared defect retained. |
| Repository fit | Current requirement/architecture authorities, compatibility and deployment constraints satisfied; independent verification oracle identified. |

Every criterion is mandatory. Cost gains cannot compensate for failed behavior,
ownership, lifetime or compatibility. Unknown decisive facts keep readiness open.
Design derivations must establish their premises; decisive behavior needing a probe
requires its result. A verification plan does not prove implementation behavior.

## Outcomes

Return exactly one outcome, with `INVALID_HANDOFF` taking precedence:
- `INVALID_HANDOFF` only: inherited interview context or content/conclusions from
  another review of this selection. Output that token alone and end the turn;
  discard this context and use a new agent.
- `NOT_READY`: list every failed/unknown criterion or missing decision and its next
  action. Ask the answerable question frontier. Unavailable evidence is a blocker;
  no feasible candidate may be claimed only with complete scoped coverage and
  evidenced exclusions, never because investigation was unsuccessful.
- `READY`: all five witnesses and scoped coverage are complete, every material
  objection/unknown/decision is closed, and no sufficient improvement remains.
  Return the evidence for each criterion and the coverage boundary, including
  the completed comparison for any material alternative excluded by a binding
  implementation route. READY remains scoped to the authorized selection.

The lead remains the solution author; griller interviews and checks facts.
A valid first interview reply contains the outcome and its current evidence/questions only.
For `READY`, the interviewee must also confirm shared understanding. New solution,
selection premises or viable choices invalidate readiness and require a new isolated
review after refinement. `READY` concerns the design, not unperformed implementation.
