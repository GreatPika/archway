# Change Contract

## Goal

Archway explains incomplete architecture checks with stable causes, known resource locations, affected projects, corrective actions and quantified consequences. Default JSON2 and explicit text expose the same diagnostic evidence while preserving successful work, confirmed violations, existing architectural judgments and incomplete precedence.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `inspection-design` | docs/planning/designs/2026-12-13-actionable-inspection-diagnostics.md |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `docs-spec-requirements` | docs/spec/requirements.md |
| Other | `docs-spec-architecture` | docs/spec/architecture.md |
| Other | `contracts-json-decision` | contracts/json/decision.md |
| Other | `contracts-json-public-result-schema` | contracts/json/public-result.schema.json |
| Other | `contracts-assignment-design` | contracts/assignment/design.md |
| Other | `lib-src-inspection-inspection` | lib/src/inspection/inspection.dart |
| Other | `lib-src-inspection-report` | lib/src/inspection/report.dart |
| Other | `lib-src-cli-cli-output` | lib/src/cli/cli_output.dart |
| Other | `lib-src-inspection-dart-adapter` | lib/src/inspection/dart_adapter.dart |
| Other | `lib-src-inspection-dart-context` | lib/src/inspection/dart_context.dart |
| Other | `lib-src-inspection-assessment` | lib/src/inspection/assessment.dart |
| Other | `lib-src-inspection-observed-inputs` | lib/src/inspection/observed_inputs.dart |
| Other | `lib-src-inspection-dart-directives` | lib/src/inspection/dart_directives.dart |
| Other | `docs-implementation-dart-check` | docs/implementation/dart-check.md |
| Other | `docs-implementation-runtime-failures` | docs/implementation/runtime-failures.md |
| Other | `lib-src-inspection-dart-runtime` | lib/src/inspection/dart_runtime.dart |
| Other | `lib-src-inspection-dart-parts` | lib/src/inspection/dart_parts.dart |
| Other | `lib-src-inspection-corpus` | lib/src/inspection/corpus.dart |
| Other | `lib-src-inspection-dart-declarations` | lib/src/inspection/dart_declarations.dart |
| Other | `docs-spec-acceptance` | docs/spec/acceptance.md |
| Other | `contracts-readme` | contracts/README.md |
| Other | `agents` | AGENTS.md |
| Other | `agents-rules-repository-inspection` | .agents/rules/repository-inspection.md |
| Other | `agents-rules-testing` | .agents/rules/testing.md |
| Other | `agents-rules-verification` | .agents/rules/verification.md |
| Other | `docs-planning-readme` | docs/planning/README.md |
| Other | `docs-implementation-filesystem-io` | docs/implementation/filesystem-io.md |
| Other | `contracts-compatibility-decisions` | contracts/compatibility/decisions.md |
| Other | `tool-ci-readme` | tool/ci/README.md |
| Other | `contracts-manifest` | contracts/manifest.json |
| Other | `lib-src-cli-cli` | lib/src/cli/cli.dart |
| Other | `lib-src-inspection-dart-resources` | lib/src/inspection/dart_resources.dart |
| Other | `lib-src-inspection-dart-compatibility` | lib/src/inspection/dart_compatibility.dart |
| Other | `lib-src-inspection-dart-flutter` | lib/src/inspection/dart_flutter.dart |
| Other | `lib-src-inspection-runtime-process` | lib/src/inspection/runtime_process.dart |
| Other | `lib-src-inspection-dart-target-resolver` | lib/src/inspection/dart_target_resolver.dart |
| Other | `lib-src-inspection-dart-packages` | lib/src/inspection/dart_packages.dart |
| Other | `lib-src-inspection-dart-provenance` | lib/src/inspection/dart_provenance.dart |
| Other | `lib-src-inspection-dart-provenance-inputs` | lib/src/inspection/dart_provenance_inputs.dart |
| Other | `lib-src-inspection-observations` | lib/src/inspection/observations.dart |
| Other | `lib-src-inspection-project-evidence` | lib/src/inspection/project_evidence.dart |
| Other | `lib-src-inspection-inspection-adapter-binding` | lib/src/inspection/inspection_adapter_binding.dart |
| Other | `lib-src-inspection-required-files` | lib/src/inspection/required_files.dart |
| Other | `lib-src-inspection-forbidden-paths` | lib/src/inspection/forbidden_paths.dart |
| Other | `lib-src-inspection-membership` | lib/src/inspection/membership.dart |
| Other | `test-inspection-adapter-boundary-test` | test/inspection/adapter_boundary_test.dart |
| Other | `test-cli-test` | test/cli_test.dart |
| Other | `test-dart-inspection-test` | test/dart_inspection_test.dart |
| Other | `test-dart-provenance-inputs-test` | test/dart_provenance_inputs_test.dart |
| Other | `test-runtime-failure-test` | test/runtime_failure_test.dart |
| Other | `test-dart-context-test` | test/dart_context_test.dart |
| Other | `test-inspection-assignment-test` | test/inspection/assignment_test.dart |
| Other | `test-dart-package-adversarial-test` | test/dart_package_adversarial_test.dart |
| Other | `test-dart-part-discovery-test` | test/dart_part_discovery_test.dart |
| Other | `test-dart-declarations-test` | test/dart_declarations_test.dart |
| Other | `test-inspection-declaration-roles-test` | test/inspection/declaration_roles_test.dart |
| Other | `test-inspection-corpus-test` | test/inspection/corpus_test.dart |
| Other | `test-inspection-required-files-test` | test/inspection/required_files_test.dart |
| Other | `test-inspection-membership-test` | test/inspection/membership_test.dart |
| Other | `test-inspection-structure-integration-test` | test/inspection/structure_integration_test.dart |
| Other | `test-observations-test` | test/observations_test.dart |
| Other | `test-input-mutations-test` | test/input_mutations_test.dart |
| Other | `test-module-structure-test` | test/module_structure_test.dart |
| Other | `test-dart-adversarial-test` | test/dart_adversarial_test.dart |
| Other | `test-dart-part-budget-test` | test/dart_part_budget_test.dart |
| Other | `test-dart-flutter-test` | test/dart_flutter_test.dart |
| Other | `test-dart-check-process-smoke` | test/dart_check_process_smoke.dart |
| Other | `test-dart-flutter-process-smoke` | test/dart_flutter_process_smoke.dart |
| Other | `test-dart-resource-process-smoke` | test/dart_resource_process_smoke.dart |
| Other | `test-physical-path-process-smoke` | test/physical_path_process_smoke.dart |
| Other | `test-cli-process-smoke` | test/cli_process_smoke.dart |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `require-project-fields` | Unknown is correct while tool error drops its hint | A-002 D-001 D-002 R-002 I-010 | Unit 1 | `project-fields` |
| `require-layer-direction` | An alternate route works but CLI reconstructs causes from Dart strings | A-002 D-001 R-002 I-002 | Unit 1 | `layer-direction` |
| `require-safe-projection` | Schema accepts dropped hints, leaked secret or lost distinct path | A-003 D-002 R-006 | Unit 1 | `safe-projection` |
| `require-text-fields` | Correct strings appear under another issue | A-011 D-006 I-011 | Unit 1 | `text-fields` |
| `require-scope-preservation` | A global catch makes an unexpected assessment defect appear recoverable | A-010 D-001 R-007 | Out of Scope | `scope-preservation` |
| `require-sdk-selection` | Prerelease and missing executable show same recovery or a rejected binary is queried | A-006 D-004 I-008 | Unit 2 | `sdk-selection` |
| `require-stage-summary` | Summary hides an unclassified exception or repeats for each leaf | A-003 D-002 R-008 I-003 | Unit 2 | `stage-summary` |
| `require-warm-runtime` | Correct error appears twice from two launches | A-007 D-004 | Unit 2 | `warm-runtime` |
| `require-architecture-stop` | A newly binding exact-count requirement is treated as a stale test | H-002 D-002 | Order Constraints | `architecture-stop` |
| `require-runtime-limits` | Correct code displays a hardcoded limit for another stream | A-006 D-004 I-009 | Unit 3 | `runtime-limits` |
| `require-process-cleanup` | A cleanup warning replaces the original failure | A-006 D-004 I-009 | Unit 3 | `process-cleanup` |
| `require-package-map` | A guessed local path looks plausible despite a selected workspace map | A-006 D-004 | Unit 4 | `package-map` |
| `require-options-location` | Correct text carries a shifted endpoint or omits second blocker | A-004 D-003 | Unit 5 | `options-location` |
| `require-include-links` | Read order connects sibling branches or assigns the initial offset to the leaf | A-004 D-003 I-008 | Unit 6 | `include-links` |
| `require-include-refusal` | Null resolver result is called missing on disk | A-004 D-003 | Unit 6 | `include-refusal` |
| `require-trace-lifetime` | Last result is correct after a temporary outer trace overwrite | A-005 D-003 | Unit 6 | `trace-lifetime` |
| `require-native-work` | Extra late reads leave equal hashes | A-005 D-003 H-001 | Unit 6 | `native-work` |
| `require-exclusion-source` | A matching glob is blamed despite successful recovery | A-008 D-004 | Unit 7 | `exclusion-source` |
| `require-assignment-reasons` | First candidate wins or two projects sharing descriptor collapse | A-008 D-006 | Unit 7 | `assignment-reasons` |
| `require-impact-counts` | Sum of per-project impact overcounts overlap | A-011 D-006 | Unit 7 | `impact-counts` |
| `require-native-guidance` | The guide treats null resolution as confirmed absence | A-017 I-005 D-003 D-004 | Unit 7 | `native-guidance` |
| `require-cell-errors` | Syntax error hides an independent edge or wrong file is blamed | A-008 D-004 | Unit 8 | `cell-errors` |
| `require-session-retirement` | One summary masks two listing faults or a handle survives a throw | A-007 D-004 I-008 | Unit 8 | `session-retirement` |
| `require-repeat-identity` | A new general summary absorbs two required context IDs | A-003 D-004 R-006 | Unit 8 | `repeat-identity` |
| `require-unresolved-uri` | Identical failure labels collapse two branches | A-008 D-004 | Unit 9 | `unresolved-uri` |
| `require-origin-detail` | A denied read is labelled missing or a URL credential leaks | A-008 D-004 | Unit 9 | `origin-detail` |
| `require-part-owner` | A forward target disappears or a time limit is called a candidate limit | A-008 D-004 | Unit 10 | `part-owner` |
| `require-declaration-cause` | Main is blamed for companion or missing names inferred after cancellation | A-008 D-004 | Unit 11 | `declaration-cause` |
| `require-role-evidence` | Same message and apparent partial status hide a wrong binding | A-008 D-004 | Unit 11 | `role-evidence` |
| `require-acquisition-refusal` | Correct scope has wrong failing child or invented successful input | A-008 D-005 I-009 | Unit 12 | `acquisition-refusal` |
| `require-required-probe` | Absent regular entry and refused read both look missing | A-008 D-005 | Unit 12 | `required-probe` |
| `require-structural-domain` | Right pointer names unrelated missing manifest | A-008 D-004 I-010 | Unit 13 | `structural-domain` |
| `require-structural-assertion` | Every rule inherits the same unrelated gap | A-008 D-004 I-010 | Unit 13 | `structural-assertion` |
| `require-replay-errors` | First failure is reported twice while a later resource is silently skipped | A-009 D-005 I-009 | Unit 14 | `replay-errors` |
| `require-collector-isolation` | A callback briefly mutates the ledger then restores it | A-009 D-005 | Unit 14 | `collector-isolation` |
| `require-identity-conflicts` | Final bytes match first observation so conflict vanishes | A-010 D-005 | Unit 14 | `identity-conflicts` |
| `require-completion-order` | Same exit hides wrong status or extra optional access | A-010 R-007 D-005 | Unit 14 | `completion-order` |
| `require-runtime-guidance` | The guide documents only the first replay failure | A-018 I-006 D-004 D-005 | Unit 14 | `runtime-guidance` |
| `require-grouped-text` | A path or hint is omitted despite correct headings and totals | A-011 D-006 R-005 I-011 | Unit 15 | `grouped-text` |
| `require-process-result` | Both formats agree on a useless generic recommendation or executable emits extra data | A-001 R-001 R-003 R-004 D-001 | Unit 15 | `process-result` |
| `require-view-lifetime` | Unchanged bytes mask eager JSON grouping | A-011 D-006 | Unit 15 | `view-lifetime` |
| `require-product-guidance` | A user is promised an exact affected-file count despite partial enumeration | A-014 I-001 D-001 D-006 | Unit 15 | `product-guidance` |
| `require-owner-guidance` | The CLI is described as deciding causality | A-015 I-002 D-001 D-002 D-003 D-004 D-005 D-006 | Unit 15 | `owner-guidance` |
| `require-wire-guidance` | A new code is named but project summary multiplicity is omitted | A-016 I-003 D-002 D-003 D-004 D-005 D-006 | Unit 15 | `wire-guidance` |
| `require-bundle-receipt` | One changed normative file retains a previous hash | A-012 I-004 D-002 | Unit 15 | `bundle-receipt` |
| `require-acceptance-guidance` | A captured call is presented as installed process evidence | A-013 I-007 D-001 D-006 | Unit 15 | `acceptance-guidance` |

## Repository Evidence

- `lib/src/cli/cli.dart:65` / dispatch: check consumes Inspection.check and forwards its Report -> base both formats on that same verdict.
- `lib/src/inspection/inspection.dart:343` / completeness: unknowns, errors, replay, assignments and coverage gate the status -> enrich evidence only on existing gaps.
- `lib/src/inspection/inspection.dart:484` / projection: the tool branch omits hints accepted by the other channel -> repair both at the common conversion.
- `lib/src/inspection/report.dart:106` / normalization: full canonical values determine duplicates -> separate presentation from normalization.
- `contracts/json/public-result.schema.json:142` / shape: fixed diagnostic fields and open code syntax -> compatible specific codes require no shape migration.
- `contracts/json/decision.md:1508` / attribution: failed assignment keeps an exact file-level unknown -> preserve flat rows even for large fan-out.
- `contracts/json/decision.md:1537` / stage ownership: operational project faults differ from parsed-unit unknowns -> keep old family codes in their channels.
- `lib/src/inspection/dart_adapter.dart:364` / admission: SDK publication selects a broad label and listing errors join as strings -> capture technical stage at the issuing branch.
- `lib/src/inspection/dart_runtime.dart:27` / preparation: cached observations and errors reach later projects -> attach project identity outside the cache.
- `lib/src/inspection/dart_context.dart:79` / options: the entry parser records attempted paths while validating reported blockers -> preserve actual include edges within that session.
- `lib/src/inspection/dart_directives.dart:360` / operands: the branch and compiler result coexist before publication -> attribute before deduplication.
- `lib/src/inspection/assessment.dart:120` / assignment: the file row has sorted candidates but generic text -> project actual pairs without rediscovery.
- `lib/src/inspection/observed_inputs.dart:96` / replay: later rows are visited despite retaining only one error -> collect each event during the original traversal.
- `lib/src/cli/cli_output.dart:185` / display: the text renderer traverses unknowns before tool errors -> consume the report's causal presentation.
- `test/dart_context_test.dart:230` / strict consumer: a single error is assumed -> preserve detection of the required family and original detail across the expanded set.
- `test/dart_check_process_smoke.dart:955` / installed consumer: the first error is assumed to be a broad SDK code -> verify mandated order and actual code membership independently.
- `test/module_structure_test.dart:23` / import policy: the production graph is checked as a whole -> retain capability boundaries alongside actual alternate binding evidence.
- `contracts/README.md:61` / distribution: the aggregate runner checks content and inventory -> refresh the receipt with every contract amendment.

## Boundaries

Owner: Inspection owns check after Plan admission. The binding owns native interpretation, common acquisition owns physical and process events, Assessment owns semantic gaps, Report owns projection and grouping and CLI owns streams and exit mapping.
In Scope: R-001 through R-008 and D-001 through D-006 across I-001 through I-011. Apply the user-requested small independently landable slices to one shared diagnostic flow. Separate producer contracts would duplicate channel and compatibility rules at the same projection and obscure final coverage dependencies. Every slice lands its own evidence, matching consumer adjustments and affected authority paragraphs before dependent use. The documentation and receipt outcomes apply to every slice changing that surface, including the first. Their final check covers accumulated text, not deferred authoring. Each producer supplies its own R-004 action and direct evidence. The final presentation slice consumes those results without implementing producer behavior.
Out of Scope: R-007 and D-001 exclude changing checks, compiler admission or effective options, assignment, qualifications, completeness, precedence, pre-Plan errors, unrelated commands and catches outside existing recovery. No project execution, automatic preparation, alternative policy model or public protocol migration.
Source of Truth: Apply D-002 at every affected producer. Use real typed causes before any lossy catch, direct effective SDK and analyzer limits, selected mapping, final candidates and original ledger. No inference by message parsing where structured information exists. Keep the existing exact native warning verification only for its admission semantics. Decision text owns wire meaning, schema owns shape, requirements own behavior, architecture owns dependency direction, implementation guides own integration constraints, acceptance owns route claims. Tests and receipt consume these authorities. No new registry or mirror. Extend existing owner suites for new recurrent attribution distinctions. For transient references, process combinations and temporal observation use temporary instrumentation or direct review alongside retained owner suites to avoid brittle permanent internal coupling. Apply each I-008 through I-011 production transition at its named surface.
Compatibility: Preserve JSON2 keys, nullability, severity, channels, deterministic ordering and exact-value deduplication. No policy, configuration, persistent data, package or schema migration. Preserve old codes and exact required messages including repeated evidence. Use D-002 summary cardinality and additive codes only for established causes. Do not assign project spans by guessing. Emit one-based UTF-16 end-exclusive spans only for proven portable files. Otherwise use null location fields with safe display identity and coordinates when available. Redact credentials, bodies and environment dumps. Literal hints remain inert. Keep default framing, explicit text and all existing pre-Plan transports. Update affected single-row, ordering and message assertions in the producing slice without weakening previous semantic checks, including existing process and exact-message consumers. Preserve test sensitivity to classification, attribution, absence and channel membership. Keep policy and public versions stable when refreshing I-004.
Order Constraints: Establish each owning normative rule with its first producer, update I-001 through I-007 incrementally in the same slice, refresh the bundle after each normative change, and provide direct failing evidence before behavior becomes authoritative. Preserve actual admission, frozen assignment, eligible extraction, awaited retirement, original merge and conflict qualification, assessment, independent replay, decision, exact normalization then rendering. Replace local paths in place with no compatibility window. H-001 and H-002 require stopping affected work and reopening architecture on forced native work or admission changes, or binding cardinality conflict. Close only after integration.
Temporal Surface Closure: D-003 capture starts before synchronous parsing, records actual caller, URI, ordinal, result and read attempts, rejects nested capture without affecting outer state and releases in finally. Use one factory identity. Keep original cancellation and process cleanup limits. Retire each actual collection once even after faults. D-005 replay allows only synchronous detached append from the optional collector, no reentry, ledger mutation or delayed delivery. Continue every hop and row. Finalize after replay even with no files.
All-Or-Nothing Failure Boundary: No new atomic transaction or irreversible write. This read-only report intentionally retains qualified partial evidence under R-007. Existing context admission remains indivisible.
Negative Proof And Fixture Quarantine: No new fixture recognition or negative enforcement policy. Use independent authored inputs outside production and preserve existing validated policy and capability boundaries.
Bounded Recognition Scope: No new syntax recognizer or general scanner. Use pinned compiler resolution and existing normalization. Stop attribution at the last proven anchor if evidence is ambiguous.
Work Budget And Cost Displacement: Construction and import retain invocation-local SDK preparation and entry-local references proportional to real include transitions and read attempts. No installation or reset phase exists. During updates and replay use only actual captured text and completed cached nodes, one native delegation per call, visited traversal per established branch and the existing mandatory whole-ledger pass. No diagnostic reread, resolution, admission or project action in any phase. Freeze and publish using final coverage, existing whole-channel sort and exact normalization. Query the finalized report only, deriving temporary groups only for text. Release entry traces, handles, invocation evidence and views at their respective exits without delayed work. No rollback occurs on this read-only path. D-003 and D-005 bounds also apply to failure and cancellation.

## Execution Units

### [ ] Unit 1: Preserve project diagnostics across both channels

Owner: Inspection report projection
Boundary: ProjectEvidence to Report
Verification Profile: `BEHAVIOR_CHANGE`
Change: Unify conversion of unknowns and tool errors. Preserve supplied context, severity and hints under the actual project. Retain the existing channel and exact normalization policy. Establish the shared field semantics in I-002 and I-003. Render available project and literal hints from the same rows in check text. Apply safe diagnostic location and detail handling on these live paths. Update product, architecture, acceptance and JSON authorities for this slice.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `project-fields` | Alternate adapter supplies distinct diagnostics with paths, spans, pointers and hints in both channels | Project through Inspection.check | All eight fields survive with actual project IDs, immutable hints and original channel | No native objects or Dart policy in common code |
| `layer-direction` | Concrete binding and neutral consumers | Compose normal and alternate check routes | Only composition chooses Dart, native causes stop at binding, neutral assessment and report own projection | No second classifier in CLI or test-owned vocabulary. Apply again to each changed import and consumer |
| `safe-projection` | Multiple channels with ties, exact duplicates, external refusal, project-only faults and unsafe detail | Finalize the check envelope | Strict JSON2, exact channel order and membership, valid file spans or null, safe distinguishable display identities and coordinates where available | Never expose source bodies, secrets, credentials or environment dumps |
| `text-fields` | Real check with available project IDs and producer-provided recovery hints | Print explicit text | Every project and literal hint accompanies its own diagnostic | Preserve source, pointer and messages. No execution of suggested actions |
| `scope-preservation` | Invalid Plan, standalone non-check commands or failure outside the established recovery brackets | Dispatch matched checks with project failures and controls outside the recovery bracket | Only recovered project diagnostics gain missing detail. Original invocation responses and propagation boundaries remain in force | Do not classify every exception as incomplete or affect other commands |

Depends On: None

### [ ] Unit 2: Identify the failed SDK prerequisite

Owner: Dart runtime preparation
Boundary: External selection through verified SDK or Flutter metadata
Verification Profile: `BEHAVIOR_CHANGE`
Change: Carry the actual selection or compatibility refusal into the first specialized stage summaries. Preserve warm replay, safe details and preparation guidance. Apply the summary and fallback policy of D-002 here and to each later producer.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `sdk-selection` | Absent external SDK, unsupported version, malformed metadata, binary mismatch, incomplete Flutter or valid installation including a selected incomplete Flutter cache | Prepare actual projects | DART_SDK_NOT_FOUND, DART_SDK_VERSION_UNSUPPORTED or DART_SDK_METADATA_INVALID as applicable plus compatible summary, detected version and real bounds where known, resource and safe repair | Use existing SDK and analyzer predicates, never run wrappers or preparation, retain null version until admitted |
| `stage-summary` | Two projects with zero, one or several typed causes plus generic peers and repeats | Publish operational errors | One family summary per project and stage with specifics, every distinct specific and every distinct generic, generic-only stages have no synthetic summary | No channel moves or blanket collapse, no fabricated source on family errors |
| `warm-runtime` | Two projects reuse successful or failed preparation | Open the second supplier then perform a new check | Every real supplier retains its own diagnostics and observations with no repeated preflight inside the invocation | No stale fault transferred between invocations |
| `architecture-stop` | Potentially conflicting consumers of additional operational diagnostics | Evaluate affected change against the binding consumer and observed native work | Keep binding cardinality compatible or stop the affected change for a product compatibility decision | Do not silently change the accepted behavior or weaken a consumer |

Depends On:

- Unit 1 — produces: channel-preserving projection; consumed as: publication of project preparation faults

### [ ] Unit 3: Expose preflight termination reasons

Owner: Runtime process boundary
Boundary: Version launch through bounded cleanup
Verification Profile: `BEHAVIOR_CHANGE`
Change: Retain limits, stream, exit and cleanup facts at their actual branches. Attribute them to version preflight through the SDK failure path. Document limits and recovery in I-006.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `runtime-limits` | Version query times out or exceeds a stream or combined output limit | Fail preflight | RUNTIME_DEADLINE_EXCEEDED or RUNTIME_OUTPUT_LIMIT_EXCEEDED identifies step, actual bound, units and affected stream or aggregate | Preserve the five-second and 64 KiB combined production limits and successful boundary case |
| `process-cleanup` | Spawn refusal, bad exit, cancellation, missing EOF or late unreaped child | Terminate or abandon preflight | Original operation and reason survive, RUNTIME_CLEANUP_UNCONFIRMED stays independent where applicable and prevents later launches | Preserve cleanup window, late-child handling and exit plus EOF checks |

Depends On:

- Unit 2 — produces: preparation failure reporting; consumed as: preflight stage and warm fault attribution

### [ ] Unit 4: Distinguish missing and invalid package configuration

Owner: Dart context preparation
Boundary: Selected package map and workspace eligibility
Verification Profile: `BEHAVIOR_CHANGE`
Change: Carry absent selection, document decoding, language and mapping failures with accurate resource status and recovery through admission. Preserve sibling contexts.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `package-map` | Absent, corrupt, wrong format, incompatible language, missing mapping and valid shared workspace configuration | Admit package contexts | DART_PACKAGE_CONFIG_MISSING or DART_PACKAGE_CONFIG_INVALID includes actual reason, position when available and observed or explicitly expected location plus external preparation advice | Never invent a selected child config or call pub, keep valid siblings |

Depends On:

- Unit 2 — produces: stage-specific operational publication; consumed as: package configuration admission

### [ ] Unit 5: Locate options errors in their original document

Owner: Dart options validation
Boundary: Entry-local validation and rejection
Verification Profile: `BEHAVIOR_CHANGE`
Change: Preserve native diagnostics and YAML shape or capability failures with precise source positions. Retain every returned blocking cause, including original anchors for wrapped diagnostics. Keep the current warning acceptance rule and existing nested detail.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `options-location` | Malformed entry YAML, unsupported shape, plugin or experiment, multiple blocking native diagnostics and warning-only controls | Validate the observed options entry | DART_OPTIONS_INVALID identifies each independent reported blocker with native code where available, path, exact one-based UTF-16 exclusive range, reason and fix | Keep reporting-only warnings nonblocking and preserve wrapped detail and accepted context identity |

Depends On:

- Unit 2 — produces: stage-specific operational publication; consumed as: options admission

### [ ] Unit 6: Recover proven include chains

Owner: Dart options replay
Boundary: Actual include resolution and attempted reads for one entry
Verification Profile: `BEHAVIOR_CHANGE`
Change: Refine wrapped faults using D-003 entry-local evidence, including partial traces on throws, without changing effective options or admission. Record attribution and cache limits in I-005.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `include-links` | Nested, package, diamond, duplicate, cycle and ambiguous includes | Explain an actual wrapped fault | Each distinct anchor and cause retains one shortest proven chain using visited traversal in native order, actual leaf range when established, otherwise parent anchor and proven links only. DART_INCLUDE_CYCLE shows the closing edge | No change to lint exception semantics or traversal of unobserved branches |
| `include-refusal` | Unresolvable package URI, confirmed missing file and unreadable or wrong-kind target | Process actual resolution and reads through rejection | DART_INCLUDE_UNRESOLVED for null resolution, DART_INCLUDE_NOT_FOUND for confirmed absence, distinct operation and reason for refusal, including early throws | Preserve URI and true parent span separately from target identity |
| `trace-lifetime` | Success, rejection, nested capture attempt, exception and next options entry | Capture resolution and reads around the actual session | Trace installed before first parse, nested rejection leaves outer events intact, capture released on every exit and only detached details escape | One factory identity per entry and no cross-entry references |
| `native-work` | Equivalent prepared native graphs on success and failure | Resolve options and produce explanations | Actual resolver and read sequences match baseline with one delegation per call, including failed attempts | Only completed cached nodes may be inspected again, no diagnostic IO, admission retry or project action in any phase. Stop for architecture resolution if native work or admission must change |

Depends On:

- Unit 5 — produces: retained blockers and source spans; consumed as: initial branch selection and fallback

### [ ] Unit 7: Explain context assignment gaps

Owner: Inspection assignment
Boundary: Proven exclusion evidence through frozen candidate projection
Verification Profile: `BEHAVIOR_CHANGE`
Change: Carry actual pruning detail through context admission and retain direct-file recovery. Explain absent and competing assignments using final evidence. Preserve mandatory failed rows. Document the exclusion provenance rule in I-005. Count actual failed assignments by project and globally from qualified rows and include project totals in admission summaries.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `exclusion-source` | Directly excluded regular file, pruned folder, overlapping include and shared options | Discover native contexts | Recovered files retain facts, actual unresolved pruning identifies directory, matched pattern and only proven declaring file | No fabricated exclusion from simple nonmembership |
| `assignment-reasons` | Zero, one or multiple candidates with and without discovery gaps | Assign then overlay conflicts | Missing reason and every ambiguous project/context pair agree with actual inventory. Failed precedence and exact E-005 rows survive | Keep quarantine, descriptor disagreements and unresolved IDs even with a positive peer. Retain one required project-only issue per disputed ID even at zero files |
| `impact-counts` | One admission fault across 200 paths and overlapping unresolved projects plus partial positives | Count from final qualified coverage | Exactly one global count per distinct failed assignment path and once per listed project, project totals in relevant summaries | No attribution of extraction, close or late change as discovery failure. No second coverage authority |
| `native-guidance` | The affected docs/implementation/dart-check.md surface has native attribution and needs exclusion semantics | Publish the affected authority | Record pinned include attribution, cache restrictions, exclusion proof and native fallback rules | Cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth |

Depends On:

- Unit 2 — produces: project summary publication; consumed as: admission impact attribution
- Unit 6 — produces: resolved options origins; consumed as: exclusion declaration evidence

### [ ] Unit 8: Localize analyzer session failures

Owner: Dart acquisition session
Boundary: Constructor, listing, parsed cell and disposal failure isolation
Verification Profile: `BEHAVIOR_CHANGE`
Change: Keep individual provider failures and real syntax positions, stage and language details through extraction and retirement. Preserve admitted siblings, existing coverage and repeated-evidence semantics.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `cell-errors` | Non-parsed result, several syntax faults, unsupported override or extraction exception after one edge | Acquire each admitted cell | Distinguish failed file unknown, syntax code and native spans, applicable language bounds and operational project failure | Do not invent project spans or drop reliable facts and subsequent cells |
| `session-retirement` | Constructor throw, failed sibling admission, provider deltas or disposal failure including zero positives | Proceed through terminal retirement | Each native fault retains stage and real resource where known, each returned collection closes once and detaches, others continue | No close for unreturned objects, no synthetic cell failure, no changed assignment on close alone |
| `repeat-identity` | Repeated contexts disagree on descriptors, membership, operands or complete inventories | Reconcile original suppliers | Preserve exact mandatory context-specific messages and cardinalities with independent stage recovery guidance where applicable | No new candidates or removed legitimate diagnostics, preserve exact discovery versus repeated attribution |

Depends On:

- Unit 2 — produces: stage-aware project diagnostic publication; consumed as: operational fallback and classified session failures

### [ ] Unit 9: Attribute unresolved operands to their originating URI

Owner: Dart directive resolution
Boundary: Physical and package provenance through directive publication
Verification Profile: `BEHAVIOR_CHANGE`
Change: Carry factual target and input causes, specifier and conditional branch identity through import, export and part target publication. Retain proven facets and distinguish uncertainty from absence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `unresolved-uri` | Multiple conditional arms on one span and unresolved import, export or part | Resolve each actual operand | UNRESOLVED_IMPORT identifies source, range, actual specifier and branch ordinal with independent cause-specific actions | Preserve unresolved facts and reliable positive peers, never infer absence solely from a missing compiler target |
| `origin-detail` | Physical, lock, manifest, SDK or mapping proof fails or entry facet is disputed | Classify dependency origin and entry availability | State actual missing proof, safe input and operation where available, including unavailable entry facet in its existing channel | Preserve base resolution, qualification and independent decisions. Keep protected metadata private. Retain the existing public rule decision for a known base target |

Depends On:

- Unit 1 — produces: lossless unknown projection; consumed as: directive evidence and corrective hints

### [ ] Unit 10: Explain part ownership failures

Owner: Dart membership discovery
Boundary: Reciprocal and named owner evidence
Verification Profile: `BEHAVIOR_CHANGE`
Change: Keep discovery gap, ambiguity, membership refusal and exhausted budget explanations on the affected directive separately from its target resolution.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `part-owner` | No, conflicting or unproved reciprocal owners, incomplete index or exhausted time or candidate allowance | Determine part membership | DART_PART_OWNER_UNPROVEN explains observed gap or true exhausted measure and action at the original directive | Keep independent forward and provenance evidence, no invented reverse edge or restarted budget |

Depends On:

- Unit 9 — produces: URI-attributed target diagnostics; consumed as: independent target side of part publication

### [ ] Unit 11: Identify unavailable package declaration evidence

Owner: Declaration assessment
Boundary: Selected main, companion and demanded package manifests
Verification Profile: `BEHAVIOR_CHANGE`
Change: Retain native and role refusal detail through raw-section, placement and target judgments. Identify actual manifest and rule and preserve independently provable presence and absence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `declaration-cause` | Malformed main or companion, unreadable target or interrupted section | Acquire selected declarations before preparation | Identify real document, section, known span, project, pointer and refusal with recovery | No extra inactive reads or inferred absence on unfinished scans, keep independent findings |
| `role-evidence` | Competing physical roles, unknown binding or insufficient path evidence | Qualify actual declaration roles and conditional demands | Identify failed role or facet with actual scope and original pointer | Do not assign ownership by guessing or issue a duplicate native cause |

Depends On:

- Unit 1 — produces: project issue projection; consumed as: section hints and pointer publication

### [ ] Unit 12: Preserve physical acquisition refusals

Owner: Inspection observation boundary
Boundary: Accepted policy, corpus inventory, search and required probes
Verification Profile: `BEHAVIOR_CHANGE`
Change: Capture operation, safe resource and refusal where known before a gap loses them. Pass through gaps only to affected claims. Preserve all original observations and acquisition demand.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `acquisition-refusal` | Accepted policy or hop read fails, inventory refuses prefix or search-only traversal is incomplete | Collect original physical observations | Identify operation, actual resource and safe reason including INPUT_READ_FAILED for otherwise indistinct read failures | Keep existing specific classifications, alias identities and observed subset. Failed observations cannot prove absence or become synthetic inputs |
| `required-probe` | Shared required target cannot be probed or intermediate component is refused | Observe demanded original routes | Pass actual failure and action to affected required unknowns with path and pointer | Preserve reused proof, skip cancellation and independent results without retries |

Depends On:

- Unit 1 — produces: safe location and detail handling; consumed as: physical resource attribution

### [ ] Unit 13: Explain unavailable structural judgments

Owner: Structural Assessment
Boundary: Qualification of observed structural facts
Verification Profile: `BEHAVIOR_CHANGE`
Change: Attribute each existing structural unknown to the failed proof, original scope or rule and actionable recovery, including conditional and conflicting evidence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `structural-domain` | Discovery, MAIN, identity, source-root or membership proof incomplete | Evaluate qualified package domains | Describe precise missing proof with available project, resource, pointer and action | Preserve independently known members and conflicts, no new acquisition |
| `structural-assertion` | Placement, occupancy, conditional required or forbidden rule has incomplete inputs | Assess each applicable assertion | Identify unavailable predicate, actual rule, relevant resource and repair | No unsupported absence, preserve independent positives and existing precedence |

Depends On:

- Unit 12 — produces: actual probe and traversal failure details; consumed as: qualification of uncovered structural claims

### [ ] Unit 14: Preserve every revalidation failure and changed resource

Owner: ObservedInputs and Inspection completion
Boundary: Conflict overlay and independent replay through verdict
Verification Profile: `BEHAVIOR_CHANGE`
Change: Report all failed hops and rows through D-005 collection. Separate original conflicts from later changes and retain cancellation and all surviving proof. Document replay behavior in I-006.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `replay-errors` | Two failed hop or input reads followed by a changed alias and external resource | Reobserve every original input and hop | Each distinct failure yields INPUT_RECHECK_FAILED with operation, resource and reason, later changes survive and rechecked remains false | Without the collector the first original exception still propagates after traversal |
| `collector-isolation` | A replay callback fires while more inputs remain | Deliver each failure synchronously | Only detached failure evidence is appended before traversal continues | No callback reentry or mutation of ledger and no deferred failures after report |
| `identity-conflicts` | Conflicting suppliers or late changes to repository, alias and distinct external resources | Qualify conflicts then independently revalidate | INPUT_CHANGED distinguishes each actual resource, mutation phase and established suppliers with stable recovery | Earlier conflict downgrades affected projects only. Late changes retain qualified evidence without reassignment |
| `completion-order` | Clean, negative, partial, pre-Plan rejection and cancellation before, during or after acquisition including empty corpus | Complete the invocation | Original status and exit precedence, cancellation reason and actual known progress with every qualified edge and finding | No new optional work after delivery. Retain mandatory replay, no pre-Plan launch, no newly caught unexpected defects |
| `runtime-guidance` | The affected docs/implementation/runtime-failures.md surface has stage rules and needs replay semantics | Publish the affected authority | Explain stage-specific runtime failures, cancellation and replay error reporting | Cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth |

Depends On:

- Unit 12 — produces: operation-specific resource reporting; consumed as: consistent replay and change attribution
- Unit 3 — produces: preflight cancellation and cleanup attribution; consumed as: preserved separate faults on final cancellation

### [ ] Unit 15: Present root causes before grouped consequences

Owner: Inspection report and CLI renderer
Boundary: Final coverage to JSON2 and explicit text
Verification Profile: `BEHAVIOR_CHANGE`
Change: Derive D-006 groups on demand. Render status and channels in causal order, including all paths. Update only the affected presentation paragraphs and reconcile combined evidence already delivered by each producer.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `grouped-text` | Repeated failed assignments mixed with pruning, repeated evidence, independent errors and violations | Render successive JSON and explicit text outcomes | Only eligible D-006 groups share a message, counts and complete path lists. Render status and progress, causes before consequences, every channel, project, pointer, span and hint | Mandatory flat JSON rows remain sorted and complete. Group only when all non-path diagnostic values and unresolved sets agree and both the mandatory role and failed coverage match |
| `process-result` | Actual prepared failures in both formats, including good sibling with confirmed violations, plus earlier producer observations | Run the executable from a foreign working directory | All R-004 cases have actionable results, actual process cases preserve streams, exit, evidence and usable recovery | No unapproved execution, defaults and pre-Plan responses unchanged. Distinguish actual process evidence from injected limits |
| `view-lifetime` | Finalized report used in JSON then independent text invocations | Select output and finish rendering | Temporary groups exist only on text demand and never alter final arrays | No cache across calls or diagnostic rereads of project inputs |
| `product-guidance` | The affected docs/spec/requirements.md surface reflects previous behavior | Publish the affected authority | Document the user-visible cause, recovery and coverage expectations for incomplete checks | Cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth |
| `owner-guidance` | The affected docs/spec/architecture.md surface reflects previous behavior | Publish the affected authority | Describe producer boundaries, transient evidence lifetimes and the neutral report projection | Cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth |
| `wire-guidance` | The affected contracts/json/decision.md surface reflects previous behavior | Publish the affected authority | Specify stable cause codes, attribution, channel multiplicity and lossless text semantics within JSON2 | Cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth |
| `bundle-receipt` | The affected contracts/manifest.json surface reflects previous behavior | Refresh final bundle inventory | Refresh the contract receipt after final normative changes using the existing bundle procedure | Keep protocol and policy versions stable |
| `acceptance-guidance` | The affected docs/spec/acceptance.md surface reflects previous behavior | Publish the affected authority | Specify diagnostic parity and native, process and platform evidence limits | Cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth |

Depends On:

- Unit 1 — produces: project and hint rendering; consumed as: common field output
- Unit 7 — produces: qualified file impact and candidates; consumed as: group scopes and summary
- Unit 14 — produces: replay errors and changes; consumed as: completed cause list for presentation
- Unit 8 — produces: independent session and repeated errors; consumed as: separate display alongside consequences

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `observe-project-fields` | `project-fields` | `TEST` | Inspection report projection through `test/inspection/adapter_boundary_test.dart`. Compare both complete rows to independently supplied values after mutating source hint lists after projection | Tool errors lose hints | Exact `project-fields` result and side conditions, including no native objects or Dart policy in common code | Require the stated direct comparison. A status-only check misses incorrect attribution | Unknown is correct while tool error drops its hint. Exact tool-error list and original hint values differ | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `protect-project-fields` |
| `observe-layer-direction` | `layer-direction` | `SOURCE_QUERY` | Inspection report projection. Inspect all imports, actual dispatch and data flow from producers to both renderers including dynamic binding registration | Field forwarding differs between parallel conversion paths | Exact `layer-direction` result and side conditions, including no second classifier in CLI or test-owned vocabulary. Apply again to each changed import and consumer | Require the stated direct comparison. Imports alone cannot prove actual ownership | An alternate route works but CLI reconstructs causes from Dart strings. A second classifier or concrete dependency in common consumers fails inspection | `NONE` | None | None |
| `observe-safe-projection` | `safe-projection` | `TEST` | Inspection report projection through `test/inspection/adapter_boundary_test.dart`. Check complete channel arrays against authored safe values, forbidden sentinels, deterministic tie order and strict schema, including externally located inputs with coordinates and null path fields | Tool hints disappear and project exceptions reach consumers as raw text | Exact `safe-projection` result and side conditions, including never expose source bodies, secrets, credentials or environment dumps | Require the stated direct comparison. A status-only check misses incorrect attribution | Schema accepts dropped hints, leaked secret or lost distinct path. Any forbidden sentinel, missing value, duplicate or misordered row fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `protect-safe-projection` |
| `observe-text-fields` | `text-fields` | `TEST` | Inspection report projection through `test/cli_test.dart`. Use a genuine unresolved dependency with known project and multiple hints, plus a distinct neighboring issue. Compare captured text associations against independently authored fields | Only severity, code, message and source anchors are printed | Exact `text-fields` result and side conditions, including preserve source, pointer and messages. No execution of suggested actions | Require the stated direct comparison. A status-only check misses incorrect attribution | Correct strings appear under another issue. Wrong association or missing repeated hint fails | `EXTEND_COVERAGE` | `test/cli_test.dart` | `protect-text-fields` |
| `observe-scope-preservation` | `scope-preservation` | `TEMPORARY_REPRODUCER` | Inspection report projection. Compare representative captured baseline and candidate responses, then trace actual exceptions inside and outside recovery through dispatch | The project conversion lacks parity even though errors outside the bracket must stay separate | Exact `scope-preservation` result and side conditions, including do not classify every exception as incomplete or affect other commands | Require the stated direct comparison. Final snapshots miss intermediate faults | A global catch makes an unexpected assessment defect appear recoverable. Changed pre-Plan result, extra adapter call or unexpected conversion fails | `NONE` | None | None |
| `observe-sdk-selection` | `sdk-selection` | `TEST` | Dart runtime preparation through `test/dart_inspection_test.dart`. Use isolated PATH and controlled metadata plus genuine SDK and Flutter controls, independently derive limits from selected versions and capability and observe launches. Exercise malformed and valid Flutter metadata separately on the real Flutter route | Only DART_SDK_UNAVAILABLE with exception text | Exact `sdk-selection` result and side conditions, including use existing SDK and analyzer predicates, never run wrappers or preparation, retain null version until admitted | Require the stated direct comparison. A status-only check misses incorrect attribution | Prerelease and missing executable show same recovery or a rejected binary is queried. Mismatch of specific code, supported range, launch log or version publication | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `protect-sdk-selection` |
| `observe-stage-summary` | `stage-summary` | `TEST` | Dart runtime preparation through `test/inspection/adapter_boundary_test.dart`. Drive genuine missing SDK, mixed constructor or admission and listing failures and independent generic throws. Compare strict ordered rows with separately authored per-project and stage expectations | Admission stringifies every failure into one broad category | Exact `stage-summary` result and side conditions, including no channel moves or blanket collapse, no fabricated source on family errors | Require the stated direct comparison. A status-only check misses incorrect attribution | Summary hides an unclassified exception or repeats for each leaf. Unexpected family cardinality or absent original detail fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `protect-stage-summary` |
| `observe-warm-runtime` | `warm-runtime` | `TEST` | Dart runtime preparation through `test/dart_provenance_inputs_test.dart`. Record physical launches and original input identities for cold, warm and subsequent independent runs with changed availability | Warm failures currently repeat an unclassified exception | Exact `warm-runtime` result and side conditions, including no stale fault transferred between invocations | Require the stated direct comparison. A status-only check misses incorrect attribution | Correct error appears twice from two launches. Extra process or stale resource association fails | `EXTEND_COVERAGE` | `test/dart_provenance_inputs_test.dart` | `protect-warm-runtime` |
| `observe-architecture-stop` | `architecture-stop` | `MANUAL_INSPECTION` | Dart runtime preparation. Compare all direct schema, normative and executable consumers against H-002 before publication and on later changes | Current single-error assertions do not distinguish binding guarantees from incidental cardinality | Exact `architecture-stop` result and side conditions, including do not silently change the accepted behavior or weaken a consumer | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | A newly binding exact-count requirement is treated as a stale test. An unresolved contradiction with continuing dependent work fails | `NONE` | None | None |
| `observe-runtime-limits` | `runtime-limits` | `TEST` | Runtime process boundary through `test/runtime_failure_test.dart`. Drive controlled clocks or delayed process and independently sized output chunks across each boundary, compare stage and configured bound | Helper failure strings omit actual thresholds | Exact `runtime-limits` result and side conditions, including preserve the five-second and 64 KiB combined production limits and successful boundary case | Require the stated direct comparison. A status-only check misses incorrect attribution | Correct code displays a hardcoded limit for another stream. Vary allowed runner limits and reject any mismatched threshold or wrong first fault | `EXTEND_COVERAGE` | `test/runtime_failure_test.dart` | `protect-runtime-limits` |
| `observe-process-cleanup` | `process-cleanup` | `TEST` | Runtime process boundary through `test/runtime_failure_test.dart`. Observe injected OS events, output completion, cleanup attempts and launch count through late completion, compare ordered project errors and test real exit separately | RuntimeFailure stringification loses operation context | Exact `process-cleanup` result and side conditions, including preserve cleanup window, late-child handling and exit plus EOF checks | Require the stated direct comparison. A status-only check misses incorrect attribution | A cleanup warning replaces the original failure. Missing initial error, false cleanup claim or later launch fails | `EXTEND_COVERAGE` | `test/runtime_failure_test.dart` | `protect-process-cleanup` |
| `observe-package-map` | `package-map` | `TEST` | Dart context preparation through `test/dart_context_test.dart`. Use native workspace and nested contexts with known selected files and invalid entries, compare diagnostics and admitted descriptors | Missing configuration yields only a generic prepared-config requirement | Exact `package-map` result and side conditions, including never invent a selected child config or call pub, keep valid siblings | Require the stated direct comparison. A status-only check misses incorrect attribution | A guessed local path looks plausible despite a selected workspace map. Wrong resource status, entry location or rejection of the prepared workspace fails | `EXTEND_COVERAGE` | `test/dart_context_test.dart` | `protect-package-map` |
| `observe-options-location` | `options-location` | `TEST` | Dart options validation through `test/dart_context_test.dart`. Use real parser output with manually marked CRLF, surrogate pair and EOF positions, compare complete diagnostic sets and admitted controls | First blocking exception erases the remaining diagnostics and range | Exact `options-location` result and side conditions, including keep reporting-only warnings nonblocking and preserve wrapped detail and accepted context identity | Require the stated direct comparison. A status-only check misses incorrect attribution | Correct text carries a shifted endpoint or omits second blocker. Either endpoint, source path, count or admission difference fails | `EXTEND_COVERAGE` | `test/dart_context_test.dart` | `protect-options-location` |
| `observe-include-links` | `include-links` | `TEST` | Dart options replay through `test/dart_context_test.dart`. Author ordered graph and spans independently, compare actual diagnostics for shared leaves, duplicate positions, delimiter-like names and equal-length branches | Only initial source and formatted nested detail survive | Exact `include-links` result and side conditions, including no change to lint exception semantics or traversal of unobserved branches | Require the stated direct comparison. A status-only check misses incorrect attribution | Read order connects sibling branches or assigns the initial offset to the leaf. Any nonexistent edge, wrong tie, missing anchor or false leaf span fails | `EXTEND_COVERAGE` | `test/dart_context_test.dart` | `protect-include-links` |
| `observe-include-refusal` | `include-refusal` | `TEST` | Dart options replay through `test/dart_context_test.dart`. Compare known resolver outcomes and actual provider refusals against code, resource, established chain and action | Read and resolution faults are flattened on admission | Exact `include-refusal` result and side conditions, including preserve URI and true parent span separately from target identity | Require the stated direct comparison. A status-only check misses incorrect attribution | Null resolver result is called missing on disk. Any absence claim without negative observation or lost refusal fails | `EXTEND_COVERAGE` | `test/dart_context_test.dart` | `protect-include-refusal` |
| `observe-trace-lifetime` | `trace-lifetime` | `TEMPORARY_REPRODUCER` | Dart options replay. Observe capture and callback sequence throughout successive entries and inspect escaping references at all exits | Existing attempt list has no caller edges or throw-time diagnostic capture | Exact `trace-lifetime` result and side conditions, including one factory identity per entry and no cross-entry references | Require the stated direct comparison. Final snapshots miss intermediate faults | Last result is correct after a temporary outer trace overwrite. Missing outer event, changed identity, escaped text or active capture at exit fails | `NONE` | None | None |
| `observe-native-work` | `native-work` | `TEMPORARY_REPRODUCER` | Dart options replay. Record every provider, resolver, admission and project operation from setup through disposal on identical inputs before and after, relate trace retention to actual edges and attempts | Current read path list cannot explain a branching trace | Exact `native-work` result and side conditions, including only completed cached nodes may be inspected again, no diagnostic IO, admission retry or project action in any phase. Stop for architecture resolution if native work or admission must change | Require the stated direct comparison. Final snapshots miss intermediate faults | Extra late reads leave equal hashes. An extra, displaced or replayed native event or retained graph after release fails | `NONE` | None | None |
| `observe-exclusion-source` | `exclusion-source` | `TEST` | Inspection assignment through `test/dart_context_test.dart`. Compare native controls with independent folder, pattern and source locations including nonunique origins | Pruning names the directory alone | Exact `exclusion-source` result and side conditions, including no fabricated exclusion from simple nonmembership | Require the stated direct comparison. A status-only check misses incorrect attribution | A matching glob is blamed despite successful recovery. Unexpected gap, omitted cause or guessed file fails | `EXTEND_COVERAGE` | `test/dart_context_test.dart` | `protect-exclusion-source` |
| `observe-assignment-reasons` | `assignment-reasons` | `TEST` | Inspection assignment through `test/inspection/assignment_test.dart`. Compare ordered pairs, diagnostics and coverage to independently supplied admissions including a conflicting ID | Generic assignment messages omit known candidates | Exact `assignment-reasons` result and side conditions, including keep quarantine, descriptor disagreements and unresolved IDs even with a positive peer. Retain one required project-only issue per disputed ID even at zero files | Require the stated direct comparison. A status-only check misses incorrect attribution | First candidate wins or two projects sharing descriptor collapse. Any pair, assignment or mandatory project and file diagnostic mismatch fails | `EXTEND_COVERAGE` | `test/inspection/assignment_test.dart` | `protect-assignment-reasons` |
| `observe-impact-counts` | `impact-counts` | `TEST` | Inspection assignment through `test/inspection/adapter_boundary_test.dart`. Compare final totals and specific summary scope against independently authored path sets including overlaps, zero and successfully read cells | No impact counts appear | Exact `impact-counts` result and side conditions, including no attribution of extraction, close or late change as discovery failure. No second coverage authority | Require the stated direct comparison. A status-only check misses incorrect attribution | Sum of per-project impact overcounts overlap. Any incorrect global, per-project or falsely causal count fails | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `protect-impact-counts` |
| `observe-native-guidance` | `native-guidance` | `MANUAL_INSPECTION` | Inspection assignment. Read the entire final docs/implementation/dart-check.md against I-005 and every applicable resulting-authority lock, including legacy paragraphs | Current authority lacks this diagnostic change | Exact `native-guidance` result and side conditions, including cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | The guide treats null resolution as confirmed absence. Any contradictory, omitted or weaker requirement fails direct comparison | `NONE` | None | None |
| `observe-cell-errors` | `cell-errors` | `TEST` | Dart acquisition session through `test/dart_inspection_test.dart`. Compare actual sources to authored locations and language constraints, inject scoped failure after a known dependency and compare edge inventory | Syntax collapses to one generic message | Exact `cell-errors` result and side conditions, including do not invent project spans or drop reliable facts and subsequent cells | Require the stated direct comparison. A status-only check misses incorrect attribution | Syntax error hides an independent edge or wrong file is blamed. Wrong source, location, channel or lost later fact fails | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `protect-cell-errors` |
| `observe-session-retirement` | `session-retirement` | `TEMPORARY_REPRODUCER` | Dart acquisition session. Observe every actual returned session, listing failure and close through detach on success and throw. Inspect remaining references and supplier rows | Listing failures join into a string and close loses stage | Exact `session-retirement` result and side conditions, including no close for unreturned objects, no synthetic cell failure, no changed assignment on close alone | Require the stated direct comparison. Final snapshots miss intermediate faults | One summary masks two listing faults or a handle survives a throw. Missing separate reasons, wrong coverage or retained native reference fails | `NONE` | None | None |
| `observe-repeat-identity` | `repeat-identity` | `TEST` | Dart acquisition session through `test/inspection/assignment_test.dart`. Compare full original and terminal rows for conflicting, quarantined and compatible suppliers against independently fixed IDs and messages | Existing conflict rows provide no recovery action | Exact `repeat-identity` result and side conditions, including no new candidates or removed legitimate diagnostics, preserve exact discovery versus repeated attribution | Require the stated direct comparison. A status-only check misses incorrect attribution | A new general summary absorbs two required context IDs. Wrong count, message, project, range or eligible fact fails | `EXTEND_COVERAGE` | `test/inspection/assignment_test.dart` | `protect-repeat-identity` |
| `observe-unresolved-uri` | `unresolved-uri` | `TEST` | Dart directive resolution through `test/dart_inspection_test.dart`. Use prepared source with same-span failures including repeated spelling and compare exact diagnostics to authored arm order and surviving facts | Provenance message omits the actual URI and ordinal | Exact `unresolved-uri` result and side conditions, including preserve unresolved facts and reliable positive peers, never infer absence solely from a missing compiler target | Require the stated direct comparison. A status-only check misses incorrect attribution | Identical failure labels collapse two branches. Any missing ordinal or misattributed URI fails | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `protect-unresolved-uri` |
| `observe-origin-detail` | `origin-detail` | `TEST` | Dart directive resolution through `test/dart_package_adversarial_test.dart`. Drive controlled physical, metadata and alias faults plus compatible and disputed suppliers, compare source-bound reasons, safe hints and retained verdicts. Check denied or contradictory entry facets independently of proved endpoints | Catch paths discard lower-level refusal details | Exact `origin-detail` result and side conditions, including preserve base resolution, qualification and independent decisions. Keep protected metadata private. Retain the existing public rule decision for a known base target | Require the stated direct comparison. A status-only check misses incorrect attribution | A denied read is labelled missing or a URL credential leaks. Mismatched refusal, unsafe display or changed admitted edge fails | `EXTEND_COVERAGE` | `test/dart_package_adversarial_test.dart` | `protect-origin-detail` |
| `observe-part-owner` | `part-owner` | `TEST` | Dart membership discovery through `test/dart_part_discovery_test.dart`. Compare native reciprocal cases and controlled exhaustion events to actual bound, phase, directive and facts, including zero owner versus uncertainty. Trace cumulative consumption across discovery and reciprocal lookup, including time exhaustion with unchanged production bounds | Owner failures outside exhaustion lose specific context | Exact `part-owner` result and side conditions, including keep independent forward and provenance evidence, no invented reverse edge or restarted budget | Require the stated direct comparison. A status-only check misses incorrect attribution | A forward target disappears or a time limit is called a candidate limit. Wrong limit, source or retained edge fails | `EXTEND_COVERAGE` | `test/dart_part_discovery_test.dart` | `protect-part-owner` |
| `observe-declaration-cause` | `declaration-cause` | `TEST` | Declaration assessment through `test/dart_declarations_test.dart`. Compare isolated native failures and completed peers to authored manifest locations and acquisition trace | Raw exception text and section summary lose structured detail | Exact `declaration-cause` result and side conditions, including no extra inactive reads or inferred absence on unfinished scans, keep independent findings | Require the stated direct comparison. A status-only check misses incorrect attribution | Main is blamed for companion or missing names inferred after cancellation. Incorrect attribution, extra read or false absence fails | `EXTEND_COVERAGE` | `test/dart_declarations_test.dart` | `protect-declaration-cause` |
| `observe-role-evidence` | `role-evidence` | `TEST` | Declaration assessment through `test/inspection/declaration_roles_test.dart`. Compare distinct supplied roles, native identities and selected decisions against hand-derived findings and unknowns | Unavailable and ambiguous role evidence share a generic message | Exact `role-evidence` result and side conditions, including do not assign ownership by guessing or issue a duplicate native cause | Require the stated direct comparison. A status-only check misses incorrect attribution | Same message and apparent partial status hide a wrong binding. Role reason, pointer, retained positive or project coverage mismatch fails | `EXTEND_COVERAGE` | `test/inspection/declaration_roles_test.dart` | `protect-role-evidence` |
| `observe-acquisition-refusal` | `acquisition-refusal` | `TEST` | Inspection observation boundary through `test/inspection/corpus_test.dart`. Induce distinct listing, link, read and kind refusals and compare original ledger, affected scopes and report against known physical layout | Generic enumeration text and search-only gap lose operation detail | Exact `acquisition-refusal` result and side conditions, including keep existing specific classifications, alias identities and observed subset. Failed observations cannot prove absence or become synthetic inputs | Require the stated direct comparison. A status-only check misses incorrect attribution | Correct scope has wrong failing child or invented successful input. Wrong resource, gap ownership, operation or observed identity fails | `EXTEND_COVERAGE` | `test/inspection/corpus_test.dart` | `protect-acquisition-refusal` |
| `observe-required-probe` | `required-probe` | `TEST` | Inspection observation boundary through `test/inspection/required_files_test.dart`. Compare independently prepared absent, refused, cancelled and successful routes with observed attempts and final assertions | Required probe catches filesystem failures without detail | Exact `required-probe` result and side conditions, including preserve reused proof, skip cancellation and independent results without retries | Require the stated direct comparison. A status-only check misses incorrect attribution | Absent regular entry and refused read both look missing. Wrong verdict, extra probe or absent reason for attempted failure fails | `EXTEND_COVERAGE` | `test/inspection/required_files_test.dart` | `protect-required-probe` |
| `observe-structural-domain` | `structural-domain` | `TEST` | Structural Assessment through `test/inspection/membership_test.dart`. Compare supplied gaps, partial inventories and conflicts to independently expected native and logical scopes | Broad STRUCTURE_UNAVAILABLE messages conflate missing proof and conflicts | Exact `structural-domain` result and side conditions, including preserve independently known members and conflicts, no new acquisition | Require the stated direct comparison. A status-only check misses incorrect attribution | Right pointer names unrelated missing manifest. Wrong dependency or suppression of known violation fails | `EXTEND_COVERAGE` | `test/inspection/membership_test.dart` | `protect-structural-domain` |
| `observe-structural-assertion` | `structural-assertion` | `TEST` | Structural Assessment through `test/inspection/structure_integration_test.dart`. Compare controlled source gaps, condition truth tables and conflicting inputs to authored per-rule verdicts including decisive controls | Required assertion may report only its pointer | Exact `structural-assertion` result and side conditions, including no unsupported absence, preserve independent positives and existing precedence | Require the stated direct comparison. A status-only check misses incorrect attribution | Every rule inherits the same unrelated gap. Wrong predicate, omitted finding or spurious unknown fails | `EXTEND_COVERAGE` | `test/inspection/structure_integration_test.dart` | `protect-structural-assertion` |
| `observe-replay-errors` | `replay-errors` | `TEST` | ObservedInputs and Inspection completion through `test/observations_test.dart`. Record all original routes and ordered attempts with actual mutations, compare both modes including a clean run. Include actual failure after a prior success with the same ledger to verify the terminal flag | Only first failure reaches the report | Exact `replay-errors` result and side conditions, including without the collector the first original exception still propagates after traversal | Require the stated direct comparison. A status-only check misses incorrect attribution | First failure is reported twice while a later resource is silently skipped. Exact errors, subsequent attempts, throw identity or flag mismatch fails | `EXTEND_COVERAGE` | `test/observations_test.dart` | `protect-replay-errors` |
| `observe-collector-isolation` | `collector-isolation` | `TEMPORARY_REPRODUCER` | ObservedInputs and Inspection completion. Observe each callback interval, ledger before and after, downstream attempt and return. Inspect actual callback capabilities and escaping references | No current per-event collector | Exact `collector-isolation` result and side conditions, including no callback reentry or mutation of ledger and no deferred failures after report | Require the stated direct comparison. Final snapshots miss intermediate faults | A callback briefly mutates the ledger then restores it. Any intervening mutation, nested replay or callback after return fails | `NONE` | None | None |
| `observe-identity-conflicts` | `identity-conflicts` | `TEST` | ObservedInputs and Inspection completion through `test/input_mutations_test.dart`. Schedule early disagreements and late changes separately. Compare exact changed_inputs and diagnostic identities, candidates, project states and facts to authored timelines | Different external changes can collapse to one null-path diagnostic | Exact `identity-conflicts` result and side conditions, including earlier conflict downgrades affected projects only. Late changes retain qualified evidence without reassignment | Require the stated direct comparison. A status-only check misses incorrect attribution | Final bytes match first observation so conflict vanishes. Missing supplier or lost unaffected finding or late reassignment fails | `EXTEND_COVERAGE` | `test/input_mutations_test.dart` | `protect-identity-conflicts` |
| `observe-completion-order` | `completion-order` | `TEST` | ObservedInputs and Inspection completion through `test/runtime_failure_test.dart`. Trace Plan through launch, cells, terminal close and replay at each delivery point, compare hand-specified counts, coverage, warning suppression, violations and statuses. Compare original assignments and statuses on clean, negative, partial, zero-file and mixed project runs | Cancelled preparation can look like an unavailable SDK | Exact `completion-order` result and side conditions, including no new optional work after delivery. Retain mandatory replay, no pre-Plan launch, no newly caught unexpected defects | Require the stated direct comparison. A status-only check misses incorrect attribution | Same exit hides wrong status or extra optional access. Divergent event, status, late warning, lost violation or fabricated resource fails | `EXTEND_COVERAGE` | `test/runtime_failure_test.dart` | `protect-completion-order` |
| `observe-runtime-guidance` | `runtime-guidance` | `MANUAL_INSPECTION` | ObservedInputs and Inspection completion. Read the entire final docs/implementation/runtime-failures.md against I-006 and every applicable resulting-authority lock, including legacy paragraphs | Current authority lacks this diagnostic change | Exact `runtime-guidance` result and side conditions, including cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | The guide documents only the first replay failure. Any contradictory, omitted or weaker requirement fails direct comparison | `NONE` | None | None |
| `observe-grouped-text` | `grouped-text` | `TEST` | Inspection report and CLI renderer through `test/cli_test.dart`. Compare expanded captured text fields with JSON multiset and authored order and scopes. Vary only hints or unresolved sets, inspect temporary view lifetime and JSON path | Renderer prints each failed message ahead of tool errors and omits hints and project | Exact `grouped-text` result and side conditions, including mandatory flat JSON rows remain sorted and complete. Group only when all non-path diagnostic values and unresolved sets agree and both the mandatory role and failed coverage match | Require the stated direct comparison. A status-only check misses incorrect attribution | A path or hint is omitted despite correct headings and totals. Expansion mismatch, misgrouping, retained view or reordered cause fails | `EXTEND_COVERAGE` | `test/cli_test.dart` | `protect-grouped-text` |
| `observe-process-result` | `process-result` | `RUNTIME` | Inspection report and CLI renderer via the actual installed route in Verification Gate. Capture actual stdout, stderr, EOF and exit in both modes for nested failure, missing SDK and retained good sibling. Across all R-004 scenarios compare each originating slice’s completed result to independently known cause, resource, coordinates, project and applicable recovery. Keep injected faults distinct from process evidence | Current command obscures primary faults under repeated rows | Exact `process-result` result and side conditions, including no unapproved execution, defaults and pre-Plan responses unchanged. Distinguish actual process evidence from injected limits | Require the stated direct comparison. Captured method returns cannot certify process behavior | Both formats agree on a useless generic recommendation or executable emits extra data. Wrong corrective prerequisite, missing independent detail, duplicate document or wrong OS exit fails | `NONE` | None | None |
| `observe-view-lifetime` | `view-lifetime` | `TEMPORARY_REPRODUCER` | Inspection report and CLI renderer. Inspect lifetime of all retained references and instrument actual output selection, view creation, release and provider activity on repeated renders | No lossless scoped view exists | Exact `view-lifetime` result and side conditions, including no cache across calls or diagnostic rereads of project inputs | Require the stated direct comparison. Final snapshots miss intermediate faults | Unchanged bytes mask eager JSON grouping. Any JSON group allocation, surviving view, new native input or payload mutation fails | `NONE` | None | None |
| `observe-product-guidance` | `product-guidance` | `MANUAL_INSPECTION` | docs/spec/requirements.md. Read the entire final docs/spec/requirements.md against I-001 and every applicable resulting-authority lock, including legacy paragraphs | Current authority lacks this diagnostic change | Exact `product-guidance` result and side conditions, including cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | A user is promised an exact affected-file count despite partial enumeration. Any contradictory, omitted or weaker requirement fails direct comparison | `NONE` | None | None |
| `observe-owner-guidance` | `owner-guidance` | `MANUAL_INSPECTION` | docs/spec/architecture.md. Read the entire final docs/spec/architecture.md against I-002 and every applicable resulting-authority lock, including legacy paragraphs | Current authority lacks this diagnostic change | Exact `owner-guidance` result and side conditions, including cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | The CLI is described as deciding causality. Any contradictory, omitted or weaker requirement fails direct comparison | `NONE` | None | None |
| `observe-wire-guidance` | `wire-guidance` | `MANUAL_INSPECTION` | contracts/json/decision.md. Read the entire final contracts/json/decision.md against I-003 and every applicable resulting-authority lock, including legacy paragraphs | Current authority lacks this diagnostic change | Exact `wire-guidance` result and side conditions, including cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | A new code is named but project summary multiplicity is omitted. Any contradictory, omitted or weaker requirement fails direct comparison | `NONE` | None | None |
| `observe-bundle-receipt` | `bundle-receipt` | `STRUCTURED_DATA_CHECK` | Inspection report and CLI renderer via `dart --suppress-analytics run contracts/run_tests.dart --manifest-only`. Compare all final covered bytes and file set with the receipt using the established inventory verifier | Existing receipt does not describe future decision bytes | Exact `bundle-receipt` result and side conditions, including keep protocol and policy versions stable | Require the stated direct comparison. A valid schema cannot prove receipt freshness | One changed normative file retains a previous hash. Any missing file or digest difference fails | `NONE` | None | None |
| `observe-acceptance-guidance` | `acceptance-guidance` | `MANUAL_INSPECTION` | docs/spec/acceptance.md. Read the entire final docs/spec/acceptance.md against I-007 and every applicable resulting-authority lock, including legacy paragraphs and distinguish A-001 through A-011 native, finite, captured, installed and skipped routes per actual host | Current authority lacks this diagnostic change | Exact `acceptance-guidance` result and side conditions, including cover all applicable locks in the cited design transitions, including earlier slices, without creating another source of truth | Require the stated direct comparison. Successful runtime checks cannot prove documentary closure | A captured call is presented as installed process evidence. Any contradictory, omitted or weaker requirement fails direct comparison | `NONE` | None | None |

## Permanent Artifact Admissions

### `protect-project-fields`: project fields

Covers: `project-fields`
Impact: `EXTEND_COVERAGE`
Failure family: Unknown is correct while tool error drops its hint
Failure mode or stable invariant: All eight fields survive with actual project IDs, immutable hints and original channel
Verification owner: Inspection report projection
Current verification gap: Tool errors lose hints
Failing witness: Alternate adapter supplies distinct diagnostics with paths, spans, pointers and hints in both channels — Unknown is correct while tool error drops its hint
Durable and refactor-stable value: Exact tool-error list and original hint values differ. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `protect-safe-projection`: safe projection

Covers: `safe-projection`
Impact: `EXTEND_COVERAGE`
Failure family: Schema accepts dropped hints, leaked secret or lost distinct path
Failure mode or stable invariant: Strict JSON2, exact channel order and membership, valid file spans or null, safe distinguishable display identities and coordinates where available
Verification owner: Inspection report projection
Current verification gap: Tool hints disappear and project exceptions reach consumers as raw text
Failing witness: Multiple channels with ties, exact duplicates, external refusal, project-only faults and unsafe detail — Schema accepts dropped hints, leaked secret or lost distinct path
Durable and refactor-stable value: Any forbidden sentinel, missing value, duplicate or misordered row fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `protect-text-fields`: text fields

Covers: `text-fields`
Impact: `EXTEND_COVERAGE`
Failure family: Correct strings appear under another issue
Failure mode or stable invariant: Every project and literal hint accompanies its own diagnostic
Verification owner: Inspection report projection
Current verification gap: Only severity, code, message and source anchors are printed
Failing witness: Real check with available project IDs and producer-provided recovery hints — Correct strings appear under another issue
Durable and refactor-stable value: Wrong association or missing repeated hint fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/cli_test.dart`

### `protect-sdk-selection`: sdk selection

Covers: `sdk-selection`
Impact: `EXTEND_COVERAGE`
Failure family: Prerelease and missing executable show same recovery or a rejected binary is queried
Failure mode or stable invariant: DART_SDK_NOT_FOUND, DART_SDK_VERSION_UNSUPPORTED or DART_SDK_METADATA_INVALID as applicable plus compatible summary, detected version and real bounds where known, resource and safe repair
Verification owner: Dart runtime preparation
Current verification gap: Only DART_SDK_UNAVAILABLE with exception text
Failing witness: Absent external SDK, unsupported version, malformed metadata, binary mismatch, incomplete Flutter or valid installation including a selected incomplete Flutter cache — Prerelease and missing executable show same recovery or a rejected binary is queried
Durable and refactor-stable value: Mismatch of specific code, supported range, launch log or version publication. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_inspection_test.dart`

### `protect-stage-summary`: stage summary

Covers: `stage-summary`
Impact: `EXTEND_COVERAGE`
Failure family: Summary hides an unclassified exception or repeats for each leaf
Failure mode or stable invariant: One family summary per project and stage with specifics, every distinct specific and every distinct generic, generic-only stages have no synthetic summary
Verification owner: Dart runtime preparation
Current verification gap: Admission stringifies every failure into one broad category
Failing witness: Two projects with zero, one or several typed causes plus generic peers and repeats — Summary hides an unclassified exception or repeats for each leaf
Durable and refactor-stable value: Unexpected family cardinality or absent original detail fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `protect-warm-runtime`: warm runtime

Covers: `warm-runtime`
Impact: `EXTEND_COVERAGE`
Failure family: Correct error appears twice from two launches
Failure mode or stable invariant: Every real supplier retains its own diagnostics and observations with no repeated preflight inside the invocation
Verification owner: Dart runtime preparation
Current verification gap: Warm failures currently repeat an unclassified exception
Failing witness: Two projects reuse successful or failed preparation — Correct error appears twice from two launches
Durable and refactor-stable value: Extra process or stale resource association fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_provenance_inputs_test.dart`

### `protect-runtime-limits`: runtime limits

Covers: `runtime-limits`
Impact: `EXTEND_COVERAGE`
Failure family: Correct code displays a hardcoded limit for another stream
Failure mode or stable invariant: RUNTIME_DEADLINE_EXCEEDED or RUNTIME_OUTPUT_LIMIT_EXCEEDED identifies step, actual bound, units and affected stream or aggregate
Verification owner: Runtime process boundary
Current verification gap: Helper failure strings omit actual thresholds
Failing witness: Version query times out or exceeds a stream or combined output limit — Correct code displays a hardcoded limit for another stream
Durable and refactor-stable value: Vary allowed runner limits and reject any mismatched threshold or wrong first fault. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/runtime_failure_test.dart`

### `protect-process-cleanup`: process cleanup

Covers: `process-cleanup`
Impact: `EXTEND_COVERAGE`
Failure family: A cleanup warning replaces the original failure
Failure mode or stable invariant: Original operation and reason survive, RUNTIME_CLEANUP_UNCONFIRMED stays independent where applicable and prevents later launches
Verification owner: Runtime process boundary
Current verification gap: RuntimeFailure stringification loses operation context
Failing witness: Spawn refusal, bad exit, cancellation, missing EOF or late unreaped child — A cleanup warning replaces the original failure
Durable and refactor-stable value: Missing initial error, false cleanup claim or later launch fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/runtime_failure_test.dart`

### `protect-package-map`: package map

Covers: `package-map`
Impact: `EXTEND_COVERAGE`
Failure family: A guessed local path looks plausible despite a selected workspace map
Failure mode or stable invariant: DART_PACKAGE_CONFIG_MISSING or DART_PACKAGE_CONFIG_INVALID includes actual reason, position when available and observed or explicitly expected location plus external preparation advice
Verification owner: Dart context preparation
Current verification gap: Missing configuration yields only a generic prepared-config requirement
Failing witness: Absent, corrupt, wrong format, incompatible language, missing mapping and valid shared workspace configuration — A guessed local path looks plausible despite a selected workspace map
Durable and refactor-stable value: Wrong resource status, entry location or rejection of the prepared workspace fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_context_test.dart`

### `protect-options-location`: options location

Covers: `options-location`
Impact: `EXTEND_COVERAGE`
Failure family: Correct text carries a shifted endpoint or omits second blocker
Failure mode or stable invariant: DART_OPTIONS_INVALID identifies each independent reported blocker with native code where available, path, exact one-based UTF-16 exclusive range, reason and fix
Verification owner: Dart options validation
Current verification gap: First blocking exception erases the remaining diagnostics and range
Failing witness: Malformed entry YAML, unsupported shape, plugin or experiment, multiple blocking native diagnostics and warning-only controls — Correct text carries a shifted endpoint or omits second blocker
Durable and refactor-stable value: Either endpoint, source path, count or admission difference fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_context_test.dart`

### `protect-include-links`: include links

Covers: `include-links`
Impact: `EXTEND_COVERAGE`
Failure family: Read order connects sibling branches or assigns the initial offset to the leaf
Failure mode or stable invariant: Each distinct anchor and cause retains one shortest proven chain using visited traversal in native order, actual leaf range when established, otherwise parent anchor and proven links only. DART_INCLUDE_CYCLE shows the closing edge
Verification owner: Dart options replay
Current verification gap: Only initial source and formatted nested detail survive
Failing witness: Nested, package, diamond, duplicate, cycle and ambiguous includes — Read order connects sibling branches or assigns the initial offset to the leaf
Durable and refactor-stable value: Any nonexistent edge, wrong tie, missing anchor or false leaf span fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_context_test.dart`

### `protect-include-refusal`: include refusal

Covers: `include-refusal`
Impact: `EXTEND_COVERAGE`
Failure family: Null resolver result is called missing on disk
Failure mode or stable invariant: DART_INCLUDE_UNRESOLVED for null resolution, DART_INCLUDE_NOT_FOUND for confirmed absence, distinct operation and reason for refusal, including early throws
Verification owner: Dart options replay
Current verification gap: Read and resolution faults are flattened on admission
Failing witness: Unresolvable package URI, confirmed missing file and unreadable or wrong-kind target — Null resolver result is called missing on disk
Durable and refactor-stable value: Any absence claim without negative observation or lost refusal fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_context_test.dart`

### `protect-exclusion-source`: exclusion source

Covers: `exclusion-source`
Impact: `EXTEND_COVERAGE`
Failure family: A matching glob is blamed despite successful recovery
Failure mode or stable invariant: Recovered files retain facts, actual unresolved pruning identifies directory, matched pattern and only proven declaring file
Verification owner: Inspection assignment
Current verification gap: Pruning names the directory alone
Failing witness: Directly excluded regular file, pruned folder, overlapping include and shared options — A matching glob is blamed despite successful recovery
Durable and refactor-stable value: Unexpected gap, omitted cause or guessed file fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_context_test.dart`

### `protect-assignment-reasons`: assignment reasons

Covers: `assignment-reasons`
Impact: `EXTEND_COVERAGE`
Failure family: First candidate wins or two projects sharing descriptor collapse
Failure mode or stable invariant: Missing reason and every ambiguous project/context pair agree with actual inventory. Failed precedence and exact E-005 rows survive
Verification owner: Inspection assignment
Current verification gap: Generic assignment messages omit known candidates
Failing witness: Zero, one or multiple candidates with and without discovery gaps — First candidate wins or two projects sharing descriptor collapse
Durable and refactor-stable value: Any pair, assignment or mandatory project and file diagnostic mismatch fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/assignment_test.dart`

### `protect-impact-counts`: impact counts

Covers: `impact-counts`
Impact: `EXTEND_COVERAGE`
Failure family: Sum of per-project impact overcounts overlap
Failure mode or stable invariant: Exactly one global count per distinct failed assignment path and once per listed project, project totals in relevant summaries
Verification owner: Inspection assignment
Current verification gap: No impact counts appear
Failing witness: One admission fault across 200 paths and overlapping unresolved projects plus partial positives — Sum of per-project impact overcounts overlap
Durable and refactor-stable value: Any incorrect global, per-project or falsely causal count fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `protect-cell-errors`: cell errors

Covers: `cell-errors`
Impact: `EXTEND_COVERAGE`
Failure family: Syntax error hides an independent edge or wrong file is blamed
Failure mode or stable invariant: Distinguish failed file unknown, syntax code and native spans, applicable language bounds and operational project failure
Verification owner: Dart acquisition session
Current verification gap: Syntax collapses to one generic message
Failing witness: Non-parsed result, several syntax faults, unsupported override or extraction exception after one edge — Syntax error hides an independent edge or wrong file is blamed
Durable and refactor-stable value: Wrong source, location, channel or lost later fact fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_inspection_test.dart`

### `protect-repeat-identity`: repeat identity

Covers: `repeat-identity`
Impact: `EXTEND_COVERAGE`
Failure family: A new general summary absorbs two required context IDs
Failure mode or stable invariant: Preserve exact mandatory context-specific messages and cardinalities with independent stage recovery guidance where applicable
Verification owner: Dart acquisition session
Current verification gap: Existing conflict rows provide no recovery action
Failing witness: Repeated contexts disagree on descriptors, membership, operands or complete inventories — A new general summary absorbs two required context IDs
Durable and refactor-stable value: Wrong count, message, project, range or eligible fact fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/assignment_test.dart`

### `protect-unresolved-uri`: unresolved uri

Covers: `unresolved-uri`
Impact: `EXTEND_COVERAGE`
Failure family: Identical failure labels collapse two branches
Failure mode or stable invariant: UNRESOLVED_IMPORT identifies source, range, actual specifier and branch ordinal with independent cause-specific actions
Verification owner: Dart directive resolution
Current verification gap: Provenance message omits the actual URI and ordinal
Failing witness: Multiple conditional arms on one span and unresolved import, export or part — Identical failure labels collapse two branches
Durable and refactor-stable value: Any missing ordinal or misattributed URI fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_inspection_test.dart`

### `protect-origin-detail`: origin detail

Covers: `origin-detail`
Impact: `EXTEND_COVERAGE`
Failure family: A denied read is labelled missing or a URL credential leaks
Failure mode or stable invariant: State actual missing proof, safe input and operation where available, including unavailable entry facet in its existing channel
Verification owner: Dart directive resolution
Current verification gap: Catch paths discard lower-level refusal details
Failing witness: Physical, lock, manifest, SDK or mapping proof fails or entry facet is disputed — A denied read is labelled missing or a URL credential leaks
Durable and refactor-stable value: Mismatched refusal, unsafe display or changed admitted edge fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_package_adversarial_test.dart`

### `protect-part-owner`: part owner

Covers: `part-owner`
Impact: `EXTEND_COVERAGE`
Failure family: A forward target disappears or a time limit is called a candidate limit
Failure mode or stable invariant: DART_PART_OWNER_UNPROVEN explains observed gap or true exhausted measure and action at the original directive
Verification owner: Dart membership discovery
Current verification gap: Owner failures outside exhaustion lose specific context
Failing witness: No, conflicting or unproved reciprocal owners, incomplete index or exhausted time or candidate allowance — A forward target disappears or a time limit is called a candidate limit
Durable and refactor-stable value: Wrong limit, source or retained edge fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_part_discovery_test.dart`

### `protect-declaration-cause`: declaration cause

Covers: `declaration-cause`
Impact: `EXTEND_COVERAGE`
Failure family: Main is blamed for companion or missing names inferred after cancellation
Failure mode or stable invariant: Identify real document, section, known span, project, pointer and refusal with recovery
Verification owner: Declaration assessment
Current verification gap: Raw exception text and section summary lose structured detail
Failing witness: Malformed main or companion, unreadable target or interrupted section — Main is blamed for companion or missing names inferred after cancellation
Durable and refactor-stable value: Incorrect attribution, extra read or false absence fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/dart_declarations_test.dart`

### `protect-role-evidence`: role evidence

Covers: `role-evidence`
Impact: `EXTEND_COVERAGE`
Failure family: Same message and apparent partial status hide a wrong binding
Failure mode or stable invariant: Identify failed role or facet with actual scope and original pointer
Verification owner: Declaration assessment
Current verification gap: Unavailable and ambiguous role evidence share a generic message
Failing witness: Competing physical roles, unknown binding or insufficient path evidence — Same message and apparent partial status hide a wrong binding
Durable and refactor-stable value: Role reason, pointer, retained positive or project coverage mismatch fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/declaration_roles_test.dart`

### `protect-acquisition-refusal`: acquisition refusal

Covers: `acquisition-refusal`
Impact: `EXTEND_COVERAGE`
Failure family: Correct scope has wrong failing child or invented successful input
Failure mode or stable invariant: Identify operation, actual resource and safe reason including INPUT_READ_FAILED for otherwise indistinct read failures
Verification owner: Inspection observation boundary
Current verification gap: Generic enumeration text and search-only gap lose operation detail
Failing witness: Accepted policy or hop read fails, inventory refuses prefix or search-only traversal is incomplete — Correct scope has wrong failing child or invented successful input
Durable and refactor-stable value: Wrong resource, gap ownership, operation or observed identity fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/corpus_test.dart`

### `protect-required-probe`: required probe

Covers: `required-probe`
Impact: `EXTEND_COVERAGE`
Failure family: Absent regular entry and refused read both look missing
Failure mode or stable invariant: Pass actual failure and action to affected required unknowns with path and pointer
Verification owner: Inspection observation boundary
Current verification gap: Required probe catches filesystem failures without detail
Failing witness: Shared required target cannot be probed or intermediate component is refused — Absent regular entry and refused read both look missing
Durable and refactor-stable value: Wrong verdict, extra probe or absent reason for attempted failure fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/required_files_test.dart`

### `protect-structural-domain`: structural domain

Covers: `structural-domain`
Impact: `EXTEND_COVERAGE`
Failure family: Right pointer names unrelated missing manifest
Failure mode or stable invariant: Describe precise missing proof with available project, resource, pointer and action
Verification owner: Structural Assessment
Current verification gap: Broad STRUCTURE_UNAVAILABLE messages conflate missing proof and conflicts
Failing witness: Discovery, MAIN, identity, source-root or membership proof incomplete — Right pointer names unrelated missing manifest
Durable and refactor-stable value: Wrong dependency or suppression of known violation fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/membership_test.dart`

### `protect-structural-assertion`: structural assertion

Covers: `structural-assertion`
Impact: `EXTEND_COVERAGE`
Failure family: Every rule inherits the same unrelated gap
Failure mode or stable invariant: Identify unavailable predicate, actual rule, relevant resource and repair
Verification owner: Structural Assessment
Current verification gap: Required assertion may report only its pointer
Failing witness: Placement, occupancy, conditional required or forbidden rule has incomplete inputs — Every rule inherits the same unrelated gap
Durable and refactor-stable value: Wrong predicate, omitted finding or spurious unknown fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/inspection/structure_integration_test.dart`

### `protect-replay-errors`: replay errors

Covers: `replay-errors`
Impact: `EXTEND_COVERAGE`
Failure family: First failure is reported twice while a later resource is silently skipped
Failure mode or stable invariant: Each distinct failure yields INPUT_RECHECK_FAILED with operation, resource and reason, later changes survive and rechecked remains false
Verification owner: ObservedInputs and Inspection completion
Current verification gap: Only first failure reaches the report
Failing witness: Two failed hop or input reads followed by a changed alias and external resource — First failure is reported twice while a later resource is silently skipped
Durable and refactor-stable value: Exact errors, subsequent attempts, throw identity or flag mismatch fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/observations_test.dart`

### `protect-identity-conflicts`: identity conflicts

Covers: `identity-conflicts`
Impact: `EXTEND_COVERAGE`
Failure family: Final bytes match first observation so conflict vanishes
Failure mode or stable invariant: INPUT_CHANGED distinguishes each actual resource, mutation phase and established suppliers with stable recovery
Verification owner: ObservedInputs and Inspection completion
Current verification gap: Different external changes can collapse to one null-path diagnostic
Failing witness: Conflicting suppliers or late changes to repository, alias and distinct external resources — Final bytes match first observation so conflict vanishes
Durable and refactor-stable value: Missing supplier or lost unaffected finding or late reassignment fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/input_mutations_test.dart`

### `protect-completion-order`: completion order

Covers: `completion-order`
Impact: `EXTEND_COVERAGE`
Failure family: Same exit hides wrong status or extra optional access
Failure mode or stable invariant: Original status and exit precedence, cancellation reason and actual known progress with every qualified edge and finding
Verification owner: ObservedInputs and Inspection completion
Current verification gap: Cancelled preparation can look like an unavailable SDK
Failing witness: Clean, negative, partial, pre-Plan rejection and cancellation before, during or after acquisition including empty corpus — Same exit hides wrong status or extra optional access
Durable and refactor-stable value: Divergent event, status, late warning, lost violation or fabricated resource fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/runtime_failure_test.dart`

### `protect-grouped-text`: grouped text

Covers: `grouped-text`
Impact: `EXTEND_COVERAGE`
Failure family: A path or hint is omitted despite correct headings and totals
Failure mode or stable invariant: Only eligible D-006 groups share a message, counts and complete path lists. Render status and progress, causes before consequences, every channel, project, pointer, span and hint
Verification owner: Inspection report and CLI renderer
Current verification gap: Renderer prints each failed message ahead of tool errors and omits hints and project
Failing witness: Repeated failed assignments mixed with pruning, repeated evidence, independent errors and violations — A path or hint is omitted despite correct headings and totals
Durable and refactor-stable value: Expansion mismatch, misgrouping, retained view or reordered cause fails. Extend the owning setup to protect this externally relevant distinction without a separate harness.
Artifact target: `test/cli_test.dart`

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Repository root before checks | External supported Dart on PATH, explicit PUB_CACHE with pinned collection and archive hash, `dart --suppress-analytics pub get --enforce-lockfile` and separate genuine Git and Flutter fixture preparation per CI guide | Locked preparation succeeds outside inspection, with actual platform, SDK and fixture provenance identified |
| Static integrity | Final Dart owners and consumers | `dart --suppress-analytics analyze` and `dcm analyze . --no-analytics` from root | Both clean with no weakened thresholds, graph permissions or suppressions |
| Repository metrics | Stable full checkout | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Complete whole scan, exit 0, no violations or missing scope |
| Owning regressions | Changed suites and all direct consumers at repository root | Focused runs of changed owners including `dart --suppress-analytics test test/dart*_test.dart` and `dart test test/runtime_failure_test.dart`, plus `dart --suppress-analytics test` | All selected cases pass, including unchanged module boundaries, native evidence, policy and invocation controls |
| Contract conformance | Final contract bundle and public consumers | `dart --suppress-analytics run contracts/run_tests.dart` from root | Receipt and complete contract suite succeed with unchanged wire shape |
| Installed process regressions | Repository root with actual SDK-installed candidate EXE, SDK root DART_SDK and prepared Flutter route | `dart --suppress-analytics run test/cli_process_smoke.dart "$EXE"`, `dart --suppress-analytics run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"`, `dart --suppress-analytics run test/dart_resource_process_smoke.dart "$EXE" "$DART_SDK"`, `dart --suppress-analytics run test/physical_path_process_smoke.dart "$EXE" "$DART_SDK"`, `dart --suppress-analytics run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"` | Applicable process suites succeed on named hosts and candidate, preserving runtime, alias, cancellation, delivery and project-code tripwires. Report preparation failures and skips separately, never infer unrun coverage |
| Cross-owner work | Entire combined invocation | Correlate native, lifecycle and view observations across final slices under Work Budget And Cost Displacement | No activity moved to another phase or introduced by combining paths. Any design invalidation stops closure |
| Documentation and canonical routes | All edited links, affected guidance and planning lifecycle | Compare destinations and consumer references with actual owners and verify retained commands and paths. Apply design and contract lifecycle gates and `python3 .agents/scripts/verify_artifacts.py --root .` | No broken link, stale mirror, competing authority or invalid planning placement |
| Fixed-base review | Complete final diff | Review repository standards and acceptance criteria independently against the same fixed base and refresh evidence after edits | Both reviews close all material findings and preserve direct detection in changed consumers |
| Finding disposition | All selected routes | Apply .agents/rules/verification.md to failures, omissions, skips, and durable follow-ups | Fix required issues or report exact blockers. Record commands, host, statuses and justified outstanding items. No failed, missing or blocked required check is counted as success |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active plan and design | Apply docs/planning/README.md after acceptance and integration and verify resulting references | Keep both active until their own closure conditions hold, then move completed artifacts to history with filenames preserved |
