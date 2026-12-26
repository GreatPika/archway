# Architecture Design Rules

This file owns shared architecture semantics. Retain every loaded section throughout
the author/reviewer session; a complete read requires untruncated coverage.

## Reading map

Enter through the selected mode procedure first. This map does not start authoring
intake for a review, nor load semantic rules before a review's full lint gate.

- Authoring intake: read only this map and §§1–3 and §8 before classifying the evidence.
  Locate headings and use bounded section ranges. An early research-blocked path
  may stop there without resolving a solution.
- Before any reached Decision Register or optional partial Readiness Matrix, read
  §§5–6. Before reached Impact Register, Assurance Register, Stop Conditions or
  Contract Interface, read §§5–7; before reached Diagrams, read §9. Retain loaded
  sections and apply all their rules; a research blocker does not waive reached-record rules.
- Before recording a selected solution or a DESIGN_NOT_REQUIRED conclusion, read
  this entire file. It includes criteria that can invalidate a choice, regardless of
  when their records occur in the template. Retain the file during authoring.
- After clean full lint, apply the entire §10 Final Consistency Check. An early BLOCKED
  path reads §10 then, without manufacturing the sections its profile permits omitting.
- Terminal semantic review, review-and-repair and re-review: after clean full lint,
  independently read this entire file. Authoring shortcuts never narrow a terminal audit.
- Before finding admission, complete any unread part of this file.

Sections follow the dependencies: §1 purpose/dispositions; §2 record ownership/grammar;
§3 evidence/authority; §4 solution and pressures; §5 commitments/freedom; §6 gates/proof;
§7 impacts/stops/interface; §8 current blockers; §9 explanatory diagrams; §10 final reconciliation.

## 1. Purpose, authority, dispositions

Produce one self-contained architecture decision graph for future Change Contract:
close every material downstream choice, preserve the exact blocker set, or prove no
new choice exists. This is readiness evidence, never implementation/completion evidence.

`design-artifact-schema.json` solely owns v5 grammar, shape, profiles, fields, reference
types, cardinality, order, mappings, projections and deterministic closure declarations.
The `design_lint.py` CLI mechanically verifies them and normalizes eligible Source Coverage and
Contract Interface index lines when linting an artifact. These shared rules own truth
and sufficiency: required lint success cannot establish true evidence,
direct oracles or consumable handoff.

Use exactly one schema disposition:
- READY_FOR_CONTRACT: all applicable concerns/gates closed; only local tactics within
  locks remain open. Two competent contract authors derive the same architecture
  without inventing a choice.
- BLOCKED: unresolved required fact/material choice; separate `B.Kind=research` or
  `user_decision` for each independently resolvable reason; both may coexist.
- DESIGN_NOT_REQUIRED: current architecture closes the outcome without a new owner,
  boundary, public contract, state, lifecycle, temporal, atomicity, recognition,
  verification-seam, migration or durable-authority choice.

BLOCKED prohibits contract authoring. A material choice left downstream is not ready.
Vagueness blocks only if a material owner, state, boundary, transition, source, oracle,
evidence constraint or verification method remains indeterminate.

## 2. Canonical ownership and grammar

Meaning belongs once to its canonical record:
| Record | Sole responsibility |
| --- | --- |
| S | Input identity, kind, locator/authority, intended use. |
| E | One observed fact at an exact location inside one S. |
| R | One accepted outcome, constraint, user decision, repository rule or exclusion, including intentionally open shape. |
| P | One known future pressure, treatment, closure, accepted cost/risk. |
| D | Selected architecture, locks, freedom, basis, dependencies, rationale, contract targets. |
| I | Impact Register alone: one durable authority transition and complete future contract requirement. |
| A | Assurance Register alone: one independently observable claim/failure/oracle boundary and exact R, D/concern or I subject. |
| H | Stop Conditions alone: one future invalidating condition requiring architecture re-entry. |
| B | One current blocking fact/choice and resolution requirement. |
| DG | One explanatory diagram and supported canonical records. |

Source Coverage, Architecture Closure, Gate Closure and Contract Interface are
non-owning typed projections. CONTRACT is synthetic Gate Closure reference only:
no architecture ownership or proof of consumability. §7 owns exact interface projections.

Never paraphrase one norm into multiple canonical records. Role-specific causality
(observed E fact, D.Rationale) may explain without creating another editable norm.
Use concise, plain English with complete conditions, units and scopes. Reference
the owner's ID and exact property; retain each field's own action, reason or proof
boundary. Duplicate/contradictory ownership blocks.

Every non-empty artifact line belongs to schema grammar: no architecture in free
prose, unknown headings, diagrams, projections or field suffixes. Bare placeholders,
template markers, empty values, generic none/n/a prose prove neither readiness nor blocker.

Forbidden: execution units, Gherkin, implementation status, completed checkboxes,
future step-file paths, proof IDs, test commands as outcomes, private-shape locks
except explicitly authorized organization axes, Change Contract prose or
post-implementation claims. Never require completed units, passing verification,
commits as behavior proof, reviewer approval, roadmap closure or other future
implementation evidence.

## 3. Sources, evidence, requirements, authority

Read every available request/artifact-named source and each surface needed for current
authority. Record only the smallest set of sources and facts needed to justify or
verify the design, including exclusions and blockers. Keep jointly necessary sources.
In S.Use name what would lose support without that source. Reading a file or
following a procedure alone never warrants a citation.

Record each source once; E.Source refers to S, E.Locator
only to its internal location, never repeating S.Locator. For stable text, E.Locator is `line N` or `lines N-M` in a code span;
use separate E rows for disjoint ranges. Path-only evidence is only for schema-listed
exceptions (new path, generated output, command/configuration surface); S still owns
the path. Raw search output, long quotations, research logs and private reasoning
transcripts are not evidence.

Source Coverage indexes the selected S records by kind, with each schema kind once
and its exact S set. `other` retains supplied/external inputs outside plan, research,
prior design, repository source or current request. `none` means unused kind, not evidence.

E states confirmed observed facts only. R owns accepted norms/exclusions and their S/E
basis. Research supplies facts, never future authority. Unavailable, contradictory,
stale or unverifiable required facts require exact research B and BLOCKED, never inference.

Preserve every accepted upstream decision by meaning unless redesign is authorized.
Each explicit user decision has R.Kind=user_decision with exact mandatory material
axis and R.Open shape naming open incidental identifiers/cardinality/decomposition.
Generic topics or unavailable chat references are insufficient. Mandated exact
incidental shape is preserved with recorded rule conflict and user_decision B/BLOCKED,
unless redesign is authorized.

Historical/resolved/deferred/genuinely out-of-scope mentions are not blockers. Each
intentional exclusion is R.Kind=exclusion carried by selected D.Concerns=out_of_scope,
with repository evidence or explicit user authority. Preserve every explicit
requirement, accepted decision and required attribution.

Start authority selection at each affected durable value's current owner and direct
consumers. Copied inventories, exact-parity validators, tests, generated views and other
mirrors are not authority. Intentional duplication requires distinct durable concept,
owner, lifecycle, consumers, invariant and direct verification; otherwise remove mirror
or block unsafe source of truth.

## 4. Selected solution and future pressures

Record the resolved architecture and its reasons, preserving accepted decisions and
scope. Each commitment needs an exact accepted requirement or supporting repository
fact. Mechanisms, convenience and downstream artifacts cannot authorize themselves.
Later material obligations require a resolved decision unless already forced by an
accepted norm; mandatory constraints may justify in-scope work or block, never expand scope.

Check the selected architecture against current outcomes, constraints, owners,
compatibility and applicable gates. Missing choices or changed material facts return
the affected branch to authoring §3; recording errors and uniquely forced consequences
are local corrections. Option search and comparison belong to that solution workflow,
not to artifact authoring or terminal review.

Inspect the request, active plan/files, documentation, historical research, code
comments, tests, repository rules and read-only source-query output for known pressure.
Each P records evidence, absorbed/deferred/rejected treatment, closure references and
accepted cost/migration risk. If none exists and the profile permits none, say so without
future-proofing claims. Pressure does not authorize present obligations; deferred
pressure never silently enters present scope.

## 5. Closure and implementation freedom

Every selected commitment is D: Lock is architecture the contract preserves, Open
is freedom inside it. Basis/Depends on/Contract targets/Rationale give:
source/repository fact -> accepted R/E -> D -> exact contract target.

Schema owns concerns, target mappings, reference types and acyclic dependencies.
Each applicable concern is determinate and D-owned; each D necessary, evidenced,
consistent with the resolved solution and sufficient for its targets. Architecture
Closure projects concern-owning D exactly forward/reverse; permitted non-applicability
is evidenced.

Behavior, policy, invariant, state and durable meaning have one owner. Entry/exit
boundaries own validation, normalization, compatibility, redaction and policy.
Cache/performance duplication locks invariant, consumer and evidence constraints.
Fix shared causes at owner/invariant/seam/truth/boundary, never caller symptoms.

Explicit user-approved organization axes are material obligations with incidental
identifiers/cardinality/decomposition open. They may require table-driven scenarios
with shared mechanics or prohibit independent paths deciding the same semantic result;
never infer exactly one helper/model/function/table/class or use organization as oracle.

Compatibility states public/API/data/config posture and migration decision. Ordering
states safe consumer/publication/mutation/retirement order. Policy/dependency stay at
owning boundaries with valid layer/import direction. State/lifecycle identifies actual
committed/derived/cached/transient/mutable owner and lifecycle.

## 6. Gates and assurance

Gate Closure is derived, never proof from gate name. Schema owns rows, statuses,
reference groups, concern mappings and profiles; semantic review owns truth/applicability.
Core gate meanings:
- Owner-Level Fix: owning cause repaired;
- Ownership: clear single owner for behavior/policy/invariant/state/durable meaning;
- Source-Of-Truth Singularity: one durable owner; intentional duplication has distinct
  contract/direct verification;
- Source-Truth Minimality: no second durable signal only certifying an owned value;
- Boundary-Owned Policy: entry/exit policy at owner;
- Dependency Direction: valid repository layer/import direction;
- Outcome-Proof Fit: complete canonical A per observable claim;
- Verification: direct oracle, feasible evidence at stated boundary;
- Future Pressure: every known P treated without authorizing scope;
- Handoff Consumability: interface+H permit contract without architecture invention.

Source-Truth Minimality forbids second fields, registries, allowlists, identity markers,
policy seams, token heuristics, proof-surface/test names, comments or copied constants
used only for certification. Negative proof may reject invalid shape, stale mirrors,
boundary violations, incoherence, unauthorized consumers or drift; different coherent
values only if a named owner supplies closed vocabulary/immutable allowlist. Fixtures/
tests consume truth, never own production values, schemas, nodes, APIs, generated docs
or contracts.

One A per independently observable failure family owns Claim -> Failure -> direct
Oracle -> Proxy risk -> Evidence constraints -> Architecture seam. Verifies names exact
schema-valid R-NNN, D-NNN/concern or I-NNN; bare D never proves concern. Every accepted
outcome, assurance-required observable/lifecycle D/concern and observable durable I
has exact coverage, and every A participates in its appropriate Gate Closure row.

Oracle states its whole guard/outcome/state domain once, directly or by exact
canonical reference, and specifies the operation, observation interval and
independently expected result. For a retry guarantee, include unchanged
prerequisites. Observe each relevant event/state for throughout-operation invariants,
including transient violations restored before return. Read Claim, Failure, Oracle
and Evidence constraints together; repair any trace where Failure occurs while
all required observations pass. A proxy suffices only when it is the Claim.
Evidence constraints map admitted classes to coverage, independence, limits and
proxy risks without choosing non-architectural test implementation. Name seams only when themselves
architectural. No private identifiers, helper calls, selectors, fixture implementation,
regex, AST visitor shape, test layout, copied inventories or prose parsing as locked
oracle unless architectural. Organization proof avoids incidental private shape.

For each applicable conditional concern its D locks all semantics below, an exact
A.Verifies=D-NNN/concern covers observable failure, and Gate Closure uses that D/A.
Non-applicability needs evidenced view status, never bare assertion:
- negative_proof_fixture: exact invalid state, owning production boundary, direct
  oracle, evidence constraints, fixture quarantine; fixture-only values/recognition
  never enter production truth;
- state_data: name owners of relevant committed/derived/cached/transient/mutable state;
  trace its creation, every permitted transition and end of lifetime;
- migration_retirement: replacement, consumer order, retirement gate, migration checks,
  negative proof;
- temporal: define the invariant, enforcement owner and permitted reentrant/interleaved
  actions. Trace relevant external calls/synchronous callbacks against state changes,
  any guard installation/release and public observation order; show invariant
  preservation for permitted actions and specified rejection/no-mutation for rejected ones;
- atomicity: irreversible point, all fallible work before it, permitted later work,
  failure projection, direct oracle, evidence constraints;
- recognition: exact invalid state, target artifact, bounded recognizer, stop rule;
  reject open-ended syntax/JSONPath, token heuristics, general analyzer for behavioral
  inconvenience, feature-local scanners belonging at stable central boundaries.

## 7. Impacts, assurance, stops, interface

Canonical causality follows each record's dependencies: finish the requiring R/D
before I and each verification target before A. Reconcile earlier recording errors
or unresolved choices through authoring §4 and their affected dependents;
final section order remains schema-owned.

Impact Register alone owns each future durable documentation, diagram, registry,
contract, generated output, roadmap, schema, guardrail, ADR, source or other normative
transition as one I. Action and Surface identify the exact transition and target.
Authority references in Required by and Resulting authority are R/D IDs, for example `D-001` in both;
Contract requirement carries the future-work prose.

Every ready selected D targeting durable_impact appears in at least one I.Required by,
and every D named there targets durable_impact. R-only impacts create no D correspondence.
ADR transitions agree with I on target/action/durable surface/resulting authority/future
requirement. Apply the [ADR rules](../../../rules/architecture-decisions.md)
and consult the current ADR owner. Plan creation, replacement or retirement only after closing the
durable decision. Never infer lifecycle transitions, replace retired rationale silently,
or conflict with accepted ADR without explicit supersession. Every observable durable
transition has exact A.Verifies=I-NNN.

Assurance Register alone owns A; complete exact coverage for every observable I
before handoff. Stop Conditions alone owns H; every ready design
has at least one meaningful H: future evidence/conditions invalidate specified D/A/I
and require architecture resolution. This prevents contract redesign around
contradiction; H is not a current blocker.

Active designs/historical research cease being durable owners after implementation.
Tests consume, never own product/model/schema/architecture/documentation truth. Every
meaning-changing impact is mandatory and explicit, never optional/later rediscovery.

Contract Interface is a duplicate-free typed index. Read the repository-root-relative
`.agents/skills/change-contract/references/contract-vocabulary.json` for canonical Profile,
Obligations and no-obligation token; never copy tokens into another owner. Use the
no-obligation token alone. Sources/Requirements/Commitments/Assurance/Impacts/Stops
each exactly project their canonical set before set equality: Impacts only top-level
I, Stops only top-level H, no nested records or repeated bodies. Keep each A separately
falsifiable; downstream maps each family to complete Decision Trace/evidence route
preserving claim/failure/oracle/proxy risk/evidence constraints/seam.

Accepted R/D work bounds or prohibitions on moving work between lifecycle phases
require WORK_BUDGET_CLOSURE and A per independently observable budget failure; normal
projections carry owners/assurances. Token classifies accepted meaning, never invents
budget requirements. ADR Impact matches exact applicable I; D.Contract targets include
every schema-required concern target.

Interface preserves, never makes decisions. Expose exact classification, owner, scope,
truth, compatibility, ordering, policy, dependency, state/lifecycle, acceptance,
evidence, verification, durable-impact and unit-family commitments required by selected
concerns; all §2 forbidden-content rules apply.

## 8. Blockers and partial closure

B (never placeholders) states kind, affected gate, exact needed fact/decision, why
closure cannot continue, resolution and related records. Research B asks
exact answerable questions; user_decision B states the unresolved choice without
guessing. Open Blockers owns the complete B set.

BLOCKED contains only pre-blocker-valid analysis. Optional partial Readiness Matrix
ends at one failed/unresolved gate, references every B there; omit if nothing safely
evaluable. Never manufacture closure. DESIGN_NOT_REQUIRED has no current blocker and
proves existing closure with current R/E authority; small implementation is insufficient.

Retain only reached, pre-blocker-valid records in schema order. Unreached optional
sections may be omitted; every present table remains populated and subject to its rules.
DESIGN_NOT_REQUIRED needs evidence that existing architecture closes the outcome.

## 9. Diagrams

DG explains, never owns architecture. Use one or more only when prose cannot adequately
clarify a material question; no document-wide one-DG limit. Each has schema-approved
type, exact question, canonical support and exactly one non-empty schema-language
fence. Otherwise use exclusive evidence-backed None.

Each agrees with supporting D/A/I on owners, boundaries, sequence, state, failure/no-op,
effects and public observation order. Later durable diagrams are future
SOURCE_OF_TRUTH_DOCS scope represented by I; never edit diagram catalogs/Mermaid owners
during design.

## 10. Final Consistency Check

After lint, before any terminal result, reconcile frontmatter outcome/disposition
against every S/E/R/P/D/A/I/H/DG/B, derived view, current fact and interface projection.
Confirm all:
- exactly one evidenced disposition/canonical outcome owner; frontmatter outcome points
  to that R.Kind=outcome under every disposition;
- every required attribution, user/accepted upstream decision and exclusion preserved once
  through typed canonical edges;
- Impacts equals complete top-level I and Stops complete top-level H; neither owns/
  repeats bodies;
- diagrams only explain records; no execution content/completion claims.

Apply exact disposition profile:
- READY_FOR_CONTRACT: the resolved solution and P treatment agree with current
  requirements and facts; D carries the outcome, A assures it; every applicable
  concern/gate closed by exact owner, every non-applicable result evidenced, every observable claim directly/fully assured;
  every applicable durable/ADR transition and H complete/exactly projected;
  interface introduces no decision or downstream architecture invention.
- DESIGN_NOT_REQUIRED: current R/E closes exact outcome and proves each existing/
  non-applicable concern/gate result;
  no manufactured Decision Register, selected D or ready-only handoff.
- BLOCKED: Open Blockers contains the complete B set; only pre-blocker-valid records;
  optional partial matrix includes evaluated closure plus matching failed/unresolved
  gate/blocker set, as permitted by schema.

Any contradiction, orphaned semantic record, false source, incomplete transition,
proxy-only oracle or invented handoff decision blocks
regardless of lint/completeness.
