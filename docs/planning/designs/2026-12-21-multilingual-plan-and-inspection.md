---
schema: architecture-design/v5
date: 2026-12-21
commit: 0997828554763b4e232316605ee0065dcd6a044c
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Multilingual Plan and Inspection

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Requested outcome and constraints |
| S-002 | repository | `AGENTS.md` | Operating envelope |
| S-003 | repository | `architecture.yaml` | Module boundaries and self-check scope |
| S-004 | repository | `docs/adr/README.md` | Decision succession |
| S-005 | repository | `docs/adr/ADR-0009-overlap-adapter-preparation.md` | Current binding, discovery and recovery |
| S-006 | repository | `docs/adr/ADR-0005-separate-acquisition-and-assessment.md` | Assignment barrier |
| S-007 | repository | `docs/adr/ADR-0002-recheck-original-inputs.md` | Replay obligations |
| S-008 | repository | `docs/adr/ADR-0003-bound-dart-acquisition.md` | Dart acquisition limits |
| S-009 | repository | `docs/adr/ADR-0004-share-plan-decisions.md` | Query parity |
| S-010 | repository | `lib/src/cli/cli.dart` | Composition |
| S-011 | repository | `lib/src/cli/invocation.dart` | Named argument admission |
| S-012 | repository | `lib/src/policy_loading/policy_admission.dart` | Template, project and placement admission |
| S-013 | repository | `lib/src/core/plan/policy_definition.dart` | Project and discovery profile |
| S-014 | repository | `lib/src/core/plan/project_format.dart` | Language vocabulary |
| S-015 | repository | `lib/src/core/plan/plan.dart` | Policy indexes and decisions |
| S-016 | repository | `lib/src/inspection/inspection_adapter_binding.dart` | Opening and preparation capabilities |
| S-017 | repository | `lib/src/inspection/corpus.dart` | Traversal and package probes |
| S-018 | repository | `lib/src/inspection/inspection.dart` | Check orchestration |
| S-019 | repository | `lib/src/core/assessment/project_evidence.dart` | Requests, sessions and cells |
| S-020 | repository | `lib/src/core/assessment/assessment.dart` | Assignment and graph |
| S-021 | repository | `lib/src/core/assessment/membership.dart` | Membership dispatch |
| S-022 | repository | `lib/src/core/assessment/placement.dart` | Placement indexing |
| S-023 | repository | `lib/src/core/assessment/forbidden_paths.dart` | Gap selection |
| S-024 | repository | `lib/src/core/assessment/source_coverage.dart` | Qualified source domains |
| S-025 | repository | `lib/src/observations/observed_inputs.dart` | Conflict and replay |
| S-026 | repository | `lib/src/adapters/dart/dart_adapter.dart` | Context and acquisition lifetime |
| S-027 | repository | `lib/src/adapters/dart/directives.dart` | Ordered batches |
| S-028 | repository | `lib/src/adapters/dart/target_resolver.dart` | Pending sharing |
| S-029 | repository | `lib/src/adapters/dart/packages.dart` | Decode reuse |
| S-030 | repository | `lib/src/adapters/dart/resources.dart` | Digest and inventory reuse |
| S-031 | repository | `lib/src/core/assessment/report.dart` | Compact and sorted results |
| S-032 | repository | `lib/src/cli/cli_output.dart` | Export and wire versions |
| S-033 | repository | `contracts/json/public-contract.md` | Visible version and status contract |
| S-034 | repository | `contracts/json/policy.schema.json` | Policy discriminator |
| S-035 | repository | `contracts/json/public-result.schema.json` | Project and context wire domain |
| S-036 | repository | `contracts/assignment/assignment_reference.dart` | Independent assignment limits |
| S-037 | repository | `test/inspection/adapter_boundary_test.dart` | Private second format |
| S-038 | repository | `test/parallel_inspection_test.dart` | Discovery comparison |
| S-039 | repository | `test/parallel_replay_test.dart` | Replay fault evidence |
| S-040 | prior_design | `docs/planning/designs/2026-12-02-packages-placement-and-occupancy.md` | Package separation pressure |
| S-041 | repository | `contracts/README.md` | Generated contract maintenance |
| S-042 | repository | `lib/src/policy_loading/policy_schema.dart` | Current version and project admission |
| S-043 | repository | `lib/src/runtime/runtime_process.dart` | Cancellation and launch guard |
| S-044 | repository | `test/dart_only_test.dart` | Dart-only regression boundary |
| S-045 | repository | `lib/src/bootstrap/bootstrap.dart` | Starter input |
| S-046 | repository | `lib/src/policy_loading/policy_loader.dart` | Empty-project warning |
| S-047 | repository | `tool/validation/generate_contracts.dart` | Projection and inventory ownership |
| S-048 | repository | `tool/installed_package_smoke.dart` | Installed command consumer |
| S-049 | repository | `README.md` | Runnable example |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-040 |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036, S-037, S-038, S-039, S-041, S-042, S-043, S-044, S-045, S-046, S-047, S-048, S-049 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 3-4` | Prepared inspection excludes installation, generation and project code execution. |
| E-002 | S-002 | `lines 14-23` | Compatibility decisions, one owner, a second implementation for registries and ADR procedure are required. |
| E-003 | S-003 | `lines 1-8` | The root selects one Dart project and limits scope to bin and lib. |
| E-004 | S-003 | `lines 29-82` | CLI composes the Dart adapter. Policy loading depends on Plan. Inspection has access to shared evidence and runtime. Assessment depends on Plan. |
| E-005 | S-004 | `lines 11-27` | Substantive replacement uses the next stable decision and reciprocal catalog history. |
| E-006 | S-005 | `lines 23-27` | CLI picks one format. Only inert opening qualifies for overlapping first-project preparation and both tasks precede admission. |
| E-007 | S-005 | `lines 36-38` | Parallel verification is independent of preparation. Failed deliveries require local recovery with incomplete status. |
| E-008 | S-006 | `lines 20-33` | Independent enumeration and frozen candidates precede assignment. An ambiguous source can still prove a violation. |
| E-009 | S-007 | `lines 19-33` | Verification keeps original routes and hops, continues after failures and provides no atomic snapshot. |
| E-010 | S-008 | `lines 18-31` | Dart overlaps eligible units, preserves directive and publication order, and settles issued work before retirement. |
| E-011 | S-009 | `lines 18-30` | Plan supplies verdicts and original pointers for queries and proved endpoints. |
| E-012 | S-010 | `lines 36-37` | Argument parsing is bound to Dart. |
| E-013 | S-010 | `lines 70-82` | CLI injects one Dart binding and awaits inspection without catching callback errors before rendering. |
| E-014 | S-010 | `lines 129-134` | Policy commands inject the same Dart format. |
| E-015 | S-011 | `lines 170-197` | Named query validation includes selector, literal and target path checks. |
| E-016 | S-012 | `lines 24-52` | Admission retains parsed templates by text and indexes projects by ID before constructing bindings. |
| E-017 | S-012 | `lines 85-115` | YAML decoding precedes format-specific schema admission and semantic checks. |
| E-018 | S-012 | `lines 603-628` | Package binding admission compares the selected project against one format. |
| E-019 | S-012 | `lines 1866-1892` | Collision claims use prepared addresses and the row’s binding-qualified address key. |
| E-020 | S-013 | `lines 113-124` | Project data holds an adapter string, immutable roots and a policy index. |
| E-021 | S-013 | `lines 307-326` | Package discovery already carries the selected project and its bindings. |
| E-022 | S-014 | `lines 57-70` | A format describes source extensions, main manifest, declaration sections, names and namespaces. |
| E-023 | S-014 | `lines 159-165` | Source selection uses final extension equality. Partial suffixes have a distinct possibility test. |
| E-024 | S-015 | `lines 25-55` | Plan owns global path, permission and structure data but takes a single format. |
| E-025 | S-015 | `lines 85-115` | Plan freezes collections and prepares path ownership, required declaration and entry-target indexes. |
| E-026 | S-015 | `lines 267-318` | Selected sections and declaration placement keys use the one format. |
| E-027 | S-016 | `lines 6-43` | One binding supplies the format, opener, versions, evidence code and optional preparation pair. |
| E-028 | S-017 | `lines 101-127` | Expected roots seed exact manifest purposes using the plan-wide basename. |
| E-029 | S-017 | `lines 275-281` | Active and pending traversal purposes use the same format. |
| E-030 | S-017 | `lines 386-406` | A matching directory entry triggers package preparation across the searching set before child traversal. |
| E-031 | S-017 | `lines 471-496` | Explicit unsupported files warn and recognized selected files receive source observations. |
| E-032 | S-017 | `lines 740-761` | New package endpoints take the global manifest name for every search. |
| E-033 | S-017 | `lines 912-948` | Detached traversal passes Plan to a worker and retries locally after delivery failure. |
| E-034 | S-018 | `lines 60-108` | One policy load precedes observation of the accepted policy, even on some unsuccessful loads. |
| E-035 | S-018 | `lines 109-159` | The first project by ID can prepare during detached discovery under the isolation and cancellation guards. |
| E-036 | S-018 | `lines 214-270` | One opened adapter admits sorted requests. Assignment precedes acquisition and retirement precedes observation merging. |
| E-037 | S-018 | `lines 272-354` | Conditional required files reuse membership until the monotone conflict qualification changes. |
| E-038 | S-018 | `lines 379-456` | Final replay precedes completion. Missing dependencies and unused reachability warnings require complete evidence. |
| E-039 | S-019 | `lines 135-159` | Every request takes the whole corpus file list as expected files. |
| E-040 | S-019 | `lines 492-510` | Session retirement detaches its callbacks before invoking cleanup. |
| E-041 | S-019 | `lines 553-627` | Colliding descriptors are quarantined. Membership indexes and repeated groups distinguish contexts and sources. |
| E-042 | S-020 | `lines 45-78` | Discovery examines all projects and unresolved project IDs take precedence over candidate count. |
| E-043 | S-020 | `lines 89-128` | Work coverage visits all evidence. Late discovery conflicts can implicate every project in a file assignment. |
| E-044 | S-020 | `lines 292-302` | Placement uses a single native alphabet. |
| E-045 | S-020 | `lines 1004-1023` | Occupancy conditionally prepares coverage using the plan format. |
| E-046 | S-020 | `lines 1727-1754` | One graph accumulates qualified evidence. File graph construction is conditional and conflicted projects are skipped. |
| E-047 | S-021 | `lines 214-246` | One join prepares coverage, conflict and profile indexes. |
| E-048 | S-021 | `lines 383-406` | Path dispatch selects membership profiles and candidate roots before recording members. |
| E-049 | S-022 | `lines 84-111` | Placement uses per-profile and per-binding indexes with a shared alphabet. |
| E-050 | S-023 | `lines 253-281` | Exact and partial suffix checks prune forbidden source selectors before gap dispatch. |
| E-051 | S-024 | `lines 223-264` | Coverage indexes completed domains, exclusions and gaps with conflict-qualified directory prunes. |
| E-052 | S-025 | `lines 140-158` | Recheck resets completion and records changed rows and refusals before claiming success. |
| E-053 | S-025 | `lines 500-540` | Failed replay stripes retry every original locally and retain the delivery failure. |
| E-054 | S-025 | `lines 650-677` | Collecting isolate-capable replay switches at 512 rows, uses up to eight workers and windows of 8192 rows with parent publication by index. |
| E-055 | S-026 | `lines 218-240` | Dart computes nonmembers against request expected files. |
| E-056 | S-026 | `lines 350-410` | Cells drain at context boundaries and serial barriers. A full window of 128 allows refill. |
| E-057 | S-026 | `lines 835-847` | The Dart adapter applies native root containment to the request list. |
| E-058 | S-027 | `lines 724-757` | Namespace work settles batches of at most 24 and invokes the returned publishers in order. |
| E-059 | S-028 | `lines 594-628` | Only pending requests with identical context, path key and provenance owner share a future. Removal precedes native entry. |
| E-060 | S-029 | `lines 32-47` | Successful Pub decodes are extraction-local and require fresh recorded text. |
| E-061 | S-030 | `lines 229-278` | Digest reuse keeps bounded private byte copies and checks fresh bytes. |
| E-062 | S-030 | `lines 301-333` | Inventory hashing compares current entries and bounds retained derivations. |
| E-063 | S-031 | `lines 33-49` | Compact inspection drops coverage, facts and input identity and groups failed assignments. |
| E-064 | S-031 | `lines 270-328` | Strictly increasing fact positions bypass sorting. Whole-value handling is confined to tied ranges. |
| E-065 | S-032 | `lines 17-43` | Explorer links project declared module grants. |
| E-066 | S-032 | `lines 223-232` | The envelope exposes one schema version and two Dart version fields. |
| E-067 | S-033 | `lines 29-60` | Policy 3 and response 5 have distinct versions. Incomplete checks retain violations. Named queries use policy evidence. |
| E-068 | S-034 | `lines 3-37` | The version and project adapter are fixed to 3 and Dart. |
| E-069 | S-035 | `lines 1120-1156` | Project rows require the Dart discriminator and Dart-specific descriptors. |
| E-070 | S-036 | `lines 2-15` | The reference counts distinct pairs after reading an already computed completeness flag. |
| E-071 | S-037 | `lines 31-53` | The alternative test vocabulary uses .unit, unit.meta and its own namespaces. |
| E-072 | S-038 | `lines 11-30` | The discovery comparison expects equivalent payloads even for incomplete checks with violations. |
| E-073 | S-039 | `lines 10-46` | Replay examples cover ordered failures, lost delivery and later changes. |
| E-074 | S-040 | `line 112` | The active placement design reserves concrete package codecs and host proof for later TypeScript support. |
| E-075 | S-041 | `lines 3-15` | Schemas own shape and generated inventory maintenance follows design changes. |
| E-076 | S-042 | `lines 10-77` | Root validation admits version 3 and supplies one format to shape checks. |
| E-077 | S-042 | `lines 432-449` | Project fields are closed and checked against the supplied adapter ID. |
| E-078 | S-043 | `lines 160-185` | Unconfirmed cleanup and cancellation restrict subsequent launches. |
| E-079 | S-044 | `lines 38-75` | The public route currently rejects a TypeScript template and project. |
| E-080 | S-026 | `lines 450-475` | Capacity release waits for the oldest cell and publishes a settled prefix before yielding. |
| E-081 | S-032 | `lines 191-221` | Inspection outcomes currently take one adapter and runtime version from the report. |
| E-082 | S-045 | `lines 158-161` | The starter writes an empty version 3 project list. |
| E-083 | S-046 | `lines 105-122` | An empty project and node set produces EMPTY_PLAN. |
| E-084 | S-047 | `lines 240-264` | The generator derives response constants, reference versions, schemas, policy patterns and then the manifest. |
| E-085 | S-048 | `lines 678-697` | Installed checks compare the exact versions object and schema version. |
| E-086 | S-048 | `lines 1293-1305` | Installed inspection prepares a version 3 policy with one project. |
| E-087 | S-048 | `lines 1455-1466` | The installed layered policy embeds version 3. |
| E-088 | S-049 | `lines 33-54` | The runnable example uses version 3 and a Dart project. |
| E-089 | S-035 | `lines 1460-1496` | The closed versions object requires global Dart keys. |
| E-090 | S-018 | `lines 458-505` | Complete checks offer ledger recheck through an uncaught callback before returning a report with scalar versions. |
| E-091 | S-031 | `lines 6-26` | Report carries single adapter and runtime versions. |
| E-092 | S-029 | `lines 47-65` | Successful folder spellings are keyed by configuration path, root and package. Only the first 1024 eligible keys with combined root and package length at most 1024 are retained. |
| E-093 | S-029 | `lines 67-110` | YAML and JSON each retain up to 16 paths with text length at most 32768. Exact text hits reuse the value. An eligible replacement at the same path can succeed at capacity. |
| E-094 | S-029 | `lines 852-876` | Lexical sharing requires no IOOverrides and a plain absolute POSIX configuration path of length at most 1024. The mapping needs a string root URI and a string or null package URI. Null maps to the empty string. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Make Plan and Inspection support independent language projects in one repository-wide policy, check, graph and report. The immediate deliverable is the shared boundary exercised with two implementations under private composition. | S-001, E-003, E-024, E-036, E-071 | Internal identifiers and file decomposition. |
| R-002 | user_decision | Preserve earlier optimizations across the multilingual refactor, including reuse, bounded concurrency, independent parallel replay and selective work. Do not move the work into another phase to hide a regression. | S-001, E-007, E-010, E-016, E-019, E-025, E-037, E-046, E-054, E-056, E-058, E-059, E-060, E-061, E-062, E-064, E-080, E-092, E-093, E-094 | Data structures and instrumentation within the recorded budgets. |
| R-003 | constraint | The Archway case combines Dart production files and the future TypeScript helper sources under common ownership. Keep declared process access distinct from actual source imports. | S-001, E-003, E-065 | Names of future modules and packaging. |
| R-004 | repository_rule | Keep queries available for planned paths, use the same permission decisions for inspection, and inspect prepared inputs without executing project code. Keep compiler state out of policy and assessment. | E-001, E-004, E-008, E-011, E-067 | Injection and storage mechanics. |
| R-005 | constraint | Limit assignment uncertainty to projects that can analyze the source. Retain independent violations and verify all original inputs even on incomplete checks. | S-001, E-008, E-009, E-042, E-043, E-067 | Diagnostic wording within existing contracts. |
| R-006 | repository_rule | Respect the current layer boundaries and catalog procedure. Production registration beyond Dart requires a real second implementation. | E-002, E-004, E-005, E-006 | Successor title and injection mechanics. |
| R-007 | exclusion | This first boundary excludes shipping a TypeScript frontend, Node transport, npm provenance, framework semantics, and production mixed configuration. Retain their integration constraints without claiming language support. | S-001, E-002, E-074, E-079 | Later adapter organization within this interface. |
| R-008 | user_decision | Replace the pre-release contract outright. Keep a single current policy and response without compatibility paths, conversions or transition instructions. | S-001, E-002, E-067, E-068, E-089 | Local organization of validators and generated derivatives. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Archway inspecting its own second adapter | R-003, E-003, E-065 | absorbed | D-001, D-008, A-001 | One declared process link still needs separate installed integration evidence. |
| P-002 | TypeScript 6 and 7, npm workspaces and Next.js | R-003, R-007, E-074 | deferred | D-002, D-003 | The later release needs an explicit repository-relative tsconfig per project, TS, TSX, MTS and CTS sources including declaration suffixes, literal bracket paths, npm scoped names, node builtins and package.json sections. It must prove workspace origin against the selected target, link and prepared npm lock v3. Compiler facts cover explicit imports, exports, literal dynamic imports and type-only use. Framework runtime edges remain outside that promise. |
| P-003 | Compiler version divergence and worker resources | R-007, E-001, E-027, E-078 | deferred | D-005, D-009 | Evaluate separately installed trusted tooling for each compiler family against prepared project metadata. Budget a supervised process per configuration with bounded reads through Dart and staged facts. Compare startup cost, memory and platform support before choosing a compiler bridge. Unsupported configurations must remain visible as incomplete. |
| P-004 | Premature extensibility and fixture leakage | R-006, E-002, E-071 | rejected | D-001, D-009 | Another production format requires explicit CLI integration. |
| P-005 | Large overlapping scopes and pending reads | R-002, E-037, E-059 | absorbed | D-003, D-004, D-007, D-008 | Format views retain file references and same-language candidates still require independent evidence. |

## Decision Register

### D-001 — One composition boundary
- Concerns: `form`, `owner`, `in_scope`, `out_of_scope`, `dependency`, `negative_proof_fixture`
- Lock: Change shared behavior at the existing CLI, Plan and Inspection boundaries. CLI composition supplies each binding once by its format identity. Policy loading receives immutable vocabulary alone. Inspection receives the corresponding openers. Keep the existing public Dart selection and exercise a real Dart binding alongside the private alternate binding only through test injection. Never accept test IDs from public commands, environment or discovery. A binding supplies its own label, repeat diagnostic and adapter version. Plan remains pure data transferable to detached discovery. No factory, closure over runtime, compiler handle or file access belongs in Plan. Assessment continues to depend only on Plan. Apply R-007 to this handoff.
- Open: How to inject the private composition and organize code within the current modules.
- Basis: R-001, R-003, R-004, R-006, R-007, E-004, E-012, E-013, E-014, E-027, E-033, E-071
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `dependency`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A single composition avoids divergent command defaults and keeps the existing isolate route usable.

### D-002 — One format authority per project
- Concerns: `source_of_truth`, `recognition`, `policy`, `state_data`
- Lock: Decode the accepted policy bytes once. Preserve version, hash, declaration order and pointers. Reject duplicate binding IDs at composition. Bind each project to its immutable format, derive its adapter ID and retain its own roots and original index. Reject unknown adapters, duplicate project IDs and ambiguous distinct format claims on a final extension or namespace before publishing a plan. Attribute collisions to the later conflicting project adapter and duplicate IDs to the later ID. Repeated use of one format is valid. Derive immutable lookup by project ID, final extension to ordered eligible projects and namespace to active format once per Plan. Reuse admission indexes where possible. No file by project matrix. Exact eligibility uses the case-sensitive last extension. Partial gap recognition uses the separate suffix possibility rule. Select named vocabulary by active namespace and select declaration sections and package keys by the bound project. Reject unknown fields, malformed names and unsupported keys at that boundary. CLI checks option and operand grammar and normalizes repository paths before loading. After successful loading, validate the dependency selector and original specifier with the active format for its namespace before decision. Policy failure therefore precedes a format-specific argument error. Invalid arguments give usage errors and invalid policy or examples give policy errors at original pointers. Never fall back to an installed inactive format. Keep templates shared per text through admission, then release that lookup. Keep path ownership, entry demand and declaration indexes per Plan and release them with it.
- Open: Index representation and local normalization code.
- Basis: R-001, R-002, R-004, R-006, E-015, E-016, E-017, E-018, E-020, E-022, E-023, E-024, E-025, E-026, E-076, E-077
- Depends on: D-001
- Contract targets: `source_of_truth`, `recognition`, `policy`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: An extension can exclude an impossible project but cannot establish membership. Global synthetic manifest or name grammar would lose project identity.

### D-003 — Single discovery and projected requests
- Concerns: `owner`, `order`, `state_data`
- Lock: Inspection enumerates global scope once independently of compilers, with the existing local retry exception. Use the active extension union for global source purposes, link qualification, explicit unsupported warnings and global gap tests. Respect exclusions and admission before recording each source once. Preserve sorted corpus order, completed scopes, refusals, prunes and physical gaps. For each profile seed exact expected endpoints and schedule additional candidates only for that profile’s own manifest in the directory inventory before visiting children. Reuse directory observations across purposes. From the frozen corpus derive stable read-only file references per format in one pass, reusing the original list for one format. Each project receives the same view as its format peers, even with overlapping roots. No root or compiler filter before this projection. Pass only applicable declaration, main, structural and entry demands. Strict library checking belongs to Dart. Keep the corpus for global assessment and release views after the check.
- Open: Representation of shared lists and directory dispatch.
- Basis: R-001, R-002, E-021, E-028, E-029, E-030, E-031, E-032, E-039, E-055, E-057
- Depends on: D-002
- Contract targets: `owner`, `order`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A global file list in every request creates false nonmembers. Rewalking for each project multiplies reads and can produce incompatible directory evidence.

### D-004 — Project-local structure and global occupancy
- Concerns: `policy`, `state_data`
- Lock: Keep one ownership relation for all sources. Select main manifests, native names, declarations, membership rows, placement and profile-bound forbidden branches through the profile or binding project. Restrict source witnesses and exact source gaps to that format. Propagate unresolved directory gaps to every intersecting domain unless excluded or safely pruned. Main-file evidence is independent of source suffix. Global node and original-owns occupancy and unqualified forbidden paths use all active formats. Preserve exact-selector pruning, original owner indexes and binding-qualified prepared collision keys. Prepare coverage, profile dispatch and placement indexes only for demanded domains and reuse across rows of the same assessment batch. Reuse conditional membership for final assessment while qualifications hold. If required-target observations grow the changed-input or conflicted-project set, refresh qualification and requalify dependent obligations before consuming them. Retire all such derivations with the batch.
- Open: Shared base index with filtered queries or equivalent bounded views.
- Basis: R-002, R-005, E-019, E-037, E-044, E-045, E-047, E-048, E-049, E-050, E-051, E-074
- Depends on: D-003
- Contract targets: `policy`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A neighboring package or source of another language cannot fill a missing profile obligation. Global owners still span languages.

### D-005 — Preparation, admission and release
- Concerns: `owner`, `temporal`, `order`, `state_data`
- Lock: Inspection owns the invocation runtime, the opening result per used binding and the ordered sessions. Process projects in comparePlanText ID order. Only the first overall project may prepare during discovery, even if later found empty. Require existing isolation, uncancelled runtime, inert early opening and paired preparation capability. Never skip to a later binding for overlap. Await both tasks including recovery before admitting. Otherwise open on first use after discovery. Admit even an empty view for configuration and manifest evidence. Capture runtime identity per project. A single opener’s explicit operational failure affects that binding’s projects only. Project failure yields incomplete evidence for that project with original observations. Do not infer binding failure from it. A binding with no eligible early preparation opens only after discovery. Freeze all admissions before single assignment, then acquire sessions in order. Stage any already detached evidence until acquisition. For an operational discovery failure retain observed files and gaps, continue independent work and qualify missing evidence as unknown. On cancellation stop scheduling new native work, drain issued work and retain failed or unattempted coverage for unfinished projects. Preserve the invocation launch guard after unconfirmed termination. The adapter releases untransferred resources. In finally, discard outstanding preparation and independently retire every returned session once, detaching before callbacks. Record operational cleanup failures without skipping other releases. Propagate unexpected errors after cleanup. Release openers with the check. No reentrant callback can restart a retired session or publish staged work out of order.
- Open: Local control flow, error wrappers and ownership transfer representation.
- Basis: R-001, R-002, R-005, E-006, E-027, E-034, E-035, E-036, E-040, E-072, E-078, E-081
- Depends on: D-003
- Contract targets: `owner`, `temporal`, `order`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: One opened binding preserves preparation reuse. Sessions keep project-specific compiler state separate. Opening everything up front adds work during cancellation.

### D-006 — Assignment and fact qualification
- Concerns: `policy`, `recognition`, `negative_proof_fixture`
- Lock: Use D-002 eligibility at initial discovery, later conflict qualification, membership work counts and failed assignment attribution. Validate project and context identity and source membership against the request before indexing. Quarantine incompatible descriptors and foreign cells, mark affected discovery incomplete and preserve independent evidence. Deduplicate candidate pairs by project and context while retaining repeated cells for agreement checks. Missing evidence or incomplete discovery from any eligible project gives failed assignment. Otherwise zero, one or multiple distinct pairs give missing, assigned or ambiguous respectively. A collection conflict adds only eligible affected project IDs to the sorted unresolved set and downgrades assignment to failed without choosing a new winner. Recorded work cannot become complete under failed assignment. Before repeated reconciliation and graph use, reject facts outside their admitted source and context, report affected work incomplete, withhold dissent and exclude conflicted suppliers. Keep independently qualified edges despite assignment uncertainty. Apply source eligibility only to the source. A proved target retains global local or named permission semantics regardless of extension.
- Open: Membership lookup and validation implementation.
- Basis: R-001, R-003, R-005, E-008, E-011, E-041, E-042, E-043, E-046, E-070
- Depends on: D-005
- Contract targets: `policy`, `recognition`, `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: All-project loops spread unrelated failures. Picking a first matching root would silently erase legitimate overlap.

### D-007 — Preserve Dart acquisition budgets
- Concerns: `temporal`, `state_data`
- Lock: Leave bounded acquisition with the Dart session in its original contexts. Preserve the window, refill, serial barriers and namespace batch bounds in E-056, E-058 and E-080, including deferred lazy access, ordered publication and draining on every exit. Preserve eligible shared pending target, root, folder and metadata reads under the original context, request key and provenance owner. Seal before native callbacks including failure. Reentrant or later requests reacquire. Keep per-operand checks and original routes. Keep both Pub optimizations local to one project extraction. Reuse successful immutable decodes only after freshly recording identical text at the same path. Apply E-093 independently per encoding in UTF-16 code units. Replace an existing entry only on a successful eligible decode. Reuse only non-null lexical folder spellings under both E-094 admission and E-092 retention with the same length unit. Neither cache evicts to admit overflow. Never substitute lexical reuse for fresh physical evidence. Release both at extraction end. Preserve bounded digest and directory reuse only on full fresh equality within existing lifetimes and limits. Never share derived compiler data across adapters or retain it after its owning operation. Keep the ordinary digest limits of 64 entries and 4 MiB, manifest limits of 32 entries and 128 KiB and inventory limits of 128 directories and 8192 children. No substitution of repeated serial work in preparation, acquisition, assessment or replay.
- Open: Scheduling primitives within the existing capacity, ordering and freshness constraints.
- Basis: R-002, R-005, E-010, E-056, E-058, E-059, E-060, E-061, E-062, E-080, E-092, E-093, E-094
- Depends on: D-005
- Contract targets: `temporal`, `state_data`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Moving concurrency into project dispatch would bypass per-context barriers and multiply state.

### D-008 — One ledger, graph and completion boundary
- Concerns: `atomicity`, `temporal`, `source_of_truth`
- Lock: Merge original observations in recorded project order after retirement into one check ledger including failed suppliers. Apply D-004 and D-006 before graph projection. Reuse assigned owners and Plan verdicts. Build the shared file graph only when demanded by cycles, structure or reachability. Feed all surviving facts through the same graph decisions. Export remains a projection of grants. A declared launch permission never creates a compiler edge. Preserve ordered fact fast paths, whole-value handling only for ties and compact grouping after qualification. Independently replay all original routes and hops, retaining duplicate supplier attribution and continuing after failures. Preserve E-054 eligibility, worker and window limits independent of early preparation. Only the parent applies results in recorded order. Retry lost discovery locally and lost replay stripes locally in full against unchanged inputs, retaining infrastructure failure and any observed changes. Replay-only changes report input change without retroactively selecting contexts. Before exposing a complete report or the checked-input callback, require successful replay, no cancellation, blocking diagnostics or unknowns, all files assigned and fully analyzed and all projects complete. Only then include completion-dependent absence findings and unmatched warnings. Otherwise report incomplete with retained violations after successful plan load. Preserve pre-admission errors and existing status precedence. Freeze all findings, metadata and status before exposing the successful result to any callback. This commits the report. Offer the recheck function once to a supplied onCheckedInputs callback for a complete check. If the callback throws synchronously, propagate that exception unchanged through Inspection and CLI without retry, rollback, report return or CLI rendering. Rechecks use the original ledger afresh without changing the committed report.
- Open: Scheduling and report representation within the established wire behavior.
- Basis: R-001, R-002, R-003, R-004, R-005, E-007, E-009, E-011, E-013, E-033, E-038, E-046, E-052, E-053, E-054, E-063, E-064, E-065, E-067, E-073, E-090
- Depends on: D-004, D-006, D-007
- Contract targets: `atomicity`, `temporal`, `source_of_truth`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Partial evidence can prove a denial. It cannot prove absence. Splitting ledgers loses cross-project input conflicts.

### D-009 — One current public contract
- Concerns: `compatibility`, `migration_retirement`, `order`
- Lock: Replace both closed contracts in a single publication. Policy 4 alone requires at least one explicit project. Retain the root and project keys with Dart as the only public adapter for this scope. Reject other integer versions at /version and an empty list at /projects before opening. Remove the zero-project check path and EMPTY_PLAN warning. Init emits an explicit app project rooted at ./ with empty scope, exclusions, subsystems and nodes. Response schema 6 alone covers all JSON including early errors and export diagnostics. Keep plain help and version text. The closed tool_versions object contains archway and projects. For check with an accepted Plan, emit exactly one row per declared project in comparePlanText ID order, even after discovery or opening failure. Each closed row requires project_id, a nonempty adapter_version string from the selected binding and runtime_version, a nonempty string if reliably identified during admission even on failure, otherwise null. Freeze those rows once into Report from preserved evidence after retirement. Include failed, cancelled and unopened projects. All other cases use an empty array. Keep the same metadata in compact and full results, outside coverage. No version-only runtime probes. Keep status and exit semantics. Derive contracts and align admission, producers and consumers before exposing this single state. Remove the scalar metadata path and earlier readers and writers in the same change. Reject split publication.
- Open: Internal representations and change grouping inside the single publication.
- Basis: R-006, R-008, E-005, E-006, E-066, E-067, E-068, E-069, E-075, E-076, E-077, E-079, E-081, E-082, E-083, E-084, E-085, E-086, E-087, E-088, E-089, E-090, E-091
- Depends on: D-001, D-008
- Contract targets: `compatibility`, `migration_retirement`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: An explicit target for every policy closes the unchecked empty selection with one shared validation rule. Even query-only policies pay for one declaration. Project identity survives partial work and cannot be represented by a global SDK value.

## Impact Register

### I-001 — Adapter selection decision
- Action: supersede
- Surface: ADR-0009 in docs/adr/ADR-0009-overlap-adapter-preparation.md and docs/adr/README.md
- Required by: D-001, D-005, D-008
- Resulting authority: D-001, D-005, D-008
- Contract requirement: Supersede ADR-0009 under D-001, D-005 and D-008. Record the next stable successor with reciprocal history and current owners in the catalog. Explain selection, overlap and recovery together. Preserve independent replay and the existing acquisition and permission ADRs.

### I-002 — Policy shape
- Action: update
- Surface: contracts/json/policy.schema.json
- Required by: D-002, D-009
- Resulting authority: D-009
- Contract requirement: Own the policy ID, discriminator, project minimum and public vocabulary. Align policy loading and remove unreachable empty admission behavior.

### I-003 — Result shape
- Action: update
- Surface: contracts/json/public-result.schema.json
- Required by: D-009
- Resulting authority: D-009
- Contract requirement: Own the response ID, discriminator and closed metadata including required row types. Retain Dart-specific public project descriptors. Align Report and every outcome producer and reader.

### I-004 — CLI semantics
- Action: update
- Surface: contracts/json/public-contract.md
- Required by: D-002, D-009
- Resulting authority: D-002, D-009
- Contract requirement: Describe explicit projects, query validation precedence and check metadata availability across detail and failure modes. Keep version numbers generated.

### I-005 — Derived contract surfaces
- Action: update
- Surface: tool/validation/generate_contracts.dart outputs and contracts/manifest.json
- Required by: D-009
- Resulting authority: D-009
- Contract requirement: Project the owning schemas into response_version.g.dart, export-diagnostics.schema.json, reference versions, result constraints and policy path patterns. Update design_revision and derive the receipt from final bytes.

### I-006 — Self-check
- Action: update
- Surface: architecture.yaml
- Required by: D-009
- Resulting authority: D-009
- Contract requirement: Use the single current policy version. Keep scope, ownership, contracts and grants unchanged.

### I-007 — Starter
- Action: update
- Surface: lib/src/bootstrap/bootstrap.dart
- Required by: D-009
- Resulting authority: D-009
- Contract requirement: Emit the same explicit current policy in preview and creation. Keep the generated project independent of detected tooling.

### I-008 — First example
- Action: update
- Surface: README.md
- Required by: D-009
- Resulting authority: D-009
- Contract requirement: Keep the runnable example aligned with the policy schema and explain the prepared-project prerequisite for checking a starter.

### I-009 — Conformance corpus
- Action: update
- Surface: contracts/json/fixture-index.json, indexed fixtures, contract readers, test/ and tool/installed_package_smoke.dart
- Required by: D-009
- Resulting authority: D-009
- Contract requirement: Align embedded policies, envelope expectations, strict decoders, hashes and negative witnesses. Replace the successful zero-project example with an explicit prepared project with empty scope. Keep the installed consumer independent.

### I-010 — Assignment reference
- Action: update
- Surface: contracts/assignment/assignment_reference.dart
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Derive expected eligibility, completeness and conflicts from raw per-project cases independently of production filtering. Keep this reference outside production.

### I-011 — Project format boundary
- Action: update
- Surface: lib/src/cli/, lib/src/policy_loading/ and lib/src/core/plan/
- Required by: D-001, D-002
- Resulting authority: D-001, D-002
- Contract requirement: Replace global format authority across argument parsing, policy admission, project data and Plan decisions. Retire single-format entry points and update their direct callers together.

### I-012 — Inspection boundary
- Action: update
- Surface: lib/src/inspection/, lib/src/core/assessment/ and lib/src/adapters/dart/
- Required by: D-003, D-004, D-005, D-006, D-007, D-008
- Resulting authority: D-003, D-004, D-005, D-006, D-007, D-008
- Contract requirement: Align corpus, requests, sessions, qualification, assessment and Dart consumers to the per-project boundary in one graph. Keep observation replay with its existing owner. Remove the whole-corpus request assumption.

## Assurance Register

### A-001 — One mixed check
- Verifies: R-001, R-003, R-004, D-001/owner, D-008/source_of_truth, I-012
- Claim: Both formats contribute to one permission decision space.
- Failure: Separate runs miss a cross-format denial or manufacture a process import.
- Oracle: From one policy with a shared owner and two other modules, query planned paths without files, inspect real Dart and alternate files together, and export grants. Compare original owners, pointers, verdicts and combined report to hand-derived edges. Supply a proved cross-format local target, then remove its fact while retaining the grant. Only the observed dependency disappears.
- Proxy risk: Two passing language checks can hide a broken join.
- Evidence constraints: Use real shared admission through assessment and one invocation. Supply the cross-format fact privately. Never claim compiler support for a process edge.
- Architecture seam: CLI composition to Plan, Inspection and grant export.

### A-002 — Production isolation
- Verifies: R-006, R-007, D-001/dependency, D-001/negative_proof_fixture, I-011
- Claim: Only the CLI chooses a production binding.
- Failure: An injected format becomes publicly available or policy starts compiler work.
- Oracle: Trace actual module dependencies, load a private mixed policy and then submit the same policy, alternate template and unsupported TypeScript ID to public routes with misleading environment and files. Require rejection before opening. For valid public policy-only calls observe zero native project work throughout.
- Proxy risk: An absent executable can mask an attempted launch.
- Evidence constraints: Inspect dependency resolution against the root grants and all opening, launch and project I/O events, including early failures. Exercise detached discovery with pure Plan data.
- Architecture seam: CLI injection and module boundaries.

### A-003 — Vocabulary and admission
- Verifies: D-002/recognition, D-002/policy, D-002/source_of_truth, I-002
- Claim: Only the active vocabulary can admit a selection.
- Failure: A dormant namespace, duplicate identity, conflicting extension or foreign key passes.
- Oracle: Vary each D-002 collision and invalid shape independently beside valid repeated projects, overlapping roots, equal basenames, mixed case and partial suffixes. Compare accepted identities, section selection, hash, pointers and exact query and example outcomes against authored inputs. Require composition errors before loading and policy errors before opening.
- Proxy risk: A check-only assertion misses planned queries.
- Evidence constraints: Exercise real schema and loader for public inputs and private selection for alternate formats. Use literal and parsed URI counterexamples with correct and incorrect keys and an invalid policy in the same invocation.
- Architecture seam: Argument parsing, policy admission and Plan lookup.

### A-004 — Admission and Plan reuse
- Verifies: R-002, D-002/state_data
- Claim: Index work scales with distinct vocabulary, projects and templates.
- Failure: Every query or file rebuilds global derivatives.
- Oracle: Count construction and lookups from byte admission through repeated permission, ownership, entry and declaration decisions and Plan release. Require one decode, one parse per distinct template and one build per applicable D-002 index. Vary files, projects and repeated rows independently. Require no Cartesian allocation or retained cross-load state.
- Proxy risk: Equal verdicts conceal rescans.
- Evidence constraints: Include unsuccessful loads and interleaved loads with identical IDs but different vocabulary. Count materialized entries and actual traversals throughout.
- Architecture seam: Policy admission and Plan lifetime.

### A-005 — Discovery cost
- Verifies: D-003/owner, D-003/state_data
- Claim: A single corpus supplies stable format views.
- Failure: Each project walks the repository or copies the entire corpus.
- Oracle: With identical and overlapping roots count visits, directory observations, source recordings and references from enumeration through final admission. Adding same-format projects must add no traversal, file projection or per-project list copy. Require the original sequence for one format and at most one partition pass otherwise.
- Proxy risk: Unique logical filenames hide repeated reads.
- Evidence constraints: Separate discovery work from native membership, replay and explicit recovery. Inspect storage and traversal events including temporary copies.
- Architecture seam: Corpus acquisition and request delivery.

### A-006 — Domain selection
- Verifies: D-003/order, D-004/policy
- Claim: Each request contains the complete appropriate source and manifest domain.
- Failure: A foreign manifest seeds a candidate or another language fills a missing obligation.
- Oracle: Interleave both manifests, disjoint suffixes, links, gaps, exclusions and unsupported explicit files. Compare ordered request contents, probe timing before child visits, facts, warnings, unknowns and occupancy against independently enumerated domains. Remove the sole matching source and swap manifests. Require global occupancy to persist where a local witness disappears.
- Proxy risk: Final file counts hide route and purpose errors.
- Evidence constraints: Cover vacant views, outside-root sources, exact and partial forbidden selectors, directory uncertainty, declaration and entry demands and original owns indexes.
- Architecture seam: Directory inventory through qualification and structure findings.

### A-007 — Selective structure work
- Verifies: R-002, D-004/state_data
- Claim: Structure preparation follows demand and qualification changes.
- Failure: Unrequested profiles are solved or stale membership survives a changed required input.
- Oracle: Measure coverage, dispatch, prepared address comparisons, placement and membership construction through conditional and final assessment. Demand none, one and overlapping profiles. Require no unused work, one preparation per demanded domain and batch, unchanged membership reuse and renewed affected verdicts on growth of either D-004 conflict set.
- Proxy risk: A stable final status can hide rebuilding or stale intermediate answers.
- Evidence constraints: Count actual builds and row visits with repeated obligations, equal native names under distinct binding keys, changed and unchanged original inputs. Compare results to independently expanded cases.
- Architecture seam: Admission collision checks and conditional to final assessment.

### A-008 — First-project overlap
- Verifies: R-002, D-005/order
- Claim: Only eligible first-project preparation overlaps discovery.
- Failure: The scheduler waits unnecessarily, skips an empty first project or admits before recovery.
- Oracle: Block each operation in turn and observe the other start. Reverse declaration and ID order, vary every D-005 guard independently and lose a delivery. Require only the permitted overlap, otherwise serial discovery and first-use opening. Observe full local retry and incomplete status on loss, with no admission before both settle.
- Proxy risk: Elapsed time says little about ordering.
- Evidence constraints: Use isolate-capable and local execution. Compare corpus and report contents to serial expectations including independent violations. Keep prerequisites unchanged during retry.
- Architecture seam: Discovery, preparation and admission events.

### A-009 — Resource transfer
- Verifies: D-005/owner, D-005/state_data, D-005/temporal
- Claim: Each resource has one release owner through failure and cancellation.
- Failure: One failed cleanup skips later sessions or a callback resurrects work.
- Oracle: Trace from opening through last release on success, opening failure, partial preparation, failed admission, acquisition error and cleanup exceptions. Interrupt at each await boundary. Count one open attempt per used binding, frozen admissions before acquisition, no fresh scheduling after cancellation, settled issued work and one release per resource. Reenter during cleanup and attempt launches after unconfirmed termination. Require no renewed work or mutation and retain operational failures.
- Proxy risk: An empty session list can mask leaked resources.
- Evidence constraints: Observe native transfer, start, publication, discard and release events including unreturned resources and thrown callbacks. Require independent bindings to proceed when permitted and unexpected failures to propagate after cleanup.
- Architecture seam: Invocation runtime, preparation and session lifecycle.

### A-010 — Assignment under uncertainty
- Verifies: R-005, D-006/policy, I-010
- Claim: Assignment depends on all and only eligible suppliers.
- Failure: A foreign failure poisons a known assignment or a late conflict changes the winner.
- Oracle: Compare assignment, sorted unresolved IDs, work counts and completeness with raw-case expectations for zero, one, repeated and distinct candidates. Add unrelated and same-language failures, then conflicts during collection and changes only during replay. Require the D-006 transitions and unchanged assignment on replay alone.
- Proxy risk: A prefiltered completeness bit can reproduce the same error.
- Evidence constraints: Compute eligibility independently from explicit suffix sets, project records and original observations. Include identical context IDs in different projects and candidate-free sources.
- Architecture seam: Assignment, final qualification and coverage.

### A-011 — Untrusted evidence
- Verifies: D-006/recognition, D-006/negative_proof_fixture
- Claim: Invalid evidence cannot create a dependency or suppress a valid independent denial.
- Failure: A foreign cell creates a winner or dissent enters the graph.
- Oracle: Inject foreign source, project and context identities separately, repeated agreeing and disagreeing facts and conflicting suppliers. Inspect candidates, incomplete work, published facts, pointers and edges. Require quarantine before use and preservation of independent qualified facts, including under ambiguity.
- Proxy risk: A final incomplete code cannot identify leaked facts.
- Evidence constraints: Vary source identity independently from a legitimate foreign target. Check both orderings through production qualification with private suppliers.
- Architecture seam: Request to evidence indexes, reconciliation and graph.

### A-012 — Dart cell scheduling
- Verifies: R-002, D-007/temporal
- Claim: Eligible cells overlap and refill within the bounded window.
- Failure: A batch barrier stalls refill or speculative access crosses a serial boundary.
- Oracle: Hold the head, settle later cells, release the head while others remain blocked and follow all starts, lazy reads and publications through retirement. Require capacity 128, ordered prefix refill, original context, serial barriers, no premature operand reads and drained work on error and cancellation.
- Proxy risk: Peak concurrency alone misses stalls.
- Evidence constraints: Exercise real Dart scheduling with more than two windows, context switches, part ownership and early directive failure. Check that work is not shifted into admission.
- Architecture seam: Dart context acquisition.

### A-013 — Namespace batching
- Verifies: R-002, D-007/temporal
- Claim: Eligible namespace work overlaps inside ordered batches.
- Failure: Serial execution or a 25th operation escapes before settlement.
- Oracle: Delay the first operation and reverse completion in a full batch plus a tail. Require concurrent starts up to 24, full settlement before ordered publication and no next batch before its barrier. Repeat with failure and cancellation.
- Proxy risk: Report order can be repaired by sorting.
- Evidence constraints: Observe each start, publisher and settlement in the actual directive path, including work issued before failure.
- Architecture seam: Dart directive acquisition.

### A-014 — Pending reads
- Verifies: R-002, D-007/state_data, D-007/temporal
- Claim: Sharing ends before native entry.
- Failure: Concurrent equal requests duplicate work or reentry sees a stale result.
- Oracle: Count physical entries, per-operand validation and recorded routes while equal requests overlap. Vary context, key and provenance separately, reenter from the native callback and repeat after success and failure. Require one entry per eligible pending group and a fresh entry for every separated case.
- Proxy risk: Equal values cannot establish fresh access.
- Evidence constraints: Trace pending intervals, callbacks, faults and observations for targets, roots, folders and metadata. Preserve every supplying route.
- Architecture seam: Dart resolver and observation recording.

### A-015 — Decode reuse
- Verifies: R-002, D-007/state_data
- Claim: Only successful extraction-local decoding is reusable.
- Failure: A cache bypasses a fresh text observation or reparses each identical input.
- Oracle: Count reads, observations and decodes for repeated valid text, changed text, failures and a new extraction. Require fresh observation each time, one decode per reusable value and renewed attempts across failed or expired entries.
- Proxy risk: A hash hit can mask a skipped read.
- Evidence constraints: Use actual Pub input acquisition and change text without changing its length. Observe the whole extraction.
- Architecture seam: Dart package extraction.

### A-016 — File digest reuse
- Verifies: R-002, D-007/state_data
- Claim: File hashing saves computation within bounded retention.
- Failure: A retained buffer is mutable, oversized or accepted after a partial match.
- Oracle: For each E-061 size class count fresh reads, complete comparisons, hashes and peak retained bytes and entries through eviction. Require hits only on identical eligible bytes, a miss for a changed last byte and recomputation after eviction. Mutate the supplied buffer after recording.
- Proxy risk: Stable output masks rehashing.
- Evidence constraints: Exercise both manifest and ordinary limits, exact cutoffs and adjacent sizes, including lockfiles and package configuration. Observe private retention across requests through owner release.
- Architecture seam: Dart file recording.

### A-017 — Inventory reuse
- Verifies: R-002, D-007/state_data
- Claim: Directory derivations remain bounded and fresh.
- Failure: An empty or wide directory evades eviction or a changed entry reuses an old digest.
- Oracle: Trace every listing, comparison, digest and eviction across matching, renamed and type-changed entries. Require reuse on complete equality, new hashing on changes, no retention above 8192 children and peaks within 128 directories and 8192 children.
- Proxy risk: Directory timestamps can stay constant.
- Evidence constraints: Exercise both caps independently with empty and wide directories and new owner lifetimes. Compare original observation identities through replay.
- Architecture seam: Dart directory recording.

### A-018 — Graph demand
- Verifies: R-002, D-008/source_of_truth
- Claim: Qualified edges and owners are reused globally.
- Failure: A separate file graph is built per project or without demand.
- Oracle: Vary each D-008 graph consumer alone, together and absent. Count file graph creation, edge projection and owner resolution over the entire assessment. Require zero unused graphs and one shared graph under demand, with assigned owners reused. Compare cycles and reachability with a hand-expanded mixed graph.
- Proxy risk: Correct edges conceal unnecessary work.
- Evidence constraints: Include excluded suppliers, repeated facts, denied dependencies and facts spanning formats. Separate mandatory module decisions from file graph work.
- Architecture seam: Assessment graph construction.

### A-019 — Report ordering
- Verifies: R-002, D-008/source_of_truth
- Claim: Ordering and grouping preserve the cheap common case.
- Failure: Every fact is serialized for sorting or compact groups hide separate failures.
- Oracle: Count ordering and whole-value comparison work for increasing, reversed and partially tied positions, then compare compact groups and full rows with independent expected order. Increasing inputs bypass sorting and whole-value work stays within ties.
- Proxy risk: Deterministic output can hide a full sort.
- Evidence constraints: Observe work from qualification through both projections. Include equal positions with different suppliers and unequal failure reasons.
- Architecture seam: Report projections.

### A-020 — Replay budget
- Verifies: R-002, D-008/temporal
- Claim: Replay parallelism is independent of opening.
- Failure: Serial preparation disables parallel verification or copied windows grow without bound.
- Oracle: Observe dispatch, retained slices and parent application with and without overlap, collecting and noncollecting modes, isolation available and unavailable, 511 and 512 rows and multiple windows. Require E-054 dispatch with at most the processor count clamped to one through eight, at most 8192 rows per window and ordered parent application despite reversed delivery.
- Proxy risk: A successful replay does not distinguish execution paths.
- Evidence constraints: Count original rows before partitioning including equal routes. Observe all worker and parent events through last application.
- Architecture seam: Observation ledger replay.

### A-021 — Lost and changed inputs
- Verifies: R-005, D-008/temporal
- Claim: Every original input remains independently verifiable.
- Failure: Retry drops a failed stripe or a duplicate supplier hides a changed hop.
- Oracle: Trace original recorded routes, suppliers and link hops through replay. Lose a stripe with fixed originals and later independent mutations. Require local retry of the entire lost stripe, delivery failure retained, later changes and refusals reported in order, and incomplete status.
- Proxy risk: A retained error alone misses skipped work.
- Evidence constraints: Include policy bytes, failed-project observations, duplicate routes, a changed link with identical final bytes and late independent failures. Separate changed live inputs from unchanged retry prerequisites.
- Architecture seam: Check ledger and parent replay publication.

### A-022 — Completion boundary
- Verifies: R-004, R-005, D-008/atomicity, D-008/temporal
- Claim: Only qualified results can certify absence or expose checked inputs. Callback failure cannot revise the committed result.
- Failure: A transient callback leaks during replay or a partial check drops a denial.
- Oracle: Insert one failing D-008 prerequisite at a time and cancel before admission, during acquisition and during replay. Observe every publication through return. Require no premature callback or completion-only finding, correct status and retained independent violations. On completion change one input and invoke the offered recheck during the callback. Require fresh failure without changing the committed report. Separately throw a unique exception synchronously from the callback. Observe the committed values from before invocation through unwinding. Require no mutation, one callback, the identical error at each caller and no report return or CLI output.
- Proxy risk: Final status misses transient exposure.
- Evidence constraints: Include complete clean and denied outcomes, incomplete rows without violations and failures on the final replay item. Observe both detail modes and the direct callback surface.
- Architecture seam: Inspection completion and checked inputs.

### A-023 — Single public selection
- Verifies: R-008, D-009/compatibility, D-009/migration_retirement, I-006, I-007, I-008
- Claim: Every policy entry requires an explicit project.
- Failure: Init or the published example relies on an obsolete reader.
- Oracle: Compare preview and created bytes, validate the starter, root policy and README example, and check prepared and unprepared inputs. Require D-009 selection, unchanged self-check grants, the documented denial and visible missing preparation. Submit other versions, absent and empty projects to public admission. Require rejection before any opener.
- Proxy risk: One updated fixture cannot detect competing readers.
- Evidence constraints: Check schema and CLI independently, including planned queries, and inspect all reachable policy entry points for conversion or bypass paths.
- Architecture seam: Policy consumers and starter.

### A-024 — Metadata availability
- Verifies: R-008, D-009/order, D-009/compatibility, I-003
- Claim: One response contract accounts for every selected project.
- Failure: An early failure omits unopened projects or reports another SDK.
- Oracle: Compare exact JSON keys, types, IDs, versions, status and exits to independently supplied binding and runtime observations for every D-009 case. Reverse declaration order. Include partial failures, cancellation before and after acceptance, repeated bindings, distinct runtime identities and both detail modes. Require no extra probe or recomputation.
- Proxy risk: Schema acceptance cannot prove runtime provenance.
- Evidence constraints: Observe opening and identification through retirement and serialization. Cover public commands including stderr diagnostics and private mixed reports separately. Reject omitted keys, extras and obsolete scalar or version variants.
- Architecture seam: Report, CLI and response schema.

### A-025 — Coherent publication
- Verifies: R-008, D-009/order, D-009/migration_retirement, I-005, I-009
- Claim: The published contract and all consumers agree.
- Failure: A stale exported schema, fixture or installed reader accepts a split version.
- Oracle: Compare generated surfaces against their source projections and the final receipt against actual bytes. Decode every indexed result and compare observed installed envelopes with independent expectations. Mutate each discriminator and remove a required metadata field separately. Require rejection and no reachable old path at publication.
- Proxy risk: A matching receipt proves only bytes.
- Evidence constraints: Include schema IDs, generated constraints, policy hashes and invalid version cases. Inspect consumer bindings and publication order, including failure before the coherent set exists.
- Architecture seam: Contract generation, conformance and installed CLI.

### A-026 — Decision succession
- Verifies: R-006, D-001/owner, I-001
- Claim: The catalog identifies exactly one current selection decision.
- Failure: Two accepted decisions prescribe conflicting selection.
- Oracle: Follow both history directions from the catalog and compare status, owners, ordering, overlap and recovery semantics with D-001, D-005 and D-008. Require one accepted successor and unchanged prior history outside the supersession.
- Proxy risk: Correct links can point to contradictory text.
- Evidence constraints: Read the actual decisions and current module owners. Check reciprocal identifiers independently of descriptive text.
- Architecture seam: ADR catalog and affected decision records.

### A-027 — Published CLI guidance
- Verifies: I-004, I-008
- Claim: Readers can predict project requirements, validation order and version availability from the published guidance.
- Failure: Generated version numbers are current while prose omits or contradicts a required behavior.
- Oracle: Read the final CLI reference against D-002 and D-009 and the public observations in A-003, A-023 and A-024. Require explicit project selection, precedence when arguments and policy both fail, and metadata availability by command, acceptance, failure and detail mode. Compare the README starter prerequisite with the prepared and unprepared outcomes in A-023. Treat any omission or contradiction as a failure.
- Proxy risk: Successful commands and generated version checks leave stale instructions undetected.
- Evidence constraints: Assess meaning in context, including examples and conflicting guidance elsewhere in each document. Wording may vary.
- Architecture seam: Published CLI reference and README.

### A-028 — Pub decode retention
- Verifies: R-002, D-007/state_data
- Claim: Decode reuse stays within both independent E-093 limits.
- Failure: A full cache grows, evicts an eligible entry or retains oversized text.
- Oracle: For YAML and JSON together trace retained path counts, text lengths and actual decodes through extraction release. Exercise 15, 16 and 17 paths with valid inputs of 32767, 32768 and 32769 code units. At capacity change an existing path, try a parse failure and oversized replacement, then restore the last eligible text. Require the D-007 retention and replacement rules at every event, repeated misses for bypassed values and hits for surviving entries.
- Proxy risk: Correct values and read counts cannot bound retained state.
- Evidence constraints: Vary each limit independently, include supplementary characters and compare cold and warm work across preparation, extraction and a new project. Count all transient retention and exclude any shifted decoding.
- Architecture seam: Pub decoding within Dart project acquisition.

### A-029 — Pub folder spelling reuse
- Verifies: R-002, D-007/state_data
- Claim: Repeated lexical resolution respects E-094 admission, both E-092 bounds and the full key.
- Failure: A request reuses another configuration’s path or the cache retains an ineligible spelling.
- Oracle: Observe each lexical resolution, retained key and physical acquisition. Vary each key component separately. Cross 1023, 1024 and 1025 distinct keys and the same three lengths independently for configuration paths and combined root and package values. Violate each E-094 guard separately and require no lookup or insertion. Compare absent, null and empty package URI keys on eligible mappings. Require one computation per retained key, fresh computation for overflow and null results, earlier keys still reusable at capacity and no reuse after extraction.
- Proxy risk: Coalesced physical reads do not establish lexical reuse.
- Evidence constraints: Use sequential requests, valid and non-file URI results and distinct configuration bases. Count peaks and actual resolution work from preparation through release and a second extraction. Require the same physical proof obligations on hits and misses and no displaced work.
- Architecture seam: Pub package folder resolution.

## Stop Conditions

### H-001 — Shared evidence is no longer separable
- Trigger: An admitted format needs an overlapping source extension or namespace, or one source must be jointly owned by multiple formats.
- Invalidates: D-002, D-003, D-006, A-010
- Resolution requires: Reopen eligibility, vocabulary and assignment together with concrete ambiguity and coverage cases before allowing the overlap.

### H-002 — A compiler cannot honor the evidence boundary
- Trigger: A second production compiler needs executable policy, unobservable inputs, new project fields or public descriptors outside the current contracts.
- Invalidates: D-001, D-005, D-008, D-009
- Resolution requires: Design the adapter-specific schema, preparation, provenance, runtime budget and failure semantics before enabling that production route.

### H-003 — A work bound becomes infeasible
- Trigger: A required mixed workload cannot preserve a recorded budget or needs mutable state across invocation boundaries.
- Invalidates: D-003, D-004, D-007, D-008
- Resolution requires: Identify the exact excess with phase-level observations and resolve ownership, invalidation and replacement limits before relaxing any bound.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `SEAM_MIGRATION`, `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`
- ADR Impact: supersede ADR-0009
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028, S-029, S-030, S-031, S-032, S-033, S-034, S-035, S-036, S-037, S-038, S-039, S-040, S-041, S-042, S-043, S-044, S-045, S-046, S-047, S-048, S-049
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006, D-007, D-008, D-009
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012
- Stops: H-001, H-002, H-003

## Diagrams

None: D-003 and D-005 specify the shared discovery and admission order. D-006 and D-008 identify the evidence that can reach the graph and completion boundary.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-003, D-005 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-001 |
| source_of_truth | closed | D-002, D-008 |
| compatibility | closed | D-009 |
| order | closed | D-003, D-005, D-009 |
| policy | closed | D-002, D-004, D-006 |
| dependency | closed | D-001 |
| state_data | closed | D-002, D-003, D-004, D-005, D-007 |
| migration_retirement | closed | D-009 |
| temporal | closed | D-005, D-007, D-008 |
| atomicity | closed | D-008 |
| negative_proof_fixture | closed | D-001, D-006 |
| recognition | closed | D-002, D-006 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-003, D-005, A-001, A-005, A-009, A-026, R-001, E-024 |
| Ownership | pass | D-001, D-003, D-005, A-001, A-005, A-009, A-026 |
| Source-Of-Truth Singularity | pass | D-002, D-008, A-001, A-003, A-018, A-019 |
| Source-Truth Minimality | pass | D-002, D-008, A-001, A-003, A-018, A-019, R-001, E-024 |
| Boundary-Owned Policy | pass | D-002, D-004, D-006, A-003, A-006, A-010 |
| Dependency Direction | pass | D-001, A-002 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020, A-021, A-022, A-023, A-024, A-025, A-026, A-027, A-028, A-029 |
| Future Pressure | pass | P-001, P-002, P-003, P-004, P-005 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003 |
| Negative Proof And Fixture Quarantine | pass | D-001, D-006, A-002, A-011 |
| State/Data Ownership | pass | D-002, D-003, D-004, D-005, D-007, A-004, A-005, A-007, A-009, A-014, A-015, A-016, A-017, A-028, A-029 |
| Sequenced Migration And Retirement | pass | D-009, A-023, A-025 |
| Temporal Surface Closure | pass | D-005, D-007, D-008, A-009, A-012, A-013, A-014, A-020, A-021, A-022 |
| All-Or-Nothing Failure Boundary | pass | D-008, A-022 |
| Bounded Recognition Scope | pass | D-002, D-006, A-003, A-011 |

## Open Blockers

None
