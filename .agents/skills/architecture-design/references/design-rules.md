# Architecture Design Rules

This file owns shared architecture semantics. Retain every loaded section throughout
the author/reviewer session; a complete read requires untruncated coverage.

## Reading map

Enter through the selected mode procedure first. This map does not start authoring
intake for a review, nor load semantic rules before a review's full lint gate.

- Authoring intake: read only this map and §§1–3 and §8 before classifying the evidence.
  Locate headings and use bounded section ranges. An early research-blocked path
  may stop there without developing candidates.
- Before any reached Decision Register or optional partial Readiness Matrix, read
  §§5–6. Before reached Impact Register, Assurance Register, Stop Conditions or
  Contract Interface, read §§5–7; before reached Diagrams, read §9. Retain loaded
  sections and apply all their rules; a research blocker does not waive reached-record rules.
- Before meaningful candidate comparison or a DESIGN_NOT_REQUIRED conclusion, read
  this entire file. It includes criteria that can invalidate a choice, regardless of
  when their records occur in the template. Retain the file during authoring.
- After clean full lint, apply the entire §10 Final Consistency Check. An early BLOCKED
  path reads §10 then, without manufacturing the sections its profile permits omitting.
- Terminal semantic review, review-and-repair and re-review: after clean full lint,
  independently read this entire file. Authoring shortcuts never narrow a terminal audit.
- Before finding admission, complete any unread part of this file.

Sections follow the dependencies: §1 purpose/dispositions; §2 record ownership/grammar;
§3 evidence/authority; §4 comparison; §5 commitments/freedom; §6 gates/proof;
§7 impacts/stops/interface; §8 current blockers; §9 explanatory diagrams; §10 final reconciliation.

## 1. Purpose, authority, dispositions

Produce one self-contained architecture decision graph for future Change Contract:
close every material downstream choice, preserve the exact blocker set, or prove no
new choice exists. This is readiness evidence, never implementation/completion evidence.

`design-artifact-schema.json` solely owns v4 grammar, shape, profiles, fields, reference
types, cardinality, order, mappings, projections and deterministic closure declarations.
`design_lint.py` only verifies them mechanically. These shared rules own truth and
sufficiency: required lint success cannot establish true evidence, proportionality,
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
| F | One viable architecture form and principal trade-off. |
| M | One material obligation axis across forms. |
| P | One known future pressure, treatment, closure, accepted cost/risk. |
| D | Selected architecture, locks, freedom, basis, dependencies, realization, rationale, contract targets. |
| I | Impact Register alone: one durable authority transition and complete future contract requirement. |
| A | Assurance Register alone: one independently observable claim/failure/oracle boundary and exact R, D/concern or I subject. |
| H | Stop Conditions alone: one future invalidating condition requiring architecture re-entry. |
| B | One current blocking fact/choice and resolution requirement. |
| DG | One explanatory diagram and supported canonical records. |

Source Coverage, Architecture Closure, Gate Closure and Contract Interface are
non-owning typed projections. CONTRACT is synthetic Gate Closure reference only:
no architecture ownership or proof of consumability. §7 owns exact interface projections.

Never paraphrase one norm into multiple canonical records. Common mandatory M
obligations refer to their owning R. Role-specific causality (observed E fact,
D.Rationale selection effect) may explain without creating another editable norm.
Duplicate/contradictory ownership blocks.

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
authority. S records each input identity/locator once; E.Source refers to S, E.Locator
only to its internal location, never repeating S.Locator. For stable text, E.Locator is `line N` or `lines N-M` in a code span;
use separate E rows for disjoint ranges. Path-only evidence is only for schema-listed
exceptions (new path, generated output, command/configuration surface); S still owns
the path. Raw search output, long quotations, research logs and private reasoning
transcripts are not evidence.

Source Coverage preserves every input losslessly by kind, with each schema kind once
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
with repository evidence or explicit user authority. Never silently omit/narrow a
named source or accepted decision.

Start authority selection at each affected durable value's current owner and direct
consumers. Copied inventories, exact-parity validators, tests, generated views and other
mirrors are not authority. Intentional duplication requires distinct durable concept,
owner, lifecycle, consumers, invariant and direct verification; otherwise remove mirror
or block unsafe source of truth.

## 4. Candidate analysis and proportionality

F is an architecture form, not contract profile/execution plan. Forms may extend/move
existing responsibility; create/replace/split/consolidate/retire seams; add boundary
validation/ports; separate/consolidate state; remove duplicate truth; add bounded
structural enforcement; or schedule later durable-source updates.

Compare two or three materially different viable forms; one only if evidence shows
every material alternative violates hard constraints.

F owns form/principal trade-off; M owns every material delta: observable behavior,
state/lifecycle, coordination/order, owner/seam/abstraction, compatibility/migration/
retirement, verification seam/failure family or durable artifact.
For each M × F cell, write `yes` when realizing F requires carrying M, otherwise `no`.
Common mandatory
obligations contain the canonical R ID. Every selected obligation has exactly one
D.Realizes owner.

Fill `Independent authority` with `none` or comma-separated R/E IDs; put explanations
outside the cell. An accepted R must require this exact M obligation. Otherwise,
R/E must establish a concrete failure of an accepted norm that this obligation
prevents in the selected form, with no simpler repair. Work needed only because an
unselected form introduces its own mechanism has `none`; retain the M row and its
per-form membership. For example, selected F-001 computes directly; unselected
F-002 adds a cache requiring invalidation. Stale-cache evidence and a correct-results
norm do not require F-001 to acquire cache invalidation: that M row has `none`.
Mechanisms, P, convenience and downstream artifacts cannot authorize themselves.

Selection order:
1. Reject violations of accepted outcomes, mandatory constraints, repository authority
   or applicable gates.
2. Compare survivors on owner fit, hard constraints, migration cost, evidence strength,
   truth safety, compatibility, drift risk and every M axis.
3. Evidence-backed future pressure breaks ties only where neither form is strictly simpler.
4. Select or record exact B set.

Viability preserves every accepted outcome/mandatory constraint. For two viable forms,
establish strict simplicity by naming at least one material obligation required only
by the alternative and checking that none is required only by the selected form, with
every accepted norm preserved. Any obligation required only by the selected form
defeats that claim. Line/declaration count, precedent, convenience, test ease, speculative
flexibility and specification completeness cannot establish it.

Each selected-unique obligation needs independent authority for that exact axis or a
concrete evidenced failure violating an accepted norm, prevented by this obligation
and not by a simpler repair. Strictly simpler viable forms and unsupported removable
organization preferences block as DISPROPORTIONATE_SOLUTION; never manufacture a user
decision for complexity. Incomparable material trade-offs require user_decision B and
BLOCKED; reviewer preference cannot decide. No global least-complex form is required.
Approval covers compared material axes/deltas only; later material obligations require
new decisions unless already forced by an accepted norm. Mandatory constraints may
justify in-scope work or block, never expand scope.

Before selection inspect request, active plan/files, documentation, historical
research, code comments, tests, repository rules and read-only source-query output
for known pressure. Each P records evidence, absorbed/deferred/rejected treatment,
closure references and accepted cost/migration risk. If none exists and profile permits
none, say so without future-proofing claims. Pressure not accepted as outcome/mandatory
constraint only breaks proportional ties; it cannot justify present obligations.
Deferred pressure never silently enters present scope.

## 5. Closure and implementation freedom

Every selected commitment is D: Lock is architecture the contract preserves, Open
is freedom inside it. Basis/Form/Realizes/Depends on/Contract targets/Rationale give:
source/repository fact -> accepted R/E -> D -> exact contract target.

Schema owns concerns, target mappings, reference types and acyclic dependencies.
Each applicable concern is determinate and D-owned; each D necessary, evidenced,
selected-F-consistent and sufficient for its targets. Architecture Closure projects
concern-owning D exactly forward/reverse; permitted non-applicability is evidenced.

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
- Solution Proportionality: complete §4 F/M/R/E reconstruction passes;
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

Check whether the Oracle can report success when the stated Failure occurs within
declared coverage. If so, it does not verify the Claim. A proxy suffices only when
it is the Claim. Evidence constraints state admissible classes, coverage boundaries
and proxy risks without
choosing non-architectural test implementation. Name seams only when themselves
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

Ready canonical causality: D -> top-level Impact Register I -> Assurance Register A
(every exact I assurance) -> top-level Stop Conditions H -> Contract Interface.
Later stages consume finished records, never create/alter earlier meaning.

Impact Register alone owns each future durable documentation, diagram, registry,
contract, generated output, roadmap, schema, guardrail, ADR, source or other normative
transition as one I. Action and Surface identify the exact transition and target.
Authority references in Required by and Resulting authority are R/D IDs, for example `D-001` in both;
Contract requirement carries the future-work prose.

Every ready selected D targeting durable_impact appears in at least one I.Required by,
and every D named there targets durable_impact. R-only impacts create no D correspondence.
ADR transitions agree with I on target/action/durable surface/resulting authority/future
requirement. Consult current ADR owner; create/supersede/retire only after closing the
durable decision. Never infer lifecycle transitions, replace retired rationale silently,
or conflict with accepted ADR without explicit supersession. Every observable durable
transition has exact A.Verifies=I-NNN.

Assurance Register alone owns A; create it only after complete Impact Register, with
exact coverage for every observable I. Stop Conditions alone owns H; every ready design
has at least one meaningful H: future evidence/conditions invalidate specified D/A/I
and require architecture resolution. This prevents contract redesign around
contradiction; H is not a current blocker.

Active designs/historical research cease being durable owners after implementation.
Tests consume, never own behavioral/model/schema/architecture/documentation truth. Every
meaning-changing impact is mandatory and explicit, never optional/later rediscovery.

Contract Interface is a duplicate-free typed index. Read [the adjacent Change Contract vocabulary](../../change-contract/references/contract-vocabulary.json) for canonical Profile,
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
comparison/closure cannot continue, resolution and related records. Research B asks
exact answerable questions; user_decision B states the unresolved choice without
guessing. Candidate Result lists every B.

BLOCKED contains only pre-blocker-valid analysis. Optional partial Readiness Matrix
ends at one failed/unresolved gate, references every B there; omit if nothing safely
evaluable. Never manufacture closure. DESIGN_NOT_REQUIRED has no current blocker and
proves existing closure with current R/E authority; small implementation is insufficient.

Blocked comparison preserves
pre-blocker-valid candidate work with exact B result, never ready-shaped inventions.
Keep Candidate Analysis and its scalar fields. In BLOCKED, omit unreached Forms,
Material-Obligation Delta or Future Pressures; retain any reached subset in schema
order. Every present table remains populated and subject to its existing rules.
DESIGN_NOT_REQUIRED needs evidence no form selection is required.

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
against every S/E/R/F/M/P/D/A/I/H/DG/B, derived view, current fact and interface projection.
Confirm all:
- exactly one evidenced disposition/canonical outcome owner; frontmatter outcome points
  to that R.Kind=outcome under every disposition;
- every named source, user/accepted upstream decision and exclusion preserved once
  through typed canonical edges;
- Impacts equals complete top-level I and Stops complete top-level H; neither owns/
  repeats bodies;
- diagrams only explain records; no execution content/completion claims.

Apply exact disposition profile:
- READY_FOR_CONTRACT: true candidate viability, every material delta, independent
  authority, selection, realization, dominance and P treatment; selected D carries
  outcome, A assures it; every applicable concern/gate closed by exact owner, every
  non-applicable result evidenced, every observable claim directly/fully assured;
  every applicable durable/ADR transition and H complete/exactly projected;
  interface introduces no decision or downstream architecture invention.
- DESIGN_NOT_REQUIRED: current R/E closes exact outcome and proves each existing/
  non-applicable concern/gate result; Candidate Analysis resolves no required design;
  no manufactured Decision Register, selected D or ready-only handoff.
- BLOCKED: Candidate Analysis resolves complete B set; only pre-blocker-valid records;
  optional partial matrix includes evaluated closure plus matching failed/unresolved
  gate/blocker set, as permitted by schema.

Any contradiction, orphaned semantic record, false source, incomplete transition,
proxy-only oracle, disproportionate mechanism or invented handoff decision blocks
regardless of lint/completeness.
