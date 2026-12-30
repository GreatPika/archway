# Change Contract

## Goal

Archway checks prepared TypeScript and mixed repositories alongside unchanged Dart through one reusable Dart SCIP and Tree-sitter evidence path and the existing architectural rules. Only policy v5 and JSON v7 are supported. Commands expose actual dependencies, violations and gaps without guessing targets. Verified language assets remain separate from the Dart installation. A complete private second-language integration establishes the measured recurring cost.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `scip-design` | docs/planning/designs/2026-12-29-scip-language-integration.md |
| Research | none | none |
| PLAN | none | none |
| Other | `s-032` | user request |
| Other | `s-002` | architecture.yaml |
| Other | `s-003` | docs/adr/ADR-0012-isolate-bounded-execution.md |
| Other | `s-004` | docs/adr/ADR-0011-share-bounded-acquisition.md |
| Other | `s-005` | docs/adr/ADR-0002-recheck-original-inputs.md |
| Other | `s-006` | docs/adr/ADR-0004-share-plan-decisions.md |
| Other | `s-007` | docs/adr/ADR-0008-use-dart-io.md |
| Other | `s-008` | docs/adr/README.md |
| Other | `s-009` | contracts/json/public-contract.md |
| Other | `s-010` | lib/src/cli/cli.dart |
| Other | `s-011` | lib/src/cli/cli_output.dart |
| Other | `s-012` | lib/src/core/plan/project_format.dart |
| Other | `s-013` | lib/src/core/assessment/assessment.dart |
| Other | `s-014` | lib/src/core/plan/policy_definition.dart |
| Other | `s-015` | lib/src/policy_loading/policy_schema.dart |
| Other | `s-016` | lib/src/core/assessment/project_evidence.dart |
| Other | `s-017` | lib/src/inspection/inspection.dart |
| Other | `s-018` | lib/src/runtime/runtime_process.dart |
| Other | `s-019` | lib/src/core/plan/direct_dependency_rules.dart |
| Other | `s-020` | contracts/README.md |
| Other | `s-021` | /Users/blackpika/.codex/visualizations/2026/12/28/01a2bcad-9d6f-76e0-b1e9-da243bf1937e/archway-goals.ru.md |
| Other | `s-022` | /Users/blackpika/.codex/visualizations/2026/12/28/01a2bcad-9d6f-76e0-b1e9-da243bf1937e/stock-scip-v2/README.md |
| Other | `s-023` | /Users/blackpika/.codex/visualizations/2026/12/28/01a2bcad-9d6f-76e0-b1e9-da243bf1937e/scip-prototype-core-only.diff |
| Other | `s-024` | lib/src/core/plan/plan.dart |
| Other | `s-025` | lib/src/policy_loading/policy_examples.dart |
| Other | `s-026` | lib/src/adapters/dart/directives.dart |
| Other | `s-027` | contracts/json/export-diagnostics.schema.json |
| Other | `s-028` | .github/workflows/dart-package.yml |
| Other | `s-029` | .github/workflows/explorer.yml |
| Other | `s-030` | tool/explorer/package.json |
| Other | `s-033` | docs/adr/ADR-0013-admit-guarded-typescript.md |
| Other | `s-031` | tool/ci/README.md |
| Other | `repository` | AGENTS.md |
| Other | `verification` | .agents/rules/verification.md |
| Other | `testing` | .agents/rules/testing.md |
| Other | `lifecycle` | docs/planning/README.md |
| Other | `s-034` | tool/validation/generate_contracts.dart |
| Other | `s-035` | docs/adr/ADR-0014-replace-public-contracts.md |
| Other | `s-036` | /private/tmp/aw14.xIidWvHI/compiler2.log |
| Other | `s-037` | /private/tmp/aw14.xIidWvHI/envelope/ES2020Node107.log |
| Other | `s-038` | /private/tmp/aw14.xIidWvHI/perf/launch.log |
| Other | `s-039` | /private/tmp/aw14.xIidWvHI/perf/loadcost.log |
| Other | `s-040` | /private/tmp/aw12-defer.zEvtJM5M/trace.log |
| Other | `binding` | lib/src/inspection/inspection_adapter_binding.dart |
| Other | `receipts` | lib/src/observations/observed_inputs.dart |
| Other | `skill-owner` | lib/src/cli/skill.dart |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `authorized-boundary-risk` | Unapproved public or grammar dependency | A-001 D-001 S-033 S-003 S-004 S-008 | Unit 1 | `authorized-boundary` |
| `contract-readers-risk` | Schema generation drift | A-003 I-003 D-003 D-010 D-011 S-020 | Unit 2 | `contract-readers` |
| `config-admission-risk` | Foreign config or widened Dart names | A-002 R-009 D-002 S-012 S-014 S-015 | Unit 2 | `config-admission` |
| `context-assignment-risk` | Wrong plural assignment | A-002 R-009 D-002 S-013 S-016 | Unit 2 | `context-assignment` |
| `direct-kind-risk` | Wrong kind participates in permission or pending demand | A-012 R-003 D-010 S-019 S-026 | Unit 3 | `direct-kind` |
| `possible-kinds-risk` | Hypothetical decision invents certainty | A-013 R-005 D-010 S-024 S-025 S-006 | Unit 3 | `possible-kinds` |
| `index-identity-risk` | Misbound document or coordinate | A-009 D-001 D-007 R-002 | Unit 4 | `index-identity` |
| `guarded-access-risk` | Untrusted effect before or outside mediation | A-006 R-008 R-012 D-005 I-005 I-006 | Unit 5 | `guarded-access` |
| `input-replay-risk` | Observed changes disappear before replay | A-007 R-006 D-005 D-009 S-005 S-007 | Unit 5 | `input-replay` |
| `receipt-capacity-risk` | Receipt growth displaces required output | A-017 D-004 D-005 R-017 | Unit 5 | `receipt-capacity` |
| `config-cells-risk` | Index content defines membership | A-008 R-004 D-004 D-006 S-016 | Unit 6 | `config-cells` |
| `successor-risk` | Conflicting compatibility authority or lost guard | A-001 D-003 A-004 S-008 S-033 | Unit 7 | `successor` |
| `sole-readers-risk` | A consumer still admits v6 or rejects current data | A-003 I-003 S-020 S-034 | Unit 7 | `sole-readers` |
| `retirement-risk` | Inactive legacy routes survive migration | A-004 I-003 R-016 S-032 | Unit 7 | `retirement` |
| `policy-admission-risk` | Invalid policy reaches inspection | A-003 D-003 S-015 | Unit 7 | `policy-admission` |
| `dart-starter-risk` | Default starter cannot load or overwrites existing files | A-003 D-003 I-002 | Unit 7 | `dart-starter` |
| `adapter-admission-risk` | Public TypeScript activation bypasses project constraints | A-003 D-003 R-016 | Unit 12 | `adapter-admission` |
| `qualification-authority-risk` | Qualification weakens inherited terms | A-020 I-001 S-008 S-035 D-006 D-013 | Unit 14 | `qualification-authority` |
| `compiler-mode-risk` | A fallback resolver certifies Node10 | A-008 D-006 R-019 S-032 S-036 S-037 | Unit 14 | `compiler-mode` |
| `compiler-envelope-risk` | Pinned library silently misreads current semantics | A-008 R-004 D-006 D-007 R-019 | Unit 14 | `compiler-envelope` |
| `site-inventory-risk` | Wrong site, span or unproved target | A-009 D-007 R-004 R-006 | Unit 8 | `site-inventory` |
| `inline-erasure-risk` | Inline type syntax hides a runtime request | A-009 D-007 D-010 R-004 | Unit 8 | `inline-erasure` |
| `bounded-profile-risk` | Repeated compiler or parser work | A-018 D-006 D-007 R-017 | Unit 8 | `bounded-profile` |
| `unused-declarations-risk` | Unused or overlapping declaration disappears | A-010 R-003 D-008 | Unit 9 | `unused-declarations` |
| `selected-instance-risk` | A label replaces the selected package | A-010 R-003 R-004 D-008 | Unit 9 | `selected-instance` |
| `provider-separation-risk` | Type provider substitutes for runtime package | A-010 D-008 S-013 S-016 | Unit 9 | `provider-separation` |
| `package-work-risk` | Unrelated installation audit | A-019 D-008 R-017 | Unit 9 | `package-work` |
| `session-order-risk` | Overlapping or unretired external work | A-005 D-004 R-008 S-017 S-018 | Unit 10 | `session-order` |
| `phase-capacity-risk` | Overflow silently publishes truncated work | A-005 D-004 D-009 | Unit 10 | `phase-capacity` |
| `batch-visibility-risk` | Invalid prefix or lost committed cell | A-011 D-009 R-006 | Unit 10 | `batch-visibility` |
| `late-revalidation-risk` | Late change erases or certifies observed findings | A-007 D-005 D-009 S-005 | Unit 10 | `late-revalidation` |
| `release-trust-risk` | Archive chooses its own trust data | A-014 I-005 D-011 R-007 | Unit 11 | `release-trust` |
| `store-publication-risk` | Partial or corrupt install becomes visible | A-014 D-011 I-005 | Unit 11 | `store-publication` |
| `prerequisite-failure-risk` | Inspection silently provisions prerequisites | A-014 D-011 R-007 | Unit 11 | `prerequisite-failure` |
| `policy-selection-risk` | Policy error changes response generation | A-003 D-003 R-016 I-003 S-009 S-010 S-011 | Unit 7 | `policy-selection` |
| `starter-and-setup-risk` | Opt-in breaks starter or setup output | A-003 I-003 D-003 D-011 | Unit 12 | `starter-and-setup` |
| `policy-only-risk` | Permission work starts runtime or misprojects priority | A-013 D-010 R-005 | Unit 12 | `policy-only` |
| `architectural-fidelity-risk` | Judgment loses an edge or witness | A-012 R-001 R-003 R-004 R-015 D-010 S-021 S-022 | Unit 12 | `architectural-fidelity` |
| `upgrade-recovery-risk` | Upgrade destroys recovery path | A-004 D-003 D-011 I-004 R-016 | Unit 7 | `upgrade-recovery` |
| `actual-transport-risk` | Actual output follows wrong diagnostic or write route | A-003 D-003 D-010 I-003 S-027 | Unit 13 | `actual-transport` |
| `observed-map-risk` | Permission graph masquerades as actual use | A-013 D-010 I-006 R-005 S-029 S-030 | Unit 13 | `observed-map` |
| `self-ownership-risk` | Repository hides its own source or grants reverse dependencies | A-001 R-001 R-002 R-009 D-001 I-002 I-006 S-002 | Unit 14 | `self-ownership` |
| `dart-parity-risk` | Dart output drift | A-023 R-018 D-013 S-004 S-035 | Unit 14 | `dart-parity` |
| `dart-operations-risk` | Dart work inflation | A-024 R-018 D-013 S-004 S-035 | Unit 14 | `dart-operations` |
| `dart-startup-median-risk` | Slower startup median | A-020 R-018 D-013 S-004 S-035 S-038 S-039 S-040 | Unit 14 | `dart-startup-median` |
| `dart-startup-p95-risk` | Slower startup p95 | A-020 R-018 D-013 S-004 S-035 S-038 S-039 S-040 | Unit 14 | `dart-startup-p95` |
| `dart-acquisition-median-risk` | Slower acquisition median | A-021 R-018 D-013 S-004 S-035 | Unit 14 | `dart-acquisition-median` |
| `dart-acquisition-p95-risk` | Slower acquisition p95 | A-021 R-018 D-013 S-004 S-035 | Unit 14 | `dart-acquisition-p95` |
| `dart-command-median-risk` | Slower end-to-end check median | A-022 R-018 D-013 S-004 S-035 | Unit 14 | `dart-command-median` |
| `dart-command-p95-risk` | Slower end-to-end check p95 | A-022 R-018 D-013 S-004 S-035 | Unit 14 | `dart-command-p95` |
| `host-qualification-risk` | Unverified host is advertised | A-014 D-011 I-006 S-028 S-031 | Unit 14 | `host-qualification` |
| `private-portability-risk` | Saved index counts as a second integration | A-016 R-001 R-010 R-014 D-012 H-002 | Unit 15 | `private-portability` |
| `donor-confinement-risk` | Legacy implementation enters indirectly | A-002 D-002 R-009 R-012 R-013 R-014 S-023 | Unit 15 | `donor-confinement` |
| `necessary-cost-risk` | Unnecessary or uncounted work | A-015 D-001 D-012 R-010 R-011 R-017 H-001 H-002 H-003 S-001 | Unit 15 | `necessary-cost` |
| `pipeline-exclusion` | Duplicated compiler host or distributed runtime | R-012 D-001 D-005 | Out of Scope | `necessary-cost` |
| `audit-exclusion` | Unrelated language validation or package manager behavior | R-013 D-006 D-008 | Out of Scope | `necessary-cost` |
| `public-extension-exclusion` | Unapproved public language or plugin surface | R-014 D-001 D-012 | Out of Scope | `private-portability` |
| `extra-donor-exclusion` | Unapproved donor behavior | D-002 R-009 | Out of Scope | `donor-confinement` |
| `extra-work-exclusion` | Unnecessary behavior outside the locks | R-017 D-001 | Out of Scope | `necessary-cost` |
| `conversion-exclusion` | Automatic migration mutates user input | R-016 D-003 S-032 | Out of Scope | `upgrade-recovery` |

## Repository Evidence

- `docs/adr/ADR-0014-replace-public-contracts.md:35` / succession: migration retained runtime guarantees -> narrow only the two qualification terms through ADR-0015.
- `tool/typescript/admission.ts:41` / legacy configuration: ES2020 requires Node10 without modern exports -> check actual compiler resolution independently of target agreement.
- `bin/archway.dart:6` / invocation: main precedes CLI dispatch and explicit stream flushes -> distinguish pre-main compilation from actual execution and capture through stream closure.
- `docs/adr/ADR-0012-isolate-bounded-execution.md:21` / allocation: Execution changed owner while the private restrictions of ADR-0011 survived -> preserve inherited constraints through succession.
- `docs/adr/ADR-0013-admit-guarded-typescript.md:36` / predecessor compatibility: the guarded binding requires two generations -> replace that term through ADR-0014 before switching public commands.
- `docs/adr/ADR-0011-share-bounded-acquisition.md:198` / retained runtime constraint through ADR-0012 and ADR-0013: per-change and integrated comparisons require separate decisions on parity, work and performance -> keep all three independent of TypeScript qualification.
- `tool/validation/verify_adr.py:20` / ADR format: the validator requires implementation state and current owners as does the local catalog -> keep both under I-001.
- `architecture.yaml:1` / scope at the S-002 revision, also governing the remaining baseline observations below: v4 selects bin and lib for Dart, with supplier grants at line 103 -> switch Dart alone first and admit authored TypeScript in the final v5 self-check.
- `test/self_check_test.dart:75` / fixture: the real root policy feeds a synthetic Dart structure -> preserve the Dart control separately when the root requires prepared TS inputs.
- `lib/src/cli/cli.dart:30` / composition: one default binding, private injection and a policy-only export at lines 156–173 -> exercise private inputs before enabling the default binding and keep actual inspection distinct.
- `lib/src/adapters/dart/dart_adapter.dart:32` / opener: Dart opts into preparation but the binding default at lib/src/inspection/inspection_adapter_binding.dart:61 is false -> leave the supplier intact and TS serial.
- `lib/src/policy_loading/policy_loader.dart:22` / private admission: opt-in gates parsed v5 at policy_schema.dart:30, path priority at cli.dart:274 and type validation at assessment.dart:1305 -> retain the semantics and remove generation switches across these owners.
- `tool/validation/generate_contracts.dart:277` / projections: two pairs feed Bootstrap, CLI, Policy Loading and inventory -> regenerate every projection from the sole pair.
- `test/contracts/generation_test.dart:37` / synthetic mutation: test consumers vary source versions -> preserve drift detection independently of wire samples.
- `contracts/json/export-diagnostics.schema.json:47` / ordinary export excludes negative and incomplete -> retain ordinary outcomes when both modes share v7.
- `tool/installed_package_smoke.dart:1303` / installed fixture uses v4 -> migrate operational inputs with repository consumers.
- `lib/src/cli/skill.dart:7` / installed text: skillBody supplies Bootstrap and synchronization -> regenerate the stamped copy after changing commands.
- `lib/src/core/plan/project_format.dart:44` / vocabulary: starter and continuation sets limit all suppliers -> raise only the configurable ceiling under D-002.
- `lib/src/policy_loading/policy_schema.dart:559` / project: format availability and configuration depend on generation -> retain only the descriptor-selected v5 admission.
- `lib/src/core/assessment/assessment.dart:65` / assignment: same-project plurality follows format capability -> retain failed precedence and cross-project ambiguity.
- `lib/src/core/plan/plan.dart:275` / kind decisions: version gates exclude possible kinds -> preserve v5 Plan semantics for CLI and Assessment.
- `lib/src/policy_loading/policy_examples.dart:47` / named permission: examples and CLI at cli.dart:296 consume the same Plan result -> retain one priority and reason projection.
- `lib/src/core/assessment/project_evidence.dart:187` / denominator: requests supply expected files and declaration demands, facts carry type and span at 452 and recorder transfer begins at 702 -> freeze independently of SCIP and publish through the existing seam.
- `lib/src/runtime/runtime_process.dart:153` / process: completion includes pipes and failed reaping can block new launches -> keep invocation guard and observe actual closure before the profile.
- `lib/src/inspection/inspection.dart:507` / lifetime: assessed evidence precedes final recheck, observed_inputs.dart:140 accumulates replay failures -> distinguish rejection before transfer from late retained findings.
- `.github/workflows/dart-package.yml:35` / platforms: three hosts install by candidate revision at line 133 -> use installed qualification per tuple.
- `tool/explorer/package.json:8` / assets: pretest prepares ordinary HTML and build is separate, while .github/workflows/explorer.yml:40 runs tests -> require a fresh candidate build before both rendering checks.

## Boundaries

Owner: The design Contract Interface and its indexed records govern this single outcome. CLI composes suppliers and setup separately. TypeScript owns project semantics and its compiled profile. Pure Dart SCIP under adapters imports only decoding libraries and Plan and Assessment evidence. TS uses Dart's narrow grants plus SCIP. Shared owners never import suppliers. Plan judges permissions, Assessment qualifies facts and graphs, Inspection coordinates, Execution schedules, Runtime bounds processes, Observations owns physical evidence and Dart IO checks original routes.
In Scope: Only R-001 through R-011 and R-015 through R-019 within D-001 through D-013, all I-001 through I-006 and the direct A-001 through A-024 controls. Apply each cited Lock in full. Adapt only D-002 fragment 1 in S-012 and S-013, fragment 2 in S-012 and fragment 3 in S-012, S-014 and S-015 at the design's exact donor ranges against the original D-002 base, independent of the revised design frontmatter. New work uses current owners. S-021 through S-023 supply goals and experimental comparisons only.
Out of Scope: R-012 through R-014 and D-002 exclude all other donor changes including whole files, merges, transitive helpers, Go, VFS, compiler bridge, packaging, tests, schemas and generated outputs. No full language pipeline, custom indexer, compiler host or protocol, runtime distribution, manager emulation, install audit, general compiler validation, unrelated syntax, legacy diagnostic parity, plugin API, registry, other public language, service, persistent index, fallback or new judgment engine. No changed Dart supplier or forced understanding of unsupported implementation languages. R-016 excludes legacy support, automatic conversion and any migration command.
Source of Truth: Schemas own versioned shapes. Invocation and status owners feed generated grammar and exits. Generate compiled projections, synchronized copies and byte inventory from their owners. Independent finite oracles constrain behavior. Derive formats and openers from one binding collection. Frozen membership defines expected work, independently observed inputs prove endpoints. Release build pins trusted CLI expectations. No manually mirrored inventories. Keep only bounded, per-project reuse of immutable revision, configuration, operation or lookup evidence as keyed in D-005 to D-008. Verify identical values and reuse by trace.
Compatibility: Breaking replacement under D-003 and I-003. Only v5 policy and v7 results and export diagnostics. Preserve unrelated CLI behavior, status, streams, writes, defaults and Dart installation. The three existing users upgrade manually with saved policies, releases and consumers. Retain prior component digests for rollback. Include help, installed skill, docs, generated outputs, locks, Explorer and CI in each affected change.
Order Constraints: Units 1–6 retain the original design’s foundations and independent evidence obligations. Unit 7 supersedes only their generation coexistence and opt-in machinery. Start the revised transition there with ADR-0014, prove replacement consumers before producers and switch all existing commands together before continuing the profile. Require A-003 and A-004 before release. Keep TypeScript private until complete binding and verified delivery, then activate binding, setup and template together before actual export and mixed self-check. Use focused boundary evidence at introduction, repeat through installed consumers when they land, and reserve platform claims for I-006. Keep each intermediate state buildable with its own grants, current ADR owners, generated contracts and direct proof. Update Dart scope for new Dart owners as they land. Use private prepared builds until qualified, never advertise a candidate tuple based on local coverage. Qualify the exact release before publishing. The private exercise and reconciliation close this same delivery. Separating the contracts would allow public acceptance without measured reuse. Preserve Units 1–13 under D-003. Start Unit 14 with I-001 before applying either R-018 or R-019. Complete integrated qualification before the private exercise.
Temporal Surface Closure: D-004 discovery and recovery precede admission freeze, then serial index, complete exit and pipe closure, Dart table, profile and ordered transfer. Cancel before launches and publication and check every async return. Reject reentry, late output and relaunch after unconfirmed kill. Drain and detach before cleanup, Assessment and full original-route replay. D-011 setup is a separate explicit operation.
All-Or-Nothing Failure Boundary: Opening affects one binding, admission or corrupt acquisition one project. Validate D-009 before any cell transfer. Preserve independent evidence and completed prefixes on later cancellation. Legitimate site gaps remain local. Late replay never discards findings. Any decisive uncertainty prevents success. Publish verified components by digest only after complete validation. Protect prior releases, starter and export destinations on failure.
Negative Proof And Fixture Quarantine: Exercise actual guards with reachable invalid inputs and adjacent positive controls in isolated disposable trees. No selector, production asset, installation or runtime exception for probes, corpus or private language. H-001 withdraws affected qualification on invisible reads, execution or undetectable wrong completion. H-002 reopens the shared decision for a required new host, judgment engine, donor delta or weaker restrictions. H-003 isolates a mandatory failure or missing safety capability for targeted design re-entry. Do not waive positives or widen scope. Optional unsupported cases remain incomplete as specified.
Bounded Recognition Scope: Only parsed versioned policies and known schemas, admitted SCIP and original source coordinates, D-006 .ts, .tsx, .mts, .cts and declarations, D-007 sites and D-008 selected package records. Guard whole-file synchronous reads, existence and access probes, stat, lstat, listings, readlink and realpath including native, descriptors only within permitted operations. No standalone JS or framework analysis, arbitrary expression evaluation or plugin execution. Stop on unsupported semantics at narrowest proved scope.
Work Budget And Cost Displacement: For each independently adoptable runtime change and again on integration, pair affected Dart workloads against the original D-002 base, preserving the comparison across the revised design boundary. Use identical prepared inputs, SDK, machine and installation mode, adapting only required policy versions. Separate small, large, multi-context, repeated import, serial, error and cancellation cases, cold and warm, source and installed. Under D-013 report unadjusted startup, acquisition and end-to-end median and p95 independently per cell. Only source startup and whole-command intervals containing the same directly attributed extra pre-main compilation of the static SCIP/protobuf graph in `dart run` may reflect it once per invocation (roughly 280 ms on E-055 macOS ARM64, Dart 3.14.2). No fixed subtraction, pooling or allowance for unrelated graph growth, excess, post-main work, acquisition, installed or AOT runs. Reject every other reproducible slowdown. Record paired spread and peak memory, repeat inconclusive pairs, and decide parity and work outside timing. Missing observations block their own claim. Construct fresh bounded work once per invocation and project under D-004. No whole-program pass except the stock indexer. Limit profile library work to D-006 public parsing, modes, resolution and local caches. Charge and compare repeats before return, bound every phase and receipt on both sides, replay all original attempts once through final verification. Freeze admissions once, validate the whole batch before transfer, verify complete component before atomic installation. Read syntax once per revision per parser, resolve each necessary key once including misses and inspect selected package paths only. No query launches, duplicate graph or displaced cleanup work. Drain phases and release private data on every exit, no cross-run cache or rollout sweep. Estimates are physical handwritten additions / deletions including tests, fixtures and tools. Report prose separately. Count each handwritten line once including reused material, comments and blanks. Attribute setup and updates with their tests to delivery regardless of the unit introducing them. D-012 forecasts 650–950 shared production, 1,200–1,800 TS, 750–1,100 integration, 1,300–1,900 tests with fixtures and 350–500 tools. Compare owner totals including support to 2,500 shared, 1,500 TS and 1,000 integration. The original non-delivery forecast excluding the private trial is 4,250–6,250 against 5,000, with delivery 4,750–7,150. Account for migration additions and removals against that forecast without rebasing it. Add private integration and failed attempts separately to total effort. No automatic stop on excess. Count generated bindings, regenerated projections, bundles, locks, mechanical fixture expansions, vendored and unchanged material separately by origin and prove regeneration or source equivalence.

## Execution Units

### [x] Unit 1: Authorize the bounded built-in

Owner: ADR catalog
Boundary: Original allocation carried forward through succession. +45–85 / −1–6 prose.
Verification Profile: `DOCUMENTATION`
Change: Preserve ADR-0013’s narrow exception to ADR-0012, including Execution, remaining ADR-0011 terms, recovery, Dart IO and guarded D-005 access. Carry its non-version obligations through I-001.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `authorized-boundary` | Private-only predecessor | Adopt the bounded successor | One accepted successor, ordered catalog and reciprocal links | Carry all unchanged allocation, preparation, recovery and lifetime terms through every owner update |

Depends On: None

### [x] Unit 2: Prepare current readers and format assignment

Owner: Contracts and Policy Loading
Boundary: Private reader and format assignment before public activation. +420–620 / −35–90, plus 25–50 prose.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Preserve the private v5/v7 schema, projection and oracle foundations for I-003. Adapt exactly D-002 to current Plan, Assessment and policy admission. Exercise contract readers and private formats before public production. Only current-generation guarantees survive the switch.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `contract-readers` | Independent positive and malformed cases | Read and regenerate current reader inputs | v5/v7 and export diagnostics checked against owners | Include contexts, plural assignment, coverage, spans, tool failures, kind priority, uncertain examples, nullable pointers, setup and export statuses |
| `config-admission` | Formats with different alphabets and optional configField | Bind projects through policy admission | Only the declared field supplies normalized PlanProject.configFile, required when declared. Require a lowercase token starting with a letter and continuing only with lowercase letters, digits or underscore | Lowercase token excluding id, adapter and package_roots. Only raise the configurable ceiling for leading hyphen or digit and continuing period. Keep scoped and Dart sets intact |
| `context-assignment` | Repeated file candidates in one or several projects | Assign and project the resulting file | Sorted plurality only within one explicitly opted-in project, otherwise ambiguous | Failed precedence wins. Default false. Expose every candidate with singular context_id only for one selection, null otherwise |

Depends On:
- Unit 1 — produces: successor authority for versioned behavior; consumed as: limits on admitted formats and schema changes

### [x] Unit 3: Decide actual and possible use kinds once

Owner: Plan
Boundary: One direct permission decision for Assessment, paths, named queries and examples. +350–500 / −25–70.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Implement D-010 with v5 optional boolean type_only and immutable default-false supportsTypeOnly. Filter known matches and pending entry demand together. Reject unsupported positive facts in v5 Assessment. Evaluate eligible kinds after ownership guards, all active formats on unknown extensions. Partition ordered matches once with shared ordinary decisions. Project the merged result through private readers and examples before enabling v5.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `direct-kind` | Known local and named uses, missing entry and type-incapable source | Apply direct rules and exceptions | Absent filter admits both kinds, true only type, false only runtime. Opposite kind never requests entry | Preserve ordered reasons and pointers. Unsupported v5 positive facts become incomplete before judgment. Unproved kinds remain gaps. Dart emits false |
| `possible-kinds` | Planned and named inputs, missing files and entry evidence, equal or conflicting kind decisions | Evaluate v5 queries and examples | Different verdicts give undetermined/use_kind_unknown and null pointer. Equal verdicts keep only common reasons and pointers | Apply D-010 exactly. Differing reasons clear pointers and yield not_allowed for two denials or use_kind_unknown for two unknowns. Allowed shares ordinary reason. Only denials have priority_unknown if either uncertain or reasons differ. Pointer alone never sets it. Undetermined and uncertain reason-pinned examples unevaluable, unpinned proved denial retained |

Depends On:
- Unit 2 — produces: private readers and format options; consumed as: versioned predicate admission and result shapes

### [x] Unit 4: Turn a bounded stock index into detached candidates

Owner: SCIP under adapters
Boundary: Pure Dart index reader and join against detached site inputs. +430–625 / −0–15.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Add the narrow D-001 module and locked Dart protobuf dependency with generated decoding. Implement D-007 coordinates, identity, candidate and ambiguity handling, detached site joins, coverage and evidence construction. Consume independently observed bytes and frozen cells supplied by callers. Keep all IO, language policy and judgment outside. Exercise on real stock records and known sites without any runtime launch.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `index-identity` | Real stock bytes, verified roots and independently positioned sites | Decode within phase limits and join normalized records | Exact physical document and half-open literal span select unique definitions. Document-local symbols stay local | UTF-8, UTF-16 and UTF-32 zero-based inputs, unspecified only for unambiguous ASCII. Reject splits, invalid bounds, ambiguous aliases and out-of-root claims. Retain ambiguity and coverage gaps |

Depends On:
- Unit 1 — produces: permitted evidence allocation; consumed as: import and grant boundary for the decoder

### [x] Unit 5: Constrain child access and replay its inputs

Owner: Observations with the TypeScript component guard
Boundary: One receipt lifecycle from actual guarded access to independent Dart IO replay. +495–725 / −5–25.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Establish D-005 before tool loads with closed startup through Runtime, testable on pinned tool access independently of a project session. Keep original operation evidence including failures, compare repeats, admit and bound receipts in Observations and recheck original routes. Build authored TypeScript into verified component inputs. Keep the guard and Dart checks on their respective sides of the same protocol.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `guarded-access` | Pinned graph, poisoned environment, scripts, linked routes and caught denied operations | Start each guarded phase on admitted inputs | Only absolute external system executable, verified modules and approved built-ins run under closed arguments and environment | No shell, preload, inherited lookup, project code, plugins, installs, network, spawn, worker or addon. Restrict physical reads and exclusive index output before access. Refusals stick |
| `input-replay` | Original routes with repeated reads, links, type searches and misses | Compare receipt history across operations, phases and independent final replay | First result persists per operation, original route and normalized result-affecting options. Observed difference or refusal stays sticky | Cover bytes, metadata, listings and kinds, hops, resolved paths and failed attempts. Absent ancestors only by proof or closed boundary. No snapshot claim |
| `receipt-capacity` | Repeated and distinct option keys at the phase byte boundary | Retain and transfer guarded evidence | Charge keys, options, values, hops and framing before storage on both sides, at least one byte per receipt | Separate phase receipt, stdout, ordinary output and index allowances. Project retention at most phase sum. Overflow rejects admission or batch even on zero exit without retry or truncation. Replay prior receipts |

Depends On:
- Unit 1 — produces: external trust and IO authorization; consumed as: closed child access and physical replay boundary

### [x] Unit 6: Freeze TypeScript membership independently of the index

Owner: TypeScript admission
Boundary: Admission of explicit project inputs. +300–450 / −0–10.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Implement the TypeScript format and guarded D-006 configuration closure and eligibility over ProjectRequest, retaining physical and original identities. Produce frozen descriptors and membership for the project barrier. Confine compiler library use to the approved operations, including downstream profile work. Qualify the membership envelope independently of resolution.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `config-cells` | Explicit tsconfig, extends, references, overlapping files and multiple modes | Admit project independently of index | Canonical config plus effective options fingerprint and physical discovery intersection produce each eligible cell including empty files | Retain original routes and unassigned expected files. Missing config, cycle, invalid closure or uncertain membership leaves project incomplete. Narrow gaps for unsupported semantic inputs |

Depends On:
- Unit 2 — produces: normalized project config and plurality; consumed as: input and assignment for TS contexts
- Unit 3 — produces: format kind capability; consumed as: opt-in for type-bearing evidence
- Unit 5 — produces: guarded component and checked observations; consumed as: admission access to prepared files

### [x] Unit 7: Replace the public generation for all existing commands

Owner: Public contracts and CLI
Boundary: One breaking switch. Prepare authority and readers first. Partial deployment would strand the Dart starter or root. +300–550 / −350–700 plus 50–100 prose, bulk fixture conversion and generated outputs counted separately.
Verification Profile: `BEHAVIOR_CHANGE`
Change: First supersede ADR-0013 with ADR-0014 under D-003. Then prepare sole v5/v7 readers, independent oracles, examples, fixtures, inventory and installed consumers. Prove the replacement before switching Policy Loading, Plan, Assessment, Bootstrap, CLI and Dart-only architecture.yaml together. Remove dual paths in that switch. Update the public contract, manifest design revision, generated projections, README, AGENTS, help and synchronized skill. Preserve independent runtime and rule guarantees. Leave TypeScript private.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `successor` | ADR-0013 requires compatibility | Adopt ADR-0014 before migration | One accepted successor, reciprocal headers and ordered catalog in one change | Preserve predecessor body and date, all non-version terms, current owners and implementation state |
| `sole-readers` | Independent current inputs and isolated old version mutations | Read policy, result and export diagnostic data | Accept valid v5/v7 controls and reject v4 and both v6 forms | Preserve assignment, priority, evidence, failure and diagnostic checks. Regenerate only current projections |
| `retirement` | Replacement consumers proved | Retire old support with the switch | No old schemas, branches, positive fixtures, generation selectors or compatibility tests remain | Transfer independent detection to current oracles before deletion. Keep old input values only in rejection probes |
| `policy-admission` | Valid Dart and independently malformed inputs | Load through the bounded policy parser | Only unique integer root version 5. Missing, malformed, duplicate or unsupported versions including 4, duplicate keys, unknown fields and unavailable adapters give invalid_policy before inspection | No text scan. Dart rejects tsconfig. No premature TS access |
| `policy-selection` | Existing commands, including skill and ordinary export, valid and failing invocations | Run through grammar, root, policy and execution | Every JSON emission uses v7, including early usage, unreadable policy, cancellation and write errors | Preserve help and version text, identity, sorted project versions including failures, compact/full, priority on both query forms, exits, diagnostics and stream precedence. Ordinary export keeps outcomes and clean silence. Repeat A-003 on each new command |
| `dart-starter` | Empty, conflicting or protected destination | Run default init and load the resulting starter | Dart v5 app at ./ and v7 output, valid without Node | Keep reservation, dry-run, preflight, skill and existing write failure semantics. Repository Dart policy validates and checks on v5 |
| `upgrade-recovery` | Clean install or saved policy, consumers and prior release | Follow I-004 guidance, adapt consumers, manually set version 5, validate before check, then roll back | Dart works without Node, v7 consumers read expected findings. Restoring original bytes, consumers, release and applicable component recovers original results | No automatic edits or migration command. Exercise each manual upgrade path for the three users. Repeat with later guidance, including online and offline components, preparation, defaults, limitations and prerequisites |

Depends On:
- Unit 1 — produces: guarded allocation and predecessor terms; consumed as: unchanged obligations of ADR-0014
- Unit 2 — produces: private schemas and readers; consumed as: sole replacement generation
- Unit 3 — produces: kind-aware Plan and Assessment; consumed as: current query and judgment behavior

### [x] Unit 8: Conserve sites and resolve only missing evidence

Owner: TypeScript syntax profile
Boundary: One source inventory projected across frozen cells. +520–750 / −0–15.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Use verified web-tree-sitter WASM with ABI check, TS or TSX grammar and independent public AST comparison. Apply all D-007 forms, binding and literal limits and per-config kind rules. Supply required unique supplemental keys and gaps to the Dart join. Qualify mode-dependent targets, spans and kinds with D-006 compiler controls. Leave instance proof to D-008.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `site-inventory` | Hand-located original operands in TS and TSX | Compare both inventories by extent, kind and explicit markers then join by cell | One-based UTF-16 exclusive span including delimiters, literal meaning, relation, context, null branch and graph participation for each proved edge | Cover every D-007 form. Exclude comments and proved shadowing. Unknown binding, computed operands, missing document, syntax disagreement or conflicting proof yield located gaps beside independent denials |
| `inline-erasure` | One side-effecting NodeNext ESM module, two configs toggling verbatimModuleSyntax | Project whole and inline type import and re-export into each cell | Both whole forms are type-only. Nonempty all-inline forms are runtime when the empty clause is preserved and type-only when erased | Declaration contexts and type expressions remain type-only. Mixed, side-effect and ordinary forms runtime-capable. No usage inference or extra parse. Uncertain kind gives located gap alongside independent denial |
| `bounded-profile` | Several cells per source with repeated resolutions, missing candidates and distinct modes | Acquire from frozen inventory and compact candidates | One WASM initialization per profile, one Tree-sitter inventory and AST confirmation per project source revision. One resolution per required key including misses | Only exact verified local unique document/config bypasses and must bypass. Supplement shared documents, uncertain aliases, absent candidates, scope exits and external identities. No program or checker outside stock |

Depends On:
- Unit 4 — produces: detached table and join; consumed as: profile input and site reconciliation
- Unit 6 — produces: frozen configuration files, modes and options; consumed as: per-cell projection of one inventory

### [x] Unit 9: Prove declarations and selected package instances

Owner: TypeScript package evidence
Boundary: Manifest declarations at admission and selected uses at resolution. +460–680 / −0–10.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Satisfy ProjectRequest declaration demands before acquisition independently of use. Apply D-008 to selected targets, workspace routes and entry facets under effective import or require mode. Preserve actual package identity separately from declaration providers. Use the same bounded proof for declared demands and observed uses where applicable.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `unused-declarations` | Declared roots including unused workspace targets and demanded entries | Capture independent declarations during admission | Dependencies, dev, optional and peer sections retain original pointers, names, ranges and roles, workspace and demanded target evidence | Preserve overlaps. Optional precedence affects installed selection only. Overrides are resolution inputs. Missing facets affect dependent judgments only |
| `selected-instance` | Real npm lock v3 and pnpm lock v9 workspaces with aliases, links and peers | Resolve by importer and mode and prove selected physical root | Workspace and proven scope exits stay local. External npm identity requires real root, manifest name and version and consistent selection proof. Only proved builtins use node. Respect scoped names and alternate proven layouts | Literal specifiers, exact alias and entry relative to proved root. Follow npm importer and install path or pnpm importer, package and peer-qualified snapshot. Other layouts require equivalent unambiguous proof |
| `provider-separation` | Bare foo with simple JS main and separate @types/foo in both managers | Join provider resolution to the actual emitted request | Actual ban on npm:foo fires at import, npm:@types/foo use ban stays silent and independent declaration ban fires at manifest | Observe importer node_modules route including pnpm link. Missing entry retains proved package denial with demanded gap. Missing selection gives gap. Never strip prefix or substitute declaration entry |
| `package-work` | Fixed declarations and selected routes, growing unrelated tree | Read relevant manifests and lock records | One declaration interpretation per root and one read per relevant lock per project for proof | Limit selected lookups to importer, workspace, links, snapshot, manifest and demanded entry. No graph traversal or version selection |

Depends On:
- Unit 6 — produces: admitted project roots and options; consumed as: independent declaration and workspace inputs
- Unit 8 — produces: classified operands and resolution evidence; consumed as: selected use and entry requests

### [x] Unit 10: Publish guarded projects through Inspection

Owner: TypeScript inspection binding
Boundary: Private complete session from opening to replay. +385–560 / −10–35.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Join D-004 phases and D-009 transfer using existing invocation guards, Inspection and CellRecorder. Run the stock root index with references, consume private output after closure and pass only the compact table and inventory to the profile. Freeze admissions including declarations across projects first. Validate all batch evidence before synchronous transfers. Exercise the binding privately with prepared verified artifacts and mixed projects.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `session-order` | Mixed, empty and failed projects with cancellation and reentry | Drive private Inspection from discovery to retirement | One corpus and recovery, immutable formats once, lazy opening and one preflight per used TS binding, ID-ordered admissions before serial acquisition | No TS early preparation. At most one admission, stock index and profile process per project in that order with one bounded input each. Check cancellation before launch, publication and every async return |
| `phase-capacity` | Valid phase input at and just above each configured bound | Acquire and release the project | Bound input, index, output, diagnostics, decoded counts, memory and time before use. Reject excess without truncation | Drain and detach sessions before cleanup, Assessment and replay. Keep only detached evidence and replay data past project. Report cleanup failures |
| `batch-visibility` | Frozen mixed admissions with staged TS facts | Validate entire batch and transfer in admission and source order | Malformed, foreign, duplicate, failed, overflowing, drifting or receipt-deficient acquisition transfers nothing. Retain admissions, declarations with affected gaps and independent projects | Finish attribution first. Synchronous callback-free CellRecorder transfer. Cancellation before first discards all, between cells retains exactly committed prefix. Missing documents and unresolved sites are scoped gaps. Validate process completion, envelope, identity, every cell key, coverage, receipts and stable inputs before first transfer |
| `late-revalidation` | Published denial and original routes from successful and discarded attempts | Recheck every route after Assessment | Late changes and replay failures retain facts and violations with each failure, incomplete and atomic_snapshot false | Keep earlier failures sticky, continue independent probes. Only complete results allow ok or negative |

Depends On:
- Unit 4 — produces: Dart candidate construction and coverage; consumed as: bounded handoff after the stock child closes
- Unit 5 — produces: admitted receipts and replay; consumed as: pre-transfer validation and final input interval
- Unit 9 — produces: complete admission and classified target evidence; consumed as: frozen declarations and acquisition batches

### [x] Unit 11: Publish verified components in the user store

Owner: Setup and release inputs
Boundary: Release manifest, build and digest publication with read-only binding preflight. +500–900 / −0–20 delivery including tests, plus 10–25 prose.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Implement I-005 and D-011 as one trust boundary. Build the immutable archive, notices, pinned graph, locks and CLI-trusted expectations independently of downloads. Verify the selected release through the actual private binding. Keep command exposure for the public switch. Use candidate release inputs for installed qualification. Restrict published tuples to demonstrated coverage in Unit 14.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `release-trust` | Release build and pinned graph | Build the component and bind CLI expectations | Independent immutable manifest covers archive size, digest, entry digests, versions, hosts, Node compatibility, ABI and closed graph | Start with scip-typescript 0.6.2, TypeScript 6.0.3, web-tree-sitter 0.25.10, TS/TSX grammar 0.23.2 and Node 26.15.0. Compile profile at build time, include notices and locks. Qualify changed tuples before publication |
| `store-publication` | Clean, concurrent, corrupt and interrupted installations | Acquire by release HTTPS or local offline archive | Verify before bounded extraction to private sibling outside project, verify contents then serialize and atomically rename on same filesystem to immutable digest path | Reject links, escapes, duplicates, extra files, size and digest errors. Never overwrite corrupt or live content. Reverify winner, reuse retry, retain prior release. Remove failed stage or report residual |
| `prerequisite-failure` | Missing or tampered assets or wrong system runtime alongside Dart | Open the selected release for inspection | Read-only revalidation leaves TS incomplete with language, required and supported runtime, observed mismatch and local or CI recovery | No install, repair, store writes or runtime download. Unaffected Dart remains usable without Node |

Depends On:
- Unit 10 — produces: complete guarded supplier; consumed as: release component payload and read-only qualification consumer

### [x] Unit 12: Enable TypeScript opt-in on the installed CLI

Owner: CLI composition
Boundary: One public switch for policy, check, setup and init. +250–375 / −20–50, plus 35–70 prose.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Statically add exactly TypeScript next to Dart. Activate D-003 for TypeScript policies and D-011 setup, explicitly selected TypeScript init and v7 outputs including partial failures. Connect Bootstrap, versioned examples and queries. Update help, public contract, README, AGENTS and bundled skill from its owner for commands as enabled. Preserve saved-policy rollback.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `adapter-admission` | Dart, TS, mixed and malformed v5 projects | Load through installed commands | Accept Dart, TS or both. TypeScript requires id, adapter typescript, nonempty package_roots and exactly one tsconfig repository file | Reject foreign, absent, duplicate and invalid fields before inspection. Keep v7 on all failures and Dart unchanged |
| `starter-and-setup` | Fresh tree, conflict, dry run and invalid invocation | Select explicit TypeScript init or setup typescript with optional offline FILE | init --template typescript yields v5/v7 app at ./ with tsconfig.json. Default stays Dart v5/v7. setup typescript [--offline FILE] uses v7 after valid admission with empty projects and ok or error JSON | Preserve init reservation, preflight, no overwrite, dry-run, skill and failure semantics. Earlier grammar failure stays v7 |
| `policy-only` | Missing files and tools on v5 | Query paths and named dependencies, validate examples and export permissions | Plan alone supplies verdict, reason, pointer and v7 priority_unknown on paths and named queries | No runtime launch or setup, no observed facts. Preserve ordinary exports, v7 shape and all ownership guards |
| `architectural-fidelity` | Pinned prepared ky, pathe, ts-pattern, type-fest and signals plus independent controls | Run all 52 comparisons and adversarial rule pairs through actual checks | Reconcile 400 files, 1,898 sites, 1,887 index targets, four supplements, seven unresolved on pathe and signals and 1,917 imposed violations by identity | Preserve direct per-context decisions, repeats only by context and file, union reachability and cycles with mixed-context witnesses. No unexplained gap even on incomplete runs |

Depends On:
- Unit 7 — produces: sole policy and JSON generation; consumed as: admission and output for the additional binding and commands
- Unit 3 — produces: kind-aware decisions; consumed as: v7 queries, examples and judgments
- Unit 10 — produces: complete private supplier; consumed as: sole additional binding
- Unit 11 — produces: trusted release store and preflight; consumed as: setup writes and inspection reads

### [x] Unit 13: Render observed dependencies without changing permission maps

Owner: CLI export and Explorer
Boundary: One additional export mode with both renderers and Linux bundle checks. +370–550 / −10–40, plus 10–25 prose.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Implement D-003 grammar precedence for actual export. Render D-010 full results from the same inspection path for v5. Carry I-003 streams and exits through existing output protections. Update command consumers, synchronized guidance and the Explorer workflow, filter and guide in the same change.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `actual-transport` | Good and bad invocations, valid v5 or malformed or missing policy | Admit export --actual --format html or export --actual --format mermaid and render one full check | Only v7 diagnostics from earliest usage and root failures through cancellation and write errors | Document on ok/0, negative/1 and incomplete/2. Clean stderr silent, non-ok v7 diagnostic explanation. No document on usage, invalid policy or pre-render failure. Preserve protected writes and existing error codes |
| `observed-map` | Observed mixed results with unused grants, unsafe labels and links, gaps and declarations | Render both formats from one full inspection per invocation | Show actual local and named edges, project, context, kind, spans, witnesses, distinct declarations, rule, reason, locations, gaps and status | Separate unproved sites from edges. Escape labels and links. Keep permission exports unchanged. Include D-008 provider control |

Depends On:
- Unit 12 — produces: installed versioned inspection route and diagnostics; consumed as: actual export input for v5 projects

### [x] Unit 14: Check the repository through the installed mixed route

Owner: Root policy and package CI
Boundary: Only switch the self-check once both suppliers work. +270–415 / −15–55, plus 25–50 prose.
Verification Profile: `BEHAVIOR_CHANGE`
Change: First supersede ADR-0014 with ADR-0015 under I-001. Apply D-006 and D-013 to release qualification. Complete I-002 and I-006. Extend the v5 architecture.yaml with distinct projects, authored tool scope, narrow grants, constraints and examples. Adapt the existing self-check fixtures, keep isolated Dart independent and exercise installed prerequisites, mixed preparation, recovery and unsupported hosts. Synchronize usage, release eligibility, filters and CI guide. Keep ordinary Explorer preparation functional on the migrated root. Complete the release compiler and installed tuple comparisons on the integrated candidate. Preserve Dart output, work and performance at each affected change and on integration.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `qualification-authority` | ADR-0014 governs qualification | Adopt ADR-0015 before either exception | Ordered catalog and reciprocal headers together, accurate implementation state and current owners | Preserve predecessor date and body, D-003 and every inherited term except R-018 and R-019 |
| `compiler-mode` | Independent release comparisons | Verify executable versions and effective mode for each pair | TypeScript 5.9.3 only for simple ES2020/Node10 without modern exports. Native 7.1.2 for every other release comparison | Require explicit Node10. Reject fallbacks even on identical targets. Neither oracle is a user or inspection prerequisite |
| `compiler-envelope` | All qualified mode pairs plus invalid combinations | Qualify the integrated profile against the independent release compiler | Each R-019 compiler in its designated mode confirms file list, modes, resolutions, locations and use kinds | NodeNext/NodeNext, Node20/Node16, ESNext/Bundler and simple ES2020/Node10 without modern exports. Include conditions where supported. No inspection dependency on the oracle |
| `self-ownership` | Candidate release source and migrated root | Inspect installed mixed repository and isolated Dart | Every authored supported source and observed edge belongs to expected narrow owner. Reverse import rejected. Dart supplier unchanged | Include external grants, public entry points, constraints and examples. Exclude generated copies from authored scope. Check unsupported sources separately |
| `host-qualification` | Candidate installed on macOS, Linux and Windows | Run installed matrix before and after prepared setup | Each qualified tuple has a complete positive mixed control and guarded access trace. Missing evidence excludes tuple with documented unsupported status | Exercise absent and incompatible Node, absent assets, Dart without Node and recovery on each applicable host. Keep guide and input filters aligned |
| `dart-parity` | Paired Dart workloads under Work Budget | Compare raw streams, exits, status, ordering, compact and full results against independent expectations | Only D-003 and D-010 changes including version-derived identity differ | Each affected runtime change and integrated candidate independently |
| `dart-operations` | Paired Dart workloads under Work Budget | Trace native operations, synchronous paths and original-route replay outside timing | Preserve native work counts, synchronous paths and bounds | Each affected runtime change and integrated candidate independently |
| `dart-startup-median` | Paired Dart workloads under Work Budget | Measure startup median separately | No reproducible startup median slowdown in any cell beyond directly isolated R-018 | Each affected runtime change and integrated candidate independently |
| `dart-startup-p95` | Paired Dart workloads under Work Budget | Measure startup p95 separately | No reproducible startup p95 slowdown in any cell beyond directly isolated R-018 | Each affected runtime change and integrated candidate independently |
| `dart-acquisition-median` | Paired Dart workloads under Work Budget | Measure acquisition median separately | No reproducible acquisition median slowdown in any cell | Each affected runtime change and integrated candidate independently |
| `dart-acquisition-p95` | Paired Dart workloads under Work Budget | Measure acquisition p95 separately | No reproducible acquisition p95 slowdown in any cell | Each affected runtime change and integrated candidate independently |
| `dart-command-median` | Paired Dart workloads under Work Budget | Measure end-to-end check median separately | No reproducible end-to-end check median slowdown in any cell beyond directly isolated R-018 | Each affected runtime change and integrated candidate independently |
| `dart-command-p95` | Paired Dart workloads under Work Budget | Measure end-to-end check p95 separately | No reproducible end-to-end check p95 slowdown in any cell beyond directly isolated R-018 | Each affected runtime change and integrated candidate independently |

Depends On:
- Unit 7 — produces: ADR-0014 and the sole public generation; consumed as: predecessor and retained migration terms for ADR-0015
- Unit 12 — produces: installed opt-in and setup; consumed as: prepared self-check and recovery route
- Unit 13 — produces: ordinary and actual Explorer consumers; consumed as: migrated root rendering inputs and qualification

### [x] Unit 15: Measure reuse on a private second language

Owner: Private portability exercise
Boundary: Separate incremental target +500–1,500 / −0–40 for a successful trial including shared adjustments and proof. Account failed attempts separately.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Qualify and pin a distinct stock indexer and grammar on real sources under D-012. Prefer Python only if eligible. Exercise the production shared path privately through completion. Keep probes outside release inputs, account for incremental work and reconcile the full change under A-015. A failed candidate leaves this result open.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `private-portability` | Qualified distinct language on pinned real sources | Launch stock tool under guard and follow syntax, shared join, transfer, judgment and replay | Complete allowed run then complete denial on same known edge at exact location and rule. Evidence removal and replay drift each incomplete, restoration complete | Record language, revisions, pins, edges, coverage, outcomes and incremental cost. No public binding, patched dependency, weakened restriction, fixture-specific behavior or distribution |
| `donor-confinement` | All changes including tools and release dependencies | Reconcile provenance against D-002 donor and original D-002 base | Only the three named generic fragments in S-012 through S-015 are adapted | Apply at introduction and on entire final tree. Exclude transitive prerequisites, tests, generated inputs and other donor surfaces |
| `necessary-cost` | Base and full release change plus private attempts | Attribute every mechanism and count physical handwritten additions | Each addition tied to an exact lock, concrete failure or safety risk, existing evidence deficit and recurring cost. Remove dispensable work | Apply per change and overall. Reconcile category and owner totals, deletions, delivery and incremental costs separately. Enforce H triggers independently of cost |

Depends On:
- Unit 10 — produces: shared guarded acquisition to replay; consumed as: real private supplier route
- Unit 11 — produces: release trust and delivery inventory; consumed as: qualification limits and leak comparison
- Unit 14 — produces: mixed source inventory and installed baseline; consumed as: comparison boundary for incremental cost and isolation

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `authorized-boundary-proof` | `authorized-boundary` | `MANUAL_INSPECTION` | ADR catalog and predecessor chain against resulting imports | Original private allocation excludes the new supplier | Compare old and new decision clauses, actual owners and state at each transition | Observe ADR catalog and predecessor chain against resulting imports. Reject a valid header. | A linked successor drops the recovery barrier. Clause comparison exposes the omission | `NONE` | None | None |
| `contract-readers-proof` | `contract-readers` | `STRUCTURED_DATA_CHECK` | contracts/json schemas, semantic oracles, fixture index and generated projections | Original generator lacks v5/v7 | Vary schema values independently in disposable inputs. Compare every compiled consumer, exported definition, inventory and hash to the selected owner and validate fixtures with the matching reader | Observe contracts/json schemas, semantic oracles, fixture index and generated projections. Reject hash parity alone. | A stale Bootstrap constant survives regeneration. A changed schema version must reach the starter projection | `EXTEND_COVERAGE` | test/contracts/generation_test.dart and versioned conformance fixtures | `contract-readers-admission` |
| `config-admission-proof` | `config-admission` | `TEST` | Policy Loading to bound projects and named selectors | No config field and narrower ceiling | Exercise required, missing, unsafe, foreign and reserved keys and valid and invalid names on both format domains. Compare bound values and rejection positions | Observe Policy Loading to bound projects and named selectors. Reject constructor acceptance. | A digit works in every language. The same disallowed Dart selector must still fail | `ADD` | Policy admission format cases | `config-admission-admission` |
| `context-assignment-proof` | `context-assignment` | `TEST` | Assessment assignment and wire result | All resolved plurality becomes ambiguous | Compare candidate identities and status under input permutations, failed, default, opted-in and crossing cases | Observe Assessment assignment and wire result. Reject count of accepted files. | First context silently wins. Check null ID and full ordered candidates | `EXTEND_COVERAGE` | test/inspection/assignment_test.dart | `context-assignment-admission` |
| `direct-kind-proof` | `direct-kind` | `TEST` | Plan and Assessment decisions with explicit actual facts | Rules ignore the recorded kind | Cross each filter with each fact, entry availability and capability. Compare demands, verdicts, gaps, witnesses and original pointers | Observe Plan and Assessment decisions with explicit actual facts. Reject checking fact flags alone. | Opposite-kind pending rule masks a denial. Inspect needsEntry and priority independently | `ADD` | Plan direct-rule and Assessment boundary cases | `direct-kind-admission` |
| `possible-kinds-proof` | `possible-kinds` | `TEST` | Plan query results and Policy Loading example evaluation | Only one possible use projection exists | Independently work both projections including ownership guards, unknown extension, Dart alone, mixed eligibility, missing entry, opposite pending and pointer-only changes. Observe single ordered partition and shared ordinary decision with temporary work trace | Observe Plan query results and Policy Loading example evaluation. Reject comparing both callers to each other. | Two denials with different reasons keep a specific pointer. Compare reason, priority, pointer and pinned example diagnostic | `EXTEND_COVERAGE` | test/plan/policy_examples_test.dart and Plan permission cases | `possible-kinds-admission` |
| `index-identity-proof` | `index-identity` | `TEST` | Dart SCIP input to detached candidates, facts and coverage | No stock decoder or join | Hand-map CRLF, Unicode, repeated literals, identical local IDs, missing and duplicate definitions. Observe bounded decoding on oversized lengths and counts before allocation. Compare exact bytes, endpoints and gap locations | Observe Dart SCIP input to detached candidates, facts and coverage. Reject total decoded records. | An adjacent identical literal acquires the other endpoint. Original byte ranges distinguish both | `ADD` | Shared SCIP reader and join cases | `index-identity-admission` |
| `guarded-access-proof` | `guarded-access` | `RUNTIME` | Pinned graph audit and independent per-host module and system traces from startup through exit | No supervised TypeScript process exists | Compare all loads, filesystem effects and blocked attempts to D-005 including native realpath, standalone descriptors, streams, unknown options, async and watches. Pair valid controls with hostile probes on the component, repeated per installed tuple under host qualification | Observe Pinned graph audit and independent per-host module and system traces from startup through exit. Reject missing sentinel or Node permission flags. | A caught preload opens and restores a file. Trace must show prevention before effect and incomplete even when caught | `ADD` | Installed component access isolation probes | `guarded-access-admission` |
| `input-replay-proof` | `input-replay` | `TEST` | Real working copy and Observations replay ledger | No cross-process receipt replay | Compare every consumed route and value to independent traces. Inject A to B to A, missing to present, identical-byte retargeting, changed directory kind, refused possible targets and multiple replay failures with stable controls. Check phase disposition again at transfer | Observe Real working copy and Observations replay ledger. Reject final file digest. | Restored negative probe yields ok. Match first miss and observed change to replay and incompleteness | `ADD` | Observations external receipt cases | `input-replay-admission` |
| `receipt-capacity-proof` | `receipt-capacity` | `RUNTIME` | Independent encoded-size and live-retention observation in child and Dart | No phase reservations for receipts | Trace repeat, different encoding, mode, shape and miss behavior, exact fit, first excess and refused access through cleanup. Require required positives still fit and prior evidence survives | Observe Independent encoded-size and live-retention observation in child and Dart. Reject bounded pipe length. | Child accumulates excess then limits serialized bytes. Peak retained bytes before encoding expose it | `NONE` | None | None |
| `config-cells-proof` | `config-cells` | `TEST` | Admission versus independent file lists on prepared sources | No TypeScript admission in Archway | Compare cells and modes to enumerated routes and compiler lists with removed documents, inherited paths, named and wildcard types, references and a missing config. Include different targets for one spelling and unrelated diagnostics | Observe Admission versus independent file lists on prepared sources. Reject agreement with stock index. | A reference collapses two configurations. Compare cell keys even when the same file is indexed once | `ADD` | TypeScript project admission cases | `config-cells-admission` |
| `qualification-authority-proof` | `qualification-authority` | `MANUAL_INSPECTION` | ADR chain, catalog and actual owners | ADR-0014 retains the original performance terms | Check order, dates, unchanged body, reciprocal headers, status, state and owners and compare every clause to I-001 | Compare exception scope to D-006 and D-013. Reject valid links alone | A general startup waiver covers installed commands. Clause comparison exposes the widened scope | `NONE` | None | None |
| `compiler-mode-proof` | `compiler-mode` | `RUNTIME` | Independent release executables and actual resolution traces | E-053 and E-054 show removed Node10 and Bundler substitution | Verify version and selected resolver per R-019, including explicit Node10. Check installed operation without release compilers | Inspect real traces and release dependencies. Reject configuration flags alone | Identical files resolve through Bundler. Any substituted mode fails qualification | `NONE` | None | None |
| `compiler-envelope-proof` | `compiler-envelope` | `RUNTIME` | Release-only independent compiler file lists, traces and emitted output compared to full evidence | No independently qualified TS tuple | Compare file lists, cells, effective modes, spans, kinds, emitted requests and targets for every R-019 pair on prepared files, .js mapping, inherited aliases, named types and reference cycles, missing config, removed documents and two configs resolving one spelling differently. Compare exact endpoints and expected gaps for unknown options, unsupported pairs and syntax. Complete on joined and installed candidate | Observe Release-only independent compiler file lists, traces and emitted output compared to full evidence. Reject using the pinned library as its own oracle. | New option silently changes a target. Native resolution difference or missing narrow gap rejects qualification | `NONE` | None | None |
| `site-inventory-proof` | `site-inventory` | `TEST` | Original sources to detached sites and joined facts | No grammar profile for TS or TSX | Compare both directions for side effects, static, import-equals, re-exports, dynamic, require, type expressions and leading path/type references. Include Unicode, CRLF, transparent parentheses, callee conflicts, comment decoys, malformed syntax, duplicate positives and nested types | Observe Original sources to detached sites and joined facts. Reject matching site totals. | A destructured or hoisted binding creates a false require edge. Check exact callee, operand and exclusion across imports, parameters, catch, block and later declarations | `ADD` | TypeScript source inventory cases | `site-inventory-admission` |
| `inline-erasure-proof` | `inline-erasure` | `TEST` | Cell kind and Plan ban compared with independent 7.1.2 emit at qualification | No per-config projection of the four forms | Check both opposite filters and omission in each configuration for all four forms, exact requests, no gap on positives and uncertainty control. Repeat through installed check | Observe Cell kind and Plan ban compared with independent 7.1.2 emit at qualification. Reject only checking TS syntax markers. | A shared flag erases both inline loads. Runtime denial must fire precisely in preserved cells, inverse must stay silent | `ADD` | TypeScript kind projection cases | `inline-erasure-admission` |
| `bounded-profile-proof` | `bounded-profile` | `RUNTIME` | Temporary parse, semantic operation, lookup and allocation trace distinct from indexer | No bounded profile | Compare exact keys by effective config, importer, mode, lookup kind and specifier. Include repeated misses, nested types, shadowing, wrappers, literals and substitution-free templates. Verify ABI, release trees after file and parsers on every exit. Forbid expression evaluation, aliases of calls and variable tracing | Observe Temporary parse, semantic operation, lookup and allocation trace distinct from indexer. Reject equal final edges. | One extra lookup per config on a bypass or failed key leaves graph intact. Actual per-key trace and live resource counts reveal it | `NONE` | None | None |
| `unused-declarations-proof` | `unused-declarations` | `TEST` | Admission to declaration findings on prepared roots | No package.json declaration supplier | Hand-enumerate section records, missing roles and demanded physical entry paths without uses. Check declaration ban and allowed counterpart independently of use facts | Observe Admission to declaration findings on prepared roots. Reject successful import scan. | Optional wins globally and hides forbidden dev record. Compare both distinct section pointers | `ADD` | TypeScript declaration evidence cases | `unused-declarations-admission` |
| `selected-instance-proof` | `selected-instance` | `TEST` | Selected route to local or named evidence and demanded entries | No TS installation selection proof | Compare actual physical route, lock records, dependency key and entry with independently staged instances. Change link, shadow builtin, peer, manifest and missing lock one at a time. Require gaps on conflict or insufficient proof, including alternate layouts | Observe Selected route to local or named evidence and demanded entries. Reject matching package name. | Two peers share a version. Swapping peer reference must change proved endpoint or leave a gap | `ADD` | TypeScript selected-instance cases | `selected-instance-admission` |
| `provider-separation-proof` | `provider-separation` | `TEST` | Physical selection and actual judgments with separate declaration controls | No independent runtime selection for a provider | Confirm provider by compiler trace and runtime request by independent emission. Compare manifest, lock, entry and both bans, then remove each proof. Include resulting map in export verification | Observe Physical selection and actual judgments with separate declaration controls. Reject a typed resolution alone. | All evidence points to .d.ts. Require JS entry and exact policy key under both layouts | `ADD` | TypeScript runtime versus provider cases | `provider-separation-admission` |
| `package-work-proof` | `package-work` | `RUNTIME` | Independent package access and record lookup trace separated from indexer and lock parsing | No bounded TS package proof route | Hold selections fixed across hoisted, linked, scoped, aliased, peer, unsupported and unused cases. Compare exact lookups then perturb selected link or peer and require changed evidence or gap | Observe Independent package access and record lookup trace separated from indexer and lock parsing. Reject unchanged labels or wall time. | A full installation walk still returns the same package. Unrelated probes or a second lock read expose it | `NONE` | None | None |
| `session-order-proof` | `session-order` | `RUNTIME` | Real Runtime processes and independent OS timeline through late callbacks | No TS admission to profile lifecycle | Observe launches, workspace, pipe closure, memory and index handoff through zero work, failures, stalled pipes, cancellation on both sides of returns and reentry. Reject late output, unconfirmed kill blocks relaunch. Binding opening failure is scoped to binding, other failures to project, continue eligible work | Observe Real Runtime processes and independent OS timeline through late callbacks. Reject final process count. | Profile overlaps closing index pipes briefly. Start, exit, closure and table timestamps must be ordered | `ADD` | Inspection external session lifecycle probes | `session-order-admission` |
| `phase-capacity-proof` | `phase-capacity` | `RUNTIME` | Independent peak, deadline, child and scratch traces | No coordinated TS phase ceilings | Measure each phase including oversized valid suffix, zero exit and cancellation. Confirm mandatory successes fit, no child overlap, no retained private index or resumed work | Observe Independent peak, deadline, child and scratch traces. Reject successful process exit. | Index is decoded fully before rejection. Peak allocation or surviving table exposes displaced work | `NONE` | None | None |
| `batch-visibility-proof` | `batch-visibility` | `TEST` | Recorder visibility, coverage and resulting Inspection report | No project-wide validation before TS transfer | Observe before, during and after each failure including last record, lost receipts, late callback, corrupt envelope and each cancellation point. Distinguish failed, partial, unattempted and complete empty work and tool failures versus gaps | Observe Recorder visibility, coverage and resulting Inspection report. Reject final incomplete status. | Corrupt tail still commits first cell. Exact transfer history must be empty | `ADD` | Inspection project batch cases | `batch-visibility-admission` |
| `late-revalidation-proof` | `late-revalidation` | `RUNTIME` | Mixed inspection report, original physical probes and raw status | No TS attempted-route retention through Assessment | Contrast early versus late drift, multiple failed probes and stable control. Compare complete route sequence, declaration and violation identities and coverage through cleanup | Observe Mixed inspection report, original physical probes and raw status. Reject one generic error. | First failed link suppresses later discarded attempt. Require all probes and all reportable failures. | `NONE` | None | None |
| `release-trust-proof` | `release-trust` | `BUILD_OR_COMPILE` | Release inputs, independent CLI manifest and rebuilt component bytes | No immutable TypeScript release tuple | Compare packaged modules, ABI, graph, notices and hashes to trusted inputs independently of downloaded claims. Inspect CLI expectations without archive. Reconcile eligibility with installed qualification before release | Observe Release inputs, independent CLI manifest and rebuilt component bytes. Reject archive verifies its own manifest. | Modified entry and matching forged archive metadata must fail against CLI digest | `NONE` | None | None |
| `store-publication-proof` | `store-publication` | `RUNTIME` | Setup store, network and concurrent reader traces | No verified component store | Observe every visible entry and access throughout races, injected faults and unchanged retry, including old release bytes and zero offline network | Observe Setup store, network and concurrent reader traces. Reject valid final digest. | Reader briefly sees partial tree. Concurrent visibility must be absent or complete | `ADD` | Setup publication integration cases | `store-publication-admission` |
| `prerequisite-failure-proof` | `prerequisite-failure` | `RUNTIME` | Real binding preflight with independent network and filesystem monitoring | No scoped TS preflight | Compare missing, corrupt, mismatched and recovered inputs and preserved Dart facts with same prepared project. Require no writes and no acquisition of untrusted code | Observe Real binding preflight with independent network and filesystem monitoring. Reject a nonzero exit. | Automatic repair before failing still returns incomplete. Store access history exposes it | `NONE` | None | None |
| `successor-proof` | `successor` | `MANUAL_INSPECTION` | ADR catalog, headers, decisions and actual owners | ADR-0013 requires two generations | Compare predecessor bytes outside lifecycle fields, decision clauses and owners with ADR-0014 before cutover | Check inheritance and chronology, reject link validity alone | A new version clause drops guarded reads. Clause comparison must expose the loss | `NONE` | None | None |
| `sole-readers-proof` | `sole-readers` | `STRUCTURED_DATA_CHECK` | Independent policy and wire samples through current schemas and semantic readers | Legacy schemas and results accepted | Vary only version on valid control shapes, compare policy, result and export acceptance separately. Exercise migrated semantics and synthetic generator variations against every output | Check actual consumers including entrypoint oracles, reject matching manifest alone | A tolerant export reader accepts v6 on an otherwise valid error. That specific sample must fail | `UPDATE_EXISTING` | test/contracts/public_contract_test.dart, policy_structure_schema_test.dart and generation_test.dart under test/contracts/ | None |
| `retirement-proof` | `retirement` | `MANUAL_INSPECTION` | Source, schemas, fixtures, tests, generated inventory and installed package | Dual generator and opt-in branches survive | Trace all selectors, installation inputs and consumer references through retirement. Compare transferred case semantics before deleting compatibility coverage under I-003 | Inspect actual assets and exercised replacement cases, reject a version-string count | Unused old schema ships beside the valid one. Package inventory reveals the extra reader input | `REDUCE_OR_REMOVE` | I-003 retires legacy acceptance in contracts/json fixtures and test/contracts suites, retaining behavioral guarantees in sole-readers and CLI cases | None |
| `policy-admission-proof` | `policy-admission` | `TEST` | CLI policy admission and observed inspection opens | Version 4 succeeds and default 5 fails | Vary each invalid input separately beside valid 5, including misleading text, nested version, noninteger, duplicate keys and unavailable TS. Require invalid_policy/2 and zero inspection opens | Observe diagnostics and opens, reject schema validation alone | Duplicate versions reach work despite eventual failure. Any open or wrong status fails | `UPDATE_EXISTING` | test/cli_test.dart and policy admission cases | None |
| `dart-starter-proof` | `dart-starter` | `TEST` | Default Bootstrap files, streams and Dart-only self-check | Default and root still use 4 | Compare expected bytes, dry-run and conflict inventories, validate actual starter and check repository policy without Node | Observe output, admission and residuals, reject template constants | A correct renderer writes an obsolete starter. Reload fails at the version field | `UPDATE_EXISTING` | test/bootstrap_test.dart and test/self_check_test.dart | None |
| `adapter-admission-proof` | `adapter-admission` | `RUNTIME` | Installed policy commands and launch trace | TS unavailable publicly | Compare valid single and mixed configurations and independently vary every project field. Require v7 invalid_policy before any inspection for invalid cases | Observe real admission and launches, reject descriptor approval alone | Two tsconfig keys collapse to one. Duplicate must fail before open | `NONE` | None | None |
| `policy-selection-proof` | `policy-selection` | `TEST` | Raw CLI streams against independent v7 expectations | Public readers reject v5 and only emit v6 | Exercise every command on success and failure at each applicable stage including early and late usage, root, unreadable policy, cancellation, ordinary export and skill. Compare identity, sorted project versions even on failure, compact/full, priority, diagnostics, streams, statuses, precedence, exit and help/version text | Compare raw bytes to independent controls and current schemas. Reject tolerant decoder output | Valid 5 plus unknown adapter falls back to v6. Check raw v7 rejection before open | `EXTEND_COVERAGE` | test/cli_test.dart | `policy-selection-admission` |
| `starter-and-setup-proof` | `starter-and-setup` | `TEST` | Installed invocation streams and actual starter and store bytes | No TS template or setup grammar | Compare every route to independent bytes, versions, diagnostics, exit, planned paths, residue and rollback under conflicts, missing archive and invalid options | Observe Installed invocation streams and actual starter and store bytes. Reject help text. | Dry run or conflicting init writes a starter. Before/after inventory reveals mutation | `EXTEND_COVERAGE` | test/bootstrap_test.dart and CLI opt-in cases | `starter-and-setup-admission` |
| `policy-only-proof` | `policy-only` | `RUNTIME` | Installed policy commands, OS launch trace and streams | No v7 path priority projection | Compare to independently merged decisions from both kinds including reason-pinned and unpinned examples, opposite pending and unknown extensions. Check ordinary HTML and Mermaid and unused grants | Observe Installed policy commands, OS launch trace and streams. Reject green validate. | A speculative preflight is caught and suppressed. Any child start fails the zero-launch trace | `NONE` | None | None |
| `architectural-fidelity-proof` | `architectural-fidelity` | `RUNTIME` | Pinned S-022 layouts, revisions and policies against raw reports and independent source truth | Current public CLI cannot inspect those TS projects | Diff every site, target, kind, span, rule, pointer, witness and completeness. Explain differences from actual sources. Exercise allowed and denied direct and transitive bypasses, cycles, entries, private, module, subsystem, scope, use and unused declaration controls, mixed kinds and all filter values | Observe Pinned S-022 layouts, revisions and policies against raw reports and independent source truth. Reject matching counts or legacy parity. | A lost cycle edge is offset by a false denial. Per-edge identity and independent path must match | `NONE` | None | None |
| `upgrade-recovery-proof` | `upgrade-recovery` | `RUNTIME` | Real installed binaries, policy bytes, prior store and resulting streams | No single-generation upgrade | Trace ADR succession, consumer readiness, atomic switch and later activation. Exercise help, README, AGENTS and installed skill on clean and upgraded installs. Monitor every policy write, require only manual edits, validate before checking without Node and compare independent Dart findings and v7 results. Restore bytes, consumers, release and applicable digest and compare original rerun | Observe Real installed binaries, policy bytes, prior store and resulting streams. Reject matching prose. | Upgrade prunes prior digest. Reverting with network disabled must recover the original result | `NONE` | None | None |
| `actual-transport-proof` | `actual-transport` | `TEST` | CLI export raw bytes, exit and destination | Ordinary export lacks actual mode and negative/1 | Exercise v5 with all outcomes, missing root, malformed grammar, cancellation, stdout, file conflicts and output faults. Count inspections, validate stderr against v7 and check residuals | Observe CLI export raw bytes, exit and destination. Reject rendering success only. | Malformed actual export emits v6. Raw pre-policy envelope must be v7 | `EXTEND_COVERAGE` | test/catalogue_export_test.dart | `actual-transport-admission` |
| `observed-map-proof` | `observed-map` | `RUNTIME` | Fresh Linux Explorer build and executed ordinary and actual HTML tests plus Mermaid output | Explorer pretest exports only ordinary HTML | Compare rendered nodes, links, witnesses, paths, declarations and gaps to same inspection and independently known sources for every result class. Trace job filters, same-revision bundle consumption and exercised tests | Observe Fresh Linux Explorer build and executed ordinary and actual HTML tests plus Mermaid output. Reject existing generated bundle or skipped job. | Unused grant appears as edge while incomplete site vanishes. Rendered inventories expose both | `EXTEND_COVERAGE` | tool/explorer rendering tests and Mermaid export cases | `observed-map-admission` |
| `self-ownership-proof` | `self-ownership` | `RUNTIME` | Installed self-check, release inventory and actual import direction | Root selects only Dart under bin and lib | Enumerate sources independently. Compare exact ownership and observed edges on qualified hosts, inject reverse dependency in disposable copy. Trace private and public suppliers through same shared boundary. Check Dart source diff and isolated Dart inventory on each host | Observe Installed self-check, release inventory and actual import direction. Reject valid root policy alone. | Hidden TS directory keeps self-check green. Inventory difference or admitted real reverse import fails | `EXTEND_COVERAGE` | test/self_check_test.dart | `self-ownership-admission` |
| `host-qualification-proof` | `host-qualification` | `RUNTIME` | Actual package workflow and candidate installation logs compared with release manifest | No installed mixed matrix | Verify exact revision, system and module traces under hostile and ordinary controls, outcomes, skips, published tuples and documented host support. Compare both workflow triggers to changed inputs | Observe Actual package workflow and candidate installation logs compared with release manifest. Reject source tests or skipped installed steps. | A host with no run enters manifest. Independent tuple-to-execution comparison exposes it | `ADD` | Package workflow installed qualification cases | `host-qualification-admission` |
| `dart-parity-proof` | `dart-parity` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose dart output drift | Only D-003 and D-010 changes including version-derived identity differ | Compare raw streams, exits, status, ordering, compact and full results against independent prepared inputs and policy. Reject aggregate throughput | Correct exit hides a lost finding. Compare findings by identity | `NONE` | None | None |
| `dart-operations-proof` | `dart-operations` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose dart work inflation | Preserve native work counts, synchronous paths and bounds | Trace counts, live work, synchronous paths and original routes from invocation through cleanup and replay outside timing against baseline and independent workload inventory. Include misses, repeats and cancellation. Reject aggregate throughput | Faster execution masks a repeated read. Compare operation counts by route | `NONE` | None | None |
| `dart-startup-median-proof` | `dart-startup-median` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose slower startup median | No reproducible startup median slowdown in any cell beyond directly isolated R-018 | Time launch to source enumeration or earlier termination. Independently time entry to main and isolate compilation with matched graph-removal controls. Compare residual startup median alongside complete unmodified runs. E-055–E-057 and diagnostic variants alone cannot qualify | Unrelated graph growth consumes the allowance. Reject enlarged or unattributed cost and any reproducible residual slowdown | `NONE` | None | None |
| `dart-startup-p95-proof` | `dart-startup-p95` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose slower startup p95 | No reproducible startup p95 slowdown in any cell beyond directly isolated R-018 | Time launch to source enumeration or earlier termination. Independently time entry to main and isolate compilation with matched graph-removal controls. Compare residual startup p95 alongside complete unmodified runs. E-055–E-057 and diagnostic variants alone cannot qualify | Unrelated graph growth consumes the allowance. Reject enlarged or unattributed cost and any reproducible residual slowdown | `NONE` | None | None |
| `dart-acquisition-median-proof` | `dart-acquisition-median` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose slower acquisition median | No reproducible acquisition median slowdown in any cell | Trace actual source acquisition through drainage before retirement. Separate skipped phases from measured work. No allowance. Reject aggregate throughput | Pooling hides a slower acquisition median. Reject a reproducible regression even in one cell | `NONE` | None | None |
| `dart-acquisition-p95-proof` | `dart-acquisition-p95` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose slower acquisition p95 | No reproducible acquisition p95 slowdown in any cell | Trace actual source acquisition through drainage before retirement. Separate skipped phases from measured work. No allowance. Reject aggregate throughput | Pooling hides a slower acquisition p95. Reject a reproducible regression even in one cell | `NONE` | None | None |
| `dart-command-median-proof` | `dart-command-median` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose slower end-to-end check median | No reproducible end-to-end check median slowdown in any cell beyond directly isolated R-018 | Independently time launch through exit and stream closure and capture peak memory on actual source and installed commands including AOT. Isolate A-020 per invocation alongside raw median. Reject kernel proxies | A fixed discount hides slower execution. Reject any reproducible residual slowdown or allowance on installed or AOT runs | `NONE` | None | None |
| `dart-command-p95-proof` | `dart-command-p95` | `RUNTIME` | Paired Dart command observations under Work Budget | Baseline alone cannot expose slower end-to-end check p95 | No reproducible end-to-end check p95 slowdown in any cell beyond directly isolated R-018 | Independently time launch through exit and stream closure and capture peak memory on actual source and installed commands including AOT. Isolate A-020 per invocation alongside raw p95. Reject kernel proxies | A fixed discount hides slower execution. Reject any reproducible residual slowdown or allowance on installed or AOT runs | `NONE` | None | None |
| `private-portability-proof` | `private-portability` | `TEMPORARY_REPRODUCER` | Independent private live acquisition and release asset inventory | No second stock language exercises this common route | Observe real launches through all stages and original bytes, then compare guarded failures and restoration. Include shared changes, controls and tooling. Separate offline and failed runs and inspect release leaks | Observe Independent private live acquisition and release asset inventory. Reject offline success or partial run. | Prebaked index appears complete. Missing live acquisition or lost gap control disqualifies the run | `NONE` | None | None |
| `donor-confinement-proof` | `donor-confinement` | `MANUAL_INSPECTION` | Base, pinned donor, working sources, dependencies, manifests and shipped assets | Original base lacks the permitted adaptations | Follow renamed, rewritten and generated logic through runtime dependencies, compare every adapted fragment to D-002 line ranges and every other behavior to current owners | Observe Base, pinned donor, working sources, dependencies, manifests and shipped assets. Reject path list or claims of new authorship. | A renamed donor resolver enters release tools. Semantic and dependency comparison exposes extra behavior | `NONE` | None | None |
| `necessary-cost-proof` | `necessary-cost` | `MANUAL_INSPECTION` | Full source and dependency delta, release and private work against D-012 | Prototype excludes bundled cases and installation | Independently recount moved, reused, blank, comment, production, fixture, test, support and tool lines once. Separate generated, vendored and unchanged material. Reconcile attempts, compare every target, explain excess and test whether removing each addition preserves safety and behavior | Observe Full source and dependency delta, release and private work against D-012. Reject small net diff or design citation alone. | A duplicate resolver or hidden helper in test setup lowers headline cost. Necessity challenge and gross reconciliation expose it | `NONE` | None | None |

## Permanent Artifact Admissions

### `contract-readers-admission`: Schema generation drift

Covers: `contract-readers`
Impact: `EXTEND_COVERAGE`
Failure family: Schema generation drift
Failure mode or stable invariant: v5/v7 and export diagnostics track schema owners across all projections
Verification owner: contracts/json schemas, semantic oracles, fixture index and generated projections
Current verification gap: Original generator lacks v5/v7
Failing witness: Vary v5/v7 schema inputs on the original generator. Its outputs omit the new values.
Durable and refactor-stable value: Use small independent samples to catch independent downstream drift that byte generation misses
Artifact target: test/contracts/generation_test.dart and versioned conformance fixtures

### `config-admission-admission`: Foreign config or widened Dart names

Covers: `config-admission`
Impact: `ADD`
Failure family: Foreign config or widened Dart names
Failure mode or stable invariant: Only the declared field supplies normalized PlanProject.configFile, required when declared. Require a lowercase token starting with a letter and continuing only with lowercase letters, digits or underscore
Verification owner: Policy Loading to bound projects and named selectors
Current verification gap: No config field and narrower ceiling
Failing witness: Formats with different alphabets and optional configField → Bind projects through policy admission. Baseline lacks this result.
Durable and refactor-stable value: Small format contrasts protect policy isolation not detected by schema checks
Artifact target: Policy admission format cases

### `context-assignment-admission`: Wrong plural assignment

Covers: `context-assignment`
Impact: `EXTEND_COVERAGE`
Failure family: Wrong plural assignment
Failure mode or stable invariant: Sorted plurality only within one explicitly opted-in project, otherwise ambiguous
Verification owner: Assessment assignment and wire result
Current verification gap: All resolved plurality becomes ambiguous
Failing witness: Repeated file candidates in one or several projects → Assign and project the resulting file. Baseline lacks this result.
Durable and refactor-stable value: A small permutation separates false assignment from wire-only failures
Artifact target: test/inspection/assignment_test.dart

### `direct-kind-admission`: Wrong kind participates in permission or pending demand

Covers: `direct-kind`
Impact: `ADD`
Failure family: Wrong kind participates in permission or pending demand
Failure mode or stable invariant: Absent filter admits both kinds, true only type, false only runtime. Opposite kind never requests entry
Verification owner: Plan and Assessment decisions with explicit actual facts
Current verification gap: Rules ignore the recorded kind
Failing witness: Known local and named uses, missing entry and type-incapable source → Apply direct rules and exceptions. Baseline lacks this result.
Durable and refactor-stable value: Small truth cases expose a hidden demand before any CLI projection
Artifact target: Plan direct-rule and Assessment boundary cases

### `possible-kinds-admission`: Hypothetical decision invents certainty

Covers: `possible-kinds`
Impact: `EXTEND_COVERAGE`
Failure family: Hypothetical decision invents certainty
Failure mode or stable invariant: Different verdicts give undetermined/use_kind_unknown and null pointer. Equal verdicts keep only common reasons and pointers
Verification owner: Plan query results and Policy Loading example evaluation
Current verification gap: Only one possible use projection exists
Failing witness: Planned and named inputs, missing files and entry evidence, equal or conflicting kind decisions → Evaluate v5 queries and examples. Baseline lacks this result.
Durable and refactor-stable value: One small paired input per decision distinction protects example interpretation beyond the actual-use predicate
Artifact target: test/plan/policy_examples_test.dart and Plan permission cases

### `index-identity-admission`: Misbound document or coordinate

Covers: `index-identity`
Impact: `ADD`
Failure family: Misbound document or coordinate
Failure mode or stable invariant: Exact physical document and half-open literal span select unique definitions. Document-local symbols stay local
Verification owner: Dart SCIP input to detached candidates, facts and coverage
Current verification gap: No stock decoder or join
Failing witness: Real stock bytes, verified roots and independently positioned sites → Decode within phase limits and join normalized records. Baseline lacks this result.
Durable and refactor-stable value: Small actual index slices expose encoding corruption independently of TS
Artifact target: Shared SCIP reader and join cases

### `guarded-access-admission`: Untrusted effect before or outside mediation

Covers: `guarded-access`
Impact: `ADD`
Failure family: Untrusted effect before or outside mediation
Failure mode or stable invariant: Only absolute external system executable, verified modules and approved built-ins run under closed arguments and environment
Verification owner: Pinned graph audit and independent per-host module and system traces from startup through exit
Current verification gap: No supervised TypeScript process exists
Failing witness: Pinned graph, poisoned environment, scripts, linked routes and caught denied operations → Start each guarded phase on admitted inputs. Baseline lacks this result.
Durable and refactor-stable value: A small quarantined hostile input catches actual capability escape that detached tests cannot observe
Artifact target: Installed component access isolation probes

### `input-replay-admission`: Observed changes disappear before replay

Covers: `input-replay`
Impact: `ADD`
Failure family: Observed changes disappear before replay
Failure mode or stable invariant: First result persists per operation, original route and normalized result-affecting options. Observed difference or refusal stays sticky
Verification owner: Real working copy and Observations replay ledger
Current verification gap: No cross-process receipt replay
Failing witness: Original routes with repeated reads, links, type searches and misses → Compare receipt history across operations, phases and independent final replay. Baseline lacks this result.
Durable and refactor-stable value: Resolved temporary roots reveal lost negative evidence beyond existing Dart replay
Artifact target: Observations external receipt cases

### `config-cells-admission`: Index content defines membership

Covers: `config-cells`
Impact: `ADD`
Failure family: Index content defines membership
Failure mode or stable invariant: Canonical config plus effective options fingerprint and physical discovery intersection produce each eligible cell including empty files
Verification owner: Admission versus independent file lists on prepared sources
Current verification gap: No TypeScript admission in Archway
Failing witness: Explicit tsconfig, extends, references, overlapping files and multiple modes → Admit project independently of index. Baseline lacks this result.
Durable and refactor-stable value: Small overlapping project exposes missing coverage undetectable in single-config runs
Artifact target: TypeScript project admission cases

### `site-inventory-admission`: Wrong site, span or unproved target

Covers: `site-inventory`
Impact: `ADD`
Failure family: Wrong site, span or unproved target
Failure mode or stable invariant: One-based UTF-16 exclusive span including delimiters, literal meaning, relation, context, null branch and graph participation for each proved edge
Verification owner: Original sources to detached sites and joined facts
Current verification gap: No grammar profile for TS or TSX
Failing witness: Hand-located original operands in TS and TSX → Compare both inventories by extent, kind and explicit markers then join by cell. Baseline lacks this result.
Durable and refactor-stable value: Short source contrasts expose parser disagreement and shadowing independently of resolution
Artifact target: TypeScript source inventory cases

### `inline-erasure-admission`: Inline type syntax hides a runtime request

Covers: `inline-erasure`
Impact: `ADD`
Failure family: Inline type syntax hides a runtime request
Failure mode or stable invariant: Both whole forms are type-only. Nonempty all-inline forms are runtime when the empty clause is preserved and type-only when erased
Verification owner: Cell kind and Plan ban compared with independent 7.1.2 emit at qualification
Current verification gap: No per-config projection of the four forms
Failing witness: One side-effecting NodeNext ESM module, two configs toggling verbatimModuleSyntax → Project whole and inline type import and re-export into each cell. Baseline lacks this result.
Durable and refactor-stable value: One dual-config fixture catches wrong-cell reuse that syntax agreement hides
Artifact target: TypeScript kind projection cases

### `unused-declarations-admission`: Unused or overlapping declaration disappears

Covers: `unused-declarations`
Impact: `ADD`
Failure family: Unused or overlapping declaration disappears
Failure mode or stable invariant: Dependencies, dev, optional and peer sections retain original pointers, names, ranges and roles, workspace and demanded target evidence
Verification owner: Admission to declaration findings on prepared roots
Current verification gap: No package.json declaration supplier
Failing witness: Declared roots including unused workspace targets and demanded entries → Capture independent declarations during admission. Baseline lacks this result.
Durable and refactor-stable value: No-use fixture detects skipped policy checks beyond package selection
Artifact target: TypeScript declaration evidence cases

### `selected-instance-admission`: A label replaces the selected package

Covers: `selected-instance`
Impact: `ADD`
Failure family: A label replaces the selected package
Failure mode or stable invariant: Workspace and proven scope exits stay local. External npm identity requires real root, manifest name and version and consistent selection proof. Only proved builtins use node. Respect scoped names and alternate proven layouts
Verification owner: Selected route to local or named evidence and demanded entries
Current verification gap: No TS installation selection proof
Failing witness: Real npm lock v3 and pnpm lock v9 workspaces with aliases, links and peers → Resolve by importer and mode and prove selected physical root. Baseline lacks this result.
Durable and refactor-stable value: Selected link and peer contrasts catch physical misattribution invisible in syntax
Artifact target: TypeScript selected-instance cases

### `provider-separation-admission`: Type provider substitutes for runtime package

Covers: `provider-separation`
Impact: `ADD`
Failure family: Type provider substitutes for runtime package
Failure mode or stable invariant: Actual ban on npm:foo fires at import, npm:@types/foo use ban stays silent and independent declaration ban fires at manifest
Verification owner: Physical selection and actual judgments with separate declaration controls
Current verification gap: No independent runtime selection for a provider
Failing witness: Bare foo with simple JS main and separate @types/foo in both managers → Join provider resolution to the actual emitted request. Baseline lacks this result.
Durable and refactor-stable value: Dual bans distinguish provider substitution from generic identity errors
Artifact target: TypeScript runtime versus provider cases

### `session-order-admission`: Overlapping or unretired external work

Covers: `session-order`
Impact: `ADD`
Failure family: Overlapping or unretired external work
Failure mode or stable invariant: One corpus and recovery, immutable formats once, lazy opening and one preflight per used TS binding, ID-ordered admissions before serial acquisition
Verification owner: Real Runtime processes and independent OS timeline through late callbacks
Current verification gap: No TS admission to profile lifecycle
Failing witness: Mixed, empty and failed projects with cancellation and reentry → Drive private Inspection from discovery to retirement. Baseline lacks this result.
Durable and refactor-stable value: Real stalled children reveal overlap beyond existing single-process timeout checks
Artifact target: Inspection external session lifecycle probes

### `batch-visibility-admission`: Invalid prefix or lost committed cell

Covers: `batch-visibility`
Impact: `ADD`
Failure family: Invalid prefix or lost committed cell
Failure mode or stable invariant: Malformed, foreign, duplicate, failed, overflowing, drifting or receipt-deficient acquisition transfers nothing. Retain admissions, declarations with affected gaps and independent projects
Verification owner: Recorder visibility, coverage and resulting Inspection report
Current verification gap: No project-wide validation before TS transfer
Failing witness: Frozen mixed admissions with staged TS facts → Validate entire batch and transfer in admission and source order. Baseline lacks this result.
Durable and refactor-stable value: Suffix fault and cancellation cuts detect opposite visibility errors without a new recorder
Artifact target: Inspection project batch cases

### `store-publication-admission`: Partial or corrupt install becomes visible

Covers: `store-publication`
Impact: `ADD`
Failure family: Partial or corrupt install becomes visible
Failure mode or stable invariant: Verify before bounded extraction to private sibling outside project, verify contents then serialize and atomically rename on same filesystem to immutable digest path
Verification owner: Setup store, network and concurrent reader traces
Current verification gap: No verified component store
Failing witness: Clean, concurrent, corrupt and interrupted installations → Acquire by release HTTPS or local offline archive. Baseline lacks this result.
Durable and refactor-stable value: Small interrupted and competing publishers expose transient damage invisible at rest
Artifact target: Setup publication integration cases

### `policy-selection-admission`: Policy error changes response generation

Covers: `policy-selection`
Impact: `EXTEND_COVERAGE`
Failure family: Policy error changes response generation
Failure mode or stable invariant: All JSON uses v7 through early and late failures, regardless of policy availability
Verification owner: Raw CLI streams against independent v7 expectations
Current verification gap: Public readers reject v5 and only emit v6
Failing witness: An unreadable policy or malformed invocation returns v6 instead of v7.
Durable and refactor-stable value: Small error precedence set detects version resets hidden by happy paths
Artifact target: test/cli_test.dart

### `starter-and-setup-admission`: Opt-in breaks starter or setup output

Covers: `starter-and-setup`
Impact: `EXTEND_COVERAGE`
Failure family: Opt-in breaks starter or setup output
Failure mode or stable invariant: init --template typescript yields v5/v7 app at ./ with tsconfig.json. Default stays Dart v5/v7. setup typescript [--offline FILE] uses v7 after valid admission with empty projects and ok or error JSON
Verification owner: Installed invocation streams and actual starter and store bytes
Current verification gap: No TS template or setup grammar
Failing witness: Fresh tree, conflict, dry run and invalid invocation → Select explicit TypeScript init or setup typescript with optional offline FILE. Baseline lacks this result.
Durable and refactor-stable value: Paired command controls protect opt-in admission and writes beyond store testing
Artifact target: test/bootstrap_test.dart and CLI opt-in cases

### `actual-transport-admission`: Actual output follows wrong diagnostic or write route

Covers: `actual-transport`
Impact: `EXTEND_COVERAGE`
Failure family: Actual output follows wrong diagnostic or write route
Failure mode or stable invariant: Only v7 diagnostics from earliest usage and root failures through cancellation and write errors
Verification owner: CLI export raw bytes, exit and destination
Current verification gap: Ordinary export lacks actual mode and negative/1
Failing witness: Good and bad invocations, valid v5 or malformed or missing policy → Admit export --actual --format html or export --actual --format mermaid and render one full check. Baseline lacks this result.
Durable and refactor-stable value: Check exits and documents coexist on negative and incomplete outcomes unique to actual export
Artifact target: test/catalogue_export_test.dart

### `observed-map-admission`: Permission graph masquerades as actual use

Covers: `observed-map`
Impact: `EXTEND_COVERAGE`
Failure family: Permission graph masquerades as actual use
Failure mode or stable invariant: Show actual local and named edges, project, context, kind, spans, witnesses, distinct declarations, rule, reason, locations, gaps and status
Verification owner: Fresh Linux Explorer build and executed ordinary and actual HTML tests plus Mermaid output
Current verification gap: Explorer pretest exports only ordinary HTML
Failing witness: Observed mixed results with unused grants, unsafe labels and links, gaps and declarations → Render both formats from one full inspection per invocation. Baseline lacks this result.
Durable and refactor-stable value: One mixed rendered fixture exposes stale assets and data lost between CLI and browser
Artifact target: tool/explorer rendering tests and Mermaid export cases

### `self-ownership-admission`: Repository hides its own source or grants reverse dependencies

Covers: `self-ownership`
Impact: `EXTEND_COVERAGE`
Failure family: Repository hides its own source or grants reverse dependencies
Failure mode or stable invariant: Every authored supported source and observed edge belongs to expected narrow owner. Reverse import rejected. Dart supplier unchanged
Verification owner: Installed self-check, release inventory and actual import direction
Current verification gap: Root selects only Dart under bin and lib
Failing witness: Candidate release source and migrated root → Inspect installed mixed repository and isolated Dart. Baseline lacks this result.
Durable and refactor-stable value: Existing synthetic Dart structure cannot detect omitted authored TS or reverse imports
Artifact target: test/self_check_test.dart

### `host-qualification-admission`: Unverified host is advertised

Covers: `host-qualification`
Impact: `ADD`
Failure family: Unverified host is advertised
Failure mode or stable invariant: Each qualified tuple has a complete positive mixed control and guarded access trace. Missing evidence excludes tuple with documented unsupported status
Verification owner: Actual package workflow and candidate installation logs compared with release manifest
Current verification gap: No installed mixed matrix
Failing witness: Candidate installed on macOS, Linux and Windows → Run installed matrix before and after prepared setup. Baseline lacks this result.
Durable and refactor-stable value: Only installed platform runs expose differences in permissions and system routes
Artifact target: Package workflow installed qualification cases

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Before owner checks and on changes to inputs | From repository root use a supported external SDK, explicit prepared PUB_CACHE with fixtureCollectionVersion and archive hash, canonical temporary roots and S-031 matching fixtures. Run `dart --suppress-analytics pub get --enforce-lockfile` and verify the lock diff. | Dependencies match. Record optional Git, Flutter, socket and trace coverage and skips. No inspection prepares inputs. |
| Owner closure | Each changed owner before integration and on impacted changes | Run direct Matrix cases including focused Dart owner suites. Use the same trigger before and after behavior changes, reproduce any missed red independently on the original and report deviation. Reuse still-valid prior evidence for unchanged guarantees from Units 1–6. Recheck changed inputs and retain independent runtime obligations through integration. Compare prepared Plan and Inspection expectations independently. | Each changed behavior fails for its original missing result then satisfies exact observable and negative control. Account for test additions under testing rules. |
| Generation | Schema, command or skill changes before consumers and on final inputs | `dart run tool/validation/generate_contracts.dart`, review inventory and design revision, then `dart run tool/validation/generate_contracts.dart --check` and `dart --suppress-analytics run bin/archway.dart skill sync --check`. Compare locks, protobuf, CLI and component projections to originating versions. | No stale outputs, manual mirrors, legacy support or unexplained generated deltas. |
| Local analysis | Changed Dart owners before expensive work on frozen inputs | `dart --suppress-analytics analyze`, `dcm analyze . --no-analytics`, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | All exit zero. Complete repository metrics report with no violations or weakened rules. |
| Inspection and CLI | After fast checks, before review of relevant owners and final integration | `dart test test/dart*_test.dart`, `dart test test/physical_paths_test.dart test/observations_test.dart test/input_mutations_test.dart`, `dart test test/parallel_inspection_test.dart test/parallel_replay_test.dart`, `dart test test/runtime_failure_test.dart test/policy_loading_cancellation_test.dart`, `dart test test/bootstrap_test.dart test/catalogue_export_test.dart test/cli_test.dart`. Interrupt discovery and replay separately on multicore and force worker exit before delivery in an isolated copy. | Zero suite failures. Local recovery remains incomplete where required. Preserve independent facts, failures, cancellation and stream precedence. |
| Source integration | Frozen changed inputs before review | `dart --suppress-analytics test`, `dart --suppress-analytics run contracts/run_tests.dart`, `dart run bin/archway.dart validate`, `dart run bin/archway.dart check`, `dart test test/self_check_test.dart` with documented prerequisites | Full suites and contracts pass, policy valid and prepared self-check complete and clean. |
| Explorer | Local after Explorer edits and Linux CI on reviewed candidate | In tool/explorer run `npm ci --ignore-scripts`, `npm run build`, `npm test` in order. | Successful build and executed tests on resulting bundle with no stale projection. |
| Canonical routes | On each affected owner or doc change and before handoff | `python3 tool/validation/verify_adr.py`, `python3 -B test/tool/test_verify_adr.py`. Follow changed links, current grants, command help, guidance, workflow filters, generated copies and catalog routes. Report document line deltas and justify growth. | All routes resolve to current owners and agree with implemented behavior, including retained ADR terms and unsupported hosts. |
| Installed integration | Reviewed revision before release qualification and acceptance | Require S-028 three-host package jobs, S-029 Linux Explorer and ADR checks on exact candidate. Use `dart run tool/installed_package_smoke.dart --install-git . --ref $candidate --expected-commit $candidate` or tag route in S-028, `dart run tool/installation_lifecycle.dart`, `dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"` and where prepared `dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"`. | Verify installed revision, lock, lifecycle and executed process probes. Record each host and skip, count completed Linux traces only. No skipped required case qualifies. Remote identity only on tag route. |
| Cost reconciliation | Every proposed addition and final aggregate before acceptance | Reconcile owner counts, whole-release totals and private exercise against the necessary-cost and private-portability evidence. Check all H triggers on the same candidate. | No duplicated or unassigned counts, unexplained excess, missing private completion or unresolved invalidation. |
| Finding disposition | Fixed-base final diff before acceptance and after repairs | Review against sources, standards and observable results after local checks. Report each check, command, scope, skips and blockers. Fix required findings and rerun affected checks, review and CI. Cite existing authority for deferred items or use docs/planning/FOLLOW_UPS.md under verification rules. | No unresolved required finding or failed or omitted required evidence. State new follow-ups or none. |
| Diff hygiene | Whole change before handoff | `git diff --check` | Exit 0 |
| Lifecycle closure | Active routes on placement and after acceptance and integration | Apply docs/planning/README.md and `python3 .agents/scripts/verify_artifacts.py --root .`. Move completed plan to history preserving filename, move design only upon its own closure and verify links. | Valid direct-child placement and lifecycle, no stale registry or premature closure. |
