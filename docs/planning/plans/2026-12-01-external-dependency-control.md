# Change Contract

## Goal

Archway checks explicit module permissions for proved external packages and SDK libraries, exclusive module ownership of external packages, and optional explicitly selected Dart-package dependency declarations, reporting the dependency and responsible rule through the existing check diagnostics while preserving provenance, independent findings, incomplete-result precedence and projects without active new rules.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `external-control-design` | docs/planning/designs/2026-12-01-external-dependency-control.md |
| Research | none | none |
| PLAN | none | none |
| Other | `feature-request` | user request |
| Other | `fork-decomposition` | user request |
| Other | `repository-rules` | AGENTS.md |
| Other | `contract-workflow` | .agents/skills/change-contract/SKILL.md |
| Other | `verification-rules` | .agents/rules/verification.md |
| Other | `requirements` | docs/spec/requirements.md |
| Other | `architecture` | docs/spec/architecture.md |
| Other | `acceptance` | docs/spec/acceptance.md |
| Other | `public-semantics` | contracts/json/decision.md |
| Other | `policy-schema` | contracts/json/policy.schema.json |
| Other | `contract-routes` | contracts/README.md |
| Other | `provenance-contract` | contracts/compatibility/package-provenance.md |
| Other | `language-boundary` | contracts/entrypoints/language-notes.md |
| Other | `dart-guide` | docs/implementation/dart-check.md |
| Other | `filesystem-guide` | docs/implementation/filesystem-io.md |
| Other | `runtime-guide` | docs/implementation/runtime-failures.md |
| Other | `ci-guide` | tool/ci/README.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `plan-owner` | lib/src/plan/plan.dart |
| Other | `policy-loader` | lib/src/plan/policy_loader.dart |
| Other | `runtime-shape` | lib/src/plan/policy_schema.dart |
| Other | `package-proof` | lib/src/inspection/dart_packages.dart |
| Other | `proof-values` | lib/src/inspection/dart_provenance.dart |
| Other | `target-proof` | lib/src/inspection/dart_target_resolver.dart |
| Other | `flutter-proof` | lib/src/inspection/dart_flutter.dart |
| Other | `directive-handoff` | lib/src/inspection/dart_directives.dart |
| Other | `project-evidence` | lib/src/inspection/project_evidence.dart |
| Other | `adapter-lifetime` | lib/src/inspection/dart_adapter.dart |
| Other | `sdk-preparation-cache` | lib/src/inspection/dart_runtime.dart |
| Other | `assessment` | lib/src/inspection/assessment.dart |
| Other | `project-resources` | lib/src/inspection/dart_resources.dart |
| Other | `yaml-acquisition` | lib/src/inspection/dart_provenance_inputs.dart |
| Other | `inspection-order` | lib/src/inspection/inspection.dart |
| Other | `observation-ledger` | lib/src/inspection/observations.dart |
| Other | `physical-alias-specification` | test/dart_package_adversarial_test.dart |
| Other | `finite-oracle` | contracts/json/entrypoint_oracle.dart |
| Other | `module-verifier` | test/module_structure_test.dart |
| Other | `shape-conformance` | test/plan_conformance_test.dart |
| Other | `schema-conformance` | test/contracts/json_schema_test.dart |
| Other | `public-conformance` | test/contracts/public_contract_test.dart |
| Other | `bundle-verifier` | contracts/run_tests.dart |
| Other | `bundle-receipt` | contracts/manifest.json |
| Other | `pinned-sdk-mapping` | /Users/blackpika/.pub-cache/hosted/pub.dev/analyzer-14.7.0/lib/src/dart/sdk/sdk.dart |


## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `policy-authority` | Acquisition or a parallel registry makes policy decisions | Design D-001, A-001, I-011–I-013; architecture | Owner; Unit 1 | `owner-direction-evidence` |
| `closed-shape` | Malformed opt-in syntax reaches a Plan | Design D-002, A-002, I-002 | Units 1–7; Bounded Recognition Scope | `shape-evidence` |
| `binding-admission` | Wrong project/root or duplicate normalized binding selects a manifest | Design D-002, A-002 | Unit 6 | `binding-evidence` |
| `frozen-rules` | Mutation or duplicate normalization changes published rule provenance | Design D-002, A-002 | Unit 2; Source of Truth | `generation-evidence` |
| `package-denial` | A proved direct package use bypasses deny | Design D-003, A-003 | Unit 1 | `package-deny-evidence` |
| `closed-permission` | Empty/omitted allow or deny overlap has the wrong verdict/pointer | Design D-003, A-003 | Unit 2 | `allow-evidence` |
| `exclusive-use` | Another module uses an owned package or the owner gains a grant | Design D-003, A-003 | Unit 5 | `owner-evidence` |
| `physical-name` | File-URI spelling or incomplete joins fabricate a package decision | Design D-004, A-004, I-006 | Unit 1 | `package-proof-evidence` |
| `repeated-key` | Contradictory semantic keys merge under one public URI | Design D-004, A-004 | Unit 1 | `repeat-evidence` |
| `sdk-mapping` | SDK suffix spelling replaces the successful mapping's library key | Design D-004, A-004 | Unit 3 | `sdk-evidence` |
| `flutter-mapping` | SDK packages or exact non-ui embedder keys lose proof identity | Design D-004, A-004 | Unit 4 | `flutter-evidence` |
| `raw-declarations` | Unused/nested/source-empty declarations escape name permission | Design D-005, A-005 | Unit 6 | `declaration-evidence` |
| `section-permission` | Dev rules, absent/null sections or overrides change the wrong decision | Design D-003, D-005, A-005 | Unit 7 | `section-evidence` |
| `document-failure` | Failed whole YAML produces trusted rows or erases another binding | Design D-005, A-006 | Unit 6 | `document-evidence` |
| `section-isolation` | A bad section/entry suppresses independently valid names | Design D-005, A-006 | Unit 7 | `parse-isolation-evidence` |
| `sdk-failure-retention` | Preparation failure discards declarations or creates listing failure history | Design D-005, D-006, A-006, A-007 | Unit 6 | `preparation-evidence` |
| `sdk-input-cache-scope` | Shared SDK preparation replays unrelated pre-SDK project observations | Design D-005, D-006, A-008, A-014; sdk-preparation-cache | Unit 6 | `sdk-cache-evidence` |
| `delivered-stop` | Delivered cancellation resumes work, hides skipped bindings or loses findings | Design D-006, A-007 | Unit 10; Temporal Surface Closure | `cancellation-evidence` |
| `raw-conflict` | Conflicting observations admit an affected project's declarations | Design D-006, A-008 | Unit 8 | `conflict-evidence` |
| `late-recheck` | Original manifest/alias rows escape final independent revalidation | Design D-006, A-008 | Unit 9 | `recheck-evidence` |
| `public-transport` | New diagnostics change JSON shape, attribution or status precedence | Design D-007, A-009 | Units 1, 6; Compatibility | `transport-evidence` |
| `inactive-preservation` | Absent/inactive rules cause extra reads or change old decisions/queries | Design D-007, A-009 | Units 1, 6 | `inactive-evidence` |
| `fixture-privilege` | A fixture name or copied catalogue becomes production recognition | Design D-008, A-010 | Unit 1; Negative Proof And Fixture Quarantine | `quarantine-evidence` |
| `normative-agreement` | Existing durable owners describe different selected behavior | Design D-007, A-011, I-001, I-003–I-008 | Every behavior-owning unit | `normative-evidence` |
| `independent-reference` | Finite expectations share implementation errors or pretend to prove origin | Design D-008, A-012, I-009 | Units 1–7 | `reference-evidence` |
| `final-receipt` | Final bundle content has a stale inventory/hash/revision | Design D-007, A-013, I-010 | Every bundle-changing unit | `receipt-evidence` |
| `indexed-work` | Matching scans rules per edge or maintains duplicate rule state | Design D-002, A-014 | Unit 2; Work Budget And Cost Displacement | `index-work-evidence` |
| `proof-work` | Semantic-name transport reruns origin proof or classifier reads | Design D-004, A-014 | Unit 1; Work Budget And Cost Displacement | `proof-work-evidence` |
| `manifest-work` | Acquisition repeats per edge, reads inactive bindings or retains parsed caches | Design D-005, A-014 | Units 6–7; Work Budget And Cost Displacement | `manifest-work-evidence` |
| `bounded-scope` | Implementation expands into transitive analysis or dependency management | Design R-006, D-009 | Out of Scope | `scope-evidence` |
| `vertical-delivery` | A mixed integration tail defers first-consumer correctness | Fork decomposition; repository unit criteria; design R-008 | Order Constraints; Units 1–10 | `policy-owner` |
| `architecture-reentry` | Implementation silently changes a locked mapping, lifetime or public boundary | Design H-001–H-003 | Order Constraints | `bounded-feature` |

## Repository Evidence

- `lib/src/plan/policy_schema.dart:7` / closed admission: the same list currently controls recognized and required root fields -> an optional block needs explicit optional admission without changing existing required fields or pointers.
- `lib/src/plan/policy_loader.dart:134` / load boundary: syntax/shape precede normalized Plan construction at line 266 -> new references and bindings must fail before acquisition, keeping existing unrelated validation precedence.
- `lib/src/plan/plan.dart:32` / immutable model: the loader publishes normalized Plan values; permission at line 177 is local -> keep the new pure predicates and their exact-key indexes here, without changing local query projections.
- `lib/src/inspection/dart_packages.dart:364` / origin join: installed mapping, declarations and origin are joined before a proved result; validated instance name is available at line 448 -> transport that proof value instead of deriving it from a public URI.
- `lib/src/inspection/dart_provenance.dart:44` / current handoff: provenance lacks a semantic name; `DirectNamedTarget` at `lib/src/inspection/project_evidence.dart:107` retains only kind/identity -> extend producers and consumers atomically while retaining public identity.
- `lib/src/inspection/dart_directives.dart:376` / direct-target conversion: named facts converge here; `_endpoint` at `lib/src/inspection/assessment.dart:482` currently compares kind/identity -> include the semantic key in internal equivalence, leaving wire projection unchanged.
- `lib/src/inspection/dart_target_resolver.dart:159` / ordinary SDK proof: mapped-file existence and canonical equality are checked -> retain the successful mapping key, using the pinned algorithm at `/Users/blackpika/.pub-cache/hosted/pub.dev/analyzer-14.7.0/lib/src/dart/sdk/sdk.dart:91` rather than guessing in Assessment.
- `lib/src/inspection/dart_flutter.dart:454` / embedder proof: lookup uses the complete identity with canonical containment checks -> retain its exact successful key and preserve non-ui admission; do not copy the ordinary SDK prefix algorithm.
- `lib/src/inspection/dart_adapter.dart:46` / project resource lifetime: resources exist before SDK prepare at line 57 and return evidence after caught preparation failure -> read explicit manifests in that same lifetime before prepare and return independent completed rows.
- `lib/src/inspection/dart_runtime.dart:53` / shared preparation cache: cold preparation currently snapshots all provider observations and warm preparation reattributes them to the next project -> cache only the SDK-owned emission interval after the declaration prefix; retain every original prefix row in its actual provider.
- `lib/src/inspection/dart_resources.dart:232` / traced direct read: file failures propagate without appending the listing-failure list; only child listing at line 285 appends it -> reuse this owner, without resetting or duplicating failure history.
- `lib/src/inspection/dart_provenance_inputs.dart:29` / YAML boundary: the existing strict whole-document reader wraps parse failures -> no trusted rows on whole-document failure; section salvage starts only after successful decode.
- `lib/src/inspection/assessment.dart:182` / terminal admission: project conflict is checked before fact evaluation; `_boundary` at line 352 currently ignores named targets -> apply Plan to eligible named facts and declaration rows at this owner.
- `lib/src/inspection/inspection.dart:118` / order: handle retirement precedes ordered raw merge, assessment at line 137 and independent recheck at line 149 -> manifest observations must join that existing order, not a parallel freshness pass.
- `lib/src/inspection/observations.dart:375` / raw ledger: suppliers and original rows survive consolidation, with recheck at line 406 -> conflict quarantine and final recheck are separate failure families, including failed parse/preparation paths.
- `test/module_structure_test.dart:165` / repository privilege authority: exact source-role grants are distinct from user package permissions; adapter reachability is computed at line 281 -> consume this existing verifier, never mirror it in a feature registry.
- `test/plan_conformance_test.dart:20` / schema consumer: independent parsed inputs compare runtime admission with the JSON schema -> extend this same conformance boundary for the new coarse shape, without replacing semantic validation with schema success.
- `contracts/README.md:46` / direct manual-mirror consumers: standalone export versions have a distinct independent-schema lifecycle and exact-parity check; path pattern has an explicitly generated derivative at line 56 -> preserve those owners and checks; this feature changes neither version definition nor path grammar and adds no duplicate selector registry.
- `contracts/json/entrypoint_oracle.dart:318` / independent finite reference: current boundary comparison handles local edges only -> extend exact-name finite expectations independently; unchanged wire URI spelling cannot certify physical package identity.
- `contracts/run_tests.dart:9` / receipt consumer: verifier independently enumerates bundle files and compares exact hashes; `contracts/manifest.json:4` owns revision metadata -> refresh after final edits of each independently landable bundle state, without treating bytes as runtime acceptance.
- `test/dart_package_adversarial_test.dart:620` / existing compiler scenario: an aliased hosted target is imported by absolute file URI -> extend the actual target-proof regression family; this source is a scenario specification, not measured execution.
- `docs/planning/README.md:8` / active registration: dated direct children are registered by directory membership -> no copied plan inventory or navigation entry is introduced; apply lifecycle only after its completion condition.

## Boundaries

Owner: Plan owns validation, immutable rules, the sole module-use and declaration-name decisions and original denial pointers. Inspection owns compiler-neutral evidence, admission, evaluation and Report. Its Dart adapter owns factual acquisition through existing project resources. CLI owns existing serialization and exits. No compiler capability or policy evaluator crosses the adapter/Assessment boundary.

In Scope: Design R-001–R-005, R-007–R-008 and D-001–D-008, all I-001–I-013 impacts and all A-001–A-014 assurances. Preserve the ten vertical results from the user-referenced fork, [Добавить контроль зависимостей (2)](codex://threads/01a23146-585c-7a72-a065-2899f577ae22). Unit 1 closes the thin package-use seam; Unit 6 closes the thin declaration seam. Shared constructor/data changes include all affected producers, consumers and doubles atomically. Units 8–10 own independently valuable cross-project/temporal proofs and necessary owner repairs, not permission to leave earlier units unsafe. Ten units retain one coherent check extension and its real shared producer boundaries; separate contracts would duplicate those boundaries.

Out of Scope: Design R-006/D-009 exclude symbol/transitive API provenance, implicit edges, wildcards, inheritance, version/source constraints, recursive manifest discovery, install/network/Git/project execution, persistent caches, new public APIs, new policy dialects or response fields, automatic conversion, an ADR or another durable rule catalogue. Existing implementation-only module grants remain their separate owner. No existing writer, storage or public seam is retired. Measured host/route acceptance is limited to actual runs, not inferred from another host or a fixture declaration.

Source of Truth: Existing `contracts/json/decision.md` owns public semantics; the policy schema owns coarse shape; Plan implements validated immutable decisions; existing provenance owns factual identity; the raw observation ledger owns freshness. Apply I-001–I-009, I-011–I-013 at each corresponding behavior change, including requirements, architecture, acceptance, provenance and Dart guidance and contract routes. The finite reference is an independent bounded specification consumer, never a runtime authority. Its manually written expectations must be independent, not synchronized copies of production outcomes. Existing schema/runtime coarse-shape consumers are reconciled through direct conformance. Retain the existing independently usable export-version projection and schema-derived path artifact under their current lifecycle and direct parity checks; neither owns the new semantics. The receipt is a byte-inventory projection with an independent enumeration/hash invariant, refreshed after settled bundle edits (I-010). No new manual inventory, normalized list alongside indexes, cache, SDK catalogue or certainty marker is authorized. The design/contract become historical inputs after their own lifecycle closes, not lasting alternative rule owners.

Compatibility: Both policy dialects admit the final optional closed `external_dependencies` block without changing their versions. Root fields are only optional `modules`, `owners`, `packages`; module rules have optional string-array `allow`/`deny`; owners accept package selectors and existing module IDs. Bindings have `project`, normalized directory `root`, and at least one of `dependencies`/`dev_dependencies`, each with that rule shape. Selectors are exact case-sensitive `package:<name>` or `dart:<library>` with ASCII `[A-Za-z_][A-Za-z0-9_]*`; manifest rules use bare names. No trimming, coercion, wildcard, subpath, query, fragment or encoding syntax is admitted. This grammar never narrows successful provenance. Keep JSON2 fields, nullable values, public URI identities, counts, query/node/allows/export projections, CLI grammar, policy-byte hashes, deterministic order/dedup and exit precedence. Diagnostics use existing fields: EXTERNAL_DEPENDENCY_NOT_ALLOWED, EXTERNAL_DEPENDENCY_OWNED_BY_OTHER, PACKAGE_DEPENDENCY_NOT_ALLOWED, and unknown PACKAGE_DEPENDENCY_ANALYSIS_FAILED. Include exact dependency/rule or section in message, original rule_pointer, project and directive path/range or manifest logical path; manifest range may be null. Incomplete dominates known violations. Absent/inactive rules preserve permissions, classifications and acquisition. Old binaries reject the new key: document upgrading before opt-in, with no format migration or alternate writer.

Order Constraints: Source/shape updates, producer/consumer changes and nearest owner evidence accompany the behavior they authorize. Never admit a newly supported rule and silently leave it unchecked; any incremental grammar exposure must fail closed until its owning vertical behavior lands, without changing the final D-002 grammar. Shared representation migrations are compile-atomic. Use TDD for behavior changes; nearest direct evidence precedes enforcement claims. One observed behavioral red at an admitted seam drives each shared owner-level change. Coverage extensions that exercise that same delivered change through additional inputs or transport seams need not force a second production edit or regress the working tree: establish their failure sensitivity on an isolated pre-change state and their passing outcome on current code. For a compile-atomic value migration, the isolated witness may retain the necessary producer/consumer signatures while preserving the old decision or reconciliation semantics. Record the exact witness delta and chronology; distinguish this differential evidence from a test written before its production change. A compile error, unrelated policy rejection or always-green control is not a behavioral red. Each independent failure family still requires its own Matrix evidence; genuinely new behavior follows a new red/green slice. Units 1–7 carry their own normative, schema, finite-oracle, fixture-registration and receipt consequences rather than a documentation tail. The first manifest unit already obeys cancellation, conflict admission and final recheck safety; later dedicated units establish their separate cross-owner guarantees. After terminal handle close/detachment, merge raw observations in project/local emission order, withhold conflicted projects and reconcile semantic endpoints before decisions, then independently recheck and publish once. Refresh each changed bundle receipt after that unit's final bytes. H-001–H-003 require architecture re-entry if proof mapping, the observation lifetime or scope/public compatibility cannot be preserved; do not introduce a heuristic or weaker claim. Integration and required evidence precede lifecycle closure.

Temporal Surface Closure: Rules and pointers live for one immutable Plan generation. Semantic keys and URI identities are bound by one successful proof and share existing evidence lifetime. Selected manifest acquisition is a prefix of its project's provider emission order, before SDK prepare, independent of sources/contexts. Check cancellation before/after read, parse and active-section admission; yield between bindings; stop later work once delivered cancellation is observed, retain completed rows and identify every skipped active binding as unknown. Issued synchronous work is not preemptible. No yield exposes a partial report or invokes user code. SDK failure preserves completed declaration evidence but still makes the project/check incomplete. Every acquired manifest/alias, including failed parse/preparation observations, undergoes final independent recheck. Late changes retain already established independent findings and make incomplete/2; no atomic snapshot is promised.

All-Or-Nothing Failure Boundary: Policy admission publishes no Plan on invalid new shape/reference/binding and starts no adapter. Whole-document read/type/syntax/duplicate-key failure admits no declaration rows for that manifest. After successful decode, sections and valid entries survive independent section/entry failures. Manifest errors do not alter compiler folder-listing failure history. Raw conflicts withhold all source/declaration decisions of every affected project before evaluation, retaining unaffected work; do not select a clean subset of that project. Repeated endpoint disagreement includes semantic keys and withholds disputed facts. Overall check is read-only and terminal, with independent findings rather than global rollback; existing `atomic_snapshot: false` and operational error boundaries remain.

Negative Proof And Fixture Quarantine: Invalid configuration, incomplete origin joins, contradictory keys, malformed YAML, skipped work and changed aliases fail at their production owners. Exercise equivalent cases with varied ordinary names/paths. Fixture pins, fault substitutions, tables and expected values cannot create recognition branches or privileges. Independent finite examples cannot certify physical targets, compiler behavior, process signal delivery, streams, installation or unexecuted platforms. Keep preparation separate from inspection; no public test API or new general scanner is authorized.

Bounded Recognition Scope: Plan recognizes only the closed exact-token grammar and lexical project/root binding constraints of D-002; validation performs no manifest stat/read or SDK work. Nested roots may equal or be contained in a named Dart project's configured root, with normalized project/root uniqueness. Acquisition selects exactly each active binding's `root/pubspec.yaml`, without discovery. A section is active only with present allow or nonempty deny. Use the existing strict YAML reader; absent/null active sections are empty, nonmapping sections unknown, invalid/non-string names unknown and independently valid names retained. Values/origins/versions and override sections do not determine declaration permission. Actual supported direct facts alone receive module policy: owned source, proved nonlocal target; keep SOURCE_UNOWNED independent, local same-name workspace/path targets local and unresolved targets unknown. Ordinary SDK uses the successful raw prefix before slash; embedder uses its exact full successful lookup key, including keys outside config grammar. Stop under H-001 rather than adding an origin whitelist or URI heuristic.

Work Budget And Cost Displacement: Construction/import: build exact-key immutable indexes once per Plan in O(R) rule entries, retaining the first original pointer and nullable allow; no synchronized list/set. Existing origin proof supplies each semantic name without repeat joins or additional classifier reads. Acquisition decodes once per active normalized binding through the existing provider; distinct alias/project bindings may repeat decode and must retain all real observations; inactive rules add no reads. Mutation/update/replay: no mutable policy update, reset protocol or persistent cache exists; later file changes do not mutate a Plan. Freeze/publication: pass completed compact rows and keys into existing evidence, retaining no manifest bytes/YAML trees as a second freshness authority; existing terminal reconciliation and independent recheck remain allowed whole-owner passes. Query/read: matching is O(E + D) exact lookups for admitted edges and declaration rows, not repeated scans of R; this does not bound compiler, ownership lookup, I/O, existing provenance reads or required fresh rechecks. Cleanup: existing terminal retirement releases compiler/evidence lifetime; new parse state ends after each binding and indexes with the Plan generation. Do not shift decoding to edges, queries, freeze, cleanup or another invocation, and do not replace required fresh route observations with caching. No wall-clock claim or new telemetry subsystem is authorized.

## Execution Units

### [ ] Unit 1: Reject forbidden proved package uses

Owner: Plan's nonlocal-use decision and its compile-atomic Inspection handoff.
Boundary: A thin package deny path, from both policy dialects through existing physical origin proof and named-fact admission to check diagnostics.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add exact package-deny rules and original pointer state; transport proof-derived semantic identity through existing provenance/resolution/direct-fact values, reconcile repeated keys, and consume the sole Plan decision in Assessment. Include all shared value consumers required for a coherent handoff, without deferring their compile safety or altering public identities. Carry corresponding normative/coarse-schema/reference/documentation and bundle consequences with this result. Keep future rule forms fail-closed until supported.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `package-deny` | An owned source directly references a proved installed package with a matching deny, including duplicate selectors | check acquires and evaluates every supported reliable direct occurrence | EXTERNAL_DEPENDENCY_NOT_ALLOWED identifies the package and first original deny-element pointer | Import/export/all conditional arms/applicable part facts share the decision; no fabricated transitive edges or module verdict for SOURCE_UNOWNED |
| `physical-package-proof` | Prepared hosted/Git targets, physical aliases, same-name local workspace/path targets and missing/contradictory metadata controls | check resolves actual targets | Direct and file-URI external uses receive the same package rule; local targets retain local policy; unproved origins remain incomplete | No spelling/cache-name inference, new classifier reads or changed public URI identity |
| `proof-transport-work` | Existing origin joins already prove installed/SDK names | Named target facts are produced and evaluated | The successful proof value reaches the decision without another origin join or additional classifier reads | Existing independent observations and public identities remain unchanged; no work shifted into Assessment |
| `semantic-repeat` | Repeated evidence shares a public URI but has compatible or contradictory proved keys | Inspection reconciles before policy admission | Compatible facts reconcile; incompatible keys are withheld with existing uncertainty behavior | No key added to public resolution; independent admitted findings survive |
| `policy-owner` | New rule values and acquisition libraries participate in the actual production graph | Plan and Inspection process the new rules | Plan remains the only decision owner; adapter remains acquisition-only | Existing canonical module verifier covers new/disconnected libraries without a parallel privilege list |
| `closed-policy-shape` | Both dialects contain valid opt-in values or invalid fields/types/tokens/references | loadPlan validates before publication | Supported shape publishes a Plan; invalid values reject at original RFC6901 pointers | No coercion or I/O/SDK acquisition by rule validation; original unrelated validation precedence retained; later units extend their own newly exposed shape |
| `public-check-transport` | Matched prepared checks have rule violations and independent unknowns | CLI emits the terminal check result | Existing JSON2 envelope exposes exact new code, dependency, rule_pointer, project and source/manifest attribution with incomplete/2 precedence | No new response field, changed counts, query projection or URI; process exits/streams require actual route evidence as subsequent source and manifest behavior lands |
| `inactive-preservation` | Existing policy or absent/empty/inactive new blocks, with matched prepared inputs | Queries and check run | Old permission/classification/query shapes and acquisition are preserved | No selected-manifest reads from inactive rules; real hashes follow actual policy bytes; declaration controls extend this outcome in Unit 6 |
| `fixture-quarantine` | Equivalent positive/negative controls use varied ordinary names and paths | Production owners admit and check them | Decisions depend on policy and proved origins, never blessed fixture identities | Preparation pins and implementation-only module grants remain separate; no production fixture catalogue |
| `fixture-boundary-structure` | Added production recognition and decision paths consume policy/proof values | Owners process the feature inputs | Production branches and privileges derive from normative/config/proof owners rather than fixture names or copied catalogues | Existing implementation-only module grants and preparation pins keep their separate ownership; this structural inspection makes no runtime equivalence claim |
| `normative-agreement` | An owning behavior changes in any execution unit | Its existing normative owners and guidance are updated with that change | I-001–I-008 describe their own consistent selected behavior, upgrade posture and evidence limits | No new lasting rule catalogue, implementation claims unsupported by runs or promised SDK-free complete check |
| `finite-reference` | Independent exact-name cases and linked finite results cover each newly delivered rule form | Contract reference compares principal decisions and pointers | Correct cases pass and deliberately wrong reason/pointer cases fail | I-009 extends existing oracle, fixtures and index in each applicable unit; finite identity inputs are explicit and never guessed from physical URI spelling |
| `bundle-receipt` | A unit settles changes to any contract bundle file | Its receipt is refreshed for that landable state | Inventory, exact hashes and applicable revision metadata match all final bundle files | Preserve policy/JSON versions; repeat after later bundle edits; receipt does not certify behavior |
| `bounded-feature` | New rules are exercised on explicit direct facts and selected manifests | check and policy queries execute | Only the design's direct/name controls are added | No dependency preparation, network/project execution, implicit/transitive edges or changed local query scope |

Depends On: None

### [ ] Unit 2: Enforce closed module allow lists

Owner: Plan's exact nonlocal rule algebra.
Boundary: Optional/present-empty allow, deny overlap, original pointer normalization and immutable lookup lifetime.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Complete module allow/deny decisions using one nullable immutable allow index and deny index, preserving first original pointers and exact matching. Extend the corresponding shape, normative and independent-reference consequences with the behavior, without a second synchronized representation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `closed-module-allow` | Owned sources have omitted, empty, matching or missing allow and overlapping deny | Plan and check evaluate proved nonlocal facts | Omitted allow is open; empty allow rejects; deny wins; a closed miss points at the allow field | One principal diagnostic per occurrence before existing dedup; no subsystem inheritance, owner grant or change to local rules |
| `immutable-generation` | A loaded Plan has duplicate inputs and original pointer positions | Callers query it after attempted collection mutation and later input-file changes | Decisions and first original pointers remain stable for that generation | Exact case-sensitive keys; no mutable or duplicate normalized rule state |
| `indexed-matching-work` | R exact rules and repeated admitted edges/declarations are present | A Plan is constructed and its decisions queried | Rule preparation is O(R), matching O(E + D) using the exact indexes | No linear scan of all rules per fact, lazy query rebuild, or displaced normalization; existing compiler/ownership costs excluded |

Depends On:

- Unit 1 — produces: proof-keyed named facts and package-deny decision/report path; consumed as: the same nonlocal decision path for closed allow.

### [ ] Unit 3: Check ordinary Dart SDK library permissions

Owner: The existing ordinary SDK target proof and its Plan consumer.
Boundary: Successful pinned SDK mapping, including supported suffix URIs, through actual compiler facts and exact dart selectors.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Complete and expose ordinary dart-library rule matching using the exact raw library prefix selected by successful SDK mapping, after mapped-file/canonical proof. Preserve the common immutable handoff and update corresponding provenance, policy and finite-reference statements. This unit owns the distinct compiler-to-policy mapping guarantee even where shared transport already suffices.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `ordinary-sdk-permission` | Real SDK imports include denied/allowed libraries and supported subpath URIs | check resolves through the selected verified SDK | The same Plan predicate applies to the successful mapping's exact library key, including dart:io denial | Retain public URI and old origin admission; unsupported/mismatched proof stays unknown; no copied SDK token list or Assessment URI parsing |

Depends On:

- Unit 1 — produces: named-fact semantic-key handoff and Plan deny evaluation; consumed as: ordinary SDK key transport and library denial.

### [ ] Unit 4: Check Flutter SDK package and embedder permissions

Owner: The existing Flutter selected-package and exact embedder proof routes.
Boundary: Genuine prepared Flutter package/library origins and their distinct compiler-to-policy mappings.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Complete Flutter SDK-package and embedder rule integration on the common proof-keyed path. Retain proved SDK package names and full successful embedded_libs keys, with no ui-only whitelist or ordinary-SDK prefix substitution. Close this independently prepared compiler route with its corresponding provenance/guidance consequences rather than folding it into package or ordinary SDK work.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `flutter-sdk-permission` | Prepared Flutter includes SDK packages, dart:ui, another successfully admitted embedder key and misleading/local controls | check acquires actual compiler targets and applies rules | package:flutter and proved SDK packages use package rules; embedder facts retain exact successful keys; closed allow rejects nonmatching keys | Config token grammar never removes admitted nonstandard keys; local overrides remain local; missing/contradictory SDK proof stays unknown; public identities unchanged |

Depends On:

- Unit 3 — produces: SDK permission integration on the named-key handoff; consumed as: the common decision/report path with Flutter's distinct proof mapping.
- Unit 2 — produces: closed allow/deny predicate and original pointers; consumed as: rejection of proved Flutter/embedder keys absent from a present allow.

### [ ] Unit 5: Restrict a package to its exclusive module

Owner: Plan's principal nonlocal permission decision.
Boundary: Existing-module owner references and owner-before-deny-before-allow precedence for proved package endpoints.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add owners admission and exact package-owner lookup to the sole Plan decision, preserving independent module restrictions. Update the corresponding schema, normative text, independent expectations and bundle state with the result.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `exclusive-package-owner` | Proved package uses span assigned/unassigned owner modules, allow/deny combinations and local same-name controls | check evaluates owned-source direct facts | Other modules receive EXTERNAL_DEPENDENCY_OWNED_BY_OTHER at the owners mapping entry; matching owner still obeys deny and closed allow | Owner mismatch is principal; no grant, subsystem inheritance, module verdict for unowned sources or reinterpretation of local/unresolved targets; invalid owner IDs/dart owner selectors reject before acquisition |

Depends On:

- Unit 2 — produces: closed allow/deny predicate and pointers; consumed as: the restrictions remaining after owner match.
- Unit 4 — produces: package/SDK proof integration; consumed as: proven package identity across supported origin families.

### [ ] Unit 6: Check selected dependencies declarations before SDK preparation

Owner: Explicit declaration-name acquisition and Plan evaluation in the existing project lifetime.
Boundary: One selected dependencies section per binding, independent of source/context existence, using the current traced resource provider.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add normalized project/root binding validation and active dependencies configuration to the request; acquire each selected pubspec through the existing strict reader before SDK preparation; return compact compiler-neutral rows and acquisition unknowns; apply the Plan name predicate in Assessment. Include the minimal cancellation/conflict/recheck-safe lifetime from first exposure, no fake source/context facts, and all corresponding normative, schema, reference and receipt updates. Later temporal units strengthen direct cross-owner evidence rather than retrofitting missing safety.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `explicit-binding` | Both dialects select valid nested lexical roots, unknown projects, escaped roots or normalized duplicates | loadPlan validates without reading manifests | Valid explicit roots bind to the named Dart project; invalid references/containment/duplicate bindings reject at original pointers | Compiler package_roots are inclusion roots, not an inferred manifest registry; aliases/overlapping projects are not arbitrarily assigned a winner |
| `unused-declaration` | A selected active dependencies section declares forbidden unused names, including SDK/path/workspace values, with zero or unrelated sources | check acquires and evaluates the manifest | PACKAGE_DEPENDENCY_NOT_ALLOWED identifies dependency, section, binding rule_pointer, logical manifest path and project | Module owners/import permission do not grant declaration use; no source/context/edge/count fabrication; absent/null section empty |
| `manifest-document-failure` | A selected manifest is missing, unreadable, nonregular, nonmapping or has syntax/duplicate-key failure, alongside an independent valid control | check attempts actual traced read and strict decode | No trusted rows from the failed document; PACKAGE_DEPENDENCY_ANALYSIS_FAILED and incomplete/2 retain the control's violation | Every acquired input/alias still reaches final recheck; no section salvage before whole decode |
| `preparation-independent-rows` | A completed declaration acquisition precedes SDK preparation failure or a separate manifest read fault precedes compiler discovery | check continues/terminates under existing runtime guards | Completed declaration violations survive SDK failure; manifest read faults do not become compiler listing-failure history | Overall SDK requirement remains incomplete/2 even source-empty; unrelated reliable compiler facts remain eligible |
| `sdk-cache-input-isolation` | Declaration observations precede cold SDK preparation and later projects reuse the prepared SDK, with an independent project beside conflicting manifest suppliers | check prepares the SDK and consolidates actual project observations | Only SDK preparation observations are replayed; an unrelated project retains its eligible declaration and source findings | Original declaration observations stay with their actual providers and final rechecks; successful and failed SDK observations retain existing cold/warm behavior without another cache or preparation launch |
| `single-binding-acquisition` | Repeated source edges, active/inactive sections and distinct explicit bindings are configured | check acquires declarations | One read/decode per active normalized binding, none solely for inactive rules | No second provider, recursive scan, per-edge decode, persistent/invocation YAML cache or retained parse tree; existing provenance reads and fresh rechecks remain required |

Depends On:

- Unit 2 — produces: immutable exact allow/deny rules and selected denial pointers; consumed as: the same algebra for bare declaration names.

### [ ] Unit 7: Isolate dependencies and dev_dependencies decisions

Owner: Selected-section declaration evidence and independent Plan section rules.
Boundary: One decoded manifest, two independently active sections, independently valid entries and overrides.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add dev_dependencies with its own rules and complete section/entry isolation after strict whole-document parsing. Enumerate raw declared names regardless of values; keep dependency_overrides/pubspec_overrides in their existing provenance role. Update the matching public, schema, finite-reference and guidance consequences with this section behavior.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `independent-sections` | Active dependencies/dev_dependencies differ in permissions and contain absent/null sections or override declarations | check evaluates raw section membership | Each section uses only its own rule; absent/null is empty; overrides grant no permission | Both active sections share one decode; no source/owner permission inheritance or version/source evaluation |
| `section-entry-isolation` | Successfully parsed YAML has a nonmapping section or invalid/non-string entry beside valid names and an independent section | check admits section/entry evidence | Invalid work is unknown while valid names and the other section still yield their exact violations | Whole-document failures still yield no rows; failures do not mutate compiler listing history; exact section/binding attribution retained |

Depends On:

- Unit 6 — produces: explicit binding acquisition, compact rows and terminal declaration evaluation; consumed as: independently active section evidence within that same decode/lifetime.

### [ ] Unit 8: Establish cross-project manifest conflict quarantine

Owner: Existing raw observation admission into Assessment.
Boundary: Cross-project/alias observation windows that couple declaration rows and source facts to inherited project inputs.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Close the independently valuable multi-supplier conflict guarantee for manifest rows through the existing raw ledger and project gate, making necessary repairs at those owners if direct evidence reveals a gap. Retain every real alias observation; do not add a feature ledger or recompute a surviving subset. Existing sufficient behavior requires direct proof rather than artificial implementation churn.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `manifest-conflict-quarantine` | Explicit projects/aliases observe compatible or contradictory bytes/routes, with an unaffected project control, including change then reversion | Providers retire, raw observations merge and Assessment admits facts | Stable compatible aliases are accepted; every conflicted supplier's source/declaration decisions are withheld; unaffected violations survive in incomplete/2 | Original rows/supplier attribution preserved, affected discovery downgraded under existing rules; no arbitrary winner, final-hash-only healing or clean-subset recomputation |

Depends On:

- Unit 7 — produces: independent declaration sections in project evidence; consumed as: all completed rows subject to the existing inherited-project conflict gate.

### [ ] Unit 9: Establish final independent manifest and alias rechecks

Owner: Existing terminal ObservedInputs revalidation and report publication.
Boundary: Late changes after assessment, including observations from failed parse/preparation paths.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Close the separate temporal recheck guarantee for selected manifests and all original routes, repairing the owning observation handoff only if required. Preserve its distinction from pre-assessment conflict withholding and retain prior independently established findings on late changes.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `manifest-final-recheck` | Acquired manifest bytes change, disappear, an absent probe appears, an alias retargets or recheck fails after assessment | check independently revalidates before terminal publication | Each original input/route is actually rechecked; changed/unfinished inputs produce incomplete/2 while retained independent findings remain | Cover parse and SDK failure paths; changed_inputs/rechecked follow current contract; no snapshot or deduplicated-baseline-only claim |

Depends On:

- Unit 6 — produces: selected manifest observations in the existing project provider; consumed as: original input/alias rows for terminal independent recheck.

### [ ] Unit 10: Establish delivered cancellation across manifest acquisition

Owner: Existing invocation cancellation and adapter admission continuation.
Boundary: Actual cancellation delivery before, between and after completed binding work, including active sections and source-empty projects.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Close the separately valuable delivered-cancellation ordering guarantee, observing real attempted work and terminal publication rather than a precompleted signal. Repair the existing acquisition/continuation owner where needed; retain completed evidence and attribute all skipped active bindings as unknown without a new runtime or public test API.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `delivered-manifest-cancellation` | Cancellation is delivered at actual acquisition boundaries with completed findings and remaining active bindings/sections | Adapter observes it at required checks and yields between bindings | No later manifest work starts after observation; completed findings survive; every skipped active binding is unknown; terminal result is incomplete/2 | Before/after read/parse/section checks, no synchronous preemption claim or partial report; preserve post-Plan versus policy-load cancellation distinction and independent compiler controls; source/fault injection does not certify native inner-phase process timing |

Depends On:

- Unit 7 — produces: multi-section acquisition and independent completed rows; consumed as: cancellation-safe continuation across those section/binding boundaries.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `owner-direction-evidence` | `policy-owner` | `STATIC_ANALYSIS` | Existing production graph/adapter reachability enforcement in test/module_structure_test.dart plus review of actual decision flow | Current nonlocal decision path is absent | Actual new/disconnected libraries obey existing owner/capability gates and only Plan decides | Read actual graph and call/data flow; a copied capability list or behavior examples alone cannot prove ownership | Acquisition computes its own deny while examples remain correct; reject its actual forbidden reach or duplicated decision flow | `NONE` | None | None |
| `shape-evidence` | `closed-policy-shape` | `TEST` | Plan load/schema conformance owner, extended for each newly exposed rule form in both dialects | Current optional root is rejected; no new shape/reference cases exist | Independently supplied positives/negatives agree on coarse shape; load rejects semantic errors at exact original pointers before acquisition | Distinguish schema from semantic checks; helper-call/regex assertions cannot prove admission or absence of I/O | Schema admits a valid block but runtime treats it as required, accepts typo/null or normalizes away the wrong pointer; observe wrong load result/pointer or attempted acquisition | `EXTEND_COVERAGE` | test/plan_conformance_test.dart and Plan admission owner tests | `shape-admission` |
| `binding-evidence` | `explicit-binding` | `TEST` | loadPlan binding validation owner | No selected binding surface exists | Nested/equal roots accepted; unknown/non-Dart project, escape and normalized duplicate rejected without manifest/SDK access | Actual Plan load results and attempted acquisition boundary; existence of normalized helper is insufficient | Implementation assumes package_roots are pubspec roots or selects first alias; nested valid case fails or duplicate publishes a Plan | `EXTEND_COVERAGE` | Plan admission owner tests | `binding-admission` |
| `generation-evidence` | `immutable-generation` | `TEST` | Returned Plan observable decisions under collection/file mutation controls | No immutable external rule generation exists | Verdict and first pointer unchanged after mutation attempts/file changes, including duplicates and escaped pointer contexts | Compare returned decisions; private collection type or equality to production-computed expected output is not proof | Rule lists share caller mutation or point to last duplicate; subsequent result/pointer differs from independent initial expectation | `EXTEND_COVERAGE` | test/plan_test.dart and Plan conformance owner | `generation-admission` |
| `package-deny-evidence` | `package-deny` | `TEST` | Plan decisions and real prepared Inspection.check direct-fact owner | Matching package prohibition cannot be expressed/enforced | Independent expected principal code/pointer appears for all supported reliable direct fact kinds and conditional arms | Actual final target facts and check violations required; import-only fixtures or source existence cannot prove other direct occurrences | Imports fail correctly while export or alternate arm passes; corresponding actual occurrence lacks expected violation | `EXTEND_COVERAGE` | Plan/Inspection direct-dependency owner tests | `package-deny-admission` |
| `allow-evidence` | `closed-module-allow` | `TEST` | Plan and actual check with independently enumerated allow/deny table | Current named endpoints bypass policy; optional allow is rejected | Omitted/empty/matching allow and deny overlap have exact verdict, one principal reason and original pointer | Include SOURCE_UNOWNED, local/unresolved controls and direct occurrences; production predicate cannot compute expectations | Empty allow treated as absent or allow wins deny; explicit expected denial/pointer fails | `EXTEND_COVERAGE` | Plan nonlocal-decision owner tests with Inspection consumer controls | `allow-admission` |
| `owner-evidence` | `exclusive-package-owner` | `TEST` | Plan/check owner, deny, allow finite combinations with real package identities | No owners admission or decision exists | Owner mismatch principal, owner still restricted, absent owner open, exact owners pointer and local/unowned controls retained | Compare independent table and check; a single foreign-module example cannot prove owner does not grant | Foreign denial works but owner's deny is bypassed; owner-side expected denial fails | `EXTEND_COVERAGE` | Plan nonlocal-decision and Inspection consumer owner tests | `owner-admission` |
| `package-proof-evidence` | `physical-package-proof` | `TEST` | Genuine prepared hosted/Git/workspace/path projects through actual Inspection target resolution | Absolute-file alias is classified external today but cannot be prohibited by installed package name | Same proved name governs package/file aliases; local controls stay local; missing/contradictory joins remain unknown | Use actual compiler targets/prepared metadata; schema, URI/cache spelling and synthetic origin enums cannot certify joins | Named import denied while physical alias bypasses, or same-name path becomes external; actual check mismatch kills the claim | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart and existing package-origin owner suites | `package-proof-admission` |
| `repeat-evidence` | `semantic-repeat` | `TEST` | Compiler-neutral repeated-evidence admission seam with compatible/conflicting semantic endpoints | Existing _endpoint compares only kind/identity | Key conflict withholds disputed facts, compatible proof survives, independent violation retained | Direct handoff verdict, not constructor shape or public wire equality; compiler identity itself proved separately | Same public URI hides different semantic keys; disputed fact/violation remains published | `EXTEND_COVERAGE` | test/inspection_test.dart repeated-evidence owner | `repeat-admission` |
| `sdk-evidence` | `ordinary-sdk-permission` | `TEST` | Actual selected SDK target mapping and check outcomes | Builtin targets carry no selected dependency key or rule verdict | Allowed/denied libraries and supported suffixes use exact successful raw prefix with unchanged URI | Require compiler-resolved file/canonical proof and negative controls; a copied SDK catalogue or parsing an arbitrary URI is insufficient | Base dart:io denied but mapped suffix bypasses or invalid mapping grants; expected suffix verdict/proof completeness fails | `EXTEND_COVERAGE` | Existing Dart target/Inspection integration owner tests | `sdk-admission` |
| `flutter-evidence` | `flutter-sdk-permission` | `TEST` | Genuine prepared Flutter source/compiler route, plus bounded embedder mapping controls at the existing proof owner | SDK-package/embedder facts have no semantic-key policy outcome | Actual SDK packages and dart:ui follow policy; exact non-ui admitted key preserved and nonmatching closed allow rejects | Genuine selected installation for origin claims; bounded metadata substitution certifies only that mapping/recovery seam, never additional fetched/host support; no ui-only list | ui-only implementation passes ordinary fixture; a separate successfully proved non-ui key is lost or prefix-collapsed, causing wrong fact/verdict | `EXTEND_COVERAGE` | test/dart_flutter_test.dart and Flutter target-proof owner family | `flutter-admission` |
| `declaration-evidence` | `unused-declaration` | `TEST` | Real selected manifests through Inspection.check, including nested and zero-source projects | No declaration rows/violations exist independently of source edges | Unused forbidden raw names yield exact section/binding/path/project diagnostics while source/context/edge counts stay truthful | Include SDK/path/workspace values and disagreement with import/owner rules; edge counts or effective origin do not prove raw enumeration | Only imported names checked or fake source cell added; unused-name violation missing or public counts differ | `EXTEND_COVERAGE` | Inspection declaration-acquisition owner test family | `declaration-admission` |
| `document-evidence` | `manifest-document-failure` | `TEST` | Actual traced strict YAML reads and terminal check with independent valid binding/source | No selected-manifest failure boundary exists | Missing/unreadable/nonregular/nonmapping/syntax/duplicate failures give no trusted rows, exact unknown attribution and retained control in incomplete/2 | Actual bytes and read failures, including recheck observations; predecoded maps and single isolated bad fixture cannot prove failure/retention boundary | Partial duplicate YAML emits a violation from invented rows or failure erases control; row/diagnostic/completeness expectation fails | `EXTEND_COVERAGE` | Inspection declaration-acquisition and strict YAML owner families | `document-admission` |
| `section-evidence` | `independent-sections` | `TEST` | Real manifest with independent dependencies/dev rules and override controls | No dev declaration policy exists | Correct section pointers/decisions, absent/null empty, overrides never grant; one shared decode | Independently known raw membership; effective dependencies/source imports are rejected proxies | Dependencies decisions reused for dev or override grants permission; exact expected section violation missing | `EXTEND_COVERAGE` | Inspection declaration-section owner family | `section-admission` |
| `parse-isolation-evidence` | `section-entry-isolation` | `TEST` | Actual YAML with malformed section/entry and valid names/other section | No section/entry salvage result exists | Valid rows survive only successful whole decode; bad work unknown with retained other violation | Observe real parse/admission/check result, not prebuilt rows or total unknown count alone | Bad dependencies mapping suppresses valid dev denial, or invalid key suppresses valid peer; expected retained row/diagnostic fails | `EXTEND_COVERAGE` | Inspection declaration-section owner family | `parse-isolation-admission` |
| `preparation-evidence` | `preparation-independent-rows` | `TEST` | Existing adapter/Inspection seams with actual selected reads, preparation fault and independent compiler control | SDK failure currently precedes any declaration evidence | Completed declarations retained under failed SDK, check incomplete; manifest fault leaves listing history/control unaffected | Observe actual provider read/listing attempts and terminal results; a fabricated complete ProjectEvidence cannot prove acquisition ordering | Manifest error poisons discovery counter or SDK catch drops rows; control facts/history or retained violation fails | `EXTEND_COVERAGE` | Inspection/adapter admission and resource-fault owner family | `preparation-admission` |
| `sdk-cache-evidence` | `sdk-cache-input-isolation` | `TEST` | Actual Inspection cold/warm SDK preparation and raw supplier admission with a native declaration prefix, conflicting suppliers and an unaffected project control | DartRuntime.prepare caches the entire first provider, so its selected manifest is replayed as an input of unrelated later projects | SDK-owned observations alone replay; the unrelated project keeps its expected declaration finding while the real conflicting suppliers are withheld | Observe real prefix acquisition, warm reuse and final report; deduplicated public input counts or fabricated evidence cannot establish supplier isolation | Replaying the first manifest makes an unrelated warm project join a real conflict and lose its reliable violation; its missing expected finding rejects the claim | `EXTEND_COVERAGE` | Existing Inspection/runtime preparation and cross-project observation owner test family | `sdk-cache-admission` |
| `conflict-evidence` | `manifest-conflict-quarantine` | `TEST` | Existing ordered multi-project observations and real check conflict windows | No declaration decisions participate in inherited conflicts | Contradictory suppliers withhold all affected rows/facts; unaffected findings survive; stable distinct aliases pass | Actual raw observations and supplier attribution, including reversion; public deduplicated rows/final hash are insufficient | Intermediate contradiction heals at final hash or one supplier still evaluates; its forbidden retained decision kills claim | `EXTEND_COVERAGE` | test/inspection_test.dart cross-project conflict owner and declaration integration family | `conflict-admission` |
| `recheck-evidence` | `manifest-final-recheck` | `TEST` | Existing late-input-change/recheck seam observing original manifest/alias attempts | No explicit declaration acquisition feeds these paths | Changed/deleted/appeared/retargeted/failed recheck yields correct incomplete report and retained findings, each raw route attempted | Include read followed by parse/SDK failure; final baseline equality alone cannot prove all rows | Dedup drops alias or failed-parse route; actual attempt trace absent or incomplete/change result missing | `EXTEND_COVERAGE` | test/observations_test.dart and Inspection late-recheck owner family | `recheck-admission` |
| `cancellation-evidence` | `delivered-manifest-cancellation` | `TEST` | Existing cancellation source/fault seams and actual observable acquisition progression | No active manifest loop or skipped-binding attribution exists | Delivered signal stops later attempts, preserves completed rows, identifies skipped active bindings and returns incomplete/2 | Before/between/after bindings and selected sections, zero-source and compiler control; precompleted signal/private counter alone cannot prove delivered order; native process timing claimed only with a real run | Signal delivered after first read but later manifest still opens, or skip reported empty; actual attempted read/unknown attribution kills claim | `EXTEND_COVERAGE` | Inspection/adapter cancellation owner family, existing real process route as applicable | `cancellation-admission` |
| `transport-evidence` | `public-check-transport` | `TEST` | Captured CLI.run plus existing actual standalone/installed check process owners, extended as source/manifest behavior lands | CLI has no selected external/declaration diagnostic behavior | Actual JSON and exits show all four codes, rule/path/range/project, precedence, deterministic shape/order and clean streams | Runtime/CLI tests selected by contracts routes; schema validity alone cannot prove correct values or actual process delivery; record host and skipped routes | Schema-valid envelope has wrong pointer/status or source tests pass while process stdout is polluted; exact captured frame/exit/stream assertion fails | `EXTEND_COVERAGE` | test/cli_test.dart and existing check/process owner families | `transport-admission` |
| `inactive-evidence` | `inactive-preservation` | `TEST` | Matched real Plan/CLI/check results and attempted-read observations, extended when declarations land | Existing suite has no inactive opt-in equivalence/read control | Absent/empty/no-op blocks preserve decisions, classifications, query shapes and no extra manifest attempts | Account for different raw policy hashes and existing provenance reads; comparing only final input count or object schema is insufficient | Empty deny triggers an unnecessary missing manifest read; attempt trace or incomplete result differs from control | `EXTEND_COVERAGE` | Plan/Inspection/CLI compatibility owner families | `inactive-admission` |
| `quarantine-evidence` | `fixture-quarantine` | `TEST` | Existing owning Plan/Inspection/provenance tests executing equivalent accepted/rejected cases with independently varied ordinary package/module/path names | New rule controls cannot load today, so their varied-name decisions have no execution evidence | Actual decisions and failure boundaries remain equivalent across ordinary-name/path variations with independently known expectations | Execute the actual owners and compare verdicts/pointers/origins as applicable; source search, a copied fixture inventory or a blessed-only scenario cannot prove behavioral equivalence | A fixture-specific exception passes the blessed case but changes the ordinary variant; the actual expected verdict/origin/pointer mismatch kills the claim | `EXTEND_COVERAGE` | Existing Plan/Inspection/provenance owner varied-name control family | `quarantine-admission` |
| `quarantine-structure-evidence` | `fixture-boundary-structure` | `SOURCE_QUERY` | Bounded review of changed production recognition, privilege and decision/proof consumers | New feature recognition paths do not yet exist | Every production recognition/privilege input comes from its normative/config/proof owner, with no fixture catalogue or copied SDK allowlist | Read actual branches and dependencies; source existence or a passing fixture inventory is insufficient; runtime name equivalence is owned separately by quarantine-evidence | A fixture-name branch or copied SDK list creates product privilege while blessed tests pass; the actual unauthorized production branch/input rejects the structural claim | `NONE` | None | None |
| `normative-evidence` | `normative-agreement` | `MANUAL_INSPECTION` | Bounded semantic comparison of I-001–I-008 owner sections with delivered behavior and direct evidence per unit | Existing docs describe only local policy and source-driven evidence | Every changed statement agrees with its normative owner, actual module boundary and separately measured evidence; changed links resolve | Compare meaning and links, not wording tokens/equality or claims inferred from schema passes | Requirements say overrides grant or guide promises SDK-free completeness while tests pass; explicit owning-statement conflict rejects closure | `NONE` | None | None |
| `reference-evidence` | `finite-reference` | `STRUCTURED_DATA_CHECK` | Existing independent contract oracle/linked fixture validation, challenged with wrong decisions/pointers | Current finite edge comparator ignores nonlocal permissions | Independently derived exact-name cases accepted; wrong owner/deny/allow reason or original pointer rejected; coverage registered | No production helper for expected values; explicit bounded identity inputs and separate real origin evidence; wire spelling is not a proof key | Production predicate computes expected outcomes or comparator accepts wrong first pointer; independence review or wrong-output challenge fails | `EXTEND_COVERAGE` | contracts/json/entrypoint_oracle.dart, contracts/json/fixtures/, contracts/json/fixture-index.json and owning contract suites | `reference-admission` |
| `receipt-evidence` | `bundle-receipt` | `STRUCTURED_DATA_CHECK` | Existing independent verifyManifest enumeration/hash owner and final revision inspection | New normative/schema/fixture bytes are absent from current receipt | Final content inventory/hashes match and applicable artifact/design revision advances while dialect/JSON versions stay fixed | Byte proof only, after settled edits of each landable unit; a receipt refresh or schema pass is not semantic acceptance | Changed bundle bytes keep old hash/revision while behavior passes; exact inventory/hash or revision comparison fails | `NONE` | None | None |
| `index-work-evidence` | `indexed-matching-work` | `SOURCE_QUERY` | Bounded actual production construction/query/state review for Plan generation and direct consumers | No external exact indexes exist | One primary immutable index per rule role; each matching path uses exact lookup and no per-fact rule scan/rebuild | Inspect actual loops, retained state and data flow; wall-clock time or synthetic fast example cannot establish asymptotic matching | Correct verdict scans all R rules per edge; visible per-query traversal or duplicate synchronized state rejects claim | `NONE` | None | None |
| `proof-work-evidence` | `proof-transport-work` | `SOURCE_QUERY` | Actual provenance-to-resolved-target-to-direct-fact call/data flow | Name is currently discarded after the origin join | Transport uses the successful join value and adds no join/classifier read | Follow producers and consumers; output correctness/read-summary dedup cannot prove lack of repeated acquisition; runtime origin proof remains separate | Name is rejoined in Assessment and final facts look right; actual second classification/read path rejects claim | `NONE` | None | None |
| `manifest-work-evidence` | `single-binding-acquisition` | `TEST` | Real read/decode attempts for repeated edges, inactive rules and distinct bindings plus retained-state review | No explicit acquisition work unit exists | Attempts satisfy one active binding/one decode and no inactive reads; transient parse state released | Count actual attempts and inspect retention; public dedup input rows, timing or a cache flag cannot prove bounds; permit current provenance/recheck work | Per-edge parsing deduplicates report inputs or cache retains YAML; attempt count/state review rejects claim | `EXTEND_COVERAGE` | Inspection declaration-acquisition work-bound owner family | `manifest-work-admission` |
| `scope-evidence` | `bounded-feature` | `MANUAL_INSPECTION` | Changed production surfaces and existing preparation/execution tripwires | Existing nonlocal facts are ignored by policy; declaration selection absent | All added behavior fits D-009; preparation stays external and query/public scopes unchanged | Actual invocation/effect evidence supports execution claims; a feature label or documentation assertion is insufficient | Implementation runs pub get to make evidence available or synthesizes transitive edges; observed invocation/fact or reviewed production path rejects closure | `NONE` | None | None |

## Permanent Artifact Admissions

### `shape-admission`: Closed opt-in policy admission

Covers: `closed-policy-shape`
Impact: `EXTEND_COVERAGE`
Failure family: malformed or valid optional rule shape is admitted incorrectly
Failure mode or stable invariant: both dialects fail closed at original positions before acquisition
Verification owner: existing Plan/schema conformance
Current verification gap: no external block admission cases
Failing witness: valid new block is rejected today; new invalid shapes have no specific boundary proof
Durable and refactor-stable value: extend the existing input table cheaply; observable load/schema divergence can silently disable all controls and is not caught by current forest/path cases
Artifact target: test/plan_conformance_test.dart and Plan admission owner tests

### `binding-admission`: Explicit project/root binding

Covers: `explicit-binding`
Impact: `EXTEND_COVERAGE`
Failure family: a manifest is bound to the wrong project/root or normalized duplicate
Failure mode or stable invariant: lexical containment and unique normalized bindings before I/O
Verification owner: Plan admission
Current verification gap: no manifest binding validation surface
Failing witness: selected binding cannot currently load
Durable and refactor-stable value: a small admission table protects against checking the wrong package; source/compiler tests alone cannot establish no-I/O rejection
Artifact target: Plan admission owner tests

### `generation-admission`: Immutable original rule provenance

Covers: `immutable-generation`
Impact: `EXTEND_COVERAGE`
Failure family: published decisions/pointers change through mutation or duplicate replacement
Failure mode or stable invariant: one immutable generation retains first original pointers
Verification owner: returned Plan queries
Current verification gap: existing immutability coverage lacks new rule state
Failing witness: external rule decisions have no published immutable state
Durable and refactor-stable value: extend existing generation controls; cheap observable protection prevents decisions drifting after validation without freezing private collection types
Artifact target: test/plan_test.dart and Plan conformance owner

### `package-deny-admission`: Direct package prohibition

Covers: `package-deny`
Impact: `EXTEND_COVERAGE`
Failure family: a supported direct occurrence bypasses package deny
Failure mode or stable invariant: all admitted direct fact kinds share the exact Plan prohibition
Verification owner: Plan and Inspection direct dependencies
Current verification gap: named facts currently receive no policy verdict
Failing witness: a proved forbidden package use produces no violation
Durable and refactor-stable value: extend direct-reference cases instead of a second harness; missing exports/arms silently undermine the advertised boundary and local-edge tests cannot detect it
Artifact target: Plan/Inspection direct-dependency owner tests

### `allow-admission`: Closed permission algebra

Covers: `closed-module-allow`
Impact: `EXTEND_COVERAGE`
Failure family: closed allow and deny precedence disagree
Failure mode or stable invariant: omission open, empty closed, deny principal with exact pointer
Verification owner: Plan nonlocal decision with Inspection consumer controls
Current verification gap: no nonlocal allow algebra
Failing witness: allow cannot load or restrict named facts
Durable and refactor-stable value: a finite independent table is the cheapest direct policy boundary; allow/deny inversion grants forbidden access and existing local permission cases do not cover it
Artifact target: Plan nonlocal-decision owner tests with Inspection consumer controls

### `owner-admission`: Exclusive package ownership

Covers: `exclusive-package-owner`
Impact: `EXTEND_COVERAGE`
Failure family: owner restricts the wrong module or accidentally grants access
Failure mode or stable invariant: mismatch before deny before closed allow; owner never grants
Verification owner: Plan principal decision and Inspection consumer
Current verification gap: no package-owner predicate
Failing witness: foreign direct use cannot be restricted by owner
Durable and refactor-stable value: extend the finite principal-decision table; deny/allow tests cannot catch the independent owner-grant regression
Artifact target: Plan nonlocal-decision and Inspection consumer owner tests

### `package-proof-admission`: Physical package identity bypass

Covers: `physical-package-proof`
Impact: `EXTEND_COVERAGE`
Failure family: directive spelling replaces full installed-origin proof
Failure mode or stable invariant: physical aliases preserve proved names and local/unresolved distinctions
Verification owner: genuine prepared package origin integration
Current verification gap: existing physical alias cases prove origin but not package policy enforcement
Failing witness: external alias classification has no package-deny verdict
Durable and refactor-stable value: extend prepared origin controls with policy expectations; a finite rule table cannot detect compiler alias bypass, justifying existing fixture setup cost
Artifact target: test/dart_package_adversarial_test.dart and existing package-origin owner suites

### `repeat-admission`: Repeated semantic endpoint conflict

Covers: `semantic-repeat`
Impact: `EXTEND_COVERAGE`
Failure family: one public URI conceals incompatible semantic keys
Failure mode or stable invariant: incompatible endpoints withheld before decisions
Verification owner: terminal repeated-evidence admission
Current verification gap: existing reconciliation compares kind/identity only
Failing witness: different keys cannot currently be represented or distinguished
Durable and refactor-stable value: extend existing conflicting-endpoint controls cheaply; physical-origin tests do not cover contradictory independent suppliers
Artifact target: test/inspection_test.dart repeated-evidence owner

### `sdk-admission`: Ordinary SDK selected-library mapping

Covers: `ordinary-sdk-permission`
Impact: `EXTEND_COVERAGE`
Failure family: SDK suffix uses the wrong permission identity
Failure mode or stable invariant: successful pinned mapping supplies exact raw library prefix
Verification owner: ordinary SDK target-proof integration
Current verification gap: builtin origins have no policy key/verdict
Failing witness: SDK library deny cannot be enforced
Durable and refactor-stable value: a focused real compiler control protects the mapping seam; package-name and synthetic predicate cases cannot detect suffix bypass
Artifact target: Existing Dart target/Inspection integration owner tests

### `flutter-admission`: Flutter exact proof mappings

Covers: `flutter-sdk-permission`
Impact: `EXTEND_COVERAGE`
Failure family: SDK-package/embedder successful identities are lost or prefix-collapsed
Failure mode or stable invariant: package proof names and full embedder keys survive unchanged
Verification owner: prepared Flutter origin integration
Current verification gap: existing Flutter origin cases do not enforce external rules
Failing witness: Flutter package/library rules cannot produce the selected verdict
Durable and refactor-stable value: extend the existing expensive prepared fixture rather than add another installation harness; ordinary SDK tests cannot detect exact embedder-key or selected-package regressions
Artifact target: test/dart_flutter_test.dart and Flutter target-proof owner family

### `declaration-admission`: Source-independent declaration permission

Covers: `unused-declaration`
Impact: `EXTEND_COVERAGE`
Failure family: selected raw declarations are missed without source use
Failure mode or stable invariant: explicit manifest names are checked independently of source/context and import grants
Verification owner: Inspection declaration acquisition
Current verification gap: only direct source facts are evaluated
Failing witness: unused forbidden names yield no violation
Durable and refactor-stable value: small real-file checks catch false clean reports in source-empty/nested packages; existing source-edge tests cannot detect this independent outcome
Artifact target: Inspection declaration-acquisition owner test family

### `document-admission`: Strict manifest document failure

Covers: `manifest-document-failure`
Impact: `EXTEND_COVERAGE`
Failure family: a failed document supplies invented rows or erases another binding
Failure mode or stable invariant: no trusted rows from whole-document failure, independent findings survive
Verification owner: traced YAML acquisition into Inspection
Current verification gap: strict-reader tests alone do not cover declaration admission/retention
Failing witness: selected-document diagnostics/rows do not exist
Durable and refactor-stable value: extend actual byte/read faults with one independent control; the retention consequence warrants a narrow integration case beyond parser-unit proof
Artifact target: Inspection declaration-acquisition and strict YAML owner families

### `section-admission`: Independent declaration section rules

Covers: `independent-sections`
Impact: `EXTEND_COVERAGE`
Failure family: section membership or overrides grant the wrong name permission
Failure mode or stable invariant: each selected raw section has its own predicate, absent/null empty
Verification owner: Inspection declaration sections
Current verification gap: no dev section permission
Failing witness: dev-only forbidden declaration is not checked
Durable and refactor-stable value: extend the same real-manifest table; dependency-only coverage cannot detect cross-section policy reuse and no extra fixture installation is needed
Artifact target: Inspection declaration-section owner family

### `parse-isolation-admission`: Section and entry salvage boundary

Covers: `section-entry-isolation`
Impact: `EXTEND_COVERAGE`
Failure family: invalid section/entry suppresses independently reliable declarations
Failure mode or stable invariant: salvage only after valid document, independently per section/name
Verification owner: Inspection declaration sections
Current verification gap: no section-level partial evidence
Failing witness: malformed section has no declaration unknown/retention semantics
Durable and refactor-stable value: cheap actual YAML controls protect independent finding retention; whole-document failure tests cannot detect overbroad section quarantine
Artifact target: Inspection declaration-section owner family

### `preparation-admission`: Declaration retention across SDK failure

Covers: `preparation-independent-rows`
Impact: `EXTEND_COVERAGE`
Failure family: runtime/listing failure handling destroys independently acquired declaration evidence
Failure mode or stable invariant: pre-SDK rows survive and direct read faults never become compiler listing history
Verification owner: adapter admission and terminal Inspection
Current verification gap: existing SDK failure tests have no pre-SDK declaration evidence
Failing witness: SDK prepare happens before any such acquisition
Durable and refactor-stable value: reuse bounded runtime fault controls and one compiler control; false clean or lost violations justify this cross-owner case beyond parser proof
Artifact target: Inspection/adapter admission and resource-fault owner family

### `sdk-cache-admission`: SDK-owned preparation observation replay

Covers: `sdk-cache-input-isolation`
Impact: `EXTEND_COVERAGE`
Failure family: a shared SDK cache invents project suppliers for pre-existing declaration inputs
Failure mode or stable invariant: only observations emitted by cold SDK preparation enter its replay cache; the project provider retains the complete original prefix
Verification owner: actual Inspection SDK preparation and raw supplier admission
Current verification gap: prior providers had no declaration prefix, so warm replay tests do not detect unrelated manifest reattribution
Failing witness: cold prepare snapshots the entire provider and a warm unrelated project falsely joins another manifest conflict, losing its expected finding
Durable and refactor-stable value: extend the existing preparation/conflict owner with a real unrelated control; ordinary SDK success, cache size and final deduplicated input counts cannot detect invented supplier attribution
Artifact target: Existing Inspection/runtime preparation and cross-project observation owner test family

### `conflict-admission`: Multi-supplier manifest quarantine

Covers: `manifest-conflict-quarantine`
Impact: `EXTEND_COVERAGE`
Failure family: conflicting inherited inputs still authorize declaration decisions
Failure mode or stable invariant: quarantine every affected supplier before evaluation, preserve unaffected work
Verification owner: raw ledger to Assessment conflict gate
Current verification gap: existing source conflicts have no declaration rows
Failing witness: no manifest decisions can participate in conflict admission
Durable and refactor-stable value: extend controlled multi-project windows; final recheck and single-file tests miss intermediate contradictions and supplier-wide quarantine
Artifact target: test/inspection_test.dart cross-project conflict owner and declaration integration family

### `recheck-admission`: Original manifest route revalidation

Covers: `manifest-final-recheck`
Impact: `EXTEND_COVERAGE`
Failure family: an original manifest/alias observation is omitted from terminal recheck
Failure mode or stable invariant: every acquired route survives parse/preparation failure and is independently rechecked
Verification owner: ObservedInputs and terminal Inspection
Current verification gap: no explicit manifest acquisition feeds these failure routes
Failing witness: declaration-specific late changes have no known finding to retain
Durable and refactor-stable value: reuse late-change controls; conflict-before-assessment tests do not catch late omission, alias dedup or failed-parse handoff
Artifact target: test/observations_test.dart and Inspection late-recheck owner family

### `cancellation-admission`: Delivered manifest cancellation order

Covers: `delivered-manifest-cancellation`
Impact: `EXTEND_COVERAGE`
Failure family: delivered cancellation issues later work or falsely reports skipped active bindings as empty
Failure mode or stable invariant: stop after observation, retain completed evidence, attribute skipped work unknown
Verification owner: invocation cancellation through adapter admission
Current verification gap: no manifest acquisition progression or skipped-binding attribution
Failing witness: no active manifest loop can observe delivered cancellation
Durable and refactor-stable value: bounded deterministic progression plus actual existing process routes protect an otherwise timing-sensitive false-clean risk; precompleted cancellation cases are insufficient
Artifact target: Inspection/adapter cancellation owner family, existing real process route as applicable

### `transport-admission`: Public diagnostic and process projection

Covers: `public-check-transport`
Impact: `EXTEND_COVERAGE`
Failure family: correct internal decisions become wrong public diagnostics/status/streams
Failure mode or stable invariant: existing envelope carries exact new attribution with incomplete precedence and truthful counts
Verification owner: CLI captured streams and existing standalone/installed check processes
Current verification gap: no public new-feature diagnostic cases
Failing witness: package/declaration diagnostics cannot be emitted today
Durable and refactor-stable value: extend captured frames and nearest existing process probe; internal tests and schema validation cannot catch stream pollution or exit/projection mistakes, without another process harness
Artifact target: test/cli_test.dart and existing check/process owner families

### `inactive-admission`: No-rule and no-op preservation

Covers: `inactive-preservation`
Impact: `EXTEND_COVERAGE`
Failure family: optional/inactive controls cause effects or change existing answers
Failure mode or stable invariant: no extra acquisition or permission/classification/query changes
Verification owner: Plan/Inspection/CLI compatibility
Current verification gap: existing no-rule cases cannot compare inactive new blocks
Failing witness: inactive block cannot currently load
Durable and refactor-stable value: matched input/read controls are cheap and detect opt-in compatibility regressions; active-rule tests cannot show absence of unnecessary manifest reads
Artifact target: Plan/Inspection/CLI compatibility owner families

### `quarantine-admission`: Ordinary-name recognition equivalence

Covers: `fixture-quarantine`
Impact: `EXTEND_COVERAGE`
Failure family: fixture identities accidentally grant recognition or policy privilege
Failure mode or stable invariant: equivalent ordinary names and paths produce equivalent source-owned decisions and rejections
Verification owner: existing Plan/Inspection/provenance behavioral owners
Current verification gap: current origin cases do not execute new-feature rule behavior under independently varied identities
Failing witness: the new block is rejected today, so equivalent new-rule variants cannot produce their required decisions
Durable and refactor-stable value: extend a small number of existing accepted/rejected owner scenarios with ordinary-name controls mandated by A-010; reuse prepared fixtures where necessary rather than add a harness. Source review alone cannot detect runtime name privilege, while duplicating every scenario adds no distinct protection
Artifact target: Existing Plan/Inspection/provenance owner varied-name control family

### `reference-admission`: Independent bounded finite expectations

Covers: `finite-reference`
Impact: `EXTEND_COVERAGE`
Failure family: finite verification accepts wrong principal decisions or copies production truth
Failure mode or stable invariant: independent name algebra and original pointers, without compiler identity claims
Verification owner: existing linked contract oracle/fixture validation
Current verification gap: comparator handles local boundary decisions only
Failing witness: new external/declaration expected results have no finite comparator
Durable and refactor-stable value: extend the current bounded oracle with wrong-output challenges mandated by I-009/A-012; no extra general analyzer or parallel runtime authority is justified
Artifact target: contracts/json/entrypoint_oracle.dart, contracts/json/fixtures/, contracts/json/fixture-index.json and owning contract suites

### `manifest-work-admission`: Bound declaration acquisition to active bindings

Covers: `single-binding-acquisition`
Impact: `EXTEND_COVERAGE`
Failure family: repeated edges/rules cause repeated manifest work or inactive acquisition
Failure mode or stable invariant: one read/decode per active normalized binding with no retained parse cache
Verification owner: actual project-resource acquisition attempts
Current verification gap: no selected acquisition operation exists to bound
Failing witness: declaration work/read trace does not exist
Durable and refactor-stable value: one small attempt-count scenario is cheaper and more faithful than timing/benchmarks, protecting explicit A-014 work limits that ordinary output tests cannot detect
Artifact target: Inspection declaration-acquisition work-bound owner family

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Changed-owner source checks | Final Dart production and owning tests; repository root with prepared locked dependencies and explicit PUB_CACHE | `dart --suppress-analytics analyze`; `dcm analyze . --no-analytics`; `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart`; focused changed-owner tests selected from Matrix owners; `dart --suppress-analytics test` | Analyzer/rules clean; complete repository metrics scan exits 0 with no violations; focused and full suites pass. No weakened thresholds, broad suppressions or skipped required evidence |
| Aggregate contract closure | Final bundle, independent reference, registered fixtures and existing unchanged parity consumers; repository root | `dart --suppress-analytics run contracts/run_tests.dart` | Receipt and recursively discovered contract checks pass; receipt row additionally owns final revision inspection; existing path derivative/export-version parity remain intact |
| Cross-route acceptance | Actual compiler, filesystem, cancellation and process owners selected by the Dart/filesystem/runtime guides and contracts routes | Existing owning real Dart/Git/Flutter suites with preparation completed separately; existing check smoke commands `dart --suppress-analytics run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and `dart --suppress-analytics run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"` on actual SDK-installed EXE. Apply owning automated package/installed/lifecycle route from acceptance and CI, without claiming a new installation mechanism | Record actual host/candidate, fixture readiness, executed cases, exits/streams and skips. Real prepared proof and delivered signals are observed; missing required route/fixture is a gap. No inferred native inner-phase timing, unexecuted platform or remote acquisition claim |
| Unit closure | Each independently landable vertical result | Fixed-base review of its producer/consumer closure, direct falsifying Matrix evidence, corresponding normative/schema/reference updates and final bundle receipt; units 8–10 specifically own cross-project/temporal proof | Each state compiles, fails closed for unsupported rule forms and preserves safety from first activation; no deferred correctness/docs/verification tail or dead scaffolding. Existing sufficient mechanics receive direct evidence without artificial code |
| Finding disposition | Design H-001–H-003, changed-owner consumers, required acceptance and review findings | Review final diff against a fixed base with repository standards and acceptance separately; resolve required findings at owner, or report exact blocker; durable unrelated findings follow verification rules | No unresolved required finding or unsupported contract-only strengthening; architecture re-entry for invalidated locks; follow-ups do not waive required checks |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active contract/design, current normative owners, changed links and planning placement | `python3 .agents/scripts/verify_artifacts.py --root .`; applicable contract lint/fresh review; bounded changed-link and authority inspection; follow docs/planning/README.md after implementation/acceptance/integration | Directory-based registration remains singular, links resolve and no new registry/ADR authority appears; do not close feature before required acceptance and integration; archive each artifact only when its own lifecycle is complete |
