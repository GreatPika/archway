# Change Contract

## Goal

Archway can inspect a private supplier with a different language alongside Dart without changing Plan or Assessment. Both core modules operate on detached evidence without knowledge of Dart as an inspected language. Suppliers use the same bounded acquisition, publication and observation mechanisms while retaining native semantics. The shipped CLI, policy v4, results v6 and diagnostic order remain unchanged. The latest S-001 closure instruction supersedes the FINAL_ONLY performance obligations below: measurement and profiling are closed on the collected observations, without a blanket no-regression verdict.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `neutral-core` | docs/history/designs/2026-12-22-language-neutral-core.md |
| Research | none | none |
| PLAN | none | none |
| Other | `s-001` | user request |
| Other | `s-004` | AGENTS.md |
| Other | `s-005` | architecture.yaml |
| Other | `s-006` | docs/adr/README.md |
| Other | `s-007` | docs/adr/ADR-0002-recheck-original-inputs.md |
| Other | `s-008` | docs/adr/ADR-0003-bound-dart-acquisition.md |
| Other | `s-009` | docs/adr/ADR-0005-separate-acquisition-and-assessment.md |
| Other | `s-010` | docs/adr/ADR-0006-prove-package-origin.md |
| Other | `s-011` | docs/adr/ADR-0010-compose-private-inspection-bindings.md |
| Other | `s-012` | contracts/json/public-contract.md |
| Other | `s-013` | contracts/json/policy.schema.json |
| Other | `s-014` | contracts/json/public-result.schema.json |
| Other | `s-015` | tool/validation/generate_policy_path_pattern.dart |
| Other | `s-016` | tool/validation/generate_contracts.dart |
| Other | `s-017` | lib/src/core/plan/project_format.dart |
| Other | `s-018` | lib/src/core/plan/plan.dart |
| Other | `s-019` | lib/src/policy_loading/policy_schema.dart |
| Other | `s-020` | lib/src/core/assessment/project_evidence.dart |
| Other | `s-021` | lib/src/core/assessment/assessment.dart |
| Other | `s-022` | lib/src/core/assessment/code_file_dependencies.dart |
| Other | `s-023` | lib/src/core/assessment/code_dependency_cycles.dart |
| Other | `s-024` | lib/src/core/assessment/placement.dart |
| Other | `s-025` | lib/src/inspection/inspection.dart |
| Other | `s-026` | lib/src/adapters/dart/dart_adapter.dart |
| Other | `s-027` | lib/src/adapters/dart/directives.dart |
| Other | `s-028` | lib/src/adapters/dart/target_resolver.dart |
| Other | `s-029` | lib/src/adapters/dart/provenance.dart |
| Other | `s-030` | lib/src/adapters/dart/provenance_inputs.dart |
| Other | `s-031` | lib/src/adapters/dart/resources.dart |
| Other | `s-032` | lib/src/adapters/dart/runtime.dart |
| Other | `s-033` | lib/src/adapters/dart/declarations.dart |
| Other | `s-034` | lib/src/adapters/dart/include_trace.dart |
| Other | `s-035` | lib/src/adapters/dart/diagnostic_uri.dart |
| Other | `s-036` | lib/src/adapters/dart/project_format.dart |
| Other | `s-037` | test/inspection/adapter_boundary_test.dart |
| Other | `s-038` | test/dart_inspection_test.dart |
| Other | `s-039` | lib/src/core/assessment/report.dart |
| Other | `s-040` | lib/src/inspection/inspection_adapter_binding.dart |
| Other | `s-041` | lib/src/policy_loading/policy_admission.dart |
| Other | `s-042` | lib/src/cli/invocation.dart |
| Other | `s-043` | test/contracts/generation_test.dart |
| Other | `s-044` | test/contracts/json_schema_test.dart |
| Other | `s-045` | lib/src/policy_loading/dependency_rule_admission.dart |
| Other | `s-046` | lib/src/observations/physical_paths.dart |
| Other | `s-047` | lib/src/core/plan/policy_definition.dart |
| Other | `s-048` | /private/tmp/archway-q.grFHjJ/mod.dart |
| Other | `s-049` | /private/tmp/archway-q.grFHjJ/mod.log |
| Other | `verification` | .agents/rules/verification.md |
| Other | `protection` | .agents/rules/testing.md |
| Other | `planning` | docs/planning/README.md |
| Other | `conformance` | contracts/README.md |
| Other | `process` | tool/ci/README.md |
| Other | `package-checks` | .github/workflows/dart-package.yml |
| Other | `permissions` | docs/adr/ADR-0004-share-plan-decisions.md |
| Other | `root-check` | test/self_check_test.dart |
| Other | `repeat-controls` | test/inspection/assignment_test.dart |
| Other | `sessions` | test/inspection/session_lifecycle_test.dart |

## Classification

Profile: `REFACTOR`
Obligations: `SEAM_MIGRATION`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `require-decision-history` | A predecessor still governs the changed behavior. | A-022, R-008, I-003 | Unit 1 | `decision-history` |
| `require-contribution-rule` | An obsolete prerequisite still forbids common execution. | A-056, R-008, I-002 | Unit 1 | `contribution-rule` |
| `require-dependency-direction` | an allowed bypass, missing required access or obsolete exception | A-001, R-008, D-001/dependency, I-001, D-001 | Unit 1 | `dependency-direction` |
| `require-single-cutover` | any old call, uncovered consumer, transient dual publication or premature deletion | A-019, D-010/migration_retirement, D-010/order, I-006, I-005, I-006, D-010 | Unit 1 | `single-cutover` |
| `require-public-parity` | A wire value, status or diagnostic changes. | A-020, R-005, D-001/compatibility | Unit 1 | `public-parity` |
| `require-shared-operations` | Dart keeps a second implementation. | A-023, R-001, R-003, D-001/owner | Unit 1 | `shared-operations` |
| `require-independent-verdicts` | A passing aggregate hides a failed check. | A-059, R-010, D-010/order | Unit 1 | `independent-verdicts` |
| `require-startup-median` | a slower reproducible median for any single cell even with faster overall throughput, repeat inconclusive pairs | A-021, R-004, D-010/order | Work Budget And Cost Displacement | `startup-median` |
| `require-startup-p95` | a slower reproducible p95 for any single cell even with faster overall throughput, repeat inconclusive pairs | A-021, R-004, D-010/order | Work Budget And Cost Displacement | `startup-p95` |
| `require-acquisition-median` | a slower reproducible median for any single cell even with faster overall throughput, repeat inconclusive pairs | A-021, R-004, D-010/order | Work Budget And Cost Displacement | `acquisition-median` |
| `require-acquisition-p95` | a slower reproducible p95 for any single cell even with faster overall throughput, repeat inconclusive pairs | A-021, R-004, D-010/order | Work Budget And Cost Displacement | `acquisition-p95` |
| `require-command-median` | a slower reproducible median for any single cell even with faster overall throughput, repeat inconclusive pairs | A-021, R-004, D-010/order | Work Budget And Cost Displacement | `command-median` |
| `require-command-p95` | a slower reproducible p95 for any single cell even with faster overall throughput, repeat inconclusive pairs | A-021, R-004, D-010/order | Work Budget And Cost Displacement | `command-p95` |
| `require-schema-projection` | A stale pattern survives outside its owner. | A-025, R-002, D-002/source_of_truth, I-004 | Unit 2 | `schema-projection` |
| `require-projection-rejection` | An unknown reference silently broadens admission. | A-026, D-002/recognition | Unit 2 | `projection-rejection` |
| `require-selector-admission` | An inactive namespace or unrelated dialect accepts a selector. | A-003, D-002/policy | Unit 2 | `selector-admission` |
| `require-specifier-admission` | A mismatch bypasses a query or example. | A-027, R-005, D-002/policy | Unit 2 | `specifier-admission` |
| `require-name-placement` | A foreign name yields a false placement witness. | A-028, D-002/policy | Unit 2 | `name-placement` |
| `require-binding-composition` | Formats diverge between validation and acquisition. | A-024, R-001, D-001/owner, ADR-0010 | Unit 2 | `binding-composition` |
| `require-composition-isolation` | A fixture leaks through public composition. | A-002, R-001, R-005, R-007, D-001/negative_proof_fixture, D-001/compatibility | Out of Scope and Unit 2 | `composition-isolation` |
| `require-session-isolation` | extra opening, wrong preparation, admission before recovery, invalid issuer accepted or late callback | A-024, R-001, D-001/owner, ADR-0010 | Unit 2 | `session-isolation` |
| `require-language-eligibility` | An unknown target suppresses a valid syntax finding. | A-033, R-005, D-003/policy | Unit 3 | `language-eligibility` |
| `require-finding-order` | A language finding moves behind a direct denial. | A-005, R-005, D-003/order | Unit 3 | `finding-order` |
| `require-relation-identity` | Fresh equal values disagree or different graph flags compare equal. | A-029, D-003/source_of_truth | Unit 4 | `relation-identity` |
| `require-file-cycles` | missing or extra same-owner cycle or wrong edge witness | A-004, R-001, R-002, D-003/source_of_truth, D-003/policy | Unit 4 | `file-cycles` |
| `require-module-cycles` | missing or extra cross-owner cycle or wrong witness | A-004, R-001, R-002, D-003/source_of_truth, D-003/policy | Unit 4 | `module-cycles` |
| `require-reachability` | A reverse link connects an otherwise unreachable target. | A-030, D-003/policy | Unit 4 | `reachability` |
| `require-required-paths` | An excluded link satisfies a requirement. | A-031, D-003/policy | Unit 4 | `required-paths` |
| `require-direct-accountability` | A reverse relation evades an explicit ban. | A-032, D-003/policy, ADR-0004 | Unit 4 | `direct-accountability` |
| `require-public-shape` | Both binaries produce the same invalid shape. | A-055, R-005, D-001/compatibility | Unit 4 | `public-shape` |
| `require-branch-order` | wrong original, changed ordering, missing branch or coerced null | A-029, D-003/source_of_truth | Unit 4 | `branch-order` |
| `require-context-admission` | Partial inventory leaks a member after a listing failure. | A-006, D-004/atomicity | Unit 5 | `context-admission` |
| `require-membership-reconciliation` | A descriptor collision is treated as a membership gap. | A-034, R-006, D-004/owner | Unit 5 | `membership-reconciliation` |
| `require-positive-work` | tracked expected-file visits grow for complement construction or a negative list survives | A-006, D-004/atomicity | Unit 5 | `positive-work` |
| `require-core-independence` | any condition derived from language identity or required core edit | A-054, R-002, D-001/owner, I-005 | Unit 5 | `core-independence` |
| `require-cell-publication` | An occurrence is visible without its original position. | A-007, D-004/atomicity | Unit 6 | `cell-publication` |
| `require-work-coverage` | An empty successful analysis looks failed. | A-035, R-006, D-004/state_data | Unit 6 | `work-coverage` |
| `require-partial-publication` | An exception discards a known violation. | A-036, R-003, D-004/state_data | Unit 6 | `partial-publication` |
| `require-repeat-consumption` | a second pass, dropped later contradiction or disputed facet erasing an agreed endpoint | A-007, D-004/atomicity | Unit 6 | `repeat-consumption` |
| `require-declaration-demand` | Overlapping demand rereads a manifest. | A-008, R-003, D-005/owner, D-005/state_data | Unit 7 | `declaration-demand` |
| `require-declaration-index` | Duplicate names disappear or main presence copies the index. | A-037, D-005/state_data | Unit 7 | `declaration-index` |
| `require-freeze-work` | a repeated fold, rebuilt view or extra native read | A-037, D-005/state_data | Unit 7 | `freeze-work` |
| `require-physical-admission` | A wrong-kind input acquires a canonical file target. | A-057, R-006, D-009/state_data | Unit 8 | `physical-admission` |
| `require-entry-projection` | An outside path is collapsed into an unresolved package. | A-009, R-006, D-005/owner | Unit 8 | `entry-projection` |
| `require-entry-demand` | All endpoints undergo projection. | A-038, D-005/owner | Unit 8 | `entry-demand` |
| `require-ordered-refill` | Refill overtakes the head. | A-010, D-006/order | Unit 9 | `ordered-refill` |
| `require-window-budget` | The next parse starts before space exists. | A-039, R-004, D-006/owner | Unit 9 | `window-budget` |
| `require-drain-cancellation` | A callback uses a retired context. | A-040, R-003, D-006/temporal | Unit 9 | `drain-cancellation` |
| `require-head-removal` | A refill shifts the retained suffix. | A-058, R-004, R-009, D-006/owner | Unit 9 | `head-removal` |
| `require-guarded-work` | A synchronous return acquires an extra suspension or skips release. | A-042, R-004, D-007/temporal | Unit 10 | `guarded-work` |
| `require-batch-issuance` | An extra operand is accessed. | A-011, R-003, R-004, D-007/temporal | Unit 11 | `batch-issuance` |
| `require-batch-completion` | A later success crosses a thrown callback. | A-041, D-007/temporal | Unit 11 | `batch-completion` |
| `require-read-priority` | A deep read starves. | A-012, D-007/temporal | Unit 12 | `read-priority` |
| `require-read-attribution` | A timer delivers failure to a sibling cell. | A-043, D-007/temporal | Unit 12 | `read-attribution` |
| `require-concurrent-reads` | Equal-looking contexts share a result. | A-013, D-007/state_data | Unit 12 | `concurrent-reads` |
| `require-read-retries` | Reentry receives stale work. | A-044, D-007/temporal | Unit 12 | `read-retries` |
| `require-origin-proof` | A failed join becomes a local fallback. | A-014, R-006, D-008/owner, D-008/policy | Unit 13 | `origin-proof` |
| `require-cause-normalization` | Provider order alters diagnostics. | A-045, D-008/policy | Unit 13 | `cause-normalization` |
| `require-trace-lifetime` | The next entry inherits an earlier cycle. | A-015, D-008/state_data | Unit 14 | `trace-lifetime` |
| `require-diagnostic-paths` | A diagnostic selects the wrong cycle departure. | A-046, D-008/state_data | Unit 14 | `diagnostic-paths` |
| `require-safe-diagnostics` | A malformed URI leaks credentials or throws. | A-016, D-008/policy | Unit 14 | `safe-diagnostics` |
| `require-trace-query-work` | repeated vertex expansion in one search or any query-time native call | A-015, D-008/state_data | Unit 14 | `trace-query-work` |
| `require-preparation-replay` | A failed first supplier hides an input already recorded elsewhere. | A-017, R-006, D-009/temporal | Unit 15 | `preparation-replay` |
| `require-original-routes` | Retargeting escapes detection. | A-047, R-006, D-009/temporal | Unit 15 | `original-routes` |
| `require-digest-validity` | Same-size changes produce stale hashes. | A-018, D-009/state_data | Unit 15 | `digest-validity` |
| `require-file-retention` | Entry eviction ignores byte pressure. | A-048, R-004, D-009/state_data | Unit 15 | `file-retention` |
| `require-inventory-validity` | A changed child kind yields the previous hash. | A-049, D-009/state_data | Unit 15 | `inventory-validity` |
| `require-inventory-budget` | Many empty directories or one wide listing defeat retention bounds. | A-050, R-004, D-009/state_data | Unit 15 | `inventory-budget` |
| `require-journal-shortcut` | A distinct role disappears from replay. | A-051, R-006, D-009/state_data | Unit 15 | `journal-shortcut` |
| `require-shortcut-budget` | Distinct observations accumulate indefinitely. | A-052, R-004, D-009/state_data | Unit 15 | `shortcut-budget` |
| `require-extraction-scope` | Nested activation replaces live caches. | A-053, D-009/temporal | Unit 15 | `extraction-scope` |
| `require-capture-lifetime` | unused work, shared unrelated inputs or retained previous capture | A-017, R-006, D-009/temporal | Unit 15 | `capture-lifetime` |
| `require-cleanup-work` | extra work during cleanup, surviving pending operation or skipped mandatory replay | A-053, D-009/temporal | Unit 15 | `cleanup-work` |

## Repository Evidence

- `AGENTS.md:19` / contribution policy: early reuse conflicts with the second-implementation rule -> change the rule and its decision reference before extraction.
- `docs/adr/README.md:19` / decision lifecycle: changed substance needs a successor -> supersede the four named predecessors atomically.
- `architecture.yaml:68` / exports: Inspection exposes its orchestrator and binding, with callback restrictions at line 350 -> expose narrow operations without importing the orchestrator from suppliers.
- `architecture.yaml:126` / grants: module allowlists and file exceptions at lines 195–215 and 267–272 jointly govern imports -> reconcile both levels at each move and preserve transitive isolation at lines 357–402.
- `test/self_check_test.dart:75` / boundary fixtures: production required files come from policy -> keep fixtures driven by that policy.
- `tool/validation/generate_policy_path_pattern.dart:4` / output authority: one core destination includes direct shapes and selector syntax -> split by consumer from one schema.
- `tool/validation/generate_contracts.dart:242` / publication: the policy also feeds result selectors and compiled versions -> preserve bootstrap, CLI, export, public reference and manifest projections.
- `test/contracts/generation_test.dart:97` / fixture paths: absence, stale output and success reference one core destination -> migrate all three alongside byte parity in `test/contracts/json_schema_test.dart:103`.
- `lib/src/policy_loading/policy_schema.dart:323` / direct admission: the package role forwards a pattern while use dispatches through vocabulary -> delegate both to the active format, retaining shared path checks at `lib/src/policy_loading/dependency_rule_admission.dart:170`.
- `lib/src/core/plan/project_format.dart:126` / vocabulary: URI comparison and optional selector data are coupled -> bind comparison explicitly while preserving finite placement at `lib/src/core/assessment/placement.dart:795`.
- `lib/src/inspection/inspection.dart:256` / project assembly: each request combines selected roots, strictness and binding metadata -> pass detached options, recovery and combined demands here.
- `lib/src/core/assessment/assessment.dart:1905` / findings: the self check precedes strict rules -> move syntax choice first so the enum can then retire independently.
- `lib/src/core/assessment/project_evidence.dart:347` / relations: constructors infer nullability, while file and module graphs filter by enum -> switch producers, equality, both graphs and report together.
- `lib/src/adapters/dart/dart_adapter.dart:245` / context: positive cells are followed by a complement scan -> retire that projection with its constructor argument.
- `lib/src/adapters/dart/directives.dart:414` / publication: part and namespace paths append separately from attribution -> migrate both and private callers in assignment and binding fixtures.
- `lib/src/adapters/dart/declarations.dart:176` / freeze: main views borrow grouped occurrences -> retain identity after moving the fold.
- `lib/src/adapters/dart/provenance.dart:178` / demand: projection has two distinct failures -> keep them separate from failed base proof in resolver, Flutter and package consumers.
- `lib/src/adapters/dart/dart_adapter.dart:466` / drain: front removal shifts the resident list -> check removal work apart from delivery and elapsed time.
- `lib/src/adapters/dart/directives.dart:724` / batches: lazy iteration consumes immediate or pending steps -> move continuations before migrating batch settlement.
- `lib/src/adapters/dart/target_resolver.dart:594` / pending calls: per-operation identity maps expire before native entry -> preserve the distinction from ranked dispatch at `lib/src/adapters/dart/dart_adapter.dart:295`.
- `lib/src/adapters/dart/provenance.dart:76` / reduction: origin state carries separate causes -> move normalization without moving native joins.
- `lib/src/adapters/dart/include_trace.dart:33` / include queries: captured edges retain ordinals -> preserve entry scope and native tie order.
- `lib/src/adapters/dart/runtime.dart:28` / preparation: replay precedes rethrow -> capture failures before journal deduplication.
- `lib/src/adapters/dart/resources.dart:229` / derivations: provider thresholds select two byte pools, inventories and ordinary shortcuts have other limits at lines 315–363 -> isolate their budgets and preserve bypass at line 773.
- `docs/history/designs/2026-12-22-language-neutral-core.md:234` / measurement scope: ready windows exclude parsing and I/O -> S-048 and S-049 are historical rationale only, never acceptance evidence.

## Boundaries

Owner: The successor ADR allocates responsibility. CLI captures bindings once. Policy Loading owns validation and compilation. Plan owns shared permissions, Assessment owns detached evidence and judgment, Inspection owns execution, Observations owns physical evidence and Dart owns native semantics. Each unit includes its production and private consumers, corresponding policy edits, successor owner paths and retained protection.
In Scope: R-001 through R-010 and I-001 through I-006 as one compatible replacement. Fifteen small changes keep the same binding, request, fact, execution and observation lifetimes under a single cutover and baseline. Splitting contracts would duplicate the mixed-supplier and per-change parity obligations. The first unit establishes authority. Its functional, compatibility, architecture and operation-count constraints bind each affected change individually and the final integration; timing and peak-memory benchmarks are FINAL_ONLY under D-010.
Out of Scope: R-007 excludes public language additions, dynamic plugins or embedding, new grammar engines and altered resolution. Keep analyzer contexts, parse and lazy getter eligibility, versions, SDK and Flutter selection, Pub and Git joins, package configuration, YAML, part ownership and native error classification in Dart. No inspection-time installs, generators or project execution. No new public or persisted formats.
Source of Truth: The policy schema alone supplies spelling. Generated projections change only by regeneration and direct parity checks. The bootstrap version remains separately generated for its isolated owner. Result schema controls v6, with named selector projection from policy and generated CLI version. One captured format per ID, one Plan permission with original pointer, one supplier meaning per label, one owning journal per project. No mirrored inventories or runtime registry. Each borrowed view keeps original identities. Temporary copies serve only the bounded derivations below.
Compatibility: Preserve CLI commands, precedence, examples, planned files, source and installed behavior, statuses, exit codes, both streams, versions, compact and full payloads, all public schemas, docs and external clients. No migration. Switch internal producers, private controls, doubles and consumers together. H-001 stops affected work for renewed architecture and versioning decisions if the domain, relation, option or wire shape cannot represent a required format.
Order Constraints: Establish governing decisions first. Update actual grants, examples, ownership, narrow exports and exact file exceptions before use within each move. Scope async and collection access to needed scheduling paths and typed data to digest work, retaining unrelated necessary uses. Remove obsolete grants. Establish replacement and direct positive, negative, order and failure proof before switching all consumers and retiring the old path in that same change. No dual writer or fallback. Revert the entire local switch on failure. Keep every intermediate tree usable. Finish integrated acceptance before lifecycle closure.
Temporal Surface Closure: Preserve ADR-0010 in full. One discovery and assignment, sorted project IDs, one opening on first use per used binding. Only the first overall project, even empty, can overlap preparation with discovery given inert opening, isolation, paired start and discard and no cancellation. Validate pairing on each opening. Never substitute a later binding. Finish discovery, recovery and preparation before admission. Freeze all admissions before any acquisition. Bind sessions to issuing requests. Drain before restoring sinks or retirement, detach all sessions before independent cleanup, then reconcile, assess and verify original routes. Preserve incomplete local recovery after worker delivery failure.
All-Or-Nothing Failure Boundary: Reject unsupported schema projection before publication. Reject duplicate bindings before opening. Isolate operational opening failure to that binding and admission failure to that project. Keep failed suppliers’ originals. No partial context escapes. Finish fallible work before joint fact and locus publication with no callback between writes. Later failure retains prior commits. Never merge incomplete evidence with tool errors or discard independent violations.
Negative Proof And Fixture Quarantine: Use isolated prepared copies for faults, invalid schema mutations and unauthorized edges. Alternate languages, conflicting relations and their expectations exist only in private composition. Inspect both public entry points and distribution contents. Use the same prepared cases for existing owning checks before and after. Retain existing focused protection before and after, migrating fixture APIs without dropping assertions. Use temporary probes at real owner boundaries for new contrasts, with no permanent hooks, extra scanners or copied expected inventories.
Bounded Recognition Scope: Preserve the generator’s closed direct-rule projection, local path and selector references, supported string, object, array and oneOf shapes, constraints and root validation. Reject unsupported forms before writing. Keep exact format tokens, immutable finite case-closed alphabets and explicit comparison modes. Dart named heads require a rootless authority-free matching scheme and first parsed segment. Preserve grammar and path errors before policy and policy before format errors. No arbitrary schema traversal or syntax inference.
Work Budget And Cost Displacement: At construction capture formats once, prepare once per used binding, discover independently once, combine demands once per requester and never scan the corpus per context for nonmembers. During mutation and replay preserve immediate paths, issue once per eligible request subject to pending sharing, respect D-006 and D-007 limits and recheck every original and hop even after failure. Allow the required whole-ledger verification and full local recovery. Freeze occurrences once, transfer stages once, consume repeats once. No second index for main presence. Queries borrow evidence without native work or index rebuild. Only demanded entry facets project. At cleanup drain issued work, release each scope once, never reacquire or shift work into retry or disposal. D-009 permits only fresh-input reuse. For Uint8List retain pubspec.yaml up to 16 KiB in a 32-entry, 128 KiB pool. Ordinary eligibility is 32 KiB through 2 MiB with a 16 KiB lower bound for .dart_tool/package_config.json and pubspec.lock, 64 entries and 4 MiB total. Match entire private copies by native path and refresh byte hits. Keep at most 128 inventories with 8192 ordered children total and 128 ordinary shortcuts, evict oldest under pressure and bypass oversize. Shortcut only after successful admission at identical native key, project, role, kind, observed and canonical URI and digest, for plain original file or directory observations without corpus root or hops. Bypass aliases and capture. Require separate operation counts for each affected unit outside timing. Under S-001’s latest user decision and D-010, run no per-unit timing or peak-memory benchmarks: one FINAL_ONLY benchmark campaign compares the final integrated result against the revision recorded in the design frontmatter. This contract-specific cadence overrides ADR-0011’s per-change measurement cadence; all other constraints remain binding. Use identical prepared paths, SDK, machine, install mode and cancellation trigger. Observe launch to command entry, acquisition entry to drain and total check separately. Use equivalent temporary boundary timestamps in both builds with operation probes disabled. Record paired spread, median, p95 and peak memory per workload, phase, temperature and mode. Never pool verdicts. Investigate and repeat inconclusive comparisons. H-002 reopens scheduling and lifetimes with traces and paired runs if speed or order would require looser bounds, changed cancellation or skipped route checks.

## Execution Units

### [x] Unit 1: Authorize shared acquisition under one decision

Owner: Architecture maintainers
Boundary: I-002 and I-003, with I-001 responsibility descriptions
Verification Profile: `DOCUMENTATION`
Change: Accept one next-numbered ADR under the catalog procedure. Supersede ADR-0003, ADR-0005, ADR-0006 and ADR-0010 together with reciprocal fields and a single ordered catalog entry. Preserve their constraints, including ADR-0010’s predecessor chain, and allocate D-001, D-003, D-004 and D-006 through D-009. Point AGENTS.md to the successor and permit demonstrated extraction before a second supplier while retaining restrictions on speculative services, registries and embedding. Keep actual paths and implementation state honest as each move lands. Apply I-001 grants with their first consumers. Apply functional, compatibility, architecture and operation-count acceptance conditions at every relevant cutover and again on the integrated tree. The six timing outcomes and their peak-memory observations are FINAL_ONLY: they remain pending until the single final integrated benchmark campaign, never passed or waived by a unit’s completion.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `decision-history` | Four governing decisions | Publish the successor and update catalog | One accepted successor carries every retained constraint and reflects live owners | Compare predecessor obligations to the successor and source owners, including preparation and failure recovery. |
| `contribution-rule` | Current second-supplier prerequisite | Apply working rules to extraction and speculation | Demonstrated sharing allowed now, speculative interfaces still barred | Compare the effective rule and current production owners. |
| `dependency-direction` | Changed owners and exact file grants | Apply policy to actual and forbidden imports at each move | Narrow forward access permitted, all forbidden direct and transitive paths rejected | Inspect actual use and attempted unauthorized edges including analyzer and native resources. |
| `single-cutover` | One existing supplier path per operation | Switch each producer and its consumers in the same compatible change | Only one live route, replacements proven before old path removal, both suppliers work | Cover private and production consumers of queues, target models, inventory complements and registration. |
| `public-parity` | Identical prepared source and installed cases | Run each changed route and the integrated CLI | Exact original streams, status, compact and full output and ordering in each mode | Include valid and invalid examples, planned queries, mixed coverage, package origin and collisions. |
| `shared-operations` | Dart and private inputs for each migrated mechanism | Execute successes and failures through each supplier | Same production implementation for each mechanism, alternate supplier links independently | Link the private control without Dart integration and inspect dispatch in both runs. |
| `independent-verdicts` | One shared scenario with independent observations | Decide acceptance separately for each claim | Every wrong expectation fails alone and every missing observation blocks that claim | Inspect the evidence and decision per claim, including correct output with an exceeded work limit and fast execution with a wrong result. |
| `startup-median` | Each affected workload on the design base and final integrated candidate | FINAL_ONLY: execute startup under paired conditions | No reproducible median slowdown per workload, temperature and mode for startup | Small, large, multi-context, repeated import, serial, error and cancellation separately. Cold and warm, source and installed. Check parity and count operations outside timing. |
| `startup-p95` | Each affected workload on the design base and final integrated candidate | FINAL_ONLY: execute startup under paired conditions | No reproducible p95 slowdown per workload, temperature and mode for startup | Small, large, multi-context, repeated import, serial, error and cancellation separately. Cold and warm, source and installed. Check parity and count operations outside timing. |
| `acquisition-median` | Each affected workload on the design base and final integrated candidate | FINAL_ONLY: execute acquisition under paired conditions | No reproducible median slowdown per workload, temperature and mode for acquisition | Small, large, multi-context, repeated import, serial, error and cancellation separately. Cold and warm, source and installed. Check parity and count operations outside timing. |
| `acquisition-p95` | Each affected workload on the design base and final integrated candidate | FINAL_ONLY: execute acquisition under paired conditions | No reproducible p95 slowdown per workload, temperature and mode for acquisition | Small, large, multi-context, repeated import, serial, error and cancellation separately. Cold and warm, source and installed. Check parity and count operations outside timing. |
| `command-median` | Each affected workload on the design base and final integrated candidate | FINAL_ONLY: execute end-to-end check under paired conditions | No reproducible median slowdown per workload, temperature and mode for end-to-end check | Small, large, multi-context, repeated import, serial, error and cancellation separately. Cold and warm, source and installed. Check parity and count operations outside timing. |
| `command-p95` | Each affected workload on the design base and final integrated candidate | FINAL_ONLY: execute end-to-end check under paired conditions | No reproducible p95 slowdown per workload, temperature and mode for end-to-end check | Small, large, multi-context, repeated import, serial, error and cancellation separately. Cold and warm, source and installed. Check parity and count operations outside timing. |

Depends On: None

### [x] Unit 2: Move selector projection to its consumers

Owner: Policy Loading
Boundary: Schema generator through active formats, admission and placement
Verification Profile: `REFACTOR`
Change: Validate both projections before publishing either. Generate version, minimum project count, root properties, direct shapes with selector roles, paths and exception patterns for Policy Loading. Publish both selector patterns only to Dart. Switch generator inventory, parity and stale checks, dependency-rule admission, policy validation and format constructors together. Delete the Plan derivative and pattern parameter passthrough. Preserve native fallback for private formats. Capture explicit comparison mode with immutable format data. Use active namespace dispatch throughout Plan, examples, CLI and direct rules. Keep section roles, suffixes, manifest and finite case-closed domain supplied by each format. Preserve placement enumeration and all unrelated generated outputs.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `schema-projection` | Supported v4 shape with independently varied selector definitions | Generate the two destinations and consume them | Correct common roles and Dart patterns, no Plan derivative or copied selector expressions | Inspect clean outputs and stale-output detection separately from language admission. |
| `projection-rejection` | One unsupported projection beside a valid control | Render before publishing | Reject the offending form without writing either derivative | Cover reference siblings, unexpected types, unsupported properties and invalid selector definitions. |
| `selector-admission` | Two disjoint active formats and inactive controls | Admit applicable query and direct selectors | Only legal names for the active namespace and role pass without opening a supplier | Vary target-file presence, case and near misses. |
| `specifier-admission` | Named operands and original spelling | Admit queries and examples | Explicit matching heads pass, mismatches give usage_error or invalid_policy at the original example pointer, independent spellings retain literal decisions | Include authority, malformed URI, unrelated and relative literals and an alternate comparison mode. |
| `name-placement` | Bounded alphabet with disjoint peers | Compute possible placements | Exact independently enumerated placement set for each format | Vary affixes, suffix normalization and case near the boundary. |
| `binding-composition` | Mutable input list and mixed projects | Capture once and process reordered projects | One immutable vocabulary and graph in project ID order, duplicates rejected before opening | Derive cross-project edges from independent sources. |
| `composition-isolation` | Private format ID in an otherwise valid policy | Dispatch source and installed public commands | Both return invalid_policy before opening, neither includes a private supplier in production | Use private-only identities and inspect the actual public dispatch and contents. |
| `session-isolation` | Mixed requests with failing or unpaired suppliers | Open, prepare, admit, acquire and detach | ADR-0010 ordering and isolation survive, retained failures do not prevent independent work | One ledger, first-project overlap only, all sessions detached before cleanup. |

Depends On:
- Unit 1 — produces: the successor allocation and contributor authorization; consumed as: authority to transfer schema generator through active formats, admission and placement

### [x] Unit 3: Move language findings to the supplier

Owner: Policy Loading
Boundary: Structure admission through qualified Assessment findings
Verification Profile: `REFACTOR`
Change: Compile the unchanged strict_libraries setting for each declaring format into a detached active option. Pass it through Plan and Inspection to ProjectRequest. Remove shared strict flags, format-specific Plan queries and canonicality defaults. Dart alone selects the constant part or noncanonical finding template, including existing text, code and pointer, using current syntax checks only when enabled. Bind it to the original fact. Replace the language branch in Assessment with application after self and before direct and ordinary checks to surviving local, unresolved and named facts. Migrate private format and request consumers.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `language-eligibility` | Active, disabled, absent and unsupported settings | Qualify retained and withheld syntax facts | Only eligible retained parts and noncanonical operands emit the original finding, including unresolved plus unknown | Compare exact code, text, range, recovery hints and pointer to original expectations for each branch. |
| `finding-order` | Simultaneously applicable diagnostics | Insert findings then render reports | Self precedes supplied finding, followed by direct then applicable ordinary decisions, with original final order | Derive expected events from hand-authored inputs, including both branch types and inactive settings. |

Depends On:
- Unit 2 — produces: format dispatch and comparison modes; consumed as: the captured format carrying option capability

### [x] Unit 4: Replace directive kinds with relation values

Owner: Assessment
Boundary: Dart emission through reconciliation, graph construction and reports
Verification Profile: `REFACTOR`
Change: Replace DirectDirectiveKind in producers, private fixtures and all consumers with immutable nonempty label and graph participation, equal by both fields. Each format assigns one meaning per label. Pass nullable branch explicitly. Dart imports and exports number from zero, both part directions use null and only part_of opts out. Use participation for file and module cycles, reachability and required paths. Keep direct checks independent. Preserve slot and witness order with null ranked as zero and serialize the supplied label and branch. Remove all old enum tests in production logic.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `relation-identity` | Repeated evidence with equal or changed relation fields | Reconcile by locus and branch | Equal values coalesce, differences dispute the slot, consistent meanings per supplier | Hold locus, branch and endpoint fixed. Inject conflicting values only through a private test supplier. |
| `file-cycles` | Sole closing link within one owner | Assess file cycles | Only participating edges close the expected file chain with the original anchor | Vary flags independently of spelling and branch. |
| `module-cycles` | Sole closing link across owners | Assess module cycles | Exactly the hand-drawn participating module chain and original anchor | Vary flags independently of spelling and branch. |
| `reachability` | Unique two-hop route | Traverse eligible edges | Exact local and named reachability and original ordered witnesses | Vary intermediate and terminal edges separately. |
| `required-paths` | Only route to a required dependency | Evaluate missing dependencies | Exactly the unsatisfied requirements for participating paths | Exclude alternate paths and include an independent positive requirement. |
| `direct-accountability` | Prohibited endpoints independent of transitive rules | Toggle only participation | Direct denials and pointers stay identical, including self behavior | Disable transitive rules and include a self-edge control. |
| `public-shape` | Policy and compact and full result samples | Validate public data at the existing boundaries | Unchanged v4 and v6 acceptance including original relation labels and branch constraints | Use independent positive and negative controls, including unrecognized public kinds. |
| `branch-order` | Conditional import and export branches and both part directions | Emit facts, reconcile and rank witnesses | Original zero-based ordinals and null part branches, null compares as zero, same selected originals and wire order | No label interpretation by Assessment. |

Depends On:
- Unit 3 — produces: supplier-selected templates; consumed as: language decisions independent of the retiring enum

### [x] Unit 5: Admit only complete positive memberships

Owner: Assessment
Boundary: Context publication, conflict recovery and assignment
Verification Profile: `REFACTOR`
Change: Construct ordered cells from positive membership alone after descriptor, listing and resource validation. Keep independent corpus and pruning evidence. Remove ContextAdmission.nonmembers, its complement scan and constructor arguments everywhere. Carry recovery text from the binding through the request. Preserve project and context identity, empty-ID quarantine, collision precedence, sticky gaps and candidate indexing. Freeze all project admissions before acquisition. Remove remaining native assumptions and comments across both core modules. Recheck neutrality after every later edit.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `context-admission` | One failed attempt amid healthy contexts | Validate each native transaction | No partial descriptor or membership visible, independent successes intact | Interleave valid and failing contexts in both orders. |
| `membership-reconciliation` | Repeated IDs with competing membership evidence | Freeze and index eligible candidates | Collision dominates gap, empty and collided IDs quarantined, valid members retained with exact completeness and supplied recovery | Include simultaneous collision and gap and an unaffected context. |
| `positive-work` | Fixed positive members and growing independent inventory | Build each admission | Only positive cells built, no complement materialized or scanned | Independent scope and pruning remain intact. |
| `core-independence` | Both core modules after dialect migration | Compose a different private supplier | No Dart-specific semantics, diagnostics, defaults, generated data or native handles remain in either module | Include comments, recovery text, graph eligibility, selector data and placement. Distinguish host imports. |

Depends On:
- Unit 4 — produces: neutral relations after selector and diagnostic migration; consumed as: the remaining core surface for the final language-independence check

### [x] Unit 6: Record facts and attribution together

Owner: Assessment
Boundary: Serial and staged publication through terminal reconciliation
Verification Profile: `REFACTOR`
Change: Bind a recorder to each original cell or private stage. Compute target, position and diagnostics before synchronous joint append. Replace separate registrations in Dart and private suppliers. Only repeats keep loci. Give Assessment typed registration and coverage transitions while suppliers classify native failures. Publish settled buffers once in admission order using original references, release stages and keep serial writes direct. Consume repeats once at terminal assessment after retirement. Preserve earlier facts and distinct unknown and tool channels.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `cell-publication` | Original and staged cell with interrupted operand | Publish and reconcile | One original fact per committed occurrence with inseparable matching locus only on repeats, consumed once | Include ordinary and repeated cells, reverse completion and consumption after retirement. |
| `work-coverage` | Empty and nonempty cell histories | Finish each attempted or skipped analysis | Not attempted stays distinct, clean empty completes, incomplete empty is partial, operational failure is failed before facts and partial after | Use serial and staged work with the same authored results. |
| `partial-publication` | Failure after an arbitrary prefix | Transfer settled results then assess | Committed prefix and order survive exactly, channels distinct and stages released | Track object identity and ordering through final assessment on both paths. |
| `repeat-consumption` | Consistent and conflicting repeated slots | Qualify all cells after retirement | Each group consumed once with correct withheld originals, coverage and disputed entry facets | Preserve original references and delivery order. |

Depends On:
- Unit 4 — produces: relation facts with explicit branch; consumed as: the original recorded and reconciled value
- Unit 5 — produces: validated positive cells; consumed as: the sole identities for staging and repeat attribution

### [x] Unit 7: Combine declaration requests and freeze occurrences once

Owner: Assessment
Boundary: ProjectRequest through declaration consumers
Verification Profile: `REFACTOR`
Change: Combine selected roots then missing structural, main presence and main name roots in order once per requesting project. Replace the Dart demand predicate and merge loop. Dart resolves actual files, optional overrides and path demands in order, releases native text before yields and keeps independent refusals on cancellation. Move the single final grouping to Assessment. Borrow primary collections for main presence in format order and preserve incomplete missing sections, duplicate occurrences, raw and resolved completeness and selection flags.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `declaration-demand` | Selected and overlapping supplemental demands | Acquire declarations | One ordered demand per root, only needed reads and probes, independent refusals preserved | Separate optional overrides and path probes. |
| `declaration-index` | Completed occurrences with overrides and omissions | Freeze once after path resolution | Exact occurrence order, multiplicity and separate flags with borrowed main collections | Include overrides, missing sections and independent source refusals. |
| `freeze-work` | Multiple overlapping selections on one project | Build declaration views | One combined demand and one completed grouping, no duplicate whole-index pass for main or queries | Keep main selection and completeness independent. |

Depends On:
- Unit 1 — produces: the successor allocation and contributor authorization; consumed as: authority to transfer projectrequest through declaration consumers

### [x] Unit 8: Project verified endpoints into shared targets

Owner: Assessment
Boundary: Physical admission and target handoff
Verification Profile: `REFACTOR`
Change: Move completed observation kind and canonical path projection to Observations with native errors classified in Dart. For requested keys only, supply verified namespace and endpoint from SDK, Flutter or package resolution, project the relative path in Observations and distinguish escape from Plan portability failure in Assessment. Return shared local and named successes directly through resolver and directives. Remove duplicate successful models and conversion. Retain logical aliases, builtin versus external identity, unresolved causes and no-attempt part semantics. Release detached target data after assessment.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `physical-admission` | Completed or invalid route observation | Request a canonical path by kind | Only a matching completed kind with valid canonical endpoint yields its native path without extra I/O | Use independent native endpoints, including invalid projections. |
| `entry-projection` | Known targets, unattempted parts and unresolved proof | Project requested facets from verified endpoints | Original base and alias retained with exact relative file, outsideNamespace or nonportablePath, no attempt distinct from unresolved | Cover local, external, builtin, unresolved and no-attempt paths independently. |
| `entry-demand` | Same verified endpoint with changing requested keys | Resolve SDK, Flutter and package entries | One projection per requested eligible occurrence and zero otherwise | Separate failed base proof from failed projection. |

Depends On:
- Unit 6 — produces: joint fact recorder; consumed as: recipient of shared targets and original loci

### [x] Unit 9: Drain a bounded file window in order

Owner: Inspection
Boundary: One window per acquisition in original contexts
Verification Profile: `REFACTOR`
Change: Replace the Dart window with a shared FIFO. Use the measured ListQueue approach with addLast, first.settlement and direct publication of removeFirst. Dart selects eligibility and 128 slots. Admit synchronously in cell zones. At capacity await the head and release the ready prefix before parsing. Drain fully for serial work, context changes and all exits. Yield once per nonempty drain, release parsed state at settlement, then restore sinks and retire only after all issued work drains. Stop issuance on observed cancellation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `ordered-refill` | Blocked head with settled successors and gap | Refill and drain | Admission-ordered ready prefix only on refill, one yield per nonempty drain and none for empty | Observe empty and nonempty drains with E-058 as a control. |
| `window-budget` | Blocked first parse window | Admit files at capacity boundaries | At most 128 occupied cells and no next parse before release | Distinguish live work from retained capacity and exclude measurement probes from timing. |
| `drain-cancellation` | Active window approaching exit or barrier | Cancel, switch contexts or enter serial work | No new issue after observed stop, issued work settles in cell zone before sink restoration or retirement, parsed state released on settlement | Include throwing callbacks, context switches and reentry after session detachment, requiring no new native operations. |
| `head-removal` | Ready head at different occupancies | Release and refill repeatedly | Constant removal work with unchanged remaining entries | Inspect actual queue operations and retained identities through repeated refill and drain separately from timing. |

Depends On:
- Unit 6 — produces: settled stage transfer and direct recording; consumed as: the window publication and serial barriers

### [x] Unit 10: Share immediate and suspended continuations

Owner: Inspection
Boundary: Guarded work in provenance and resolution
Verification Profile: `REFACTOR`
Change: Move immediate results, pending continuations, mapping, iterative fold with early exit and guarded release out of DartProvenanceStep. Switch provenance inputs, packages, resolver and directives including the current batch consumer. Preserve nullable successes, cancellation control flow, stacks and release even on throwing failure handlers. Keep native classifications in Dart.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `guarded-work` | Immediate and delayed computations | Chain and fold guarded operations | Immediate paths return synchronously, suspended paths resume in order, failures preserve classification and each guard releases once | Include a throwing error handler and cancellation. |

Depends On:
- Unit 1 — produces: the successor allocation and contributor authorization; consumed as: authority to transfer guarded work in provenance and resolution

### [x] Unit 11: Settle ordered operand batches

Owner: Inspection
Boundary: Lazy namespace access to recorder callbacks
Verification Profile: `REFACTOR`
Change: Replace the Dart batch loop with shared ordered batches. Dart owns lazy getters, eligibility and barriers. Issue at most 24 operands per batch in order with cancellation checks on both sides of advancement. Always await issued work before ordered delivery. Mark cancellation incomplete, retain successes allowed by the original order and rethrow other failures with original stack at their slot. Stop at synchronous issuance failure after settling earlier slots.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `batch-issuance` | Lazy iterator spanning a batch limit | Advance and issue | At most 24 ordered issues per batch, no getter beyond cancellation boundary | Control advancement independently of completion. |
| `batch-completion` | Out-of-order results with one interrupted slot | Settle then invoke callbacks | All issued settle first, cancellation remains incomplete and other errors surface at their slot with stack and prior prefix | Include synchronous issuance failure and delayed completion. |

Depends On:
- Unit 10 — produces: immediate and pending result channel; consumed as: ordered slot settlement
- Unit 9 — produces: shared window settlement and serial boundary; consumed as: the lifetime enclosing batch delivery

### [x] Unit 12: Share pending reads and dispatch ranked folders

Owner: Inspection
Boundary: Native request admission through deferred execution
Verification Profile: `REFACTOR`
Change: Use separate pending maps by operation with context identity, supplier key and proof owner. Preserve path with URI or sampled presence where used and existing synchronous bypasses. Install before suspension, drop key and empty bucket before cancellation check and native entry. Replace Dart folder dispatch with a per-project timer in the issuing zone, one read per turn, lowest position with stable ties unless the oldest waited 64 turns. Drain all issued reads, retaining no completed answers.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `read-priority` | Competing folder reads at varied ages | Dispatch on timer turns | One per turn, stable lowest position until oldest reaches age 64, reset per project | Use distinguishable positions, admission times and failure sinks. |
| `read-attribution` | Equal-priority reads from distinct zones | Deliver a throwing read | Only the correct issuer receives each result or error | Reverse issuer order and vary the failing read. |
| `concurrent-reads` | Identical and near-identical pending requests | Join before native entry | One native operation per matching pending class, distinct operations otherwise | Use distinct equal-looking contexts and observe every transition through drain. |
| `read-retries` | Reentry, cancellation and failure on the same key | Seal before attempting native work | Key and empty bucket removed before cancellation or entry, cancelled calls suppressed and permitted retries fresh | Trace every key transition and native call. |

Depends On:
- Unit 10 — produces: shared pending result; consumed as: join and retry channel
- Unit 9 — produces: acquisition lifetime; consumed as: scope for read dispatch and drain

### [x] Unit 13: Normalize proven and unresolved origins

Owner: Inspection
Boundary: Per-attempt origin reduction
Verification Profile: `REFACTOR`
Change: Share proven, inapplicable and unresolved outcomes and sorted first-per-key reduction. Preserve optional details on inapplicability. Convert resolver, Pub, Git, SDK, Flutter and unresolved target consumers. Dart keeps evidence sources, precedence, identity, sort keys, joins, classification and recovery. Apply location only after proof and preserve unrelated facts.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `origin-proof` | Known instances with conflicting location clues | Classify before applying location | Exact proven, inapplicable or unresolved outcome, correct target and denials with independent edges intact | Include SDK and Flutter controls and unrelated failures. |
| `cause-normalization` | Repeated supplier causes in competing orders | Reduce by supplier key | Stable sorted unique keys preserving the first detail for each key | Use causes differing in one component each. |

Depends On:
- Unit 8 — produces: shared success and entry facets; consumed as: payload after proof
- Unit 10 — produces: guarded continuations; consumed as: native proof result delivery

### [x] Unit 14: Share configuration witnesses and safe URI rendering

Owner: Inspection
Boundary: Entry-local diagnostic evidence
Verification Profile: `REFACTOR`
Change: Move configuration trace storage and queries from Dart to Inspection. Preserve caller, ordinal, unresolved edges, anchors and read failures. Keep options interpretation and native edge order in Dart. Use only captured data and release on every exit. Delegate safe URI projection from both context and directive diagnostics to Observations. Dart selects the existing scheme sets and fallback.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `trace-lifetime` | Successive entries sharing files | Query and release configuration traces | No query I/O and no retained data across entries | Include release on exceptional exit. |
| `diagnostic-paths` | Tied shortest paths and nested cycles | Select a witness from recorded edges | Shortest native-order path and correct constrained departure, original ordinal and anchor or original unresolved outcome | Include missing anchors, unresolved edges and shared prefixes. |
| `safe-diagnostics` | Untrusted URI components | Render context and directive diagnostics | Only permitted scheme, host, port and path or existing safe fallback for invalid inputs | Use distinct sentinel values per hidden component and both scheme modes. |
| `trace-query-work` | Converging include paths with shared prefixes | Expand captured shortest paths | At most one expansion per established vertex per anchored breadth-first search, no native re-resolution | Retain native ties and departure constraints. |

Depends On:
- Unit 1 — produces: the successor allocation and contributor authorization; consumed as: authority to transfer entry-local diagnostic evidence

### [x] Unit 15: Reuse preparation evidence and bound extraction state

Owner: Observations
Boundary: Invocation capture, extraction derivations and original route replay
Verification Profile: `REFACTOR`
Change: Move capture before journal deduplication and replay into Observations. Keep one outcome and input capture per used invocation binding, including failure. Reapply inputs before returning or rethrowing and release at invocation end. Migrate resources and runtime to one exclusive extraction scope for private byte copies, ordered inventories and ordinary recording shortcuts. Dart chooses eligibility. Reject nested activation without mutation, clear on every exit and keep every original route and hop for independent final verification.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `preparation-replay` | Shared preparation across projects | Capture, reuse and release at invocation exit | Actual inputs captured before deduplication, replay before success or rethrow with no repeated preparation | Include failed and empty preparation, independent suppliers and every original hop. |
| `original-routes` | Original aliases to a shared destination | Verify all original routes after a hop changes | Every route and link checked despite prior failures, distinct failures reported | Include successful and failed suppliers sharing a physical destination. |
| `digest-validity` | Fresh bytes for the same native path | Select a pool and derive digest | Exact fresh equality alone permits eligible reuse, matching independent hashes | Vary first, middle and trailing bytes in both classes. |
| `file-retention` | Independent entry and byte pressure | Insert, hit and replace file copies | Each pool obeys both live limits and oldest eviction with oversized bypass | Use small distinct files and large files to isolate the limiting dimension. |
| `inventory-validity` | Fresh ordered directory entries | Hash a listing | Exact ordered equality required for eligible reuse, correct independent digest | Include empty and repeated listings. |
| `inventory-budget` | Empty and wide inventory pressure | Replace directory snapshots | At most 128 inventories and 8192 children with oldest eviction and oversized bypass | Include replacement with different width and both pressure sequences. |
| `journal-shortcut` | Ordinary originals and near matches | Record a fresh observation | Only a previously admitted exact ordinary match avoids key construction, identical journal and conflicts with capture and aliases fully recorded | Include rejected keys, nonordinary observations and repeated originals. |
| `shortcut-budget` | New and repeated native keys | Retain eligible observations | At most 128 live shortcuts with eviction for new keys at capacity | Vary keys separately from repeated updates. |
| `extraction-scope` | Live derivations and nested attempt | Enter and leave extraction | Reentry rejected without mutation, state released before next extraction on every exit | Repeat identical inputs in consecutive extractions and trace state lifetime. |
| `capture-lifetime` | Failed, unused and repeated bindings | Construct and discard preparation state | One capture per prepared binding, never mixed, discarded at invocation end and fresh next time | Preserve failed supplier routes and independent peers. |
| `cleanup-work` | Failed or cancelled active acquisition | Release private state and reenter | No extra acquisition, rehash, republication or replay during release, original verification remains independent | Keep earlier committed work and original error attribution. |

Depends On:
- Unit 8 — produces: completed observation projection; consumed as: common endpoint for provider observations
- Unit 9 — produces: drained file acquisition; consumed as: safe end of the extraction scope

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `observe-decision-history` | `decision-history` | `MANUAL_INSPECTION` | Decision catalog. Follow the decision catalog in both directions. Require reciprocal history, retained constraints, correct live owners and grants matching actual dependencies. | E-004 lacks the new allocation | One accepted successor carries every retained constraint and reflects live owners | Apply `decision-history` side conditions. Catalog validity alone misses conflicting guidance. | A predecessor still governs the changed behavior. Fail on any missing reciprocal edge, stale owner or omitted obligation even with valid metadata | `NONE` | None | None |
| `observe-contribution-rule` | `contribution-rule` | `MANUAL_INSPECTION` | Contributor entry. Follow the contributor entry for one demonstrated shared mechanism and one speculative registry. Require the distinction in I-002 and a live decision reference. | E-001 blocks early reuse | Demonstrated sharing allowed now, speculative interfaces still barred | Apply `contribution-rule` side conditions. A valid link can point to conflicting guidance. | An obsolete prerequisite still forbids common execution. Fail if either example gets the opposite ruling or successor reference is dead | `NONE` | None | None |
| `observe-dependency-direction` | `dependency-direction` | `TEMPORARY_REPRODUCER` | Private binding and module boundary. Trace actual dependency paths, exercise allowed operations and inject each reverse, native and ungranted edge in isolated copies. Compare direct and transitive diagnostics and exact rule pointers with the root policy. | E-003 lacks shared scheduler and digest grants | Narrow forward access permitted, all forbidden direct and transitive paths rejected | Apply `dependency-direction` side conditions. Module names do not show a transitive bypass. | An indirect analyzer import bypasses policy. Fail on an allowed bypass, missing required access or obsolete exception | `NONE` | None | None |
| `observe-single-cutover` | `single-cutover` | `TEMPORARY_REPRODUCER` | Production ownership transition. Inspect each local diff and call graph and execute both routes per operation with temporary invocation counts before retirement and on the resulting tree. Include all private consumers, generated paths, queues, success targets, complements and separate registration. | E-024 and E-042 retain redundant representations | Only one live route, replacements proven before old path removal, both suppliers work | Apply `single-cutover` side conditions. A final clean build can hide two earlier publishers. | One private caller still uses a retired model. Fail on any old call, uncovered consumer, transient dual publication or premature deletion | `NONE` | None | None |
| `observe-public-parity` | `public-parity` | `RUNTIME` | Public command boundary. Compare source and installed CLI against the recorded base on identical prepared paths. Require matching stdout, stderr, exit status and identical compact and full reports, including branches, errors and recovery text. Compare to independent expected outcomes from the public contract, including invalid policy versus command errors. | E-058 covers one refill workload | Exact original streams, status, compact and full output and ordering in each mode | Apply `public-parity` side conditions. Baseline comparison alone can preserve a bug. | A wire value, status or diagnostic changes. Fail on first differing byte, diagnostic, branch, runtime version or status per entry | `NONE` | None | None |
| `observe-shared-operations` | `shared-operations` | `TEMPORARY_REPRODUCER` | Supplier calls. Run each extracted operation with Dart and a private supplier. Trace execution to the same production owner, including error paths. | E-034 through E-055 describe native owners | Same production implementation for each mechanism, alternate supplier links independently | Apply `shared-operations` side conditions. An accessible export may never run. | Dart keeps a second implementation. Fail on any adapter-local substitute, unused common implementation or Dart integration dependency | `NONE` | None | None |
| `observe-independent-verdicts` | `independent-verdicts` | `MANUAL_INSPECTION` | Acceptance evidence. For each shared scenario, vary one expected outcome at a time with all other inputs fixed. Require its own failure to remain visible and independently decided checks to retain their results. Missing observations must never count as a pass. Withhold one observation at a time. | E-074 measures only one cost | Every wrong expectation fails alone and every missing observation blocks that claim | Apply `independent-verdicts` side conditions. Separate test names can still share one verdict. | A passing aggregate hides a failed check. Fail if wrong output, excess work or absent evidence can inherit another pass | `NONE` | None | None |
| `observe-startup-median` | `startup-median` | `RUNTIME` | FINAL_ONLY: single final integrated campaign, including peak-memory observations; pending until executed. Invocation and acquisition boundaries. Alternate base and candidate on identical machine, SDK, installation and prepared inputs. Isolate startup. Record paired spread and peak memory. Repeat inconclusive differences. | E-074 omits real startup measurements | No reproducible median slowdown per workload, temperature and mode for startup | Apply `startup-median` side conditions. An end-to-end gain can mask a slower phase. | A single startup-median regression disappears in pooled timings. Fail on a slower reproducible median for any single cell even with faster overall throughput, repeat inconclusive pairs | `NONE` | None | None |
| `observe-startup-p95` | `startup-p95` | `RUNTIME` | FINAL_ONLY: single final integrated campaign, including peak-memory observations; pending until executed. Invocation and acquisition boundaries. Alternate base and candidate on identical machine, SDK, installation and prepared inputs. Isolate startup. Record paired spread and peak memory. Repeat inconclusive differences. | E-074 omits real startup measurements | No reproducible p95 slowdown per workload, temperature and mode for startup | Apply `startup-p95` side conditions. An end-to-end gain can mask a slower phase. | A single startup-p95 regression disappears in pooled timings. Fail on a slower reproducible p95 for any single cell even with faster overall throughput, repeat inconclusive pairs | `NONE` | None | None |
| `observe-acquisition-median` | `acquisition-median` | `RUNTIME` | FINAL_ONLY: single final integrated campaign, including peak-memory observations; pending until executed. Invocation and acquisition boundaries. Alternate base and candidate on identical machine, SDK, installation and prepared inputs. Isolate acquisition. Record paired spread and peak memory. Repeat inconclusive differences. | E-074 omits real acquisition measurements | No reproducible median slowdown per workload, temperature and mode for acquisition | Apply `acquisition-median` side conditions. An end-to-end gain can mask a slower phase. | A single acquisition-median regression disappears in pooled timings. Fail on a slower reproducible median for any single cell even with faster overall throughput, repeat inconclusive pairs | `NONE` | None | None |
| `observe-acquisition-p95` | `acquisition-p95` | `RUNTIME` | FINAL_ONLY: single final integrated campaign, including peak-memory observations; pending until executed. Invocation and acquisition boundaries. Alternate base and candidate on identical machine, SDK, installation and prepared inputs. Isolate acquisition. Record paired spread and peak memory. Repeat inconclusive differences. | E-074 omits real acquisition measurements | No reproducible p95 slowdown per workload, temperature and mode for acquisition | Apply `acquisition-p95` side conditions. An end-to-end gain can mask a slower phase. | A single acquisition-p95 regression disappears in pooled timings. Fail on a slower reproducible p95 for any single cell even with faster overall throughput, repeat inconclusive pairs | `NONE` | None | None |
| `observe-command-median` | `command-median` | `RUNTIME` | FINAL_ONLY: single final integrated campaign, including peak-memory observations; pending until executed. Invocation and acquisition boundaries. Alternate base and candidate on identical machine, SDK, installation and prepared inputs. Isolate end-to-end check. Record paired spread and peak memory. Repeat inconclusive differences. | E-074 omits real end-to-end check measurements | No reproducible median slowdown per workload, temperature and mode for end-to-end check | Apply `command-median` side conditions. An end-to-end gain can mask a slower phase. | A single command-median regression disappears in pooled timings. Fail on a slower reproducible median for any single cell even with faster overall throughput, repeat inconclusive pairs | `NONE` | None | None |
| `observe-command-p95` | `command-p95` | `RUNTIME` | FINAL_ONLY: single final integrated campaign, including peak-memory observations; pending until executed. Invocation and acquisition boundaries. Alternate base and candidate on identical machine, SDK, installation and prepared inputs. Isolate end-to-end check. Record paired spread and peak memory. Repeat inconclusive differences. | E-074 omits real end-to-end check measurements | No reproducible p95 slowdown per workload, temperature and mode for end-to-end check | Apply `command-p95` side conditions. An end-to-end gain can mask a slower phase. | A single command-p95 regression disappears in pooled timings. Fail on a slower reproducible p95 for any single cell even with faster overall throughput, repeat inconclusive pairs | `NONE` | None | None |
| `observe-schema-projection` | `schema-projection` | `STRUCTURED_DATA_CHECK` | Contract generation. Change each selector pattern independently in a valid schema copy. Compare generated values and roles to that input and check consumption without the former core output. Detect stale derivatives. | E-016 produces one mixed file | Correct common roles and Dart patterns, no Plan derivative or copied selector expressions | Apply `schema-projection` side conditions. Byte parity alone can reproduce a generator error. | A stale pattern survives outside its owner. Fail on a missing, extra or stale value per destination even when regeneration is deterministic | `UPDATE_EXISTING` | test/contracts/generation_test.dart and test/contracts/json_schema_test.dart | None |
| `observe-projection-rejection` | `projection-rejection` | `STRUCTURED_DATA_CHECK` | Projection boundary. Mutate the direct rule schema one form at a time outside the existing closed projection. Require rejection before publication. Retain supported neighboring controls. | E-016 has no split publish boundary | Reject the offending form without writing either derivative | Apply `projection-rejection` side conditions. Runtime rejection is too late. | An unknown reference silently broadens admission. Fail on acceptance, any changed byte or rejection of the valid neighbor | `UPDATE_EXISTING` | test/contracts/json_schema_test.dart | None |
| `observe-selector-admission` | `selector-admission` | `TEMPORARY_REPRODUCER` | Policy vocabulary. With disjoint formats, compare use and package selectors in queries and direct rules to independently enumerated legal names. Disable each namespace in turn and require rejection. | E-022 passes a schema pattern through Plan | Only legal names for the active namespace and role pass without opening a supplier | Apply `selector-admission` side conditions. Single-format coverage misses cross-admission. | An inactive namespace or unrelated dialect accepts a selector. Fail on any extra or missing admission, cross-dialect acceptance or native opening | `NONE` | None | None |
| `observe-specifier-admission` | `specifier-admission` | `TEMPORARY_REPRODUCER` | Query and example boundaries. Submit matched and mismatched heads at both entries. Compare precedence, status, pointer and original literal against E-010. | E-019 imposes one URI comparison | Explicit matching heads pass, mismatches give usage_error or invalid_policy at the original example pointer, independent spellings retain literal decisions | Apply `specifier-admission` side conditions. Selector validity cannot establish URI consistency. | A mismatch bypasses a query or example. Fail on different precedence, location, untouched literal changing or alternate mode using the Dart rule | `NONE` | None | None |
| `observe-name-placement` | `name-placement` | `TEMPORARY_REPRODUCER` | Placement inference. Enumerate a small bounded domain for each of two disjoint alphabets. Compare actual possible placements with independently substituted names and complete directory data. | E-032 uses format data but does not establish parity across the change | Exact independently enumerated placement set for each format | Apply `name-placement` side conditions. A few legal names miss folded bounds. | A foreign name yields a false placement witness. Fail on a missing folded witness or any impossible name | `NONE` | None | None |
| `observe-binding-composition` | `binding-composition` | `TEST` | Binding capture. Vary project order and mutate the input collection after capture. Require original formats, one graph across providers and duplicate identity rejection before opening. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-060 predates split projections | One immutable vocabulary and graph in project ID order, duplicates rejected before opening | Apply `binding-composition` side conditions. Per-project reports hide partitioning. | Formats diverge between validation and acquisition. Fail on divergent format identity, missing cross edge or opener invoked for duplicates | `UPDATE_EXISTING` | test/inspection/adapter_boundary_test.dart and existing binding fixtures in test/inspection/ and test/plan/ | None |
| `observe-composition-isolation` | `composition-isolation` | `TEMPORARY_REPRODUCER` | CLI composition. Submit an alternate ID at source and installed public entry points. Require invalid policy before opening and no test supplier in either distribution. | E-057 exercises private dispatch only | Both return invalid_policy before opening, neither includes a private supplier in production | Apply `composition-isolation` side conditions. Private success misses accidental registration. | A fixture leaks through public composition. Fail on any private registration, payload, opener or status mismatch | `NONE` | None | None |
| `observe-session-isolation` | `session-isolation` | `TEMPORARY_REPRODUCER` | Binding capture. Trace one opening at first use per used ID. Swap empty, capable and incapable first projects, cancel, break pairing, return a foreign session, fail opening, admission and disposal separately. Observe every original, recovery, barrier, unaffected admission and cleanup against ADR-0010. | E-009 precedes the new format and acquisition boundaries | ADR-0010 ordering and isolation survive, retained failures do not prevent independent work | Apply `session-isolation` side conditions. Final status hides late callbacks or lost inputs. | A later binding prepares during discovery. Fail on extra opening, wrong preparation, admission before recovery, invalid issuer accepted or late callback | `NONE` | None | None |
| `observe-language-eligibility` | `language-eligibility` | `TEST` | Qualified findings. Activate and disable strict rules on each part direction and noncanonical local and named operands. For retained unresolved references require the applicable language finding alongside the unknown. Expect none for canonical imports, withheld facts or unsupported formats. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-026 chooses the diagnostic inside core | Only eligible retained parts and noncanonical operands emit the original finding, including unresolved plus unknown | Apply `language-eligibility` side conditions. An incomplete status hides lost findings. | An unknown target suppresses a valid syntax finding. Fail on wrong option at request, missing, extra or altered finding | `UPDATE_EXISTING` | test/inspection/adapter_boundary_test.dart | None |
| `observe-finding-order` | `finding-order` | `TEMPORARY_REPRODUCER` | Assessment and report. Force simultaneous self, language and forbidden findings locally and language, direct and ordinary findings on a named target. Compare each applicable insertion sequence to D-003 and final report order to the base. | E-026 predates detached templates | Self precedes supplied finding, followed by direct then applicable ordinary decisions, with original final order | Apply `finding-order` side conditions. Sorted reports conceal admission order. | A language finding moves behind a direct denial. Fail on first differing insertion or final position even when sorted sets agree | `NONE` | None | None |
| `observe-relation-identity` | `relation-identity` | `TEST` | Reconciliation. Use equal fresh values and change each field independently in repeated observations. Compare retained and disputed slots with known equality. Verify each real supplier uses a consistent flag per label. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-023 has no independent flag | Equal values coalesce, differences dispute the slot, consistent meanings per supplier | Apply `relation-identity` side conditions. Equal serialized labels conceal differing meaning. | Fresh equal values disagree or different graph flags compare equal. Fail on retained conflicting slots, disagreement for fresh equals or inconsistent production meaning | `UPDATE_EXISTING` | test/inspection/assignment_test.dart and test/inspection/adapter_boundary_test.dart | None |
| `observe-file-cycles` | `file-cycles` | `TEST` | Qualified relation boundary. Use a private participating part_of and differently named excluded null-branch link as sole closing edges within a module. Compare exact file chain and anchored locations with a hand-drawn graph and Dart part pairs. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-029 hard-codes part_of | Only participating edges close the expected file chain with the original anchor | Apply `file-cycles` side conditions. Module diagnostics cannot establish file edges. | A same-owner reverse edge closes a cycle. Fail on missing or extra same-owner cycle or wrong edge witness | `UPDATE_EXISTING` | test/inspection/adapter_boundary_test.dart | None |
| `observe-module-cycles` | `module-cycles` | `TEST` | Qualified relation boundary. Close a cross-owner loop with a private participating part_of then a differently named excluded null-branch link. Compare exact module chain and locations to manual traversal and Dart part controls. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-031 uses the enum | Exactly the hand-drawn participating module chain and original anchor | Apply `module-cycles` side conditions. File diagnostics cannot establish module edges. | A valid cross-owner edge is lost. Fail on missing or extra cross-owner cycle or wrong witness | `UPDATE_EXISTING` | test/inspection/adapter_boundary_test.dart | None |
| `observe-reachability` | `reachability` | `TEMPORARY_REPRODUCER` | Path evaluation. Use A-004 edge controls on a unique two-hop path. Compare reachable local and named terminals to manual traversal. | E-030 branches by kind | Exact local and named reachability and original ordered witnesses | Apply `reachability` side conditions. Cycle evidence misses acyclic paths. | A reverse link connects an otherwise unreachable target. Fail on any extra terminal, lost path or misranked witness | `NONE` | None | None |
| `observe-required-paths` | `required-paths` | `TEMPORARY_REPRODUCER` | Missing dependency evaluation. Make the only route to a required dependency pass through each A-004 control. Compare missing requirements to hand-enumerated permitted routes. | E-070 shares the current enum-filtered graph | Exactly the unsatisfied requirements for participating paths | Apply `required-paths` side conditions. An unrelated reachable path can mask a defect. | An excluded link satisfies a requirement. Fail if an excluded link satisfies a requirement or the positive control disappears | `NONE` | None | None |
| `observe-direct-accountability` | `direct-accountability` | `TEMPORARY_REPRODUCER` | Direct checks. For identical prohibited endpoints toggle graph participation only. Require identical direct decisions and rule pointers on the supplied facts. | E-027 has no arbitrary participation control | Direct denials and pointers stay identical, including self behavior | Apply `direct-accountability` side conditions. Transitive failure can masquerade as direct denial. | A reverse relation evades an explicit ban. Fail on any changed direct result or pointer | `NONE` | None | None |
| `observe-public-shape` | `public-shape` | `STRUCTURED_DATA_CHECK` | Public schemas. Validate accepted and rejected policy samples and emitted compact and full reports against the unchanged schema versions. Check nullable and numbered branch cases against E-014 where present. | E-014 cannot compare new producer data yet | Unchanged v4 and v6 acceptance including original relation labels and branch constraints | Apply `public-shape` side conditions. Comparison alone can reproduce a baseline defect. | Both binaries produce the same invalid shape. Fail on any invalid positive, accepted negative or version drift | `NONE` | None | None |
| `observe-branch-order` | `branch-order` | `TEMPORARY_REPRODUCER` | Reconciliation. Compare original spans, ordinals, anchors, serialized values and witness order with hand-ordered local and named ties. Include null versus zero in private slots. | E-023 derives branch from the enum | Original zero-based ordinals and null part branches, null compares as zero, same selected originals and wire order | Apply `branch-order` side conditions. Schema validity permits a different numbered branch. | Every numbered branch becomes zero. Fail on wrong original, changed ordering, missing branch or coerced null | `NONE` | None | None |
| `observe-context-admission` | `context-admission` | `TEMPORARY_REPRODUCER` | Admission boundary. Fault descriptor, listing and membership acquisition separately. Watch every admission and require zero members from the failed attempt with all independent successes preserved. | E-034 still builds complements | No partial descriptor or membership visible, independent successes intact | Apply `context-admission` side conditions. Final counts hide temporary exposure. | Partial inventory leaks a member after a listing failure. Fail on the first transient leaked member or lost healthy context | `NONE` | None | None |
| `observe-membership-reconciliation` | `membership-reconciliation` | `TEST` | Context indexing. Submit descriptor conflicts, membership gaps, foreign cells, empty and repeated IDs. Compare eligible members, candidate sets, completeness and diagnostics with E-025 in both orders. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-025 embeds analyzer hints | Collision dominates gap, empty and collided IDs quarantined, valid members retained with exact completeness and supplied recovery | Apply `membership-reconciliation` side conditions. Row counts miss wrong membership. | A descriptor collision is treated as a membership gap. Fail on wrong indexed identity, diagnostic precedence, count, hint or completeness | `UPDATE_EXISTING` | test/inspection/assignment_test.dart and existing context fixtures in test/inspection/ and test/parallel_inspection_test.dart | None |
| `observe-positive-work` | `positive-work` | `TEMPORARY_REPRODUCER` | Admission boundary. Count traversals and allocations during context construction with fixed positives and increasing unrelated files. Exclude independent corpus discovery. | E-034 filters expected files per context | Only positive cells built, no complement materialized or scanned | Apply `positive-work` side conditions. A final candidate set hides the complement scan. | Each context scans all negative candidates. Fail if tracked expected-file visits grow for complement construction or a negative list survives | `NONE` | None | None |
| `observe-core-independence` | `core-independence` | `TEMPORARY_REPRODUCER` | Core ownership. Inspect all production sources and generated data under both core roots. Trace every default, semantic comparison and message to its input. Link and run a non-Dart private control without modifying core. | E-016, E-025 and E-026 embed dialect data | No Dart-specific semantics, diagnostics, defaults, generated data or native handles remain in either module | Apply `core-independence` side conditions. Text search misses hidden aliases. | A shared default infers the language. Fail on any condition derived from language identity or required core edit | `NONE` | None | None |
| `observe-cell-publication` | `cell-publication` | `TEST` | Cell recording and reconciliation. Interrupt before and after each operand and during settlement in serial and staged work. Observe every visible append, object identity, original position, branch, transfers and consumption. Require exactly one matching attribution on repeats, none on ordinary cells and no observable half-append. Adapt existing coverage in place and exercise new contrasts only in temporary copies. | E-039 makes two calls | One original fact per committed occurrence with inseparable matching locus only on repeats, consumed once | Apply `cell-publication` side conditions. Equal rows can hide different instances. | An occurrence is visible without its original position. Fail on any observable half-write, different identity, wrong locus or duplicate consumption | `UPDATE_EXISTING` | test/inspection/assignment_test.dart and test/inspection/adapter_boundary_test.dart | None |
| `observe-work-coverage` | `work-coverage` | `TEMPORARY_REPRODUCER` | Cell coverage. Observe original and staged transitions under no attempt, clean empty, incomplete empty, first failure and later failure. Compare each final state to D-004. | E-038 makes coverage an adapter decision | Not attempted stays distinct, clean empty completes, incomplete empty is partial, operational failure is failed before facts and partial after | Apply `work-coverage` side conditions. Edge count cannot distinguish empty outcomes. | An empty successful analysis looks failed. Fail on the first differing transition or final state | `NONE` | None | None |
| `observe-partial-publication` | `partial-publication` | `TEMPORARY_REPRODUCER` | Publication lifetime. Interrupt each operand boundary and settlement. Require exactly the committed prefix, original unknowns and tool errors in their separate channels, and release of staged buffers after transfer. | E-037 has parallel publication paths | Committed prefix and order survive exactly, channels distinct and stages released | Apply `partial-publication` side conditions. Failure status hides lost facts. | An exception discards a known violation. Fail on missing retained violation, duplicate, wrong channel or live stage after transfer | `NONE` | None | None |
| `observe-repeat-consumption` | `repeat-consumption` | `TEMPORARY_REPRODUCER` | Cell recording and reconciliation. Track takes by original group and compare positive, unresolved, contradictory and disputed-facet slots to hand-derived withholding sets, including a contradiction after another. | E-028 consumes separately registered loci | Each group consumed once with correct withheld originals, coverage and disputed entry facets | Apply `repeat-consumption` side conditions. Final counts cannot establish identity or consumption count. | The first contradiction stops later evaluation. Fail on a second pass, dropped later contradiction or disputed facet erasing an agreed endpoint | `NONE` | None | None |
| `observe-declaration-demand` | `declaration-demand` | `TEMPORARY_REPRODUCER` | Project request and declaration index. Enumerate demanded native files and target probes independently. Trace order and multiplicity for empty, overlapping, cancelled and refused demands. Require no extra reads and no native text retained across yields. | E-052 merges in Dart after a separate predicate | One ordered demand per root, only needed reads and probes, independent refusals preserved | Apply `declaration-demand` side conditions. Result names mask extra work. | Overlapping demand rereads a manifest. Fail on extra read, wrong sequence, lost refusal or text crossing a yield | `NONE` | None | None |
| `observe-declaration-index` | `declaration-index` | `TEMPORARY_REPRODUCER` | Frozen declarations. Compare each section and name to hand-counted occurrences and completeness flags. Require shared identity for existing primary collections in the main view. | E-053 freezes inside Dart | Exact occurrence order, multiplicity and separate flags with borrowed main collections | Apply `declaration-index` side conditions. Name sets hide multiplicity. | Duplicate names disappear or main presence copies the index. Fail on repeated grouping, changed flag, missing occurrence or copied primary collection | `NONE` | None | None |
| `observe-freeze-work` | `freeze-work` | `TEMPORARY_REPRODUCER` | Frozen declarations. Count demand creation, occurrence visits and view identities during construction, freeze and repeated lookups. Distinguish native parsing from secondary grouping. | E-053 has no shared freeze owner | One combined demand and one completed grouping, no duplicate whole-index pass for main or queries | Apply `freeze-work` side conditions. Content equality hides a rebuilt index. | Main views rebuild on read. Fail on a repeated fold, rebuilt view or extra native read | `NONE` | None | None |
| `observe-physical-admission` | `physical-admission` | `TEMPORARY_REPRODUCER` | Observation endpoint. Provide known file, directory, absent and missing-canonical observations. Require only matching completed kinds with a canonical endpoint to return the expected native path. Compare plain and encoded routes. | E-069 has provider-local projection | Only a matching completed kind with valid canonical endpoint yields its native path without extra I/O | Apply `physical-admission` side conditions. Spelling alone cannot prove kind. | A wrong-kind input acquires a canonical file target. Fail on wrong acceptance, wrong decoded path, extra operation or changed failure mapping | `NONE` | None | None |
| `observe-entry-projection` | `entry-projection` | `TEMPORARY_REPRODUCER` | Target handoff. Compare canonical entry, namespace escape and nonportable spelling against independent physical targets. Inspect base identity, precise reason. | E-042 duplicates successes | Original base and alias retained with exact relative file, outsideNamespace or nonportablePath, no attempt distinct from unresolved | Apply `entry-projection` side conditions. A denied result alone hides the reason. | An outside path is collapsed into an unresolved package. Fail on lost identity, altered classification or incorrect facet reason | `NONE` | None | None |
| `observe-entry-demand` | `entry-demand` | `TEMPORARY_REPRODUCER` | Entry demand. Trace projection attempts while varying requested keys with identical verified endpoints. Require one per demanded eligible occurrence and none for unrequested keys. | E-045 gates inside supplier code | One projection per requested eligible occurrence and zero otherwise | Apply `entry-demand` side conditions. Equivalent final targets hide wasted work. | All endpoints undergo projection. Fail on any extra or missing projection including after failed proof | `NONE` | None | None |
| `observe-ordered-refill` | `ordered-refill` | `TEMPORARY_REPRODUCER` | File window. Hold the oldest cell and settle successors in reverse order with a gap. Compare publication and yield events with D-006 at each refill and through final release. | E-037 uses a local drain | Admission-ordered ready prefix only on refill, one yield per nonempty drain and none for empty | Apply `ordered-refill` side conditions. A sorted report masks early exposure. | Refill overtakes the head. Fail on early successor, skipped prefix or wrong yield count | `NONE` | None | None |
| `observe-window-budget` | `window-budget` | `TEMPORARY_REPRODUCER` | Acquisition capacity. Count occupied slots at every parse and release around 127, 128, 129 and several windows. Block the head and require no overflow or next parse at capacity. | E-036 has no shared capacity accounting | At most 128 occupied cells and no next parse before release | Apply `window-budget` side conditions. Final memory cannot show excess work. | The next parse starts before space exists. Fail on any parse while full or live occupancy over 128 | `NONE` | None | None |
| `observe-drain-cancellation` | `drain-cancellation` | `TEMPORARY_REPRODUCER` | Session lifetime. Cancel during parsing, settlement and serial transitions. Trace issue, zone, parsed-state release, serial entry, sink restoration and retirement. Require D-006 ordering on every exit and no new work after observed cancellation. | E-036 binds barriers to Dart | No new issue after observed stop, issued work settles in cell zone before sink restoration or retirement, parsed state released on settlement | Apply `drain-cancellation` side conditions. Normal exit misses early return. | A callback uses a retired context. Fail on late native operation, wrong zone, retained parse, premature serial entry, restore or retirement | `NONE` | None | None |
| `observe-head-removal` | `head-removal` | `TEMPORARY_REPRODUCER` | Window storage. Compare work per head removal at several occupancies with identical ready heads. Require constant-time release without moving the remaining entries. | E-037 shifts the suffix | Constant removal work with unchanged remaining entries | Apply `head-removal` side conditions. Throughput can hide a linear shift at small widths. | A refill shifts the retained suffix. Fail on suffix movement or removal work increasing with occupancy | `NONE` | None | None |
| `observe-guarded-work` | `guarded-work` | `TEMPORARY_REPRODUCER` | Continuation boundary. Trace return, next event turn, failure handling and release for immediate and suspended successes and failures. Require no suspension on immediate paths and exactly one release on every path. | E-046 offers only Dart continuations | Immediate paths return synchronously, suspended paths resume in order, failures preserve classification and each guard releases once | Apply `guarded-work` side conditions. Timing hides extra async boundaries. | A synchronous return acquires an extra suspension or skips release. Fail on an extra turn, skipped or repeated release, lost stack or continued fold after stop | `NONE` | None | None |
| `observe-batch-issuance` | `batch-issuance` | `TEMPORARY_REPRODUCER` | Operand scheduling. Trace getter access and issue for 23, 24 and 25 operands. Cancel before and after advancing. Require the D-007 stop point at every turn. | E-041 issues in the native loop | At most 24 ordered issues per batch, no getter beyond cancellation boundary | Apply `batch-issuance` side conditions. Final unknown counts hide speculative input reads. | An extra operand is accessed. Fail on early getter, extra issue or missed cancellation check | `NONE` | None | None |
| `observe-batch-completion` | `batch-completion` | `TEMPORARY_REPRODUCER` | Batch delivery. Resolve children out of order, cancel or fail each slot. Require settlement of all issued work and compare published prefix, incomplete state, thrown position and stack with D-007. | E-041 has no shared delivery path | All issued settle first, cancellation remains incomplete and other errors surface at their slot with stack and prior prefix | Apply `batch-completion` side conditions. Issued count cannot prove delivery. | A later success crosses a thrown callback. Fail on early callback, lost prefix, crossed throw or altered stack | `NONE` | None | None |
| `observe-read-priority` | `read-priority` | `TEMPORARY_REPRODUCER` | Read dispatch. Keep adding lower positions and equal ties. Observe every timer dispatch, including throws. Compare turns around age 64 with the independent D-007 rule. Check project reset. | E-035 ranks privately | One per turn, stable lowest position until oldest reaches age 64, reset per project | Apply `read-priority` side conditions. Total throughput hides starvation. | A deep read starves. Fail on any different turn, winner or inherited age | `NONE` | None | None |
| `observe-read-attribution` | `read-attribution` | `TEMPORARY_REPRODUCER` | Dispatch context. Interleave distinct zones with identical priorities and throw in one read. Check every completion and sink against the original issuer. | E-035 captures a Dart-local zone | Only the correct issuer receives each result or error | Apply `read-attribution` side conditions. The global error count still matches. | A timer delivers failure to a sibling cell. Fail on any sibling delivery or incorrect sink | `NONE` | None | None |
| `observe-concurrent-reads` | `concurrent-reads` | `TEMPORARY_REPRODUCER` | Read admission. Hold native entry, issue simultaneous matches, then vary each key dimension independently. Require one native call per pending class and distinct calls across classes. Vary operation, context identity, path, URI, sampled presence and proof owner. Compare native bypass and queued cases with IOOverrides absent on the real overlap path. | E-043 partitions by native context | One native operation per matching pending class, distinct operations otherwise | Apply `concurrent-reads` side conditions. Same bytes hide duplicate reads. | Equal-looking contexts share a result. Fail on any merged unequal class, duplicate native call or joined bypass | `NONE` | None | None |
| `observe-read-retries` | `read-retries` | `TEMPORARY_REPRODUCER` | Read lifetime. Reenter synchronously at native entry and retry after failure or delivered cancellation with unchanged inputs. Require key removal first, no cancelled native call, fresh permitted retry and empty buckets after drain. | E-043 removes within Dart | Key and empty bucket removed before cancellation or entry, cancelled calls suppressed and permitted retries fresh | Apply `read-retries` side conditions. Identical bytes conceal reuse. | Reentry receives stale work. Fail on stale future, cancelled I/O, unreleased bucket or delayed removal | `NONE` | None | None |
| `observe-origin-proof` | `origin-proof` | `TEMPORARY_REPRODUCER` | Origin handoff. Place a hosted instance inside and a path instance outside the repository. Vary manifest, mapping and lock independently. Check all three proof states, target, independent edges and resulting denials against known instances. | E-044 is bound to Dart origins | Exact proven, inapplicable or unresolved outcome, correct target and denials with independent edges intact | Apply `origin-proof` side conditions. Spelling does not identify the installed instance. | A failed join becomes a local fallback. Fail on fallback, conflated proof state, changed precedence or lost unrelated edge | `NONE` | None | None |
| `observe-cause-normalization` | `cause-normalization` | `TEMPORARY_REPRODUCER` | Proof reduction. Submit duplicate and distinct causes in reverse and forward order. Compare retained reasons to independently sorted unique supplier keys. | E-044 normalizes in Dart | Stable sorted unique keys preserving the first detail for each key | Apply `cause-normalization` side conditions. A single reason hides duplicate handling. | Provider order alters diagnostics. Fail on wrong order, duplicate, missing cause or substituted detail | `NONE` | None | None |
| `observe-trace-lifetime` | `trace-lifetime` | `TEMPORARY_REPRODUCER` | Configuration trace. Use successive entries sharing paths with opposite edges. Monitor all query reads and retained edges, texts and failures. Expect zero new reads and no state crossing the entry boundary. | E-054 uses a native trace | No query I/O and no retained data across entries | Apply `trace-lifetime` side conditions. Equal witnesses can hide stale data. | The next entry inherits an earlier cycle. Fail on one read or a surviving edge, text or failure | `NONE` | None | None |
| `observe-diagnostic-paths` | `diagnostic-paths` | `TEMPORARY_REPRODUCER` | Configuration witnesses. Compare shortest paths and departure-constrained cycles to hand-enumerated routes for tied edges and nested cycles. Reverse native order. | E-054 is adapter-specific | Shortest native-order path and correct constrained departure, original ordinal and anchor or original unresolved outcome | Apply `diagnostic-paths` side conditions. Cycle presence misses the witness. | A diagnostic selects the wrong cycle departure. Fail on first different edge, anchor, read failure or missing departure | `NONE` | None | None |
| `observe-safe-diagnostics` | `safe-diagnostics` | `TEMPORARY_REPRODUCER` | Diagnostic projection. Feed allowed and rejected schemes, credentials, query, fragment, control characters, malformed ports and lengths 4095 through 4097. Inspect all emitted messages and hints for expected safe paths or fallback and absence of secrets. | E-055 embeds the scheme set | Only permitted scheme, host, port and path or existing safe fallback for invalid inputs | Apply `safe-diagnostics` side conditions. A valid URI sample misses lazy parse failures. | A malformed URI leaks credentials or throws. Fail on any leaked sentinel, exception or changed safe value | `NONE` | None | None |
| `observe-trace-query-work` | `trace-query-work` | `TEMPORARY_REPRODUCER` | Configuration trace. Record per-search expansion identities, queries and provider calls on a diamond and nested cycles, distinguishing separate anchors and cycle searches. | E-054 bounds local search only | At most one expansion per established vertex per anchored breadth-first search, no native re-resolution | Apply `trace-query-work` side conditions. Shortest length can mask repeated expansion. | A shared prefix is expanded twice. Fail on repeated vertex expansion in one search or any query-time native call | `NONE` | None | None |
| `observe-preparation-replay` | `preparation-replay` | `TEMPORARY_REPRODUCER` | Preparation. Trace capture, deduplication, reuse, errors and cleanup across two projects per binding and a fresh invocation. Require one preparation per used binding, capture before deduplication, delivery before rethrow and fresh work next invocation. | E-051 is tied to DartRuntime | Actual inputs captured before deduplication, replay before success or rethrow with no repeated preparation | Apply `preparation-replay` side conditions. An error alone cannot prove delivery. | A failed first supplier hides an input already recorded elsewhere. Fail on missing hop, wrong event order, duplicate launch or cross-invocation reuse | `NONE` | None | None |
| `observe-original-routes` | `original-routes` | `TEMPORARY_REPRODUCER` | Final verification. Keep the original destination intact, change a link hop after capture and compare every attempted verification and failure with known routes. Require continued checks after failure. | E-005 cannot establish completeness of moved capture | Every route and link checked despite prior failures, distinct failures reported | Apply `original-routes` side conditions. Destination hashes can remain equal. | Retargeting escapes detection. Fail on missing attempt or failure even when destination hash matches | `NONE` | None | None |
| `observe-digest-validity` | `digest-validity` | `TEMPORARY_REPRODUCER` | Digest derivation. Observe fresh reads and compare with independent hashing. Require reuse on unchanged eligible inputs and recomputation on any changed byte. Probe below, at and above every class threshold and mutate the caller buffer after retention. | E-047 holds provider-local copies | Exact fresh equality alone permits eligible reuse, matching independent hashes | Apply `digest-validity` side conditions. Length and timestamps can match. | Same-size changes produce stale hashes. Fail on missing physical read, wrong threshold, stale bytes or needless recomputation on eligible hit | `NONE` | None | None |
| `observe-file-retention` | `file-retention` | `TEMPORARY_REPRODUCER` | Byte storage. Drive each pool separately below, at and above both D-009 bounds. Track all retained bytes, entry counts and victims at each mutation. Require oldest eviction and oversized bypass. | E-047 bounds only current caches | Each pool obeys both live limits and oldest eviction with oversized bypass | Apply `file-retention` side conditions. Final totals miss temporary peaks. | Entry eviction ignores byte pressure. Fail on any transient excess, wrong victim or oversized retention | `NONE` | None | None |
| `observe-inventory-validity` | `inventory-validity` | `TEMPORARY_REPRODUCER` | Inventory derivation. Compare each fresh listing and derived value with independent ordered entries. Vary path, order and kind separately. Require reuse only for exact matches. | E-048 compares inside the provider | Exact ordered equality required for eligible reuse, correct independent digest | Apply `inventory-validity` side conditions. File count can stay constant. | A changed child kind yields the previous hash. Fail on skipped listing, false hit, missed eligible reuse or wrong hash | `NONE` | None | None |
| `observe-inventory-budget` | `inventory-budget` | `TEMPORARY_REPRODUCER` | Inventory storage. Observe live inventories and child counts on every replacement near each D-009 bound. Check oversized bypass and oldest eviction independently. | E-048 lacks shared accounting | At most 128 inventories and 8192 children with oldest eviction and oversized bypass | Apply `inventory-budget` side conditions. Memory at exit hides over-retention. | Many empty directories or one wide listing defeat retention bounds. Fail on either peak, stale width, wrong victim or retained oversize | `NONE` | None | None |
| `observe-journal-shortcut` | `journal-shortcut` | `TEMPORARY_REPRODUCER` | Observation admission. Vary each D-009 identity component and eligibility condition after one admitted observation. Compare journal and conflicts to independent uncached recording. Require alias and capture bypass. | E-050 bypasses privately | Only a previously admitted exact ordinary match avoids key construction, identical journal and conflicts with capture and aliases fully recorded | Apply `journal-shortcut` side conditions. A matching hash cannot prove identity. | A distinct role disappears from replay. Fail on incorrect shortcut hit or miss, altered journal, lost conflict or missing capture | `NONE` | None | None |
| `observe-shortcut-budget` | `shortcut-budget` | `TEMPORARY_REPRODUCER` | Shortcut storage. Measure the live shortcut population on each update below, at and over the D-009 ordinary limit. Require eviction on new keys at capacity. | E-048 retains in Dart | At most 128 live shortcuts with eviction for new keys at capacity | Apply `shortcut-budget` side conditions. Journal length measures different state. | Distinct observations accumulate indefinitely. Fail on transient overflow, wrong eviction or growth on same-key update | `NONE` | None | None |
| `observe-extraction-scope` | `extraction-scope` | `TEMPORARY_REPRODUCER` | Extraction boundary. Attempt reentry during extraction. Require rejection without mutation and observe release after success, cancellation and failure before the next extraction. | E-049 has native lifetime | Reentry rejected without mutation, state released before next extraction on every exit | Apply `extraction-scope` side conditions. Correct values can survive stale state. | Nested activation replaces live caches. Fail on changed live identity, stale retention or reuse across extractions | `NONE` | None | None |
| `observe-capture-lifetime` | `capture-lifetime` | `TEMPORARY_REPRODUCER` | Preparation. Track capture identities, launch counts and retained routes across binding disposal, early discard and a new invocation including an unopened peer. | E-051 uses private preparation fields | One capture per prepared binding, never mixed, discarded at invocation end and fresh next time | Apply `capture-lifetime` side conditions. Equal errors can be stale. | Another invocation reuses a failure. Fail on unused work, shared unrelated inputs or retained previous capture | `NONE` | None | None |
| `observe-cleanup-work` | `cleanup-work` | `TEMPORARY_REPRODUCER` | Extraction boundary. Trace native calls, derived work, releases and ledger replay separately through failed and cancelled exits and reentry. | E-049 covers a local cleanup block | No extra acquisition, rehash, republication or replay during release, original verification remains independent | Apply `cleanup-work` side conditions. A clean subsequent result can hide work on exit. | Disposal repeats verification. Fail on extra work during cleanup, surviving pending operation or skipped mandatory replay | `NONE` | None | None |

## Permanent Artifact Admissions

None

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Repository root for all commands, before inspection | Supported external SDK, explicit prepared PUB_CACHE with pinned collection and archive hash, `dart --suppress-analytics pub get --enforce-lockfile`. Prepare applicable Git and Flutter fixtures per tool/ci/README.md | Lock honored, paths, SDK, host and opt-ins recorded |
| Owner verification | Every changed owner and direct consumer | Run focused suites before and after each change including Plan, Policy Loading, Inspection, assignment, lifecycle, binding, declaration, CLI query, generator and schema controls as applicable. Compare independent files, edges, gaps and attribution through a real command | Each retained guarantee passes separately, including known violations alongside incomplete evidence |
| Source analysis | Whole package | `dart --suppress-analytics analyze` | Exit 0 |
| DCM rules | Whole package | `dcm analyze . --no-analytics` | Clean under existing rules |
| DCM metrics | Stable full repository | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Complete scan, complete true and exit 0 without weakened thresholds |
| Source suite | Package | `dart --suppress-analytics test` | Exit 0 with fixture and platform coverage stated |
| Generation | Both new destinations and unchanged public derivatives | `dart run tool/validation/generate_contracts.dart` in an isolated copy then `dart run tool/validation/generate_contracts.dart --check` on candidate | Exact regeneration and clean check, no obsolete file or unrelated drift |
| Conformance | Contract inventory and behavior | `dart --suppress-analytics run contracts/run_tests.dart` | Inventory and finite checks both succeed |
| Native resolution | Prepared projects | `dart test test/dart*_test.dart` and independent compiler-input traces | Membership, parts, origins, conditional getters, negative probes and observed inventories match. Stop dependent work on a trace gap |
| Physical observations | Resolved temporary roots | `dart test test/physical_paths_test.dart test/observations_test.dart test/input_mutations_test.dart` | Alias, absence, conflict, replay and retained-fact cases pass |
| Parallel recovery | Multicore host and isolated copy | `dart test test/parallel_inspection_test.dart test/parallel_replay_test.dart`. Interrupt discovery and replay separately, force discovery worker exit before delivery | Full local recovery with incomplete result for each failed delivery |
| Cancellation | Real child processes | `dart test test/runtime_failure_test.dart test/policy_loading_cancellation_test.dart` | Correct stop before and after policy admission, in acquisition and cleanup, independent release |
| Transport | Real CLI streams and filesystem | `dart test test/bootstrap_test.dart test/catalogue_export_test.dart test/cli_test.dart` | Actual paths, residuals, streams and exit statuses match |
| Installation | Local Git candidate per package workflow | Resolve candidate with `git rev-parse HEAD`, run `dart run tool/installed_package_smoke.dart --install-git . --ref $candidate --expected-commit $candidate` and inspect active bundle lock | Actual installed revision and SDK match, prepared cases execute via installed command |
| Process evidence | Matching installed executable and SDKs | `dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and applicable `dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"` | Separate process verdicts, only completed traces count, report host, revision and all optional Git, Flutter, socket and trace skips |
| Policy | Root policy and real transitive imports | `archway validate`, `dart run bin/archway.dart check`, `dart test test/self_check_test.dart` | Each succeeds with complete inspection and intact boundaries |
| Decision catalog | Successor, predecessors and effective guidance | `python3 tool/validation/verify_adr.py` and compare final paths, decisions and links to actual owners | Valid history and live references, report document line counts before and after and justify growth |
| Work budget closure | Cross-owner operation accounting after each move and at integration; timing and peak memory FINAL_ONLY | Reconcile per-operation traces from issuance through publication, query, verification and teardown at each affected unit. At final integration, add the single benchmark campaign’s paired phase and peak-memory results | No displacement or unaccounted native work; per-unit functional verdicts present and FINAL_ONLY timing and memory evidence pending until the final campaign, required for contract closure |
| Finding disposition | Fixed design base through integrated diff | Review against acceptance, repository rules and observable behavior. Resolve required findings or report blockers. Use existing authority or FOLLOW_UPS.md for other evidenced durable findings | Report each selected check with evidence, skips and follow-up disposition. No failed, omitted or blocked mandatory check waived |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active plan and source design | After acceptance and integration follow docs/planning/README.md, preserve filenames in corresponding history only when each lifecycle completes. Check links and run `python3 .agents/scripts/verify_artifacts.py --root .` | Correct active and historical membership, no stale routes, exit 0 |
