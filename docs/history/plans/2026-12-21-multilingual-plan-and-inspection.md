# Change Contract

## Goal

Archway admits independent language projects into one immutable Plan and inspects them in one check with a shared permission graph, original-input ledger and report. Real Dart and an alternate private implementation exercise the boundary together. The public CLI accepts explicit Dart projects under policy 4 and emits response 6 with project-specific metadata while preserving the existing work bounds.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `multilingual` | docs/planning/designs/2026-12-21-multilingual-plan-and-inspection.md |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `instructions` | AGENTS.md |
| Other | `grants` | architecture.yaml |
| Other | `lifecycle` | docs/planning/README.md |
| Other | `catalog` | docs/adr/README.md |
| Other | `contracts` | contracts/README.md |
| Other | `testing` | .agents/rules/testing.md |
| Other | `verification` | .agents/rules/verification.md |
| Other | `process` | tool/ci/README.md |
| Other | `package` | .github/workflows/dart-package.yml |
| Other | `workflow` | .agents/skills/change-contract/SKILL.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `SEAM_MIGRATION`, `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `shared-verdict-decision` | A grant invents an edge | A-001, R-001, R-003, R-004, D-001, D-008, I-012 | Unit 11 | `shared-verdict` |
| `public-isolation-decision` | Hidden launch fails early | A-002, R-006, R-007, D-001, I-011 | Unit 11 | `public-isolation` |
| `active-vocabulary-decision` | An installed dormant namespace passes | A-003, D-002, I-002 | Unit 2 | `active-vocabulary` |
| `plan-reuse-decision` | A lookup hides a project scan | A-004, R-002, D-002 | Unit 1 | `plan-reuse` |
| `shared-views-decision` | Deduplicated names mask copying | A-005, D-003 | Unit 3 | `shared-views` |
| `request-domains-decision` | A later filter hides a wrong probe | A-006, D-003, D-004 | Unit 3 | `request-domains` |
| `selective-joins-decision` | Rebuilding yields identical answers | A-007, R-002, D-004 | Unit 4 | `selective-joins` |
| `first-overlap-decision` | Second capable binding starts instead | A-008, R-002, D-005 | Unit 11 | `first-overlap` |
| `safe-retirement-decision` | First cleanup failure leaks a sibling | A-009, D-005 | Unit 9 | `safe-retirement` |
| `eligible-assignment-decision` | A foreign failure poisons a winner | A-010, R-005, D-006, I-010 | Unit 7 | `eligible-assignment` |
| `evidence-integrity-decision` | A foreign source enters while status stays incomplete | A-011, D-006 | Unit 6 | `evidence-integrity` |
| `cell-window-decision` | Peak stays 128 under batching | A-012, R-002, D-007 | Unit 8 | `cell-window` |
| `namespace-batches-decision` | Sorting masks speculation | A-013, R-002, D-007 | Unit 8 | `namespace-batches` |
| `pending-reads-decision` | A stale future survives failure | A-014, R-002, D-007 | Unit 8 | `pending-reads` |
| `decode-freshness-decision` | Same-length change hits | A-015, R-002, D-007 | Unit 8 | `decode-freshness` |
| `digest-retention-decision` | Aliased buffer masks changed last byte | A-016, R-002, D-007 | Unit 8 | `digest-retention` |
| `inventory-retention-decision` | Wide listing survives eviction | A-017, R-002, D-007 | Unit 8 | `inventory-retention` |
| `graph-demand-decision` | Per-project graphs yield same module edges | A-018, R-002, D-008 | Unit 11 | `graph-demand` |
| `cheap-order-decision` | Always sorting looks stable | A-019, R-002, D-008 | Unit 10 | `cheap-order` |
| `replay-budget-decision` | Only overlap triggers workers | A-020, R-002, D-008 | Unit 10 | `replay-budget` |
| `original-routes-decision` | First failure stops replay | A-021, R-005, D-008 | Unit 10 | `original-routes` |
| `commit-before-callback-decision` | Late snapshot looks identical on success | A-022, R-004, R-005, D-008 | Unit 10 | `commit-before-callback` |
| `explicit-projects-decision` | CLI converts empty projects | A-023, R-008, D-009, I-006, I-007, I-008, I-002 | Unit 12 | `explicit-projects` |
| `project-versions-decision` | Last SDK copied everywhere | A-024, R-008, D-009, I-003 | Unit 12 | `project-versions` |
| `coherent-release-decision` | Updated hashes conceal stale reader | A-025, R-008, D-009, I-005, I-009 | Unit 12 | `coherent-release` |
| `selection-authority-decision` | Valid links hide contradictory overlap | A-026, R-006, D-001, I-001 | Unit 11 | `selection-authority` |
| `published-guidance-decision` | Current header hides stale example | A-027, I-004, I-008 | Unit 12 | `published-guidance` |
| `decode-capacity-decision` | Shared quota underfills one encoding | A-028, R-002, D-007 | Unit 8 | `decode-capacity` |
| `folder-capacity-decision` | Another configuration reuses spelling | A-029, R-002, D-007 | Unit 8 | `folder-capacity` |
| `local-witness-decision` | Foreign source fills vacancy | A-006, D-003, D-004 | Unit 4 | `local-witness` |
| `forbidden-domains-decision` | Exact filtering drops uncertain directory | A-006, D-003, D-004 | Unit 5 | `forbidden-domains` |
| `query-order-decision` | Wrong selector wins over bad policy | A-003, D-002, I-002, I-004 | Unit 12 | `query-order` |
| `project-identity-decision` | A sorted list rewrites pointers | A-004, R-002, D-002 | Unit 1 | `project-identity` |
| `binding-failure-decision` | Failed first project skips sibling | A-009, D-005 | Unit 11 | `binding-failure` |
| `declaration-dispatch-decision` | Union accepts foreign section | A-003, D-002, I-002 | Unit 2 | `declaration-dispatch` |
| `binding-identity-decision` | Map overwrite hides duplicate | A-003, D-002, I-002 | Unit 11 | `binding-identity` |
| `deferred-adapters` | Public compiler or framework support leaks from private proof | R-007, P-002 through P-004 | Out of Scope | `public-isolation` |
| `joint-ownership` | Overlapping claims silently change eligibility | H-001 | Out of Scope | `binding-identity` |
| `compiler-boundary` | Executable policy or unobservable compiler inputs bypass admission | H-002 | Out of Scope | `public-isolation` |
| `budget-exception` | Costs shift or state survives check | H-003, R-002 | Work Budget And Cost Displacement | `plan-reuse` |

## Repository Evidence

- `architecture.yaml:29` / grants: CLI can compose Dart and Inspection while Assessment can use only Plan -> keep opener selection out of pure policy and assessment.
- `docs/adr/ADR-0009-overlap-adapter-preparation.md:23` / decision: one selected format governs both paths -> publish the successor with mixed composition.
- `lib/src/cli/cli.dart:75` / check: CLI awaits Inspection before rendering and injects Dart again at line 129 for policy commands -> share selection and propagate callback exceptions.
- `lib/src/cli/invocation.dart:183` / precedence: selector admission precedes policy and target normalization -> move only vocabulary checks to the loaded decision path.
- `lib/src/policy_loading/policy_schema.dart:49` / shape: loader checks a literal version and passes one format through shape admission -> derive current discriminator from policy authority and route vocabulary by active selection.
- `lib/src/policy_loading/dependency_rule_admission.dart:37` / nested rules: bare names and selectors share one argument -> trace entrypoints and constraints as well as top-level selectors.
- `lib/src/policy_loading/policy_admission.dart:177` / projects: original pointers precede sorting -> keep source order distinct from processing order.
- `lib/src/core/plan/plan.dart:273` / declarations: selected dependencies use a single vocabulary -> bind on project and index once.
- `lib/src/inspection/corpus.dart:393` / inventory: one manifest match triggers preparation -> dispatch among searching profiles before child visits.
- `lib/src/core/assessment/project_evidence.dart:159` / request: all requests take corpus.files and Dart computes nonmembers at `lib/src/adapters/dart/dart_adapter.dart:235` -> partition before native filtering.
- `lib/src/core/assessment/membership.dart:224` / join: coverage takes the Plan format also used by forbidden paths at `lib/src/core/assessment/forbidden_paths.dart:275` -> distinguish local profiles from global occupancy.
- `lib/src/core/assessment/assessment.dart:52` / discovery: all projects contribute before coverage and conflict loops -> change all three and failed attribution together.
- `contracts/assignment/assignment_reference.dart:4` / oracle: input supplies discovery completeness and `test/contracts/assignment_test.dart:17` reads finite fixtures -> replace that shortcut in reference and consumer.
- `lib/src/core/assessment/project_evidence.dart:592` / indexing: accepted context cells populate the source index -> validate request provenance before indexing and before graph use.
- `lib/src/inspection/inspection.dart:255` / release: discard precedes a sequential retirement loop without isolation -> protect subsequent releases from thrown callbacks.
- `lib/src/inspection/inspection_adapter_binding.dart:31` / capabilities: paired preparation is visible only after opening -> resolve eligibility before early open.
- `lib/src/adapters/dart/dart_adapter.dart:44` / identity: a getter exposes shared SDK state -> preserve evidence attributable to each admission.
- `lib/src/adapters/dart/packages.dart:47` / retention: lexical spellings and per-encoding decodes have different admission limits -> measure both through extraction release.
- `lib/src/observations/observed_inputs.dart:650` / replay: collecting replay owns its own dispatch threshold -> vary preparation independently.
- `lib/src/inspection/inspection.dart:465` / publication: callback precedes Report construction -> commit first.
- `contracts/json/policy.schema.json:13` / projects: array lacks minimum and `lib/src/bootstrap/bootstrap.dart:160` writes an empty list -> switch both with root and examples.
- `contracts/json/public-result.schema.json:1460` / metadata: global keys reach `lib/src/cli/cli_output.dart:226` and `tool/installed_package_smoke.dart:679` -> replace both writer and strict reader.
- `tool/validation/generate_contracts.dart:244` / derivatives: generator reads both versions before producing exports, reference, constants, patterns and receipt -> keep schema projections generated.
- `contracts/run_tests.dart:25` / inventory: verification hashes every contract file -> refresh receipt even when only assignment changes.
- `contracts/json/fixtures/check-empty.json:18` / successful case: EMPTY_PLAN accompanies no coverage projects -> replace with prepared empty scope and update indexed controls.
- `test/contracts/public_contract_test.dart:420` / parity: standalone export definitions are compared with public result -> retain generated binding and check actual negative envelopes independently.
- `test/inspection/adapter_boundary_test.dart:31` / alternate: .unit and unit.meta have a private vocabulary -> exercise two actual formats without registering a production adapter.

## Boundaries

Owner: CLI composes bindings. Policy loading admits bytes. Plan owns immutable selection and permission. Inspection owns corpus, scheduling and publication. Assessment owns assignment, structure, graph and Report data. Dart owns native work. Observations owns replay. Contracts own external shapes.
In Scope: R-001 through R-006 and R-008, all D-001 through D-009 locks and I-001 through I-012, including direct consumers, doubles, proofs and authoritative documentation. Each A reference below imports its full oracle and constraints at the named seam. Reapply integrated cases once their last consumer lands.
Out of Scope: R-007 and P-002 through P-004 exclude TypeScript, Node, npm, framework inference, production mixed selection and a general registry. No install, generation or project execution during inspection. No inferred process import, new grant or Explorer implementation change. Stop for architecture re-entry under H-001 for overlapping claims or joint ownership, H-002 for executable policy, unobservable inputs or expanded compiler contracts, H-003 for infeasible bounds or cross-invocation mutable state.
Source of Truth: D-001 to D-004. CLI supplies each binding once. Only immutable vocabulary reaches policy. Plan retains no runtime handle or file access. One bound format supplies each project ID discriminator, vocabulary, label and eligibility, with version and repeat diagnostic from its binding. One path and permission relation feeds queries and observed targets. Schemas own shape and current versions. Use existing generation to supply runtime discriminators and schema-derived constraints. Remove copied authority in readers, fixtures and parity checks. Keep independent worked expectations and installed observations distinct from runtime derivation.
Compatibility: D-009 and R-008 replace both pre-release contracts outright. Policy 4 alone, same closed keys, at least one explicit Dart project. Reject other integers at /version with POLICY_VERSION_UNSUPPORTED and empty projects at /projects with POLICY_SCHEMA_INVALID. Response 6 alone for every JSON stream including early errors and export stderr. Closed tool_versions has archway and projects. For check with an accepted Plan include every declared project in comparePlanText ID order, even failed, cancelled or unopened. Each closed row requires project_id, nonempty adapter_version from the binding and runtime_version as a reliably identified nonempty admission value even on failure, otherwise null. All other cases use []. Keep metadata outside coverage, identical in compact and full. Preserve help, version text, command grammar, streams, exit mapping and Dart public descriptors. Replace examples, installed readers, fixtures, hashes and generated outputs together. No fallback, conversion, transition guide or persisted state migration.
Order Constraints: Each unit lands with its callers and direct proof. Keep one live path and runnable public behavior until the single D-009 switch. Use private owner inputs before enabling end-to-end mixed composition. No mixed external output. Publish the successor when selection changes. Regenerate and check receipts whenever inventoried bytes change. The shared handoffs require more than eight units because request views feed distinct structural and assignment consumers which must converge with safe retirement before one mixed publication. Splitting contracts would separate these prerequisites from the same release and replay proof.
Temporal Surface Closure: D-005, D-007 and D-008 govern every exit. Compare IDs with comparePlanText. Only the first overall project may overlap, including empty views, under isolation, uncancelled runtime, inert opening and paired capability. Await discovery including retry and preparation. Otherwise open on first use after traversal. Freeze every admission before one assignment, acquire in order, retire before ordered merge including failed suppliers, qualify then replay before commit. No callback may restart detached work. Offer recheck once only to a supplied callback after complete commit.
All-Or-Nothing Failure Boundary: No partial Plan or split public release. Preserve read and cancellation precedence before admission. Retain observed files, gaps, originals and independent denials after operational failure. No fresh native scheduling on cancellation. Unfinished coverage stays failed or unattempted. Preserve launch refusal after unconfirmed termination. Discard untransferred resources and independently release sessions even on exceptions. Record operational failures, propagate unexpected errors after cleanup. Require successful replay, no cancellation, unknowns or blocking diagnostics, complete projects and assigned fully analyzed files before absence or unmatched warnings. Otherwise incomplete after Plan acceptance. A synchronous callback throw escapes unchanged with no retry, rollback, report return or CLI rendering. Recheck rereads originals without changing committed data. No atomic filesystem snapshot.
Negative Proof And Fixture Quarantine: Private injection only. No environment, files or public switch select fixtures. Exercise invalid cases beside reachable positives. Preserve original pointers and inputs. Use independent raw assignment cases and hand-enumerated graph and domain expectations. No test-only production exports or copied truth. Keep target eligibility separate from source checks.
Bounded Recognition Scope: D-002 through D-004 and D-006 limit recognition to closed policy and result shapes, active namespaces, case-sensitive final extensions, distinct partial suffix possibility, profile manifests, existing path grammar and admitted project, source and context identities. No general syntax scanner. Apply H-001 through H-003 before widening.
Work Budget And Cost Displacement: R-002. Construct once per load and Plan as A-004, one global enumeration plus explicit lost-delivery recovery and at most one partition as A-005. Update only demanded domains and requalify on conflict growth as A-007. Maintain D-007 bounds during admission and acquisition, including all A-012 through A-017 and A-028 through A-029 cutoffs. Replay all originals under A-020 and A-021. Freeze one shared graph only on demand, order and group after qualification under A-018 and A-019, freeze metadata once after retirement. Queries reuse indexes without project rescans or version probes. Release template lookup after admission, views and openers with check, qualifications with batch, native caches with extraction and indexes with Plan. Retain only recheck evidence for the offered function as needed. Drain without repeating acquisition on cleanup. No installation or rollback workload exists for a read-only check. Measure actual visits, retained entries and transient copies across phases, including failed paths. Reject shifted work even with equal output.

## Execution Units

### [x] Unit 1: Bind each declared project to immutable vocabulary

Owner: Plan
Boundary: Project identity and source lookup under the current single selection
Verification Profile: `REFACTOR`
Change: Replace the stored adapter string with its format and derive the ID. Carry original indexes, roots and declaration order independently of processing order. Reuse the admission map and build immutable extension and namespace lookups once. Route selected dependencies, declarations, placement keys and entry demand through project data. Update constructors and callers together. Keep the existing single selection solely for consumers still awaiting conversion, with no parallel stored project identity. Use namespace lookup for entry selection and extension lookup for active source recognition on the current path.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `plan-reuse` | Repeated templates, IDs across loads and increasing project counts | Construct, query repeatedly and release | One decode per admitted input, one parse per distinct template and one build per applicable index with no file by project allocation | Include unsuccessful loads and interleaved loads with identical IDs but different vocabulary. Count materialized entries and actual traversals throughout. Repeat after mixed loader integration. |
| `project-identity` | Out-of-order projects sharing a format | Construct Plan and resolve declared project data | Bound immutable identity determines ID, roots, sections and keys with original indexes preserved | Compare source order to processing order. Mutating original collections must not change Plan. |

Depends On: None

### [x] Unit 2: Resolve policy vocabulary at the owning project

Owner: Policy loading
Boundary: Admission through Plan publication, including private multi-format loader inputs
Verification Profile: `BEHAVIOR_CHANGE`
Change: Replace the loader format parameter and all callers with immutable vocabulary. Resolve active projects before dependent checks. Dispatch named rules, direct shapes, dependency rules, package bindings, discovery, membership, reachability and examples by namespace or referenced project. Preserve template reuse and original pointers. Exercise mixed inputs at the loader. CLI and Inspection still supply only their existing selection. Keep current empty selection behavior until the public switch. Before the remaining consumers convert, use a derived single-format access only where the caller supplies exactly one format. No arbitrary first format may be chosen for mixed inputs.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `active-vocabulary` | Repeated and competing project definitions | Admit selectors, bindings and examples | Active vocabulary alone decides names, keys and sections at original pointers. Later duplicate ID or conflicting adapter fails before publication | Compare actual loaded identity, policy hash and original error locations on valid, invalid, inactive and mixed inputs before opening. |
| `declaration-dispatch` | Equal native spellings and distinct project sections | Admit declarations and select demands | Each project accepts only its own sections, alphabet, names and package keys at original pointers | Include repeated format use, unknown fields and unsupported keys alongside reachable valid controls. |

Depends On:
- Unit 1 — produces: project indexes and derived IDs; consumed as: schema and semantic dispatch

### [x] Unit 3: Partition one discovery into shared request views

Owner: Inspection corpus
Boundary: Enumeration through delivery of demand to each project
Verification Profile: `BEHAVIOR_CHANGE`
Change: Use active extensions for all scope purposes including links, exact warnings and gaps. Dispatch exact and additional main probes by profile manifest before descending. Keep one sorted corpus and deliver read-only format projections plus only applicable declaration, main, structural and entry demands. Preserve Dart-only strict libraries and native root filtering after projection. Replace the whole-corpus request constructor and update all consumers and doubles. Compare the existing Dart acquisition bounds on both sides of request replacement. The transfer baseline later isolates lifecycle costs.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `shared-views` | Identical and overlapping roots | Enumerate and deliver requests | One traversal and recording per source, original single-format sequence or one partition with shared references | Separate discovery work from native membership, replay and explicit recovery. Inspect storage and traversal events including temporary copies. |
| `request-domains` | Two manifests, links, exclusions and disjoint suffixes | Visit parents and children and issue requests | Ordered views include outside-root files, empty views still reach admission and only applicable demands and manifest probes occur | Order main probes before child visits and preserve completed scopes, physical refusals, declarations and entry demands. |

Depends On:
- Unit 2 — produces: project-resolved discovery and entry demands; consumed as: inventory purposes and request inputs

### [x] Unit 4: Qualify package membership and placement by profile

Owner: Assessment
Boundary: Package joins, declarations, placement, required files and occupancy
Verification Profile: `BEHAVIOR_CHANGE`
Change: Use the profile project for native names, manifests, membership, placement, declaration roles and exact source domains. Keep main evidence suffix independent. Restrict indexes to demanded domains, preserve prepared binding-qualified addresses and conditional reuse, and requalify dependent obligations on either conflict-set growth. Keep global node and original owns occupancy across the union.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `selective-joins` | None, one or overlapping profile demands | Resolve conditional obligations and finalize | Only demanded indexes built once per batch, prepared collision keys stay distinct and unchanged joins survive. Either growing conflict set refreshes dependent decisions | Count actual builds and row visits with repeated obligations, equal native names under distinct binding keys, changed and unchanged original inputs. Compare results to independently expanded cases. |
| `local-witness` | Shared owner and disjoint profile witnesses | Remove a sole matching source and swap manifests | Global occupancy survives while local membership, declarations and placement lose only their own witness | Include independent original owns indexes, declaration and entry evidence with equal names and unequal alphabets. |

Depends On:
- Unit 3 — produces: shared source and manifest domains; consumed as: membership and occupancy inputs

### [x] Unit 5: Separate local and global forbidden selections

Owner: Assessment
Boundary: Forbidden path dispatch and final removal of global Plan format reads
Verification Profile: `BEHAVIOR_CHANGE`
Change: Resolve profile branches with their project and unqualified branches with the active union. Preserve main endpoints, exact and partial suffix pruning, physical gap qualification and folded placement decisions. Remove remaining singular Plan format access for declared projects and migrate direct callers. Until publication preserve the existing empty-policy vocabulary only for the current empty selection.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `forbidden-domains` | Exact and partial selectors with source and directory gaps | Resolve global and profile-bound forbidden branches | Exact gaps use selected extensions, partial suffixes test possibility and unresolved directories reach every intersecting unpruned domain | Include both main and source domains, folded endpoints, exclusions and safe prunes. |

Depends On:
- Unit 4 — produces: qualified coverage and placement domains; consumed as: forbidden witness and uncertainty selection

### [x] Unit 6: Reject foreign admissions and dependency facts

Owner: Assessment
Boundary: Request identity through repeated evidence and graph eligibility
Verification Profile: `BEHAVIOR_CHANGE`
Change: Validate returned evidence against the issuing request, context descriptors and admitted source view before candidate indexing. Quarantine incompatible descriptors and foreign cells. Preserve distinct candidates and repeated cells. Validate facts against their supplying source and context before reconciliation. Withhold dissent and conflicted evidence while retaining independent proofs and legitimate global targets. Carry incomplete discovery or work through existing diagnostic channels.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `evidence-integrity` | Valid cells alongside foreign or conflicting evidence | Index, reconcile and project both supplier orders | Only admitted candidates and agreeing qualified facts survive. Affected discovery or work remains incomplete and independent denial survives | Vary source identity independently from a legitimate foreign target. Check both orderings through production qualification with private suppliers. |

Depends On:
- Unit 3 — produces: format-specific request and source view; consumed as: admission and fact boundary

### [x] Unit 7: Limit assignment uncertainty to eligible projects

Owner: Assessment
Boundary: Initial assignment through late conflict, coverage and attribution
Verification Profile: `BEHAVIOR_CHANGE`
Change: Use ordered eligible projects for discovery, work, conflict downgrades and failed counts. Update the independent assignment reference and its fixture consumer together from raw project records, suffixes and observations. Transfer existing permutation, duplicate, unsupported and descriptor guarantees. Refresh contract inventory and design revision for the changed reference in this same unit.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `eligible-assignment` | Raw suffix sets, projects, observations and context pairs | Assign and qualify work then replay | Missing eligible evidence dominates. Otherwise zero, one and many distinct pairs yield missing, assigned and ambiguous. Late eligible conflicts fail without reassignment | Compute eligibility independently from explicit suffix sets, project records and original observations. Include identical context IDs in different projects and candidate-free sources. Include only eligible conflicted IDs, sorted and deduplicated, and never count failed assignment as complete. Check project diagnostics and per-file failed counts. |

Depends On:
- Unit 1 — produces: ordered extension lookup; consumed as: supplier eligibility
- Unit 6 — produces: quarantined candidate pairs and repeated groups; consumed as: assignment and work inputs

### [x] Unit 8: Characterize Dart extraction work before changing transfer

Owner: Dart acquisition
Boundary: Independent cost baseline for the existing compiler session
Verification Profile: `REFACTOR`
Change: Establish a reproducible baseline for the current request-to-release boundary under the D-007 workloads. Retain existing owner protection and use temporary measurements for lifetime, operation counts and peaks. Compare the same events on the replacement as part of each consuming change. This result governs native transfer costs without rewriting acquisition or introducing permanent instrumentation. Preserve the full comparison inputs and expected counts for subsequent units without committing measurements.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `cell-window` | Over two windows and a blocked head | Settle and refill Dart cells | Capacity 128, prefix refill, lazy access, serial barriers, original context and ordered drain on every exit | Exercise real Dart scheduling with more than two windows, context switches, part ownership and early directive failure. Check that work is not shifted into admission. |
| `namespace-batches` | Full namespace batch plus tail | Reverse settlement with failures and cancellation | At most 24 overlap, all settle before ordered publication and the next batch | Observe each start, publisher and settlement in the actual directive path, including work issued before failure. |
| `pending-reads` | Overlapping and separated pending requests | Resolve targets, roots, folders and metadata | One entry per eligible pending group, seal before native access and fresh entry for later or reentrant work | Trace pending intervals, callbacks, faults and observations for targets, roots, folders and metadata. Preserve every supplying route. |
| `decode-freshness` | Repeated valid, changed and invalid Pub text | Observe and decode across extractions | Fresh text recorded each time, only identical successful same-path decodes reused within extraction | Use actual Pub input acquisition and change text without changing its length. Observe the whole extraction. |
| `digest-retention` | Mutable buffers and exact size boundaries | Read, compare, hash and evict | Full fresh byte equality only. Ordinary cap 64 entries and 4 MiB, manifest cap 32 and 128 KiB. Private copies expire with owner | Exercise both manifest and ordinary limits, exact cutoffs and adjacent sizes, including lockfiles and package configuration. Observe private retention across requests through owner release. |
| `inventory-retention` | Empty, wide and changed directories | List, compare and replay | Only equal listings reuse hashes. Peaks at most 128 directories and 8192 children, no oversized retention | Exercise both caps independently with empty and wide directories and new owner lifetimes. Compare original observation identities through replay. |
| `decode-capacity` | Both encodings at capacity and adjacent UTF-16 lengths | Replace, bypass and retry values | Per encoding retain at most 16 paths of at most 32768 units. Eligible same-path replacement works at capacity, failures and overflow never evict | Vary each limit independently, include supplementary characters and compare cold and warm work across preparation, extraction and a new project. Count all transient retention and exclude any shifted decoding. |
| `folder-capacity` | POSIX and ineligible configurations with varied root and package URI | Resolve sequentially through two extractions | First 1024 eligible non-null keys only, configuration and combined root plus package each at most 1024 UTF-16 units. Fresh physical proof even on hits | Use sequential requests, valid and non-file URI results and distinct configuration bases. Count peaks and actual resolution work from preparation through release and a second extraction. Require the same physical proof obligations on hits and misses and no displaced work. Require no IOOverrides, plain absolute POSIX configuration path, string root URI and absent, null or string package URI. Null and absent normalize to empty. Key by configuration, root and package. |

Depends On:
- Unit 3 — produces: project-filtered request inputs; consumed as: real Dart extraction workloads

### [x] Unit 9: Make session transfer and retirement failure-safe

Owner: Inspection
Boundary: One invocation from opening through cleanup on the existing binding path
Verification Profile: `BEHAVIOR_CHANGE`
Change: Move paired capability knowledge before opening. Preserve native transfer ownership, capture reliable identity with each project admission, and protect all preparation, admission and acquisition exits. Stage detached work. Drain issued work, discard outstanding preparation and detach each session before independent release. Keep the launch guard and cancellation coverage. Keep Dart scheduling, reads and caches with the extraction owner. Preserve current wire projection until publication. Reapply the extraction baseline to changed transfer and release on every exit.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `safe-retirement` | Several sessions and partially transferred resources | Interrupt or fail each ownership transfer | One release per resource, no revived or newly scheduled cancelled work, independent cleanup and retained operational errors. Unexpected errors escape after cleanup | Observe native transfer, start, publication, discard and release events including unreturned resources and thrown callbacks. Require independent bindings to proceed when permitted and unexpected failures to propagate after cleanup. Repeat with distinct bindings when composed. |

Depends On:
- Unit 3 — produces: project-scoped requests; consumed as: native admission and transfer
- Unit 8 — produces: observed extraction baseline at the transfer boundary; consumed as: before and after comparison under changed resource ownership

### [x] Unit 10: Commit findings after independent replay

Owner: Inspection
Boundary: Retired evidence through Report and checked-input notification
Verification Profile: `BEHAVIOR_CHANGE`
Change: Merge all observations after retirement in project order. Preserve original attribution, parallel replay and recovery independent of preparation. Freeze the complete result including metadata before notification. Propagate synchronous callback errors unchanged through CLI. Preserve ordered fact and compact projection work. Exercise on the current check path and repeat at mixed integration and wire publication.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `cheap-order` | Increasing, reversed and tied positions | Finalize and render both detail modes | Increasing positions skip sort, whole-value work only for ties and distinct failures stay separate | Observe work from qualification through both projections. Include equal positions with different suppliers and unequal failure reasons. |
| `replay-budget` | 511, 512 and multiple windows of original rows | Replay with varied isolation and preparation | Collecting isolated replay from 512 uses processor count clamped to 1–8 and windows up to 8192. Parent applies in order. Other modes remain local | Count original rows before partitioning including equal routes. Observe all worker and parent events through last application. |
| `original-routes` | Duplicate suppliers, link hops and a lost stripe | Recheck all originals including later mutations | Full local stripe retry retains delivery failure, ordered changes and refusals. Replay alone leaves assignment intact | Include policy bytes, failed-project observations, duplicate routes, a changed link with identical final bytes and late independent failures. Separate changed live inputs from unchanged retry prerequisites. |
| `commit-before-callback` | Clean, denied and incomplete checks | Finish replay and optionally invoke checked-input callback | Only complete checks expose absence, unmatched warnings and one supplied callback after freeze. Rechecks leave result unchanged. Synchronous throw escapes identically with no return or rendering | Include complete clean and denied outcomes, incomplete rows without violations and failures on the final replay item. Observe both detail modes and the direct callback surface. Observe the committed snapshot at callback entry and after unwinding. |

Depends On:
- Unit 5 — produces: qualified structural results; consumed as: completion findings
- Unit 7 — produces: eligible assignment and work status; consumed as: completion prerequisites
- Unit 9 — produces: retired evidence and identity; consumed as: ledger and report inputs

### [x] Unit 11: Compose private mixed checks into one graph

Owner: CLI composition
Boundary: Binding selection through ordered admission and shared graph decisions
Verification Profile: `BEHAVIOR_CHANGE`
Change: Supersede ADR-0009 and update the catalog in this change. Use one binding set with immutable vocabulary for policy and corresponding openers for Inspection. Replace singular selection entry points and doubles. Apply first-project overlap and lazy per-binding opening, isolate operational failures and capture each binding’s label, repeat diagnostic and version. Join real Dart and private alternate work through the same assessment, ledger, permission and grant paths. Keep public CLI Dart-only. Exercise mixed Report facts internally, without publishing a mixed wire contract. Repeat native work comparisons under mixed composition. Exercise private policy commands with active vocabulary and planned paths. Keep public argument precedence until the joint switch.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `shared-verdict` | Shared owner, two other modules and planned paths | Query, inspect both formats and export grants | One report retains exact owners, verdicts and pointers. Removing the proved local fact removes only its dependency | Use real shared admission through assessment and one invocation. Supply the cross-format fact privately. Never claim compiler support for a process edge. |
| `public-isolation` | Private pair and deceptive files and environment | Load privately and invoke public commands | Only Dart opens publicly. Policy-only commands perform zero compiler or project acquisition. Plan transfers detached | Inspect dependency resolution against the root grants and all opening, launch and project I/O events, including early failures. Exercise detached discovery with pure Plan data. |
| `first-overlap` | First ID differs from declaration order and may be empty | Open and prepare during discovery when eligible | Only the first overall project overlaps under all guards. Both operations and any recovery finish before admission. Lost delivery retains incomplete status | Use isolate-capable and local execution. Compare corpus and report contents to serial expectations including independent violations. Keep prerequisites unchanged during retry. |
| `graph-demand` | Mixed facts and each combination of graph demands | Assess cycles, structure and reachability | One file graph only on demand, assigned owners reused and exact mixed paths retained | Include excluded suppliers, repeated facts, denied dependencies and facts spanning formats. Separate mandatory module decisions from file graph work. |
| `selection-authority` | ADR-0009 and accepted acquisition decisions | Publish successor and catalog | Exactly one accepted selection decision, reciprocal history and accurate owners and recovery | Read the actual decisions and current module owners. Check reciprocal identifiers independently of descriptive text. |
| `binding-failure` | Two projects share a failing binding beside an independent success | Open once on first use and admit in ID order | Explicit opening failure affects only that binding. Failed project admission preserves observations without disabling siblings. Empty views participate | Trace all opening, admission, transfer, retirement and merge events including cancelled and unopened projects. |
| `binding-identity` | Duplicate identities or distinct bindings with overlapping claims | Compose then load project choices | Duplicate bindings fail before policy I/O. Distinct active clashes fail on the later adapter. Repeated projects of one format succeed | Vary extension and namespace collisions separately and include inactive installed formats. |

Depends On:
- Unit 2 — produces: active vocabulary loader; consumed as: CLI and Inspection composition
- Unit 9 — produces: safe lifecycle and pre-open capability; consumed as: ordered multi-binding scheduler
- Unit 10 — produces: one committed report and callback boundary; consumed as: combined check result

### [x] Unit 12: Publish explicit projects and project versions together

Owner: Public CLI contract
Boundary: The sole policy and response switch across producers and readers
Verification Profile: `BEHAVIOR_CHANGE`
Change: Set both schema authorities first. Move format-specific CLI validation behind successful loading and update every command, Report, bootstrap, root policy, reference and runnable example. Remove empty selection behavior, EMPTY_PLAN, global version fields and prior readers and writers. Align indexed examples, strict readers, process probes and installed expectations. Review mechanical substitutions separately within this indivisible publication. Regenerate all derivatives and the final receipt after authored changes. Keep earlier protections for unrelated invalid inputs reachable. Separate authored deltas from bulk policy and envelope rewrites. Validate each transformed case against the new schemas and its original semantic purpose, including deliberately invalid patches. Preserve generation controls with independent synthetic versions.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `explicit-projects` | Starter, self policy, README and malformed alternatives | Preview, create, load and check | Policy 4 requires explicit projects. Init emits app at ./ with empty scope, exclude, subsystems and nodes. Other integer versions and empty lists fail before open | Check schema and CLI independently, including planned queries, and inspect all reachable policy entry points for conversion or bypass paths. Replace the zero-project success in contracts/json/fixtures/check-empty.json. Require /projects on missing or empty input. |
| `project-versions` | Reverse order, repeated bindings and distinct runtimes | Serialize commands and private reports | Response 6 includes exact ordered rows for accepted checks in both modes, otherwise empty projects. No scalar versions, extra probes or recomputation | Observe opening and identification through retirement and serialization. Cover public commands including stderr diagnostics and private mixed reports separately. Reject omitted keys, extras and obsolete scalar or version variants. Keep private evidence distinct from public Dart descriptors. |
| `coherent-release` | Final schema inputs, indexed cases and installed commands | Derive projections, decode fixtures and consume installed results | One coherent publication with matching IDs, hashes, constraints, rejection witnesses and final receipt | Include schema IDs, generated constraints, policy hashes and invalid version cases. Inspect consumer bindings and publication order, including failure before the coherent set exists. Refresh design_revision. Check policy path patterns, generated response constant, command and status constraints, named selectors and export definitions, plus strict consumers of tool_versions, dart_sdk, dart_adapter and EMPTY_PLAN across test and tool. Verify reader behavior after unsuccessful generation rather than relying on the manifest alone. |
| `published-guidance` | CLI reference and runnable example | Publish current guidance | Project minimum, validation precedence, metadata availability and starter prerequisites match observed behavior throughout | Assess meaning in context, including examples and conflicting guidance elsewhere in each document. Wording may vary. |
| `query-order` | Invalid policy paired with malformed selector or path | Parse options, load and decide named queries | Grammar and path usage errors precede load. Policy failure precedes namespace and original specifier usage errors. Examples retain policy pointers | Use both original literal and parsed URI cases, bad target paths, malformed options, unsupported namespaces and failed examples. |

Depends On:
- Unit 10 — produces: pre-callback commit; consumed as: immutable metadata publication
- Unit 11 — produces: binding selection and per-project admission evidence; consumed as: final command semantics and version rows

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `shared-verdict-proof` | `shared-verdict` | `TEST` | CLI composition to Plan, Inspection and grant export. | Separate alternate checks cannot exercise a real mixed denial | From one policy with a shared owner and two other modules, query planned paths without files, inspect real Dart and alternate files together, and export grants. Compare original owners, pointers, verdicts and combined report to hand-derived edges. Supply a proved cross-format local target, then remove its fact while retaining the grant. Only the observed dependency disappears. | Use real shared admission through assessment and one invocation. Supply the cross-format fact privately. Never claim compiler support for a process edge. Two passing language checks can hide a broken join. | A grant invents an edge ⇒ the edge persists after fact removal | `EXTEND_COVERAGE` | test/inspection/adapter_boundary_test.dart | `shared-verdict-admission` |
| `public-isolation-proof` | `public-isolation` | `TEST` | CLI injection and module boundaries. Resolve actual imports against architecture.yaml in addition to launch and I/O traces. | CLI hardwires a single binding even for private checks | Trace actual module dependencies, load a private mixed policy and then submit the same policy, alternate template and unsupported TypeScript ID to public routes with misleading environment and files. Require rejection before opening. For valid public policy-only calls observe zero native project work throughout. | Inspect dependency resolution against the root grants and all opening, launch and project I/O events, including early failures. Exercise detached discovery with pure Plan data. An absent executable can mask an attempted launch. | Hidden launch fails early ⇒ first attempted native event or unexpected import fails | `EXTEND_COVERAGE` | test/dart_only_test.dart | `public-isolation-admission` |
| `active-vocabulary-proof` | `active-vocabulary` | `TEST` | Argument parsing, policy admission and Plan lookup. | One supplied format cannot resolve two valid vocabularies | Admit selectors, bindings and examples. Active vocabulary alone decides names, keys and sections at original pointers. Later duplicate ID or conflicting adapter fails before publication. Check later /projects/{index}/id for DUPLICATE_PROJECT_ID and /projects/{index}/adapter for unknown or conflicting claims. Exercise each collision, case variant, last extension, overlapping root and equal basename beside valid repeated projects. | Compare actual loaded identity, policy hash and original error locations on valid, invalid, inactive and mixed inputs before opening. Final status alone can hide the wrong route or attribution. | An installed dormant namespace passes ⇒ its authored invalid pointer is absent | `ADD` | Policy loading mixed vocabulary cases | `active-vocabulary-admission` |
| `plan-reuse-proof` | `plan-reuse` | `TEMPORARY_REPRODUCER` | Policy admission and Plan lifetime. | Plan has no eligible-project index to reuse | Count construction and lookups from byte admission through repeated permission, ownership, entry and declaration decisions and Plan release. Require one decode, one parse per distinct template and one build per applicable D-002 index. Vary files, projects and repeated rows independently. Require no Cartesian allocation or retained cross-load state. | Include unsuccessful loads and interleaved loads with identical IDs but different vocabulary. Count materialized entries and actual traversals throughout. Repeat after mixed loader integration. Equal verdicts conceal rescans. | A lookup hides a project scan ⇒ visits rise per unrelated project per file | `NONE` | None | None |
| `shared-views-proof` | `shared-views` | `TEMPORARY_REPRODUCER` | Corpus acquisition and request delivery. | Every request receives all formats | With identical and overlapping roots count visits, directory observations, source recordings and references from enumeration through final admission. Adding same-format projects must add no traversal, file projection or per-project list copy. Require the original sequence for one format and at most one partition pass otherwise. | Separate discovery work from native membership, replay and explicit recovery. Inspect storage and traversal events including temporary copies. Unique logical filenames hide repeated reads. | Deduplicated names mask copying ⇒ another same-format project adds storage or traversal | `NONE` | None | None |
| `request-domains-proof` | `request-domains` | `TEST` | Directory inventory through qualification and structure findings. | One basename drives every search | Capture ordered probes, recorded sources, warnings, gaps and request contents before native filtering. Compare independently enumerated domains for swapped manifests, links, prunes, explicit unsupported files, outside-root and empty views. | Order main probes before child visits and preserve completed scopes, physical refusals, declarations and entry demands. Final file counts hide route and purpose errors. | A later filter hides a wrong probe ⇒ extra parent event or wrong purpose precedes descent | `ADD` | Inspection corpus mixed request cases | `request-domains-admission` |
| `selective-joins-proof` | `selective-joins` | `TEMPORARY_REPRODUCER` | Admission collision checks and conditional to final assessment. | Membership takes a single alphabet | Measure coverage, dispatch, prepared address comparisons, placement and membership construction through conditional and final assessment. Demand none, one and overlapping profiles. Require no unused work, one preparation per demanded domain and batch, unchanged membership reuse and renewed affected verdicts on growth of either D-004 conflict set. | Count actual builds and row visits with repeated obligations, equal native names under distinct binding keys, changed and unchanged original inputs. Compare results to independently expanded cases. A stable final status can hide rebuilding or stale intermediate answers. | Rebuilding yields identical answers ⇒ extra builds on unchanged qualifications or stale changed witness fails | `NONE` | None | None |
| `first-overlap-proof` | `first-overlap` | `TEST` | Discovery, preparation and admission events. | Opening precedes knowledge of paired preparation and only one binding exists | Block each operation in turn and observe the other start. Reverse declaration and ID order, vary every D-005 guard independently and lose a delivery. Require only the permitted overlap, otherwise serial discovery and first-use opening. Observe full local retry and incomplete status on loss, with no admission before both settle. | Use isolate-capable and local execution. Compare corpus and report contents to serial expectations including independent violations. Keep prerequisites unchanged during retry. Elapsed time says little about ordering. | Second capable binding starts instead ⇒ blocked first trace reveals forbidden start or missing eligible overlap | `EXTEND_COVERAGE` | test/parallel_inspection_test.dart | `first-overlap-admission` |
| `safe-retirement-proof` | `safe-retirement` | `TEST` | Invocation runtime, preparation and session lifecycle. | Throwing discard can bypass the retirement loop | Trace from opening through last release on success, opening failure, partial preparation, failed admission, acquisition error and cleanup exceptions. Interrupt at each await boundary. Count one open attempt per used binding, frozen admissions before acquisition, no fresh scheduling after cancellation, settled issued work and one release per resource. Reenter during cleanup and attempt launches after unconfirmed termination. Require no renewed work or mutation and retain operational failures. | Observe native transfer, start, publication, discard and release events including unreturned resources and thrown callbacks. Require independent bindings to proceed when permitted and unexpected failures to propagate after cleanup. Repeat with distinct bindings when composed. An empty session list can mask leaked resources. | First cleanup failure leaks a sibling ⇒ its acquired resource has no matching release | `ADD` | Inspection session lifecycle cases | `safe-retirement-admission` |
| `eligible-assignment-proof` | `eligible-assignment` | `TEST` | Assignment, final qualification and coverage. Transfer finite cases in test/contracts/assignment_test.dart and contracts/assignment/fixtures.json to the independent raw reference. | Every project contributes uncertainty regardless of suffix | Compare assignment, sorted unresolved IDs, work counts and completeness with raw-case expectations for zero, one, repeated and distinct candidates. Add unrelated and same-language failures, then conflicts during collection and changes only during replay. Require the D-006 transitions and unchanged assignment on replay alone. | Compute eligibility independently from explicit suffix sets, project records and original observations. Include identical context IDs in different projects and candidate-free sources. Include only eligible conflicted IDs, sorted and deduplicated, and never count failed assignment as complete. Check project diagnostics and per-file failed counts. A prefiltered completeness bit can reproduce the same error. | A foreign failure poisons a winner ⇒ independent expected IDs, counts or disposition differ | `EXTEND_COVERAGE` | test/inspection/assignment_test.dart | `eligible-assignment-admission` |
| `evidence-integrity-proof` | `evidence-integrity` | `TEST` | Request to evidence indexes, reconciliation and graph. | Membership indexes consume all cells in accepted descriptors | Inject foreign source, project and context identities separately, repeated agreeing and disagreeing facts and conflicting suppliers. Inspect candidates, incomplete work, published facts, pointers and edges. Require quarantine before use and preservation of independent qualified facts, including under ambiguity. | Vary source identity independently from a legitimate foreign target. Check both orderings through production qualification with private suppliers. A final incomplete code cannot identify leaked facts. | A foreign source enters while status stays incomplete ⇒ candidate or fact appears, or legitimate target vanishes | `EXTEND_COVERAGE` | test/inspection/assignment_test.dart | `evidence-integrity-admission` |
| `cell-window-proof` | `cell-window` | `TEMPORARY_REPRODUCER` | Dart context acquisition. | Current baseline gap before transfer changes. Existing window has no transfer-fault comparison under changed retirement | Hold the head, settle later cells, release the head while others remain blocked and follow all starts, lazy reads and publications through retirement. Require capacity 128, ordered prefix refill, original context, serial barriers, no premature operand reads and drained work on error and cancellation. | Exercise real Dart scheduling with more than two windows, context switches, part ownership and early directive failure. Check that work is not shifted into admission. Peak concurrency alone misses stalls. | Peak stays 128 under batching ⇒ no refill before a later blocked cell settles | `NONE` | None | None |
| `namespace-batches-proof` | `namespace-batches` | `TEMPORARY_REPRODUCER` | Dart directive acquisition. | Current baseline gap before transfer changes. No changed-session trace through failed batch release | Delay the first operation and reverse completion in a full batch plus a tail. Require concurrent starts up to 24, full settlement before ordered publication and no next batch before its barrier. Repeat with failure and cancellation. | Observe each start, publisher and settlement in the actual directive path, including work issued before failure. Report order can be repaired by sorting. | Sorting masks speculation ⇒ publisher or tail starts before barrier | `NONE` | None | None |
| `pending-reads-proof` | `pending-reads` | `TEMPORARY_REPRODUCER` | Dart resolver and observation recording. | Current baseline gap before transfer changes. Revised request lifetime lacks pending interval evidence | Count physical entries, per-operand validation and recorded routes while equal requests overlap. Vary context, key and provenance separately, reenter from the native callback and repeat after success and failure. Require one entry per eligible pending group and a fresh entry for every separated case. | Trace pending intervals, callbacks, faults and observations for targets, roots, folders and metadata. Preserve every supplying route. Equal values cannot establish fresh access. | A stale future survives failure ⇒ reentry lacks a new native event | `NONE` | None | None |
| `decode-freshness-proof` | `decode-freshness` | `TEMPORARY_REPRODUCER` | Dart package extraction. | Current baseline gap before transfer changes. New transfer path lacks observation to decode correspondence | Count reads, observations and decodes for repeated valid text, changed text, failures and a new extraction. Require fresh observation each time, one decode per reusable value and renewed attempts across failed or expired entries. | Use actual Pub input acquisition and change text without changing its length. Observe the whole extraction. A hash hit can mask a skipped read. | Same-length change hits ⇒ decode missing after recorded changed text | `NONE` | None | None |
| `digest-retention-proof` | `digest-retention` | `TEMPORARY_REPRODUCER` | Dart file recording. | Current baseline gap before transfer changes. Revised release lacks retained-byte evidence | For each E-061 size class count fresh reads, complete comparisons, hashes and peak retained bytes and entries through eviction. Require hits only on identical eligible bytes, a miss for a changed last byte and recomputation after eviction. Mutate the supplied buffer after recording. | Exercise both manifest and ordinary limits, exact cutoffs and adjacent sizes, including lockfiles and package configuration. Observe private retention across requests through owner release. Stable output masks rehashing. | Aliased buffer masks changed last byte ⇒ miss or recomputation absent | `NONE` | None | None |
| `inventory-retention-proof` | `inventory-retention` | `TEMPORARY_REPRODUCER` | Dart directory recording. | Current baseline gap before transfer changes. No revised lifetime trace for inventory peaks | Trace every listing, comparison, digest and eviction across matching, renamed and type-changed entries. Require reuse on complete equality, new hashing on changes, no retention above 8192 children and peaks within 128 directories and 8192 children. | Exercise both caps independently with empty and wide directories and new owner lifetimes. Compare original observation identities through replay. Directory timestamps can stay constant. | Wide listing survives eviction ⇒ retained child peak or next digest count differs | `NONE` | None | None |
| `graph-demand-proof` | `graph-demand` | `TEMPORARY_REPRODUCER` | Assessment graph construction. | No mixed graph can enter one check | Vary each D-008 graph consumer alone, together and absent. Count file graph creation, edge projection and owner resolution over the entire assessment. Require zero unused graphs and one shared graph under demand, with assigned owners reused. Compare cycles and reachability with a hand-expanded mixed graph. | Include excluded suppliers, repeated facts, denied dependencies and facts spanning formats. Separate mandatory module decisions from file graph work. Correct edges conceal unnecessary work. | Per-project graphs yield same module edges ⇒ extra graph construction or missing mixed path | `NONE` | None | None |
| `cheap-order-proof` | `cheap-order` | `TEMPORARY_REPRODUCER` | Report projections. | No ordering trace across the new report commit | Count ordering and whole-value comparison work for increasing, reversed and partially tied positions, then compare compact groups and full rows with independent expected order. Increasing inputs bypass sorting and whole-value work stays within ties. | Observe work from qualification through both projections. Include equal positions with different suppliers and unequal failure reasons. Deterministic output can hide a full sort. | Always sorting looks stable ⇒ increasing input incurs sort work | `NONE` | None | None |
| `replay-budget-proof` | `replay-budget` | `TEMPORARY_REPRODUCER` | Observation ledger replay. | Changed completion path lacks independent dispatch evidence | Observe dispatch, retained slices and parent application with and without overlap, collecting and noncollecting modes, isolation available and unavailable, 511 and 512 rows and multiple windows. Require E-054 dispatch with at most the processor count clamped to one through eight, at most 8192 rows per window and ordered parent application despite reversed delivery. | Count original rows before partitioning including equal routes. Observe all worker and parent events through last application. A successful replay does not distinguish execution paths. | Only overlap triggers workers ⇒ eligible serial-opening run lacks worker dispatch | `NONE` | None | None |
| `original-routes-proof` | `original-routes` | `TEMPORARY_REPRODUCER` | Check ledger and parent replay publication. | No failed-session recovery proof across new retirement | Trace original recorded routes, suppliers and link hops through replay. Lose a stripe with fixed originals and later independent mutations. Require local retry of the entire lost stripe, delivery failure retained, later changes and refusals reported in order, and incomplete status. | Include policy bytes, failed-project observations, duplicate routes, a changed link with identical final bytes and late independent failures. Separate changed live inputs from unchanged retry prerequisites. A retained error alone misses skipped work. | First failure stops replay ⇒ later hop or supplier absent | `NONE` | None | None |
| `commit-before-callback-proof` | `commit-before-callback` | `TEST` | Inspection completion and checked inputs. | Callback runs before Report construction | Insert one failing D-008 prerequisite at a time and cancel before admission, during acquisition and during replay. Observe every publication through return. Require no premature callback or completion-only finding, correct status and retained independent violations. On completion change one input and invoke the offered recheck during the callback. Require fresh failure without changing the committed report. Separately throw a unique exception synchronously from the callback. Observe the committed values from before invocation through unwinding. Require no mutation, one callback, the identical error at each caller and no report return or CLI output. | Include complete clean and denied outcomes, incomplete rows without violations and failures on the final replay item. Observe both detail modes and the direct callback surface. Observe the committed snapshot at callback entry and after unwinding. Final status misses transient exposure. | Late snapshot looks identical on success ⇒ callback throw sees missing committed values or output | `ADD` | Inspection callback publication cases | `commit-before-callback-admission` |
| `explicit-projects-proof` | `explicit-projects` | `TEST` | Policy consumers and starter. | Starter emits a valid empty selection | Compare preview and created bytes, validate the starter, root policy and README example, and check prepared and unprepared inputs. Require D-009 selection, unchanged self-check grants, the documented denial and visible missing preparation. Submit other versions, absent and empty projects to public admission. Require rejection before any opener. | Check schema and CLI independently, including planned queries, and inspect all reachable policy entry points for conversion or bypass paths. Replace the zero-project success in contracts/json/fixtures/check-empty.json. Require /projects on missing or empty input. One updated fixture cannot detect competing readers. | CLI converts empty projects ⇒ schema rejection differs from CLI or opener runs | `EXTEND_COVERAGE` | test/policy_v3_test.dart | `explicit-projects-admission` |
| `project-versions-proof` | `project-versions` | `TEST` | Report, CLI and response schema. | Current envelope has one global SDK | Compare exact JSON keys, types, IDs, versions, status and exits to independently supplied binding and runtime observations for every D-009 case. Reverse declaration order. Include partial failures, cancellation before and after acceptance, repeated bindings, distinct runtime identities and both detail modes. Require no extra probe or recomputation. | Observe opening and identification through retirement and serialization. Cover public commands including stderr diagnostics and private mixed reports separately. Reject omitted keys, extras and obsolete scalar or version variants. Keep private evidence distinct from public Dart descriptors. Schema acceptance cannot prove runtime provenance. | Last SDK copied everywhere ⇒ failed or unopened row differs from recorded identity | `ADD` | CLI project version cases | `project-versions-admission` |
| `coherent-release-proof` | `coherent-release` | `TEST` | Contract generation, conformance and installed CLI. Run `dart run tool/validation/generate_contracts.dart` then `dart run tool/validation/generate_contracts.dart --check` at each inventory change. Include installed process readers and interrupted generation. | Generator and installed reader expose earlier versions | Compare generated surfaces against their source projections and the final receipt against actual bytes. Decode every indexed result and compare observed installed envelopes with independent expectations. Mutate each discriminator and remove a required metadata field separately. Require rejection and no reachable old path at publication. | Include schema IDs, generated constraints, policy hashes and invalid version cases. Inspect consumer bindings and publication order, including failure before the coherent set exists. Refresh design_revision. Check policy path patterns, generated response constant, command and status constraints, named selectors and export definitions, plus strict consumers of tool_versions, dart_sdk, dart_adapter and EMPTY_PLAN across test and tool. Verify reader behavior after unsuccessful generation rather than relying on the manifest alone. A matching receipt proves only bytes. | Updated hashes conceal stale reader ⇒ mutated required field or discriminator accepted | `EXTEND_COVERAGE` | test/contracts/public_contract_test.dart | `coherent-release-admission` |
| `selection-authority-proof` | `selection-authority` | `MANUAL_INSPECTION` | ADR catalog and affected decision records. | ADR-0009 prescribes one format | Follow both history directions from the catalog and compare status, owners, ordering, overlap and recovery semantics with D-001, D-005 and D-008. Require one accepted successor and unchanged prior history outside the supersession. | Read the actual decisions and current module owners. Check reciprocal identifiers independently of descriptive text. Correct links can point to contradictory text. | Valid links hide contradictory overlap ⇒ actual decision allows later project preparation | `NONE` | None | None |
| `published-guidance-proof` | `published-guidance` | `MANUAL_INSPECTION` | Published CLI reference and README. | Reference describes earlier versions and omits project rows | Read the final CLI reference against D-002 and D-009 and the public observations in A-003, A-023 and A-024. Require explicit project selection, precedence when arguments and policy both fail, and metadata availability by command, acceptance, failure and detail mode. Compare the README starter prerequisite with the prepared and unprepared outcomes in A-023. Treat any omission or contradiction as a failure. | Assess meaning in context, including examples and conflicting guidance elsewhere in each document. Wording may vary. Successful commands and generated version checks leave stale instructions undetected. | Current header hides stale example ⇒ example or prose contradicts a public outcome | `NONE` | None | None |
| `decode-capacity-proof` | `decode-capacity` | `TEMPORARY_REPRODUCER` | Pub decoding within Dart project acquisition. | Current baseline gap before transfer changes. No revised lifecycle measurement at both simultaneous caps | For YAML and JSON together trace retained path counts, text lengths and actual decodes through extraction release. Exercise 15, 16 and 17 paths with valid inputs of 32767, 32768 and 32769 code units. At capacity change an existing path, try a parse failure and oversized replacement, then restore the last eligible text. Require the D-007 retention and replacement rules at every event, repeated misses for bypassed values and hits for surviving entries. | Vary each limit independently, include supplementary characters and compare cold and warm work across preparation, extraction and a new project. Count all transient retention and exclude any shifted decoding. Correct values and read counts cannot bound retained state. | Shared quota underfills one encoding ⇒ surviving eligible value decodes again | `NONE` | None | None |
| `folder-capacity-proof` | `folder-capacity` | `TEMPORARY_REPRODUCER` | Pub package folder resolution. | Current baseline gap before transfer changes. No revised lifecycle trace across full folder keys | Observe each lexical resolution, retained key and physical acquisition. Vary each key component separately. Cross 1023, 1024 and 1025 distinct keys and the same three lengths independently for configuration paths and combined root and package values. Violate each E-094 guard separately and require no lookup or insertion. Compare absent, null and empty package URI keys on eligible mappings. Require one computation per retained key, fresh computation for overflow and null results, earlier keys still reusable at capacity and no reuse after extraction. | Use sequential requests, valid and non-file URI results and distinct configuration bases. Count peaks and actual resolution work from preparation through release and a second extraction. Require the same physical proof obligations on hits and misses and no displaced work. Require no IOOverrides, plain absolute POSIX configuration path, string root URI and absent, null or string package URI. Null and absent normalize to empty. Key by configuration, root and package. Coalesced physical reads do not establish lexical reuse. | Another configuration reuses spelling ⇒ missing lexical computation or wrong base | `NONE` | None | None |
| `local-witness-proof` | `local-witness` | `TEST` | Membership, placement and occupancy findings. | Single Plan vocabulary governs occupancy and placement | Remove a sole matching source and swap manifests. Global occupancy survives while local membership, declarations and placement lose only their own witness. | Include independent original owns indexes, declaration and entry evidence with equal names and unequal alphabets. Final status alone can hide the wrong route or attribution. | Foreign source fills vacancy ⇒ expected missing obligation or original owns pointer disappears | `ADD` | Assessment mixed membership cases | `local-witness-admission` |
| `forbidden-domains-proof` | `forbidden-domains` | `TEST` | Forbidden paths and gap selection. | Forbidden branches read global format | Resolve global and profile-bound forbidden branches. Exact gaps use selected extensions, partial suffixes test possibility and unresolved directories reach every intersecting unpruned domain. | Include both main and source domains, folded endpoints, exclusions and safe prunes. Final status alone can hide the wrong route or attribution. | Exact filtering drops uncertain directory ⇒ expected unknown missing or excluded branch implicated | `EXTEND_COVERAGE` | test/inspection/forbidden_path_gaps_test.dart | `forbidden-domains-admission` |
| `query-order-proof` | `query-order` | `TEST` | Invocation through loaded dependency query and example validation. | Invocation validates selectors before loading | Parse options, load and decide named queries. Grammar and path usage errors precede load. Policy failure precedes namespace and original specifier usage errors. Examples retain policy pointers. Observe exact command status, exit and policy pointers on valid and mismatched raw literals and parsed URIs, including the same malformed selector with an invalid policy. | Use both original literal and parsed URI cases, bad target paths, malformed options, unsupported namespaces and failed examples. Final status alone can hide the wrong route or attribution. | Wrong selector wins over bad policy ⇒ usage_error replaces invalid_policy | `EXTEND_COVERAGE` | test/query_cli_test.dart | `query-order-admission` |
| `project-identity-proof` | `project-identity` | `TEMPORARY_REPRODUCER` | PlanProject construction and Plan lookup. | Project stores adapter as a separate string | Construct Plan and resolve declared project data. Bound immutable identity determines ID, roots, sections and keys with original indexes preserved. | Compare source order to processing order. Mutating original collections must not change Plan. Final status alone can hide the wrong route or attribution. | A sorted list rewrites pointers ⇒ original index mismatch on reversed declarations | `NONE` | None | None |
| `binding-failure-proof` | `binding-failure` | `TEST` | Invocation runtime, preparation and session lifecycle. | One opener cannot isolate failures by binding | Open once on first use and admit in ID order. Explicit opening failure affects only that binding. Failed project admission preserves observations without disabling siblings. Empty views participate. Compare explicit operational failures at open and admit separately. Check that later sessions contribute independent facts and original observations, including work retained on incomplete traversal. | Trace all opening, admission, transfer, retirement and merge events including cancelled and unopened projects. Final status alone can hide the wrong route or attribution. | Failed first project skips sibling ⇒ missing admission or missing independent violation | `ADD` | Inspection private opening cases | `binding-failure-admission` |
| `declaration-dispatch-proof` | `declaration-dispatch` | `TEST` | Project-specific schema and declaration selection. | Package bindings compare against one supplied format | Admit declarations and select demands. Each project accepts only its own sections, alphabet, names and package keys at original pointers. | Include repeated format use, unknown fields and unsupported keys alongside reachable valid controls. Final status alone can hide the wrong route or attribution. | Union accepts foreign section ⇒ invalid local row publishes a Plan | `ADD` | Policy loading project declaration cases | `declaration-dispatch-admission` |
| `binding-identity-proof` | `binding-identity` | `TEST` | CLI binding composition and loader admission. | Only one binding is injectable | Compose then load project choices. Duplicate bindings fail before policy I/O. Distinct active clashes fail on the later adapter. Repeated projects of one format succeed. | Vary extension and namespace collisions separately and include inactive installed formats. Final status alone can hide the wrong route or attribution. | Map overwrite hides duplicate ⇒ policy read begins before rejection | `ADD` | Inspection private composition cases | `binding-identity-admission` |

## Permanent Artifact Admissions

### `shared-verdict-admission`: shared verdict

Covers: `shared-verdict`
Impact: `EXTEND_COVERAGE`
Failure family: A grant invents an edge
Failure mode or stable invariant: One report retains exact owners, verdicts and pointers. Removing the proved local fact removes only its dependency
Verification owner: CLI composition to Plan, Inspection and grant export.
Current verification gap: Separate alternate checks cannot exercise a real mixed denial
Failing witness: Shared owner, two other modules and planned paths — A grant invents an edge
Durable and refactor-stable value: Observe shared owner, two other modules and planned paths at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/inspection/adapter_boundary_test.dart

### `public-isolation-admission`: public isolation

Covers: `public-isolation`
Impact: `EXTEND_COVERAGE`
Failure family: Hidden launch fails early
Failure mode or stable invariant: Only Dart opens publicly. Policy-only commands perform zero compiler or project acquisition. Plan transfers detached
Verification owner: CLI injection and module boundaries
Current verification gap: CLI hardwires a single binding even for private checks
Failing witness: Private pair and deceptive files and environment — Hidden launch fails early
Durable and refactor-stable value: Observe private pair and deceptive files and environment at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/dart_only_test.dart

### `active-vocabulary-admission`: active vocabulary

Covers: `active-vocabulary`
Impact: `ADD`
Failure family: An installed dormant namespace passes
Failure mode or stable invariant: Active vocabulary alone decides names, keys and sections at original pointers. Later duplicate ID or conflicting adapter fails before publication
Verification owner: Argument parsing, policy admission and Plan lookup.
Current verification gap: One supplied format cannot resolve two valid vocabularies
Failing witness: Repeated and competing project definitions — An installed dormant namespace passes
Durable and refactor-stable value: Observe repeated and competing project definitions at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Policy loading mixed vocabulary cases

### `request-domains-admission`: request domains

Covers: `request-domains`
Impact: `ADD`
Failure family: A later filter hides a wrong probe
Failure mode or stable invariant: Ordered views include outside-root files, empty views still reach admission and only applicable demands and manifest probes occur
Verification owner: Directory inventory through qualification and structure findings.
Current verification gap: One basename drives every search
Failing witness: Two manifests, links, exclusions and disjoint suffixes — A later filter hides a wrong probe
Durable and refactor-stable value: Observe two manifests, links, exclusions and disjoint suffixes at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Inspection corpus mixed request cases

### `first-overlap-admission`: first overlap

Covers: `first-overlap`
Impact: `EXTEND_COVERAGE`
Failure family: Second capable binding starts instead
Failure mode or stable invariant: Only the first overall project overlaps under all guards. Both operations and any recovery finish before admission. Lost delivery retains incomplete status
Verification owner: Discovery, preparation and admission events.
Current verification gap: Opening precedes knowledge of paired preparation and only one binding exists
Failing witness: First ID differs from declaration order and may be empty — Second capable binding starts instead
Durable and refactor-stable value: Observe first ID differs from declaration order and may be empty at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/parallel_inspection_test.dart

### `safe-retirement-admission`: safe retirement

Covers: `safe-retirement`
Impact: `ADD`
Failure family: First cleanup failure leaks a sibling
Failure mode or stable invariant: One release per resource, no revived or newly scheduled cancelled work, independent cleanup and retained operational errors. Unexpected errors escape after cleanup
Verification owner: Invocation runtime, preparation and session lifecycle.
Current verification gap: Throwing discard can bypass the retirement loop
Failing witness: Several sessions and partially transferred resources — First cleanup failure leaks a sibling
Durable and refactor-stable value: Observe several sessions and partially transferred resources at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Inspection session lifecycle cases

### `eligible-assignment-admission`: eligible assignment

Covers: `eligible-assignment`
Impact: `EXTEND_COVERAGE`
Failure family: A foreign failure poisons a winner
Failure mode or stable invariant: Missing eligible evidence dominates. Otherwise zero, one and many distinct pairs yield missing, assigned and ambiguous. Late eligible conflicts fail without reassignment
Verification owner: Assignment, final qualification and coverage
Current verification gap: Every project contributes uncertainty regardless of suffix
Failing witness: Raw suffix sets, projects, observations and context pairs — A foreign failure poisons a winner
Durable and refactor-stable value: Observe raw suffix sets, projects, observations and context pairs at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/inspection/assignment_test.dart

### `evidence-integrity-admission`: evidence integrity

Covers: `evidence-integrity`
Impact: `EXTEND_COVERAGE`
Failure family: A foreign source enters while status stays incomplete
Failure mode or stable invariant: Only admitted candidates and agreeing qualified facts survive. Affected discovery or work remains incomplete and independent denial survives
Verification owner: Request to evidence indexes, reconciliation and graph.
Current verification gap: Membership indexes consume all cells in accepted descriptors
Failing witness: Valid cells alongside foreign or conflicting evidence — A foreign source enters while status stays incomplete
Durable and refactor-stable value: Observe valid cells alongside foreign or conflicting evidence at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/inspection/assignment_test.dart

### `commit-before-callback-admission`: commit before callback

Covers: `commit-before-callback`
Impact: `ADD`
Failure family: Late snapshot looks identical on success
Failure mode or stable invariant: Only complete checks expose absence, unmatched warnings and one supplied callback after freeze. Rechecks leave result unchanged. Synchronous throw escapes identically with no return or rendering
Verification owner: Inspection completion and checked inputs.
Current verification gap: Callback runs before Report construction
Failing witness: Clean, denied and incomplete checks — Late snapshot looks identical on success
Durable and refactor-stable value: Observe clean, denied and incomplete checks at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Inspection callback publication cases

### `explicit-projects-admission`: explicit projects

Covers: `explicit-projects`
Impact: `EXTEND_COVERAGE`
Failure family: CLI converts empty projects
Failure mode or stable invariant: Policy 4 requires explicit projects. Init emits app at ./ with empty scope, exclude, subsystems and nodes. Other integer versions and empty lists fail before open
Verification owner: Policy consumers and starter.
Current verification gap: Starter emits a valid empty selection
Failing witness: Starter, self policy, README and malformed alternatives — CLI converts empty projects
Durable and refactor-stable value: Observe starter, self policy, README and malformed alternatives at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/policy_v3_test.dart

### `project-versions-admission`: project versions

Covers: `project-versions`
Impact: `ADD`
Failure family: Last SDK copied everywhere
Failure mode or stable invariant: Response 6 includes exact ordered rows for accepted checks in both modes, otherwise empty projects. No scalar versions, extra probes or recomputation
Verification owner: Report, CLI and response schema.
Current verification gap: Current envelope has one global SDK
Failing witness: Reverse order, repeated bindings and distinct runtimes — Last SDK copied everywhere
Durable and refactor-stable value: Observe reverse order, repeated bindings and distinct runtimes at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: CLI project version cases

### `coherent-release-admission`: coherent release

Covers: `coherent-release`
Impact: `EXTEND_COVERAGE`
Failure family: Updated hashes conceal stale reader
Failure mode or stable invariant: One coherent publication with matching IDs, hashes, constraints, rejection witnesses and final receipt
Verification owner: Contract generation, conformance and installed CLI
Current verification gap: Generator and installed reader expose earlier versions
Failing witness: Final schema inputs, indexed cases and installed commands — Updated hashes conceal stale reader
Durable and refactor-stable value: Observe final schema inputs, indexed cases and installed commands at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/contracts/public_contract_test.dart

### `local-witness-admission`: local witness

Covers: `local-witness`
Impact: `ADD`
Failure family: Foreign source fills vacancy
Failure mode or stable invariant: Global occupancy survives while local membership, declarations and placement lose only their own witness
Verification owner: Membership, placement and occupancy findings.
Current verification gap: Single Plan vocabulary governs occupancy and placement
Failing witness: Shared owner and disjoint profile witnesses — Foreign source fills vacancy
Durable and refactor-stable value: Observe shared owner and disjoint profile witnesses at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Assessment mixed membership cases

### `forbidden-domains-admission`: forbidden domains

Covers: `forbidden-domains`
Impact: `EXTEND_COVERAGE`
Failure family: Exact filtering drops uncertain directory
Failure mode or stable invariant: Exact gaps use selected extensions, partial suffixes test possibility and unresolved directories reach every intersecting unpruned domain
Verification owner: Forbidden paths and gap selection.
Current verification gap: Forbidden branches read global format
Failing witness: Exact and partial selectors with source and directory gaps — Exact filtering drops uncertain directory
Durable and refactor-stable value: Observe exact and partial selectors with source and directory gaps at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/inspection/forbidden_path_gaps_test.dart

### `query-order-admission`: query order

Covers: `query-order`
Impact: `EXTEND_COVERAGE`
Failure family: Wrong selector wins over bad policy
Failure mode or stable invariant: Grammar and path usage errors precede load. Policy failure precedes namespace and original specifier usage errors. Examples retain policy pointers
Verification owner: Invocation through loaded dependency query and example validation.
Current verification gap: Invocation validates selectors before loading
Failing witness: Invalid policy paired with malformed selector or path — Wrong selector wins over bad policy
Durable and refactor-stable value: Observe invalid policy paired with malformed selector or path at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: test/query_cli_test.dart

### `binding-failure-admission`: binding failure

Covers: `binding-failure`
Impact: `ADD`
Failure family: Failed first project skips sibling
Failure mode or stable invariant: Explicit opening failure affects only that binding. Failed project admission preserves observations without disabling siblings. Empty views participate
Verification owner: Invocation runtime, preparation and session lifecycle.
Current verification gap: One opener cannot isolate failures by binding
Failing witness: Two projects share a failing binding beside an independent success — Failed first project skips sibling
Durable and refactor-stable value: Observe two projects share a failing binding beside an independent success at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Inspection private opening cases

### `declaration-dispatch-admission`: declaration dispatch

Covers: `declaration-dispatch`
Impact: `ADD`
Failure family: Union accepts foreign section
Failure mode or stable invariant: Each project accepts only its own sections, alphabet, names and package keys at original pointers
Verification owner: Project-specific schema and declaration selection.
Current verification gap: Package bindings compare against one supplied format
Failing witness: Equal native spellings and distinct project sections — Union accepts foreign section
Durable and refactor-stable value: Observe equal native spellings and distinct project sections at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Policy loading project declaration cases

### `binding-identity-admission`: binding identity

Covers: `binding-identity`
Impact: `ADD`
Failure family: Map overwrite hides duplicate
Failure mode or stable invariant: Duplicate bindings fail before policy I/O. Distinct active clashes fail on the later adapter. Repeated projects of one format succeed
Verification owner: CLI binding composition and loader admission.
Current verification gap: Only one binding is injectable
Failing witness: Duplicate identities or distinct bindings with overlapping claims — Map overwrite hides duplicate
Durable and refactor-stable value: Observe duplicate identities or distinct bindings with overlapping claims at the owner boundary. This distinguishes the failure from successful controls without depending on private implementation.
Artifact target: Inspection private composition cases

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Repository root unless stated, before dependent checks | `dart --suppress-analytics pub get --enforce-lockfile` with explicit prepared PUB_CACHE and pinned collection archive hash. Use tool/ci/README.md for optional Git and Flutter preparation | Locked inputs unchanged, record platform, fixtures and skips |
| Static analysis | Changed Dart and repository | `dart --suppress-analytics analyze`, `dcm analyze . --no-analytics`, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | All exit 0, complete repository scan, no violations or weakened thresholds |
| Integration | Changed owners, Plan, Inspection and CLI | Focused owner suites before and after, then `dart --suppress-analytics test` and `dart --suppress-analytics run contracts/run_tests.dart` | All pass including real incomplete check retaining a denial and independent expected files, gaps, witnesses and edges |
| Inspection | Native and physical integration | `dart test test/dart*_test.dart` and `dart test test/physical_paths_test.dart test/observations_test.dart test/input_mutations_test.dart` on prepared projects and resolved temporary roots | Membership, parts, conditions, origins, reads, probes, aliases and conflicts accounted for. Stop if compiler inputs cannot be traced |
| Parallel and cancellation | Multicore and real child processes | `dart test test/parallel_inspection_test.dart test/parallel_replay_test.dart` and `dart test test/runtime_failure_test.dart test/policy_loading_cancellation_test.dart`. Interrupt workers independently in isolated copy including discovery exit before delivery | Recovery retains failure and independent results, cancellation covered across policy, acquisition and cleanup |
| Transport | CLI writes, paths and streams | `dart test test/bootstrap_test.dart test/catalogue_export_test.dart test/cli_test.dart` | Actual residual files, statuses, streams and exits agree with public contract |
| Installed checks | Candidate from package workflow per host | `dart run tool/installed_package_smoke.dart --install-git . --ref $candidate --expected-commit $candidate` and `dart run tool/installation_lifecycle.dart`. Inspect active bundle lock and use matching SDKs for `dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and applicable `dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"` | Installed revision, process behavior and reinstall verified for claimed routes. Report host, revision and optional fixture, socket and trace skips |
| Canonical routes | ADR, policy, docs and bundled guidance | `python3 tool/validation/verify_adr.py`, `dart run bin/archway.dart check`, `dart test test/self_check_test.dart`, `dart --suppress-analytics run bin/archway.dart skill sync --check`. Follow changed links and compare owning guidance, report before and after line counts and justify growth | Exit 0, correct owners and valid references |
| Work coordination | Final integrated mixed check across phases | Reconcile owner event totals from load through recheck and release with individual Matrix limits, including temporary allocations and failed runs | No work moved to adjacent phases or retained across checks |
| Finding disposition | Final stable diff against fixed base | Compare acceptance and standards, refresh stale evidence, fix required findings or report blockers. Cite existing owners or record durable deferrals per verification rules | All required checks accounted for, no unresolved required finding, skips and follow-ups explicit |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active contract and source design | After evidence, acceptance and integration apply docs/planning/README.md. Move completed artifacts with names preserved, design only when complete. Run `python3 .agents/scripts/verify_artifacts.py --root .` | Correct active and historical membership, exit 0 |
