---
schema: architecture-design/v5
date: 2026-12-29
commit: ab7ae06b661c5fc717547216f450f175613610b8
branch: feature/typescript-scip-tree-sitter
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Shared SCIP and Tree-sitter integration with TypeScript first

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | prior_design | `docs/planning/designs/2026-12-29-scip-language-integration.md` | Accepted design at `2b7ee7406da4c88ad9f48dfb0b0c95340c3e45b6` preserves all decisions outside the two qualification changes. |
| S-002 | repository | `architecture.yaml` | At `fd44ffe`. Self-inspection scope and grants |
| S-003 | repository | `docs/adr/ADR-0012-isolate-bounded-execution.md` | Inherited execution decision |
| S-004 | repository | `docs/adr/ADR-0011-share-bounded-acquisition.md` | Terms carried forward by ADR-0012 |
| S-005 | repository | `docs/adr/ADR-0002-recheck-original-inputs.md` | Replay |
| S-006 | repository | `docs/adr/ADR-0004-share-plan-decisions.md` | Permission authority |
| S-007 | repository | `docs/adr/ADR-0008-use-dart-io.md` | Filesystem boundary |
| S-008 | repository | `docs/adr/README.md` | Succession |
| S-009 | repository | `contracts/json/public-contract.md` | At `fd44ffe`. Pre-migration contract |
| S-010 | repository | `lib/src/cli/cli.dart` | At `fd44ffe`. Composition and export |
| S-011 | repository | `lib/src/cli/cli_output.dart` | At `fd44ffe`. Version projection |
| S-012 | repository | `lib/src/core/plan/project_format.dart` | At the D-002 base. Format vocabulary, also compare the same path at the revision in D-002 |
| S-013 | repository | `lib/src/core/assessment/assessment.dart` | At the D-002 base. Assignment, same revision comparison |
| S-014 | repository | `lib/src/core/plan/policy_definition.dart` | At the D-002 base. Project data, same revision comparison |
| S-015 | repository | `lib/src/policy_loading/policy_schema.dart` | At the D-002 base. Admission, same revision comparison |
| S-016 | repository | `lib/src/core/assessment/project_evidence.dart` | At `fd44ffe`. Coverage and detached publication |
| S-017 | repository | `lib/src/inspection/inspection.dart` | At `fd44ffe`. Revalidation interval |
| S-018 | repository | `lib/src/runtime/runtime_process.dart` | At `fd44ffe`. External work |
| S-019 | repository | `lib/src/core/plan/direct_dependency_rules.dart` | At the D-002 base. Rule dimensions |
| S-020 | repository | `contracts/README.md` | Schema ownership and generated inventory |
| S-021 | other | `/Users/blackpika/.codex/visualizations/2026/12/28/01a2bcad-9d6f-76e0-b1e9-da243bf1937e/archway-goals.ru.md` | External goal input, sections 1–6. Requirements below are self-contained. |
| S-022 | other | `/Users/blackpika/.codex/visualizations/2026/12/28/01a2bcad-9d6f-76e0-b1e9-da243bf1937e/stock-scip-v2/README.md` | Scoped experimental baseline and fixed comparison corpus |
| S-023 | other | `/Users/blackpika/.codex/visualizations/2026/12/28/01a2bcad-9d6f-76e0-b1e9-da243bf1937e/scip-prototype-core-only.diff` | Experimental core changes, no authority over reuse |
| S-024 | repository | `lib/src/core/plan/plan.dart` | At the D-002 base. Hypothetical direct decisions |
| S-025 | repository | `lib/src/policy_loading/policy_examples.dart` | At the D-002 base. Reason expectations |
| S-026 | repository | `lib/src/adapters/dart/directives.dart` | Existing Dart evidence |
| S-027 | repository | `contracts/json/export-diagnostics.schema.json` | At `fd44ffe`. Legacy export outcomes |
| S-028 | repository | `.github/workflows/dart-package.yml` | Installed host matrix |
| S-029 | repository | `.github/workflows/explorer.yml` | At `fd44ffe`. Explorer job |
| S-030 | repository | `tool/explorer/package.json` | Build and test entry points |
| S-031 | repository | `tool/ci/README.md` | At `fd44ffe`. Workflow responsibilities |
| S-032 | user | user request | Removal of compatibility and manual migration for the three existing users, source compilation allowance and legacy compiler choice |
| S-033 | repository | `docs/adr/ADR-0013-admit-guarded-typescript.md` | At `fd44ffe`. Predecessor compatibility terms |
| S-034 | repository | `tool/validation/generate_contracts.dart` | At `fd44ffe`. Dual projections to retire |
| S-035 | repository | `docs/adr/ADR-0014-replace-public-contracts.md` | Current authority for inherited runtime constraints and migration |
| S-036 | other | `/private/tmp/aw14.xIidWvHI/compiler2.log` | Compiler compatibility probe |
| S-037 | other | `/private/tmp/aw14.xIidWvHI/envelope/ES2020Node107.log` | Actual resolution mode after Node10 removal |
| S-038 | other | `/private/tmp/aw14.xIidWvHI/perf/launch.log` | Full source command timings in milliseconds |
| S-039 | other | `/private/tmp/aw14.xIidWvHI/perf/loadcost.log` | Pre-main, remaining and total microseconds with graph removal controls |
| S-040 | other | `/private/tmp/aw12-defer.zEvtJM5M/trace.log` | Deferred import comparison over the same intervals |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-001 |
| research | none |
| plan | none |
| user | S-032 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-033, S-034, S-035 |
| other | S-021, S-022, S-023, S-036, S-037, S-038, S-039, S-040 |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 1-15` | The root selects Dart under bin and lib and separates integration from orchestration and foundation. |
| E-002 | S-002 | `lines 103-110` | Dart consumes Execution, Inspection, Assessment, Plan, Observations, Runtime and IO. |
| E-003 | S-003 | `lines 21-30` | Execution is independent and the remaining ADR-0011 constraints survive. |
| E-004 | S-004 | `lines 47-60` | Shared owners cannot depend on adapters. Public languages and grammar engines are excluded under the predecessor allocation. |
| E-005 | S-004 | `lines 64-83` | Discovery and admission barriers precede acquisition. Opening and admission failures have different scopes. |
| E-006 | S-005 | `lines 21-33` | Replay follows original routes and continues after failure without guaranteeing a snapshot. |
| E-007 | S-006 | `lines 20-21` | Plan supplies the decision, reason and pointer. |
| E-008 | S-007 | `lines 21-33` | Dart IO targets ordinary working copies with separate checks and opens. |
| E-009 | S-008 | `lines 18-28` | A change of substance requires a successor and reciprocal status links. |
| E-010 | S-009 | `lines 29-46` | Public policy v4 requires Dart and results use v6 with distinct negative, incomplete and usage exits. |
| E-011 | S-009 | `lines 48-69` | Streams, project versions, failure precedence and policy-only named queries are observable. |
| E-012 | S-010 | `lines 26-31` | CLI defaults to one Dart binding. |
| E-013 | S-010 | `lines 156-173` | Both document renderers consume Plan. |
| E-014 | S-011 | `lines 220-231` | One response version is written into the envelope. |
| E-015 | S-012 | `lines 44-55` | Configurable starters exclude digits and hyphens. Period is absent from continuations. |
| E-016 | S-013 | `lines 61-78` | Every resolved multi-candidate assignment is ambiguous. |
| E-017 | S-014 | `lines 114-122` | Bound projects have no explicit configuration file. |
| E-018 | S-015 | `lines 535-548` | The project shape accepts id, adapter and package roots. |
| E-019 | S-016 | `lines 187-198` | Expected files and declaration demands arrive in the request. |
| E-020 | S-016 | `lines 452-479` | Facts carry context, source, span, relation, original specifier, type flag, target and branch. |
| E-021 | S-016 | `lines 702-761` | The recorder can stage one cell and transfer its facts and diagnostics once. |
| E-022 | S-016 | `lines 936-945` | Repetition groups use context and file together. |
| E-023 | S-017 | `lines 507-518` | Assessment rows are collected before independent replay. |
| E-024 | S-018 | `lines 153-179` | Process work takes one input with explicit limits and blocks launches after unconfirmed termination. |
| E-025 | S-019 | `lines 1-19` | Direct rules have selectors and exceptions with no type-only predicate. |
| E-026 | S-020 | `lines 3-15` | Schemas define shape and the generated manifest checks bytes. |
| E-027 | S-021 | `line 91` | The comparison summary records 52 pairs including the five projects and 1,917 imposed findings. |
| E-028 | S-022 | `line 22` | The experiment counted 601 runtime and 500 support lines, excluding the manifest, bundled cases, generated locks and third-party inputs. |
| E-029 | S-022 | `lines 24-26` | Of 1,898 sites, 1,887 used index targets and four required supplements. Seven remained unresolved. Input supervision and declaration coverage were limited. |
| E-030 | S-022 | `lines 44-52` | The corpus pins five repository revisions with scoped preparation. |
| E-031 | S-023 | `lines 1-39` | The experimental format delta widens the alphabet ceiling and adds a default-off switch. |
| E-032 | S-023 | `lines 42-72` | The experimental assignment delta gates same-project plurality and suppresses a singular context for multiple candidates. |
| E-033 | S-019 | `lines 130-148` | Named direct matching computes pending entry demand separately from known matches. |
| E-034 | S-024 | `lines 191-224` | Named permission combines direct matches, ordinary decisions and pending entry uncertainty. |
| E-035 | S-024 | `lines 520-526` | Planned paths give direct rules precedence over reachability and file permissions. |
| E-036 | S-025 | `lines 69-98` | Example expectations can pin a reason. Unknown priority prevents a reason match. |
| E-037 | S-026 | `line 438` | Dart part evidence carries false for typeOnly. |
| E-038 | S-026 | `line 489` | Dart directive operands carry false for typeOnly. |
| E-039 | S-010 | `lines 264-324` | The path query gates priority_unknown on v5 while the named query emits it directly. |
| E-040 | S-027 | `lines 47-60` | Export diagnostics omit negative, incomplete and exit 1. |
| E-041 | S-028 | `lines 35-41` | Package checks target Linux, macOS and Windows. |
| E-042 | S-028 | `lines 133-141` | Installed checks select the candidate Git revision. |
| E-043 | S-029 | `lines 26-40` | The Linux Explorer job installs dependencies and runs tests. |
| E-044 | S-030 | `lines 8-12` | The test preparation exports ordinary HTML. The build has a separate command. |
| E-045 | S-031 | `lines 3-7` | Separate workflows use input filters and run together on release tags. |
| E-046 | S-016 | `lines 628-642` | A named target carries its identity and dependency key separately from optional entry evidence. |
| E-047 | S-013 | `lines 2012-2028` | Assessment uses the supplied dependency key for direct rules and handles missing entry evidence separately. |
| E-048 | S-033 | `lines 31-41` | ADR-0013 inherits execution constraints and requires v4/v6 alongside v5/v7 with readers first. |
| E-049 | S-009 | `lines 76-87` | Extended readers are private and describe version selection by policy and command. |
| E-050 | S-034 | `lines 277-298` | The generator projects both schema pairs and writes both versions to Bootstrap and CLI. |
| E-051 | S-035 | `lines 35-44` | ADR-0014 replaces generation selection and migration while preserving inherited execution terms. |
| E-052 | S-004 | `lines 198-205` | Per-change and integrated comparisons separate output, work and performance and reject reproducible slowdowns. |
| E-053 | S-036 | `lines 1-9` | Compiler 7 rejects Node10 with TS5108 and accepts the three modern combinations. Compiler 5 accepts the legacy pair. |
| E-054 | S-037 | `lines 1-3` | The compiler 7 legacy trace uses Bundler. |
| E-055 | S-038 | `lines 1-12` | Six paired small checks from source show rounded median 5195 to 5477 ms and nearest-rank p95 5263 to 5552 ms. |
| E-056 | S-039 | `lines 1-35` | The current pre-main interval exceeds 4.93 s in every sample and falls below 4.72 s without the SCIP protobuf path. Both remaining intervals stay below 0.52 s. |
| E-057 | S-040 | `lines 1-16` | Deferred and current pre-main times both exceed 4.93 s against a baseline below 4.68 s. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Reduce the recurring cost of adding languages while enforcing architectural rules on real prepared projects. Ship TypeScript first alongside the unchanged Dart adapter, including mixed repositories. | S-001, S-021, E-001, E-012 | Internal subdivision and names |
| R-002 | user_decision | Write one reusable Dart integration for stock SCIP indexes and Tree-sitter sites. Limit language work to configuration, syntax, evidence interpretation and missing target information. | S-001, S-021, E-020 | Data structures, generated bindings and local helpers |
| R-003 | user_decision | Preserve direct and transitive checks with witnesses, cycles, public and private entry points, module, subsystem and scope boundaries, external use and declarations independently, including unused declarations. | S-001, S-021, E-007, E-019 | Internal representations |
| R-004 | user_decision | Cover aliases, re-exports, determinable dynamic imports, workspace links, distinct type and runtime uses and multiple configurations. Support current TypeScript including 7.1 for architecture-relevant semantics, primarily npm and pnpm including monorepos. | S-001, S-021, E-020 | Syntax traversal and lookup implementation |
| R-005 | user_decision | Preserve planned-file and dependency queries and permission maps. Show actual links, rule, reason, precise source location, path and gaps on the observed map. | S-001, S-021, E-011, E-013 | Layout, wording and visual styling |
| R-006 | user_decision | Prove endpoints and explain missing evidence. Never invent a target or return success when missing information can affect judgment. Preserve independent violations. | S-001, S-021, E-006, E-023 | Diagnostic wording |
| R-007 | user_decision | Install Archway once. Manage verified language components separately online and offline. Use stock scip-typescript and system Node.js for TypeScript with Tree-sitter WASM. Report compatible runtime versions and recovery. Dart needs no Node. | S-001, S-021, E-024 | Archive layout and progress text |
| R-008 | repository_rule | Inspect prepared inputs without installs, generators or project execution. Preserve original-route replay, bounded work and a single permission authority. | E-003, E-004, E-005, E-006, E-007, E-008 | Local scheduling within existing guarantees |
| R-009 | user_decision | Restrict old-branch reuse to the three generic changes delimited in D-002. Keep supported Archway source visible to its own checks. Check unsupported languages separately until admitted. | S-001, S-021, S-023, E-031, E-032, E-015, E-016, E-017, E-018 | Local adaptation of the permitted deltas |
| R-010 | user_decision | Measure handwritten cost with tests and tools against 2,500 shared, 1,500 TypeScript and 1,000 integration lines, 5,000 combined. Account separately for delivery in total cost. Require a successful private end-to-end measurement of a second language against 500–1,500 before acceptance. Investigate overruns without an automatic stop. | S-001, S-021 | Counter implementation |
| R-011 | user_decision | Justify every mechanism by a concrete missed violation, false result or safety risk, check available common evidence and identify recurring work. Omit anything unnecessary for control or safety. | S-001, S-021 | Review format |
| R-012 | exclusion | Exclude full per-language pipelines, custom indexers, compiler hosts, compiler protocols, virtual filesystems and runtime distribution. These repeat expensive upstream maintenance and filesystem semantics. | S-001, S-021 | Internal transport for detached evidence |
| R-013 | exclusion | Exclude exhaustive installation audits, package manager emulation, general compiler validation, unrelated language features, exact legacy diagnostics and unconditional legacy parity. None independently proves a rule. | S-001, S-021 | Choice of independent counterexamples |
| R-014 | exclusion | No simultaneous public rollout of other languages or requirement to understand every implementation language before delivery. No speculative registry or public plugin API. | S-001, S-021, E-004 | Private portability examples |
| R-015 | constraint | Compare five real projects and 52 pairs by facts and findings, including 1,917 imposed violations. Explain discrepancies from independent source evidence and exercise gaps outside the comparison. | S-001, S-021, S-022, E-027, E-029, E-030 | Harness structure |
| R-016 | user_decision | Support only policy v5 and JSON v7 across all commands. Retire old schemas and compatibility paths. Migrate the three existing users manually without automatic conversion or writes. Preserve unrelated CLI behavior and explicitly supersede the conflicting decision before exposure. | S-032, E-009, E-010, E-011, E-014, E-026, E-048, E-049, E-050 | Internal code organization and guidance wording |
| R-017 | user_decision | Treat the approved functionality as exhaustive. Implementers may choose local tactics only. Neither speculative risks nor spare line budget authorize extra behavior. | S-001 | Internal names and decomposition within each lock |
| R-018 | user_decision | Accept only the measured roughly 280 ms extra source compilation cost of the static SCIP/protobuf graph before main in `dart run` (E-055 reference environment, macOS ARM64 and Dart 3.14.2). Preserve full command comparisons and all other performance guarantees. | S-032, E-051, E-052, E-055, E-056, E-057 | Timing instrumentation and report format |
| R-019 | user_decision | Qualify legacy ES2020/Node10 with independent TypeScript 5.9.3. Keep native 7.1.2 for all other release comparisons. | S-032, E-053, E-054 | Compiler invocation and evidence layout |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | A candidate indexer may need incompatible privileges. | R-002, R-007, R-010, R-014 | absorbed | D-012, A-016 | Qualification can delay acceptance. Public support stays out of scope. |
| P-002 | New compiler options or installation layouts can change membership or targets. | R-004, R-006 | absorbed | D-006, D-008 | Conservative incompleteness and new qualification runs |
| P-003 | Retaining a native compiler or persistent service could save process overhead. | R-012, E-024 | rejected | D-004 | Separate starts and a compact intermediate table |
| P-004 | A future caller may need a public plugin API. | R-014, E-004 | deferred | D-001 | Another built-in requires explicit composition. |

## Decision Register

### D-001 — Static composition and reusable evidence
- Concerns: `form`, `owner`, `dependency`, `in_scope`, `out_of_scope`
- Lock: Extend the existing CLI binding set with one built-in TypeScript supplier. Keep Dart's supplier untouched. The new TypeScript adapter owns project semantics and consumes the same narrow shared exports as Dart plus a pure Dart SCIP module under adapters. The latter owns generated protobuf decoding, document and coordinate normalization, candidate selection, joining detached Tree-sitter sites, coverage accounting and construction of detached evidence. It may import Plan and Assessment evidence types and decoding libraries only. No shared owner imports a supplier, no supplier loads policy or runs judgment. CLI wires setup separately. Preserve Execution scheduling, Inspection coordination, Runtime processes and Observations physical checks. Write the TypeScript syntax and resolution profile in TypeScript and compile it at component build time. Share site and evidence semantics across grammars without imposing Node on future suppliers. Apply R-012 through R-014 throughout. Admit work only for an explicit lock or required assurance here. Reject any contract or implementation change that cannot pass A-015. This includes dependencies, setup, diagnostics, tests, fixtures, tooling and CI. Open details cannot authorize another feature, provider, command, mode, process, service, cache lifetime or source of truth. Use the owning failure rule for unsupported cases. No fallback pipeline or speculative framework.
- Open: File split, internal collections and build tooling inside these boundaries.
- Basis: R-001, R-002, R-008, R-012, R-013, R-014, R-017, E-001, E-002, E-003, E-004, E-012, E-020
- Depends on: none
- Contract targets: `classification`, `owner`, `dependency`, `scope`, `durable_impact`, `unit_family`
- Rationale: Stock indexes remove compiler integration work. The index alone cannot distinguish a missing import from a clean file. An independent syntax inventory and shared join address that gap without repeating the rule engine.

### D-002 — Closed reuse boundary at 961f7375ba896862e137c73a1a9a4b9cf469006e
- Concerns: `in_scope`, `out_of_scope`
- Lock: Permit only the following three behavioral deltas against the original base `c2ac2b294ab0203e25478076e946954c1fa26a23`, with line addresses in the donor revision. (1) S-012 lines 142–143 and 177 add the default-false `ProjectFormat.allowsMultipleContextsPerSource`. S-013 lines 62–80 and 185 admit sorted multiple candidates only within one opted-in project, retaining failed precedence and cross-project ambiguity. Emit all candidates and a null context_id unless exactly one is selected. (2) S-012 lines 44–55 extend only the configurable NativeNameAlphabet ceiling with hyphen and digits at start and period in continuation. Each format still selects its own sets. Scoped names already exist. (3) S-012 lines 139–143, 176 and 191–201 admit a nullable `configField` with lowercase token validation and reserved id, adapter and package_roots rejection. S-014 lines 120 and 126 carry `PlanProject.configFile`. S-015 lines 195–205, 546 and 559–566 allow only that format's key, require and normalize its repository file path and bind it. No whole files, merges or transitive prerequisites. Deny every other donor change, including all of lib/src/adapters/typescript and tool/typescript, Go, compiler bridge, VFS, observed_access, process and acquisition machinery, manifests, declarations, lockfiles, workspace and dependency resolution, UseCatalog, placement, other assessment or Plan changes, policy_admission, packaging, installer, fixtures, tests, documentation, schemas, generated outputs and versions. Author new behavior against current owners. Use the retired implementation only as an external comparison.
- Open: Adapt the three fragments to current interfaces. No additional donor scope.
- Basis: R-009, R-011, E-031, E-032, E-015, E-016, E-017, E-018, E-022
- Depends on: D-001
- Contract targets: `scope`, `acceptance`, `evidence`
- Rationale: The three gaps respectively lose configurations, reject valid names and leave configuration choice implicit. Existing execution, publication and observation owners already cover the general machinery.

### D-003 — Single-generation migration and TypeScript activation
- Concerns: `compatibility`, `migration_retirement`, `recognition`
- Lock: Preserve the ADR-0014 replacement of ADR-0013. Retain all non-version constraints except the I-001 changes, including Dart IO and D-005 guards. Prepare v5/v7 consumers before producers. Switch all existing commands, Dart starters, repository policy and consumers together and remove dual support before further public extensions. Require A-003 on the replacement and A-004 migration checks before release. Keep TypeScript private until the D-009 supplier and D-011 delivery are ready. Then enable the built-in binding, setup and explicit TypeScript init together, followed by actual export and mixed self-inspection. Policy Loading admits only a unique integer root version 5 in the bounded parse. Reject malformed or missing versions, unsupported versions including 4, duplicate keys, unknown fields and unavailable adapters before inspection. Never scan text. Admit Dart alone and, on activation, TypeScript alone or both. Require id, adapter `typescript`, nonempty package_roots and exactly one repository file `tsconfig` per TypeScript project. No tsconfig for Dart. Default init creates a v5 Dart policy. Explicit `init --template typescript` creates a v5 app at ./ with tsconfig.json. Preserve preflight and write semantics. CLI emits only v7 wherever JSON is emitted, including early usage and root errors, unreadable or invalid policies, cancellation, setup, skill commands and stderr diagnostics for ordinary and actual export. Keep help and version text, compact/full detail, sorted project versions including failures, status, exit and stream precedence. Preserve new vocabulary, candidate semantics, contexts, locations, coverage and component diagnostics. For each upgrade save the original policy and prior release, adapt consumers to v7, manually set the Dart policy version to 5 and validate before checking. On rollback restore the saved policy, previous release, consumers and retained component where applicable. Never rewrite user policies or add a migration command.
- Open: Schema factoring and error prose.
- Basis: R-001, R-004, R-016, E-003, E-004, E-009, E-010, E-011, E-014, E-018, E-026, E-040, E-048, E-049, E-050, E-051
- Depends on: D-002
- Contract targets: `compatibility`, `migration_retirement`, `recognition`, `durable_impact`
- Rationale: Three manual upgrades avoid permanent dual validation and output selection. Early errors have a known response shape even when policy parsing fails.

### D-004 — One bounded project at a time
- Concerns: `order`, `state_data`, `temporal`
- Lock: Capture immutable formats once. Policy-only work never opens a runtime. Inspection discovers one corpus and completes recovery. TypeScript opts out of overlapping preparation. Open once on first use with one system runtime preflight per binding and invocation. Admit projects in ID order with at most one admission process per TypeScript project. Freeze all descriptors, memberships, declarations and input identities before acquisition. Acquire admitted projects serially. Run at most one stock indexing process then one profile process per TypeScript project, each through RuntimeProcesses with one bounded input. After index exit and pipe closure, Dart alone reads the private index and builds a compact candidate table before syntax sites are known. Pass that table and frozen inventory to the profile. No streaming handshake, daemon, per-file process, concurrent heaps of the two children or cross-run index. Bound input, index, output, diagnostics, decoded counts, memory and time per phase before allocation or consumption. Overflow fails the affected work without truncation. Retain only detached evidence and replay data after each project. Drain and detach all sessions before cleanup, assessment and final replay. Check cancellation before launches and publication and on every async return. Reject reentry into the same session, ignore late output and preserve the invocation launch guard after failed reaping. Opening failure affects that binding, admission or acquisition failure that project. Continue independent eligible work subject to cancellation and the launch guard.
- Open: Finite internal limits, storage and scheduling within the stated bounds.
- Basis: R-002, R-006, R-008, R-011, E-005, E-019, E-021, E-024
- Depends on: D-001, D-003
- Contract targets: `order`, `state_data`, `temporal`, `durable_impact`
- Rationale: Separate processes release the indexer's heap and write capability before the profile. This costs startup time and avoids a second decoder or resolving every site again.

### D-005 — Trusted tools and original inputs
- Concerns: `policy`, `source_of_truth`, `temporal`, `negative_proof_fixture`
- Lock: Trust the installed digest-pinned tool graph, system runtime and ordinary working copy assumptions of ADR-0008. Node permissions alone are insufficient. Resolve an absolute system executable outside the project, use a closed environment and explicit arguments without a shell, inherited preloads or inherited module search paths. Install restrictions before any tool or project access. Permit executable modules only from the verified component and approved built-ins. Deny project plugins, config scripts, inferred installs, network, spawning, workers and native addons. Permit reads only on physically admitted repository routes and trusted component assets. Only the indexer may write its exclusive private output. Treat conventional absent ancestor probes as misses only on proven absence or an explicitly closed search boundary, never disguise a refused possible target. Audit the pinned graph for every access path. Use one guard per child. Project access is limited to synchronous whole-file reads, existence and access probes, stat and lstat, directory listing, readlink and realpath including its native variant. Allow descriptor operations only inside a permitted operation. Reject independent descriptor access, streams, asynchronous access, watchers and unknown operations before use. No filesystem emulation or project snapshot. Keep the first result per operation, original route and normalized result-affecting options (encoding, mode, result shape and missing behavior). Reject unsupported options. Retain byte digests, used metadata, directory names and kinds, missing or refused outcomes, link hops and resolved paths. Compare each repeat before returning it. A difference or refusal stays recorded even after restoration or a caught exception. No claim covers unobserved transient changes. Dart Observations owns receipt admission, bounds, cross-phase comparison and independent replay using Dart IO. Keep failed attempts through final replay. Within D-004 reserve separate finite allowances for receipts and ordinary output including stdout. Protect index capacity. Charge encoded keys, values, hops and framing before retention in each child and on receipt in Dart. Each receipt costs at least one byte, bounding entries by the byte allowance. Per project retain at most the sum of phase allowances. Reject overflow without truncation or retry, failing admission or the D-009 batch even on zero exit. No persistent input cache or atomic snapshot claim. Keep hostile controls entirely outside production selectors and tool assets.
- Open: Guard and receipt encoding, hash implementation meeting collision resistance and interception mechanics within the qualified graph.
- Basis: R-006, R-007, R-008, R-012, E-006, E-008, E-023, E-024
- Depends on: D-004
- Contract targets: `policy`, `source_of_truth`, `temporal`, `negative_proof_fixture`, `durable_impact`
- Rationale: A final hash of known files misses changed lookup results and executed project modules. Guarded real reads avoid reimplementing the compiler filesystem while preserving the evidence needed to refuse stale success.

### D-006 — Independent TypeScript denominator and release envelope
- Concerns: `owner`, `recognition`
- Lock: The TypeScript profile may use the pinned library only for public config and reference parsing, source syntax, implied module mode, module and type-reference resolution and their local caches. Only the stock indexer may build a compiler program or use the type checker during inspection. No profile compilation, emission, language server, semantic diagnostics or plugin loading. Traverse explicit config, extends and project references with cycle detection. Associate each canonical config path and effective options fingerprint with its independently enumerated files. Intersect with discovery by physical identity, retaining original routes. Expect one cell per project, configuration and eligible file, including empty files. Report expected files with no assignment. Admit .ts, .tsx, .mts, .cts and their declaration forms. A .js spelling may resolve to supported source. Standalone JS and framework source are outside this profile. Missing required config, invalid closure or uncertain membership leaves the affected project incomplete. Run the stock indexer on the explicit root with references, without workspace inference. Qualify NodeNext/NodeNext, Node20/Node16, ESNext/Bundler and legacy ES2020/Node10 for simple relative and package lookup without modern exports. Include inherited paths, references, custom conditions where supported and named types. Use the independent release compiler for each mode under R-019. Never accept fallback resolution as proof of the requested mode. Reject wildcard types, unknown semantic options, unsupported mode combinations and unqualified target-affecting syntax at the narrowest provable scope. Ignore known unrelated diagnostics. Never require the oracle compiler at inspection time.
- Open: Traversal order before canonical sorting and memoization within a configuration.
- Basis: R-004, R-006, R-013, R-017, R-019, E-019, E-022, E-053, E-054
- Depends on: D-003, D-005
- Contract targets: `owner`, `recognition`, `verification`, `durable_impact`
- Rationale: A stock index may omit a document, collapse contexts or use an older compiler. Independent membership and qualification prevent a successful empty or misdirected check.

### D-007 — Syntax inventory and evidence join
- Concerns: `owner`, `recognition`, `state_data`
- Lock: Decode only bounded SCIP records for the admitted root. Normalize document paths through verified identities. Convert zero-based half-open UTF-8, UTF-16 or UTF-32 positions from the document encoding against observed source bytes. Allow unspecified encoding only for unambiguous ASCII positions. Reject split characters, invalid bounds and ambiguous aliases. Scope local symbols to one document. Index unique physical module definitions by document and literal range, preserving ambiguity. In the profile process initialize verified web-tree-sitter WASM once, check grammar ABI, select TS or TSX and dispose trees after each file and parsers on every exit. Per project and admitted source revision collect sites once with Tree-sitter and confirm once with the public TypeScript source AST. Share that inventory across configurations of the same file. Compare both directions by operand extent, kind and explicit type markers. Neither parser builds a second graph. Cover side effects, static imports, import-equals, re-exports, dynamic import, unshadowed require including transparent parentheses, type expressions and leading path and type references. Ignore ordinary comments. For require alone check enclosing value bindings including imports, parameters, catch, destructuring, block and hoisted declarations regardless of order. Check available SCIP callee evidence for conflict. Exclude proven shadowed calls. Uncertain binding is a gap. For dynamic import and require, unwrap parentheses around the operand or callee. Only string literals and substitution-free templates determine a target. Other computed operands remain located unknowns. Do not evaluate expressions, trace variables or follow call aliases. Derive type_only at cell projection from shared syntax and effective config. Whole import type, export type, type expressions and declaration-only contexts carry no runtime load. In executable modules, nonempty named imports or re-exports with only inline type markers retain a runtime request when verbatimModuleSyntax preserves the empty clause (false for type_only). Use true when the request is erased. Side-effect, mixed and ordinary value forms are runtime-capable. Do not infer elision from symbol usage. If settings prevent classification, emit a located gap. Use one-based UTF-16 line and column with exclusive end over the original operand including delimiters. Preserve literal meaning, relation and context, null branch and graph participation for each TS edge. Only an exact unique verified local module in a uniquely associated configuration can bypass supplemental lookup. Require per-config resolution for shared documents, aliases with uncertain mapping, missing candidates, external identities and scope exits. Resolve each required key once per project using effective configuration, importer, mode, lookup kind and specifier. Keep failures in the same bounded cache. Never re-resolve a local already eligible to bypass lookup. Dart rechecks the join against frozen cells and bytes. Conflicting positive answers never vote. Missing document, syntax error, unexplained inventory difference, ambiguity or missing proof yields a located gap. Keep independently proved sites. Reject malformed envelopes under D-009.
- Open: Traversal and table compression within the stated operations.
- Basis: R-002, R-004, R-006, R-011, E-020, E-022, E-029
- Depends on: D-006
- Contract targets: `owner`, `recognition`, `state_data`, `verification`
- Rationale: E-029 demonstrates why the shared join needs targeted supplements. A TypeScript-only inventory would save a parse and grammar upgrades. R-002 requires portable Tree-sitter extraction. Independent syntax confirmation catches omissions and type mistakes without a second semantic analysis.

### D-008 — Declaration and use identity
- Concerns: `policy`, `source_of_truth`
- Lock: TypeScript interprets package.json once per declared root for declarations. For use and demanded entrypoints inspect only the resolved instance and its selecting importer, workspace and link evidence. Independently capture dependencies, devDependencies, optionalDependencies and peerDependencies with original section pointers, names, ranges and roles. Preserve overlaps for section rules, apply optional precedence only to installed selection and treat overrides as resolution inputs. Supply declaration demands, workspace targets, physical manifest and entrypoint evidence even without imports. Missing demanded facets affect dependent judgments. Use literal specifier comparison, npm namespace for packages including scoped names and node namespace for verified runtime built-ins. Resolve under effective options and import or require mode. Check physical workspace membership first, retaining local edges through aliases and links, including proven repository targets outside scope. External identity requires the selected real root, manifest name and version, importer selection and consistent lock or equivalent installation evidence linking that instance. For npm lock v3 look up the importer and selected installation path, following a workspace link to its physical target. For pnpm v9 follow the importer reference to the exact package and snapshot, preserving peer qualifiers. Read each relevant lock once per project for this proof. Conflicting, missing or inconsistent required records leave a gap. Distinguish aliases from installed names and validate demanded entries relative to the proved root. A declaration provider such as @types/foo proves typing only. For a bare runtime request verify the importer’s selected package route through node_modules, following observed links and matching the selected manifest and applicable lock record. For runtime-capable imports bind the policy key and identity to the actual module selected from the importer under the effective mode, using the physical route, manifest and installation evidence above. Never derive that key by stripping @types or substitute a declaration file for a runtime entry. Keep independent declaration checks. If only the runtime entry is uncertain, preserve proved package denials and mark missing demanded entry evidence. If selection itself is uncertain, report a gap. For other layouts require an unambiguous observed importer-to-root route, unique selected package identity and consistent manifest and entry evidence through the same operations. No extra layout parser, manager command, registry query, dependency-tree reconstruction, version selection, integrity audit or repair. Require supported builtin identity and semantics. A bare string, SCIP symbol or declaration alone cannot establish a package. Conflicts, shadowing or unavailable proof leave the affected facet unknown.
- Open: Parser choice and local lookup indexes.
- Basis: R-003, R-004, R-006, R-013, E-019, E-020, E-046, E-047
- Depends on: D-006, D-007
- Contract targets: `policy`, `source_of_truth`, `verification`
- Rationale: An unused package can violate a declaration rule. Mistaking a workspace link for an external package can hide a private dependency.

### D-009 — Publication and failure isolation
- Concerns: `atomicity`, `temporal`, `state_data`
- Lock: TypeScript owns a bounded private acquisition batch per active project. Validate envelope, process completion, identities, all cell keys, coverage accounting, receipts and stable inputs before the first transfer. Malformed, duplicate or foreign records, lost receipts, guard failure, early drift or overflow reject that whole acquisition. Observations keeps admitted receipts for final replay even when acquisition is discarded. Retain prior admissions and independent declarations with gaps on affected evidence. Represent legitimate missing documents and unresolved sites per cell. Distinguish failed, partial, unattempted and complete empty work. After validation transfer in admission and source order via CellRecorder. Finish fallible attribution before synchronous cell publication without callbacks. Cancellation before transfer discards staged facts, between cells preserves only committed cells and marks the remainder unattempted. Never resume retired work. Release private data and index after drainage on every exit, report cleanup failures. Inspection replays all original routes after Assessment. Late drift or replay failure keeps observed facts and violations, reports each failure, sets incomplete and retains atomic_snapshot false. Distinguish tool failures from missing evidence. Only complete checks can be ok or negative.
- Open: Staging containers and bounded serialization.
- Basis: R-006, R-008, E-006, E-021, E-023, E-024
- Depends on: D-004, D-005, D-007, D-008
- Contract targets: `atomicity`, `temporal`, `state_data`, `verification`
- Rationale: A corrupt suffix can invalidate a batch. A single unresolved operand leaves unrelated proven denials useful.

### D-010 — One judgment and two maps
- Concerns: `owner`, `policy`, `compatibility`
- Lock: Use Plan permissions and Assessment for R-003. Keep rule order, witnesses, graph qualification and original pointers. Judge every configuration separately for direct facts. Preserve context on edges, use the union of observed edges for architectural reachability and cycles and identify mixed-context witnesses. Reconcile repeats only within one context and file. V5 forbidden_dependencies accepts optional `type_only` boolean, absent matches either, true only type uses, false only runtime. Plan applies one predicate to known local and named matches and pending entry demand before deciding needsEntry. Use a new optional default-false supportsTypeOnly capability on the immutable format. False guarantees non-type uses only, as in Dart. TypeScript opts in. Under v5 Assessment rejects unsupported positive type facts as incomplete before judgment. An unproved kind yields a gap, never a runtime default. For v5 planned paths, named queries and examples preserve ownership guards then evaluate the union of possible kinds from eligible source formats, using all active formats on unknown extensions. Partition ordered matches in one pass and share ordinary decisions. Keep identical projections. Different verdicts return undetermined with use_kind_unknown and null pointer. Equal verdicts keep common reasons and only common pointers. When reasons differ clear the pointer and use not_allowed for two denials or use_kind_unknown for two undetermined results. Allowed uses share the ordinary reason. Only denials carry priority_unknown when either projection does or reasons differ. Pointer differences alone do not set it. Include this flag on v7 path and named queries. Undetermined or reason-pinned uncertain examples are unevaluable. Preserve unpinned proved denials. All existing queries, validate and permission export use only Plan. Add `export --actual --format html` and `export --actual --format mermaid` from one full inspection per invocation, including Dart under D-003. Show observed local and named edges with project, context, type, spans and witnesses, distinct declarations, rule reasons, locations, gaps and status. Separate unproved sites from edges. Escape source labels and links. Use existing output protections. Emit a document on ok, negative and incomplete with corresponding check exit, stderr diagnostics for non-ok, no document on invalid policy, usage or pre-render failure. Preserve output write failure semantics.
- Open: Rendering layout and filtering indexes.
- Basis: R-003, R-004, R-005, R-006, R-016, E-007, E-011, E-013, E-020, E-022, E-025, E-033, E-034, E-035, E-036, E-037, E-038, E-039, E-043, E-044
- Depends on: D-003, D-009
- Contract targets: `owner`, `policy`, `compatibility`, `durable_impact`
- Rationale: The type flag needs a rule consumer. Projecting assessed facts explains observed denials without a second evaluator.

### D-011 — Component delivery and retirement
- Concerns: `owner`, `source_of_truth`, `atomicity`, `state_data`, `migration_retirement`
- Lock: Keep existing Dart CLI installation. A dedicated setup owner reached from CLI owns `archway setup typescript [--offline FILE]` and a release-bound immutable manifest. Pin archive size, digest, entry digests, versions, supported OS and system Node versions, grammar ABI and closed module graph. Start qualification with scip-typescript 0.6.2, TypeScript 6.0.3, web-tree-sitter 0.25.10, TS/TSX grammar 0.23.2 and Node 26.15.0. Publish only exact qualified tuples. Fetch from the release origin over HTTPS or read a local archive without network. Verify before bounded extraction to private sibling staging in a user store outside the project. Reject links, escapes, duplicates, extra files and size or digest mismatch. Verify contents before same-filesystem atomic rename to immutable digest path. Serialize competing publications per digest, verify and reuse an identical winner. Never overwrite corrupt or in-use content. Failed setup removes its stage where possible, reports residual cleanup and leaves previous releases usable. Retry with unchanged good inputs reuses a complete install. Retain older digests for rollback without automatic deletion. Return setup ok or error via JSON with empty projects. Inspection only reads and revalidates the selected digest. Missing assets or unsupported runtime leave TypeScript incomplete with language, required runtime, supported versions, observed mismatch and local or CI recovery. Never acquire a runtime or repair components during inspection.
- Open: Archive codec, platform store convention and locking primitives.
- Basis: R-007, R-008, R-012, R-016, E-008, E-010, E-024, E-041, E-042, E-045
- Depends on: D-003, D-005
- Contract targets: `owner`, `source_of_truth`, `atomicity`, `state_data`, `migration_retirement`, `durable_impact`
- Rationale: Release digests avoid executing project tools. WASM shares the indexer's environment without native addons.

### D-012 — Cost and portability
- Concerns: `in_scope`, `out_of_scope`, `negative_proof_fixture`
- Lock: Count physical handwritten additions including reused lines, comments and blanks. Report deletions separately. Partition by shared, TypeScript and integration ownership and cross-tabulate production, tests, fixtures and tooling once. Show installation and updates separately including their tests and add to total. Identify generated, vendored and unchanged lines separately. E-028 excludes bundled cases, so the experimental count cannot predict a release total. Forecast 650–950 shared production, 1,200–1,800 TypeScript, 750–1,100 integration, 1,300–1,900 tests including fixtures and 350–500 tools. This gives 4,250–6,250 before 500–900 delivery and 4,750–7,150 overall. Apply R-011 by feature to every excess. After the Dart port measure one private language distinct from TypeScript and Dart on real sources through the shared path. Select and pin one independent stock SCIP indexer and corresponding Tree-sitter grammar by guarded compatibility before measuring the integration. Prefer Python if it qualifies. An incompatible candidate can be replaced only within this private exercise. Include incremental shared changes, language code, guards, tests and tooling. Account for failed attempts separately in total cost. A partial run cannot satisfy R-010 or close the contract. No patched dependencies, weakened guards, fixture-specific production behavior or additional public language, setup or distribution.
- Open: Qualifying private corpus and tool versions, reporting format.
- Basis: R-001, R-010, R-011, R-014, R-015, E-027, E-028, E-029, E-030
- Depends on: D-001, D-009, D-010, D-011
- Contract targets: `scope`, `negative_proof_fixture`, `evidence`, `acceptance`, `verification`
- Rationale: Counting a second integration exposes costs hidden in shared work.

### D-013 — Dart performance qualification
- Concerns: `in_scope`
- Lock: Before applying R-018 or R-019, replace ADR-0014 under I-001. Retain E-052 against the D-002 original base for each independently adoptable runtime change and integration. Pair identical prepared inputs, machine, SDK and installation mode with only necessary policy version edits. Separate small, large, multi-context, repeated import, serial, error and cancellation workloads, cold and warm, source and installed. Report unadjusted startup, acquisition and end-to-end median and p95 per cell, paired spread and peak memory. Preserve synchronous paths, operation counts and bounds. Decide output parity and native work independently outside timing. Repeat inconclusive pairs. Missing evidence blocks its claim. Only source startup and whole-command measurements containing the same directly attributed R-018 cost may reflect it once. Reject every other reproducible slowdown, including any excess, post-main work, acquisition, installed and AOT runs. No fixed subtraction or pooling.
- Open: Measurement harness and presentation within these comparisons.
- Basis: R-008, R-018, E-051, E-052, E-055, E-056, E-057
- Depends on: D-001
- Contract targets: `scope`, `acceptance`, `evidence`, `verification`, `durable_impact`
- Rationale: Deferring the import did not remove the source compilation cost. The narrow allowance preserves independent detection of execution regressions.

## Impact Register

### I-001 — Qualification successor
- Action: supersede
- Surface: ADR-0014
- Required by: D-001, D-003, D-004, D-005, D-006, D-013
- Resulting authority: D-003, D-006, D-013
- Contract requirement: Supersede ADR-0014 with ADR-0015 under D-006 and D-013. Limit changes to release compiler qualification and source compilation cost. Retain D-003 and every other inherited term. Record implementation state and current owners. Preserve the ADR-0014 body and date, link both headers reciprocally and update the ordered S-008 catalog together.

### I-002 — Self-inspection
- Action: update
- Surface: `architecture.yaml`
- Required by: D-001, D-003, D-010
- Resulting authority: D-001
- Contract requirement: Move the Dart policy to v5 at cutover. At mixed activation use distinct Dart and TypeScript projects, extend scope to authored TypeScript tool sources and give them explicit ownership. Add integration modules and narrow grants for D-001, a CLI-accessible setup owner with IO and necessary download and digest dependencies, public entry points, dependency constraints and examples. Exclude generated copies. Keep Dart-only checks independently runnable.

### I-003 — Public contracts
- Action: update
- Surface: `contracts/json/` and `contracts/manifest.json`
- Required by: D-003, D-010, D-011
- Resulting authority: D-003, D-010, D-011
- Contract requirement: Make v5 policy and v7 results and export diagnostics the sole schemas. Retire v4/v6 schemas, compatibility branches, fixtures and tests. Migrate independent behavioral oracles and examples. Update public-contract.md, generator revision and inventory. Regenerate only current projections including Bootstrap, CLI and Policy Loading. Cover D-010 path and named priority, example diagnostics, ambiguous reasons and nullable pointers. Preserve ordinary export outcomes. Extend actual export stderr with negative/1 and incomplete/2, at least one diagnostic explaining each non-ok result, and existing error codes and exits for failures. Clean success emits no diagnostic JSON.

### I-004 — Usage
- Action: update
- Surface: `README.md`, `AGENTS.md`, CLI help and bundled Archway skill
- Required by: D-003, D-010, D-011
- Resulting authority: D-003, D-010, D-011
- Contract requirement: Document defaults, opt-in paths, preparation, system prerequisites, offline operation, the breaking change, manual migration, rollback, mixed self-check, limitations and recovery. Refresh synchronized copies from their owner when commands or support change.

### I-005 — Release inputs
- Action: create
- Surface: Release component manifest and immutable TypeScript archive
- Required by: D-005, D-011
- Resulting authority: D-011
- Contract requirement: Pin the verified dependency graph, notices, packaged assets, compatibility and entry digests at release build. Ship trusted expectations with CLI independently of downloaded bytes. Update dependency locks including Dart protobuf support and qualify any changed tuple before publication.

### I-006 — Installed verification
- Action: update
- Surface: S-028, S-029 and S-031
- Required by: D-001, D-004, D-005, D-010, D-011
- Resulting authority: D-004, D-005, D-011
- Contract requirement: In the package matrix exercise the installed CLI on macOS, Linux and Windows with and without prerequisites, including isolated Dart and prepared mixed self-inspection. In the Linux Explorer workflow build and test rendering from the same revision. Keep both input filters and the CI guide aligned with these responsibilities. Exclude unqualified tuples from the manifest and document unsupported hosts.

## Assurance Register

### A-001 — Ownership and self-map
- Verifies: R-001, R-002, R-009, D-001/owner, D-001/dependency, I-001, I-002, I-006
- Claim: The new supplier shares one join and existing judgment under the successor.
- Failure: A second rule engine, hidden source or forbidden dependency bypasses the boundary.
- Oracle: Compare accepted predecessor and successor decisions, catalog links and actual imports against D-001 through I-002. Enumerate authored Dart and TS files from the release source independently. On each I-006 package host verify the installed revision and compare its isolated Dart run without Node to the Dart inventory. On qualified hosts match ownership and observed edges to prepared mixed self-inspection, verify rejection of a real reverse import, and trace both private and public suppliers through the same evidence boundary.
- Proxy risk: A valid policy can omit an entire directory.
- Evidence constraints: Include external dependencies, generated boundaries, unsupported source checks and unchanged Dart source diff.
- Architecture seam: Root policy and CLI composition.

### A-002 — Donor confinement
- Verifies: R-009, R-012, R-013, R-014
- Claim: D-002 exhausts reuse.
- Failure: A helper, test or dependency quietly carries over legacy behavior.
- Oracle: Inspect all additions and dependencies against the base and pinned donor including renamed and adapted material. Attribute each reused fragment to D-002 and verify no other donor dependency or excluded behavior enters source or delivery. Exercise valid and invalid names, default ambiguity, same-project opt-in, cross-project conflict, failed precedence and config binding.
- Proxy risk: File names and line counts miss copied logic.
- Evidence constraints: Include generated inputs, tools and manifests. Review semantics and runtime dependencies independently of authorship claims.
- Architecture seam: Format, assignment and policy admission.

### A-003 — Single public generation
- Verifies: R-016, D-003/compatibility, D-003/recognition, I-003
- Claim: Every invocation has one unambiguous contract.
- Failure: An old policy is accepted, an error falls back to v6 or a consumer accepts legacy output.
- Oracle: Exercise every D-003 command on success and failure at each applicable stage of grammar, root and policy admission. Compare raw streams, identity, sorted versions, diagnostics, compact and full payload, status and exit with the independent v7 expectations, including init, setup, skill and both exports. Require invalid_policy before inspection for v4, missing, malformed, duplicate or unsupported versions, unknown fields and adapters. Require rejection of v6 results and export diagnostics by contract readers. Check schemas and regenerated inventory against these observations.
- Proxy risk: A tolerant decoder can hide a fallback envelope.
- Evidence constraints: Use independently constructed invalid inputs and valid v5/v7 controls. Isolate old version values in rejection probes.
- Architecture seam: CLI and Policy Loading.

### A-004 — Upgrade and rollback
- Verifies: D-003/migration_retirement, D-011/migration_retirement, I-004
- Claim: The manual upgrade preserves Dart operation without Node and permits rollback without automatic policy writes.
- Failure: A stale consumer, premature activation or policy mutation breaks upgrade or recovery.
- Oracle: Trace D-003 order from ADR-0013 to ADR-0014 succession through consumer readiness, cutover and later activation. Check source, schemas, fixtures, tests, installed files and generator outputs for surviving legacy support. Follow each documented clean install and upgrade path. Observe every policy write, require only manual edits during migration, validate the migrated policy and compare Dart findings and v7 consumer results to independent expectations. Restore saved bytes, consumers, release and applicable component and compare the rerun with the original.
- Proxy risk: Documentation agreement alone misses broken install paths.
- Evidence constraints: Exercise help, installed skill, README and maintainer recovery guidance with actual binaries.
- Architecture seam: Installed commands and release selection.

### A-005 — Process lifetime and work bounds
- Verifies: R-008, D-004/order, D-004/state_data, D-004/temporal
- Claim: Launch counts, ordering, memory ownership and lifetime obey D-004.
- Failure: Reentry, slow spawn or cancellation leaks a child, launches extra work or overlaps admission and acquisition.
- Oracle: Trace every discovery, admission, launch, input, close, reaping, transfer and cleanup from invocation through late callbacks. Compare counts and live resources at each transition to D-004, including zero-work projects, mixed failures, reentry, stalled pipes, oversize inputs, limit crossings and cancellation before and after each external return.
- Proxy risk: Final process counts hide transient overlap.
- Evidence constraints: Observe OS children and workspace lifetimes independently of scheduler reports, including refused relaunch after unconfirmed kill.
- Architecture seam: Inspection sessions and Runtime.

### A-006 — No project execution
- Verifies: R-008, R-012, D-005/policy, D-005/negative_proof_fixture, I-006
- Claim: The pinned graph stays inside the D-005 capability set throughout every phase.
- Failure: A plugin, inherited preload, linked path, unobserved API or child escapes restrictions even when later restored.
- Oracle: Audit actual pinned loading and IO routes. Monitor every module load, process, network and filesystem operation under hostile configs, scripts, environment injection, links and denied access caught by the tool. Require prevention before effect, sticky incomplete on attempted bypass and no fixture logic in shipped code.
- Proxy risk: A missing sentinel cannot establish no execution.
- Evidence constraints: Use isolated adversarial projects and independent system observation per installed platform and tuple, including actual installed CI jobs and mixed and Dart-only controls.
- Architecture seam: Trusted startup and physical access.

### A-007 — Freshness
- Verifies: R-006, D-005/source_of_truth, D-005/temporal
- Claim: Every decisive read participates in evidence comparison and replay.
- Failure: A changed config, negative lookup, directory kind or link produces a stale ok.
- Oracle: Compare an independent trace of consumed values and routes with receipts and all final probes. Inject each D-005 change across repeated reads, between phases, before publication and during replay. Require D-009 phase-specific rejection or retained incomplete findings, including multiple independent failures.
- Proxy risk: Hashing final canonical files misses negative evidence.
- Evidence constraints: Exercise observed A to B to A changes, real links, identical-byte retargeting, root type probes, missing versus refused paths and unchanged controls. Respect E-008 race limits.
- Architecture seam: Observations and Inspection.

### A-008 — Membership and compiler qualification
- Verifies: R-004, R-019, D-006/owner, D-006/recognition, I-001
- Claim: Expected cells and resolution modes follow the project independently of index contents.
- Failure: An omitted file, merged reference or newer option changes a judgment silently.
- Oracle: Compare enumerated cells, effective modes, locations, kinds and targets against independently prepared sources and the designated compiler’s file lists, resolution traces and emitted requests across D-006. Verify executable versions and actual resolution modes. Require explicit Node10 resolution and reject the E-054 substitution even with identical targets. Remove documents and vary supported and unsupported options, named types, aliases, reference cycles and inherited maps. Require exact membership or scoped gaps.
- Proxy risk: The indexer and its library share assumptions.
- Evidence constraints: Include independent R-019 evidence for each mode, two configs resolving the same spelling differently and a project missing its config.
- Architecture seam: Admission and release qualification.

### A-009 — Site conservation
- Verifies: R-002, R-004, D-007/owner, D-007/recognition, D-007/state_data
- Claim: Every real site has the right location, kind and endpoint or an explicit gap.
- Failure: A comment, encoding conversion, shadowed call or conflicting candidate creates or erases an edge.
- Oracle: Hand-locate D-007 operands in original bytes and compare the entire inventory and final evidence under repeated literals, Unicode, CRLF, nested types, wrappers, computed loads, invalid syntax, orphan or duplicate definitions and damaged ranges. Track live trees, parser and table through success and exceptions and verify release at their specified boundaries.
- Proxy risk: Equal totals hide swapped targets.
- Evidence constraints: Include independent byte offsets, all supported encodings and intentionally conflicting syntax and SCIP evidence. In NodeNext ESM sources each shared by two configurations, contrast `import type { T }`, `export type { T }`, `import { type T }` and `export { type T }` from a side-effecting module. Compare requests with verbatimModuleSyntax on and off against independently emitted 7.1.2 output during qualification only. Require both inline forms to trigger the runtime ban only when preserved, both whole forms to trigger only the type ban and the inverse filter to exclude each. No gaps or extra parses in these positive cases. Separately inject uncertain kind beside a known denial. Require a located gap with no guessed fact and retain the independent denial.
- Architecture seam: Detached inventory and Dart join.

### A-010 — Selected package instance
- Verifies: R-003, D-008/policy, D-008/source_of_truth
- Claim: Declared and actual targets remain independently accountable.
- Failure: An unused forbidden dependency disappears or an alias conceals a local boundary.
- Oracle: Compare declaration pointers, demanded roles and entry paths and actual facts to prepared manifests, physical routes and independently known selections across D-008. Change one facet at a time, including a missing lock, peer collision, conflicting manifest and a linked workspace. Verify only justified conclusions survive. Under npm lock v3 and pnpm lock v9 prepare an unambiguous bare import of a JS package foo with a simple main entry and separate @types/foo. Observe the importer’s node_modules/foo route, including the pnpm link, selected manifest and matching lock record. Confirm independently that type resolution selects the provider while the emitted request loads foo. Require the actual-use ban on npm:foo to fire at that import and an actual-use ban on npm:@types/foo alone to stay silent. A declaration ban on @types/foo must still fire at its manifest pointer. Check the map and demanded entry against foo, then remove proof and distinguish missing entry from missing package identity.
- Proxy risk: A package name can label two instances.
- Evidence constraints: Use real npm and pnpm monorepos, overlapping sections, builtins, external and alternate layout controls with and without sufficient proof.
- Architecture seam: Declaration evidence and named targets.

### A-011 — Publication
- Verifies: R-006, D-009/atomicity, D-009/temporal, D-009/state_data
- Claim: Failure has exactly the scope and visibility defined in D-009.
- Failure: A malformed tail publishes a prefix or cancellation discards an already committed cell.
- Oracle: Observe all recorder transfers, visible facts, coverage, staging and diagnostics before, throughout and after every D-009 failure including last-record corruption and cancellation at each boundary. Compare retained declarations, committed cells, independent projects and final status to the independently injected failure point.
- Proxy risk: A final incomplete status can conceal invalid publication.
- Evidence constraints: Include successful empty work, partial evidence, cleanup failure, corrupt and absent inputs, late results and exact publication order.
- Architecture seam: CellRecorder and final inspection result.

### A-012 — Rule fidelity
- Verifies: R-001, R-003, R-004, R-015, D-010/owner, D-010/policy
- Claim: Real rule findings retain their location and witness.
- Failure: A lost edge breaks a cycle or a type predicate suppresses the wrong use.
- Oracle: Replay the 52 comparisons pinned by E-027 and E-030 including ky, pathe, ts-pattern, type-fest and signals. Reconcile 400 files, 1,898 sites, 1,887 index targets, four supplements, seven unresolved on pathe and signals and 1,917 imposed violations by identity. Compare exact sources, spans, endpoints, rules, paths and completeness. Resolve discrepancies from source and rule meaning. Every independently proved positive control must retain its target, kind and location. An unexplained gap fails even when the project already reports incomplete. Independently challenge every R-003 rule, both type_only values and omission, mixed imports, context unions, scope exits and transitive bypasses.
- Proxy risk: Legacy results can share bugs.
- Evidence constraints: Freeze revisions, prepared layouts and policies. Include independent expected denials and allowed counterparts outside the corpus. No project-specific exceptions.
- Architecture seam: Plan and Assessment.

### A-013 — Query and map meaning
- Verifies: R-005, D-010/compatibility, I-006
- Claim: Planned permissions and observed dependencies remain distinguishable.
- Failure: A permission appears as a real use or the map hides an incomplete check.
- Oracle: Compare planned paths and dependency queries with Plan including missing files and absent tools. Compute each hypothetical kind independently and compare the merged verdict, pointer, priority and example outcome across equal and differing denials, unknown kind, missing entry, opposite-kind pending rules and unsupported positive facts. Trace zero launches for permission commands. Compare each actual HTML and Mermaid rendering to the same observed inspection for all D-010 outcomes, checking every edge, witness, diagnostic, location, exit and output destination.
- Proxy risk: Ordinary HTML preparation can pass with a stale bundle.
- Evidence constraints: Require the I-006 Explorer job to demonstrate a fresh build from the candidate and executed rendering tests against its resulting bundle, including ordinary and actual HTML. Compare rendered nodes, edges and gaps to independently expected data. A skipped build or test supplies no evidence. Include hostile labels, protected outputs, unused grants, mixed projects, incomplete evidence and unchanged ordinary exports. Verify raw stderr against D-003 and I-003 for v5, including clean silence, violations, incomplete checks and output failures.
- Architecture seam: CLI and Explorer.

### A-014 — Setup publication
- Verifies: R-007, D-011/owner, D-011/source_of_truth, D-011/atomicity, D-011/state_data, I-005, I-006
- Claim: Only qualified release assets become usable.
- Failure: Concurrent setup exposes partial content or a check silently repairs missing prerequisites.
- Oracle: Independently verify released bytes and runtime compatibility against trusted release inputs. Observe all accesses and visible store entries throughout online and offline setup, concurrent readers and publishers, corrupt archives, linked paths, interrupted writes and unchanged retry. Require D-011 outcomes at each point, including stage cleanup or reported residue, reuse of the verified winner and retention of prior releases for rollback. Remove assets or change runtime and verify scoped incomplete, recovery text and zero inspection writes to the store.
- Proxy risk: A valid final digest hides transient exposure.
- Evidence constraints: Exercise every published tuple, clean and corrupt stores, unsupported runtimes and Dart without Node. Monitor network and filesystem independently. For each I-006 package host compare installed CLI results before setup, with missing or incompatible runtime and after documented recovery against D-011. Require a complete positive control on every qualified tuple. Reconcile actual runs and skips with the release manifest, guide, workflow triggers and unsupported-host list. Missing evidence cannot qualify a tuple.
- Architecture seam: Setup and binding preflight.

### A-015 — Cost attribution
- Verifies: R-010, R-011, R-017
- Claim: Only necessary in-scope work contributes to the measured cost.
- Failure: An unrelated feature or duplicate test enters under an existing label, or moved code, tests and delivery disappear from the count.
- Oracle: Independently reconcile full source and dependency changes with D-012 totals and R-010 targets, including avoided mechanisms and the risk, reuse and repeat cost analysis of R-011 for every addition.
- Proxy risk: A small diff or a decision ID alone cannot prove necessity.
- Evidence constraints: For each behavior, dependency and test family require its exact lock, independent failure or safety case and evidence that existing owners cannot already meet it. Reject untraced additions, duplicate checks without a distinct failure and mechanisms whose removal preserves all locked behavior and safety. Use existing contract and verification evidence. Count test support and shared changes once, with separate delivery totals and reasons for excess.
- Architecture seam: Source and release inventories.

### A-016 — Second language
- Verifies: R-001, R-010, R-014, D-012/negative_proof_fixture
- Claim: One independent language completes guarded acquisition and judgment at a measured incremental cost.
- Failure: A failed launch, saved index, patched tool or omitted shared work is credited as successful reuse.
- Oracle: Trace a fresh guarded stock launch on pinned real inputs through syntax extraction, the Dart join, publication, judgment and replay. Require a complete allowed run, then deny the same known edge and require its exact location and rule with complete coverage. Separately remove evidence and induce replay drift, requiring incomplete in each case. Restore inputs and require the original complete result. Reconcile the full incremental delta with A-015 and inspect released assets for leaks.
- Proxy risk: A saved index alone omits acquisition costs.
- Evidence constraints: Record language, source revision, tool pins, expected edges, observed outcomes and cost by category. Report failed and offline runs separately. Require the production shared path without a public second binding or fixture recognizer.
- Architecture seam: Private supplier and common evidence boundary.

### A-017 — Receipt bounds
- Verifies: R-017, D-005/policy
- Claim: Observations fit their reservation without displacing mandatory output.
- Failure: Distinct routes grow without limit or receipts crowd out a valid result.
- Oracle: Trace operation, key, encoded size, retained bytes and response capacity on both sides of each phase. Exercise repeated keys, distinct options, exact capacity, one record over and forbidden access. Require D-005 refusal before excess retention, D-009 disposition and replay of prior receipts.
- Proxy risk: A bounded pipe can conceal an unbounded child ledger.
- Evidence constraints: Independently measure inputs and retained state through cleanup. Mandatory positive cases must fit the limits.
- Architecture seam: Guard to Observations.

### A-018 — Syntax and lookup bounds
- Verifies: R-017, D-007/state_data
- Claim: More contexts reuse syntax and identical resolution requests.
- Failure: Shared sources trigger extra parses or a profile repeats compiler work.
- Oracle: For a file shared across configs trace profile parses, semantic operations and resolution keys throughout acquisition. Require D-006 and D-007 limits with distinct modes, repeated hits and misses, parenthesized and shadowed require and nested type imports. Reject profile programs, type checking and computed-expression evaluation.
- Proxy risk: Equal final edges conceal redundant work.
- Evidence constraints: Observe the profile separately from stock indexer internals. Compare sites to original source and independently known targets.
- Architecture seam: TypeScript profile and shared join.

### A-019 — Package proof bounds
- Verifies: R-017, D-008/policy
- Claim: Package proof work follows declarations and selected targets only.
- Failure: A new pass audits unrelated package subtrees or selects versions again.
- Oracle: Hold declarations and selected routes fixed while adding unrelated installed packages and lock entries. Trace lock reads and selected record lookups throughout package proof. Require D-008 results without extra instance probes or graph walks. Then change the selected link or peer reference and require the corresponding target or gap.
- Proxy risk: Equal package labels can conceal an installation audit.
- Evidence constraints: Separate lock parsing and stock indexer reads from proof work. Include hoisted, scoped, aliased, linked, peer-qualified and unsupported layouts and unused declarations.
- Architecture seam: TypeScript package evidence.

### A-020 — Source compilation attribution
- Verifies: R-018, I-001
- Claim: Only the authorized pre-main cost affects startup.
- Failure: A runtime regression or unrelated graph growth consumes the allowance.
- Oracle: Compare actual launch through entry to source enumeration under D-013, or through earlier termination. Independently time entry to main, isolate compilation using matched graph-removal controls and compare residual startup for each statistic. Reject unattributed or enlarged cost. Check the successor against the exact exception and all retained terms.
- Proxy risk: Measuring from main omits the regression.
- Evidence constraints: Keep complete unmodified runs alongside instrumentation. E-055 through E-057 establish scope only. Diagnostic variants cannot substitute for production runs.
- Architecture seam: Dart command launch.

### A-021 — Acquisition performance
- Verifies: R-018
- Claim: Acquisition remains independent of compilation cost.
- Failure: A slower native phase is masked by faster startup.
- Oracle: Compare each D-013 acquisition interval from source acquisition through drainage before retirement independently for both statistics. Reject any reproducible slowdown.
- Proxy risk: Whole-command timing hides stage changes.
- Evidence constraints: Trace actual phase boundaries and distinguish skipped phases from measured work.
- Architecture seam: Inspection acquisition.

### A-022 — Whole-command performance
- Verifies: R-018
- Claim: Complete invocations retain their performance outside A-020.
- Failure: A slower command passes on a precompiled proxy or a discounted total.
- Oracle: Measure launch through exit and stream closure for every D-013 pair. Compare both raw statistics and separately isolate any A-020 contribution per invocation. Reject residual regressions and any allowance on installed or AOT runs.
- Proxy risk: An isolated kernel run skips source compilation.
- Evidence constraints: Use actual source and installed commands, including AOT, with independently captured elapsed time and peak memory.
- Architecture seam: Command process lifetime.

### A-023 — Dart output parity
- Verifies: R-018
- Claim: The allowance changes no Dart behavior.
- Failure: A faster path drops a finding or reorders diagnostics.
- Oracle: Compare raw streams, exits, status, ordering and compact and full results on every D-013 pair. Accept only D-003 and D-010 differences including version-derived identity.
- Proxy risk: Matching counts can hide swapped results.
- Evidence constraints: Derive expectations independently from prepared inputs and policy.
- Architecture seam: Dart CLI results.

### A-024 — Dart work preservation
- Verifies: R-008, R-018
- Claim: Native work and synchronous paths stay within the inherited contract.
- Failure: A stable elapsed time conceals extra reads or skipped replay.
- Oracle: Outside timed runs trace each D-013 pair from invocation to cleanup and final replay. Compare operation counts, synchronous paths, live work against bounds and original routes with the baseline and independent workload inventory.
- Proxy risk: Throughput cannot establish work conservation.
- Evidence constraints: Include failed operations, cancellation and repeated inputs.
- Architecture seam: Dart acquisition and Observations.

## Stop Conditions

### H-001 — Unobservable evidence
- Trigger: A qualified tool can execute project code, omit a decisive read or produce an undetectably wrong complete result.
- Invalidates: D-005, D-006, D-007, A-006, A-007
- Resolution requires: Withdraw affected qualification and resolve the trust or evidence boundary before restoring support.

### H-002 — Recurring language pipeline
- Trigger: Achieving the shared outcome requires another compiler host, a second judgment engine, a donor delta outside D-002 or relaxed runtime restrictions.
- Invalidates: D-001, D-002, D-012, A-016
- Resolution requires: Reassess the shared boundary with concrete incremental evidence. A rejected candidate leaves measurement pending under D-012. An overrun alone does not trigger redesign.

### H-003 — Required behavior outside the agreed scope
- Trigger: A mandatory positive control cannot be satisfied within the locked operations or a required safety property needs a new capability.
- Invalidates: D-001, D-005, D-007, D-008, D-012, A-015, A-016
- Resolution requires: Isolate the failing case and revisit only the affected decision before expanding scope. Do not ship a missing mandatory result as an accepted gap. Unsupported optional cases retain their specified incomplete outcome.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: supersede ADR-0014
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036, S-037, S-038, S-039, S-040
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009, R-010, R-011, R-012, R-013, R-014, R-015, R-016, R-017, R-018, R-019
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009, D-010, D-011, D-012, D-013
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006
- Stops: H-001, H-002, H-003

## Diagrams

None: D-001 defines the import direction and D-004 gives the single serial acquisition sequence.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-006, D-007, D-010, D-011 |
| in_scope | closed | D-001, D-002, D-012, D-013 |
| out_of_scope | closed | D-001, D-002, D-012 |
| source_of_truth | closed | D-005, D-008, D-011 |
| compatibility | closed | D-003, D-010 |
| order | closed | D-004 |
| policy | closed | D-005, D-008, D-010 |
| dependency | closed | D-001 |
| state_data | closed | D-004, D-007, D-009, D-011 |
| migration_retirement | closed | D-003, D-011 |
| temporal | closed | D-004, D-005, D-009 |
| atomicity | closed | D-009, D-011 |
| negative_proof_fixture | closed | D-005, D-012 |
| recognition | closed | D-003, D-006, D-007 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-006, D-007, D-010, D-011, E-012, E-025, A-001, A-008, A-009, A-012, A-014 |
| Ownership | pass | D-001, D-006, D-007, D-010, D-011, A-001, A-008, A-009, A-012, A-014 |
| Source-Of-Truth Singularity | pass | D-005, D-008, D-011, A-007, A-010, A-014 |
| Source-Truth Minimality | pass | D-005, D-008, D-011, R-011, A-007, A-010, A-014 |
| Boundary-Owned Policy | pass | D-005, D-008, D-010, A-006, A-010, A-012, A-017, A-019 |
| Dependency Direction | pass | D-001, A-001 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024 |
| Future Pressure | pass | P-001, P-002, P-003, P-004 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003 |
| Negative Proof And Fixture Quarantine | pass | D-005, D-012, A-006, A-016 |
| State/Data Ownership | pass | D-004, D-007, D-009, D-011, A-005, A-009, A-011, A-014, A-018 |
| Sequenced Migration And Retirement | pass | D-003, D-011, A-004 |
| Temporal Surface Closure | pass | D-004, D-005, D-009, A-005, A-007, A-011 |
| All-Or-Nothing Failure Boundary | pass | D-009, D-011, A-011, A-014 |
| Bounded Recognition Scope | pass | D-003, D-006, D-007, A-003, A-008, A-009 |

## Open Blockers

None
