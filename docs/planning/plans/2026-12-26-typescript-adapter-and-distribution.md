# Change Contract

## Goal

Archway checks prepared TypeScript 7.1.2 and Dart projects together with full applicable rule parity, one permission graph and explicit gaps. Users get one authenticated platform archive, offline TypeScript inspection for npm and pnpm workspaces, planned queries and a single current policy and result contract. Archway inspects its Dart integration and verifies the isolated Go compiler separately.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `typescript` | docs/planning/designs/2026-12-26-typescript-adapter-and-distribution.md |
| Research | none | none |
| PLAN | none | none |
| Other | `s-001` | user request |
| Other | `s-002` | docs/planning/designs/2026-12-21-multilingual-plan-and-inspection.md |
| Other | `s-003` | docs/adr/README.md |
| Other | `s-004` | docs/adr/ADR-0012-isolate-bounded-execution.md |
| Other | `s-005` | docs/adr/ADR-0011-share-bounded-acquisition.md |
| Other | `s-006` | docs/adr/ADR-0008-use-dart-io.md |
| Other | `s-007` | architecture.yaml |
| Other | `s-008` | lib/src/cli/cli.dart |
| Other | `s-009` | lib/src/inspection/inspection_adapter_binding.dart |
| Other | `s-010` | lib/src/runtime/runtime_process.dart |
| Other | `s-011` | lib/src/core/plan/project_format.dart |
| Other | `s-012` | lib/src/core/plan/repository_path.dart |
| Other | `s-013` | lib/src/adapters/dart/project_format.dart |
| Other | `s-014` | lib/src/adapters/dart/directives.dart |
| Other | `s-015` | lib/src/adapters/dart/packages.dart |
| Other | `s-016` | contracts/json/policy.schema.json |
| Other | `s-017` | contracts/json/public-result.schema.json |
| Other | `s-018` | contracts/json/public-contract.md |
| Other | `s-019` | contracts/README.md |
| Other | `s-020` | lib/src/bootstrap/bootstrap.dart |
| Other | `s-021` | README.md |
| Other | `s-022` | tool/ci/README.md |
| Other | `s-023` | .github/workflows/dart-package.yml |
| Other | `s-024` | AGENTS.md |
| Other | `s-025` | lib/src/core/assessment/project_evidence.dart |
| Other | `s-026` | lib/src/inspection/inspection.dart |
| Other | `s-027` | contracts/json/export-diagnostics.schema.json |
| Other | `s-028` | lib/src/cli/invocation.dart |
| Other | `s-029` | docs/adr/ADR-0002-recheck-original-inputs.md |
| Other | `s-030` | /private/tmp/aw-single.fw1UB51T/evidence/getsrc.sh |
| Other | `s-031` | /private/tmp/aw-single.fw1UB51T/evidence/compile-go.sh |
| Other | `s-032` | /private/tmp/aw-single.fw1UB51T/evidence/bridge.go |
| Other | `s-033` | /private/tmp/aw-single.fw1UB51T/evidence/README.md |
| Other | `s-034` | lib/src/adapters/dart/dart_adapter.dart |
| Other | `s-035` | lib/src/adapters/dart/runtime.dart |
| Other | `s-036` | lib/src/observations/observed_inputs.dart |
| Other | `s-037` | lib/src/inspection/origin_proof.dart |
| Other | `s-038` | lib/src/core/plan/plan.dart |
| Other | `s-039` | lib/src/core/assessment/placement.dart |
| Other | `s-040` | lib/src/policy_loading/policy_schema.dart |
| Other | `s-041` | lib/src/core/plan/policy_definition.dart |
| Other | `s-042` | tool/validation/generate_policy_path_pattern.dart |
| Other | `s-043` | tool/validation/generate_contracts.dart |
| Other | `s-044` | contracts/json/oracle/policy.dart |
| Other | `s-045` | contracts/run_tests.dart |
| Other | `s-046` | lib/src/cli/cli_output.dart |
| Other | `s-047` | test/dart_only_test.dart |
| Other | `s-048` | test/inspection/callback_publication_test.dart |
| Other | `s-049` | test/cli_test.dart |
| Other | `s-050` | .agents/rules/verification.md |
| Other | `s-051` | .agents/rules/testing.md |
| Other | `s-052` | .agents/rules/readme.md |
| Other | `s-053` | .agents/rules/repository-inspection.md |
| Other | `s-054` | .agents/skills/change-verification/SKILL.md |
| Other | `s-055` | docs/planning/README.md |
| Other | `s-056` | docs/adr/ADR-0004-share-plan-decisions.md |
| Other | `s-057` | lib/src/cli/skill.dart |
| Other | `s-058` | lib/src/inspection/include_trace.dart |
| Other | `s-059` | lib/src/core/assessment/report.dart |
| Other | `s-060` | lib/src/core/assessment/assessment.dart |
| Other | `s-061` | lib/src/policy_loading/policy_admission.dart |
| Other | `s-062` | test/self_check_test.dart |
| Other | `s-063` | test/bootstrap_test.dart |
| Other | `s-064` | test/cli_project_versions_test.dart |
| Other | `s-065` | test/contracts/json_schema_test.dart |
| Other | `s-066` | test/runtime_failure_test.dart |
| Other | `s-067` | test/plan_conformance_test.dart |
| Other | `s-068` | test/inspection/session_lifecycle_test.dart |
| Other | `s-069` | test/inspection/declaration_roles_test.dart |
| Other | `s-070` | test/inspection/report_integration_test.dart |
| Other | `s-071` | test/contracts/generation_test.dart |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `SEAM_MIGRATION`, `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `require-decision-continuity` | A successor silently drops inherited constraints. | A-018, D-001, D-003, D-004, D-005, D-006, D-009, D-010, I-001, R-008 | Unit 1 | `decision-continuity` |
| `require-compiler-build` | A target helper is built from untrusted inputs or uses ambient libraries. | D-003, I-013, I-014, R-003, R-005, H-001 | Unit 1 | `compiler-build` |
| `require-duplex-lifetime` | Single-write or interactive operation completes before exit and both EOFs. | D-004, I-011, R-008 | Unit 2 | `duplex-lifetime` |
| `require-interruption-drain` | Late events restart canceled work or allow launches after failed cleanup. | A-009, D-004, I-011 | Unit 2 | `interruption-drain` |
| `require-cleanup-cost` | Cleanup issues new work or extends its deadline. | D-004, D-006, A-016 | Work Budget And Cost Displacement and Unit 2 | `cleanup-cost` |
| `require-trusted-launch` | An untrusted helper starts before verification. | A-005, D-003, I-012, R-003 | Unit 3 | `trusted-launch` |
| `require-frame-integrity` | A stale or malformed frame crosses a request boundary. | D-004, I-011, I-012, I-013 | Unit 3 | `frame-integrity` |
| `require-exchange-budget` | A limit is enforced after allocating or consuming excess data. | A-008, D-004, R-008 | Unit 3 | `exchange-budget` |
| `require-construction-cost` | Eager startup moves work ahead of admission. | D-003, D-004, A-016 | Work Budget And Cost Displacement and Unit 3 | `construction-cost` |
| `require-virtual-access` | The compiler escapes the prepared filesystem. | D-005, I-010, I-013, R-008 | Unit 4 | `virtual-access` |
| `require-physical-replay` | A changed route is lost between reconstruction and final replay. | A-007, D-005, D-006, I-010 | Unit 4 | `physical-replay` |
| `require-replay-cost` | A lost replay group skips local recovery or causes extra compiler work. | D-005, A-007, A-016 | Work Budget And Cost Displacement and Unit 4 | `replay-cost` |
| `require-config-expansion` | Context expansion merges distinct compiler configurations. | D-006, I-013 | Unit 5 | `config-expansion` |
| `require-occurrence-inventory` | A dependency slot loses its identity, type flag or position. | D-007, I-013 | Unit 6 | `occurrence-inventory` |
| `require-native-resolution` | The wrong binding or condition supplies the resolved target. | A-010, D-007, I-013, R-002 | Unit 7 | `native-resolution` |
| `require-format-grammar` | Plan and placement disagree about a legal native name. | D-002, I-009, I-012 | Unit 8 | `format-grammar` |
| `require-catalog-derivation` | A stale vocabulary silently reclassifies a subpath or prefix-only name. | D-002, I-017, R-003 | Unit 8 | `catalog-derivation` |
| `require-project-request` | An invalid project acquires a supplier or loses its config. | D-002, D-006, I-009 | Unit 9 | `project-request` |
| `require-context-coverage` | A source disappears when compiler membership is incomplete. | A-006, D-006, I-010, I-012 | Unit 9 | `context-coverage` |
| `require-freeze-cost` | A project is relaunched per file or membership is rescanned. | D-004, D-006, D-009, A-016 | Work Budget And Cost Displacement and Unit 9 | `freeze-cost` |
| `require-delivery-recovery` | Worker delivery loss hides original evidence or restarts a compiler. | R-008, D-006, A-006 | Temporal Surface Closure and Unit 9 | `delivery-recovery` |
| `require-manifest-constraints` | A declaration inherits the wrong workspace or manager. | D-008, I-012 | Unit 10 | `manifest-constraints` |
| `require-declaration-enforcement` | An override or successful import disguises an undeclared dependency. | A-012, D-008, I-009, R-004 | Unit 10 | `declaration-enforcement` |
| `require-npm-instance` | A hoisted npm instance borrows another lock entry. | D-008, R-004, I-012 | Unit 11 | `npm-instance` |
| `require-pnpm-instance` | A pnpm instance borrows a different peer snapshot. | D-008, R-004, I-012 | Unit 12 | `pnpm-instance` |
| `require-origin-reduction` | Unsupported proof certifies a target or poisons a valid sibling. | A-011, D-008, R-004, R-007 | Unit 13 | `origin-reduction` |
| `require-builtin-selection` | A shadowed builtin bypasses ownership rules. | A-017, D-002, D-007, D-008, I-017 | Unit 13 | `builtin-selection` |
| `require-strict-modules` | Strict findings reject valid declarations or miss scripts. | D-007, D-009, R-002 | Unit 13 | `strict-modules` |
| `require-ordered-commit` | Partial or late facts survive a failed commit. | A-013, D-009, I-010 | Unit 13 | `ordered-commit` |
| `require-mixed-parity` | The combined graph loses a violation or invents a process import. | A-001, R-001, R-002, D-001, D-009, I-009 | Unit 13 | `mixed-parity` |
| `require-recurring-cost` | A phase regression is hidden by aggregate performance. | A-016, R-008, R-009, H-002, D-004, D-005, D-006, D-009 | Work Budget And Cost Displacement and Unit 13 | `recurring-cost` |
| `require-completion-qualification` | Partial evidence exposes completion-only results. | R-008, s-002/D-008/temporal, s-002/A-022 | Temporal Surface Closure and Unit 13 | `completion-qualification` |
| `require-committed-recheck` | Callback replay rewrites the committed report. | R-008, s-002/D-008/atomicity, s-002/A-022 | Temporal Surface Closure and Unit 13 | `committed-recheck` |
| `require-callback-failure` | Callback failure is retried, converted or rendered. | R-008, s-002/D-008/atomicity, s-002/A-022 | Temporal Surface Closure and Unit 13 | `callback-failure` |
| `require-archive-integrity` | A partial replacement is accepted as authentic. | A-005, D-003, I-014 | Unit 14 | `archive-integrity` |
| `require-offline-pair` | A platform distribution requires local developer tools. | D-003, I-014, R-003 | Unit 14 | `offline-pair` |
| `require-install-cost` | An ordinary check repeats distribution work. | D-003, D-010, A-016 | Work Budget And Cost Displacement and Unit 14 | `install-cost` |
| `require-public-recognition` | A path or selector changes meaning across public routes. | A-003, D-002, I-003, I-009 | Unit 15 | `public-recognition` |
| `require-composition-isolation` | Private suppliers leak or production imports escape self-inspection. | A-002, R-005, R-007, D-001, I-002, I-008 | Unit 15 | `composition-isolation` |
| `require-public-retirement` | A legacy consumer survives the public cutover. | A-014, D-010, R-006, I-003, I-004, I-005, I-007 | Unit 15 | `public-retirement` |
| `require-command-behavior` | Command output or write behavior changes outside the authorized switch. | A-015, D-010, I-008 | Unit 15 | `command-behavior` |
| `require-installed-release` | An installed release loses its compiler after update. | A-004, D-003, D-010, I-014, H-003 | Unit 15 | `installed-release` |
| `require-public-reference` | The public reference misstates support or recovery. | A-019, I-006, D-010 | Unit 15 | `public-reference` |
| `require-distribution-guide` | Installation instructions omit a valid route. | A-020, I-015, D-003, D-010 | Unit 15 | `distribution-guide` |
| `require-contributor-guidance` | Contributor or synchronized guidance drifts from CLI behavior. | A-015, I-016, D-001, D-003, D-010 | Unit 15 | `contributor-guidance` |
| `require-query-cost` | Planned queries access compiler inputs. | D-002, D-010, A-016 | Work Budget And Cost Displacement and Unit 15 | `query-cost` |
| `require-scope-limits` | Unsupported projects silently acquire fabricated evidence. | R-007, D-001, D-003, D-008 | Out of Scope and Unit 15 | `scope-limits` |

## Repository Evidence

- `lib/src/cli/cli.dart:31` / CLI composition: The default contains Dart alone. The same captured bindings feed Inspection at line 77 and policy formats at line 105 -> Keep private mixed work behind injection until the coordinated switch.
- `lib/src/inspection/inspection_adapter_binding.dart:11` / Binding capture: The collection derives formats and indexed suppliers together -> Register once and derive both routes.
- `lib/src/adapters/dart/dart_adapter.dart:33` / Dart supplier: The opener returns admission and the session supplies acquisition and retirement -> Use the same boundary without copying Dart preparation.
- `lib/src/runtime/runtime_process.dart:329` / Stdin lifetime: The supervisor closes input after one write and independently waits for output and exit -> Add duplex support at this owner and retain single-input probe behavior.
- `lib/src/adapters/dart/runtime.dart:45` / SDK probe: Dart runtime selection uses the existing process service -> Recheck the original installed probe after changing the supervisor.
- `lib/src/observations/observed_inputs.dart:18` / Physical journal: One ledger retains original routes, hops and conflicts -> Keep host comparison temporary and replay through this ledger.
- `lib/src/inspection/inspection.dart:314` / Project lifecycle: Admission precedes acquisition at 336, retirement at 351 and recheck at 517 -> Separate native process lifetimes without a new coordinator.
- `lib/src/core/assessment/project_evidence.dart:187` / Request: The request already carries the project, expected files, options and declaration demand -> Propagate the additional config with the project.
- `lib/src/core/assessment/project_evidence.dart:723` / Commit: One recorder appends fact and locus together -> Complete all native validation before recording.
- `lib/src/inspection/origin_proof.dart:3` / Proof reduction: Unknown evidence is distinct from inapplicability -> Use this distinction for both lock readers.
- `lib/src/core/plan/project_format.dart:190` / Selectors: Format predicates accept generated patterns or a bounded vocabulary and URI comparison uses the head -> Keep full subpaths and scope rules with the supplying format.
- `lib/src/core/plan/plan.dart:891` / Active dispatch: The active namespace dispatch controls use and package selectors -> Route examples and permission checks through that decision.
- `lib/src/cli/invocation.dart:189` / Named query: CLI checks the selector and supplied specifier against the active format -> Exercise mismatch and inactive namespace rejection on planned paths.
- `lib/src/core/assessment/placement.dart:745` / Placement: Folded dispatch consumes literal prefixes at variable depths -> Prove scoped names and new component boundaries against independent witnesses.
- `lib/src/core/plan/repository_path.dart:3` / Portable paths: Bracket rejection is shared between literal paths and globs -> Change all path consumers with the schema and preserve unrelated portability rules.
- `lib/src/policy_loading/policy_schema.dart:526` / Project validation: A closed three-field check follows adapter lookup. Binding at line 194 constructs the detached project -> Require config only for the supplier declaring it.
- `lib/src/core/plan/policy_definition.dart:114` / Project value: A project stores its format and package roots without config -> Extend detached data and keep handles out.
- `contracts/json/policy.schema.json:23` / Policy: The project discriminator only admits Dart -> Replace with the closed discriminated project union.
- `contracts/json/public-result.schema.json:1126` / Results: Coverage requires Dart and references its context only -> Extend coverage and relation vocabulary at the schema owner.
- `tool/validation/generate_policy_path_pattern.dart:56` / Selector projection: The renderer supplies Dart selectors from policy definitions -> Keep Dart projection narrow when broadening public selectors.
- `tool/validation/generate_contracts.dart:242` / Derivatives: The generator projects selectors, version constants and export diagnostics before hashing -> Change generation and all consumers together.
- `contracts/json/oracle/policy.dart:194` / Contract oracle: The binding lookup filters Dart and lines 378–415 use pubspec, Dart sections and package keys -> Derive vocabulary from the authoritative format and independently verify semantic examples.
- `contracts/run_tests.dart:24` / Receipt: The inventory compares actual files and hashes -> Refresh design revision and receipts with every contract change and prove meaning separately.
- `lib/src/cli/cli_output.dart:222` / Envelope: The renderer uses the compiled response version -> Verify early failures and export errors alongside successful commands.
- `lib/src/cli/invocation.dart:294` / Template: Argument admission defaults to Dart and rejects any alternative before Bootstrap -> Switch CLI and writer together.
- `lib/src/bootstrap/bootstrap.dart:17` / Writer: Initialization checks the template before preflight -> Retain conflict and no-write semantics for either starter.
- `test/dart_only_test.dart:143` / Negative controls: The current invalid-template cases include TypeScript -> Retarget refusal coverage while making TS a positive case.
- `architecture.yaml:35` / Grants: CLI depends on the Dart adapter. Runtime has no project grants at lines 84–90 -> Grant only consumed TS surfaces and keep Go separate.
- `tool/ci/README.md:36` / Distribution: The installed route requires Dart-only delivery -> Preserve that route and distinguish paired archives in the owning guide.
- `.github/workflows/dart-package.yml:40` / Build hosts: Three runners exercise Git installation and lifecycle checks at lines 132–145 -> Require independent archive evidence on the same host families.
- `docs/adr/ADR-0012-isolate-bounded-execution.md:27` / Inherited policy: All unaffected decisions of ADR-0011 carry forward -> Supersede through the catalog before widening composition.
- `docs/adr/ADR-0011-share-bounded-acquisition.md:198` / Costs: Independent changes require paired work, timing and memory evidence -> Measure from the first relevant change and at integration.
- `lib/src/observations/observed_inputs.dart:520` / Lost replay delivery: The dispatcher repeats the full failed group locally and attaches the original delivery failure -> Account for required local recovery separately from compiler launch limits.
- `lib/src/inspection/inspection.dart:202` / Lost discovery delivery: Inspection falls back to local corpus enumeration -> Retain complete local enumeration before admitting projects.
- `lib/src/inspection/inspection.dart:568` / Completion: Only a complete evaluation releases missing dependencies and unmatched warnings. Lines 594–636 construct the report before notifying once and recheck the original ledger -> Preserve qualification, commit and reentrant freshness as distinct from per-cell publication.
- `lib/src/cli/cli.dart:77` / Rendering: CLI awaits Inspection with the supplied listener before rendering -> Preserve synchronous listener exceptions, stack and empty streams.
- `test/inspection/callback_publication_test.dart:49` / Existing callback protection: Successful rechecks of freshness after input mutation report stale data without changing the committed payload. Lines 88–120 cover synchronous failure -> Retain these controls and exercise the same boundaries on the mixed candidate.
- `test/cli_test.dart:36` / CLI callback protection: Both output modes check callback timing and exception identity -> Preserve existing protection and repeat at public adoption.

## Boundaries

Owner: CLI owns public selection and rendering. Policy Loading validates captured formats. Plan owns permissions. Inspection coordinates discovery, proofs and sessions. Assessment owns cells, qualification, publication and judgments. Execution owns bounded scheduling. Observations owns physical evidence and replay. Runtime owns processes. The Dart TS supplier owns translation, package joins and catalogs. Its Go peer owns compiler interpretation. Release engineering owns trusted pairing.
In Scope: Implement the complete indexed TypeScript design R-001 through R-009, D-001 through D-010 and I-001 through I-017 with every A-001 through A-020 oracle. References below are to that design, including each cited record’s full scope, direct observations, exceptions, side conditions and rejected proxies. A narrower early observation must be repeated at its final integrated boundary.
Out of Scope: R-007 defers Yarn including Plug’n’Play, Go language inspection, other compiler families and implicit framework edges. D-001 and D-003 exclude plugin selection, synthetic process imports, a second policy engine, runtime Node, WASM, FFI and project code execution. D-008 leaves unsupported demanded proofs visibly unresolved. Maintainer-only catalog derivation confers no runtime dependency.
Source of Truth: Preserve the D-001 allocation and D-002 detached format. Schemas own wire shape and versions. Generate their projections, including Dart-specific selector patterns, without leaking the combined grammar into Dart. Supply Node data only by D-002 and I-017 and embedded library names from the pinned build. Derive help and synchronized skill content from CLI owners. Remove manual Dart-only filters from general consumers. A closed decoder check protects supported structural forms only. Tests consume owner vocabulary and prove worked decisions independently. Every derived copy must agree with its producer at regeneration and release. No independent registries, test allowlists or persistent compiler cache.
Compatibility: Keep existing public policy 4, response 6, Git installation, default template, current Dart SDK behavior and rejection of unsupported public inputs through Unit 14. Private supplier exercises use the existing injected boundary, never a second public dialect or switch. D-010 replaces both versions in one release, including early errors, export, fixtures, receipts, generated references, skills and outside readers. Existing Dart policies change version alone. No dual reader, converter, persistent data migration or old helper fallback. Keep the installed Git route for Dart and policy-only commands. Missing or mismatched trusted tooling means localized incomplete TS inspection with recovery, never a silent clean result.
Order Constraints: The single release needs all fifteen units because compiler evidence, per-manager proofs and packaging converge on one verified mixed supplier and incompatible consumer switch. Separate contracts would duplicate that acceptance and retirement boundary. Each unit must build and remain usable and independently reversible before its consumers land. Sizes count added and removed handwritten lines including guidance and proof. They are review estimates, not quotas. Reassess actual churn before adoption. Keep mechanical tables and generated output separate from substantive review. Each unit can land after its listed producers without any later result. Deliver ownership and policy grants with first real use, no speculative public API. Verify each private capability at its real boundary before adoption. Test the complete unpublished candidate before replacement, then retire displaced paths in that same change. Never ship partial parity. Reverse dependent changes first. H-001, H-002 or H-003 requires architecture re-entry before proceeding.
Temporal Surface Closure: Enforce D-004 through D-006 and D-009 throughout launch, callbacks, cancellation, ordered drain, terminal exit, detachment and replay. Preserve the first sorted project rule and full local recovery on failed discovery or replay delivery. One outstanding host request, no recursive child call, no late writes or renewed issuance. Keep consuming pipes independently. Drain issued work and retire every detached session before independent final verification even after failure. Preserve the prior multilingual design s-002 D-008 and A-022 checked-input boundary. Offer onCheckedInputs once only after a complete report has committed, rechecking the original ledger afresh without changing the result. Synchronous failure propagates unchanged without rollback, retry, report return or CLI rendering.
All-Or-Nothing Failure Boundary: Validate identities, bounds, ordered slots and terminal accounting at their owning boundaries. Resolve and attribute each fact before its irreversible joint locus append. Retain only the valid committed prefix through later failure and keep gaps separate from violations. Completion requires successful protocol termination and recheck. Authenticate and verify the entire candidate before distribution replacement. On failed assembly or verification keep the prior usable release. Existing starter partial-write reporting and export overwrite semantics remain unchanged.
Negative Proof And Fixture Quarantine: Unknown adapters, fabricated catalogs, project binaries, links, forged protocol records and unsupported evidence cannot cross their designated gates. Observe effects from entry through late completion with a valid paired control. Keep fault injection, alternate suppliers and fixture values outside installed selection, schema authority and release pins. Transfer old TS refusal cases to unsupported inputs. Preserve every other independent guarantee.
Bounded Recognition Scope: D-002 governs exact suffixes, names, selectors, literal square brackets, glob and project admission. Preserve existing format-specific precedence and unrelated path prohibitions. D-004 closes frame kinds and limits before use. D-005 bounds virtual operations to admitted prepared endpoints. D-007 and D-008 use the pinned compiler and selected instances for explicit sites. Stop at the first invalid boundary for that request, preserve independent evidence, never infer from textual scans or run extensions.
Work Budget And Cost Displacement: Apply D-004 per child including launch, 60 seconds, 8 MiB encoded frame, 4 MiB file, 256 MiB total stdin, 128 MiB stdout, 64 KiB stderr, 200000 probes and 100000 positions. Admission copies stay within 256 MiB per project until comparison ends. Construction and reset open each used binding once, authenticate the complete helper before each launch and never preload package trees. Mutation and replay require fresh full input comparison and independent final verification of every original route even on failure. Allow the required full local discovery after lost discovery delivery and local replay of every original row in a lost replay group, retaining the delivery failure and incomplete verdict even if local recovery succeeds. Freeze and publication permit independent corpus discovery, positive membership, at most one child per project per phase and ordered single transfer, never a complement scan or retained process. Installation permits full candidate verification and paired replacement only. Query and read permit existing policy and requested output processing with no native project work. Cleanup and rollback drain only issued work, release once, keep the existing two-second process cleanup guard and stop further launches after unconfirmed cleanup. Preserve inherited work counts, native fast paths and Execution bounds. D-004 prohibits retrying or silently splitting a TS compiler exchange only. Preserve fresh native read reentry and retry under the existing pending-read rules. Do not shift work across phases.

## Execution Units

### [ ] Unit 1: Build the pinned private compiler

Owner: Release engineering
Boundary: Authenticated build and native dependency boundary. Estimate ~975 substantive lines (+600 / −25 code and guidance, 350 proof churn). Toolchain metadata and compiled artifacts excluded.
Verification Profile: `BUILD_OR_CI`
Change: Adopt I-001 with reciprocal history before widening private implementation, preserving the public restriction until D-010. Build the future private Go executable inside the locked E-047 module without version overrides. Include matching default libraries, lock toolchain and dependencies, validate target and expose compiler and protocol identity through the private exchange. Exercise the real embedded library path with no project filesystem fallback. Establish separate Go build, dependency, static and semantic checks and their CI inputs. Keep platform outputs outside source and policy scope.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `decision-continuity` | Current bounded execution decision | Adopt the successor and update catalog history | Only the authorized restrictions change and all inherited constraints remain effective | Preserve existing public behavior until the switch and report actual implementation state |
| `compiler-build` | Authenticated pinned compiler and locked inputs | Build and inspect each target helper and run its embedded library lookup | Version, target, protocol, dependency provenance and standard libraries match the authenticated build | Separate Go dependency review, compilation, static analysis and semantic checks. No version override, project import or runtime toolchain |

Depends On: None

### [ ] Unit 2: Supervise duplex child execution

Owner: Runtime
Boundary: Shared child lifetime and stream budgets. Estimate ~1095 substantive lines (+485 / −145 code and guidance, 465 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Extend the existing supervisor for independent framed reads and flushed writes. Provide the execution boundary for the private peer built in Unit 1. Keep the current Dart SDK probe on its original single-input contract using the same lifetime and cleanup guards. Support one live exchange, cancellation, rejection and EOF without policy or TS dependencies. Prove the transport against real child pipes before allowing compiler traffic.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `duplex-lifetime` | Single-input Dart SDK probe and a real bidirectional child | Overlap writes, fragmented output, stderr pressure and exit | Both modes finish only after the required input closure, successful exit and both EOFs | Arm guards before any write. No change to existing launch environment or SDK lookup |
| `interruption-drain` | Real child with blocked delivery or pending callback | Cancel or fail at each lifecycle transition including late spawn and reentry | No new work, late writes or double settlement. Confirmed local failure allows a fresh job, unconfirmed cleanup bans launches | Keep two-second cleanup deadline, cell failures and stack attribution. Repeat with TS callback traffic when connected |
| `cleanup-cost` | Pending work at exit | Fail, drain and roll back private work | Only issued work settles, resources release once under existing cleanup bounds and independent replay stays outside retirement | No new acquisition, child retry, derivation, publication from cleanup or retained compiler state. Repeat with real supplier |

Depends On:
- Unit 1 — produces: private process protocol and successor authorization; consumed as: real peer for streaming exchange under the new boundary

### [ ] Unit 3: Authenticate and bind the compiler channel

Owner: TypeScript binding
Boundary: Private launcher and closed session protocol. Estimate ~1070 substantive lines (+610 / −15 code and guidance, 445 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Connect the trusted build to Runtime from the future Dart supplier. Update root ownership and actual grants on first use. Check launch provenance on both delivery routes. Implement both sides of the D-004 handshake, frame limits, ordering and terminal accounting. Exercise a real compiler identity exchange and reject corrupt or foreign peers. No public registration.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `trusted-launch` | Real launcher, trusted development build or paired archive | Resolve and verify the helper at every launch | Only verified bytes for the configured target outside inspected inputs can start | Direct launch with explicit environment. Repeat after admission, through the actual installed product at cutover |
| `frame-integrity` | Matched child and request with known source identities | Exchange sequenced host frames and terminal records | Exactly one host request outstanding, flushed nonrecursive response, no unbound or trailing records accepted | Validate every D-004 identity, length before allocation and closed kinds before use. Stop and drain on rejection |
| `exchange-budget` | A valid exchange at each independent resource boundary | Transfer data while applying the complete D-004 envelope | Legal below-limit and equal-limit cases finish. First excess stops issuance and drains under cleanup guard | Count both directions before allocation or use, include launch time and retained response bytes. Apply again with real file, probe and position producers |
| `construction-cost` | Fresh runtime and compiler peer | Construct the binding and reset between invocations | One binding per used supplier, inert until demanded. Validate the selected helper before each launch | No eager compiler or repository scan. Repeat at actual admission and integration |

Depends On:
- Unit 1 — produces: target-specific helper with embedded resources and build identity; consumed as: trusted launch candidate and peer
- Unit 2 — produces: duplex process lifetime; consumed as: framed channel with bounded cleanup

### [ ] Unit 4: Mediate compiler filesystem access

Owner: Observations and the TS host boundary
Boundary: Read-only project observations and comparison lifetime. Estimate ~1180 substantive lines (+695 / −30 code and guidance, 455 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Back the native config and program hosts with one read-only virtual filesystem. Supply answers through Dart observations, retain refusals before native projection and compare fresh responses against the bounded admission set. Preserve original routes through independent verification. Demonstrate actual compiler reads and replay with prepared input, including failed reads.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `virtual-access` | Prepared tree with allowed and forbidden physical endpoints | Read config and source through both real hosts | Only permitted project lookups reach Dart and only embedded resources bypass it. Absence differs from refusal | No host fallback, mutations, project execution, extensions, content mappers, network or credential exposure |
| `physical-replay` | Aliased and failed lookups, including negative probes and ordered listings | Reconstruct, mutate again and perform independent final replay | Each original route, hop and typed failure is verified even after earlier failure. Changed evidence stays localized and incomplete | Full fresh comparisons by role and route before reuse. Release bounded copies on mismatch, cancellation or completion. Repeat through real sessions and diagnostics Only for the late typed-failure comparison, apply the narrow chronology exception recorded in its Verification Matrix row; all other controls retain the original Verification Gate. |
| `replay-cost` | Bounded journal with aliases and repeat lookups | Change inputs and replay after success and failure | Demand reads and fresh comparisons precede independent replay. Local recovery covers each lost group in full and leaves the verdict incomplete | No scan of unused installed trees or bypass of existing reuse limits |

Depends On:
- Unit 3 — produces: authenticated sequenced exchange; consumed as: single outstanding filesystem request and reply

### [ ] Unit 5: Expand native configuration membership

Owner: Go compiler integration
Boundary: Effective contexts and native positive membership. Estimate ~955 substantive lines (+525 / −10 code and guidance, 420 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Interpret the explicit config, extends and reference closure using the virtual host. Emit deterministic effective descriptors, ordered include routes, source memberships, exclusions and diagnostic evidence. Preserve multiple effective contexts for a shared file. Return membership evidence without starting operand extraction.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `config-expansion` | Solution config with extends, references and overlapping native sources | Expand native configuration during admission | Canonical config paths, ordered reference paths, deterministic effective option digests, compiler version and positive memberships distinguish each effective context | Diagnose cycles, missing sources, unsupported options and required plugins with original include routes. No operand work |

Depends On:
- Unit 4 — produces: virtual compiler hosts; consumed as: config discovery and source lookups

### [ ] Unit 6: Enumerate ordered dependency occurrences

Owner: Go compiler integration
Boundary: Syntax, source coordinates and module status. Estimate ~955 substantive lines (+535 / −5 code and guidance, 415 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Extract the D-007 occurrence inventory for each requested source from the compiler. Keep candidate require sites for binding, type flags, original text, UTF-16 locations, repeat order, malformed regions and module status. Keep actual missing targets distinct from syntax uncertainty. Enforce position limits while producing the inventory.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `occurrence-inventory` | Hand-annotated TS, TSX, MTS, CTS and declaration files | Enumerate native syntax in source order | D-007 kinds, type flags, source spelling, branch, UTF-16 ranges, repeat positions, module status and syntax gaps are preserved | No manufactured implicit imports. Keep candidate calls for binding. Bound position production before transfer |

Depends On:
- Unit 5 — produces: config-bound native files and options; consumed as: source and context for occurrence enumeration

### [ ] Unit 7: Resolve occurrences in their native mode

Owner: Go compiler integration
Boundary: Binding and target evidence. Estimate ~1055 substantive lines (+565 / −35 code and guidance, 455 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Bind and resolve the ordered inventory. Handle literal CommonJS misses, shadowing, redirected projects, conditional exports, aliases, selected paths, links, types, library replacement and explicit references. Emit mode-specific target evidence or a localized gap. No package authorization in Go.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `native-resolution` | Same literal in different configs and lexical scopes | Bind every occurrence and resolve using its native mode | Exact target, original link path, mode and aliases or explicit bounded gap for every D-007 case | Use pinned compiler. Preserve useful evidence beside syntax or resolution failures. Recheck strict cases and all public facts at integration |

Depends On:
- Unit 6 — produces: ordered native occurrence inventory; consumed as: sites for binding and resolution

### [ ] Unit 8: Admit detached TypeScript vocabulary

Owner: Plan and the TS format supplier
Boundary: Private format and selector semantics. Estimate ~1190 substantive lines (+660 / −105 code and guidance, 425 proof churn). Generated catalog data excluded.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add the bounded format capabilities, generate and consume the supplier catalogs, preserve the Dart projection and exercise real named queries and placement through private composition. Use the existing format dispatch for full keys, original specifiers and declarations. Keep bracket path acceptance and public schema changes for the coordinated switch. Include only used grants.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `format-grammar` | Private mixed composition with planned names | Admit names, examples and package bindings through detached formats | TS package heads, scoped components, dots, initial digits, sections, strict option and full use keys agree through Plan and placement | Preserve Dart alphabet and negative cases. No compiler lookup, invented origin or public activation |
| `catalog-derivation` | Authenticated default Node reference and pinned TypeScript libraries | Generate supplier vocabulary and evaluate private planned queries | Closed bare and prefixed spellings preserve full keys, exact case and subpaths. ts_lib uses canonical names only | Maintenance generation on deliberate update only. No user or project catalog, declaration, entry or Node launch for these lookups Only for the late exhaustive inventory/query control, apply the narrow chronology exception recorded in its Verification Matrix row; all other controls retain the original Verification Gate. |

Depends On:
- Unit 1 — produces: pinned standard libraries; consumed as: authority for canonical ts_lib names
- Unit 3 — produces: owned TS binding and trusted compiler identity; consumed as: matching catalog origin and private supplier integration

### [ ] Unit 9: Join project admission to the inspection lifetime

Owner: Inspection
Boundary: Binding, coverage and reconstruction. Estimate ~1180 substantive lines (+645 / −65 code and guidance, 470 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Carry explicit config through private format-aware policy admission, PlanProject and ProjectRequest. Bind the inert TS supplier to sorted inspection, issue real context cells, close admission processes and reconstruct in fresh acquisition processes only after freeze. Compare membership and host evidence before operating on cells. Until factual collectors are attached leave unperformed work explicitly incomplete. Use the existing private composition boundary with no public flag.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `project-request` | Private composition with both project kinds | Load policy and issue detached project requests | TS receives exactly one normalized explicit config, roots, demand and active options. Dart retains its closed shape | Reject foreign fields, wrong adapter, missing or invalid config, empty roots and duplicate IDs before opening. Keep original error precedence |
| `context-coverage` | Two configurations sharing a file, uncovered input and independent project | Discover, assign, admit, freeze, reconstruct and retire sessions | Each source is assigned once with all valid context cells. Missing, excluded, ambiguous and failed inputs remain distinguishable | Preserve early Dart preparation and local recovery. TS opens inertly, never prepares early and never holds a process across freeze. Compare probes, descriptors and membership first |
| `freeze-cost` | Many projects and overlapping configs | Freeze, reconstruct and publish | One admission and at most one acquisition launch per participating TS project, serialized. Positive membership and ordered publication only | No live process across freeze, per-cell relaunch, per-context complement or duplicate publication. Recheck after integration |
| `delivery-recovery` | Discovery or final replay loses a worker response with valid and changed inputs | Recover the affected work locally | Recover the entire corpus before admission or replay every original in the failed group and continue independent groups. Preserve distinct changes and the delivery failure with an incomplete verdict | No TS exchange retries or duplicate publication. Keep original ordering even if recovery obtains all facts |

Depends On:
- Unit 5 — produces: native descriptors and member pairs; consumed as: positive inputs to independent coverage
- Unit 8 — produces: detached format and project vocabulary; consumed as: private policy selection and request construction

### [ ] Unit 10: Collect manifest declarations and workspace authority

Owner: TypeScript binding
Boundary: Demanded manifests, manager selection and effective constraints. Estimate ~1055 substantive lines (+635 / −10 code and guidance, 410 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Read prepared manifests through observed routes. Select the owning workspace and manager without execution. Normalize sections, aliases, effective constraints and overrides and contribute demanded declaration evidence to the project even without imports. Preserve native names and failures. Share only the established publication and proof mechanisms with Dart.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `manifest-constraints` | Prepared nested workspaces with aliases, overrides and competing manager evidence | Select the owning workspace and collect demanded declarations | Effective declarations retain native name, normalized section, physical role, constraints and origin requirements | No package manager execution, guessing or use-driven pruning of demanded declarations. Conflicting evidence stays local |
| `declaration-enforcement` | Policies with required, unauthorized, unused and optional packages | Assess declaration-only projects and permitted uses with missing declarations | Each D-008 enforcing section is judged independently and overrides only constrain | Keep disabled demands inert and independent findings under irrelevant lock failure. Replay with actual uses once connected |

Depends On:
- Unit 9 — produces: admitted project, package roots and demand; consumed as: scope and destination of declaration evidence

### [ ] Unit 11: Prove installed npm instances

Owner: TypeScript binding
Boundary: npm lock schema 3 and selected physical targets. Estimate ~990 substantive lines (+575 / −10 code and guidance, 405 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Join npm package paths, hoists, link targets and selected subpaths to actual source and target manifests. Check registry, Git, path and workspace evidence and demanded entries. Return Inspection proof outcomes including local aliases and missing or conflicting evidence.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `npm-instance` | Prepared npm lock v3 workspace with actual compiler targets | Join selected instance and demanded entry to the owning package path | Correct physical package, local ownership, entry and provenance for hoists, links, aliases and each D-008 origin | Check effective version, constraint, immutable revision, target name and source declaration. Uncertain proof cannot imply permission |

Depends On:
- Unit 7 — produces: mode-specific compiler target and original path; consumed as: instance to classify
- Unit 10 — produces: workspace, declarations and constraints; consumed as: source-side authority for npm joins

### [ ] Unit 12: Prove installed pnpm instances

Owner: TypeScript binding
Boundary: pnpm lock schema 9 and peer-sensitive identity. Estimate ~1125 substantive lines (+665 / −10 code and guidance, 450 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Join the owning workspace configuration, importer, package and exact snapshot to the selected installed instance and real link path. Validate D-008 origins and demanded entries including peer variants, workspace links and aliases. Reuse the binding’s declaration evidence without an npm lock dependency.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `pnpm-instance` | Prepared pnpm workspace with v9 lock, shared version and differing peers | Follow source importer and selected link to package and snapshot | The correct peer-specific instance, owner, entry and provenance survive alias and workspace resolution | Verify all D-008 origin and constraint families. No npm fallback, implicit install or reuse across different physical proofs |

Depends On:
- Unit 7 — produces: mode-specific compiler target and original path; consumed as: physical endpoint of pnpm proof
- Unit 10 — produces: workspace, declarations and constraints; consumed as: source-side authority for pnpm joins

### [ ] Unit 13: Publish complete mixed evidence

Owner: Assessment and TS binding
Boundary: Ordered proof reduction and policy judgment. Estimate ~1205 substantive lines (+565 / −65 code and guidance, 575 proof churn).
Verification Profile: `BEHAVIOR_CHANGE`
Change: Connect native results and both proof routes to existing cell recording. Classify local, named, builtin and library targets, supply strict findings and preserve partial evidence. Keep report qualification and checked-input notification separate from individual fact publication. Exercise the complete private supplier in one mixed inspection, planned queries and export. Freeze the first comparable parity-capable TS workload baseline without changing default CLI selection.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `origin-reduction` | Two installed versions and two contexts using one declaration file | Reduce selected target proofs through Inspection and Assessment | Demanded origin or entry failures affect only dependent evidence and retain independent violations | Run the full A-011 mutation corpus for both managers. Unsupported Yarn inputs stay unresolved. No package-manager invocation |
| `builtin-selection` | Catalog lookups and prepared projects with competing targets | Classify genuine builtins and enforce strict module rules | Only accepted spellings without conflicting targets become node keys. Strict findings follow actual proof | Preserve paths aliases, real packages, unsupported names, ambient and type-shim distinctions. No Node launch |
| `strict-modules` | Implementation scripts, modules and ambient declarations | Apply or omit strict_modules in a mixed policy | Findings distinguish missing module identity and redundant relative segments while preserving ordinary permission checks | No ambient false positives, no Dart option leakage, preserve original location and rule precedence |
| `ordered-commit` | Issued cells with repeated slots and interleaved settlement | Validate, attribute, commit, drain and detach | Only the ordered committed prefix survives, each fact with its original locus exactly once | No callbacks within joint append, partial pair, duplicate commit or late publication. Distinguish empty, failed, incomplete and unattempted work |
| `mixed-parity` | One hand-labelled architecture expressed as Dart, TS and combined roots | Query planned paths, inspect prepared sources and export grants | All applicable Dart rule families produce the same expected permissions, violations and witnesses in one graph | Include every A-001 family, exception, conflicting context, incomplete case and original pointer. Retain no synthetic process dependency |
| `recurring-cost` | Matched prepared workloads and comparable source and installed builds | Verify each independently adoptable runtime change and the final integration | Existing fast paths, operation counts and resource bounds hold without added or displaced work; correctness and provenance remain verified | User-directed override takes precedence over A-016/E-011 timing acceptance for this and later units: timing and RSS samples are informational only; do not collect or repeat benchmarks or use performance measurements as an adoption gate. Deterministic phase counts, work bounds, lifecycle cleanup and exact source/installed provenance remain binding |
| `completion-qualification` | Mixed checks with a valid control and one failed prerequisite | Reconcile and independently replay the ledger before publishing | Only complete checks may expose checked inputs, missing dependencies or unmatched warnings. Failed checks retain independent denials with the original status precedence | Require all projects complete, every file assigned and fully analyzed, successful replay, no cancellation, blocking errors or unknowns. No transient exposure |
| `committed-recheck` | A complete clean or denied report and a supplied listener | Invoke the offered recheck after changing an original input inside the callback | Exactly one notification after report commit. Fresh replay detects the change without revising any committed value | Replay original ledger only. No re-selection, reacquisition, rendering before callback or mutation after settlement |
| `callback-failure` | Clean and denied committed results with a synchronous throwing listener | Propagate a unique callback exception through Inspection and CLI | The original exception and stack escape once without retry, report return, rollback or rendering | Keep the committed state unchanged throughout unwinding and both streams empty for either detail mode |

Depends On:
- Unit 9 — produces: issued context cells and freeze barrier; consumed as: legal destinations and publication lifetime
- Unit 11 — produces: npm instance proofs; consumed as: verified npm outcomes
- Unit 12 — produces: pnpm instance proofs; consumed as: verified pnpm outcomes

### [ ] Unit 14: Package and verify offline distributions

Owner: Release engineering
Boundary: Paired build, archive authentication and lifecycle. Estimate ~1010 substantive lines (+530 / −25 code and guidance, 455 proof churn).
Verification Profile: `BUILD_OR_CI`
Change: Assemble candidate archives for each target with final helper digests bound to the launcher. Separate archive and Git checks in CI. Exercise install, replacement, trust failures and removal using the actual distribution layout. Before public selection, prove the pair through private composition in development and the packaged default command’s existing routes. Require the final public candidate to rerun all installed checks before publication.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `archive-integrity` | Authenticated releases for each supported host | Stage, verify, replace and remove complete paired archives | Archive and final executable identities agree and invalid packages never replace the usable release | Preserve the Git installation route. CI distinguishes archive, native and installed checks. Repeat on final public artifacts |
| `offline-pair` | Clean machines without user Go, Node or global TS | Install the candidate layout and exercise trusted compiler access, Git and development controls | All target pairs work offline and preserve the existing Dart command. A missing component is detected | Private development exercise remains separate from installed public acceptance. No additional public launcher or selector |
| `install-cost` | Prepared paired release | Install, replace and roll back | Whole package verification and replacement occur only at installation or update. Rejection leaves the prior usable pair | No runtime download, unpack, archive cache scan or partial switch. Recheck final artifacts |

Depends On:
- Unit 3 — produces: trusted path and digest contract; consumed as: archive layout and authentication inputs
- Unit 13 — produces: complete private mixed supplier; consumed as: known semantic control for the packaged compiler

### [ ] Unit 15: Switch public contracts and all consumers together

Owner: CLI release integration
Boundary: Single policy and result cutover. Estimate ~1465 substantive lines (+790 / −195 code and guidance, 480 proof churn). Generated schema projections, receipts, bulk version substitutions and fixture tables excluded. Review their exact transformations separately.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Switch policy, literal bracket admission and glob consumers, response and export schemas, generated derivatives, default CLI bindings and grants, starter, skills, package checks, independent validators, examples, fixtures and reference documentation in one compatible release set. Preserve negative controls for unknown adapters. Replace the oracle’s hard-coded manifest, project and section assumptions and retain independent semantic expectations. Keep the old negative fixtures for genuinely unsupported shapes. Run both language suites, installed and mixed commands on the unshipped candidate before retiring prior public versions as a set. Roll back the set on failure. This outlier keeps incompatible schema and command changes inseparable.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `public-recognition` | Public policy, examples and planned CLI paths for both formats | Admit literal brackets and the closed project, path and dependency vocabularies | Schema and runtime agree across placement, globs, normalized collisions, selector matching and failure precedence | Use every A-003 grammar boundary including traversal and unchanged Dart negatives. Preserve literal comparisons and namespace activity |
| `composition-isolation` | Shipped CLI, root policy and private injected suppliers | Select the two production bindings and inspect Archway with its own commands | The Dart TS integration and only actual allowed imports appear on the map. Private suppliers stay unavailable | Go checks remain separate. No plugin, invented edge, third format or hidden public mode. Preserve no-write rejection |
| `public-retirement` | One unpublished coherent candidate and legacy inputs | Switch schemas, commands, readers, oracles, fixtures, version receipts and diagnostics together | Only policy 5 and result 7 survive. Prior policies fail before opening and early errors and export diagnostics use the new contract | Dart policy migration changes version alone. Compare all derivatives and prior negative guarantees before retirement. No partially published state |
| `command-behavior` | Published examples, policy-only and prepared calls | Execute every supported command including both starters, skill sync, mixed checks and exports | Actual streams, statuses, residual files, diagnostics, versions and compact or full payloads match D-010 and inherited command semantics | Include failure before admission, cancellation, live and failed projects, conflicts, edited skills, links, dry-run, partial writes, empty output and Dart default |
| `installed-release` | Final signed or otherwise authenticated release candidate on each supported target | Install, inspect, replace, repeat offline without previous files and remove | The actual shipped command reports correct TS and mixed results on all targets from one archive | Inspect build identity, process tree, network and library accesses throughout. Verify Git and development support limits separately |
| `public-reference` | Release command behavior and supported project limits | Publish the command contract | Every required public prerequisite, limitation, status and recovery case is documented accurately | Derive coverage first from I-006 decisions, then compare each published command |
| `distribution-guide` | Both distribution routes and the final release | Publish installation guidance | README covers both routes, update boundary, requirements, supported projects and current formats with runnable examples | Compare both clean installation experiences and migration cases directly |
| `contributor-guidance` | Updated CLI and repository self-check | Refresh editable guidance and synchronize its stamped copy | Contributor scope, prepared-only instructions and command reference agree with release behavior | Preserve edited skill protection and current owner links |
| `query-cost` | Planned files without prepared projects | Run queries, validation and exports | Only policy, requested auxiliary inputs and outputs are accessed. No compiler, project discovery or install work | Preserve existing indexed decisions, no eager resolution or full package scan |
| `scope-limits` | Unsupported language, manager, compiler and framework controls | Load policy and inspect prepared supported sources | No Go adapter, alternative compiler selection, Yarn provenance or fabricated framework edges | Never execute project code, loaders, generators, installers or Node. Missing demanded proof stays incomplete |

Depends On:
- Unit 13 — produces: complete mixed binding and shared graph; consumed as: production CLI selection and response content
- Unit 14 — produces: authenticated paired distributions; consumed as: release candidate for installed verification

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `observe-decision-continuity` | `decision-continuity` | `MANUAL_INSPECTION` | ADR catalog and full inherited text | No successor authorizes the second production binding | Trace each obligation and enforcement owner in both directions against the original chain and decisions | Correct links alone miss lost semantics. Require all mapped side conditions throughout. | A successor drops drain or retains Dart-only selection. Reject the unmatched clause or missing reciprocal history | `NONE` | None | None |
| `observe-compiler-build` | `compiler-build` | `BUILD_OR_COMPILE` | Native build and CI | No private Go supplier or static checks exist | Compare resolved dependency graph and compiler output to authenticated inputs and independent library identities on all three targets | A successful compile could use host libraries. Require all mapped side conditions throughout. | Replace a matching-name library or dependency and remove the host SDK. Wrong provenance or lookup fails the build gate | `ADD` | Future Native build and CI controls | `admit-compiler-build` |
| `observe-duplex-lifetime` | `duplex-lifetime` | `TEST` | Runtime process suite | The only input is closed immediately after one write | Observe both pipe directions, status and EOF independently through termination including reversed exit and EOF order | Exit alone hides truncated replies. Require all mapped side conditions throughout. | Hold stderr open after exit or fill stdout before input drains. Early success or stalled exchange falsifies completion | `EXTEND_COVERAGE` | test/runtime_failure_test.dart | `admit-duplex-lifetime` |
| `observe-interruption-drain` | `interruption-drain` | `TEST` | Runtime cancellation and real process observation | No supervised outstanding interactive callback exists | Follow signals, waiter settlement, actual pids, stream activity and next launch through late events at every A-009 boundary | A clean parent exit may leave an orphan. Require all mapped side conditions throughout. Only for late TS callback cancellation and rejection of its late reply or relaunch, apply the narrow chronology exception and real-boundary calibration in `admit-interruption-drain`; every other control retains the original Verification Gate. | Delay spawn or kill acknowledgement past cleanup. A surviving unmanaged child, accepted late reply or new launch breaks the guard | `EXTEND_COVERAGE` | test/runtime_failure_test.dart | `admit-interruption-drain` |
| `observe-cleanup-cost` | `cleanup-cost` | `RUNTIME` | Shutdown and rollback operation traces | Current supervisor lacks interactive rollback | Count outstanding work, process and retained resource state across terminal entry and late events on each exit | An empty final queue hides reissue. Require all mapped side conditions throughout. | Start a new probe from retirement or reset the deadline. Any extra issuance or extended deadline fails | `NONE` | None | None |
| `observe-trusted-launch` | `trusted-launch` | `TEST` | TS launch boundary on stable physical entries | No digest-bound executable selection exists | Independently compute digest and trace every attempted executable under A-005 substitutions before spawn. Include a valid control | An eventual child error can follow execution of hostile bytes. Require all mapped side conditions throughout. Only for paired-location selection from the real launcher, apply the narrow chronology exception and real-boundary calibration in `admit-trusted-launch`; every other control retains the original Verification Gate. | Swap same-size bytes between launches, forge PATH or use a linked escape. Any attempt to execute the substitute fails | `ADD` | Future TS launch boundary on stable physical entries controls | `admit-trusted-launch` |
| `observe-frame-integrity` | `frame-integrity` | `TEST` | TS protocol across actual pipes | Runtime only aggregates response bytes | Compare full fragmented transcripts with independent legal sequences, wrong build, foreign project, phase, context, source, duplicate, skipped, truncated and missing terminal cases | Round trip with one encoder can share a defect. Require all mapped side conditions throughout. Only for the strengthened unknown-host-operation control with a nonempty host callback, apply the narrow chronology exception and real-boundary calibration in `admit-frame-integrity`; every other control retains the original Verification Gate. | Replay a valid earlier context frame or append after terminal. A reply or successful completion for either invalid stream fails | `ADD` | Future TS protocol across actual pipes controls | `admit-frame-integrity` |
| `observe-exchange-budget` | `exchange-budget` | `TEST` | Runtime and supplier traffic meters | Current process limits omit interactive frames, positions and inbound replies | Use independent clocks, byte and allocation observations, controlled streams and real full pipes. Exercise each threshold separately below, at and above it, including fragmented and aggregate cases | A final timeout hides early excess allocations. Require all mapped side conditions throughout. Only for late controls for file bytes, positions, probes, stdin and stdout aggregates, retained replies, stderr, and valid below-limit or equal-limit encoded frames, apply the narrow chronology exception and real-boundary calibration in `admit-exchange-budget`; every other control retains the original Verification Gate. | Send a large length without a body or split excess across legal frames. Allocation, a further request or a successful overflow kills the result | `ADD` | Future Runtime and supplier traffic meters controls | `admit-exchange-budget` |
| `observe-construction-cost` | `construction-cost` | `RUNTIME` | Process and binding event traces | No TS construction route exists | Count opens, hashing scope, launches and resets from command start on Dart-only and mixed inputs | Faster acquisition can hide eager startup. Require all mapped side conditions throughout. | Launch before discovery for TS or start twice per phase. An extra or premature launch fails | `NONE` | None | None |
| `observe-virtual-access` | `virtual-access` | `TEST` | Compiler host and filesystem observation | No virtual TS host routes through Observations | Observe independent OS accesses, sentinels and typed Dart answers during file, kind, directory, case, realpath and link probes including unreadable paths | A pure virtual map never exercises physical refusal. Require all mapped side conditions throughout. Only for the positive projections enumerated in `admit-virtual-access`, apply its narrow chronology exception and real-boundary calibration; refusals, limits, replay and actual pre-fix findings retain the original Verification Gate except for the separately bounded typed-failure comparison in admit-physical-replay. | Place a readable decoy outside the virtual root and deny an interior path. Any decoy read, leaked credential or ordinary absence for denial fails | `ADD` | Future Compiler host and filesystem observation controls | `admit-virtual-access` |
| `observe-physical-replay` | `physical-replay` | `TEST` | Observation journal and final verification | No TS admission and reconstruction pair is observed | Independently enumerate original reads and monitor rechecks and retained state through every exit, not just final content. Compare distinct redacted errors | Rechecking only canonical bytes misses link changes. Require all mapped side conditions throughout. Only for the late typed-failure comparison, apply the narrow chronology exception in admit-physical-replay; all other controls retain the original Verification Gate. | Retarget one alias to equal bytes and create a formerly absent candidate after acquisition. Missing either original change or retaining copies after release fails | `ADD` | Future Observation journal and final verification controls | `admit-physical-replay` |
| `observe-replay-cost` | `replay-cost` | `RUNTIME` | Physical operation accounting | No TS probe history exists | Count native operations per role and phase against expected route sets including forced delivery failures. Verify local repetition of every original in the failed group, retained failure and no extra compiler launch | A final unchanged digest hides excess reads. Require all mapped side conditions throughout. | Preload an unrelated package tree or skip a negative recheck. Any extra traversal or missing route fails | `NONE` | None | None |
| `observe-config-expansion` | `config-expansion` | `TEST` | Go config integration | The repository has no native TS config expansion | Compare each descriptor and native file set against hand-listed routes and pinned compiler expansion, including empty roots, reordered equivalent options and changed options | File count misses wrong context. Require all mapped side conditions throughout. | Collapse two configs sharing a source or reorder a reference. The expected pair, route order or effective identity differs | `ADD` | Future Go config integration controls | `admit-config-expansion` |
| `observe-occurrence-inventory` | `occurrence-inventory` | `TEST` | Go syntax fixtures | No supported TS occurrence inventory exists | Compare every site to independently marked operands including mixed bindings, side effects, explicit references, type queries, emoji, repeats, comments, malformed regions and computed imports | Resolved target lists omit source identity. Require all mapped side conditions throughout. | Put identical strings after a non-BMP character in distinct roles. Offset drift, collapsed repeats or wrong type flags fail | `ADD` | Future Go syntax fixtures controls | `admit-occurrence-inventory` |
| `observe-native-resolution` | `native-resolution` | `TEST` | Go semantic suite and integrated supplier | No native TS resolution and the design trial misses ordinary require | Compare manually annotated targets and spans with independent native resolution traces across conditional exports, redirects, aliases and reference types. Include compiler mismatch and the full A-010 corpus | Wrapper agreement can preserve a shared omission. Require all mapped side conditions throughout. | Use const m = require('../lib/db') beside parameter and locally shadowed calls. Missing the known db target or admitting either shadowed edge fails | `ADD` | Future Go semantic suite and integrated supplier controls | `admit-native-resolution` |
| `observe-format-grammar` | `format-grammar` | `TEST` | Plan conformance and placement | Current alphabet disallows dots and initial digits | Compare finite accepted and rejected examples to hand-derived selectors, original pointers and placement witnesses including folded and repeated scoped names | A regex match misses placement dispatch. Require all mapped side conditions throughout. | Accept a half scope or treat an entry subpath as the package name. Mismatched query and placement witnesses fail | `EXTEND_COVERAGE` | test/plan_conformance_test.dart | `admit-format-grammar` |
| `observe-catalog-derivation` | `catalog-derivation` | `TEST` | Maintainer catalog equivalence and query surface | No closed TS or Node selector inventory exists | Compare every spelling and key to independent clean reference API observations and compiler library names on each release. Reject stale data | Regeneration with the same tool can repeat a mistake. Require all mapped side conditions throughout. Only for the late exhaustive inventory/query control, apply the narrow chronology exception in admit-catalog-derivation; all other controls retain the original Verification Gate. | Drop a prefix-only member or shorten fs/promises. Independent inventory and query comparisons must disagree | `ADD` | Future Maintainer catalog equivalence and query surface controls | `admit-catalog-derivation` |
| `observe-project-request` | `project-request` | `TEST` | Policy Loading and Inspection request boundary | The closed project validator rejects tsconfig | Compare issued inputs and precise diagnostic pointers with authored cases, including overlapping roots and missing planned files. Observe opener events | Successful YAML parsing misses ignored fields. Require all mapped side conditions throughout. | Supply a config to Dart or omit one on TS. A request reaching the supplier or wrong pointer fails | `ADD` | Future Policy Loading and Inspection request boundary controls | `admit-project-request` |
| `observe-context-coverage` | `context-coverage` | `TEST` | Mixed Inspection admission and Assessment coverage | No TS project participates in the admission barrier | Observe every A-006 event, member pair and child lifetime through failure, cancellation, duplicate descriptors, empty sets and recovery. Recheck full and compact projections at cutover | Compiler membership alone omits uncovered files. Require all mapped side conditions throughout. | Remove one configuration between launches or let a later capable binding prepare. Any early extraction, clean dropped cell, live child across freeze or late work fails | `EXTEND_COVERAGE` | test/inspection/session_lifecycle_test.dart | `admit-context-coverage` |
| `observe-freeze-cost` | `freeze-cost` | `RUNTIME` | Inspection phase accounting | No mixed TS freeze exists | Track peak children, memberships visited and publications per issued cell through the full barrier | Final edge counts hide repeated work. Require all mapped side conditions throughout. | Reconstruct once per file instead of per project. The launch count or visited set exceeds the bound | `NONE` | None | None |
| `observe-delivery-recovery` | `delivery-recovery` | `RUNTIME` | Parallel discovery and replay recovery | No TS binding participates in loss recovery today | Force delivery loss separately during discovery and replay in mixed projects. Compare recovered routes, failures, coverage, changes and compiler launches to hand-labelled groups from first issuance to final report | A generic incomplete status hides skipped inputs. Require all mapped side conditions throughout. | Change the last row of a lost group. Missing the change, suppressing the delivery failure or starting another compiler job fails | `NONE` | None | None |
| `observe-manifest-constraints` | `manifest-constraints` | `TEST` | TS manifest admission | No package.json demand reader exists | Vary each manifest and manager signal independently. Inspect selected root, role, original section and failures against prepared metadata including malformed or disabled input | Nearest directory can give plausible wrong ownership. Require all mapped side conditions throughout. | Introduce a competing lock or an override without a direct declaration. Selecting a manager without proof or satisfying the declaration fails | `ADD` | Future TS manifest admission controls | `admit-manifest-constraints` |
| `observe-declaration-enforcement` | `declaration-enforcement` | `TEST` | Assessment declaration suite | No TS declaration is evaluated | Compare owner and section decisions with hand-labelled pnpm and npm workspace cases for all A-012 conditions, including peer and conflict variants | Successful resolution hides unused declarations. Require all mapped side conditions throughout. | Remove the only required declaration while retaining a working import and override. A missing violation or change to an unrelated decision fails | `EXTEND_COVERAGE` | test/inspection/declaration_roles_test.dart | `admit-declaration-enforcement` |
| `observe-npm-instance` | `npm-instance` | `TEST` | npm workspace integration | No npm lock join exists | Use genuine prepared trees with two versions and recorded link endpoints. Compare every selected route with independent lock, manifest and entry evidence before and after isolated mutations | Matching package names hide wrong hoists. Require all mapped side conditions throughout. | Retarget a link or replace the actual nested version while leaving a valid hoisted row. A borrowed origin or missing gap fails | `ADD` | Future npm workspace integration controls | `admit-npm-instance` |
| `observe-pnpm-instance` | `pnpm-instance` | `TEST` | pnpm workspace integration | No importer or peer snapshot join exists | Compare real virtual-store links and workspace members to separately recorded package, importer and snapshot edges. Mutate each independently including immutable Git and path inputs | Package and version alone ignore peer context. Require all mapped side conditions throughout. | Swap peer suffixes or remove the selected importer while keeping an equal-version package. A successful borrowed proof fails | `ADD` | Future pnpm workspace integration controls | `admit-pnpm-instance` |
| `observe-origin-reduction` | `origin-reduction` | `TEST` | Mixed origin reporting | No common TS instance reduction reaches the report | Compare actual named, physical and entry outcomes with pre-recorded manifests, locks and compiler targets. Check explicit lib, replacement, missing and omitted directives and types="node" | Equivalent names can mask a wrong dependency class. Require all mapped side conditions throughout. | Substitute a real package for the embedded library. A ts_lib key, misplaced builtin or lost valid sibling exposes conflation | `ADD` | Future Mixed origin reporting controls | `admit-origin-reduction` |
| `observe-builtin-selection` | `builtin-selection` | `TEST` | TS binding and planned query comparison | No TS builtin origin decision exists | Run every A-017 competing-target and spelling control against the independent catalog reference and hand-labelled selected endpoints, with strict on and off | A prefix test trusts invented ambient names. Require all mapped side conditions throughout. | Create node:invented and redirect an apparent bare builtin to a local source. Any builtin grant or bare-builtin finding for either fails | `ADD` | Future TS binding and planned query comparison controls | `admit-builtin-selection` |
| `observe-strict-modules` | `strict-modules` | `TEST` | TS structural assessment | Only Dart supplies strict structural findings | Inspect authored findings and pointers on both option settings and matched Dart controls, including unresolved independent sites | Counting errors hides unrelated syntax diagnostics. Require all mapped side conditions throughout. | Allow a script while rejecting an ambient declaration or normalize away a redundant segment. Any divergent site or pointer fails | `ADD` | Future TS structural assessment controls | `admit-strict-modules` |
| `observe-ordered-commit` | `ordered-commit` | `TEST` | Assessment recorder and inspection sink lifetime | TS child records cannot currently reach cell recording | Trace every transition in A-013 with forced failures and reentry around validation, resolution, attribution and retirement. Compare each prefix with independent issued order without inserting hooks inside commit | Final equality hides temporary exposure. Require all mapped side conditions throughout. | Fail the second repeat after the first commit then deliver a late callback. Lost prefix, phantom locus or extra append fails | `ADD` | Future Assessment recorder and inspection sink lifetime controls | `admit-ordered-commit` |
| `observe-mixed-parity` | `mixed-parity` | `TEST` | Shared Plan and Assessment integration | Default and private production bindings cannot supply TS parity | Compare independent positive, negative and uncertain answers and both exports. Repeat through public CLI at cutover and require the same evidence | Two language-specific successes can hide a lost cross-project denial. Require all mapped side conditions throughout. | Remove a proved edge retaining the grant. An unchanged dependency witness, lost grant or missing mixed denial fails | `EXTEND_COVERAGE` | test/inspection/report_integration_test.dart | `admit-mixed-parity` |
| `observe-recurring-cost` | `recurring-cost` | `RUNTIME` | Independent operation and provenance observations | No TS or mixed end-to-end baseline currently exists | Verify actual phase operation counts, launches, reads, transfer, replay, resource bounds and lifecycle cleanup with exact source/installed provenance. Preserve completed timing/RSS samples as informational only under the user override of A-016/E-011; no benchmark collection, repeats or performance acceptance gate | Whole-command results can hide displaced work. Require deterministic mapped side conditions throughout; timing fluctuations do not decide adoption | Move lookups into admission or repeat teardown reads. Reject added or displaced operations even when total time is unchanged | `NONE` | None | None |
| `observe-completion-qualification` | `completion-qualification` | `RUNTIME` | Inspection completion and CLI both detail modes | Existing controls cover Dart but no integrated TS check | Vary one prerequisite at a time including last-row replay failure, cancellation before admission, during work and during replay. Observe every notification, status and finding through return for clean and denied controls and partial results with and without violations | A final incomplete flag can hide an earlier notification. Require all mapped side conditions throughout. | Fail the last recheck after proving a denial. Any notification, absence finding, unmatched warning or missing denial fails | `NONE` | None | None |
| `observe-committed-recheck` | `committed-recheck` | `RUNTIME` | Inspection and CLI checked-input surfaces | Existing callback cases exercise only the Dart supplier | Compare committed status, findings, identity and versions before exposure, through reentrant replay and after settlement. Observe false freshness, unchanged report and exact stable output for compact and full checks | A single false return can mask an unrelated read. Require all mapped side conditions throughout. | Change just a recorded TS file and compare with an unchanged control. Cached success, unchanged-control failure or altered payload fails | `NONE` | None | None |
| `observe-callback-failure` | `callback-failure` | `RUNTIME` | Direct Inspection and CLI failure boundary | Existing exception controls do not include a completed mixed report | Track commit values and listener count throughout the call and unwind. Compare object identity and stack, return sentinel and all stream writes in both modes | A generic error status hides exception conversion. Require all mapped side conditions throughout. | Throw once after successful replay. Any catch-and-render, second call, replaced error, mutation or returned report fails | `NONE` | None | None |
| `observe-archive-integrity` | `archive-integrity` | `RUNTIME` | Release and installation CI | Installed checks cover Git only | Inspect actual extracted bytes, permissions, build provenance and residual files with independent authenticity checks, including partial updates and removal | A matching filename does not authenticate the archive. Require all mapped side conditions throughout. | Substitute an unauthenticated package or mix revisions. Any accepted replacement, launch or unusable prior installation after refusal fails | `ADD` | Future Release and installation CI controls | `admit-archive-integrity` |
| `observe-offline-pair` | `offline-pair` | `RUNTIME` | Three-host CI package lifecycle | No paired platform build exists | On Linux x64, macOS arm64 and Windows x64 trace launcher and compiler identities, library access and network after removal of build sources and prior releases | A developer machine may silently supply tools. Require all mapped side conditions throughout. | Mask PATH and remove build caches. A network access, hidden runtime requirement or missing standard library fails | `ADD` | Future Three-host CI package lifecycle controls | `admit-offline-pair` |
| `observe-install-cost` | `install-cost` | `RUNTIME` | Installation operation accounting | There is no archive lifecycle | Trace package passes and all candidate accesses through rejection, replacement and next ordinary command | Identical installed output hides repeated extraction. Require all mapped side conditions throughout. | Unpack a second time on check or rescan all versions during launch. Any such work fails | `NONE` | None | None |
| `observe-public-recognition` | `public-recognition` | `TEST` | Policy and command conformance | Brackets are forbidden and public projects reject TS | Compare independent legal and illegal paths, declared examples and actual CLI decisions with the grammar and physical witnesses, including planned missing files | Schema acceptance alone misses CLI or placement mismatch. Require all mapped side conditions throughout. | Treat [id] as a wildcard or allow a TS selector without its project. A spurious match or missing refusal fails | `EXTEND_COVERAGE` | test/plan_conformance_test.dart | `admit-public-recognition` |
| `observe-composition-isolation` | `composition-isolation` | `TEST` | Root self-check and public isolation controls | CLI defaults to Dart and TS is a negative fixture | Compare actual imports and self-export to grants. Exercise misleading files, IDs, templates and fake tools across every command while observing launches and writes. Transfer TS refusal controls to a genuinely unsupported format | A declared grant alone does not prove registration or isolation. Require all mapped side conditions throughout. | Offer a private format with a real executable. Any launch or accepted policy, missing TS owner or invented import fails | `EXTEND_COVERAGE` | test/dart_only_test.dart | `admit-composition-isolation` |
| `observe-public-retirement` | `public-retirement` | `TEST` | Contract conformance and release inventory | Policy 4 and result 6 remain authoritative | Exercise A-014 with independent consumers and stale substitutions from assembly through failure, rollback and successful publication. Compare every derivative and fixture to authored shapes and generated bytes | Matching version constants conceal old shapes. Require all mapped side conditions throughout. | Leave a version-six export error, Dart-only context or stale starter in a new manifest. Validation must reject the inconsistent release | `EXTEND_COVERAGE` | test/contracts/generation_test.dart | `admit-public-retirement` |
| `observe-command-behavior` | `command-behavior` | `TEST` | CLI and Bootstrap suites | TS starter and TS project versions cannot appear | Inspect actual files before and after, exits, separate streams, tool rows including nulls, report order, HTML and Mermaid grants against independent A-015 expectations | Help output can list an unusable command. Require all mapped side conditions throughout. | Open a helper during validate, write on dry-run or omit an unopened project. Any forbidden effect or wrong row fails | `EXTEND_COVERAGE` | test/cli_test.dart | `admit-command-behavior` |
| `observe-installed-release` | `installed-release` | `RUNTIME` | Installed command acceptance | There is no shipped archive with a TS command path | Run the entire A-004 lifecycle on clean hosts with hand-labelled projects, independent provenance and external Dart SDK only where needed. Include wrong helper and known-good independent Dart work | A private harness bypasses default registration. Require all mapped side conditions throughout. | Remove the helper or leave an old one after upgrade. Clean TS success, a fallback launch or lost independent Dart evidence fails | `ADD` | Future Installed command acceptance controls | `admit-installed-release` |
| `observe-public-reference` | `public-reference` | `MANUAL_INSPECTION` | Public contract content | The reference requires Dart projects | Read the entire published surface against decisions and independent command observations using A-019 controls | Working samples cannot expose missing prose. Require all mapped side conditions throughout. | Omit workspace support or require a helper for queries. Reject either omission or contradiction | `NONE` | None | None |
| `observe-distribution-guide` | `distribution-guide` | `MANUAL_INSPECTION` | Release README | Git-only guidance embeds the prior policy version | Perform A-020 from the user entry point and compare actual archive contents, commands and prerequisites to every statement | An experienced installer may supply missing steps. Require all mapped side conditions throughout. | Retain only valid Git examples or a version-four policy. Reject incomplete or obsolete guidance | `NONE` | None | None |
| `observe-contributor-guidance` | `contributor-guidance` | `MANUAL_INSPECTION` | AGENTS.md, CLI skill source and installed skill | Contributor guidance describes Dart alone | Read the source against actual commands and coverage. Compare emitted bytes, stamp and repository copy with clean skill output and edited-file refusal | A correct stamp can certify stale advice. Require all mapped side conditions throughout. | Stamp guidance claiming Go source coverage or omitting TS preparation. Direct semantic comparison rejects it | `NONE` | None | None |
| `observe-query-cost` | `query-cost` | `RUNTIME` | Command I/O tracing | TS planned paths cannot currently be queried | Observe all reads and processes including unsuccessful queries with and without helpers | Successful output hides attempted launches. Require all mapped side conditions throughout. | Silently read a config or probe PATH. Any such event fails | `NONE` | None | None |
| `observe-scope-limits` | `scope-limits` | `TEST` | Mixed CLI negative coverage | Current CLI rejects TS itself, so exclusions cannot be distinguished inside TS | Trace real processes, network and reads with unsupported inputs next to valid TS, verify explicit unknowns and original graph | A global failure can hide untested exclusions. Require all mapped side conditions throughout. | Present a Yarn loader and an independent valid TS import. Execution, fabricated proof or loss of the independent edge fails | `ADD` | Future Mixed CLI negative coverage controls | `admit-scope-limits` |

## Permanent Artifact Admissions

### `admit-compiler-build`: Native build and CI

Covers: `compiler-build`
Impact: `ADD`
Failure family: A target helper is built from untrusted inputs or uses ambient libraries
Failure mode or stable invariant: Version, target, protocol, dependency provenance and standard libraries match the authenticated build
Verification owner: Native build and CI
Current verification gap: No private Go supplier or static checks exist
Failing witness: Authenticated pinned compiler and locked inputs. Replace a matching-name library or dependency and remove the host SDK. Wrong provenance or lookup fails the build gate
Durable and refactor-stable value: Only a real build or installed lifecycle can expose this failure. A successful compile could use host libraries.
Artifact target: Future Native build and CI controls

### `admit-duplex-lifetime`: Runtime process suite

Covers: `duplex-lifetime`
Impact: `EXTEND_COVERAGE`
Failure family: Single-write or interactive operation completes before exit and both EOFs
Failure mode or stable invariant: Both modes finish only after the required input closure, successful exit and both EOFs
Verification owner: Runtime process suite
Current verification gap: The only input is closed immediately after one write
Failing witness: Single-input Dart SDK probe and a real bidirectional child. Hold stderr open after exit or fill stdout before input drains. Early success or stalled exchange falsifies completion
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Exit alone hides truncated replies.
Artifact target: test/runtime_failure_test.dart

### `admit-interruption-drain`: Runtime cancellation and real process observation

Covers: `interruption-drain`
Impact: `EXTEND_COVERAGE`
Failure family: Late events restart canceled work or allow launches after failed cleanup
Failure mode or stable invariant: No new work, late writes or double settlement. Confirmed local failure allows a fresh job, unconfirmed cleanup bans launches
Verification owner: Runtime cancellation and real process observation
Current verification gap: No supervised outstanding interactive callback exists
Failing witness: Real child with blocked delivery or pending callback. Delay spawn or kill acknowledgement past cleanup. A surviving unmanaged child, accepted late reply or new launch breaks the guard Only late TS host-callback cancellation and rejection of its late reply or relaunch have unavailable historical RED. Retain that TDD deviation; post-implementation stubs are not historical evidence. For these controls alone, independent temporary mutation or fault calibration takes precedence only over the Verification Gate Owner checks missed-RED condition. Use the exact current TS callback and shared Runtime boundary, a valid uncancelled paired control and the same-trigger normal GREEN. Permit late write acceptance or renewed launch after cancellation; independent stream, settlement and process observations must fail that mutant or fault. All earlier lifecycle controls and actual pre-fix findings retain original RED obligations.
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. A clean parent exit may leave an orphan.
Artifact target: test/runtime_failure_test.dart

### `admit-trusted-launch`: TS launch boundary on stable physical entries

Covers: `trusted-launch`
Impact: `ADD`
Failure family: An untrusted helper starts before verification
Failure mode or stable invariant: Only verified bytes for the configured target outside inspected inputs can start
Verification owner: TS launch boundary on stable physical entries
Current verification gap: No digest-bound executable selection exists
Failing witness: Real launcher, trusted development build or paired archive. Swap same-size bytes between launches, forge PATH or use a linked escape. Any attempt to execute the substitute fails Only paired-location selection from the real launcher has unavailable historical RED. Retain that TDD deviation; post-implementation stubs are not historical evidence. For this control alone, independent temporary mutation or fault calibration takes precedence only over the Verification Gate Owner checks missed-RED condition. Use the exact current launch boundary, a valid paired-location control and the same-trigger normal GREEN. Misbind the private location or select an adjacent or project substitute; wrong executable selection or acceptance must fail the control before untrusted execution. All other launch controls retain original RED obligations.
Durable and refactor-stable value: Keep the independent boundary case with its supplier. An eventual child error can follow execution of hostile bytes.
Artifact target: Future TS launch boundary on stable physical entries controls

### `admit-frame-integrity`: TS protocol across actual pipes

Covers: `frame-integrity`
Impact: `ADD`
Failure family: A stale or malformed frame crosses a request boundary
Failure mode or stable invariant: Exactly one host request outstanding, flushed nonrecursive response, no unbound or trailing records accepted
Verification owner: TS protocol across actual pipes
Current verification gap: Runtime only aggregates response bytes
Failing witness: Matched child and request with known source identities. Replay a valid earlier context frame or append after terminal. A reply or successful completion for either invalid stream fails Only the strengthened unknown-host-operation control with a nonempty host callback has unavailable historical RED. Retain that TDD deviation; post-implementation stubs are not historical evidence. For this control alone, independent temporary mutation or fault calibration takes precedence only over the Verification Gate Owner checks missed-RED condition. Use the exact current pipe exchange, a valid allowed-operation control and the same-trigger normal GREEN. Permit the unknown operation: a callback, reply or successful completion must fail the control. All other protocol controls and actual pre-fix findings retain original RED obligations.
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Round trip with one encoder can share a defect.
Artifact target: Future TS protocol across actual pipes controls

### `admit-exchange-budget`: Runtime and supplier traffic meters

Covers: `exchange-budget`
Impact: `ADD`
Failure family: A limit is enforced after allocating or consuming excess data
Failure mode or stable invariant: Legal below-limit and equal-limit cases finish. First excess stops issuance and drains under cleanup guard
Verification owner: Runtime and supplier traffic meters
Current verification gap: Current process limits omit interactive frames, positions and inbound replies
Failing witness: A valid exchange at each independent resource boundary. Send a large length without a body or split excess across legal frames. Allocation, a further request or a successful overflow kills the result Historical RED is unavailable only for late controls covering file UTF-8 bytes at 4 MiB, positions at 100000, probes at 200000, aggregate stdin at 256 MiB and stdout at 128 MiB, retained replies at 256 MiB, stderr at 64 KiB, and valid below-limit or equal-limit encoded frames at 8 MiB. Retain that TDD deviation; post-implementation stubs are not historical evidence. For this enumeration alone, independent temporary mutation or fault calibration takes precedence only over the Verification Gate Owner checks missed-RED condition. At each exact current owning boundary use independent byte, count, allocation or issuance observations, valid paired controls and the same-trigger normal GREEN. Calibrate each materially distinct limit separately: off-by-one rejection must fail a legal equal-limit control; permissive limits, omitted aggregate charges, excess allocation, further issuance or accepted overflow must fail the corresponding prohibition. Keep calibration outside permanent artifacts and installed selection; real file, probe and position producers remain due in their owning units. Existing oversized-header and other original RED obligations remain unchanged.
Durable and refactor-stable value: Keep the independent boundary case with its supplier. A final timeout hides early excess allocations.
Artifact target: Future Runtime and supplier traffic meters controls

### `admit-virtual-access`: Compiler host and filesystem observation

Covers: `virtual-access`
Impact: `ADD`
Failure family: The compiler escapes the prepared filesystem
Failure mode or stable invariant: Only permitted project lookups reach Dart and only embedded resources bypass it. Absence differs from refusal
Verification owner: Compiler host and filesystem observation
Current verification gap: No virtual TS host routes through Observations
Failing witness: Prepared tree with allowed and forbidden physical endpoints. Place a readable decoy outside the virtual root and deny an interior path. Any decoy read, leaked credential or ordinary absence for denial fails Historical RED is unavailable only for the positive projections of read_directory, file_exists, directory_exists, kind, realpath, read_link and case_sensitive. Retain that TDD deviation; post-implementation stub replay is not historical evidence. For this enumeration alone, independent temporary mutation or fault calibration at the current real host boundary takes precedence only over the Verification Gate Owner checks missed-RED requirement. Use independently expected physical fixtures, valid paired controls and same-trigger normal GREEN. Require correct file/directory presence, absence and wrong-kind booleans; a closed kind projection checked against independent no-follow OS samples of the admitted canonical endpoint; original-alias and canonical realpath controls; literal raw read_link targets within ADR-0008 Dart API fidelity; physical case probes independent of the production platform flag; and ordered hand-labelled listings with no-follow entry/link identities. Wrong operation, result, type or projection must kill each materially distinct control with its own OS and stream observations, never an oracle derived from the implementation. Original read_directory inventory-identity and producer-bound witnesses, all refusals, limits, replay and every actual pre-fix finding retain their original RED and same-trigger GREEN obligations except for the separately bounded typed-failure comparison in admit-physical-replay.
Durable and refactor-stable value: Keep the independent boundary case with its supplier. A pure virtual map never exercises physical refusal.
Artifact target: Future Compiler host and filesystem observation controls

### `admit-physical-replay`: Observation journal and final verification

Covers: `physical-replay`
Impact: `ADD`
Failure family: A changed route is lost between reconstruction and final replay
Failure mode or stable invariant: Each original route, hop and typed failure is verified even after earlier failure. Changed evidence stays localized and incomplete
Verification owner: Observation journal and final verification
Current verification gap: No TS admission and reconstruction pair is observed
Failing witness: Aliased and failed lookups, including negative probes and ordered listings. Retarget one alias to equal bytes and create a formerly absent candidate after acquisition. Missing either original change or retaining copies after release fails Historical behavioral RED is unavailable only for the late typed-failure comparison because its physical CompilerHost and ObservedAccess APIs do not exist in the actual predecessor. Document the unchanged control failing to load there; neither that setup failure nor a supplied host stub is behavioral RED. For this control alone, current real-host fault calibration takes precedence only over the Owner checks missed-RED requirement: the same physical lookup must compare distinct typed OSError identities 13 then 5 despite equal native false projections, retain both redacted reasons and release comparison copies. The unchanged control must pass normally and reject a temporary mutation omitting the typed observation identity; stable 13-to-13 refusals and changed successful file/directory controls must remain correct. This is present-behavior sensitivity, not historical test-order evidence; every other replay, refusal, limit and actual pre-fix witness retains its original obligations.
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Rechecking only canonical bytes misses link changes.
Artifact target: Future Observation journal and final verification controls

### `admit-config-expansion`: Go config integration

Covers: `config-expansion`
Impact: `ADD`
Failure family: Context expansion merges distinct compiler configurations
Failure mode or stable invariant: Canonical config paths, ordered reference paths, deterministic effective option digests, compiler version and positive memberships distinguish each effective context
Verification owner: Go config integration
Current verification gap: The repository has no native TS config expansion
Failing witness: Solution config with extends, references and overlapping native sources. Collapse two configs sharing a source or reorder a reference. The expected pair, route order or effective identity differs
Durable and refactor-stable value: Keep the independent boundary case with its supplier. File count misses wrong context.
Artifact target: Future Go config integration controls

### `admit-occurrence-inventory`: Go syntax fixtures

Covers: `occurrence-inventory`
Impact: `ADD`
Failure family: A dependency slot loses its identity, type flag or position
Failure mode or stable invariant: D-007 kinds, type flags, source spelling, branch, UTF-16 ranges, repeat positions, module status and syntax gaps are preserved
Verification owner: Go syntax fixtures
Current verification gap: No supported TS occurrence inventory exists
Failing witness: Hand-annotated TS, TSX, MTS, CTS and declaration files. Put identical strings after a non-BMP character in distinct roles. Offset drift, collapsed repeats or wrong type flags fail
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Resolved target lists omit source identity.
Artifact target: Future Go syntax fixtures controls

### `admit-native-resolution`: Go semantic suite and integrated supplier

Covers: `native-resolution`
Impact: `ADD`
Failure family: The wrong binding or condition supplies the resolved target
Failure mode or stable invariant: Exact target, original link path, mode and aliases or explicit bounded gap for every D-007 case
Verification owner: Go semantic suite and integrated supplier
Current verification gap: No native TS resolution and the design trial misses ordinary require
Failing witness: Same literal in different configs and lexical scopes. Use const m = require('../lib/db') beside parameter and locally shadowed calls. Missing the known db target or admitting either shadowed edge fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Wrapper agreement can preserve a shared omission.
Artifact target: Future Go semantic suite and integrated supplier controls

### `admit-format-grammar`: Plan conformance and placement

Covers: `format-grammar`
Impact: `EXTEND_COVERAGE`
Failure family: Plan and placement disagree about a legal native name
Failure mode or stable invariant: TS package heads, scoped components, dots, initial digits, sections, strict option and full use keys agree through Plan and placement
Verification owner: Plan conformance and placement
Current verification gap: Current alphabet disallows dots and initial digits
Failing witness: Private mixed composition with planned names. Accept a half scope or treat an entry subpath as the package name. Mismatched query and placement witnesses fail
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. A regex match misses placement dispatch.
Artifact target: test/plan_conformance_test.dart

### `admit-catalog-derivation`: Maintainer catalog equivalence and query surface

Covers: `catalog-derivation`
Impact: `ADD`
Failure family: A stale vocabulary silently reclassifies a subpath or prefix-only name
Failure mode or stable invariant: Closed bare and prefixed spellings preserve full keys, exact case and subpaths. ts_lib uses canonical names only
Verification owner: Maintainer catalog equivalence and query surface
Current verification gap: No closed TS or Node selector inventory exists
Failing witness: Authenticated default Node reference and pinned TypeScript libraries. Drop a prefix-only member or shorten fs/promises. Independent inventory and query comparisons must disagree Historical behavioral RED is unavailable only for the late exhaustive inventory/query control because the concrete TS descriptor, UseCatalog and closed catalog producers do not exist in the actual predecessor. Document the unchanged control failing to load there; neither that setup failure nor empty-catalog or descriptor stubs are behavioral RED. For this control alone, independently authenticated complete reference equivalence plus current same-control mutation calibration takes precedence only over the Owner checks missed-RED requirement: normal pinned Node/library inventories and every planned query pass, while dropping a prefix-only member or truncating a full subpath independently fails. Preserve the deliberate-update source pins, independent reference provenance, exact case/full-key comparisons and valid paired controls. This is present-behavior sensitivity, not historical test-order evidence; every other finite, generation and actual pre-fix witness retains its original obligations.
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Regeneration with the same tool can repeat a mistake.
Artifact target: Future Maintainer catalog equivalence and query surface controls

### `admit-project-request`: Policy Loading and Inspection request boundary

Covers: `project-request`
Impact: `ADD`
Failure family: An invalid project acquires a supplier or loses its config
Failure mode or stable invariant: TS receives exactly one normalized explicit config, roots, demand and active options. Dart retains its closed shape
Verification owner: Policy Loading and Inspection request boundary
Current verification gap: The closed project validator rejects tsconfig
Failing witness: Private composition with both project kinds. Supply a config to Dart or omit one on TS. A request reaching the supplier or wrong pointer fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Successful YAML parsing misses ignored fields.
Artifact target: Future Policy Loading and Inspection request boundary controls

### `admit-context-coverage`: Mixed Inspection admission and Assessment coverage

Covers: `context-coverage`
Impact: `EXTEND_COVERAGE`
Failure family: A source disappears when compiler membership is incomplete
Failure mode or stable invariant: Each source is assigned once with all valid context cells. Missing, excluded, ambiguous and failed inputs remain distinguishable
Verification owner: Mixed Inspection admission and Assessment coverage
Current verification gap: No TS project participates in the admission barrier
Failing witness: Two configurations sharing a file, uncovered input and independent project. Remove one configuration between launches or let a later capable binding prepare. Any early extraction, clean dropped cell, live child across freeze or late work fails
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Compiler membership alone omits uncovered files.
Artifact target: test/inspection/session_lifecycle_test.dart

### `admit-manifest-constraints`: TS manifest admission

Covers: `manifest-constraints`
Impact: `ADD`
Failure family: A declaration inherits the wrong workspace or manager
Failure mode or stable invariant: Effective declarations retain native name, normalized section, physical role, constraints and origin requirements
Verification owner: TS manifest admission
Current verification gap: No package.json demand reader exists
Failing witness: Prepared nested workspaces with aliases, overrides and competing manager evidence. Introduce a competing lock or an override without a direct declaration. Selecting a manager without proof or satisfying the declaration fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Nearest directory can give plausible wrong ownership.
Artifact target: Future TS manifest admission controls

### `admit-declaration-enforcement`: Assessment declaration suite

Covers: `declaration-enforcement`
Impact: `EXTEND_COVERAGE`
Failure family: An override or successful import disguises an undeclared dependency
Failure mode or stable invariant: Each D-008 enforcing section is judged independently and overrides only constrain
Verification owner: Assessment declaration suite
Current verification gap: No TS declaration is evaluated
Failing witness: Policies with required, unauthorized, unused and optional packages. Remove the only required declaration while retaining a working import and override. A missing violation or change to an unrelated decision fails
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Successful resolution hides unused declarations.
Artifact target: test/inspection/declaration_roles_test.dart

### `admit-npm-instance`: npm workspace integration

Covers: `npm-instance`
Impact: `ADD`
Failure family: A hoisted npm instance borrows another lock entry
Failure mode or stable invariant: Correct physical package, local ownership, entry and provenance for hoists, links, aliases and each D-008 origin
Verification owner: npm workspace integration
Current verification gap: No npm lock join exists
Failing witness: Prepared npm lock v3 workspace with actual compiler targets. Retarget a link or replace the actual nested version while leaving a valid hoisted row. A borrowed origin or missing gap fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Matching package names hide wrong hoists.
Artifact target: Future npm workspace integration controls

### `admit-pnpm-instance`: pnpm workspace integration

Covers: `pnpm-instance`
Impact: `ADD`
Failure family: A pnpm instance borrows a different peer snapshot
Failure mode or stable invariant: The correct peer-specific instance, owner, entry and provenance survive alias and workspace resolution
Verification owner: pnpm workspace integration
Current verification gap: No importer or peer snapshot join exists
Failing witness: Prepared pnpm workspace with v9 lock, shared version and differing peers. Swap peer suffixes or remove the selected importer while keeping an equal-version package. A successful borrowed proof fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Package and version alone ignore peer context.
Artifact target: Future pnpm workspace integration controls

### `admit-origin-reduction`: Mixed origin reporting

Covers: `origin-reduction`
Impact: `ADD`
Failure family: Unsupported proof certifies a target or poisons a valid sibling
Failure mode or stable invariant: Demanded origin or entry failures affect only dependent evidence and retain independent violations
Verification owner: Mixed origin reporting
Current verification gap: No common TS instance reduction reaches the report
Failing witness: Two installed versions and two contexts using one declaration file. Substitute a real package for the embedded library. A ts_lib key, misplaced builtin or lost valid sibling exposes conflation
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Equivalent names can mask a wrong dependency class.
Artifact target: Future Mixed origin reporting controls

### `admit-builtin-selection`: TS binding and planned query comparison

Covers: `builtin-selection`
Impact: `ADD`
Failure family: A shadowed builtin bypasses ownership rules
Failure mode or stable invariant: Only accepted spellings without conflicting targets become node keys. Strict findings follow actual proof
Verification owner: TS binding and planned query comparison
Current verification gap: No TS builtin origin decision exists
Failing witness: Catalog lookups and prepared projects with competing targets. Create node:invented and redirect an apparent bare builtin to a local source. Any builtin grant or bare-builtin finding for either fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. A prefix test trusts invented ambient names.
Artifact target: Future TS binding and planned query comparison controls

### `admit-strict-modules`: TS structural assessment

Covers: `strict-modules`
Impact: `ADD`
Failure family: Strict findings reject valid declarations or miss scripts
Failure mode or stable invariant: Findings distinguish missing module identity and redundant relative segments while preserving ordinary permission checks
Verification owner: TS structural assessment
Current verification gap: Only Dart supplies strict structural findings
Failing witness: Implementation scripts, modules and ambient declarations. Allow a script while rejecting an ambient declaration or normalize away a redundant segment. Any divergent site or pointer fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Counting errors hides unrelated syntax diagnostics.
Artifact target: Future TS structural assessment controls

### `admit-ordered-commit`: Assessment recorder and inspection sink lifetime

Covers: `ordered-commit`
Impact: `ADD`
Failure family: Partial or late facts survive a failed commit
Failure mode or stable invariant: Only the ordered committed prefix survives, each fact with its original locus exactly once
Verification owner: Assessment recorder and inspection sink lifetime
Current verification gap: TS child records cannot currently reach cell recording
Failing witness: Issued cells with repeated slots and interleaved settlement. Fail the second repeat after the first commit then deliver a late callback. Lost prefix, phantom locus or extra append fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. Final equality hides temporary exposure.
Artifact target: Future Assessment recorder and inspection sink lifetime controls

### `admit-mixed-parity`: Shared Plan and Assessment integration

Covers: `mixed-parity`
Impact: `EXTEND_COVERAGE`
Failure family: The combined graph loses a violation or invents a process import
Failure mode or stable invariant: All applicable Dart rule families produce the same expected permissions, violations and witnesses in one graph
Verification owner: Shared Plan and Assessment integration
Current verification gap: Default and private production bindings cannot supply TS parity
Failing witness: One hand-labelled architecture expressed as Dart, TS and combined roots. Remove a proved edge retaining the grant. An unchanged dependency witness, lost grant or missing mixed denial fails
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Two language-specific successes can hide a lost cross-project denial.
Artifact target: test/inspection/report_integration_test.dart

### `admit-archive-integrity`: Release and installation CI

Covers: `archive-integrity`
Impact: `ADD`
Failure family: A partial replacement is accepted as authentic
Failure mode or stable invariant: Archive and final executable identities agree and invalid packages never replace the usable release
Verification owner: Release and installation CI
Current verification gap: Installed checks cover Git only
Failing witness: Authenticated releases for each supported host. Substitute an unauthenticated package or mix revisions. Any accepted replacement, launch or unusable prior installation after refusal fails
Durable and refactor-stable value: Only a real build or installed lifecycle can expose this failure. A matching filename does not authenticate the archive.
Artifact target: Future Release and installation CI controls

### `admit-offline-pair`: Three-host CI package lifecycle

Covers: `offline-pair`
Impact: `ADD`
Failure family: A platform distribution requires local developer tools
Failure mode or stable invariant: All target pairs work offline and preserve the existing Dart command. A missing component is detected
Verification owner: Three-host CI package lifecycle
Current verification gap: No paired platform build exists
Failing witness: Clean machines without user Go, Node or global TS. Mask PATH and remove build caches. A network access, hidden runtime requirement or missing standard library fails
Durable and refactor-stable value: Only a real build or installed lifecycle can expose this failure. A developer machine may silently supply tools.
Artifact target: Future Three-host CI package lifecycle controls

### `admit-public-recognition`: Policy and command conformance

Covers: `public-recognition`
Impact: `EXTEND_COVERAGE`
Failure family: A path or selector changes meaning across public routes
Failure mode or stable invariant: Schema and runtime agree across placement, globs, normalized collisions, selector matching and failure precedence
Verification owner: Policy and command conformance
Current verification gap: Brackets are forbidden and public projects reject TS
Failing witness: Public policy, examples and planned CLI paths for both formats. Treat [id] as a wildcard or allow a TS selector without its project. A spurious match or missing refusal fails
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Schema acceptance alone misses CLI or placement mismatch.
Artifact target: test/plan_conformance_test.dart

### `admit-composition-isolation`: Root self-check and public isolation controls

Covers: `composition-isolation`
Impact: `EXTEND_COVERAGE`
Failure family: Private suppliers leak or production imports escape self-inspection
Failure mode or stable invariant: The Dart TS integration and only actual allowed imports appear on the map. Private suppliers stay unavailable
Verification owner: Root self-check and public isolation controls
Current verification gap: CLI defaults to Dart and TS is a negative fixture
Failing witness: Shipped CLI, root policy and private injected suppliers. Offer a private format with a real executable. Any launch or accepted policy, missing TS owner or invented import fails
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. A declared grant alone does not prove registration or isolation.
Artifact target: test/dart_only_test.dart

### `admit-public-retirement`: Contract conformance and release inventory

Covers: `public-retirement`
Impact: `EXTEND_COVERAGE`
Failure family: A legacy consumer survives the public cutover
Failure mode or stable invariant: Only policy 5 and result 7 survive. Prior policies fail before opening and early errors and export diagnostics use the new contract
Verification owner: Contract conformance and release inventory
Current verification gap: Policy 4 and result 6 remain authoritative
Failing witness: One unpublished coherent candidate and legacy inputs. Leave a version-six export error, Dart-only context or stale starter in a new manifest. Validation must reject the inconsistent release
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Matching version constants conceal old shapes.
Artifact target: test/contracts/generation_test.dart

### `admit-command-behavior`: CLI and Bootstrap suites

Covers: `command-behavior`
Impact: `EXTEND_COVERAGE`
Failure family: Command output or write behavior changes outside the authorized switch
Failure mode or stable invariant: Actual streams, statuses, residual files, diagnostics, versions and compact or full payloads match D-010 and inherited command semantics
Verification owner: CLI and Bootstrap suites
Current verification gap: TS starter and TS project versions cannot appear
Failing witness: Published examples, policy-only and prepared calls. Open a helper during validate, write on dry-run or omit an unopened project. Any forbidden effect or wrong row fails
Durable and refactor-stable value: Reuse the owning suite and add only the missing boundary case. Help output can list an unusable command.
Artifact target: test/cli_test.dart

### `admit-installed-release`: Installed command acceptance

Covers: `installed-release`
Impact: `ADD`
Failure family: An installed release loses its compiler after update
Failure mode or stable invariant: The actual shipped command reports correct TS and mixed results on all targets from one archive
Verification owner: Installed command acceptance
Current verification gap: There is no shipped archive with a TS command path
Failing witness: Final signed or otherwise authenticated release candidate on each supported target. Remove the helper or leave an old one after upgrade. Clean TS success, a fallback launch or lost independent Dart evidence fails
Durable and refactor-stable value: Only a real build or installed lifecycle can expose this failure. A private harness bypasses default registration.
Artifact target: Future Installed command acceptance controls

### `admit-scope-limits`: Mixed CLI negative coverage

Covers: `scope-limits`
Impact: `ADD`
Failure family: Unsupported projects silently acquire fabricated evidence
Failure mode or stable invariant: No Go adapter, alternative compiler selection, Yarn provenance or fabricated framework edges
Verification owner: Mixed CLI negative coverage
Current verification gap: Current CLI rejects TS itself, so exclusions cannot be distinguished inside TS
Failing witness: Unsupported language, manager, compiler and framework controls. Present a Yarn loader and an independent valid TS import. Execution, fabricated proof or loss of the independent edge fails
Durable and refactor-stable value: Keep the independent boundary case with its supplier. A global failure can hide untested exclusions.
Artifact target: Future Mixed CLI negative coverage controls

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Root for all commands before owner checks and after dependency changes | Supported external Dart SDK and explicit prepared PUB_CACHE with pinned collection and hash. Run `dart --suppress-analytics pub get --enforce-lockfile` and `git diff --exit-code -- pubspec.lock`. Select matching fixtures per tool/ci/README.md | Locked inputs and applicable offline Git and Flutter fixtures are identified |
| Owner checks | Each unit before adoption and after any change to its inputs | Apply the owning Matrix evidence before and after with identical controls, focused tests for changed owners and direct consumers, including compiler, protocol and distribution owners. Run fast checks before expensive checks on frozen inputs. Complete required local checks before independent review. Run remote CI only after review and fix closure on the final reviewed frozen snapshot; rerun only affected jobs after fixes | New behaviors fail first for the intended reason. A missed red needs independent original failure and repaired success on the same setup with the deviation recorded. Existing guarantees stay green |
| Dart analysis | Every affected Dart candidate before integration | `dart --suppress-analytics analyze` | Exit zero |
| DCM rules | Affected repository before integration | `dcm analyze . --no-analytics` | No violations or weakened rules |
| DCM metrics | Full stable repository before integration | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Exit zero and complete true with full inventory and no violations |
| Dart regression | Prepared compiler and project changes before adoption | `dart test test/dart*_test.dart` on prepared fixtures, tracing conditional branches, contexts, parts, SDK, placement and provenance | Unchanged native evidence, ordering, exclusions and operation counts |
| Original inputs | After host integration on resolved temporary roots | `dart test test/physical_paths_test.dart test/observations_test.dart test/input_mutations_test.dart` | Correct conflicts, absences, link changes, replay failures and retained facts |
| Parallel recovery | After session changes on multicore hardware in isolated copy | `dart test test/parallel_inspection_test.dart test/parallel_replay_test.dart`. Interrupt discovery and replay separately and force discovery worker exit before delivery | Local recovery remains complete in scope and verdict stays incomplete on failed delivery |
| Cancellation | After process changes and at integration | `dart test test/runtime_failure_test.dart test/policy_loading_cancellation_test.dart` with real processes | Failures before admission, during acquisition and during cleanup respect status and release boundaries |
| Command transport | Integrated commands and writes before publication | `dart test test/inspection/callback_publication_test.dart` and `dart test test/bootstrap_test.dart test/catalogue_export_test.dart test/cli_test.dart` | Paths, residuals, exit and stream controls succeed |
| Root boundaries | Every policy or owner change and integration | `archway validate`, `dart run bin/archway.dart check`, `dart test test/self_check_test.dart` on matched build | Policy examples, transitive imports and self-check complete successfully |
| Generation | Any changed contract input and final candidate | `dart run tool/validation/generate_contracts.dart` in an isolated copy then `dart run tool/validation/generate_contracts.dart --check` on candidate. Compare hashes, design revision and decoded fixture deltas | Exact reproduction with only authorized shape or version changes and no stale output |
| Conformance | After regeneration and at integration | `dart --suppress-analytics run contracts/run_tests.dart` including manifest and semantic checks | Complete inventory and conformance pass |
| Full source | After focused checks on each affected Dart candidate | `dart --suppress-analytics test` with required fixture environment | Full source suite passes with host and opt-in coverage stated |
| Decision catalog | At successor adoption and each ownership change | `python3 tool/validation/verify_adr.py` and inspect current owner references | Lifecycle and paths validate |
| Canonical routes | Changed guidance and command registration before publication | `dart --suppress-analytics run bin/archway.dart skill sync --check`. Follow all changed links and compare command grammar, help, generated reference, skill and editable guidance with actual owners. Report before and after line counts and justify handwritten growth | Working navigation, one value per owner and synchronized skill |
| Git package | Local candidate on each package workflow host before release | Resolve candidate with `git rev-parse HEAD`. Use `dart run tool/installed_package_smoke.dart --install-git . --ref $candidate --expected-commit $candidate` and `dart run tool/installation_lifecycle.dart`. Inspect active bundle lock. On tags also run `dart run tool/installed_package_smoke.dart --install-git https://github.com/GreatPika/archway.git --ref $env:GITHUB_REF_NAME --expected-commit $candidate` in the package workflow | Exact revision, SDK, reinstall and source-unavailable behavior remain valid |
| Process probes | Matching installed executable and SDKs after packaging | `dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and applicable `dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"`. Request Linux syscall tracing where supported | Matching real results. Count completed traces only |
| Work budget closure | Across units at every runtime adoption and integration | Reconcile phase accounting and paired evidence including startup, verification and teardown. Stop under H-001 on missing safe compiler evidence, H-002 on coverage, proof or cost conflict and H-003 on target authentication or legacy consumer conflict | No displaced or missing work, unresolved measurements or weakened acceptance. Reopen architecture on a triggered stop |
| Finding disposition | Each acceptance and integrated fixed-base diff | Compare with the source design, owner rules and observable outcomes. Resolve required findings or report blockers. Cite existing authority or record evidenced durable deferrals under docs/planning/FOLLOW_UPS.md. Report every verdict, host, candidate, fixture and platform skip and any new follow-ups | No unverified mandatory case, unresolved acceptance finding or hidden skip |
| Diff hygiene | Before each handoff and integration | `git diff --check` | Exit zero |
| Lifecycle closure | Active plan and design after acceptance and integration | Apply docs/planning/README.md independently to each artifact. Preserve filenames on movement to history only when its lifecycle ends. Check links, applicable artifact lint and `python3 .agents/scripts/verify_artifacts.py --root .` | Valid active and historical membership, direct links and no premature removal |
