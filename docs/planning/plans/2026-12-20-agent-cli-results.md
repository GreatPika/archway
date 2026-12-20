# Change Contract

## Goal

Agents receive compact JSON by default, can request full inspection evidence, can identify each forbidden dependency and ordered graph witness directly from a finding, and can ask about a planned Dart SDK or package dependency before writing code. Archway remains the authority on declared architecture and proved inspection results. Symbol discovery and repair decisions stay with the agent.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | none | none |
| Research | none | none |
| PLAN | none | none |
| Other | `agent-request` | user request |
| Other | `repository` | AGENTS.md |
| Other | `ownership` | architecture.yaml |
| Other | `behavior` | contracts/README.md |
| Other | `cli` | contracts/json/public-contract.md |
| Other | `permission` | docs/adr/ADR-0004-share-plan-decisions.md |
| Other | `assessment` | docs/adr/ADR-0005-separate-acquisition-and-assessment.md |
| Other | `origin` | docs/adr/ADR-0006-prove-package-origin.md |
| Other | `quality` | .agents/rules/verification.md |
| Other | `testing` | .agents/rules/testing.md |
| Other | `lifecycle` | docs/planning/README.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `SEAM_MIGRATION`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `COMMAND_REFERENCE_MIGRATION`, `SOURCE_OF_TRUTH_SINGULARITY`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `wire-version-rule` | legacy envelope survives | agent-request and cli / behavior | Publish compact and full JSON4 results | `wire-version` |
| `compact-result-rule` | bulk evidence floods default or vanishes from full | agent-request and cli / behavior | Publish compact and full JSON4 results | `compact-result` |
| `partial-findings-rule` | incomplete inspection masks proved failures | agent-request and cli / behavior | Publish compact and full JSON4 results | `partial-findings` |
| `assignment-groups-rule` | different gaps merge or paths disappear | agent-request and cli / behavior | Publish compact and full JSON4 results | `assignment-groups` |
| `retired-text-rule` | obsolete output bypasses JSON | agent-request and cli / behavior | Publish compact and full JSON4 results | `retired-text` |
| `consumer-cutover-rule` | downstream proof silently weakens | agent-request and cli / behavior | Publish compact and full JSON4 results | `consumer-cutover` |
| `operand-identity-rule` | coincident branches collapse | agent-request and assessment / behavior | Identify forbidden operands and ordered witnesses | `operand-identity` |
| `named-evidence-rule` | named target lost or unsafe raw URI published in findings | agent-request and assessment / behavior | Identify forbidden operands and ordered witnesses | `named-evidence` |
| `cycle-witness-rule` | cycle loses closing edge or representative | agent-request and assessment / behavior | Identify forbidden operands and ordered witnesses | `cycle-witness` |
| `path-witness-rule` | forbidden route misattributes a hop | agent-request and assessment / behavior | Identify forbidden operands and ordered witnesses | `path-witness` |
| `dependency-grammar-rule` | invalid syntax enters policy evaluation | agent-request and permission / origin | Decide planned named dependencies | `dependency-grammar` |
| `named-permission-rule` | file-specific prohibition or entry decision bypassed | agent-request and permission / origin | Decide planned named dependencies | `named-permission` |
| `missing-proof-rule` | missing evidence becomes permission or erases denial | agent-request and permission / origin | Decide planned named dependencies | `missing-proof` |
| `agent-scope` | CLI assumes agent repair or navigation work | agent-request | Out of Scope | `consumer-cutover` |
| `quality-controls` | unverified publication | repository, quality, testing, lifecycle, ownership | Verification Gate | `consumer-cutover-proof` |

## Repository Evidence

- `AGENTS.md:7` / active CLI migration authority, verbatim user request (agent-request) -> «$change-contract ок тогда пиши это все в контракт» «3 пункта» «У нас нет пользователей так что не усложняем». The following three excerpts reproduce the accepted question in its original language. User answer «Да, закрепи эти три решения».
- `contracts/json/public-result.schema.json:18` / agent-request item 1 -> «1. JSON v4 сразу для операционных команд, политика остаётся v3. `check` по умолчанию без `facts`, `coverage`, `input_identity`, с группировкой одинаковых ошибок назначения файлов. `--detail full` возвращает полные данные. Убираем `--format text` у `check` и `validate`.»
- `lib/src/core/assessment/assessment.dart:2091` / agent-request item 2 -> «2. В обоих режимах каждая запрещённая ветка получает отдельную диагностику с источником, целью, известными владельцами, видом связи и позицией. Цикл и запрещённый путь содержат упорядоченные связи. Сохраняем действующие правила сокрытия чувствительных данных.»
- `lib/src/cli/cli.dart:229` / agent-request item 3 -> «3. `allows --dependency FROM_PATH KEY [--specifier URI] [--target-file PATH]` использует правила `examples` без чтения исходников. При недостатке данных — `undetermined`, при доказанном запрете — `denied`, даже если приоритет причины неизвестен. Коды выхода как у `allows --paths`.» The request delegates technical details for agent usability. The priority qualifier exposes the existing example distinction without inventing a new denial reason.
- `AGENTS.md:7` / self-inspection and `README.md:58` / quick start invoke text -> Migrate both with the CLI. The agent-request explicitly approves a single breaking JSON4 cutover without external users, unchanged policy v3, removal of both text modes, and full evidence on demand.
- `architecture.yaml:28` / CLI composition and `architecture.yaml:37` / Plan responsibilities -> keep argument parsing separate from pure policy decisions and Assessment.
- `contracts/json/public-result.schema.json:18` / version and `contracts/json/public-result.schema.json:1460` / closed check require v3 and all three evidence blocks -> The accepted compact form drops exactly facts, coverage and input_identity. Full retains them.
- `lib/src/cli/cli_output.dart:224` / literal response version and `contracts/json/oracle/reachability.dart:316` / literal version gate conflict with a single schema owner -> Derive runtime version during generation and consume schema authority for validation. Preserve authored old-version rejection cases as inputs.
- `tool/validation/generate_contracts.dart:34` / help and statuses supply reference blocks -> Lines 65–76, 144–155 and 241–266 bind payloads, export diagnostics and manifest to result definitions. Regenerate the complete family together.
- `contracts/json/validate_contract.dart:24` / invariants and `contracts/json/oracle/linked.dart:276` / linked edge comparison assume full facts -> Keep that evidence route on explicit full responses. `tool/installed_package_smoke.dart:1364` consumes identity and must request full.
- `lib/src/inspection/inspection.dart:440` / completion and independent finding lists precede rendering -> `lib/src/core/assessment/report.dart:41` / assignment grouping includes unresolved project identity. Preserve this distinction when coverage is omitted.
- `lib/src/adapters/dart/directives.dart:476` / compiler operands have ordinals -> `lib/src/core/assessment/project_evidence.dart:293` / direct facts lack them. `lib/src/core/assessment/assessment.dart:2091` / generic local diagnostics collapse at `lib/src/core/assessment/report.dart:302`. The agent-request requires one diagnostic per forbidden arm, including coincident spans.
- `test/dart_inspection_test.dart:1445` / two targets share one diagnostic on line three -> Transfer this expectation while preserving unique fact semantics and the diagnostic redaction assertions.
- `lib/src/core/assessment/code_dependency_cycles.dart:53` / cycle locations and `lib/src/core/assessment/dependency_reachability.dart:64` / selected path are rendered as prose -> Publish selected evidence in order as approved for both detail levels.
- `lib/src/cli/cli.dart:229` / allows dispatch covers IDs and paths -> The agent-request approves the dependency form below, existing examples semantics without source reads, denial despite uncertain priority and existing query exits.
- `contracts/json/policy.schema.json:1266` / named example inputs and `lib/src/policy_loading/policy_examples.dart:50` / precedence already distinguish unknown ownership, missing entry evidence and independently proved denial -> Share this decision with the CLI.
- `lib/src/core/plan/plan.dart:144` / named verdicts depend on the asserted key and optional evidence -> `architecture.yaml:295` / use-path adds a file-specific restriction even for a module with an allow.
- `lib/src/cli/cli_output.dart:268` / shared serialization also reaches `test/inspection/adapter_boundary_test.dart:2469` -> distinguish direct full-report consumers from the compact CLI default.
- `contracts/json/oracle/linked.dart:35` / linked dispatch reaches `test/plan_query_process_smoke.dart:127` and contract suites for external dependencies, declarations and public results -> route named queries explicitly and retain independent full inspection comparisons.
- `lib/src/core/assessment/assessment.dart:1778` / graph selection and `lib/src/core/assessment/assessment.dart:2057` / real named verdicts consume admitted facts -> keep caller-supplied hypothetical evidence separate from compiler evidence.

## Boundaries

Owner: CLI owns grammar, streams and projection. Inspection retains completeness and finalization. Dart acquisition owns operand identity, Assessment owns finding evidence and grouping semantics, Plan owns hypothetical decisions, policy_loading owns example validation. Keep existing policy grants and ADR boundaries.
In Scope: Exactly the three approved changes below with their public definitions, generated derivatives, proof consumers and command references. Agent convenience means that default output carries decisions and actionable evidence without a second graph lookup.
Out of Scope: The agent-request excludes symbol lookup, alternative suggestions, repair, additional count summaries, filters, baselines, batches and MCP. No changes to permission grants, compiler resolution, graph selection, Explorer documents, policy format, package release or persistent project data.
Source of Truth: Keep Invocation and CliStatus authoritative for grammar and exits. Author wire constraints and response version once in public-result.schema.json. Extend the existing generator to supply the runtime version and derived contracts. Reuse the schema version at validators and smoke consumers. No independent version inventory. Authored negative fixtures exercise rejection. Use finalized findings for both views and one Plan decision for named examples and queries.
Compatibility: Single breaking cutover from JSON3 to JSON4 for all operational responses including errors and export stderr. No v3 reader, flag alias, dual writer or deprecation window. Policy v3, export documents, init behavior, help/version text and exit/stream rules stay intact. Ship all three units together. Roll back the complete revision together.
Order Constraints: Within the first unit define replacement shapes and full delivery, prove retained full checks and grouping, migrate consumers, then retire text and v3 in the same change. Extend v4 with each subsequent producer and consumer together before release. Regenerate after each schema or grammar change. Keep intermediate revisions internally consistent.
Temporal Surface Closure: Choose syntax before policy I/O, load policy before evaluating permissions, finalize evidence and recheck inputs before projecting either detail level. Preserve cancellation, errors, independent findings and deterministic ordering. No new asynchronous work or state.
All-Or-Nothing Failure Boundary: A malformed request yields the existing usage envelope and no inspection or writes. Project one final report even for incomplete analysis. Preserve pre-admission errors, partial init and export failure semantics. No migration of installed state.
Negative Proof And Fixture Quarantine: Use isolated prepared roots and synthetic secret sentinels. Keep malformed fixtures in existing negative routes, outside production inputs. Require the intended rejection and keep complete evidence checks on full responses. No project execution or preparation by Archway.
Bounded Recognition Scope: Use existing closed schemas and finite contract oracles for supported commands, diagnostics, policy examples and Dart directives only. Validate each recognized variant, reject mixed shapes and stop at unsupported inputs. No additional scanner.
Work Budget And Cost Displacement: Output projection only. No runtime or byte ceiling promised. Full inspection still runs once per check. Neither view may reacquire facts or rerun graph selection. Queries remain policy-only.

## Execution Units

### [ ] Unit 1: Publish compact and full JSON4 results

Owner: CLI, Assessment report presentation and public contracts
Boundary: All operational envelopes, check detail selection, retained verification consumers and command references.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Keep the existing envelope and status rules. Only check accepts optional --detail full. Distinguish closed check variants by joint presence of the three evidence blocks. Compact retains every other field, including all diagnostic channels, observed and analysis_complete. For valid policy group only equivalent failed assignments in unknowns using current text equivalence (all diagnostic fields except path plus unresolved project IDs from failed coverage). Replace path on multi-file groups with ordered paths at the first occurrence. Leave singleton and independent rows unchanged. Full keeps individual rows. Remove text rendering and text-specific names after transferring grouping. Migrate direct CLI, adapter-boundary, physical, process and installed report readers requiring bulk data to explicit full. Keep linked evidence validators on full, apply common invariants and closed shape validation to compact. Update active docs, CI, process, fixture, installed and test consumers including direct version assertions. Refresh generated reference, schemas, manifest and contract revisions per repository procedure.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `wire-version` | All operational commands and export errors | Emit successes and representative errors | Schema version 4 throughout | Policy stays 3, export diagnostics stay on stderr and documents unchanged |
| `compact-result` | Prepared clean project with known file and import | Run both check forms | Default omits exactly the three blocks and full carries the expected coverage, edges and rechecked inputs | Same counts, policy hash, complete flag, exit and channels |
| `partial-findings` | One forbidden local import and one missing sibling | Inspect in either mode | Both findings remain, incomplete, exit 2 and analysis_complete false | Keep warnings, top diagnostics, tool errors when present and original hints, preserve invalid-policy and cancellation precedence |
| `assignment-groups` | Repeated failed assignments, independent gap and distinct unresolved project sets | Render compact and full | Only equivalent failures group, each path once in final order | Expand compact groups to the exact full diagnostic multiset, preserve independent rows and singleton shape |
| `retired-text` | Both former commands and invalid detail combinations | Submit former text flags, unsupported detail, duplicates and detail on validate | JSON usage_error exit 64, no policy read | Check both option spellings and preserve help/version success without policy |
| `consumer-cutover` | Active consumers of bulk data and command guidance | Use updated active routes with v4 | Evidence readers explicitly obtain full, ordinary callers use compact | Generated reference, manifest and export schema agree, no active text invocation or agent-side features, preserve historical records |

Depends On: None

### [ ] Unit 2: Identify forbidden operands and ordered witnesses

Owner: Dart adapter, project evidence, Assessment and CLI result schema
Boundary: Direct code dependency denials and existing module/file cycle and forbidden reachability findings in both views.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Carry lexical zero-based ordinal (primary 0, alternatives in source order) with admitted import/export evidence before deduplication. Keep unique full facts and observed counts under existing semantics. For each existing direct violation reason emit one row per offending operand. Attach a structured dependency with source path, resolved local target path or named key, known source and target module IDs (null when unavailable), directive kind and branch (null for part relations). Use existing project and source_range for position. Keep distinct applicable rules, original pointers and existing precedence. Order otherwise tied branches numerically. For graph findings attach an ordered witness of these edges each with its own project, context and range, including the closing edge for cycles. Preserve chosen representatives, using first lexical arm for otherwise identical evidence. Keep unrelated findings unchanged including manifest-only and missing obligations. Use admitted safe identities only, never copy raw URI material into new diagnostics. Update finite edge, cycle and reachability oracles and authored linked inputs for new evidence, including independent arm ordinals where unique facts cannot establish multiplicity. Keep old negative fixtures reaching the intended semantic guard under v4. Retain existing recovery hints and message safety.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `operand-identity` | Conditional import and export with two banned arms including repeated targets, then only one banned | Assess through both CLI views | Exactly offending ordinals per applicable violation with dependency, known owners, kind, project, span and policy attribution | Keep allowed arms absent, existing full fact uniqueness, distinct directives, part directions and stable order |
| `named-evidence` | Proved forbidden SDK and package arms plus unresolved sensitive URI | Inspect both modes | Structured named keys and known owners on denials, no invented resolved target for unknowns | No credentials, query secrets or fragments in diagnostics or hints, unchanged raw full fact policy |
| `cycle-witness` | Known module and intra-module file cycles with parallel candidates | Report selected cycle in each view | Ordered structured edges including closure match the existing deterministic witness | Retain anchor, context, code, branch, location and occurrence semantics |
| `path-witness` | Competing paths, ignored edge and named terminal | Report forbidden reachability | Ordered structured edges match the selected shortest eligible path in both views | Keep original rule, tie order, endpoint identity and context with each range |

Depends On:
- Unit 1 — produces: compact and full JSON4 diagnostic projections; consumed as: both witness delivery routes

### [ ] Unit 3: Decide planned named dependencies

Owner: Plan, policy loading, CLI and result schema
Boundary: One additional policy-only allows form for SDK and package keys.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Accept allows [--policy PATH] --dependency FROM_PATH KEY [--specifier URI] [--target-file PATH] with common CLI conventions. Reuse named example validation for source and target file paths, useSelector and literal nonempty specifier. Move shared hypothetical arbitration into Plan, leaving expectation comparison in policy loading. Return mode dependency, policy_only true, decision_scope file, from ownership, to with dependency and supplied specifier and target_file as in examples, policy_decision, reason and rule_pointer. For an independent denial with earlier priority unresolved, keep the proved reason and pointer explicitly qualified by priority_unknown true (false otherwise), preserving example reason-pin uncertainty. Do not assert package origin, existence, transitive reachability or compiler resolution. Keep IDs and paths forms unchanged. Extend generated allows dispatch and finite validation for the new variant with independent named cases, leaving policy schema and example admission unchanged.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `dependency-grammar` | Absent policy and malformed named requests | Mix modes, omit operands, repeat flags, supply invalid paths or key, empty specifier or orphan options | usage_error JSON, exit 64 before policy loading | Valid request keeps existing policy failure route and global options |
| `named-permission` | Planned sources with different exceptions, SDK and package keys, optional literal and target | Request a named decision without a prepared project | Match examples on ownership, direct rule, external owner, name, target and literal precedence, including exact reason and original pointer | Allowed ok 0, denied negative 1, no source reads or writes, no change to existing modes |
| `missing-proof` | Unknown owner, missing required specifier or target and unresolved higher-priority target alongside literal denial | Query each case then supply the missing input | Undetermined ownership_unknown, external_specifier_unknown or external_target_unknown as applicable, proved denial retained with qualified priority | Both negative exit 1, explicit policy_only, example reason pins retain unevaluable semantics |

Depends On:
- Unit 1 — produces: JSON4 envelope and generated result dispatch; consumed as: named query response contract

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `wire-version-proof` | `wire-version` | `TEST` | `test/contracts/public_contract_test.dart` | Current frames require 3 | Schema version 4 throughout | Check real query, export and error frames against generated schemas plus old-version controls. Reject success-only version assertions as proof. | A v4 happy path hides v3 errors. Require every error frame to validate and reject a v3 mutation | `UPDATE_EXISTING` | `test/contracts/public_contract_test.dart` | None |
| `compact-result-proof` | `compact-result` | `TEST` | `test/cli_test.dart` | Default includes all blocks and detail is rejected | Default omits exactly the three blocks and full carries the expected coverage, edges and rechecked inputs | Capture both streams and compare with authored file and edge inventory, including explicit full and mixed-block schema mutants. Reject equality between modes alone as proof. | Two equally empty projections agree. Require the actual expected full edge and absence of every bulk key in compact | `EXTEND_COVERAGE` | `test/cli_test.dart` | `compact-result-admission` |
| `partial-findings-proof` | `partial-findings` | `TEST` | `test/cli_test.dart` | Only the full default exposes mixed evidence | Both findings remain, incomplete, exit 2 and analysis_complete false | Capture actual mixed output plus existing failure, invalid-policy and cancellation routes, compare populated channels to known inputs. Reject exit code alone as proof. | Exit 2 alone hides a lost denial. Require its code and range beside the unresolved sibling and correct status | `UPDATE_EXISTING` | `test/cli_test.dart` | None |
| `assignment-groups-proof` | `assignment-groups` | `TEST` | `test/cli_test.dart` | Only text groups failures | Only equivalent failures group, each path once in final order | Adapt existing controlled report case with equal messages and differing failed coverage and compare decoded paths to authored rows. Reject group counts alone as proof. | Matching counts conceal a swapped path. Compare exact groups and project partitions | `UPDATE_EXISTING` | `test/cli_test.dart` | None |
| `retired-text-proof` | `retired-text` | `TEST` | `test/cli_test.dart` | Text still succeeds | JSON usage_error exit 64, no policy read | Capture help and invocations with absent policy, validate JSON and streams, retire text snapshots only after grouping transfers. Reject help text alone as proof. | Changed help hides accepted alias. Invoke --format=text and split spelling on both commands | `REDUCE_OR_REMOVE` | `test/cli_test.dart` transfers grouping to compact JSON and retires text by agent-request | None |
| `consumer-cutover-proof` | `consumer-cutover` | `RUNTIME` | `tool/installed_package_smoke.dart` | Installed identity proof assumes default full | Evidence readers explicitly obtain full, ordinary callers use compact | Exercise linked installed verification and inspect active instructions and callers including process probes, ensure complete oracle still rejects corrupt full evidence. Reject a compact-only smoke run as proof. | Green compact smoke skips replay. Require failed identity mutation rejection and actual installed rechecked ledger | `UPDATE_EXISTING` | `tool/installed_package_smoke.dart` | None |
| `operand-identity-proof` | `operand-identity` | `TEST` | `test/dart_inspection_test.dart` | Two different banned targets on one line yield one generic row | Exactly offending ordinals per applicable violation with dependency, known owners, kind, project, span and policy attribution | Drive prepared source through check and inspect structured rows against authored branch order for identical and distinct targets and private targets. Reject range-only joins as proof. | Joining by span marks allowed sibling. Swap which arm is allowed and require exact surviving ordinal and target | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `operand-identity-admission` |
| `named-evidence-proof` | `named-evidence` | `TEST` | `test/dart_inspection_test.dart` | Generic diagnostics lack structured named operand | Structured named keys and known owners on denials, no invented resolved target for unknowns | Compare decoded diagnostic channels and serialized findings to known keys, spans and sentinels under mixed incomplete exit. Reject top-level scans alone as proof. | Scanning only top diagnostics misses leakage. Reject sentinel in any finding including nested evidence | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `named-evidence-admission` |
| `cycle-witness-proof` | `cycle-witness` | `TEST` | `test/dart_inspection_test.dart` | Cycle chain exists only in prose | Ordered structured edges including closure match the existing deterministic witness | Use existing real cycle scenarios with independently listed ordered edges and compare decoded witnesses including final return. Reject vertex lists alone as proof. | Correct vertices hide wrong directive. Require exact selected range and target for every hop | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `cycle-witness-admission` |
| `path-witness-proof` | `path-witness` | `TEST` | `test/contracts/reachability_contract_test.dart` | Locations embedded in message | Ordered structured edges match the selected shortest eligible path in both views | Check real outputs against independent edge inventory and mutate structured intermediate hop with anchor and prose intact. Reject anchor-only comparisons as proof. | Correct first edge hides wrong tail. Require full ordered identity and rejection of altered hop | `EXTEND_COVERAGE` | `test/contracts/reachability_contract_test.dart` | `path-witness-admission` |
| `dependency-grammar-proof` | `dependency-grammar` | `TEST` | `test/query_cli_test.dart` | Even valid named mode is rejected | usage_error JSON, exit 64 before policy loading | Pair each invalid case with valid syntax reaching missing policy then valid policy, observe streams and exits. Reject negative cases alone as proof. | Universal rejection passes negatives. Require valid case to reach the expected policy status | `EXTEND_COVERAGE` | `test/query_cli_test.dart` | `dependency-grammar-admission` |
| `named-permission-proof` | `named-permission` | `TEST` | `test/query_cli_test.dart` | No policy-only named CLI route | Match examples on ownership, direct rule, external owner, name, target and literal precedence, including exact reason and original pointer | Check independently authored paired decisions including use-path exception versus adjacent planned path, exercise existing example comparator and CLI, observe absent sources and no adapter invocation. Reject a single module-level decision as proof. | Module-only answer passes one source. Require opposite decisions for same module and key and exact exception-sensitive pointer | `EXTEND_COVERAGE` | `test/query_cli_test.dart` | `named-permission-admission` |
| `missing-proof-proof` | `missing-proof` | `TEST` | `test/query_cli_test.dart` | No projection of uncertain priority | Undetermined ownership_unknown, external_specifier_unknown or external_target_unknown as applicable, proved denial retained with qualified priority | Compare status, decision, reason, pointer and priority flag against hand-authored cases and resolving counterparts, check example failure codes. Reject status alone as proof. | Same exit hides false certainty. Require undetermined versus denied and flag change after supplying target | `EXTEND_COVERAGE` | `test/query_cli_test.dart` | `missing-proof-admission` |

## Permanent Artifact Admissions

### `compact-result-admission`: compact result

Covers: `compact-result`
Impact: `EXTEND_COVERAGE`
Failure family: bulk evidence floods default or vanishes from full
Failure mode or stable invariant: Default omits exactly the three blocks and full carries the expected coverage, edges and rechecked inputs
Verification owner: `test/cli_test.dart`
Current verification gap: Default includes all blocks and detail is rejected
Failing witness: Prepared clean project with known file and import — Default includes all blocks and detail is rejected
Durable and refactor-stable value: Same counts, policy hash, complete flag, exit and channels. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/cli_test.dart`

### `operand-identity-admission`: operand identity

Covers: `operand-identity`
Impact: `EXTEND_COVERAGE`
Failure family: coincident branches collapse
Failure mode or stable invariant: Exactly offending ordinals per applicable violation with dependency, known owners, kind, project, span and policy attribution
Verification owner: `test/dart_inspection_test.dart`
Current verification gap: Two different banned targets on one line yield one generic row
Failing witness: Conditional import and export with two banned arms including repeated targets, then only one banned — Two different banned targets on one line yield one generic row
Durable and refactor-stable value: Keep allowed arms absent, existing full fact uniqueness, distinct directives, part directions and stable order. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/dart_inspection_test.dart`

### `named-evidence-admission`: named evidence

Covers: `named-evidence`
Impact: `EXTEND_COVERAGE`
Failure family: named target lost or unsafe raw URI published in findings
Failure mode or stable invariant: Structured named keys and known owners on denials, no invented resolved target for unknowns
Verification owner: `test/dart_inspection_test.dart`
Current verification gap: Generic diagnostics lack structured named operand
Failing witness: Proved forbidden SDK and package arms plus unresolved sensitive URI — Generic diagnostics lack structured named operand
Durable and refactor-stable value: No credentials, query secrets or fragments in diagnostics or hints, unchanged raw full fact policy. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/dart_inspection_test.dart`

### `cycle-witness-admission`: cycle witness

Covers: `cycle-witness`
Impact: `EXTEND_COVERAGE`
Failure family: cycle loses closing edge or representative
Failure mode or stable invariant: Ordered structured edges including closure match the existing deterministic witness
Verification owner: `test/dart_inspection_test.dart`
Current verification gap: Cycle chain exists only in prose
Failing witness: Known module and intra-module file cycles with parallel candidates — Cycle chain exists only in prose
Durable and refactor-stable value: Retain anchor, context, code, branch, location and occurrence semantics. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/dart_inspection_test.dart`

### `path-witness-admission`: path witness

Covers: `path-witness`
Impact: `EXTEND_COVERAGE`
Failure family: forbidden route misattributes a hop
Failure mode or stable invariant: Ordered structured edges match the selected shortest eligible path in both views
Verification owner: `test/contracts/reachability_contract_test.dart`
Current verification gap: Locations embedded in message
Failing witness: Competing paths, ignored edge and named terminal — Locations embedded in message
Durable and refactor-stable value: Keep original rule, tie order, endpoint identity and context with each range. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/contracts/reachability_contract_test.dart`

### `dependency-grammar-admission`: dependency grammar

Covers: `dependency-grammar`
Impact: `EXTEND_COVERAGE`
Failure family: invalid syntax enters policy evaluation
Failure mode or stable invariant: usage_error JSON, exit 64 before policy loading
Verification owner: `test/query_cli_test.dart`
Current verification gap: Even valid named mode is rejected
Failing witness: Absent policy and malformed named requests — Even valid named mode is rejected
Durable and refactor-stable value: Valid request keeps existing policy failure route and global options. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/query_cli_test.dart`

### `named-permission-admission`: named permission

Covers: `named-permission`
Impact: `EXTEND_COVERAGE`
Failure family: file-specific prohibition or entry decision bypassed
Failure mode or stable invariant: Match examples on ownership, direct rule, external owner, name, target and literal precedence, including exact reason and original pointer
Verification owner: `test/query_cli_test.dart`
Current verification gap: No policy-only named CLI route
Failing witness: Planned sources with different exceptions, SDK and package keys, optional literal and target — No policy-only named CLI route
Durable and refactor-stable value: Allowed ok 0, denied negative 1, no source reads or writes, no change to existing modes. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/query_cli_test.dart`

### `missing-proof-admission`: missing proof

Covers: `missing-proof`
Impact: `EXTEND_COVERAGE`
Failure family: missing evidence becomes permission or erases denial
Failure mode or stable invariant: Undetermined ownership_unknown, external_specifier_unknown or external_target_unknown as applicable, proved denial retained with qualified priority
Verification owner: `test/query_cli_test.dart`
Current verification gap: No projection of uncertain priority
Failing witness: Unknown owner, missing required specifier or target and unresolved higher-priority target alongside literal denial — No projection of uncertain priority
Durable and refactor-stable value: Both negative exit 1, explicit policy_only, example reason pins retain unevaluable semantics. Reuse the owning fixtures to detect this observable regression across implementation changes.
Artifact target: `test/query_cli_test.dart`

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Repository checks | Final Dart owners and consumers from repository root | Prepare explicit pinned PUB_CACHE and fixtures per tool/ci/README.md, run `dart --suppress-analytics pub get --enforce-lockfile`, `dart --suppress-analytics analyze`, `dcm analyze . --no-analytics`, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart`, focused owning Dart suites then `dart --suppress-analytics test` | Each succeeds, repository metrics complete and clean, matrix behavior observed red then green |
| Contract integrity | All three changes together | `dart run tool/validation/generate_contracts.dart`, `dart run tool/validation/generate_contracts.dart --check`, `dart --suppress-analytics run contracts/run_tests.dart` and inspect inventory, schema inputs and derivatives | No stale products or independent version gates, old versions rejected, full evidence oracles retained |
| Process integration | Final project, installed package and inspection | `dart run bin/archway.dart check`, `dart test test/self_check_test.dart`, prepared Dart, physical identity, replay, cancellation and transport routes in .agents/rules/verification.md, installed candidate matrix in .github/workflows/dart-package.yml including `dart run tool/installed_package_smoke.dart --install-git . --ref $candidate --expected-commit $candidate` and `dart run tool/installation_lifecycle.dart` | Clean self-check and installed stream, exit and ledger assertions. Run `dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and applicable `dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"` with installed executable. Record host, candidate, opt-ins, skips and limitations per CI guide |
| Canonical route integrity | Active guidance and planning | Compare help, README, AGENTS and command links with current owners, check changed links, `python3 .agents/scripts/verify_artifacts.py --root .` | Active commands work, authority paths resolve, line deltas and handwritten growth justified |
| Finding disposition | All affected owners | Trace direct consumers to closure under .agents/rules/verification.md | Required findings fixed or closure blocked, justified deferred items recorded once |
| Diff hygiene | Whole change against fixed base | `git diff --check` | Intended scope only and exit 0 |
| Lifecycle closure | This contract | Apply docs/planning/README.md and change-contract lint and fresh review requirements | Keep active until acceptance and integration, then archive with filename preserved |
