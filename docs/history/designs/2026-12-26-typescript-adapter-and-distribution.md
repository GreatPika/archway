---
schema: architecture-design/v5
date: 2026-12-26
commit: c2ac2b294ab0203e25478076e946954c1fa26a23
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: TypeScript inspection and distribution

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | TypeScript parity, Go coverage and approved release proposal |
| S-002 | prior_design | `docs/planning/designs/2026-12-21-multilingual-plan-and-inspection.md` | Previous scope and integration pressures |
| S-003 | repository | `docs/adr/README.md` | Decision lifecycle |
| S-004 | repository | `docs/adr/ADR-0012-isolate-bounded-execution.md` | Execution allocation |
| S-005 | repository | `docs/adr/ADR-0011-share-bounded-acquisition.md` | Inherited invariants |
| S-006 | repository | `docs/adr/ADR-0008-use-dart-io.md` | Physical access |
| S-007 | repository | `architecture.yaml` | Actual grants |
| S-008 | repository | `lib/src/cli/cli.dart` | Composition |
| S-009 | repository | `lib/src/inspection/inspection_adapter_binding.dart` | Format and session entry |
| S-010 | repository | `lib/src/runtime/runtime_process.dart` | Process boundary |
| S-011 | repository | `lib/src/core/plan/project_format.dart` | Name and section admission |
| S-012 | repository | `lib/src/core/plan/repository_path.dart` | Portable paths |
| S-013 | repository | `lib/src/adapters/dart/project_format.dart` | Reference language capabilities |
| S-014 | repository | `lib/src/adapters/dart/directives.dart` | Structural checks and operands |
| S-015 | repository | `lib/src/adapters/dart/packages.dart` | Provenance controls |
| S-016 | repository | `contracts/json/policy.schema.json` | Policy authority |
| S-017 | repository | `contracts/json/public-result.schema.json` | Response authority |
| S-018 | repository | `contracts/json/public-contract.md` | Command semantics |
| S-019 | repository | `contracts/README.md` | Contract generation |
| S-020 | repository | `lib/src/bootstrap/bootstrap.dart` | Starter writes |
| S-021 | repository | `README.md` | Installation and example |
| S-022 | repository | `tool/ci/README.md` | Distribution constraints |
| S-023 | repository | `.github/workflows/dart-package.yml` | Host coverage |
| S-024 | repository | `AGENTS.md` | Prepared input rules |
| S-025 | repository | `lib/src/core/assessment/project_evidence.dart` | Coverage publication |
| S-026 | repository | `lib/src/inspection/inspection.dart` | Session sequencing |
| S-027 | repository | `contracts/json/export-diagnostics.schema.json` | Export version |
| S-028 | repository | `lib/src/cli/invocation.dart` | CLI grammar |
| S-029 | repository | `docs/adr/ADR-0002-recheck-original-inputs.md` | Verification scope |
| S-030 | other | `/private/tmp/aw-single.fw1UB51T/evidence/getsrc.sh` | Source pin for the delivery trial and [delivery kit](/Users/blackpika/.codex/visualizations/2026/12/26/01a2b1c6-7fa8-73b2-af26-b65906ed9c79/archway-delivery-probe.zip) containing S-030 through S-033 at archive root, SHA-256 b18f9c598867cf07956765652838a16e4c08c794ee16ae277e42097b10038c76. Navigation within the pinned revision for implementation verification — [compiler version](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/core/version.go#L7-L11), [config parser](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/tsoptions/tsconfigparsing.go#L2142-L2163), [compiler host](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/compiler/host.go#L52-L88), [filesystem abstraction](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/vfs/vfs.go#L14-L48), [binder and checker](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/compiler/program.go#L661-L713), [program cache](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/compiler/program.go#L720-L738), [mode-aware resolver](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/module/resolver.go#L500-L503), [native library lookup](https://github.com/microsoft/TypeScript/blob/715a8bf8d11b6ffac48be74167ea8caefa09e7a7/tsc/internal/compiler/program.go#L2484-L2503). |
| S-031 | other | `/private/tmp/aw-single.fw1UB51T/evidence/compile-go.sh` | Module build in delivery trial |
| S-032 | other | `/private/tmp/aw-single.fw1UB51T/evidence/bridge.go` | Prototype host and compiler access |
| S-033 | other | `/private/tmp/aw-single.fw1UB51T/evidence/README.md` | Scope and limitations of the standalone delivery trial |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-002 |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029 |
| other | S-030, S-031, S-032, S-033 |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 184-189` | The private multilingual design reserves production language integration and chooses one current prerelease contract. |
| E-002 | S-002 | `lines 195-197` | Deferred pressures include explicit configs, npm workspaces, TS source kinds and bounded compiler access through Dart. |
| E-003 | S-003 | `lines 10-28` | A change in substance needs a successor with reciprocal history and current owners. |
| E-004 | S-004 | `lines 21-30` | Execution owns scheduling while Inspection retains sessions and inherits the remaining ADR-0011 constraints. |
| E-005 | S-005 | `lines 25-29` | Public composition is restricted to Dart and policy 4 with result 6. |
| E-006 | S-005 | `lines 33-54` | Native semantics stay behind bindings while Plan and Assessment consume detached data. |
| E-007 | S-005 | `lines 57-79` | Discovery and admission precede acquisition with independent failure recovery and session retirement. |
| E-008 | S-005 | `lines 95-116` | Assessment preserves ordered evidence and separates incomplete work from proved violations. |
| E-009 | S-005 | `lines 119-143` | Issuance, ordered publication and cancellation drain follow distinct bounds. |
| E-010 | S-005 | `lines 145-176` | Proof uncertainty, diagnostic filtering and observation replay survive failures and constrain reuse. |
| E-011 | S-005 | `lines 198-205` | Performance comparisons separate work counts, startup, acquisition and whole-command costs. |
| E-012 | S-006 | `lines 19-32` | Dart filesystem operations target stable entries with separate checks and opens. |
| E-013 | S-007 | `lines 1-16` | The root scopes bin and lib and separates adapters from the foundation. |
| E-014 | S-007 | `lines 28-36` | CLI has a direct grant to the Dart adapter. |
| E-015 | S-008 | `lines 26-32` | CLI selects Dart by default. |
| E-016 | S-009 | `lines 7-23` | One binding collection supplies both format data and indexed bindings. |
| E-017 | S-009 | `lines 37-61` | Each binding carries version, recovery text and an opt-in for early preparation. |
| E-018 | S-010 | `lines 242-270` | Process listeners attach to a direct launch with explicit environment and working directory. |
| E-019 | S-010 | `lines 271-335` | Runtime monitors output and exit while writing one input and closing stdin. |
| E-020 | S-011 | `lines 6-55` | The scoped alphabet excludes digits at the start and dots inside components. |
| E-021 | S-011 | `lines 125-172` | Format sections use lower snake case tokens and the descriptor carries namespace and comparison data. |
| E-022 | S-012 | `lines 3-38` | Literal and glob paths share a portability check that rejects brackets. |
| E-023 | S-013 | `lines 4-36` | Dart distinguishes enforcing declarations from overrides and supplies a structure option. |
| E-024 | S-014 | `lines 36-54` | Reverse part ownership skips graph participation and strict checks include canonical spelling. |
| E-025 | S-015 | `lines 535-623` | The Dart package path joins mapping and package evidence before reporting origin. |
| E-026 | S-016 | `lines 3-40` | Version 4 closes project objects over Dart and package roots. |
| E-027 | S-017 | `lines 911-934` | Result kinds already include import types, dynamic imports and require with a separate type flag. |
| E-028 | S-017 | `lines 1124-1154` | Project coverage fixes the adapter and context descriptor to Dart. |
| E-029 | S-017 | `lines 1467-1502` | Each project version row includes a nullable runtime version. |
| E-030 | S-018 | `lines 29-47` | The public contract specifies prepared checks, policy-only queries, status codes and export streams. |
| E-031 | S-018 | `lines 48-73` | Version reporting includes failed projects and named queries distinguish policy evidence from resolution. |
| E-032 | S-018 | `lines 86-95` | Starter and skill writes protect existing content and export has independent path protections. |
| E-033 | S-019 | `lines 3-15` | Schemas own shape and derived inventory changes require regeneration and review. |
| E-034 | S-020 | `lines 11-30` | Bootstrap rejects other templates before preparing writes. |
| E-035 | S-021 | `lines 8-15` | Preview installation uses Dart and Git. |
| E-036 | S-021 | `lines 36-41` | The first example embeds version 4. |
| E-037 | S-022 | `lines 34-39` | Current installed checks require a Dart-only installation. |
| E-038 | S-023 | `lines 35-41` | CI covers Ubuntu, macOS and Windows. |
| E-039 | S-024 | `lines 3-4` | Inspection assumes prepared projects and prohibits running project code. |
| E-040 | S-025 | `lines 765-799` | An admission freezes descriptors and cells while a session belongs to its issuing request. |
| E-041 | S-026 | `lines 90-120` | Inspection constructs one runtime and considers only the first sorted binding for early work. |
| E-042 | S-007 | `lines 77-99` | Runtime has no project dependencies and Dart has narrow integration grants. |
| E-043 | S-027 | `lines 3-10` | Export diagnostics carry their own version 6 identifier. |
| E-044 | S-028 | `lines 1-15` | The CLI exposes policy operations and export through the command grammar. |
| E-045 | S-010 | `lines 10-18` | Unconfirmed termination after two seconds prevents further launches. |
| E-046 | S-029 | `lines 19-23` | Final verification retains original routes and continues after individual failures. |
| E-047 | S-030 | `lines 2-5` | The trial selects Microsoft TypeScript revision 715a8bf8d11b6ffac48be74167ea8caefa09e7a7 and checks the archive digest before extracting tsc. |
| E-048 | S-031 | `lines 6-16` | The trial builds inside tsc with cgo and embedding disabled. |
| E-049 | S-032 | `lines 30-40` | The trial creates a program from the parsed configuration and iterates its source files. |
| E-050 | S-032 | `lines 81-90` | The prototype reads compiler-selected targets for import nodes and orders them by position. |
| E-051 | S-025 | `lines 628-643` | A direct named target requires both identity and dependency key, with optional entry evidence. |
| E-052 | S-033 | `line 3` | The standalone probe exercised 43 target lists on 55 files and missed bare require. |
| E-053 | S-033 | `lines 7-9` | A minimal launcher and adjacent executable ran from an extracted archive on macOS arm64. The trial excluded signing, other hosts and production performance. |
| E-054 | S-032 | `lines 23-30` | The trial passes the same input map to both hosts through a test filesystem. |
| E-055 | S-032 | `lines 63-78` | The prototype checks a function parameter for shadowing and reports other require calls as unknown. |
| E-056 | S-032 | `lines 59-62` | The client emits an unknown target for a computed import call. |
| E-057 | S-032 | `lines 51-57` | The trial joins path references to the containing directory and checks map membership without a named library identity. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Ship TypeScript as a peer of Dart in one Archway policy, inspection, graph and report. | S-001, E-001 | Internal division of adapter files. |
| R-002 | user_decision | Require every applicable Dart capability in the first TypeScript release, including mixed projects. Missing parity blocks release. | S-001, E-050, E-052 | Names of language-specific equivalents. |
| R-003 | user_decision | Use native TypeScript 7.1.2 in a separate Go process without Node.js or WASM. Distribute one platform archive with one user command. | S-001, E-047, E-048, E-049, E-053 | Archive name and private layout. |
| R-004 | user_decision | Cover prepared pnpm and npm installations including workspaces at launch. | S-001, E-002 | Internal separation of package readers. |
| R-005 | user_decision | Show the Dart integration on Archway’s own map and check Go independently until Go support exists. | S-001 | Go package subdivision. |
| R-006 | user_decision | Replace policy 4 and response 6 with policy 5 and response 7 together. Retain no legacy modes. | S-001, E-005, E-026, E-028 | Internal release organization. |
| R-007 | exclusion | Defer Yarn including Plug’n’Play, a Go language adapter, other compiler families and implicit framework runtime edges. | S-001, E-002 | Later adoption timing. |
| R-008 | repository_rule | Preserve prepared-only inspection, planned queries, detached decisions, route verification, bounded work, failure locality and existing Dart semantics. | E-004, E-006, E-007, E-008, E-009, E-010, E-011, E-012, E-039 | Scheduling within existing constraints. |
| R-009 | constraint | Keep development and maintenance proportional to demonstrated needs while preserving reliable command behavior. | S-001, E-004 | Private code organization. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Additional suppliers and Go self-inspection | R-005, R-009 | deferred | D-001, I-013 | Separate Go verification remains necessary until native support exists. |
| P-002 | Yarn and other installation layouts | R-004, R-007 | deferred | D-008 | New lock generations and virtual loaders require separate origin evidence. |
| P-003 | Compiler API drift | R-003, E-002 | absorbed | D-003, I-013 | Updating private compiler imports can require coordinated source and distribution changes. |
| P-004 | Large overlapping workspaces | E-002, R-008 | absorbed | D-006, D-004 | Repeated configuration adds startup work and large inputs can exceed explicit limits. |

## Decision Register

### D-001 — One composition boundary
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `dependency`, `negative_proof_fixture`
- Lock: CLI registers the existing Dart binding and a TypeScript binding written in Dart under the adapters subsystem. Capture both once for Policy Loading and Inspection. Plan owns permissions and Assessment judges one graph. Inspection coordinates suppliers, Execution schedules, Observations owns filesystem evidence and Runtime supervises processes without project imports. Only CLI imports the bindings. Give the new binding only consumed foundation and inspection exports. Keep compiler APIs, package readers and native handles out of shared owners. Private fixtures cannot add public formats, executables, pins or selectors. Enforce R-007 and reject unknown adapters at policy admission. A declared process link creates no source edge.
- Open: Internal source layout and narrow export names.
- Basis: R-001, R-005, R-007, R-008, R-009, E-006, E-013, E-014, E-015, E-016, E-042
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Reusing the binding seam keeps one decision for mixed repositories and avoids a language registry.

### D-002 — Detached project and name grammar
- Concerns: `source_of_truth`, `policy`, `recognition`
- Lock: Extend the closed project union with adapter typescript, id, nonempty package_roots and one repository-relative tsconfig file. Keep Dart fields unchanged. The TS format selects .ts, .tsx, .mts and .cts including declaration suffixes, package.json, npm, node and ts_lib namespaces and strict_modules. Plan takes only detached validated values. Extend its finite component grammar for TS names with ASCII letters, digits or hyphen initially and dots and underscores additionally within a component, optionally one @scope/ prefix. Preserve original case and admit no empty component. Keep Dart alphabet unchanged. Treat square brackets literally at shared path admission including globs, placement, collision checks and queries. Keep other portability and wildcard restrictions. Reject malformed selectors before evaluation. For ts_lib use keys accept only canonical lowercase names in the pinned compiler library catalog, with no package declarations or entry files. Compare an explicit library specifier by its canonical name and retain the literal separately. For npm keys compare exact scoped or unscoped bare package head including subpath use. The TS supplier owns a closed Node catalog derived from the standard official Node v26.15.0 Linux x64 distribution under default options. For each node:module builtinModules member strip one leading node: if present, then keep each bare and prefixed spelling accepted by isBuiltin. Map those spellings to node:<full name> preserving exact case and subpaths. Use these keys only for uses, with no declaration or entry file. Apply the detached catalog to selectors and specifiers without URI-head truncation. Relative paths, # aliases and mapped local spellings retain independent literal matching. A spelling never proves an installed target. Enforce active formats, original selector precedence and policy example consistency in Policy Loading and CLI.
- Open: Internal representation of validated options and grammar indexes.
- Basis: R-002, R-008, E-002, E-020, E-021, E-022, E-023, E-026, E-031, E-051, E-057
- Depends on: D-001
- Contract targets: `source_of_truth`, `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One grammar avoids disagreeing answers for planned and inspected paths.

### D-003 — Trusted compiler delivery
- Concerns: `owner`, `dependency`, `compatibility`, `negative_proof_fixture`
- Lock: Release engineering builds the private Go executable within the Microsoft TypeScript module at the E-047 revision without version overrides from authenticated source and locked toolchain and dependencies. Include matching standard libraries in the helper. Bind compiler revision, protocol, target and final helper digest to the trusted Archway build. Package both together for Linux x64, macOS arm64 and Windows x64. Authenticate the archive before installation and replace the distribution as a unit. The TS binding resolves a fixed private location from the real launcher or a prepared trusted development build with equivalent pins. Verify regular file, containment outside inspected inputs, target and digest before every launch. No project configuration, PATH, working directory or environment override selects a helper. No download, build, unpack or project script during inspection. Preserve Git installation for Dart and all policy-only operations. An unavailable or mismatched helper leaves TS inspection incomplete with recovery guidance and preserves independent work. Never require an installed Go or TS toolchain for users. Retain the existing external Dart SDK requirement for Dart inspection.
- Open: Signing machinery, filenames and target build layout.
- Basis: R-003, R-005, R-008, R-009, E-012, E-018, E-035, E-037, E-038, E-047, E-048, E-053
- Depends on: D-001
- Contract targets: `owner`, `dependency`, `compatibility`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A supervised executable returns compiler facts directly and avoids a C memory interface, a second Dart runtime startup and a version-specific Dart syntax tree decoder. Private compiler imports require coordinated rebuilds.

### D-004 — Supervised exchange
- Concerns: `temporal`, `state_data`, `recognition`
- Lock: Extend Runtime’s existing supervision with duplex framed streams while preserving single-input callers. Serialize TS children per invocation. Install cancellation, deadline and stream guards before sending input and keep draining stderr, stdout and exit independently. The binding checks length before allocation, closed message kind, protocol, compiler build, invocation, project, phase, sequence and applicable context and source identity. Serialize host callbacks with one outstanding request, flush each reply and prohibit recursive calls into the child. Per child allow 60 seconds including launch, 8 MiB per encoded frame, 4 MiB per file, 256 MiB total stdin, 128 MiB stdout, 64 KiB stderr, 200000 host probes and 100000 dependency positions. Bound retained admission responses by the same input budget per project. Require terminal coverage, closed input, clean exit and both output EOFs for success. On cancellation, mismatch, malformed or extra data, overflow or timeout stop issuance, reject late callbacks, terminate and drain, retain issued failures, mark affected work incomplete and apply Runtime’s cleanup deadline and launch ban after unconfirmed cleanup. Never retry or silently partition. Discard transport state on exit.
- Open: Wire encoding, chunking and backpressure inside the limits.
- Basis: R-003, R-008, E-009, E-018, E-019, E-045
- Depends on: D-003
- Contract targets: `temporal`, `state_data`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Bounded bidirectional communication supports compiler callbacks without a persistent service or an unbounded reply buffer.

### D-005 — Read-only compiler host
- Concerns: `owner`, `state_data`, `recognition`
- Lock: The binding supplies a virtual root, case rules and the same read-only filesystem interface for Go config and program hosts. Only embedded compiler resources bypass Dart. Translate validated virtual names to admitted prepared roots. Reject escapes, unapproved endpoints, writes, shell, network, extensions and unknown operations. Mediate file reads, kinds, directory entries, case, real paths and links through Observations. Disable content mapper execution in both hosts. Record refusal or failure on the affected proof before projecting a native false result so absence remains distinct. Retain every spelling, hop, missing candidate and failed route in the project journal. Keep bounded project-local admission responses for comparison until reconstruction finishes. Freshly observe repeated inputs before reuse and compare full bytes, ordered listings or typed results including role and route. Release copies on mismatch, cancellation or completion. Preserve independent final replay and diagnostic redaction. No project filesystem fallback in Go. The process boundary isolates failures without claiming an OS sandbox.
- Open: Virtual path encoding and storage within D-004 limits.
- Basis: R-003, R-008, E-010, E-012, E-039, E-046, E-049, E-054
- Depends on: D-001, D-003, D-004
- Contract targets: `owner`, `state_data`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: E-054 demonstrates host injection with a fixed map. The production boundary must additionally preserve lookup failures. Compiler lookups depend on earlier answers. Demand reads avoid copying entire installed trees and retain negative probes.

### D-006 — Project and configuration lifetime
- Concerns: `order`, `state_data`
- Lock: Inspection keeps the original sorted discovery, independent assignment, first-project preparation and recovery rules. TS opens inertly without early preparation. During admission run one short-lived compiler child per TS project to interpret its config, extends and reference closure through D-005. For each distinct effective config supply canonical config path, ordered reference paths, effective option digest and compiler version as detached descriptor. Derive the digest from deterministic normalized effective options. Retain original include routes and diagnose cycles, missing inputs, unsupported options and required plugins. Assessment issues context IDs and cells from validated descriptors and positive membership against independent inventory. Preserve exclusions, ambiguity, collisions and uncovered sources as explicit coverage outcomes. A file assigned once may need several contexts. Freeze all admissions before acquisition. For each admitted TS project reconstruct its contexts in a fresh child, comparing admission probes, descriptors and member sets before collecting facts. On divergence invalidate affected work. Never hold a child across the freeze. Drain and detach before retirement, release project state, then reconcile and verify original routes even on failure.
- Open: Descriptor field spelling and traversal internals within native ordering.
- Basis: R-002, R-008, E-007, E-017, E-040, E-041, E-049
- Depends on: D-001, D-002, D-005
- Contract targets: `order`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Reconstruction costs a second launch but bounds live compiler state independently of project count.

### D-007 — Compiler dependency semantics
- Concerns: `policy`, `recognition`
- Lock: Go uses the pinned compiler to parse, bind and resolve every admitted source in its effective context. Emit ordered occurrences for imports including side effects, re-exports, type imports, import equals, literal dynamic imports, CommonJS require and explicit triple-slash path, types and lib references. Classify static imports and re-exports as import and export, type query imports as import_type, dynamic calls as dynamic_import, external import equals and CommonJS calls as require, and triple-slash dependencies as reference. Set type_only for an explicitly type-only operand or an entirely type-only binding list, type queries and triple-slash types or lib references. Keep mixed and side-effect imports as value uses. Preserve type-only status, original spelling, UTF-16 ranges, repeats, selected mode and target, aliases and symlink paths. Use null branch for a single choice and distinguish actual conditional outcomes by context. All these relations participate in the graph. For a literal unshadowed CommonJS require use compiler resolution in require mode even if absent from the program import list. Ignore calls proved to refer to a local binding. Mark uncertain binding, computed operands, syntax damage, unsupported language behavior and unresolved targets incomplete at the affected site or file. Preserve independently established facts. Under strict_modules flag implementation scripts lacking module identity and noncanonical spellings defined as redundant relative segments or bare spellings of builtins proved under D-008. Allow legitimate ambient declarations. Keep Dart parts and Flutter semantics with Dart.
- Open: Compiler traversal and internal fact encoding.
- Basis: R-002, R-003, R-008, E-002, E-024, E-027, E-050, E-052, E-055, E-056
- Depends on: D-002, D-006, D-004
- Contract targets: `policy`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: E-055 explains the E-052 miss. Native binding and explicit lookup are required to distinguish that case from the uncertainty in E-056. Only compiler context can distinguish shadowing and condition-dependent targets for identical text.

### D-008 — Package identity and declarations
- Concerns: `policy`, `source_of_truth`
- Lock: The TypeScript binding in Dart joins the selected compiler path and original link route to physical owner, source and target manifests, workspace membership, dependency declaration and applicable lock entry. For prepared node_modules select one unambiguous owning workspace and manager by manifest, workspace metadata and lock. Support pnpm-lock.yaml schema 9 importers, packages and snapshots including peer variants, workspace links and pnpm-workspace.yaml, and package-lock.json schema 3 package paths including hoists and link targets. Check alias, effective constraint, override, name, installed version and matching origin evidence for registry, immutable Git revision, path and workspace cases. Resolve subpaths and demanded entry files against the selected instance. Preserve local ownership through aliases. Only an explicit lib reference proved to select embedded compiler bytes receives the canonical name as identity and ts_lib:<name> as dependency key. Implicit defaults create no occurrence. Follow package provenance for replacements and types directives including types="node". Require an accepted D-002 spelling and no competing compiler-selected target for builtin identity. A selected paths alias or package retains its local or package identity. Mere installation, ambient declarations and type shims neither prove nor override builtin identity. Unknown node: names, ambiguous selections and failures to establish selection stay unresolved. A bare name available only with the prefix follows ordinary resolution. Map dependencies, devDependencies, peerDependencies and optionalDependencies to snake case policy sections. Treat overrides as constraints only. Check demanded declarations even without uses. Inspection combines proof attempts. Conflicting, missing or unsupported demanded evidence yields localized unknowns, never inferred origin or automatic permission. Retain valid independent named or local evidence.
- Open: Reader decomposition and native metadata indexing.
- Basis: R-002, R-004, R-007, R-008, E-002, E-010, E-021, E-023, E-025, E-051, E-057
- Depends on: D-002, D-005, D-007
- Contract targets: `policy`, `source_of_truth`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The path-only check in E-057 cannot supply the required key in E-051. Compiler resolution establishes a target but cannot alone prove its origin or declaration.

### D-009 — Evidence and decisions
- Concerns: `atomicity`, `temporal`, `source_of_truth`
- Lock: Validate child records against issued cells, source bounds, ordered slots, terminal counts and native context before publication. The adapter completes fallible resolution, proof and attribution before Assessment jointly commits each fact and locus without intervening callbacks. Publish settled prefixes once in admission order, keep committed facts on later failure, discard invalid pending work and record incomplete coverage separately. No late mutation after detach. Preserve existing Execution bounds, repeat handling and failure precedence. Use one Plan for examples, planned queries and real targets. Assessment alone applies ownership, self checks, structure findings, direct and named rules, declaration and placement checks, entry restrictions, cycles, required paths and reachability with existing exception, uncertainty and witness semantics. Preserve proved violations beside incomplete work. Distinguish successful empty cells from unattempted or failed cells.
- Open: Staging layout and private validation types.
- Basis: R-001, R-002, R-008, E-008, E-009, E-010, E-040
- Depends on: D-006, D-007, D-008
- Contract targets: `atomicity`, `temporal`, `source_of_truth`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Partial evidence remains useful only if each public fact has its own validated identity.

### D-010 — One public cutover
- Concerns: `compatibility`, `migration_retirement`, `order`
- Lock: Apply R-006 across schemas, generators, admission, output, templates, examples and consumers in one release after both language suites and installed distribution evidence. Migrate existing Dart policies by changing the version alone. Reject old policies before inspection. Replace result readers together, including early errors and export diagnostics. Keep existing stream, status, ordering, compact and full semantics. Extend coverage by adapter with TS descriptors from D-006, relation data from D-007 and per-project compiler runtime version when known, null otherwise. Add init --template typescript with root package and tsconfig.json, retaining the Dart default and existing write protections. Keep policy-only validate, owner, node, subsystem, allows and graph export independent of installed helpers. Retain skill synchronization and export formats. Retire Dart-only gates and stale artifacts at the switch, revert the entire release set if inconsistent.
- Open: Diagnostic wording and release automation.
- Basis: R-001, R-002, R-006, E-003, E-026, E-028, E-029, E-030, E-031, E-032, E-033, E-034, E-036, E-043, E-044
- Depends on: D-001, D-002, D-009
- Contract targets: `compatibility`, `migration_retirement`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Closed project and result schemas require an explicit transition for every consumer.

## Impact Register

### I-001 — Public adapter allocation
- Action: supersede
- Surface: ADR-0012 in docs/adr/ADR-0012-isolate-bounded-execution.md and docs/adr/README.md
- Required by: D-001, D-003, D-006, D-005, D-004, D-009, D-010
- Resulting authority: D-001, D-003, D-006, D-005, D-004, D-009, D-010
- Contract requirement: Supersede ADR-0012 under D-001, D-003, D-006, D-005, D-004, D-009 and D-010 with the next stable decision. Record reciprocal catalog history, current owners and verification. Replace the inherited Dart-only composition, installation and version restrictions while retaining every unaffected allocation and lifetime constraint.

### I-002 — Self-inspection
- Action: update
- Surface: architecture.yaml
- Required by: D-001, D-010
- Resulting authority: D-001, D-010
- Contract requirement: Migrate the root policy, introduce ownership for the TS binding and update CLI grants, public entry points and examples. Keep Go outside Dart scope.

### I-003 — Policy contract
- Action: update
- Surface: contracts/json/policy.schema.json
- Required by: D-002, D-010
- Resulting authority: D-002, D-010
- Contract requirement: Own the new policy version and closed project shapes, selector, section, structure and path vocabulary.

### I-004 — Result contract
- Action: update
- Surface: contracts/json/public-result.schema.json
- Required by: D-006, D-007, D-009, D-010
- Resulting authority: D-006, D-007, D-009, D-010
- Contract requirement: Own the new result version, discriminated context coverage, diagnostics, relation labels and fact shape.

### I-005 — Export errors
- Action: update
- Surface: contracts/json/export-diagnostics.schema.json
- Required by: D-010
- Resulting authority: D-010
- Contract requirement: Move export error identity and dependent references with the public result.

### I-006 — Public semantics
- Action: update
- Surface: contracts/json/public-contract.md
- Required by: D-002, D-003, D-006, D-007, D-008, D-009, D-010
- Resulting authority: D-002, D-003, D-006, D-007, D-008, D-009, D-010
- Contract requirement: Publish commands, prerequisites, supported package and compiler boundaries, limitations, status and recovery behavior for CLI users.

### I-007 — Derived outputs
- Action: update
- Surface: tool/validation/generate_contracts.dart, tool/validation/generate_policy_path_pattern.dart and contracts/json/
- Required by: D-002, D-010
- Resulting authority: D-002, D-010
- Contract requirement: Regenerate schema projections, compiled versions and manifest from their owners. Align independent validators, oracles, fixture inventory and consumers and design revision.

### I-008 — CLI and starters
- Action: update
- Surface: lib/src/cli/ and lib/src/bootstrap/
- Required by: D-001, D-010
- Resulting authority: D-001, D-010
- Contract requirement: Switch composition, template admission, output and help together. Keep export based on policy grants.

### I-009 — Format consumers
- Action: update
- Surface: lib/src/core/plan/, lib/src/policy_loading/ and lib/src/core/assessment/
- Required by: D-002, D-009
- Resulting authority: D-002, D-009
- Contract requirement: Apply the extended detached vocabulary consistently to validation, queries, placement witnesses, declaration matching and assessment.

### I-010 — Inspection and publication
- Action: update
- Surface: lib/src/inspection/, lib/src/observations/ and lib/src/core/assessment/
- Required by: D-006, D-005, D-009
- Resulting authority: D-006, D-005, D-009
- Contract requirement: Extend admission, physical evidence and publication at their existing owners. Keep Dart preparation and work bounds intact.

### I-011 — Transport
- Action: update
- Surface: lib/src/runtime/
- Required by: D-004
- Resulting authority: D-004
- Contract requirement: Provide supervised duplex exchange under the existing process cleanup owner.

### I-012 — Language supplier
- Action: create
- Surface: lib/src/adapters/typescript/
- Required by: D-001, D-002, D-003, D-006, D-005, D-004, D-007, D-008
- Resulting authority: D-001, D-002, D-003, D-006, D-005, D-004, D-007, D-008
- Contract requirement: Create the binding, compiler protocol adaptation, language findings, workspace proof and recovery semantics.

### I-013 — Native compiler integration
- Action: create
- Surface: Private Go helper sources and build pins
- Required by: D-003, D-005, D-004, D-007
- Resulting authority: D-003, D-005, D-004, D-007
- Contract requirement: Own the compiler-facing code and versioned protocol at the supplier boundary. Bind release sources to exact revision and dependency checksums. Verify Go independently with dependency review, build, static checks and semantic tests.

### I-014 — Distribution evidence
- Action: update
- Surface: tool/ci/README.md and .github/workflows/dart-package.yml
- Required by: D-003, D-004, D-010
- Resulting authority: D-003, D-004, D-010
- Contract requirement: Separate the archive matrix and Go gates from the existing Git installation checks. Require independent installed lifecycle, integrity, cancellation and release parity evidence per host.

### I-015 — User entry point
- Action: update
- Surface: README.md
- Required by: D-003, D-010
- Resulting authority: D-003, D-010
- Contract requirement: Explain the single archive and retained Git route, prerequisites, version replacement and current executable examples.

### I-016 — Contributor guidance
- Action: update
- Surface: AGENTS.md, lib/src/cli/skill.dart and .agents/skills/archway/SKILL.md
- Required by: D-001, D-003, D-010
- Resulting authority: D-001, D-003, D-010
- Contract requirement: Align language scope, prepared-only self-check instructions and user guidance at their editable owners. Refresh the stamped skill from CLI.

### I-017 — Node builtin vocabulary
- Action: create
- Surface: Generated Node catalog in lib/src/adapters/typescript/ and its maintainer tooling
- Required by: D-002, D-008
- Resulting authority: D-002
- Contract requirement: Generate the pinned vocabulary once and on deliberate reference updates in isolated maintainer tooling with authenticated inputs and a clean environment. Check in the derived data to supply offline queries and checks from one format. Verify equivalence at release. No user setting, installation or Archway operation may invoke Node or load a project catalog.

## Assurance Register

### A-001 — Mixed product parity
- Verifies: R-001, R-002, D-001/form, D-001/owner, D-001/in_scope, D-009/source_of_truth
- Claim: Every shared policy decision has the same observable meaning for both languages.
- Failure: A valid mixed check drops TS violations or grants an artificial Dart to Go edge.
- Oracle: Translate a hand-labelled dependency graph into prepared Dart, TS and combined roots. Compare planned answers, actual facts, rule pointers, denials and witnesses with the expected graph for ownership, layer and entry boundaries, self, direct and transitive rules, cycles, required paths, reachability, declarations, exceptions and repeats. Remove an edge while preserving the grant and compare both exports.
- Proxy risk: A matching count hides a wrong witness.
- Evidence constraints: Use independent expected positives, negatives and uncertain cases for each rule including conflicting contexts. Require all applicable cases before release.
- Architecture seam: Plan through Assessment and CLI.

### A-002 — Composition and quarantine
- Verifies: R-005, R-007, D-001/out_of_scope, D-001/dependency, D-001/negative_proof_fixture, I-002
- Claim: Only production suppliers enter the public composition.
- Failure: A fixture grants a third language or the new binding disappears from the self-map.
- Oracle: Compare real imports and owners to root grants. Inspect the actual self-export for the TS binding and CLI grant. Try private IDs, fabricated formats and fake environment tools on every public entry and observe rejection without launching. Check Go independently for forbidden dependencies and project execution.
- Proxy risk: A declared grant cannot prove actual coverage.
- Evidence constraints: Use packaged commands and real repository imports alongside hostile fixtures outside production. Confirm no Go parsing claim.
- Architecture seam: Composition, root policy and separate Go checks.

### A-003 — Detached recognition
- Verifies: D-002/recognition, D-002/source_of_truth, D-002/policy, I-003, I-009
- Claim: One finite grammar controls all admission and placement.
- Failure: A bracket route changes glob semantics or a partial scope matches a package.
- Oracle: Compare schema, CLI, policy examples, ownership and placement to an independently enumerated valid and invalid corpus covering every D-002 component boundary, scoped repeated names, folded collisions, node subpaths, known and invented ts_lib names, malformed selectors, traversal and inactive formats. Compare failure precedence and ensure no project access throughout policy-only operations.
- Proxy risk: Generated validators can share a bug.
- Evidence constraints: Exercise planned missing files and actual targets, mismatched key and specifier, shadowed aliases and unchanged Dart negatives.
- Architecture seam: Plan and Policy Loading.

### A-004 — Installed delivery
- Verifies: R-003, D-003/owner, D-003/compatibility, D-003/dependency, I-013, I-014
- Claim: One download runs offline with a matched compiler.
- Failure: A clean install silently needs a global tool or a previous build.
- Oracle: On each D-003 host install the authenticated archive in a clean environment, run a TS check against known semantic results, replace the entire version, repeat without old files, then remove. Observe process tree, target identity, library reads and network throughout. Exercise Git and prepared development routes separately including missing helper.
- Proxy risk: Developer caches can hide dependencies.
- Evidence constraints: Use independent build provenance, Go tests and static analysis, clean machines without Node, Go or global TS, and a prepared SDK for Dart checks. Require installed evidence per target.
- Architecture seam: Release build through launch.

### A-005 — Executable trust
- Verifies: D-003/negative_proof_fixture
- Claim: Only trusted helper bytes may start.
- Failure: An adjacent modified binary runs or a project parameter selects an executable.
- Oracle: Substitute a same-size mutation, foreign target, link escape, partial update, project executable and forged path before each launch. Observe attempted executable paths throughout. Require refusal before untrusted execution and localized incomplete status, then successful independent Dart inspection.
- Proxy risk: A failing helper might already have run.
- Evidence constraints: Include trusted control, independent digest and process observation on stable entries. Reject invalid archive authenticity before installation.
- Architecture seam: Distribution to Runtime.

### A-006 — Context coverage
- Verifies: D-006/order, D-006/state_data, I-010
- Claim: Each qualifying file and config has independent evidence.
- Failure: A missing config, failed admission or exclusion yields a clean empty result.
- Oracle: Trace sorted discovery through retirement for two referenced configs sharing a source, one uncovered file and one unrelated project. Compare member pairs and coverage to independently listed files and native config expansion. Vary cycles, plugins, ambiguity, empty sets, missing files and reconstruction mismatch. Observe no acquisition before global freeze, no retained child across it and no work after detach.
- Proxy risk: Compiler output alone omits out-of-program sources.
- Evidence constraints: Include failed preparation and recovery, distinct assignments, duplicate descriptors, same source with different modes and late cancellation. Check both compact and full coverage against the expected cases.
- Architecture seam: Inspection and Assessment admissions.

### A-007 — Physical evidence
- Verifies: R-008, D-005/owner, D-005/recognition, D-005/state_data
- Claim: Every compiler lookup stays within approved evidence and is replayable.
- Failure: An absent file appears or a link changes but the check stays complete.
- Oracle: Trace actual host operations and Dart observations from admission through final replay. Change each kind of D-005 answer and link hop separately between phases and after acquisition, including two aliases to equal bytes, failures and directory results. Require affected incompleteness, continued independent replay, distinct diagnostics and release of retained copies. Exercise denied operations and inspect external effects throughout.
- Proxy risk: Identical final bytes hide route changes.
- Evidence constraints: Use real links, missing and inaccessible files, independent OS access observation, credential-bearing paths and plugin sentinels. Forbid raw secret output and project execution even on errors.
- Architecture seam: Virtual host to Observations.

### A-008 — Protocol limits
- Verifies: D-004/recognition, D-004/state_data, I-011
- Claim: All message and aggregate limits bound live work.
- Failure: A valid prefix allows an oversized frame or a stale reply into another project.
- Oracle: At each D-004 limit exercise below, equal and above independently. Inspect allocations before payload reads, counts, deadlines, pending requests and retained response sizes throughout. Reject unknown operations, bad identity, out-of-order, duplicate, truncated, trailing, missing terminal and over-limit data with bounded cleanup. Confirm exact-limit valid exchanges finish.
- Proxy risk: Timeout alone cannot detect excess allocation.
- Evidence constraints: Use controlled streams and real children including fragmented input, full pipes and overflow in either direction. Check legacy single-input behavior separately.
- Architecture seam: Runtime streams and binding decoder.

### A-009 — Interruption and cleanup
- Verifies: D-004/temporal
- Claim: No completion can restart a terminated exchange.
- Failure: Cancellation during a callback leaves a process alive or issues another read.
- Oracle: Inject interruption before launch, during spawn, blocked I/O, callback, terminal delivery, exit and cleanup. Trace all launches, writes, signal delivery, waiter settlement and retirement until late events settle. Require no new issuance after cancellation, no duplicate settlement and no launch after unconfirmed cleanup. Confirm fresh work after confirmed local failure without cancellation.
- Proxy risk: A clean parent exit can leave an orphan.
- Evidence constraints: Include crash, panic, hang, reentry, late spawn, delayed EOF and unconfirmed kill with independent process observation.
- Architecture seam: Runtime cancellation and inspection lifetime.

### A-010 — Native occurrence completeness
- Verifies: D-007/policy, D-007/recognition, I-012
- Claim: Every supported operand has the correct site, kind and outcome.
- Failure: A literal require disappears or an import resolves using the wrong mode.
- Oracle: For every D-007 class compare ordered occurrences and findings with manually annotated spans, spelling, type flags, mode and expected files plus native resolution traces. Include ordinary const m = require('../lib/db'), parameter and local shadowing, computed strings, type-only re-exports, TSX, MTS, CTS, declarations, emoji, comments, repeated literals, syntax faults, path aliases and conditional exports. Require exact known targets or explicit gaps and strict option on/off differences.
- Proxy risk: Two extractors can miss the same call.
- Evidence constraints: Include a dedicated known target for bare require, script and ambient controls and compiler version mismatch. Do not use the helper as the only oracle.
- Architecture seam: Compiler to TS binding.

### A-011 — Package identity
- Verifies: R-004, D-008/source_of_truth
- Claim: Only a proved instance acquires provenance.
- Failure: A hoisted, aliased or peer-specific dependency borrows another origin.
- Oracle: Prepare real pnpm and npm workspaces with independently recorded manifests, lock edges, link routes and selected entries. Compare D-008 origins and keys for each supported family. Mutate one input at a time including peer suffix, hoist, target version, revision, workspace link, missing lock and conflicting metadata. Check builtin conflicts under A-017. For an explicit lib="es2022" verify ts_lib:es2022 with the original span and no package entry, then substitute a package replacement, remove the target and omit the directive. Expect package proof, uncertainty and no occurrence respectively. Check types="node" against the selected type package. Require isolated unknowns with other cells intact.
- Proxy risk: Package spelling can agree across different installations.
- Evidence constraints: Exercise two versions and two contexts of one .d.ts target, correct and incorrect links, registry and local aliases and unsupported Yarn layouts. No package manager may run during check.
- Architecture seam: Adapter proof to Inspection.

### A-012 — Declaration enforcement
- Verifies: D-008/policy
- Claim: Declaration checks remain distinct from use checks.
- Failure: An override satisfies a missing direct dependency.
- Oracle: For each D-008 section compare declaration-only policies, unauthorized and unused packages, permitted uses with missing declarations, conflicting constraints and override-only entries against hand-derived owner and section decisions. Remove an irrelevant lock proof and verify unaffected findings.
- Proxy risk: Resolved imports omit unused declarations.
- Evidence constraints: Include malformed manifests, disabled demand, optional and peer cases and workspace roots for both managers.
- Architecture seam: Declaration publication to Assessment.

### A-013 — Commit boundary
- Verifies: D-009/atomicity, D-009/temporal
- Claim: Only complete fact and locus pairs become observable.
- Failure: A malformed later cell erases prior evidence or leaves half a repeat.
- Oracle: Force failure and reentry before and after validation, resolution, attribution, commit, drain and detach. Observe every publication and sink transition and compare to the exact ordered committed prefix at each point. Require no partial pair, no double commit, no post-retirement change and preserved violations with incomplete status.
- Proxy risk: Final equality misses temporary exposure.
- Evidence constraints: Vary settlement order, repeat slots, failed empty work, cancellation and independent successful projects. Inspect each transition without inserting calls inside the commit.
- Architecture seam: Assessment publication and session retirement.

### A-014 — Version retirement
- Verifies: R-006, D-010/migration_retirement, D-010/order, I-004, I-005, I-007
- Claim: All consumers switch coherently.
- Failure: An early error or generated example retains a prior version.
- Oracle: Compare every published schema identifier, generated projection, reader, starter, manifest and diagnostic against D-010 before and after the release boundary. Exercise old and mixed versions, malformed policy and usage errors. Require old policy rejection before opening, one current output version and no partial release even on failed assembly.
- Proxy risk: Internal version agreement can still publish obsolete bytes.
- Evidence constraints: Use independent schema and CLI consumers, stale artifact substitutions and clean release contents. Include export stderr and empty success streams.
- Architecture seam: Schema generation through distribution.

### A-015 — Command compatibility
- Verifies: D-010/compatibility, I-008, I-016
- Claim: Every documented entry point remains usable.
- Failure: The TS starter writes during dry-run or a query starts the helper.
- Oracle: Run the published examples and every D-010 command on clean, conflicting and linked routes. Compare filesystem effects, exit, streams, diagnostics, project ordering and known or null runtime versions to independent expectations including partial writes, edited skill, cancellations, unavailable compiler and default Dart. Verify compact and full reports and HTML and Mermaid grants.
- Proxy risk: Help text can mask a broken route.
- Evidence constraints: Include failed and unopened projects and a policy-only environment. Compare the stamped skill with its CLI source and contributor procedure with actual behavior.
- Architecture seam: CLI, Bootstrap and export.

### A-016 — Recurring work
- Verifies: R-009, D-006/order, D-004/temporal
- Claim: The integration preserves bounded acquisition and existing fast paths.
- Failure: Semantic parity hides repeated reads or a Dart slowdown.
- Oracle: For each runtime change and integration compare paired cold and warm source and installed startup, acquisition and end-to-end median, p95, spread and peak memory per workload under E-011. Count work outside timing by phase including launches, reads, transfer and replay. Require no compiler work on policy routes, no TS launches for Dart-only and at most one launch per admitted phase per TS project.
- Proxy risk: Isolated compiler timing misses transport and replay.
- Evidence constraints: Use identical prepared inputs, SDK, machine and mode, the recorded base for existing paths and a frozen first parity-capable build for later TS comparisons. Include small projects, wide workspaces and overlapping configs. Repeat inconclusive pairs and reject reproducible regressions.
- Architecture seam: Invocation and phase boundaries.

### A-017 — Builtin identity
- Verifies: R-003, D-002/recognition, D-002/source_of_truth, D-007/policy, D-008/policy, I-017
- Claim: Catalog membership and selected target determine builtin identity consistently.
- Failure: An ambient name becomes trusted, a subpath collapses to its parent or a package alias triggers a strict builtin finding.
- Oracle: Independently enumerate the D-002 reference distribution in a clean maintainer environment. Compare every accepted and rejected spelling and full canonical key with the detached vocabulary and planned queries. Inspect prepared examples for fs, node:fs, fs/promises, node:test, bare test and a fabricated node: name. Add and remove competing local paths, selected packages, ambient declarations and type shims independently. Require the D-008 identity or uncertainty and strict findings only for proved bare builtins with the option enabled.
- Proxy risk: Regenerating both expected answers and the catalog with one generator masks drift.
- Evidence constraints: Use a separate authenticated reference installation and independent API observations plus hand-labelled competing targets. Mutate one entry and require detection. Observe no Node launches throughout product operations.
- Architecture seam: TS supplier catalog through detached Plan and actual inspection.

### A-018 — Decision continuity
- Verifies: I-001
- Claim: The successor replaces exactly the authorized restrictions and preserves inherited obligations.
- Failure: Correct ownership links conceal a surviving Dart-only restriction or a dropped session lifetime rule.
- Oracle: At the transition read the accepted successor against each decision named by I-001 and the complete predecessor chain incorporated by ADR-0012. Trace every prior obligation to its retained meaning or its explicit replacement under I-001. Reject omissions, contradictory inherited clauses and unrelated changes. Check the predecessor status and successor link, the new record’s reciprocal history, current owners, enforcement and unique ordered catalog entries against the ADR lifecycle.
- Proxy risk: A valid catalog can point to a substantively wrong decision.
- Evidence constraints: Compare the original texts at the base revision with the published records and actual owner boundaries. Include independent controls that retain the old composition rule, drop cancellation drain or break one history link.
- Architecture seam: ADR catalog and normative decision text.

### A-019 — Published command reference
- Verifies: I-006
- Claim: The public reference states the complete supported behavior and recovery limits.
- Failure: A correct binary ships with guidance promising a complete check on an unsupported package layout.
- Oracle: At release read the published public contract against every decision cited by I-006. For each command compare its stated prerequisites, supported compiler and package cases, exclusions, failure outcomes, streams, statuses and recovery advice with the decision and independent command observations. Reject any missing, stale or conflicting obligation, including a suggestion that policy queries need the helper.
- Proxy risk: Passing examples exercise only documented cases.
- Evidence constraints: Derive required cases from the decisions before reading the reference. Include omitted workspace support and an incorrect result for an unavailable helper while keeping the executable unchanged.
- Architecture seam: Public command reference and CLI behavior.

### A-020 — Installation guidance
- Verifies: I-015
- Claim: The release README explains how to select and use each supported distribution.
- Failure: Correct Git examples hide the absence of archive instructions.
- Oracle: Compare the released README directly with D-003, D-010 and the shipped contents. Require both installation routes, their actual prerequisites and language coverage, the paired update boundary, version replacement and current runnable examples. Reject omissions or contradictions even when the remaining instructions work.
- Proxy risk: A successful installation by a maintainer can depend on undocumented steps.
- Evidence constraints: Read from a new user’s entry point and compare both routes with the clean environments in A-004. Include a Git-only README and an obsolete policy example as negative controls.
- Architecture seam: Release README and installed distributions.

## Stop Conditions

### H-001 — Compiler fidelity
- Trigger: A concrete counterexample to the host and resolution paths in D-005 and D-007 shows that the pinned compiler cannot expose a required binding, selected target or complete read-only host without running project code.
- Invalidates: D-003, D-005, D-007, A-010
- Resolution requires: Reopen compiler integration with the failing native case and a safe source of equivalent evidence.

### H-002 — Coverage or cost conflict
- Trigger: A supported project needs weaker replay, higher limits, a different lifetime or a new evidence category to preserve parity.
- Invalidates: D-006, D-004, D-008, D-009, A-016
- Resolution requires: Identify the missing proof or measured bound and resolve ownership, lifecycle and compatibility before changing the promise.

### H-003 — Distribution failure
- Trigger: Any target cannot authenticate and launch the paired archive offline or a consumer requires an old contract.
- Invalidates: D-003, D-010, I-014
- Resolution requires: Resolve the platform or migration conflict before publication. Do not silently reduce the supported matrix.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `SEAM_MIGRATION`, `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: supersede ADR-0012
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008, R-009
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009, D-010
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013, I-014, I-015, I-016, I-017
- Stops: H-001, H-002, H-003

## Diagrams

None: D-001 identifies the language boundary and D-004 through D-006 specify the two process lifetimes and callback order.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-003, D-005 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-002, D-008, D-009 |
| compatibility | closed | D-003, D-010 |
| order | closed | D-006, D-010 |
| policy | closed | D-002, D-007, D-008 |
| dependency | closed | D-001, D-003 |
| state_data | closed | D-006, D-005, D-004 |
| migration_retirement | closed | D-010 |
| temporal | closed | D-004, D-009 |
| atomicity | closed | D-009 |
| negative_proof_fixture | closed | D-001, D-003 |
| recognition | closed | D-002, D-005, D-004, D-007 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-003, D-005, A-001, A-004, A-007, R-001, E-015 |
| Ownership | pass | D-001, D-003, D-005, A-001, A-004, A-007 |
| Source-Of-Truth Singularity | pass | D-002, D-008, D-009, A-001, A-003, A-011, A-017 |
| Source-Truth Minimality | pass | D-002, D-008, D-009, A-001, A-003, A-011, R-001, E-016, A-017 |
| Boundary-Owned Policy | pass | D-002, D-007, D-008, A-003, A-010, A-012, A-017 |
| Dependency Direction | pass | D-001, D-003, A-002, A-004 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020 |
| Future Pressure | pass | P-001, P-002, P-003, P-004 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003 |
| Negative Proof And Fixture Quarantine | pass | D-001, D-003, A-002, A-005 |
| State/Data Ownership | pass | D-006, D-005, D-004, A-006, A-007, A-008 |
| Sequenced Migration And Retirement | pass | D-010, A-014 |
| Temporal Surface Closure | pass | D-004, D-009, A-009, A-013, A-016 |
| All-Or-Nothing Failure Boundary | pass | D-009, A-013 |
| Bounded Recognition Scope | pass | D-002, D-005, D-004, D-007, A-003, A-007, A-008, A-010, A-017 |

## Open Blockers

None
