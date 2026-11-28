# Change Contract

## Goal

Named-part owner index construction enforces its discovery-owned candidate and elapsed-time budgets from initial inventory through owner extraction, reports exhaustion without losing independent evidence, preserves ordinary part semantics and input observations, and documents the precise guarantee; after the repaired behavior has passed acceptance and been integrated, the follow-up inventory contains only its reusable introductory rules and an empty items section.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `agreed-solution-and-cleanup` | user request |
| Research | none | none |
| PLAN | none | none |
| Other | `repository-instructions` | AGENTS.md |
| Other | `follow-up-owner` | docs/planning/FOLLOW_UPS.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `product-requirements` | docs/spec/requirements.md |
| Other | `module-architecture` | docs/spec/architecture.md |
| Other | `acceptance-authority` | docs/spec/acceptance.md |
| Other | `contract-routes` | contracts/README.md |
| Other | `public-results` | contracts/json/decision.md |
| Other | `public-schema` | contracts/json/public-result.schema.json |
| Other | `part-semantics` | contracts/entrypoints/language-notes.md |
| Other | `dart-guide` | docs/implementation/dart-check.md |
| Other | `runtime-boundary` | docs/implementation/runtime-failures.md |
| Other | `filesystem-boundary` | docs/implementation/filesystem-io.md |
| Other | `fixture-preparation` | tool/ci/README.md |
| Other | `dependency-pins` | pubspec.yaml |
| Other | `index-owner` | lib/src/inspection/dart_parts.dart |
| Other | `index-consumer` | lib/src/inspection/dart_directives.dart |
| Other | `project-lifecycle` | lib/src/inspection/dart_adapter.dart |
| Other | `resource-observations` | lib/src/inspection/dart_resources.dart |
| Other | `coverage-owner` | lib/src/inspection/project_evidence.dart |
| Other | `part-verification-owner` | test/dart_part_discovery_test.dart |
| Other | `module-verification-owner` | test/module_structure_test.dart |
| Other | `process-verification-support` | test/support/process_support.dart |
| Other | `io-fault-precedent` | test/support/policy_loading_signal_driver.dart |
| Other | `test-value-authority` | .agents/skills/layered-code-review/references/test-marginal-value-gate.md |
| Other | `test-authoring-authority` | .agents/skills/test-audit/SKILL.md |
| Other | `completion-authority` | .agents/skills/change-verification/SKILL.md |

## Classification

Profile: `BUG_FIX`
Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `analyzed-inventory-limit` | Analyzed-file enumeration grows seeds beyond the file allowance | `follow-up-owner` FU-005 and `agreed-solution-and-cleanup`: admit inventory candidates before insertion | Unit 1; construction budget | `analyzed-budget-evidence` |
| `package-inventory-limit` | A broad or flat selected package folder bypasses candidate admission | `follow-up-owner` FU-005: enforce the budget during package inventory, not only later processing | Unit 1; bounded source scope | `package-budget-evidence` |
| `context-path-accounting` | Repeated phases spend multiple slots, or a context reset/global path dedup undercounts independent context work | `agreed-solution-and-cleanup`; `index-owner` per-context discovery and index-wide counter lifetime | Unit 1; source of truth | `accounting-evidence` |
| `explicit-target-guarding` | A lazy returned target bypasses admission between fixed-point batches | `agreed-solution-and-cleanup`: all direct constructor source-consumption sites use the same admission boundary | Unit 1; recognition and work boundaries | `guard-coverage-evidence` |
| `elapsed-construction-limit` | Inventory entries, synchronous-call returns or final owner extraction continue after elapsed exhaustion | `follow-up-owner` FU-005; `runtime-boundary`; agreed construction-only clock | Unit 1; temporal closure | `elapsed-evidence` |
| `terminal-index-exhaustion` | A recursive or per-context catch converts exhaustion into a recoverable gap and starts later work | `agreed-solution-and-cleanup`; `index-owner` broad catches | Unit 1; terminal failure boundary | `terminal-evidence` |
| `exhaustion-reporting` | Named membership hides count exhaustion or erases unrelated reliable evidence | `product-requirements`; `public-results`; agreed existing-code diagnostic mapping | Unit 1; compatibility | `report-evidence` |
| `elapsed-cause-reporting` | The diagnostic consumer substitutes a count cause for actual time exhaustion | `agreed-solution-and-cleanup`: the existing named issue explains the relevant count/time cause | Unit 1; diagnostic consumer | `elapsed-report-evidence` |
| `ordinary-part-behavior` | Budget changes alter valid named/URI ownership, cycles or ambiguity | `part-semantics`; `follow-up-owner` acceptance | Unit 1; compatibility | `part-regression-evidence` |
| `observation-window-retention` | Removing or relocating directory/alias observations weakens input conflict detection | `filesystem-boundary`; `resource-observations`; agreed unchanged observation ordering | Unit 1; source and temporal boundaries | `observation-evidence` |
| `operational-guide-accuracy` | The guide claims an invocation-wide or whole-analyzer hard limit instead of the implemented construction bound | `agreed-solution-and-cleanup`; `dart-guide`; `project-lifecycle` | Unit 1; documentation compatibility | `guide-evidence` |
| `opaque-work-exclusion` | The fix invents an instantaneous internal analyzer/FS or whole-check work guarantee | `follow-up-owner`; `runtime-boundary`; agreed discovery-owned scope | Out of Scope; Work Budget And Cost Displacement | `guide-evidence` |
| `mechanism-scope-exclusion` | The fix introduces analyzer-state reconciliation, persistent caches, callback coordination or process infrastructure | `agreed-solution-and-cleanup`; `module-architecture` | Out of Scope; Source of Truth | `guard-coverage-evidence` |
| `follow-up-reset` | The old FU item and audit inventory remain after completed work, or are removed before acceptance/integration | `agreed-solution-and-cleanup`: subsequent user instruction to leave the follow-up file pristine; `repository-instructions` closure order | Unit 2; ordering and lifecycle | `follow-up-evidence` |

## Repository Evidence

- `user request` / conversation authority (no filesystem line applies): the user requested a Change Contract after the solution specified one early context-path admission gate, the existing 100,000/120-second construction limits, reuse of seeds and existing phases/observations, terminal propagation and the existing named diagnostic, with opaque/upstream/later-query exclusions. The concrete once-only time scenario specifies a real Directory delegate, a 121-second delay and a 145-second external watchdog; count evidence uses real prepared unreferenced candidates and read/known-path baselines -> preserve those decisions without adding production test settings or whole-analyzer accounting.
- `user request` / subsequent cleanup instruction (no filesystem line applies): "После выполнения очищаем falloup.md чтоб он был девственный" refers to the established follow-up file -> reset that file after accepted integrated implementation, preserving its reusable rules and empty Items section rather than creating an audit replacement.
- `docs/planning/FOLLOW_UPS.md:37` / accepted work: FU-005 is the only open item and explicitly owns initial discovery budgeting -> this contract consumes that item without expanding other historical audit findings.
- `lib/src/inspection/dart_parts.dart:18` / index state: the clock and counter belong to one instance, while each context gets its own discovery pass -> preserve index-wide accounting across contexts of one project collection.
- `lib/src/inspection/dart_parts.dart:43` / seed acquisition: analyzed files and package children enter the seed set before the counter increments at line 93 -> replace processed-only accounting with first candidate admission during inventory.
- `lib/src/inspection/dart_parts.dart:45` / recursive failure handling: a child walk runs inside its parent's generic catch -> terminal exhaustion must propagate through folder recovery.
- `lib/src/inspection/dart_parts.dart:22` / context recovery: generic failures are caught inside the context loop -> terminal exhaustion must stop the entire constructor rather than continue another context.
- `lib/src/inspection/dart_parts.dart:75` / returned URI targets: discovery explicitly inspects compiler-returned physical targets -> admission covers these targets before direct inspection, including targets returned after a pending batch was collected.
- `lib/src/inspection/dart_parts.dart:87` / fixed point: pending files are materialized without per-entry checks -> pending collection needs checked admission/time boundaries without a new whole-state reconciliation pass.
- `lib/src/inspection/dart_parts.dart:116` / owner extraction: existing final extraction records and canonicalizes parts without budget checks -> construction closure includes this phase.
- `lib/src/inspection/dart_parts.dart:137` / subsequent verification: unique-owner queries invoke resolved-library verification after index construction -> the construction bound must not be advertised as a deadline for that later analyzer operation.
- `lib/src/inspection/dart_directives.dart:129` / direct consumer: the index is lazy and reused by named-membership branches; URI membership takes a separate route -> attach the reason only to relevant named-index failures.
- `lib/src/inspection/dart_directives.dart:208` / result mapping: unproven membership marks partial evidence using the existing issue while target facts are still appended -> preserve the code/channel and independent provenance facts.
- `lib/src/inspection/dart_adapter.dart:57` / lifecycle: one collection and directive collector are created per project inspection; line 83 separately forces context inventory -> no new whole-check counter or upstream inventory limit is claimed.
- `lib/src/inspection/project_evidence.dart:40` / coverage distinction: discovery completeness concerns context membership/tool errors -> index exhaustion is not evidence that the public context-discovery flag must be false.
- `lib/src/inspection/dart_resources.dart:28` / observation owner: each record acquires physical identity, inventory/hash and alias evidence before output deduplication -> preserve both current directory observation calls and their order rather than reuse stale observations.
- `lib/src/inspection/dart_resources.dart:185` / direct read evidence: wrapped reads append the path before reading actual bytes -> a prepared unreferenced candidate subtree and a baseline/suffix can distinguish fresh candidate load attempts from earlier SDK/corpus reads.
- `test/dart_part_discovery_test.dart:11` / existing proof: real Inspection covers conditional closure, ambiguity, retained targets and independent violations, but not resource exhaustion -> retain semantic coverage and add narrowly owned opt-in budget coverage.
- `test/module_structure_test.dart:10` / direct structural consumer: production imports are discovered from actual source and checked against module responsibilities, rather than an exact complete file inventory -> use this existing guard without adding copied file/diagnostic/budget registries or parity snapshots.
- `contracts/json/decision.md:7` / diagnostic compatibility: codes have an open vocabulary while schema-1 shape remains fixed; `contracts/json/public-result.schema.json:144` validates code form rather than an index-specific registry -> changing the existing issue's explanatory message needs no new code inventory or schema.
- `test/support/policy_loading_signal_driver.dart:17` / IO fault boundary: an existing test driver uses SDK IOOverrides around real production code -> timeout proof may substitute the directory operation without a production clock/limit setting.
- `test/support/process_support.dart:9` / process boundary: capture accepts an external timeout and kills/reaps its direct child on failure -> the long time probe must be externally bounded and report cleanup failures.
- `docs/implementation/dart-check.md:23` / operational promise: the guide currently describes an invocation-local 100,000-file/120-second index -> make its counted unit, project-collection lifetime and opaque-operation exclusions precise with the behavior change.
- `docs/planning/README.md:9` / active registry: direct directory membership owns current artifacts -> no duplicate plan link or status registry is added.

## Boundaries

Owner: Inspection's existing DartParts construction owner, with DartDirectives as its named-membership diagnostic consumer; the follow-up inventory owns the final documentation reset.
In Scope: First admission of discovery-owned source candidates, all constructor phases and context transitions, terminal count/time handling, existing named-issue explanation, the operational guide, nearest owner proof, and the user-requested post-completion follow-up reset.
Out of Scope: The accepted exclusions are internal/transitive work within an opaque analyzer or filesystem operation; independent corpus/context inventory; subsequent resolved-library verification; a hard deadline for all Inspection work; changing URI semantics, policy evaluation, public error codes or schemas; dependency changes; knownFilePaths reconciliation/cardinality assumptions; seed snapshots, new caches/callback coordination, analyzer forks or worker processes; native bridges; installation, publication, remote/platform certification; new research/design/proof registries. These are exclusions from this work, not waivers of existing identity revalidation or independent-evidence retention.
Source of Truth: DartParts owns the production 100,000-candidate allowance and 120-second construction clock. The context-local seed set becomes the sole set of admitted absolute analyzer paths; the cumulative counter spans the index's contexts. The existing visited FileState set retains processing identity and is not another admission registry. One stored exhaustion cause supplies both the constructor gap and the existing named diagnostic; no second certainty flag or mirrored diagnostic/configuration inventory is added. Direct consumers read these owners. The guide explains the guarantee but is not parsed into a parallel machine policy. Verification inputs/oracles independently exercise the accepted limit and do not derive expected success from the implementation's admission counter.
Compatibility: Keep schema and policy versions, diagnostic code/channel, status/exit mapping, configuration, persisted formats, dependency pins, context descriptors, provenance, ordinary named/URI/cyclic/ambiguous part behavior and physical observation/revalidation semantics. Exhaustion yields the existing named-owner unknown with a count/time explanation, partial analysis and incomplete/2 while independent facts/violations survive; do not force discovery_complete=false. The guide must clarify the previous broad wording. Follow-up cleanup is explicitly user-authorized documentation deletion after completion and does not retire any product requirement.
Order Constraints: Establish sensitive pre-fix owner evidence before repairing behavior. Keep admission, terminal propagation, named consumer mapping, owner proof and guide correction in the same closed behavior unit. Reject a new candidate before direct source work; allow admitted candidates to finish subject to elapsed checks. Propagate terminal failure before later phases/contexts and aggregate resource failures afterwards. Execute acceptance before claiming closure. Reset follow-ups only after Unit 1 acceptance and integration; retire the active contract only after all its work and required evidence are integrated.
Temporal Surface Closure: Count the first admission of each (declared context, absolute analyzer path), not attempts, canonical physical files or successful parses. Repeats within one context are free; a second context consumes another slot. The 100,000th candidate is allowed; a new 100,001st candidate is rejected before insertion/direct load/inspection. Every phase observes the same construction clock, including inventory entries that are not Dart seeds, returns from synchronous calls, directive targets and final extraction. Opaque calls may finish after the deadline and may internally load additional paths; the next checked boundary stops further discovery-owned work. Later owner queries retain their existing separate analyzer verification semantics.
All-Or-Nothing Failure Boundary: Index construction is read-only and does not promise atomic acquisition. A terminal count/time cause makes every partially built named-owner result unusable, stops the remaining constructor work and retains ordinary gaps plus resource failures. It does not roll back observations, erase independent facts, suppress URI facts or turn one project failure into an unrelated global failure. No new write transaction is introduced.
Negative Proof And Fixture Quarantine: Use prepared real analyzer inputs in disposable roots, keep inspection offline and do not run project code/preparation during inspection. Keep opt-in high-volume proof and its support within the existing part-discovery verification responsibility. Keep the 121-second fault scenario outside the ordinary mandatory suite. An incomplete result from a different failure, a copied receipt, fixture-only validity, helper-call assertion, private counter or code-string grep is not budget proof. New independent findings before reset require disposition under existing authorities rather than silent deletion of unresolved work.
Bounded Recognition Scope: Keep the existing universe of analyzed Dart files, selected prepared package libraries and compiler-returned known files/directive targets; do not scan arbitrary disk or introduce a syntax recognizer. Guard constructor paths already owned by discovery: seed insertion/loading, pending FileState inspection/parse/kind, returned URI target inspection and included-part inspection/record/canonicalization. Preserve knownFiles traversal and visited equality. A physical path returned lazily must be admitted before direct consumption even if absent from an earlier pending batch. Internal unconsumed analyzer paths are not a new production inventory.
Work Budget And Cost Displacement: Construction/import/reset admits at most 100,000 distinct context-path candidates across one project's collection and checks a single 120-second construction clock; context-local sets do not reset the total. Mutation/update/replay has no external API: admission is local, repeated candidates do not spend another slot, ordinary failures do not refund work, and no replay/whole-state reconciliation is added. Fixed-point pending scans retain the existing algorithm with checked entries; no per-seed whole-owner pass, extra path snapshot or persistent cache is allowed. Freeze/publication/install has no deployment change: returning a partial index must not publish unique named ownership, and no work is moved into installation. Query/read preserves existing map lookup and resolved-library verification outside construction, without moving seed inventory or deferred batches into queries. Cleanup/rollback discards local state through existing lifetimes, adds no background worker or deferred work queue, and retains normal independent revalidation. Two existing directory identity snapshots remain because they are distinct observations; their opaque listing/hash cost and analyzer-internal/transitive work are explicitly excluded, not displaced or falsely counted as bounded. Probe cleanup bounds direct-child lifetime; it does not certify descendant ownership. Follow-up reset has a bounded documentation pass after acceptance/integration and cannot discharge missing implementation evidence.

## Execution Units

### [x] Unit 1: Bound named-part index construction from first candidate admission

Owner: Inspection's DartParts discovery boundary and its existing named-membership consumer.
Boundary: One project collection's read-only index construction, its operational description and direct verification; preserve independent compiler/provenance/observation owners.
Verification Profile: `BUG_FIX`
Change: Replace processed-only counting with the agreed first-admission boundary in the existing phases, guard elapsed time throughout construction, propagate a single terminal exhaustion cause through recovery, expose that cause through the existing named issue, preserve ordinary part/observation behavior, and align the guide with the exact bounded operation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `analyzed-seeds-bounded` | A prepared real context exposes more than 100,000 fresh analyzed Dart candidates | The index inventories analyzed files and attempts seed loading | Discovery accepts at most the allowance and rejects the next new candidate with count exhaustion before its insertion/direct loading | No candidate preloads or cross-candidate references may masquerade as direct-load evidence; opaque folder/analyzer work remains excluded |
| `package-seeds-bounded` | A selected prepared package outside the independent corpus has a broad/flat library with more than 100,000 fresh Dart candidates | The index inventories package children and attempts seed loading | Count exhaustion stops discovery-owned package collection/loading at the same allowance | Do not shrink the compiler/package scope, remove the real inventory or use another failure as the stopping oracle |
| `candidate-accounting` | Candidates repeat across discovery phases and one path is interpreted by multiple declared contexts | The index admits and processes candidates | A path spends one slot within its context, independent contexts spend distinct slots, and the cumulative allowance is never reset/refunded | The last allowed candidate remains processable under the time budget; visited FileState equality and canonical owner identity remain unchanged |
| `direct-consumption-guarded` | Pending collection or lazy compiler getters return source paths, including paths not present in an earlier batch | Discovery directly inspects, parses, records or canonicalizes those sources | Every such constructor path passes the same admission/time boundary before direct consumption; pending collection is checked per entry | Reuse the existing set and traversal; add no analyzer-state union scans, snapshot, callback or parallel path registry |
| `elapsed-stop` | A real index construction encounters a controlled 121-second synchronous directory-list operation | Construction resumes after that operation returns | The next budget boundary records time exhaustion, leaves named ownership unproven and starts no later construction work | Reach/return markers and the real elapsed delay must be observed; a 145-second external watchdog bounds the probe and is not the logical oracle |
| `exhaustion-stops-index` | Count/time exhaustion occurs inside a nested walk or before later constructor phases/contexts | The terminal cause crosses existing recovery boundaries | All remaining construction phases/contexts stop; the same cause is retained and resources.failures still aggregate | Ordinary inventory/parse gaps retain their existing recovery; partial owners never establish unique named membership |
| `budget-report-retains-evidence` | A real prepared check combines count exhaustion with a reliable independent dependency violation and known target evidence | Inspection assembles its report | Named membership reports DART_PART_OWNER_UNPROVEN with the count explanation; analysis is incomplete/2 and independent facts/violations remain | Do not attach a stale named-index cause to URI-only membership, replace provenance issues, change schema or force context discovery failure |
| `elapsed-report-cause` | The one-shot real time scenario exhausts index construction while a named directive is processed | The production named-membership diagnostic consumer handles that exhausted index | Its actual emitted DART_PART_OWNER_UNPROVEN diagnostic explains time exhaustion, not count exhaustion or an unrelated failure | Reuse the one-shot elapsed scenario and real constructor-to-consumer path, directly observing the diagnostic value supplied to Inspection; do not synthesize an issue or infer its message from the internal reason |
| `part-semantics-retained` | Prepared inputs cover normal named and URI parts, reachable cycles, conditional closure and owner ambiguity below the resource bound | Inspection establishes membership and dependencies | Ordinary unique owners, ambiguity, unresolved branches and independent violations retain their existing semantics | Preserve physical ownership, context interpretation and policy/provenance boundaries; absence of an optional fixture is a gap |
| `observations-retained` | Directory identities, aliases and input conflicts can be observed during discovery | Index construction acquires evidence and Inspection revalidates it | Existing positive/negative/inventory/alias evidence and conflicting identities still reach independent revalidation | Keep both directory record calls/order and skipped alias/cycle observations; no atomic-snapshot claim |
| `guide-matches-bound` | The guide describes an invocation-local file/time limit without the precise unit and operation boundary | The owning change updates its operational description | The guide states context-path admission, the project-collection construction lifetime, included phases and opaque/upstream/query exclusions | No global analyzer allocation, total Inspection deadline or instantaneous interruption promise is introduced |

Depends On: None

### [x] Unit 2: Reset the follow-up inventory after the repaired work is complete

Owner: The existing follow-up documentation inventory.
Boundary: User-authorized reset of docs/planning/FOLLOW_UPS.md after the implementation and its acceptance are integrated.
Verification Profile: `DOCUMENTATION`
Change: Leave the reusable title, purpose/rules and an empty Items section; remove the completed item, audit disposition, suggested order and initial-inventory evidence without creating another audit/status artifact.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `follow-ups-reset-after-completion` | Unit 1 acceptance has passed and the repaired behavior is integrated; no newly unresolved follow-up is being silently discarded | The documentation owner resets the follow-up inventory | The file remains at its established path with its introductory rules and empty items; no old item or audit inventory remains | Never clear it during authoring or before implementation acceptance/integration; preserve the file and planning-map route; resolve newly discovered work before resetting |

Depends On:
- Unit 1 — produces: integrated bounded discovery with its accepted owner/report evidence and corrected guide; consumed as: the prerequisite for retiring FU-005 and clearing its historical inventory.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `analyzed-budget-evidence` | `analyzed-seeds-bounded` | `RUNTIME` | Opt-in real DartParts integration owned by part-discovery verification; prepared analyzed candidates with readPaths baseline/suffix and independent known-path baseline/delta | The current addAll drains analyzed candidates and loads seeds while the counter is still zero | Same prepared trigger demonstrates pre-fix over-allowance fresh attempts and post-fix count exhaustion with at most the allowed distinct candidate attempts | Prove candidate preloads absent and separate SDK/root reads; observe actual compiler/resource attempts, not the admission helper/counter or generic incomplete status | A late guard loads all candidates then reports count exhaustion; kill on the first over-allowance fresh candidate attempt even though the final status is incomplete | `ADD` | Part-discovery opt-in analyzed-inventory budget integration family | `analyzed-budget-admission` |
| `package-budget-evidence` | `package-seeds-bounded` | `RUNTIME` | Opt-in real package-library variant using more than 100,000 empty unreferenced external candidates and actual read/known-path evidence | Flat package child insertion and seed loading complete before visited accounting begins | Pre-fix over-allowance attempts and post-fix bounded direct work with count-specific cause on the same prepared input | Package must be selected but unimported, outside corpus and free of candidate-to-candidate references; reject synthetic compiler states or failure due to time/invalid metadata | Only analyzed-file inventory is guarded while package collection/loading stays unbounded; kill on over-allowance fresh package attempt or absent count cause | `ADD` | Part-discovery opt-in selected-package budget integration family | `package-budget-admission` |
| `accounting-evidence` | `candidate-accounting` | `RUNTIME` | Real-context variants of opt-in owner proof, with repeated paths, overlapping inventory routes and multiple context interpretations | Current count is processed FileState work, has no inventory admission and does not define the intended phase-independent path unit | Repeated paths do not cause early exhaustion, distinct context work consumes separate allowance, and the next new candidate stops before direct work | Observe actual context-specific interpretation/results and candidate attempts against the accepted unit; reject helper return assertions or a test-computed receipt copied from production state | Resetting the total for each context, global path dedup or charging the same phase repeat can appear correct on a single-context fixture; kill with the corresponding early/late exhaustion variant | `ADD` | Part-discovery opt-in candidate-accounting integration family | `accounting-admission` |
| `guard-coverage-evidence` | `direct-consumption-guarded` | `SOURCE_QUERY` | Bounded semantic control/data-flow inspection of the constructor, recursive inventory, pending batches, returned URI targets and owner extraction | Seed insertion, pending materialization and later target consumption currently do not share first-admission enforcement | Every direct constructor source-consumption route is dominated by the admission/time boundary; no prohibited additional inventory/cache/coordinator exists | This is structural coverage evidence only; runtime count proof remains in its own rows. Inspect behavior/data flow, not a fixed helper name, copied call inventory or token count | Seed guarding is correct but a lazy returned target reaches exists/parse/record without admission; kill on that concrete bypass even if count fixtures pass | `NONE` | None | None |
| `elapsed-evidence` | `elapsed-stop` | `RUNTIME` | Required once-only real owner integration outside the ordinary suite, using a test-driver Directory delegate installed before wrapper creation and armed immediately before construction | Existing checks miss per-entry work and final extraction; nested recovery can hide time exhaustion | Actual enter/return markers bracket at least 121 seconds, then the production time reason appears and named ownership stays unproven with no later construction work; child exits before the 145-second watchdog | Keep real Stopwatch/analyzer/listing delegation; reject watchdog expiry, a missing marker, an inventory exception, mocked clock or count-only failure as time proof | The override is never reached or timeout is swallowed while later work runs; kill on missing return/time reason, any later marked construction operation, or watchdog failure | `NONE` | None | None |
| `elapsed-report-evidence` | `elapsed-report-cause` | `RUNTIME` | The same once-only time integration exercises the real named-issue producer in DartDirectives, or the full Inspection route, and captures the actual diagnostic value it emits | The existing generic message cannot distinguish time from count; owner-only time proof does not inspect the diagnostic consumer | After the marked delay and actual time exhaustion, the emitted DART_PART_OWNER_UNPROVEN explains time and is not relabeled as count | Use the real exhausted constructor and production consumer in the same scenario; reject manual diagnostic construction, internal-reason-only assertions and count-only report evidence. No additional long run or permanent artifact is required | A correct internal time reason is mapped to a constant count message; kill on the emitted diagnostic's wrong cause even when owner exhaustion checks pass | `NONE` | None | None |
| `terminal-evidence` | `exhaustion-stops-index` | `RUNTIME` | Opt-in owner fault variants spanning recursive package walks and later phases/contexts, with real directory/read event evidence and resource-failure aggregation | Parent and per-context broad catches can record exhaustion and continue | No later discovery phase/context is entered after terminal exhaustion; one cause explains failure and ordinary resource failures remain represented | Use real source/resource activity at owner boundaries; reject merely asserting an exception was thrown or an incomplete status; reuse count/time fixtures rather than add a production hook | A local catch reports exhaustion yet visits a sibling/later context; kill on its post-baseline directory/read activity or lost resource-failure evidence | `ADD` | Part-discovery opt-in terminal-exhaustion lifecycle family | `terminal-admission` |
| `report-evidence` | `budget-report-retains-evidence` | `RUNTIME` | Opt-in Inspection.check coverage using the prepared over-budget package and independent known edge/violation | Current named issue gives only the generic unproven-owner message and no budget cause | Existing named issue carries count cause, report remains incomplete/2 and selected independent facts/violations retain their identities | Assert actual report values/ranges/resolutions, not whole-output snapshots or source strings; do not treat discoveryComplete as an index flag | The cause is visible but all other facts are dropped, or a URI-only issue inherits the stale cause; kill on missing independent facts/violation or misattributed issue | `EXTEND_COVERAGE` | test/dart_part_discovery_test.dart, with opt-in budget report coverage under the same owner | `report-admission` |
| `part-regression-evidence` | `part-semantics-retained` | `TEST` | Existing Dart owner suites via `dart --suppress-analytics test test/dart*_test.dart`; a bounded prepared cycle case where retained coverage lacks that route | Existing real part/conditional/ambiguity proof exists, but no run yet establishes it against the repaired admission path | Normal owners, URI ambiguity, conditional closure and independent violations retain their expected results before/after; the prepared cycle terminates with unchanged meaning | Use real prepared compiler inputs and existing semantic oracles; reject unchanged helper unit tests, fixture validation alone or skipped fixtures as successful runtime evidence | An aggressive cap/key change incorrectly marks a small repeated/cyclic input exhausted or chooses an ambiguous owner; kill on the changed semantic result | `NONE` | None | None |
| `observation-evidence` | `observations-retained` | `MANUAL_INSPECTION` | Bounded review of both directory-record routes, alias/cycle skips, failure aggregation and unchanged final revalidation consumers, alongside retained real input-identity scenarios | Current resource recording produces distinct identities before deduplication; a budget repair has no evidence yet preserving those routes | No normal-path observation/alias route is removed or relocated; differing identities and retained observations still feed existing revalidation | Review actual acquisition/consumer flow and retained scenario results; reject equal output counts, cached hashes or the claim that two calls are always duplicates | One pre-enumeration record or skipped alias record disappears and changed-input detection narrows; kill on the removed evidence route even if stable files yield identical hashes | `NONE` | None | None |
| `guide-evidence` | `guide-matches-bound` | `MANUAL_INSPECTION` | Bounded comparison of the changed Dart guide with index construction, its direct consumer, project collection and later owner query | The current guide's broad invocation-local wording omits the actual admission and operation boundaries | Every stated unit, lifetime, phase and exclusion agrees with the repaired owner; links remain valid | No prose parsing as runtime proof; reject wording-token parity or a statement that the whole analyzer is capped | The guide says whole-check/whole-analyzer or includes later queries despite construction-only enforcement; kill on that semantic mismatch | `NONE` | None | None |
| `follow-up-evidence` | `follow-ups-reset-after-completion` | `MANUAL_INSPECTION` | Established follow-up file and planning-map route, compared with Unit 1 acceptance/integration evidence | The file contains FU-005 plus audit disposition and initial inventory | Only reusable introduction/rules and an empty Items section remain, after accepted integrated work | Inspect the actual file and chronology; no new wording lock, copied template validator or audit mirror; check any newly discovered finding before removal | The file is empty because it was erased before implementation or unresolved work was silently dropped; kill on missing Unit 1 acceptance/integration or unresolved item disposition | `NONE` | None | None |

## Permanent Artifact Admissions

### `analyzed-budget-admission`: Analyzed-source candidate admission

Covers: `analyzed-seeds-bounded`
Impact: `ADD`
Failure family: analyzed-file inventory/loading bypasses the source candidate cap
Failure mode or stable invariant: discovery-owned analyzed candidates stop before accepting or directly loading the first over-allowance path
Verification owner: existing Dart part-discovery integration responsibility
Current verification gap: normal part scenarios do not exhaust initial analyzed inventory
Failing witness: current addAll and initial seed loads occur before counter increments
Durable and refactor-stable value: a future inventory rewrite can silently restore unbounded preparation work; opt-in real boundary coverage catches that without locking private helpers. High-volume disk/setup cost stays outside ordinary runs; a temporary probe alone would not protect recurrence.
Artifact target: Part-discovery opt-in analyzed-inventory budget integration family

### `package-budget-admission`: Selected-package candidate admission

Covers: `package-seeds-bounded`
Impact: `ADD`
Failure family: broad/flat package inventory bypasses the cap while analyzed sources remain guarded
Failure mode or stable invariant: the same admission allowance covers selected package candidates before direct loading
Verification owner: existing Dart part-discovery integration responsibility
Current verification gap: the current prepared dependency case proves ambiguity, not large package inventory exhaustion
Failing witness: package children enter seeds and are loaded without candidate accounting
Durable and refactor-stable value: external prepared packages are a distinct supported input route; a source-only regression stays green if this route breaks. Reuse prepared scenarios/support and opt-in execution rather than duplicate a mandatory heavy suite or add production settings.
Artifact target: Part-discovery opt-in selected-package budget integration family

### `accounting-admission`: Context-sensitive candidate accounting

Covers: `candidate-accounting`
Impact: `ADD`
Failure family: repeated or context-specific work is charged with the wrong identity/lifetime
Failure mode or stable invariant: one slot per context-path across phases, one cumulative allowance across contexts
Verification owner: existing Dart part-discovery integration responsibility
Current verification gap: no retained scenario exercises resource admission with repeats across phases and contexts
Failing witness: processed-only accounting cannot establish the newly specified initial-inventory unit
Durable and refactor-stable value: context resets, global dedup and double charging can cause overrun or false incompleteness after a small refactor. Scenario variants reuse opt-in setup and observe real results, without requiring a private counter or another production seam.
Artifact target: Part-discovery opt-in candidate-accounting integration family

### `terminal-admission`: Index-wide terminal exhaustion

Covers: `exhaustion-stops-index`
Impact: `ADD`
Failure family: broad recovery catches retain a failure label but allow later discovery work
Failure mode or stable invariant: terminal exhaustion ends all remaining constructor phases/contexts and preserves resource-failure aggregation
Verification owner: existing Dart part-discovery lifecycle integration responsibility
Current verification gap: ordinary incomplete-owner scenarios do not distinguish terminal stop from catch-and-continue
Failing witness: recursion and the constructor both have generic recovery around budget-bearing work
Durable and refactor-stable value: recovery changes can reintroduce substantial later work despite a correct report label. Actual resource activity falsifies that regression; reuse budget fixtures and keep the 121-second once-only probe nonpermanent rather than creating another long-running mandatory test.
Artifact target: Part-discovery opt-in terminal-exhaustion lifecycle family

### `report-admission`: Budget-specific named membership reporting

Covers: `budget-report-retains-evidence`
Impact: `EXTEND_COVERAGE`
Failure family: budget cause or independent evidence is lost at the named-membership report boundary
Failure mode or stable invariant: the existing named issue explains actual budget exhaustion while reliable independent facts and violations survive
Verification owner: existing Inspection.check part-discovery suite
Current verification gap: retained ambiguity/provenance scenarios do not identify count/time exhaustion
Failing witness: current DART_PART_OWNER_UNPROVEN has only a generic explanation
Durable and refactor-stable value: owner-state correctness alone cannot detect report filtering or stale-cause attribution. Extend the existing owner with an opt-in real budget scenario; reuse the prepared input rather than replay the same load counter at CLI/process layers.
Artifact target: test/dart_part_discovery_test.dart, with opt-in budget report coverage under the same owner

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Static analysis | Changed production/test owners and repository dependencies | From the prepared repository root: `dart --suppress-analytics analyze` | Exit 0 with no analyzer errors |
| Full repository tests | Repository behavior, existing module boundaries and shared consumers beyond focused Dart proof | From the prepared repository root: `dart --suppress-analytics test` | Required cases pass; optional fixture/platform skips are individually reported as gaps |
| Source authority closure | Budget constants/state, named diagnostic consumer, guide, schema consumer and existing module guard | Inspect the final owner/consumer diff for independent manual mirrors, copied registries and unowned certainty signals | One production budget/terminal source, no new manual parity inventory or schema/config change, mandatory guide correction present |
| Finding disposition | FU-005 and every concrete finding from implementation/evidence/review | Apply the existing finding-disposition rules; require all owner Matrix evidence before Unit 2 and resolve any additional work before reset | Required fixes are complete or block closure; no unresolved finding is erased by the requested pristine inventory |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Active contract form | This contract until lifecycle retirement | `python3 .agents/skills/change-contract/scripts/contract_lint.py docs/planning/plans/2026-11-29-dart-part-discovery-budgets.md` | Contract form and references are valid |
| Artifact routes | Planning map and active/history placement | `python3 .agents/scripts/verify_artifacts.py --root .` | Established directory registry and local routes remain valid |
| Lifecycle closure | Implementation, follow-up reset and this active contract | Check actual acceptance and integration before inventory reset; move the completed contract to matching history with filename preserved only after all units/evidence are integrated; inspect remaining references | No premature closure, no duplicate active artifact or new status registry, established follow-up path remains valid and empty of completed work |
