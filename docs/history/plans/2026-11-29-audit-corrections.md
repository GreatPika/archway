# Change Contract

## Goal

Archway selects the exact policy-defined Dart corpus without false clean results, diagnoses invalid parents in original declaration order, accepts a simpler tag-free YAML syntax, and computes declared dependency components without graph-depth call-stack growth. SDK execution compatibility follows the package manifest, analysis is bounded by the selected SDK and bundled analyzer's actual language capability, and CI exercises the package minimum and current stable through standard Dart setup. Test process readiness, cancellation and inherited-pipe fixtures have bounded, observable lifetimes and preserve their independent failure-detection guarantees.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | none | none |
| Research | none | none |
| PLAN | none | none |
| Other | `user-request` | user request |
| Other | `audit` | /Users/blackpika/.codex/attachments/155829ed-1b29-472b-928b-6b39db0c3103/Pasted text.txt |
| Other | `repository-rules` | AGENTS.md |
| Other | `solution-workflow` | .agents/skills/develop-solution/SKILL.md |
| Other | `contract-workflow` | .agents/skills/change-contract/SKILL.md |
| Other | `verification-rules` | .agents/rules/verification.md |
| Other | `test-value` | .agents/skills/layered-code-review/references/test-marginal-value-gate.md |
| Other | `requirements` | docs/spec/requirements.md |
| Other | `architecture` | docs/spec/architecture.md |
| Other | `acceptance` | docs/spec/acceptance.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `follow-ups` | docs/planning/FOLLOW_UPS.md |
| Other | `contract-routing` | contracts/README.md |
| Other | `machine-contract` | contracts/json/decision.md |
| Other | `path-compatibility` | contracts/compatibility/decisions.md |
| Other | `delivery` | contracts/compatibility/delivery.md |
| Other | `provenance-contract` | contracts/compatibility/package-provenance.md |
| Other | `adversarial-scenarios` | contracts/compatibility/adversarial-cases.json |
| Other | `policy-shape` | contracts/json/policy.schema.json |
| Other | `policy-reference` | contracts/json/entrypoint_oracle.dart |
| Other | `bundle-receipt` | contracts/manifest.json |
| Other | `bundle-runner` | contracts/run_tests.dart |
| Other | `plan` | lib/src/plan/plan.dart |
| Other | `lexical-paths` | lib/src/plan/repository_path.dart |
| Other | `policy-loading` | lib/src/plan/policy_loader.dart |
| Other | `policy-syntax` | lib/src/plan/policy_yaml.dart |
| Other | `forest-admission` | lib/src/plan/policy_forest.dart |
| Other | `policy-shapes` | lib/src/plan/policy_schema.dart |
| Other | `corpus` | lib/src/inspection/corpus.dart |
| Other | `inspection` | lib/src/inspection/inspection.dart |
| Other | `observations` | lib/src/inspection/observations.dart |
| Other | `sdk-compatibility` | lib/src/inspection/dart_compatibility.dart |
| Other | `sdk-preparation` | lib/src/inspection/dart_runtime.dart |
| Other | `contexts` | lib/src/inspection/dart_context.dart |
| Other | `adapter` | lib/src/inspection/dart_adapter.dart |
| Other | `package-manifest` | pubspec.yaml |
| Other | `dependency-lock` | pubspec.lock |
| Other | `analyzer-language-capability` | /Users/blackpika/.pub-cache/hosted/pub.dev/analyzer-14.7.0/lib/src/dart/analysis/experiments.dart |
| Other | `analyzer-capability-data` | /Users/blackpika/.pub-cache/hosted/pub.dev/analyzer-14.7.0/lib/src/dart/analysis/experiments.g.dart |
| Other | `quickstart` | README.md |
| Other | `changes` | CHANGELOG.md |
| Other | `dart-guide` | docs/implementation/dart-check.md |
| Other | `filesystem-guide` | docs/implementation/filesystem-io.md |
| Other | `runtime-guide` | docs/implementation/runtime-failures.md |
| Other | `installation-guide` | docs/implementation/installation-layout.md |
| Other | `ci-guide` | tool/ci/README.md |
| Other | `ci-workflow` | .github/workflows/dart-package.yml |
| Other | `ci-downloader` | tool/ci/setup_dart.ps1 |
| Other | `fixture-pins` | tool/ci/fixture_pins.dart |
| Other | `capture-helper` | test/support/process_support.dart |
| Other | `signal-driver` | test/support/policy_loading_signal_driver.dart |
| Other | `signal-cases` | test/policy_loading_cancellation_test.dart |
| Other | `metrics-fixture` | test/tool/dcm_metrics/check_metrics_test.dart |
| Other | `metrics-runner` | tool/dcm_metrics/check_metrics.dart |
| Other | `inspection-cases` | test/inspection_test.dart |
| Other | `mutation-cases` | test/input_mutations_test.dart |
| Other | `plan-cases` | test/plan_test.dart |
| Other | `admission-order-cases` | test/plan_loader_order_test.dart |
| Other | `syntax-cases` | test/plan_conformance_test.dart |
| Other | `runtime-cases` | test/runtime_failure_test.dart |
| Other | `dart-cases` | test/dart_inspection_test.dart |
| Other | `process-capture-cases` | test/process_capture_test.dart |
| Other | `module-cases` | test/module_structure_test.dart |
| Other | `release-cases` | test/release_consistency_test.dart |
| Other | `installed-route` | tool/installed_package_smoke.dart |
| Other | `installation-lifecycle` | tool/installation_lifecycle.dart |

## Classification

Profile: `BUG_FIX`
Obligations: `PUBLIC_API_CHANGE`, `SEAM_MIGRATION`, `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `lexical-corpus` | Inspection silently drops selected files or includes outside-scope files | audit 2; machine-contract corpus; path-compatibility 4 | Unit 1 | `corpus-selection-evidence` |
| `physical-corpus` | A lexical repair follows excluded aliases or loses inventory and absence evidence | filesystem-guide; path-compatibility 5 | Unit 1 | `corpus-identity-evidence` |
| `original-parent-error` | ID sorting changes the first invalid parent selected by the independent reference | audit 3.4; policy-reference; forest-admission | Unit 2 | `parent-order-evidence` |
| `tag-free-policy` | Explicit tags survive the selected syntax simplification or ordinary strings are rejected | user-request delegated simplification without existing users; audit 4.1 | Unit 3; Compatibility | `yaml-admission-evidence` |
| `syntax-authority` | Current normative grammar or migration guidance still promises tag support | repository-rules documentation alignment; machine-contract | Unit 3 | `syntax-authority-evidence` |
| `declared-components` | Iterative traversal changes cycle components, warning order or original pointers | machine-contract declared-cycle warnings; policy-loading | Unit 4 | `cycle-result-evidence` |
| `graph-work` | Graph depth still consumes the language call stack or work moves into repeated graph scans | audit 4.2; repository-rules smallest owner repair | Unit 4; Work Budget And Cost Displacement | `cycle-work-evidence` |
| `readiness-diagnostics` | An early child exit is hidden by marker timeout and captured output disappears | audit 7.2; capture-helper | Unit 5 | `readiness-exit-evidence` |
| `readiness-retirement` | A pending readiness probe escapes its deadline or causes a late action/error | capture-helper direct-child lifetime; runtime-guide | Unit 5 | `readiness-terminal-evidence` |
| `ordinary-capture` | Readiness support changes ordinary process exit/EOF or cleanup semantics | capture-helper and its no-readiness consumers | Unit 5 | `ordinary-capture-evidence` |
| `driver-reuse` | Repeated source compilation remains in each signal scenario or weaker timing replaces cancellation proof | signal-cases six source launches; runtime-guide | Unit 6 | `signal-driver-evidence` |
| `driver-lifetime` | A compiled artifact is stale, persistent, shared across SDKs or removed while a child uses it | signal-driver; repository-rules singular state | Unit 6; Work Budget And Cost Displacement | `driver-lifetime-evidence` |
| `held-pipe-cleanup` | Fixture deletion races a live pipe-holding process or the timeout oracle is weakened | audit 7.1; metrics-fixture | Unit 7 | `holder-lifecycle-evidence` |
| `unknown-holder-cleanup` | Missing receipt or failed exit confirmation is misreported as safe cleanup | metrics-fixture spawn/teardown boundary; acceptance direct-child limits | Unit 7 | `holder-failure-evidence` |
| `sdk-capability` | A compatible SDK is rejected solely because its exact patch is absent from a list | user-request normal SDK support; package-manifest; sdk-preparation | Unit 8 | `sdk-admission-evidence` |
| `language-capability` | Removing the whitelist makes an unknown analyzer language look supported | analyzer-language-capability; contexts; adapter | Unit 8 | `language-bound-evidence` |
| `sdk-authority` | Docs or direct consumers retain a competing exact-version support registry | repository-rules; requirements; path-compatibility | Unit 8 | `sdk-authority-evidence` |
| `standard-sdk-setup` | CI remains restricted to two exact releases or loses minimum/current-stable coverage | user-request normal ecosystem setup; ci-workflow | Unit 9 | `ci-route-evidence` |
| `retired-sdk-downloader` | An obsolete custom downloader remains a selectable preparation authority | ci-downloader sole workflow consumer | Unit 9 | `ci-retirement-evidence` |
| `bounded-scope` | Audit suggestions become unrequested product restrictions, caches, graph semantics or release actions | audit distinguishes recommendations from defects; user-request on limits | Out of Scope; Verification Gate scope integrity | `ci-retirement-evidence` |
| `evidence-before-closure` | Finite examples, skipped fixtures or local runs substitute for required integration/platform evidence | acceptance; verification-rules; planning-lifecycle | Verification Gate implementation acceptance and lifecycle closure | `ci-route-evidence` |

## Repository Evidence

- `lib/src/plan/repository_path.dart:23` / normalization and matching: trailing directory intent is retained and matching distinguishes equality from prefix membership -> reuse this matcher, not corpus-local equality/prefix rules.
- `lib/src/plan/plan.dart:49` / ownership query: exclude and scope precede owner lookup -> use the actual query for regular-file selection; directory exclusion needs only the shared matcher over the immutable exclude values, avoiding unnecessary owner scans.
- `lib/src/inspection/corpus.dart:25` / traversal: exact ownership exclusion and a fabricated trailing-slash exclusion are applied before physical kind; the file branch does not verify lexical selection -> repair file selection and directory pruning together.
- `lib/src/inspection/corpus.dart:94` / scope admission: a trailing slash is removed before visiting and prefixes record inventories/absence -> physical type must not redefine lexical membership, and safety observations must survive the repair.
- `test/inspection_test.dart:112` / existing alias and exact-scope cases: excluded directory aliases, exact operands and mixed exact/prefix scope already have an owner -> extend that family rather than create another corpus harness.
- `lib/src/plan/policy_loader.dart:271` / parent selection against contracts/json/entrypoint_oracle.dart:170: production sorts nodes before validating their parents while the reference walks original declarations -> validate before publication sorting and state the selected order explicitly in current normative text.
- `lib/src/plan/policy_yaml.dart:19` / grammar: scanner rewriting precedes parser events and value loading; replacements repeatedly reconstruct the source -> rejecting explicit tag syntax permits removal of this compatibility machinery without replacing YAML.
- `test/plan_conformance_test.dart:398` / current tag cases: accepted core tags, directives, typed floats and tag-looking string content have distinct existing expectations -> change tag acceptance deliberately while retaining ordinary scalar typing and literal content.
- `lib/src/plan/policy_loader.dart:488` / cycle warnings: recursive Tarjan state lives for one load and sorts emitted components -> replace the depth-dependent call stack without a reverse graph, persistent cache or new warning policy.
- `test/support/process_support.dart:41` / readiness: the callback completes before the process timeout starts; exceptions leave captured bytes unavailable to the caller -> the shared capture owner must arbitrate startup and preserve failure evidence.
- `test/policy_loading_cancellation_test.dart:54` / recurring preparation: six scenarios launch the same source driver separately -> a suite-local kernel artifact can remove repeated compilation without changing the fault boundary or signal oracle.
- `test/tool/dcm_metrics/check_metrics_test.dart:162` / held pipes: the one-second runner/four-second outer oracle precedes a five-second inherited-stdio holder; teardown deletes the fixture without owning that holder's completion -> retain the oracle and close fixture cleanup separately.
- `lib/src/inspection/dart_runtime.dart:108` / SDK gate: only an exact two-value set admits the selected SDK before executable/metadata and library checks -> remove the version list, preserve identity and resource checks, and derive language compatibility from its actual owner.
- `lib/src/inspection/dart_compatibility.dart:3` / language admission consumed at dart_context.dart:134 and dart_adapter.dart:137: package and effective file checks share one predicate but currently trust only the selected SDK's minor version -> add the bundled analyzer capability to that shared predicate and SDK admission.
- `pubspec.yaml:6` / execution constraints versus the declared analyzer dependency capability source: the package owns execution compatibility and the analyzer exposes its own current language capability -> neither CI samples nor a copied numeric language ceiling is a product authority.
- `.github/workflows/dart-package.yml:21` / SDK preparation through tool/ci/setup_dart.ps1:4: the workflow and sole-consumer downloader enumerate the same two exact SDKs; the downloader also supplies cache/root environment -> replace that route completely, retaining environment and platform evidence rather than adding another installer.
- `tool/ci/fixture_pins.dart:2` / fixture identity documented at tool/ci/README.md:19: pinned Flutter preparation is separately identified from standalone SDK support -> keep genuine fixture versions as evidence data, not a runtime compatibility whitelist.

## Boundaries

Owner: Plan owns lexical policy meaning, YAML admission, original-order validation and declared-component diagnostics. Inspection owns physical corpus selection, observations/revalidation and SDK/analyzer integration. The shared test capture helper owns its direct child and readiness lifetime; individual suites own their temporary kernel and holder resources. The package manifest owns CLI execution compatibility, the bundled analyzer owns its language capability, and CI owns concrete evidence samples and preparation.

In Scope: Repair the three scope/exclude counterexamples; preserve physical safety and completeness; select invalid parents in source order; replace explicit-tag support with tag-free YAML for both dialects; replace recursive declared-graph traversal; repair shared readiness failure/retirement behavior; reuse one temporary signal driver; finish the inherited-pipe fixture lifetime; remove exact SDK admission lists and the custom CI downloader; align all affected current authorities and derived receipts in the owning slices.

Out of Scope: No numeric policy byte-size, syntax-depth, entity-count or hierarchy-depth limit; no claim of bounded total YAML parsing or instantaneous synchronous cancellation. No YAML replacement, custom parser, new dependency upgrade, inherited permissions, global/transitive layer semantics, self-architecture policy, optional policy-quality warnings, metadata profiling/cache, Inspection decomposition, process-tree manager, FFI, new production fault seam, persistent driver cache or extra public interface. Dogfooding and metadata measurement are independent audit suggestions; existing module-structure coverage remains. This contract neither changes a published tag nor selects/publishes the next release number; a later release must use a new version and its own authorization. Historical artifacts remain historical. No blanket claim that future SDK languages or unexecuted platforms work.

Source of Truth: Keep one lexical matcher in repository_path.dart. Regular-file inclusion consumes Plan ownership; directory pruning consumes that matcher's directory-form exclusion semantics and never uses ownership or outside_scope to discard descendants. Grammar remains in the Plan YAML owner, without a copied tag allowlist or source-rewriting route. JSON Schema describes parsed structure; production shape checks enforce the loader boundary; the independent oracle remains an independent semantic reference, never a production delegate. Do not copy their inventories into new tests. Package execution constraints come from pubspec; analyzer capability comes from the installed locked dependency, without a copied maximum-version literal. CI versions are finite evidence controls with their own preparation lifetime, not another list of permitted user SDKs. The minimum sample must track the package minimum; updates review this relation against the manifest, rather than introduce a parallel product-support registry. Keep exact SDK versions in identities, genuine fixture data and historical observations.

Compatibility: Preserve CLI grammar, JSON2 shapes, policy1/policy2 data shapes, raw-byte hashing, ownership/public/allows/layer rules, context identity fields, report precedence and ordinary installation. Explicit YAML tags, including the nonspecific `!`, core/custom/verbatim tags and TAG directives, become POLICY_PARSE_ERROR with invalid_policy/2 for both policy dialects. Ordinary quoted/block strings containing tag-looking text remain strings. This is an intentional incompatible syntax simplification in unreleased sources, not a claim of backward compatibility. Manual conversion removes directives, writes ordinary collections/numbers and quotes values whose intended type is string; no automatic stripping/coercion is performed. Update current compatibility and Unreleased guidance, explicitly distinguishing it from the immutable published release. Parent first-error selection becomes original nodes order followed by original subsystems order, with references before cycles and unchanged original pointers/codes. SDK patch admission broadens; unsupported SDK-language capability fails through existing SDK preparation/incomplete behavior, package configuration failures retain their existing failure path, and per-file language failures retain UNSUPPORTED_ANALYSIS_CONFIGURATION. Do not invent diagnostic fields or codes. The internal test readiness callback migration has one callback consumer; ordinary capture callers keep their behavior.

Order Constraints: Add the nearest falsifying owner evidence before making each behavior authoritative. Keep file selection/pruning and their safety observations in one repair; parent admission and normative ordering in one repair; syntax rejection, removal of compatibility rewriting, migration text and receipt in one repair. Migrate the readiness consumer with its helper. Prepare a compiled driver before invoking it and finish its users before deletion. Signal holder release only after the measured timeout result; confirm exit before fixture deletion. Broaden SDK admission and align its authorities before enabling the moving stable CI route. Replace the downloader's only consumer and retire the script in the same slice. Close implementation and archive only after required evidence and integration.

Temporal Surface Closure: Preserve policy acquisition/cancellation hashing and post-Plan evidence retention. Corpus inventories and absence probes still join independent final recheck. Readiness has one owner: before ready-action, an already-published child exit or expired startup deadline wins; the operation clock starts before the synchronous action. Every terminal startup path stops polling/timers and clears actions; already-issued probes are observed for both success/error and cannot trigger later work. Cleanup never waits indefinitely for a predicate. Ordinary child completion still requires exit plus both EOF. Compiler and scenario children end before suite artifact removal. Holder release can precede holder entry; receipt and actual exit remain required for confirmed cleanup. A late receipt after terminal failure cannot start another waiter or deletion.

All-Or-Nothing Failure Boundary: Invalid syntax/forest yields no Plan, adapter or export write, retaining the accepted raw-byte hash. A corpus gap never becomes an empty clean success. Startup failure reports the original failure, captured streams and known actual exit; no successful response is fabricated. Fixture deletion requires confirmed holder completion; invalid/missing receipt, permission/query failure or expired cleanup keeps the fixture and reports its path. A finite safety lifetime and release request are not termination evidence. SDK capability/read failures remain incomplete and preserve independently reliable evidence; they cannot trigger fallback downloads or project execution. A failed compiler/setup stage cannot use a stale kernel or silently skip scenarios.

Negative Proof And Fixture Quarantine: Keep malformed YAML, unsupported language/configuration inputs, alias fixtures and controlled process faults isolated from product configuration. No fixture creates a production allowlist, SDK identity or certainty flag. Preserve unsupported tags, anchors/aliases/merge keys, duplicate/non-string keys, extra documents, non-finite values, unsupported overrides/experiments/plugins and metadata/executable disagreement as explicit rejections at their existing boundaries. Do not weaken signal/EOF assertions, skip Windows cleanup, remove the inherited-pipe case, or count absent Flutter fixtures as passes.

Bounded Recognition Scope: Use pinned YAML semantic events and their source spans only to distinguish explicit tag syntax from implicit string tagging; no arbitrary YAML regex/scanner or rewritten source. Ordinary strings/comments are acceptance controls. The schema continues to validate parsed data rather than text grammar. SDK language admission compares structured version values to the selected SDK and the analyzer-owned capability, not a heuristic over version output. Process receipts are one fixture's validated positive PID, not arbitrary process discovery. Unknown receipt/query results stop cleanup claims.

Work Budget And Cost Displacement: Construction/loading retains scoped-root corpus traversal, current observations and Plan lifetime. Directory exclusion scans only exclude patterns through the shared matcher, without unnecessary node/owns scans; regular-file classification reuses the existing Plan query cost. SCC traversal performs O(V+E) graph work plus existing component sorts and O(V) transient state, with explicit frames replacing call-stack depth; no repeated whole-graph scans, reverse graph or all-pairs state. Syntax loading removes the tag scanner/rewrite pass and repeated string replacements, without claiming bounds inside yaml's parser or value loader. Mutation/replay adds no mutable Plan or production cache; revalidation retains its independent observations. Publication/query preserves existing immutable model and query behavior, with no cost moved into catalogue/permission calls. Test preparation compiles the signal driver once per suite with that suite's SDK; each scenario loads the same immutable temporary artifact rather than recompiling its source closure. Cleanup retires waiters/children before deleting resources; cooperative holder release avoids waiting its full safety lifetime. Installation uses standard SDK setup without a second manual archive registry. These are owner-level work/lifetime constraints, not elapsed-time benchmark targets or new user policy limits.

## Execution Units

### [x] Unit 1: Make the physical corpus follow lexical file selection

Owner: Inspection corpus, consuming Plan lexical semantics.
Boundary: Scope-root admission, directory pruning, regular-file selection and observation collection.
Verification Profile: `BUG_FIX`
Change: Apply exclusion to the physical kind that it describes. Select regular files through Plan ownership; prune directories through the existing shared matcher over directory-form exclusion paths. Preserve scoped-root traversal and physical safety, including absent-prefix evidence and unsupported exact-file warnings.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `corpus-selection` | A physical lib/main.dart with scope lib/ and exclude lib, or exclude lib/main.dart/; and a directory-form scope naming that physical file | Inspection enumerates the policy corpus | The first two files remain selected and unowned; the directory-form scope does not select the regular file; owner and allows path ownership agree with check coverage | No false clean zero-file result for selected unowned source; explicit and overlapping scope entries remain deduplicated; no stat in policy queries |
| `corpus-physical-evidence` | Included or excluded aliases, a missing directory scope, unsupported explicit files and changed inventories | Inspection admits scope and rechecks acquired inputs | Included unsafe prefixes remain incomplete; excluded link forms are skipped without target following; missing scopes retain absence evidence; traversed inventories and selected sources are rechecked | Exact exclusion of a directory name does not suppress its allowed descendants; prune only excluded subtrees, never outside_scope directories; unsupported warnings require lexical file selection |

Depends On: None

### [x] Unit 2: Diagnose parents before sorting the published model

Owner: Plan semantic admission and its normative ordering.
Boundary: Parent references, forest validation and immutable model publication.
Verification Profile: `BUG_FIX`
Change: Validate parent references in original module order followed by original subsystem order before ID sorting. State this first-error order in the owning machine contract, retain the independent reference, and refresh the derived receipt with the normative amendment.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `parent-source-order` | Several invalid parents in reverse ID order, including unknown and module-kind parents | Plan loads the policy | The earliest invalid reference in original nodes order, then subsystems order, wins with the existing code and original parent pointer, agreeing with the independent oracle | References precede cycles; cycle minimum-index and local layer order remain; no Plan on invalid input; valid catalogues remain ID-sorted; hash and other established admission precedence survive |

Depends On: None

### [x] Unit 3: Replace tag compatibility machinery with tag-free YAML

Owner: Plan YAML admission and current parser compatibility guidance.
Boundary: Text grammar before parsed policy shape validation.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Reject every explicit tag and TAG directive using existing semantic parser events, distinguishing implicit quoted/block string tagging through event source spans. Remove tag scanning, tag-handle rewriting and explicit-float spelling compatibility. Replace the affected conformance expectations and amend current grammar, migration guidance and derived receipt atomically.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `tag-free-admission` | Policy1/policy2 documents with explicit nonspecific/core/custom/verbatim tags or TAG directives, and ordinary tag-looking string/comment controls | Plan parses the original bytes | All explicit-tag forms fail with POLICY_PARSE_ERROR/invalid_policy and no Plan; ordinary maps/lists, quoted/block strings, comments and YAML1.2 directives retain behavior and scalar types | Loaded invalid bytes retain their raw hash; no source rewrite, new coercion or tag scanner; existing non-tag parser restrictions remain; invalid input cannot cause adapter/export effects |
| `parser-authority-aligned` | Current authorities promise tag support or unchanged valid policy semantics | Current parser guidance is amended | Owning grammar and Unreleased guidance state the syntax break and type-preserving manual replacements for both dialects | Parsed schema versions and public JSON2 do not change; published release is not redefined; the existing release-consistency check still compares the package version with the latest released heading while permitting leading Unreleased guidance and retaining history/unique-heading checks; independent parsed-data references are not replaced by production calls |

Depends On: None

### [x] Unit 4: Remove graph-depth recursion from declared cycle diagnostics

Owner: Plan declared dependency components.
Boundary: One policy load's warning computation before publication.
Verification Profile: `REFACTOR`
Change: Replace the recursive Tarjan visit with transient explicit traversal frames while retaining the existing component state and deterministic emitted diagnostics.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `cycle-warnings-preserved` | Acyclic chains, disjoint cycles, cross edges and multi-node components | Plan computes declared-cycle warnings | Component membership, warning order, sorted member text and original policy pointers match the existing independent expectations | Raw allows remains the warning graph; no new layer-conflict warning or policy rejection |
| `cycle-work-bounded` | A long valid flat dependency chain or component | Plan traverses the declared graph | Graph depth uses explicit O(V) transient frames rather than language recursion, with O(V+E) traversal plus existing component sorts | No graph-size limit, reverse adjacency, persistent graph/cache, repeated full-graph scans or work moved into queries |

Depends On: None

### [x] Unit 5: Make readiness part of the shared captured-process lifetime

Owner: Test process capture and its sole readiness consumer.
Boundary: Startup readiness through direct-child exit, stream completion and failure cleanup.
Verification Profile: `BUG_FIX`
Change: Replace detached callback-owned marker polling with helper-owned optional readiness polling and a synchronous ready-action under a finite startup budget. Race exit/deadline/probe outcomes, preserve captured failure diagnostics, retire pending readiness work, and migrate the signal caller without changing ordinary callers.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `readiness-exit-captured` | A child writes distinct stdout/stderr and exits before readiness | The helper waits for startup | Failure promptly identifies premature exit and retains actual exit code and both streams | Already-published exit wins over a ready marker; bounded stream drainage; no later signal/action; readiness timeout does not hide the child failure |
| `readiness-terminal` | A missing marker, hanging/failing predicate, action failure, or late predicate completion/error | Startup reaches ready, failure or its deadline | Exactly one terminal result; ready-action only while active, with operation deadline started first; late probes cannot schedule work or leak unhandled errors | Finite startup and cleanup; timer/poll references retired; no indefinite await of a pending predicate; original failure plus available capture survives |
| `capture-without-readiness` | An ordinary existing process-smoke caller without readiness options | The helper captures the direct child | Exit plus stdout/stderr EOF and existing timeout/cleanup behavior remain | No arbitrary process-tree ownership, new production seam, changed response record or test-output pollution |

Depends On: None

### [x] Unit 6: Reuse one suite-local cancellation driver

Owner: Policy-loading signal suite preparation.
Boundary: Temporary compiler output, existing fault driver and six scenario children.
Verification Profile: `TEST_REFACTOR`
Change: Compile the existing fault driver's source once with the selected test SDK to an immutable temporary kernel artifact, execute the existing signal scenarios from it, and retire the artifact after all users. Keep driver logic and public cancellation assertions at the same entrypoint boundary.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `signal-driver-reused` | The existing type/read/reference signal scenarios on a supported host | The suite prepares and runs the fault driver | One source compilation per suite and the same real entrypoint/fault barriers in every scenario; actual SIGINT yields the existing cancellation response, exit and both EOF within the two-second post-readiness window | Preserve direct/check/export routes, accepted-byte hash distinctions, report flags and unchanged/absent export targets; no timeout inflation or skip as a repair |
| `signal-driver-lifetime` | Preparation fails or a scenario succeeds/fails | The suite ends its preparation/scenario lifetime | Compiler failure retains diagnostics and cannot use stale output; scenario/compiler children finish before temporary output deletion | No committed kernel, cross-SDK artifact, persistent cache, per-scenario recompilation or second driver implementation |

Depends On: None

### [x] Unit 7: Finish the inherited-pipe fixture before deleting its files

Owner: Metrics runner's held-pipe test fixture.
Boundary: Test-created holder process and fixture teardown; production metrics process ownership is unchanged.
Verification Profile: `BUG_FIX`
Change: Keep the real inherited-pipe holder and existing timeout oracle. Have the holder publish its PID on entry, and make fixture cleanup always issue its known release request, await a validated receipt and confirm actual process completion under bounded platform waits before deleting paths. Preserve a finite holder safety lifetime and report retained paths when completion is unknown.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `holder-lifecycle` | A wrapper starts a real inherited-stdio holder which outlives the runner's one-second deadline | The runner returns and the fixture releases/finishes its holder | The original four-second outer oracle still reports incomplete; holder completion is confirmed before directory deletion, including Windows | Release only after observing the timed result; release is a request, not exit evidence; no fixed sleep/retry-delete or production descendant manager |
| `holder-cleanup-unknown` | Wrapper failure around spawn, missing/invalid/late receipt, absent holder, or failed/timed-out OS query | Fixture cleanup runs | Pre-existing release is safe for late holder entry; a valid already-absent PID is complete; all unknown cases fail cleanup and preserve/report fixture paths | Validate positive PID; distinguish absence from permission/query errors; no waiter/deletion after terminal failure; native observer children also finish; no claimed reap of arbitrary descendants |

Depends On: None

### [x] Unit 8: Derive analysis compatibility from the actual language owners

Owner: Inspection SDK preparation and shared language compatibility.
Boundary: Package execution requirements versus selected SDK identity and analyzer capability.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Remove the exact SDK set. Validate stable structured SDK versions, retain safe PATH/identity/library preparation, and use the bundled analyzer's own numeric language capability together with the selected SDK language version at SDK, prepared-package and file admission. Preserve the package manifest's execution range. Amend current exact-list promises, affected scenarios, Unreleased guidance and contract receipts, keeping fixture identities distinct.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `sdk-capability-admission` | A genuine prepared stable SDK with known language capability whose patch is absent from the old two-value list | Inspection prepares and checks a simple project | The SDK is admitted on capability/identity and successful analysis retains its exact SDK version and observations | No fabricated SDK as compatibility proof; safe external PATH selection, executable/metadata agreement, library reads, runtime budgets and invocation-local reuse remain |
| `language-capability-guard` | SDK language beyond the bundled analyzer, unsupported package/file language, excessive override or experiments/plugins | Inspection admits the relevant inputs | Unknown capability is incomplete through the existing SDK/configuration/file failure path, never clean success; independently reliable findings remain | Shared dependency-derived upper bound, no copied ceiling; package/file language cannot exceed selected SDK; stable Dart2 overrides retain their existing envelope; no fallback SDK/download/project execution |
| `sdk-authorities-aligned` | Current docs/scenarios conflate exact CI/Flutter fixture versions with all supported user SDKs | Compatibility authorities and direct consumers are amended | Execution range, analyzed-language capability and measured fixture/platform coverage are stated separately; no current exact-patch allowlist promise remains | Keep factual fixture version values and history; no claim that the dependency's development-language ceiling proves actual future SDK/platform compatibility; no package-floor change merely to remove the whitelist |

Depends On: None

### [x] Unit 9: Use standard Dart setup for minimum and stable CI samples

Owner: Package CI SDK preparation and measured route coverage.
Boundary: Existing three-host source/contract/install/lifecycle matrix.
Verification Profile: `BUILD_OR_CI`
Change: Use a commit-pinned official Dart setup action for the package-minimum sample and moving stable sample, preserve isolated cache/root environment and actual SDK reporting, and remove the custom downloader after its only consumer migrates. Keep genuine optional fixture preparation separately pinned and retain the existing package acceptance stages.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `ci-sdk-samples` | The package minimum and current stable on Linux, macOS and Windows | Existing package CI prepares and checks the candidate | Every applicable source, contract, installed-command and lifecycle stage runs with the selected actual SDK; minimum and stable are evidence samples rather than a product allowlist | Minimum agrees with manifest floor; official action is pinned; DART_SDK/PATH/cache and fixture provenance remain valid; actual versions, failures and skips are recorded |
| `custom-downloader-retired` | The workflow no longer needs the two-release downloader | CI preparation is published in the repository | The old downloader and all live references to its route/manual SDK archive registry are removed; CI guidance describes the standard route | Genuine fixture archive pins are not removed or relabeled as support constraints; no second custom installer, new release route or public publication |

Depends On:

- Unit 8 — produces: capability-based analyzed-SDK admission and current compatibility authorities; consumed as: the compatibility boundary for the moving stable CI sample.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `corpus-selection-evidence` | `corpus-selection` | `TEST` | Existing real-filesystem Inspection owner, `dart test test/inspection_test.dart test/input_mutations_test.dart` from root, plus direct owner/allows query comparisons in its existing fixture | The two exact/prefix exclusion cases can return clean zero files; a directory scope can include a regular file outside lexical scope | All three physical triggers have the independently expected coverage/ownership; selected unowned source is incomplete; outside-scope file is absent | Observe actual report and lexical query results; reject a direct matcher unit test, synthetic report or changing owner semantics to match the broken corpus | A patch fixes exact exclusion but retains fabricated slash exclusion; the second case's known file/count and non-clean result kill it | `EXTEND_COVERAGE` | test/inspection_test.dart | `lexical-corpus-admission` |
| `corpus-identity-evidence` | `corpus-physical-evidence` | `TEST` | Retained alias, missing-scope, explicit-file and mutation cases in the same Inspection/observation owner | Current alias cases protect skipping excluded links; changing kind admission can lose these guarantees | Excluded forms cause no followed target; included unsafe prefixes remain incomplete; absent/inventory changes retain independent identity diagnostics | Assert physical outcomes and report evidence; reject merely preserving a link branch or corpus count | A repair discards missing directory resolution probes or emits a warning for an unselected file; exact identity/warning assertions kill each | `UPDATE_EXISTING` | test/inspection_test.dart; test/input_mutations_test.dart | None |
| `parent-order-evidence` | `parent-source-order` | `TEST` | Plan/reference admission family, `dart test test/plan_test.dart test/plan_loader_order_test.dart` from root | Reverse z/a invalid parents choose original index1 in the loader and index0 in the oracle | Exact code/pointer agree in multiple-error permutations; valid publication remains sorted and invalid load exposes no Plan | Expected source positions come from authored inputs and independent oracle; reject a one-error policy or pointer presence only | Both implementations reject but loader still chooses ID order; asserting the exact first original pointer kills it | `EXTEND_COVERAGE` | test/plan_test.dart; test/plan_loader_order_test.dart | `parent-selection-admission` |
| `yaml-admission-evidence` | `tag-free-admission` | `TEST` | Existing text grammar family, `dart test test/plan_conformance_test.dart` from root, with existing invalid-policy consumer coverage | Core tags/directives currently succeed; implicit string tags share the nonspecific tag value | Explicit tag forms reject for both dialects; quoted/block literal tag text, ordinary scalar types and exact raw hashes remain; no Plan on rejection | Exercise original YAML bytes; reject event-tag equality, regex/source assertions or parsed JSON Schema as text-grammar proof | A naive non-null-tag check rejects ordinary quotes; quoted/block positive controls kill it. Allowing nonspecific ! is killed by explicit ! forms | `UPDATE_EXISTING` | test/plan_conformance_test.dart | None |
| `syntax-authority-evidence` | `parser-authority-aligned` | `MANUAL_INSPECTION` | Current machine contract, requirements, contract route/quickstart and Unreleased migration guidance, with bundle integrity in Gate; retain the existing release-consistency owner through `dart test test/release_consistency_test.dart` | Current text and accepted-tag expectations preserve standard tag support; the release check treats a leading Unreleased heading as a release version | Grammar, errors, unchanged shapes and type-preserving manual migration agree with actual admission; the existing release check compares the latest released heading with the manifest version and retains history/heading uniqueness | Compare meaning and downstream assumptions; the release test protects version/history consistency only, not migration prose. Reject wording tokens, a manifest-only pass, skipping the release check or treating Unreleased as a published release | Documentation says all valid policies unchanged or advises blind stripping !!str; the incompatible-string migration review rejects it. A mismatching first released version below Unreleased must still fail the retained release check | `UPDATE_EXISTING` | test/release_consistency_test.dart | None |
| `cycle-result-evidence` | `cycle-warnings-preserved` | `TEMPORARY_REPRODUCER` | Temporary real loadPlan probes before and after refactoring, using independently authored acyclic chains, cross edges, multiple disjoint cycles and multi-node SCCs; retain ordinary Plan cycle cases in the owning runner | Existing permanent cases check warning presence/code/severity but not complete components, diagnostic order, member text or original pointers | Each finite graph produces its independently specified component partition and complete expected diagnostics before and after the refactor, including original source-index pointers and deterministic ordering | Derive expected SCCs and diagnostic locations from authored graph definitions without the production traversal or returned diagnostics; inspect complete PlanLoad diagnostics, not private frames. Reject baseline-output equality alone, because the baseline itself must satisfy the independent expectations | A traversal merges disjoint SCCs, emits one early, changes member ordering/text or points at a sorted rather than original index while still emitting POLICY_CYCLE; the independent full diagnostic comparison kills each | `NONE` | None | None |
| `cycle-work-evidence` | `cycle-work-bounded` | `SOURCE_QUERY` | Bounded review of the changed SCC owner's vertex/edge traversal, frame retirement, sorting and callers | Current visit recursively calls itself along every newly discovered neighbor | Explicit frame/component state is transient O(V), each edge/vertex has bounded traversal work, only existing component sorts remain | Derive all paths/loops and lifetime; reject a renamed visit function, grep-only absence claim or finite chain timing as proof of the bound | Replacing recursion with repeated reachability scans gives correct outputs but quadratic work; edge/vertex accounting rejects it | `NONE` | None | None |
| `readiness-exit-evidence` | `readiness-exit-captured` | `RUNTIME` | Shared test capture owner's real-child scenarios under test/, reusing the existing helper | A child can print two sentinels and exit7 while onStart later reports only marker timeout | Premature exit reports actual code and both sentinels promptly, with bounded EOF/cleanup and no ready-action | Real child/streams and independently authored values; reject a fabricated process record or testing only successful readiness | A timeout includes stderr but drops stdout/code, or ready action fires after exit; exact capture/action observations kill it | `EXTEND_COVERAGE` | Test process-support owning suite under test/ | `readiness-capture-admission` |
| `readiness-terminal-evidence` | `readiness-terminal` | `RUNTIME` | Same shared capture owner with pending/late-success/late-error probes and real direct children | onStart is outside the operation timeout and its polling is not owned by terminal state | Startup deadline returns under bound, late probes are observed without new poll/action/unhandled error, and direct-child cleanup ends | Observe terminal outputs/effects, not timer/private flag names; reject a callback merely completing or longer startup timeout | A Future.any returns but detached callback later signals the child; late completion/error and an action sentinel kill it | `EXTEND_COVERAGE` | Test process-support owning suite under test/ | `readiness-retirement-admission` |
| `ordinary-capture-evidence` | `capture-without-readiness` | `RUNTIME` | Existing no-readiness process-smoke consumers of the shared helper through current installed-command coverage | Current consumers rely on exit and both EOF without startup callbacks | Existing raw stream/exit/timeout/cleanup observations remain unchanged | Use actual retained consumers; reject helper signature compilation as transport/lifetime proof | A capture returns on exit before stderr EOF; retained raw stream/EOF checks must fail | `NONE` | None | None |
| `signal-driver-evidence` | `signal-driver-reused` | `RUNTIME` | Existing suite, `dart test test/policy_loading_cancellation_test.dart` from root on supported hosts, before/after preparation change | Six source launches repeat compilation; CI readiness failures currently hide their underlying cause | Existing scenarios still observe active operation, real signal, exact response/hash/state, actual exit and both EOF within2s after readiness | Same entrypoint/SDK/faults, source held stable during run; reject source compilation success, marker alone, skip or time measured before signal | A fast kernel signals before the controlled operation or drops export/hash assertions; barrier plus full existing assertions kill it | `UPDATE_EXISTING` | test/policy_loading_cancellation_test.dart | None |
| `driver-lifetime-evidence` | `signal-driver-lifetime` | `SOURCE_QUERY` | Bounded suite preparation and all success/failure teardown paths | Current source launches have no suite artifact; naive reuse can add stale output or cleanup races | Exactly one compiler invocation per suite; immutable artifact belongs to selected SDK/suite; failed compile cannot launch; users end before removal | Trace resource owners and all exits; reject a persistent file existing or a single successful scenario as reuse proof | Reuse compiles once but keeps output between SDK runs or removes it before a late child ends; lifetime tracing rejects it | `NONE` | None | None |
| `holder-lifecycle-evidence` | `holder-lifecycle` | `RUNTIME` | Existing fixture case, `dart test test/tool/dcm_metrics/check_metrics_test.dart` from root, including actual Windows execution | Windows fixture deletion can fail while the inherited-stdio child remains alive | Existing one-second/four-second held-pipe oracle passes and confirmed holder termination precedes successful deletion | Preserve real inherited pipes and independently observe process completion; reject cwd relocation, delete retries, sleeps or removal of the case | Waiting for holder before starting the timeout measurement hides the runner bug; original outer bound and release-after-result ordering kill it | `UPDATE_EXISTING` | test/tool/dcm_metrics/check_metrics_test.dart | None |
| `holder-failure-evidence` | `holder-cleanup-unknown` | `TEMPORARY_REPRODUCER` | Temporary fault probes at the existing fixture boundary for missing/invalid/late receipt and native-query failure, with bounded source review of all teardown paths | Current fixture has no receipt/completion ownership; a partial repair can delete on missing PID | No deletion on unknown outcome, retained path is reported, already-absent valid PID completes, release-before-entry retires the late holder | Real fixture effects and actual process-query result classes; reject release acknowledgement or a successful normal teardown alone. No committed extra fault framework | Treat every process-query error as absent, or no receipt as no spawn; preserved-path assertions under those exact faults kill it | `NONE` | None | None |
| `sdk-admission-evidence` | `sdk-capability-admission` | `RUNTIME` | Existing real Dart inspection/process owner on a genuine additional stable SDK absent from the old set, with prepared project and actual SDK version recorded | Exact version gate rejects every such genuine SDK before analysis | Simple prepared project is analyzed and identities/versions match the actual installation; no list-only denial | Actual SDK and project execution boundary; reject edited version files/wrapper output or a pure comparison test as SDK compatibility proof | Old whitelist remains while selected min/stable CI happen to use old allowed values; a genuine additional SDK kills it | `EXTEND_COVERAGE` | Existing Dart SDK/inspection owning scenarios under test/ | `sdk-range-admission` |
| `language-bound-evidence` | `language-capability-guard` | `TEST` | Existing SDK/configuration/file-language failure family through Inspection and its current OS-boundary controls | Removing only exact equality leaves the selected SDK's version as the sole language ceiling | Beyond-analyzer SDK language, beyond-selected package/file language, excessive overrides and existing experiment/plugin inputs remain incomplete with correct existing failure mapping | Construct invalid capability inputs from the dependency authority, not the production helper; controlled metadata tests are admission proof only, not actual SDK certification | A patch accepts all numeric SDKs and trusts their minor for language; beyond-dependency input kills it even while min/stable cases pass | `EXTEND_COVERAGE` | test/runtime_failure_test.dart; existing Dart language/configuration owners under test/ | `language-capability-admission` |
| `sdk-authority-evidence` | `sdk-authorities-aligned` | `MANUAL_INSPECTION` | Current requirements/compatibility/delivery/Dart/installation/filesystem/quickstart guidance and affected scenario consumers | Multiple current texts and scenarios state exactly two permitted SDKs | Runtime package range, dependency language bound and actual fixture evidence are distinct and consistent; current copied support-list promises are retired | Trace all direct consumers; preserve factual identities and historical observations; reject global number replacement or documentation-only success | Removing the runtime set while Flutter/provenance guidance still claims only those patches; direct-consumer semantic review rejects it | `NONE` | None | None |
| `ci-route-evidence` | `ci-sdk-samples` | `RUNTIME` | Existing package workflow minimum/stable jobs on all three hosts and standard installed/lifecycle entrypoints | Matrix and custom installer accept only two exact releases | Actual selected SDK identities, all applicable stages and installed routes complete; real skips remain named | Read actual candidate workflow results; reject YAML syntax validation, upstream action docs or a local two-SDK run as new matrix acceptance | CI calls stable but still uses a hard-pinned PATH or silently skips installed stages; actual SDK/stage receipts kill it | `UPDATE_EXISTING` | .github/workflows/dart-package.yml; existing installed workflow consumers | None |
| `ci-retirement-evidence` | `custom-downloader-retired` | `SOURCE_QUERY` | Scoped consumer/route review of workflow, custom downloader and CI guidance | Workflow is the downloader's only live caller | Replacement route is sole authority; downloader and its live references/manual SDK archive table are gone; separate fixture pins remain | Trace old entrypoint consumers and new environment outputs; reject deleting just the file or blanket deletion of all SDK hashes | The script is removed but docs still instruct invoking it, or fixture hashes are accidentally deleted; consumer/fixture review rejects each | `NONE` | None | None |

## Permanent Artifact Admissions

### `lexical-corpus-admission`: Physical corpus and lexical membership agreement

Covers: `corpus-selection`
Impact: `EXTEND_COVERAGE`
Failure family: traversal silently omits selected source or includes a lexically unselected physical file
Failure mode or stable invariant: actual coverage agrees with scope minus exclude under exact-file and directory-prefix semantics
Verification owner: existing Inspection real-filesystem corpus family
Current verification gap: exact-scope and alias cases do not cover the three crossed scope/exclude physical-kind triggers
Failing witness: selected lib/main.dart can disappear into a clean zero-file result, while a directory-form scope can include that regular file
Durable and refactor-stable value: false successful architecture checks have direct user consequence; a small extension of the current fixture exercises the shared owner boundary without a new harness or analyzer preparation
Artifact target: test/inspection_test.dart

### `parent-selection-admission`: Original-order parent error selection

Covers: `parent-source-order`
Impact: `EXTEND_COVERAGE`
Failure family: valid diagnostic locations hide incorrect first-error selection after sorting
Failure mode or stable invariant: loader and independent reference select the earliest invalid source declaration in the agreed parent stage
Verification owner: existing Plan admission/reference cases
Current verification gap: single invalid parents cannot distinguish source order from ID order
Failing witness: reverse z/a errors select original index1 instead of index0
Durable and refactor-stable value: exact policy diagnostics and reference agreement survive private model sorting changes; extending an existing multi-error table is cheaper and stronger than a new loader harness
Artifact target: test/plan_test.dart; test/plan_loader_order_test.dart

### `readiness-capture-admission`: Preserve the actual early child failure

Covers: `readiness-exit-captured`
Impact: `EXTEND_COVERAGE`
Failure family: marker timeout hides an already-exited child and its captured diagnostics
Failure mode or stable invariant: startup failure exposes actual exit and both output streams before generic readiness timeout can obscure them
Verification owner: shared test captured-process boundary
Current verification gap: signal success cases never exercise a child that fails before its marker; other capture suites cover different helpers
Failing witness: an exit7 child printing two distinct sentinels becomes only marker TimeoutException
Durable and refactor-stable value: protects diagnosis across every readiness consumer; one small real-child family has low setup cost and cannot be replaced by response fixtures or a callback mock
Artifact target: Test process-support owning suite under test/

### `readiness-retirement-admission`: Retire startup work on every terminal path

Covers: `readiness-terminal`
Impact: `EXTEND_COVERAGE`
Failure family: readiness work outlives its result, bypasses deadlines or emits a late signal/unhandled error
Failure mode or stable invariant: one terminal startup transition owns timer, probe continuation, action and direct-child cleanup
Verification owner: shared test captured-process boundary
Current verification gap: current helper times only the phase after onStart and has no late-probe retirement cases
Failing witness: pending callback can exceed the supplied timeout; a raced detached callback can later act after failure
Durable and refactor-stable value: deadline and absence of post-terminal effects are meaningful process-lifetime guarantees; extend the same lightweight real-child setup rather than introduce production injection or duplicate the acceptance runner
Artifact target: Test process-support owning suite under test/

### `sdk-range-admission`: Admit a genuine SDK beyond the old patch list

Covers: `sdk-capability-admission`
Impact: `EXTEND_COVERAGE`
Failure family: selected SDK installation is compatible but rejected solely by exact version spelling
Failure mode or stable invariant: preparation uses identity and analyzer language capability rather than a two-patch allowlist
Verification owner: existing real Dart SDK/inspection process family
Current verification gap: both old matrix versions satisfy the old list and cannot detect a leftover whitelist
Failing witness: any genuine compatible stable patch outside the two listed values is rejected before context construction
Durable and refactor-stable value: SDK upgrades must not force arbitrary application code edits; reusing existing prepared project/process coverage avoids another SDK installer and provides a distinct guard the min/stable samples may miss
Artifact target: Existing Dart SDK/inspection owning scenarios under test/

### `language-capability-admission`: Reject unknown language capability after removing the whitelist

Covers: `language-capability-guard`
Impact: `EXTEND_COVERAGE`
Failure family: a higher selected SDK version makes the bundled parser appear to understand a future language
Failure mode or stable invariant: selected SDK, prepared package and file admission never exceed the actual analyzer-owned language ceiling
Verification owner: existing runtime and Dart language/configuration boundaries
Current verification gap: the exact SDK gate previously blocked future versions; the shared language helper itself has no dependency-derived ceiling
Failing witness: deleting equality alone leaves language admission bounded only by the selected SDK minor
Durable and refactor-stable value: prevents false complete analysis as SDKs advance; owner-level controlled inputs are inexpensive, while actual additional SDK acceptance is a separate stronger boundary and is not duplicated here
Artifact target: test/runtime_failure_test.dart; existing Dart language/configuration owners under test/

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Candidate dependencies and existing genuine fixtures | From root, `dart --suppress-analytics pub get --enforce-lockfile`; prepare guide-owned cache/Git/Flutter fixtures separately and set PUB_CACHE as required | Dependency lock remains intact; actual required fixture inputs exist; absence is not counted as execution |
| Analyzer | Changed Dart owners and direct consumers | From root, `dart --suppress-analytics analyze` | No analyzer issues |
| DCM rules | Changed code, test support and configuration | From root, `dcm analyze . --no-analytics` | Complete clean rule analysis without broad suppression or weakened configuration |
| Repository metrics | Entire repository scan | From root, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Complete clean scan with its real report, no violations or unscanned scope; rule analysis is not metrics evidence |
| Full regression | Integrated candidate, after focused owner cases | From root, `dart --suppress-analytics test`; retain module/release checks and report real passes/failures/skips | No regression or unresolved startup failure; investigate captured evidence rather than widen timeouts or suppress cases |
| Contract integrity | Amended normative bundle and existing schema/reference consumers | From root, `dart contracts/run_tests.dart`, after refreshing manifest hashes and affected artifact/design revision metadata while preserving policy/public schema versions | Manifest inventory and established suites pass; parsed schemas are not text-grammar, compiler or platform proof |
| Changed-owner closure | Every affected owner and direct consumer | Bounded diff/source review follows corpus observations, Plan diagnostics, parser/schema/reference roles, all capture-helper callers, SDK/Flutter consumers, current docs/scenarios and retired CI setup references | No duplicated production semantic authority, stale current promise, lost safety path or unmanaged transitional consumer remains |
| Work and lifetime closure | Cross-unit resource/cost boundaries | Review construction, publication, query, revalidation, test preparation and cleanup together against Work Budget And Cost Displacement | No work moved into queries, repeated whole-graph scans, per-scenario driver compilation, persistent artifact or detached waiter; existing observation work remains |
| Fixed-base review | Actual integrated changed range | Assess repository standards and acceptance criteria separately against the implementation's fixed starting base; apply findings to the final candidate | Both judgments close; final evidence matches final sources; no review conclusion substitutes for runtime acceptance |
| `scope-integrity` | Authorized changes and audit dispositions | Review diff against In Scope/Out of Scope and the user's normal-SDK direction | No arbitrary policy limit, new architecture/cache/process system, forgotten audit disposition or unauthorized release action |
| Finding disposition | All concrete findings and required evidence | Apply verification-rules; check existing authoritative owners before any durable follow-up, and record unrelated evidence-backed findings only through FOLLOW_UPS | No required defect or failing selected gate is deferred or waived; exact external blocker is reported when a route cannot execute |
| Diff hygiene | Whole implementation range | `git diff --check` | Exit0 |
| Implementation acceptance | Actual integrated candidate | Combine Matrix evidence, required full checks and actual minimum/stable three-host installed-route results | Only executed routes claimed; optional/POSIX/Flutter skips explicit; no successful closure before acceptance and integration |
| Lifecycle closure | Active contract placement and final source freshness | From root, `python3 .agents/scripts/verify_artifacts.py --root .`; mechanical contract lint through its owning workflow; apply planning-lifecycle after implementation acceptance and integration | Artifact stays active until its lifecycle closes; historical artifacts remain unchanged; later material source/decision changes reopen affected solution and contract review |
