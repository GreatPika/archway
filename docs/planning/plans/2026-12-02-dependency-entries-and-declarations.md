# Change Contract

## Goal

Archway checks exact external-library targets and literal import spellings, required raw declarations, allowed declaration roots, unambiguous manifest roles and complete local Pub path constraints across both existing policy dialects, including both raw override files, while preserving proof-based origin, independent findings, truthful coverage and input identity, existing JSON2 and policy-only queries, bounded acquisition and the current Dart-only supported product boundary.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `dependency-architecture` | docs/planning/designs/2026-12-02-dependency-entries-and-declarations.md |
| Design | `historical-name-design` | docs/history/designs/2026-12-01-external-dependency-control.md |
| Research | none | none |
| PLAN | `historical-name-contract` | docs/history/plans/2026-12-01-external-dependency-control.md |
| Other | `request` | user request |
| Other | `repository-rules` | AGENTS.md |
| Other | `product` | docs/spec/requirements.md |
| Other | `architecture` | docs/spec/architecture.md |
| Other | `acceptance` | docs/spec/acceptance.md |
| Other | `public-contract` | contracts/json/decision.md |
| Other | `policy-schema` | contracts/json/policy.schema.json |
| Other | `provenance-contract` | contracts/compatibility/package-provenance.md |
| Other | `contract-routes` | contracts/README.md |
| Other | `physical-guide` | docs/implementation/filesystem-io.md |
| Other | `dart-guide` | docs/implementation/dart-check.md |
| Other | `runtime-guide` | docs/implementation/runtime-failures.md |
| Other | `verification-rules` | .agents/rules/verification.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `unit-criteria` | .agents/skills/change-contract/references/engineering-change-unit-criteria.md |
| Other | `ci-guide` | tool/ci/README.md |
| Other | `delivery` | contracts/compatibility/delivery.md |
| Other | `plan-model` | lib/src/plan/plan.dart |
| Other | `policy-values` | lib/src/plan/policy_definition.dart |
| Other | `policy-admission` | lib/src/plan/policy_schema.dart |
| Other | `policy-loader` | lib/src/plan/policy_loader.dart |
| Other | `portable-paths` | lib/src/plan/repository_path.dart |
| Other | `project-evidence` | lib/src/inspection/project_evidence.dart |
| Other | `declarations` | lib/src/inspection/dart_declarations.dart |
| Other | `adapter` | lib/src/inspection/dart_adapter.dart |
| Other | `assessment` | lib/src/inspection/assessment.dart |
| Other | `packages` | lib/src/inspection/dart_packages.dart |
| Other | `provenance-inputs` | lib/src/inspection/dart_provenance_inputs.dart |
| Other | `resources` | lib/src/inspection/dart_resources.dart |
| Other | `native-paths` | lib/src/io/physical_paths.dart |
| Other | `observations` | lib/src/inspection/observations.dart |
| Other | `observation-values` | lib/src/inspection/input_observation.dart |
| Other | `physical-admission` | lib/src/inspection/physical_paths.dart |
| Other | `target-resolver` | lib/src/inspection/dart_target_resolver.dart |
| Other | `flutter` | lib/src/inspection/dart_flutter.dart |
| Other | `directives` | lib/src/inspection/dart_directives.dart |
| Other | `provenance-values` | lib/src/inspection/dart_provenance.dart |
| Other | `sdk-runtime` | lib/src/inspection/dart_runtime.dart |
| Other | `corpus` | lib/src/inspection/corpus.dart |
| Other | `inspection` | lib/src/inspection/inspection.dart |
| Other | `finite-reference` | contracts/json/entrypoint_oracle.dart |
| Other | `structure-authority` | test/module_structure_test.dart |
| Other | `schema-consumers` | test/contracts/public_contract_test.dart |
| Other | `receipt-owner` | contracts/run_tests.dart |
| Other | `receipt` | contracts/manifest.json |
| Other | `path-generator` | tool/validation/generate_policy_path_pattern.dart |
| Other | `path-derivative` | lib/src/plan/policy_path_pattern.g.dart |
| Other | `public-schema` | contracts/json/public-result.schema.json |
| Other | `export-schema` | contracts/json/export-diagnostics.schema.json |
| Other | `native-typescript-fs` | /Users/blackpika/.cache/archway-design-evidence/265968360de01b8a3d3a9789f7c9edd0d9cc628b/fsCallbacks.ts |
| Other | `native-typescript-options` | /Users/blackpika/.cache/archway-design-evidence/265968360de01b8a3d3a9789f7c9edd0d9cc628b/options.ts |
| Other | `npm-package-spec` | /Users/blackpika/.cache/archway-design-evidence/084a431282948787b8fa3d28c3c5ee3e3a4de914/package-spec.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `SEAM_MIGRATION`, `PUBLIC_API_CHANGE`, `SEQUENCED_MIGRATION_AND_RETIREMENT`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `owner-separation-decision` | Policy or physical acquisition crosses its owner, or declaration access duplicates file permission | dependency-architecture R-003, D-001, A-001, I-007 | Boundaries Owner; Units 4, 8 | `owner-separation-evidence` |
| `closed-generation-decision` | New shape/reference or mutation bypasses immutable pre-acquisition admission | dependency-architecture D-002, A-002, I-002, I-007 | Boundaries Compatibility and Bounded Recognition Scope; Units 4–11 | `closed-generation-evidence` |
| `compatible-cutover-decision` | An old consumer or inactive rule changes legacy behavior or delivery | dependency-architecture D-003, A-003, I-007, I-008 | Boundaries Compatibility and Order Constraints; Unit 4 | `compatible-cutover-evidence` |
| `physical-entry-decision` | Literal spelling or guessed lib root substitutes for the successful compiler file | dependency-architecture D-004, A-004, I-007, I-008 | Units 9–11 | `physical-entry-evidence` |
| `facet-agreement-decision` | A positive dissent is lost, or empty target allow invents uncertainty | dependency-architecture D-005, A-005, I-007, I-010 | Unit 10; Boundaries Temporal Surface Closure | `facet-agreement-evidence` |
| `placement-decision` | A registered foreign root escapes central placement or acquires source permission | dependency-architecture D-006, A-006, I-007, I-008, I-010 | Unit 7 | `placement-evidence` |
| `raw-presence-decision` | Overrides erase raw occurrences or incomplete enumeration proves required absence | dependency-architecture D-007, A-007, I-007, I-008, I-010 | Units 4–6 | `raw-presence-evidence` |
| `manifest-role-decision` | Lexical/physical role ambiguity chooses a winner or hides independent findings | dependency-architecture D-008, A-009, I-007, I-008, I-010 | Units 6–8 | `manifest-role-evidence` |
| `path-validity-decision` | Source form, package/root/name or entry proof silently passes | dependency-architecture D-011, A-008, I-007, I-008, I-010 | Unit 8 | `path-validity-evidence` |
| `entry-access-decision` | A manifest role bypasses admitted target ownership, grants, layers or public | dependency-architecture D-001, D-011, A-010, I-007, I-010 | Unit 8 | `entry-access-evidence` |
| `native-walk-decision` | Invalid intermediate traversal becomes a fabricated endpoint or absence | dependency-architecture D-009, A-011, I-009 | Units 1, 3 | `native-walk-evidence` |
| `native-replay-decision` | Recheck loses the original walk or publishes an untruthful changed location | dependency-architecture D-010, A-012, I-009 | Unit 2; new inputs in Units 5, 8, 10–11 | `native-replay-evidence` |
| `acquisition-isolation-decision` | Pre-SDK failures/cancellation lose completed compact evidence or continue work | dependency-architecture D-012, A-013, I-008 | Units 5, 8, 13 | `acquisition-isolation-evidence` |
| `terminal-admission-decision` | Raw-invalidated or disputed evidence affects verdicts before safe coverage | dependency-architecture D-013, A-014, I-010 | Unit 12; owning gates in Units 4–11 | `terminal-admission-evidence` |
| `source-work-decision` | Source decoding or parse retention is multiplied or moved into later phases | dependency-architecture R-010, D-014, A-015, I-007, I-008 | Boundaries Work Budget And Cost Displacement; Unit 5 | `source-work-evidence` |
| `target-work-decision` | Memo reuse skips actual routes or crosses project/content identity | dependency-architecture D-012, D-014, A-015, I-008 | Boundaries Work Budget And Cost Displacement; Unit 8 | `target-work-evidence` |
| `entry-work-decision` | Every named edge pays unrequested projection or a second long-key cache is retained | dependency-architecture D-004, D-014, A-015, I-007, I-008 | Boundaries Work Budget And Cost Displacement; Unit 10 | `entry-work-evidence` |
| `fixture-quarantine-decision` | Fixtures become production truth or finite evidence certifies an unexecuted route | dependency-architecture D-016, A-016, I-005 | Boundaries Negative Proof And Fixture Quarantine; Unit 9 | `fixture-quarantine-evidence` |
| `normative-authority-decision` | Existing durable owners retain conflicting or overstated semantics | dependency-architecture R-008, A-017, I-001, I-003, I-004 | Same-owner normative closure in Units 1–11 | `normative-authority-evidence` |
| `receipt-decision` | Bundle inventory/hash no longer represents settled contract bytes | dependency-architecture A-018, I-006 | Boundaries Source of Truth; every bundle-changing unit | `receipt-evidence` |
| `finite-sensitivity-decision` | The independent comparator accepts incorrect new results or attribution | dependency-architecture A-019, I-005 | Same-rule finite extensions in Units 4–11 | `finite-sensitivity-evidence` |
| `registered-scope-decision` | Unregistered manifests, solver/effective merge or transitive semantics enter scope | dependency-architecture R-006, D-015 | Out of Scope | `placement-evidence` |
| `future-language-decision` | Generic facts are reported as current TypeScript or other-language support | dependency-architecture R-002, R-007, D-015, P-001, P-002 | Out of Scope; Bounded Recognition Scope | `closed-generation-evidence` |
| `proof-reentry-decision` | Unsupported native proof is replaced by a heuristic rather than architecture resolution | dependency-architecture H-001 | Order Constraints; Verification Gate | `path-validity-evidence` |
| `lifetime-reentry-decision` | A required output/lifetime change is adopted without architecture resolution | dependency-architecture H-002 | Order Constraints; Verification Gate | `native-replay-evidence` |
| `language-reentry-decision` | A future host/language integration enters current work without its separate decision | dependency-architecture H-003 | Out of Scope; Verification Gate | `closed-generation-evidence` |
| `cost-reentry-decision` | Contradictory measured work costs silently change the selected scheduling/cache architecture | dependency-architecture H-004 | Work Budget And Cost Displacement; Verification Gate | `target-work-evidence` |
| `vertical-size-decision` | A unit splits an atomic migration or becomes unrelated scaffolding/test catch-up | request; dependency-architecture R-002, D-003; engineering-change-unit-criteria | Execution Units; Order Constraints | `compatible-cutover-evidence` |
| `actual-delivery-decision` | Correct internal results fail at actual executable/installation delivery | dependency-architecture A-003, D-003, D-016 | Units 4–13; Compatibility | `public-delivery-evidence` |
| `sdk-file-decision` | Native SDK/embedder proof loses the actual namespace or full key | dependency-architecture A-004, D-004 | Unit 11 | `sdk-entry-evidence` |
| `native-caller-decision` | Existing provenance caller normalization bypasses the shared native repair | dependency-architecture D-009, A-011; packages/provenance callers | Unit 3 | `native-origin-evidence` |
| `delivered-stop-decision` | Real cancellation resumes demanded work despite correct precompleted-signal controls | dependency-architecture A-013, D-012 | Unit 13 | `delivered-cancellation-evidence` |

## Repository Evidence

- `lib/src/io/physical_paths.dart:54` / shared native trace: dot handling precedes intermediate kind admission -> repair the common walk and both transports rather than one constraint caller.
- `lib/src/inspection/observations.dart:123` / observation assembly: native text becomes a URI before retention -> original native replay input must survive acquisition.
- `lib/src/inspection/dart_resources.dart:73` / synchronous transport: the same trace participates in the existing endpoint bracket and alias transaction -> preserve this transaction and migrate its result with async acquisition.
- `lib/src/inspection/observations.dart:406` / final recheck: replay reconstructs the route from URI -> retain native input and independently check old hops.
- `lib/src/inspection/dart_runtime.dart:27` / warm SDK replay: observations are copied with new project attribution -> include new replay facts in the copy without inheriting pre-SDK declaration prefixes.
- `lib/src/inspection/inspection.dart:154` / result diagnostics: recheck and INPUT_CHANGED projection independently consume the changed key -> use the same truthful baseline-location owner for public identity and diagnostic paths.
- `lib/src/plan/policy_definition.dart:136` / binding state: two nullable section fields feed loader, Plan and requests -> replace the whole section seam with a native collection map in the first override slice.
- `lib/src/inspection/project_evidence.dart:49` / declaration values: flat name rows feed adapter and Assessment -> replace them with a primary occurrence index, not rows plus synchronized membership state.
- `lib/src/inspection/dart_declarations.dart:47` / source transaction: whole-document decode precedes independent section admission -> extend this boundary to both raw files and completeness; missing base remains unknown.
- `lib/src/inspection/dart_adapter.dart:47` / project admission: declarations precede SDK prepare -> retain that prefix, failure isolation and delivered-cancellation ownership.
- `lib/src/inspection/dart_provenance_inputs.dart:38` / YAML boundary: catch-all wrapping loses typed data invalidity -> preserve it at the decoder without changing legacy origin-failure semantics.
- `lib/src/plan/plan.dart:123` / ownership: scope/exclude are checked before owns -> infer manifest roles only through this interface, after physical admission at runtime.
- `lib/src/plan/plan.dart:295` / shared file policy: direct/layer/public permission already has one owner -> extract below source-path lookup and reuse it for declaration-owner access.
- `lib/src/inspection/assessment.dart:433` / local diagnosis: one target-status mapping is currently embedded in the source-edge path -> share its interpretation with declaration access.
- `lib/src/inspection/dart_packages.dart:424` / installed proof: selected library mapping exists but is dropped from the returned instance -> project requested short file evidence before that information dies.
- `lib/src/inspection/dart_target_resolver.dart:166` / SDK mapping and `lib/src/inspection/dart_flutter.dart:456` / embedder mapping: each successful proof already has its actual namespace and canonical target -> preserve distinct roots, keys and unchanged public identities.
- `lib/src/inspection/dart_directives.dart:376` / direct-target conversion: named constructors are centralized -> migrate both external and builtin producers and pure facts atomically.
- `lib/src/inspection/assessment.dart:198` / terminal assessment: coverage currently precedes declaration/fact verdicts -> prepare new owner/file uncertainty after raw admission but before coverage.
- `lib/src/inspection/assessment.dart:525` / repeated slots: wire dedup removes duplicate suppliers -> reconcile requested file facets while actual compatible proved operands remain available.
- `contracts/json/entrypoint_oracle.dart:409` / independent reference: existing decisions cover name ownership/allow/deny only -> extend finite semantics and challenge incorrect new verdicts without production predicates.
- `test/module_structure_test.dart:165` / exact implementation privileges and recursive inventory: this test owns separate implementation-only capabilities -> update only real changed directions, never copy its grants into product policy or add fixture recognition.
- `tool/validation/generate_policy_path_pattern.dart:8` / derivative producer and `lib/src/plan/policy_schema.dart:2` / consumer: the checked-in path regex is schema-derived -> keep generation ownership and conformance; this feature does not change the path pattern.
- `contracts/README.md:49` / version projection: public-result owns version shape; export-diagnostics is its independently usable standalone projection with direct equality verification -> preserve that existing invariant without adding another version owner.
- `contracts/run_tests.dart:10` / byte receipt: independent enumeration/hash comparison owns receipt validity -> refresh only settled bundle bytes and do not treat hashes as behavior proof.
- `.agents/rules/verification.md:9` / changed-owner selection and `docs/spec/acceptance.md:5` / evidence gates: runtime, process and platform claims require their own actual routes -> use the residual gate and report skipped routes as gaps.
- `docs/planning/README.md:10` / active registry: direct-child membership registers designs/plans -> keep one active contract and move lifecycle artifacts only after their own completion conditions.

## Boundaries

Owner: Plan owns the sole pure Pub/Dart policy codec, validation, immutable normalized rules, exact original pointers and permission predicates. Inspection owns pure requests/evidence, physical admission, terminal reconciliation and Report; the Dart adapter obtains native facts using acquisition-only configuration. Existing native I/O and observation owners trace/replay routes, CLI owns existing JSON2 delivery, and the current module-structure authority owns implementation directions. No adapter-to-policy-evaluation or Plan-to-runtime dependency is added. Owner-ID plus admitted-target permission and its Assessment target-status mapping are shared by current modes and declarations.

In Scope: Preserve dependency-architecture R-001–R-005, R-008–R-010, D-001–D-014 and D-016 through the thirteen results below. Implement registration-only roots, optional manifest owner, native collection maps, raw overrides in both files, required lists, central qualified declaration placement, section constraints with source:path/roots/entrypoint, literal entry rules and actual-file entry rules. Implement current Dart behavior only. Preserve all A-001–A-019 direct-oracle boundaries; the Matrix splits independently observable budget phases without merging other architecture assurance families. I-001–I-010 are mandatory same-owner transitions: public semantics, schema, product/architecture, provenance/filesystem guidance, independent finite specification/acceptance, receipt, Plan, factual acquisition, shared physical observation and terminal Assessment. Each owning feature includes its relevant transition; there is no deferred documentation or integration tail.

Out of Scope: R-006/R-007 and D-015 exclude automatic discovery outside the explicit binding registry, effective override merging, version solving, package-manager/network/Git/project/plugin execution during inspection, synthesized transitive/symbol/runtime reachability, persistent caches, a new public embedding/plugin interface, runtime codec registry, generic interpreter, Node/Go/FFI bridge or new I/O driver. Future TypeScript/other-language admission, compiler host, packaging and descriptor schema migrations remain separate work. Current package: permanently means Pub, including Flutter SDK packages; future npm/node profiles remain rejected. Future alias slots, actual package identity, source spelling and compiler file stay distinct concepts, but no future parser or runtime is implemented. Preparation and actual installed/process acceptance remain outside inspection. Historical source exclusions are historical context, superseded only by the selected new design; they do not veto its requested source/path extension. ADR Impact is none; create no additional lasting rule catalogue.

Source of Truth: Existing decision.md owns public semantics; policy.schema.json owns coarse shape; pure Plan owns normalized executable decisions; native provenance owns actual-target origin; the original observation ledger owns freshness. One immutable collection map and primary name-to-occurrence index replace older section fields/rows without synchronized lists/sets. The target-name memo stores a derived name fact, consumed only by demanded acquisition, keyed by requesting project/canonical manifest/admitted content identity; each native route and owner/root proof remains independently observed, and the raw gate invalidates conflicting trust. entryFileKeys is an immutable acquisition-capability projection of one Plan generation, shared by requests without permission payload. The current test-only privileges are their own truth, not product grants. The existing schema-derived path artifact retains its generator/consumer/conformance lifecycle. public-result's version definition remains authoritative and the existing standalone export projection retains its distinct consumer, same-change synchronization and direct parity check; these version/path values do not change here. The receipt is only the current bundle's inventory/hash projection, refreshed after each bundle-changing unit's final bytes; the existing verifier independently enumerates bytes. Finite expectations are independently authored specification consumers, never runtime truth. No new manual mirror or certainty marker is authorized. Active design/contract become historical inputs after their own lifecycle, not lasting production authority.

Compatibility: Keep both policy versions, valid old configurations, JSON2 fields/nullability, original public URI identities, graph/query/export projections, exact-byte policy hashes, real source/context/edge counts, existing exits and deterministic dedup/order. Older binaries reject new optional fields; documentation requires upgrade before opt-in. New draft fields need no persisted-data conversion. Existing codes retain their roles. Use PACKAGE_DEPENDENCY_REQUIRED_MISSING for completed required absence at its first required element, PACKAGE_DEPENDENCY_WRONG_ROOT at its central declarations entry and PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION for source/root/name/entry constraint failure. Their message names dependency, native collection and stage. Source failure points to source, root refusal to roots, target-name failure to that dependency's constraints entry, and entry regularity/containment/binding-role mismatch to entrypoint. For admitted local target scope/direct/layer/public failures, reuse the existing target-status/reason code and original Plan pointer without adding a second principal finding. Keep PACKAGE_DEPENDENCY_ANALYSIS_FAILED for dependent manifest uncertainty; use EXTERNAL_DEPENDENCY_ANALYSIS_FAILED for a required unavailable/disputed nonlocal file facet. This is a diagnostic identifier choice within D-003's closed known/unknown categories, not a new result variant. Entry denials retain EXTERNAL_DEPENDENCY_NOT_ALLOWED at exact target/specifier deny or allow pointers; base repeat conflicts keep their current DART_ANALYSIS_FAILED handling. Preserve source/manifest logical path, actual project and existing range/null range. An unresolved origin cannot become a named policy verdict from spelling. New rule-driven reads stay inactive without opt-in; shared native-route correctness changes are bounded by D-009/D-010, including truthful raw-dot baseline locations and unchanged normalized legacy attribution. Policy permits registration-only bindings; nonempty central placement selects all three raw collections at every registered root. required is dependencies/dev_dependencies only; override constraints are independent and overrides never satisfy required. No new syntax is admitted before complete enforcement at its owning slice.

Order Constraints: Follow the actual producer/consumer dependencies below. Thirteen units retain one check extension because the policy/evidence replacement, invocation-wide observation lifetime, raw gate and terminal coverage are shared; separate contracts would duplicate those boundaries and their compatibility obligations. Review size is a planning estimate, approximately 700–1200 authored lines per result, never a quota or authority to pad tests; report generated, mechanical and deletion churn separately. Each unit is compile-safe and useful, retires its superseded local path at the first safe same-unit point and includes focused falsifying evidence, normative/schema/finite consequences and receipt before becoming authoritative. Introduce the pure codec/collection migration with the first working override result, not unused scaffolding. Keep safety guards from the first new fact; the final cross-owner units establish additional integration properties rather than repair postponed safety. required's static owner resolution precedes placement/path; runtime owner admission is established with placement and consumed by path. Admit specifiers before physical targets; package target grammar is enabled only with all package producers including Flutter packages, and dart target grammar only with both SDK and embedder producers. Until a slice lands its unsupported new form rejects before acquisition. Use TDD for behavior changes; admission rejection proves admission only. Downstream semantic evidence needs a meaningful behavioral red at its owning seam, using an isolated signature-compatible pre-change witness when an atomic value migration requires it, retaining old decision/reconciliation semantics and recording that witness delta; a compilation failure or unrelated shape rejection is not the semantic red. H-001–H-004 stop dependent work and require architecture re-entry if physical/name proof is unavailable, observation/compatibility needs a new shape or owner, future-language work enters current scope, or a concrete measured bound contradicts the selected route. Do not fix such a conflict by weakening proof or inventing another cache/host. Acceptance and integration precede lifecycle closure.

Temporal Surface Closure: Rules/pointers and entryFileKeys live for one immutable Plan generation. Native route/content/hop facts are immutable observation baselines; warm SDK replay preserves all replay facts with new project attribution while copying only SDK-owned suffixes. Pre-SDK source transactions occur in configured order, retain eager compact facts only, yield between completed transactions, then resolve actual local demands. Cancellation guards bracket read/parse/admission/target work; after delivered cancellation no later work is issued, completed evidence remains and skipped demanded work is unknown, never empty or absent. Already-issued synchronous work is not preemptible. No user callback, policy mutation or intermediate report is exposed at yields. After terminal compiler close attempts/detachment, merge actual provider rows in current project/local order, apply the raw gate, reconcile base endpoints and optional file facets while real suppliers remain, prepare owner/file unknown flags before coverage, evaluate eligible facts, independently replay all original observations/old hops and publish once. Late change retains independent findings and forces incomplete/2. Original observations/eager facts end with invocation; temporary YAML/text/bytes end before yields; reduced demands and the project-local target memo end with acquisition.

All-Or-Nothing Failure Boundary: No new irreversible mutation or crash-atomic filesystem snapshot is added; check is read-only and atomic_snapshot stays false. Invalid policy publishes no Plan and starts no adapter. A failed source document yields no trusted names; completed valid section/entry and other-file facts survive independent faults. Source missing base is unknown; optional companion missing is empty. Only complete valid-name evidence proves required absence; current Pub invalid numeric keys do not conceal a fully enumerated missing accepted name. Stable constrained target data-invalidity, confirmed terminal absence/nonregularity or InvalidIntermediate is a known violation; inaccessibility, unexpected decoder/I/O fault, instability or cancellation is unknown. Owner ambiguity suppresses dependent access proof, not independent name/required/form/placement findings. Raw conflicts withhold every affected project's facts before policy; base shape/endpoint conflicts still withhold whole slots. Compatible named base facts survive file-facet disagreement, which produces unknown only when a file comparison is needed. A closed empty targets.allow yields known denial without unused-file unknown. Existing stream/forced-termination limits remain; no rollback or guaranteed delivery under broken streams is introduced.

Negative Proof And Fixture Quarantine: Malformed configuration, incomplete native scans, invalid walks, contradicted roles, disputed endpoints and missing requested proof fail at their existing owners. Independent finite expectations and their deliberately wrong-result challenges cannot call production predicates or infer proof keys from public URI. Ordinary varied names/paths exercise the same rules; fixture pins/fault substitutions grant no production privileges or recognition branches. Keep finite, source-query, native, compiler, captured CLI, actual process, installed and platform evidence distinct. Test truth remains in independently supplied inputs/expected behavior, not copied runtime inventories or prose parsers. Test-only substitutions certify their own seam, not spontaneous OS faults, physical origin or exact stock-executable inner-phase signal timing. New permanent protection must satisfy its admission; use owner-scoped families rather than imposing incidental new test paths/helpers.

Bounded Recognition Scope: Pure Plan recognizes only the selected closed optional configuration with exact ordinary package:/dart: keys and native Pub bare names, qualified central slots, native collection IDs, logical binding refs and explicit/inferred module roles. No universal ASCII restriction is applied to successful proof keys or future common facts; no runtime profile lookup is added. Reject unknown fields/namespaces, subsystem roles, unknown/duplicate/escaping bindings, explicit positive lexical owner contradictions and impossible required versus section/placement combinations before acquisition. Native decoder inspects only active selected collections in root/pubspec.yaml and conditionally the companion. source:path recognizes exactly path:nonblank String with optional version:String/null and no other source/unknown key; preserve original text, allow relative and full local absolute only to a proved permitted root inside the repository, and reject constrained control/NUL/ambiguous Windows drive-relative/root-relative/UNC/device forms without imposing new bans on unconstrained provenance. Physical identity is admitted before owner lookup without renaming; D-008's complete owned/nonowned role table applies. Target entry must be regular, canonically inside the package, physically representable and actually owned by the referenced binding before same-owner/direct/layer/public. Entrypoint files use selected packageUri, verified SDK root or embedder lib; literal strings remain exact decoded source strings. Requested file admission requires equality to portable exact-file normalization, preserving percent/hash and case, refusing native backslash/NFD rewrite. Base proof/key/public identity remain unchanged, and only direct observed references are evaluated. Stop under the H conditions rather than adding a heuristic recognizer.

Work Budget And Cost Displacement: Construction/import prepares primary immutable indexes and shared entryFileKeys in O(R) configured entries once per Plan, retaining first pointers without normalized list mirrors. Acquisition decodes each selected logical source document once for all selected roles, allows separate source alias-binding decodes and retains no YAML across yields; source-first creates at most O(D) temporary demands. Target-name decoding is at most once per requesting project/canonical manifest/admitted content identity, after independently observing every actual route; root/owner proof is never cached as permission. Source name reuse survives unrelated section faults, not failed documents. Freeze/publication uses existing whole-owner raw/repeat/recheck passes without new declaration decoding, parser trees, long namespace-target caches or assignment reruns. Matching is O(E+D+Q) exact rule lookups for admitted edges/occurrences/required names, excluding existing graph walks, string/native/compiler work; short file projection applies only to requested E_k and base origins add no repeated join/read for that projection. Query/read, cleanup and replay must not absorb deferred decoding or omit fresh route/recheck operations. Mutation/reset has no mutable policy update or persistent cache; warm replay preserves independent observations. Installation is unchanged and cannot perform feature acquisition on behalf of inspection. Indexes expire with Plan; memo/demands with acquisition; eager facts/observations with invocation. Bounds concern actual work units and retained ownership, not wall-clock/heap targets or a universal memory advantage. The work evidence uses bounded temporary observation plus owner inspection, not permanent production telemetry or a new performance cache; ongoing protection remains in owning behavior/identity tests and review of the source-owned bounds.

## Execution Units

### [ ] Unit 1: Reject invalid native intermediate walks

Owner: Shared physical-path and observation owners.
Boundary: One native-walk admission invariant across synchronous and asynchronous transports.
Verification Profile: `BUG_FIX`
Change: Distinguish traversable continuation, confirmed terminal absence and invalid intermediate routes at the shared trace, preserving completed hops and first failing prefix/parent evidence without fabricated endpoints. Include the corresponding filesystem/provenance authority correction.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `invalid-native-walk` | A missing/file intermediate or expanded symlink target precedes dot/child continuation | Acquire the original native route through either transport | The route fails as InvalidIntermediate; no collapsed full endpoint or absent leaf is admitted | Old completed hops and real failure prefix remain; parent access uncertainty remains unknown |
| `valid-terminal-absence` | Every intermediate is traversable and only the actual terminal is missing | Acquire the route and confirm its parent inventory | A truthful safe absent endpoint is recorded; dangling aliases and inaccessible notFound are not accepted as absent leaf | Native OS-order semantics and ordinary-working-copy limits remain |
| `walk-authority` | Current physical guidance states correct expansion more broadly than code implements | Update the owning physical/provenance sections with this change | The sections accurately describe typed walk/absence evidence and limits | No second route specification or prose-based runtime test |

Depends On: None

### [ ] Unit 2: Replay original routes and report baseline locations

Owner: Immutable observation and input-identity owners, including direct replay/projection consumers.
Boundary: One observation's acquired baseline through warm copying, independent replay and public attribution.
Verification Profile: `BUG_FIX`
Change: Preserve original native absolute routes and safe baseline endpoints through both transports, policy observations and warm SDK copies; independently replay every original/old hop. Use the owning baseline projection in identity output and INPUT_CHANGED diagnostics, retaining normalized legacy behavior.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `original-route-replay` | A raw alias/../ route or valid absent endpoint is observed, including a warm copied observation | Retarget old/new hops or create the missing endpoint before final replay | Independent replay detects change and the report is incomplete | Every old hop is checked after independent failures; no URI roundtrip substitutes for native replay |
| `baseline-change-locations` | Raw-dot baseline resolves to actual/core or safely expanded actual/missing, inside or outside the repository | Change the route then serialize identity and diagnostics | Changed locations use that baseline endpoint; raw URI aliases retain truthful mapping; normalized old aliases retain their observed-location convention | No new JSON field, false repository path, newly retargeted endpoint or invalid JSON |
| `replay-authority` | Existing identity wording conflates external normalized changed-alias URI with realpath | Correct its owning meaning and physical replay guidance | Present canonical inputs, normalized changed aliases and raw-dot baselines have their selected distinct meanings | JSON2 shape and ordinary-working-copy/atomic_snapshot limits stay explicit |

Depends On:
- Unit 1 — produces: validated native continuation/absence facts; consumed as: truthful original replay and baseline endpoints.

### [ ] Unit 3: Preserve native routes in existing origin proof

Owner: Existing project-resource route transaction and native provenance callers.
Boundary: Original native path text through observation to canonical folder/file proof.
Verification Profile: `BUG_FIX`
Change: Reuse one resource observe/append/alias transaction that returns the canonical fact; remove premature native normalization from current declared/lock/workspace paths and raw embedder paths, using their existing folder/file owners without a new driver or redundant full observation.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `native-origin-routes` | An existing path/workspace/embedder origin uses a meaningful alias/../ native route | Classify actual prepared compiler targets | The actual native endpoint determines proof; a lexical substitute cannot prove the origin | Genuine URI metadata keeps URI semantics; legacy normalized paths and existing unknown origin joins remain |
| `origin-authority` | Current provenance guidance describes actual joins without the corrected native caller boundary | Update its existing owner sections | Guidance identifies the original native route and existing transaction/replay responsibility | No claimed new manager, execution or installation capability |

Depends On:
- Unit 2 — produces: original-route observation/replay facts; consumed as: current provenance's canonical route transaction.

### [ ] Unit 4: Enforce raw main-manifest override names

Owner: Atomic Plan-to-declaration-evidence seam.
Boundary: Closed native collection configuration through pre-SDK facts to a name verdict.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Deliver dependency_overrides name checks in the main manifest while replacing the two nullable section fields with one immutable collection map and flat declaration rows with a primary occurrence index across loader, Plan, requests, adapter and Assessment. Introduce the concrete pure Pub codec with this current consumer; preserve existing dependencies/dev behavior and retire old representations in the same change. Include matching schema, independent finite semantics, normative sections and settled receipt.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `override-main` | A selected main manifest declares a forbidden override with any raw source value | Check a source-empty or unrelated-source project | PACKAGE_DEPENDENCY_NOT_ALLOWED names the exact raw collection/name, file, project and principal pointer | Pre-SDK findings survive SDK failure; no source counts or import permission are created |
| `closed-generation` | Both dialects contain this slice's new shape, invalid refs/tokens or caller-mutable containers | Load policy, then mutate original containers/files or attempt invalid input | Accepted decisions remain immutable; invalid input publishes no Plan or runtime effects at its original pointer | Subsequent slices extend this same closed boundary only with their enforcement; successful proof keys are not grammar-filtered |
| `compatible-cutover` | Legacy active/inactive declarations and queries use current formats | Load and check through the replaced seam and existing CLI routes | Legacy decisions, counts, URIs, query projections, envelope and real policy hash remain correct | No stale section consumer, unchecked syntax, inactive extra read or second writer |
| `override-authority` | Name-only schema/reference and current declaration documentation exclude overrides | Amend the corresponding existing authorities with the working rule | Schema, runtime, finite semantics and normative limits agree on the admitted increment | No future form is prematurely accepted; all affected consumers change together |
| `receipt-integrity` | This or a later unit changes contract bundle files | Refresh the existing receipt after the unit's settled bytes | Exact bundle enumeration and hashes agree | Same-unit refresh is repeated with every later bundle amendment; receipt validity proves bytes only |

Depends On: None

### [ ] Unit 5: Inspect companion overrides without effective merging

Owner: Native source-manifest transaction and occurrence lifetime.
Boundary: Independent raw files sharing one configured override rule.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Conditionally acquire pubspec_overrides.yaml with independent document/section/occurrence statuses and actual attribution. Retain completed eager facts across independent source/SDK faults and reduce parse state before yields; keep inactive companion acquisition absent.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `override-companion` | Base and companion repeat, replace, null or independently forbid one name | Check both raw files | Each actual occurrence keeps its file/collection; companion replacement never erases a forbidden base | Missing companion is empty, missing base unknown; bad one-file evidence does not discard the valid other file |
| `acquisition-isolation` | A selected file/section faults or SDK preparation fails after completed transactions | Continue eligible acquisition and project inspection | Completed facts/issues survive, independent sections remain eligible and warm SDK replay carries only its suffix | No invented compiler listing failure; no raw text/YAML/bytes survive a yield |
| `bounded-source-work` | Multiple selected roles, repeated imports, aliases and inactive bindings occur | Acquire sources, then query/project/retire the invocation | Each selected logical document is decoded once for known roles, separate alias bindings remain allowed, and no work is displaced to edges or later phases | Observe actual semantic attempts separately from provenance/recheck reads; Plan indexes remain primary |
| `companion-authority` | Current raw-name specification excludes companion occurrences | Extend existing contract/provenance/acceptance owners and finite comparison | Both-file scope, independent failures and read activation are accurately represented | No effective merge, solver or new package-origin proof |

Depends On:
- Unit 4 — produces: native collection rules and primary occurrence evidence; consumed as: two-file raw override admission.

### [ ] Unit 6: Require declarations from complete native name evidence

Owner: Plan required rules and native complete-name proof.
Boundary: Exact binding/collection presence independent of source use.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Deliver dependencies/dev required lists and static explicit/inferred manifest roles with complete-scan status. Reject impossible section combinations and unresolved/contradictory required roles before publication; preserve known missing Pub names alongside invalid-key unknowns.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `required-presence` | A required name is absent/present, appears elsewhere, or accompanies numeric keys or incomplete input | Check without imports | Completed absence yields PACKAGE_DEPENDENCY_REQUIRED_MISSING at its first required pointer; another root/section/override does not satisfy it | Numeric-key unknown coexists with valid missing/present proof; failed, missing or unfinished documents never imply absence |
| `required-authority` | Existing schemas and semantics have no required or manifest-role field | Update existing owners with the delivered closed admission and presence behavior | Both dialects and finite expectations match section/root completeness and static role rules | No override-required syntax, hidden owner lookup or stat during Plan validation |

Depends On:
- Unit 5 — produces: independent source-file/collection statuses and occurrences; consumed as: exact complete-name presence proof.

### [ ] Unit 7: Enforce central declaration placement and manifest roles

Owner: Plan binding registry and Assessment physical role admission.
Boundary: Logical declaration placement plus unambiguous architectural role evidence.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Deliver registration-only bindings and qualified central declarations across all registered roots/collections/companions. Reconcile statically resolved roles with physically admitted canonical manifests, preserve logical binding identity and isolate role-dependent uncertainty before coverage.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `central-placement` | x is required/allowed only at infra but appears at app, both, or a registration-only utility root | Check every registered root | Missing infra and foreign-root findings coexist where appropriate; a present infra satisfies presence without excusing app | Empty allowed list forbids throughout registry; app-manifest role and infra-only use owner remain independent; unregistered roots are outside this claim |
| `manifest-role` | Logical/canonical owned and known nonowned states, explicit roles and physical aliases vary | Admit manifest identities then reconcile their roles | D-008's owned/nonowned table is preserved; contradictory roles/escape/unrepresentable identity make dependent evidence unknown | No hidden owns lookup or arbitrary winner; independent name, required, form and placement findings survive |
| `placement-authority` | Existing owners describe only per-binding names | Extend schema, registry/role semantics, architecture, acceptance and finite comparison | The exact registered scope and role-versus-use distinction remain explicit | Current package: namespace stays Pub and no automatic discovery is implied |

Depends On:
- Unit 2 — produces: canonical baseline/original-route facts; consumed as: physical manifest identity before role lookup.
- Unit 6 — produces: resolved static roles and required constraints; consumed as: allowed-binding reference and contradiction validation.

### [ ] Unit 8: Validate complete local path declarations and access

Owner: Native local-demand proof and shared Plan file permission.
Boundary: One configured path requirement from raw declaration to admitted entry access.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Deliver the complete source:path/roots/entrypoint constraint through source-first acquisition, demanded target proof, typed target data failures and project-local name reuse. Extract/reuse the owner-ID/admitted-target file predicate and shared target-status mapper, including all existing callers, without faking pubspec source ownership. Release temporary demands and retain factual statuses rather than parsed documents.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `path-constraint` | A constrained occurrence has valid/malformed/other source, wrong or absent target package/name, missing/nonregular/escaping entry or operational uncertainty | Acquire and check the exact native declaration | Source/root/name/entry principal order yields the selected known violation or dependent unknown; valid local packages pass | Exact native map, optional version/null and extra-null-key rejection; constrained platform spelling limits; original routes and both allowed/actual roots observed; target absence is proved, not inferred from read failure |
| `declaration-access` | A physically admitted entry has known scope/owner state and a declaration role, including a manifest outside source scope | Evaluate declaration access and existing file modes | Target scope and binding-owner agreement precede same-owner/direct/layer/public; principal reasons/pointers agree with independent expected permission cases | Explicit source role grants no target privilege; local mapper is shared, no fake manifest source or duplicate policy engine |
| `bounded-target-work` | Several aliases/projects demand one canonical manifest, including an already decoded source with an unrelated section fault | Observe every demand then resolve target names and finish acquisition | Name reuse respects requesting project/canonical manifest/content, actual routes remain in the ledger and temporary memo/demands end with acquisition | Source name is reusable only after valid whole-document decode; root/owner proof and final recheck are not memo hits |
| `path-authority` | Existing policy/reference/guidance lacks source/path constraints and typed target failure distinctions | Amend its existing owning surfaces with the complete behavior | Form, permitted roots, package/name/entry and access semantics agree across contract, runtime, finite reference and guidance | No partial path rule is exposed, no solver or declaration-based origin inference is added |

Depends On:
- Unit 3 — produces: resource-owned canonical native folder/file observation; consumed as: constrained actual/allowed root and entry proof.
- Unit 7 — produces: binding registry and static/physical manifest-role admission; consumed as: path root references and owner-level entry access.

### [ ] Unit 9: Restrict literal nonlocal import spellings

Owner: Plan entry rules and named-boundary evaluation.
Boundary: Exact decoded source spelling under an independently proved nonlocal key.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Deliver module entrypoints/specifiers from closed immutable policy to existing named diagnostics. Preserve owner/name precedence, local/unresolved handling and factual key independence; include finite wrong-result challenges and corresponding normative/schema changes.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `literal-entry` | Different decoded spellings resolve to one proved package/library key, or package-looking spelling is local/unresolved | Check supported direct references and exports | Exact literal deny/closed allow uses its original pointer only under a proved nonlocal key | No URI/dot/separator/NFC normalization; owner/name principal denial ends dependent entry evaluation; no synthesized consumer-origin edge |
| `fixture-quarantine` | Ordinary names/paths vary and finite/fault evidence is available | Evaluate new-rule cases and inspect their production/evidence boundaries | No fixture identifier/pin becomes a privilege or recognizer and finite success is not credited as actual acquisition/process/platform acceptance | Expectations remain independent; use existing central directions and bounded owner review, no new general scanner |
| `literal-authority` | Existing module rule shape only contains name allow/deny | Extend the existing schema/contract/product/reference owners | Qualified entrypoint map and exact specifier semantics are consistent | Future target forms still reject until their producers and enforcement land |

Depends On:
- Unit 4 — produces: concrete pure codec and immutable exact-rule ownership; consumed as: module entrypoint role admission without a new runtime registry.

### [ ] Unit 10: Enforce actual package entry files before coverage

Owner: Successful package proof through pure fact and terminal repeated-facet admission.
Boundary: Requested compiler file in the actual packageUri namespace.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Deliver package targets including proved Flutter SDK packages, with one generation-level acquisition-key projection and short representable file facts through every affected constructor/conversion. Preserve actual compatible repeated suppliers until file reconciliation, then prepare file uncertainty before coverage; retain base key/public identity and the universal empty-allow fallback.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `package-entry` | Hosted/Git physical aliases, custom packageUri, public-to-private symlinks or nonportable actual files are selected | Check actual prepared package references | Rules compare the successful canonical namespace-relative file, while literal and base origin stay separate | Include Flutter SDK-package producer; no root/lib guess, new classifier read, native rename or fabricated unresolved key |
| `facet-agreement` | Same original occurrence/ordinal has compatible A/A, A/unavailable, A/B, A/unresolved, absent peers or conflicting base keys | Reconcile before coverage and evaluate entry rules | All actual proved positives must agree for file-dependent decisions; base conflict still withholds whole slots; literal findings survive genuine file unknown | Empty target allow denies without synthetic unknown, agreed exact deny retains precedence, counts/base wire facts remain truthful |
| `bounded-entry-work` | Repeated named references include requested and unrequested keys | Prepare one immutable acquisition view, acquire facts and evaluate the invocation | Only relevant file facets are projected/retained, with O(R) rule preparation and O(E+D+Q) exact matching | No long namespace/target memo, origin rejoin or work moved to query/freeze/cleanup |
| `package-entry-authority` | Existing provenance and contracts carry a proof key without the requested file facet | Extend existing proof, policy, repeat, acceptance and finite owners together | Actual package namespace, file uncertainty and empty-allow attribution are fully specified and enforced | Dart-library target syntax stays rejected until its SDK/embedder producers land |

Depends On:
- Unit 3 — produces: native provenance route correctness; consumed as: trusted successful package namespace proof.
- Unit 9 — produces: qualified entrypoint rule ownership and literal verdicts; consumed as: separate target role with fixed principal ordering.

### [ ] Unit 11: Apply entry rules to selected SDK and embedder files

Owner: Existing verified SDK and Flutter embedder proof producers.
Boundary: Successful native mapping to the shared named-file rule.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Enable dart target rules with both actual SDK-root and embedder-lib file projections, preserving ordinary selected raw prefix and exact successful embedder key. Use the already implemented common facet/coverage/empty-allow path without a second mapping or library catalogue.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `sdk-entry` | Ordinary SDK suffix mapping or genuine Flutter embedder lookup selects a canonical file, mismatches, or yields an unavailable requested facet | Check the actual compiler-selected target | SDK-root-relative and embedder-lib-relative rules use their distinct successful namespaces and unchanged keys/public URIs | Full-key proof is not selector-grammar filtered; no catalogue, extra join or URI-derived filename; finite examples do not certify SDK execution |
| `sdk-entry-authority` | Contracts/guidance admit SDK names but not exact physical file restrictions | Extend matching policy/provenance/acceptance/finite owners | Both SDK proof algorithms and shared entry verdicts are stated accurately | Current runtime capability and actual prepared-route limits remain; no TypeScript support claim |

Depends On:
- Unit 10 — produces: complete shared file-facet rule, request projection and pre-coverage reconciliation; consumed as: both SDK mapping producers and dart target syntax.

### [ ] Unit 12: Establish cross-project terminal admission evidence

Owner: Invocation raw gate, terminal Assessment and their actual integration route.
Boundary: One cross-owner invariant from terminal retirement through eligible facts and coverage.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Establish actual contradictory-supplier and independent-project scenarios for new declaration/owner/file facts, covering terminal retirement, raw order, project-local reuse and pre-coverage uncertainty. Repair an exposed owning integration defect at its common owner; local safety is already required in every earlier producer slice, not deferred here.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `terminal-admission` | Actual projects supply conflicting bytes/aliases or compatible repeated facets and another project has a known independent violation | Finish handle retirement, merge observations and publish the check | Every raw-invalidated project's facts are withheld before decisions; genuine new unknowns downgrade coverage; independent findings and authentic counts survive | No reassignment, baseline privilege, cross-project memo transfer or policy evaluation followed by erasure; no partial report before terminal publication |

Depends On:
- Unit 8 — produces: demanded declaration proof and owner admission facts; consumed as: real multi-supplier conflict populations.
- Unit 11 — produces: all supported named-file producers with common uncertainty; consumed as: actual terminal coverage/conservation scenarios.

### [ ] Unit 13: Establish delivered cancellation across declaration acquisition

Owner: Existing invocation cancellation, pre-SDK transactions and terminal process delivery.
Boundary: Delivered cancellation across source-first and target-demand work.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Establish actual delivery and retained-result scenarios for cancellation before/between source and demanded-target transactions, including warm SDK preparation and terminal cleanup/output. Keep input-mutation recheck evidence with the earlier native/target owner slices; this unit closes the distinct cancellation delivery order without a general test catch-up tail.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `delivered-cancellation` | A real signal is delivered before or between actual source/target transactions after independent evidence completes | Continue through the existing cancellation/retirement/output route | No later demanded work is issued, skipped work is unknown, completed violations remain and final delivery is incomplete/2 | Already-issued sync work may settle; no pre-SDK prefix transfer, fabricated empty/absence, project execution or unsupported exact stock inner-phase timing claim |

Depends On:
- Unit 8 — produces: both actual pre-SDK acquisition phases and compact completed facts; consumed as: delivered-cancellation stop/retention boundaries.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `owner-separation-evidence` | `compatible-cutover`, `declaration-access` | `TEST` | Existing module-direction authority, returned Plan decisions and real declaration/import reports for independent direct/layer/public cases | Declaration-owner entry access is absent and no current route exercises the extracted owner-ID seam; an isolated old-decision witness cannot evaluate that access correctly | Current directions remain valid and all three access modes give independently expected reasons/pointers | Combine current production reachability enforcement and actual permission behavior; a graph pass alone cannot prove shared semantics, nor can mode parity without independent expectations | Separate declaration policy accidentally allows private/layer-forbidden access while modes agree with each other; independent denial and pointer expectations must fail | `EXTEND_COVERAGE` | Existing `test/module_structure_test.dart`, `test/plan_test.dart` and owner-scoped declaration access family | `owner-separation-admission` |
| `closed-generation-evidence` | `closed-generation`, `required-presence`, `central-placement`, `path-constraint`, `literal-entry`, `package-entry`, `sdk-entry` | `TEST` | Existing Plan load/query suites plus schema/runtime conformance and actual acquisition controls for each admitted increment | Current loader rejects the new shape; admission witness is that specific absent capability, while later semantic tests use an admitted signature-compatible old-decision witness | Both dialects accept exactly the delivered forms, reject original offending pointers before effects and retain immutable decisions after container/file mutation | Include scoped npm-looking/unknown source/role/binding and impossible required cases; schema-only acceptance or compile success cannot prove semantic refs, immutability or no effects | Validator accepts an unknown profile or publishes a mutable map while fixtures parse; rejected-input acquisition controls and post-mutation decision checks must fail | `EXTEND_COVERAGE` | Existing `test/plan_test.dart`, Plan-loading family and `test/contracts/json_schema_test.dart` | `closed-generation-admission` |
| `compatible-cutover-evidence` | `compatible-cutover` | `TEST` | Existing Plan/declaration and captured CLI suites with paired legacy, inactive and newly active policies; direct current-consumer inspection | Existing code has neither the collection-map cutover nor opt-in overrides; existing legacy-only greens alone do not exercise the replacement | Old results/projections, real hashes and counts remain correct, inactive routes issue no new selected reads, and all replacement consumers enforce new rules | Preserve actual different policy hashes and verify read attempts separately; a compiling constructor migration or equal fixture counts is insufficient | An old consumer ignores only overrides or inactive companion is read without changing results; new-rule findings and actual inactive read controls must fail | `EXTEND_COVERAGE` | Existing `test/plan_test.dart`, `test/dart_declarations_test.dart`, `test/cli_test.dart` | `compatible-cutover-admission` |
| `public-delivery-evidence` | `compatible-cutover`, `override-main`, `override-companion`, `required-presence`, `central-placement`, `path-constraint`, `literal-entry`, `package-entry`, `sdk-entry`, `delivered-cancellation` | `RUNTIME` | Existing actual check/provenance/Flutter/CLI process owners and SDK-installed command route, extended only for delivered rule families | Current executable rejects the new policy and cannot deliver its dependency findings; inner semantic witnesses are separate from this transport absence | Actual process exit, framed complete JSON2, stdout/stderr, attribution and retained findings agree with independently specified expected results | Run genuine prepared routes on named hosts/candidate revision; captured CLI, source VM, finite JSON or an unexecuted workflow cannot certify installed/standalone/platform delivery | Captured CLI is correct but executable loses project/pointer or prints logs to stdout; actual installed process frame/stream/exit comparison must fail | `EXTEND_COVERAGE` | Existing check/provenance/Flutter process suites and installed-command owning family described by the Dart/CI guides | `public-delivery-admission` |
| `physical-entry-evidence` | `literal-entry`, `package-entry` | `TEST` | Genuine prepared package compiler checks with physical aliases, custom packageUri, public-to-private links and independently chosen file/spelling expectations | Current named targets discard the selected library file and ignore entry rules; an admitted old-decision witness permits the private actual file | Actual namespace-relative file and exact literal yield distinct expected decisions, with unchanged base provenance/public URI and local/unresolved controls | Include real Flutter SDK-package producer and native representability controls; supplied named facts alone cannot certify physical joins | Implementation compares public.dart spelling or root/lib and accepts a private physical target; actual canonical-target denial and custom-namespace cases must fail | `EXTEND_COVERAGE` | Existing `test/dart_package_origins_test.dart`, `test/dart_package_adversarial_test.dart`, `test/dart_flutter_test.dart` and owning entry-rule family | `physical-entry-admission` |
| `sdk-entry-evidence` | `sdk-entry` | `TEST` | Genuine prepared SDK/Flutter compiler mapping checks and independently selected native mapping/target controls | Current successful SDK/embedder proof transports only the key, so an admitted old-decision witness cannot enforce physical files | Ordinary suffix URI and exact embedder lookup use their respective proved root-relative file, correct key and unchanged URI; unavailable requested proof remains unknown as selected | Distinguish real prepared origin from bounded mapping substitution; no finite SDK name table, fabricated key or extra resolver read | Ordinary SDK dirname is guessed or embedder full key is truncated; distinct physical target/full-key and mismatch controls must fail | `EXTEND_COVERAGE` | Existing `test/dart_flutter_test.dart`, prepared SDK entry owning family and relevant real process owners | `sdk-entry-admission` |
| `facet-agreement-evidence` | `facet-agreement`, `sdk-entry` | `TEST` | Existing actual-operand Assessment seam and genuine adapter extraction, inspecting final facts/unknowns/principal pointers and file/project coverage | Current named evidence has no file facet and current reconciliation cannot detect a file-only dissent before coverage | A/unavailable and A/B are unknown when needed, A/unresolved and absent peers do not dissent, base conflict withholds slots and empty allow remains known without unused-file unknown | Preserve all actual compatible proved suppliers before wire dedup and genuine unrelated unknowns; isolated Plan or final wire equality is insufficient | A duplicate positive unavailable facet is deduplicated before comparison, or empty allow produces synthetic unknown; exact final facts/status/pointer expectations must fail | `EXTEND_COVERAGE` | Existing `test/inspection_test.dart` repeated-evidence family and owning named-entry adapter cases | `facet-agreement-admission` |
| `placement-evidence` | `central-placement` | `TEST` | Actual source-empty registered roots and companion files with independent infra/app/utility expectations and resource ledger | Current selection only visits active section rules; a registration-only foreign root and central placement are unexpressed | Required infra absence and app/utility foreign-root findings coexist correctly; empty placement lists close all registered roots | Include stable binding aliases and app-manifest/infra-use-owner separation; a registry parser or supplied finite rows cannot establish all-root acquisition | Collector skips a registration-only utility root and reports clean; actual observed file and foreign-root finding expectations must fail | `EXTEND_COVERAGE` | Existing `test/dart_declarations_test.dart` registry/placement family and corresponding Plan admission coverage | `placement-admission` |
| `raw-presence-evidence` | `override-main`, `override-companion`, `required-presence` | `TEST` | Actual strict source documents, independent section/file outcomes and name-completeness states through Inspection | Baseline ignores overrides and has no negative presence proof; the required old-decision witness supplies only positive flat rows | Base/companion occurrences remain independent; required is exact section/root; numeric invalid-key scans coexist with valid missing/present proof; failed/incomplete scans never imply absence | Include null/replacement, absent companion versus missing base, syntax/duplicate/nonmapping/bad section and unfinished enumeration; an explicit empty supplied set does not prove enumeration | Effective merge erases a forbidden base or malformed base becomes empty and produces required missing; independent raw-file findings and known-versus-unknown assertions must fail | `EXTEND_COVERAGE` | Existing `test/dart_declarations_test.dart` native raw-name/presence family | `raw-presence-admission` |
| `manifest-role-evidence` | `manifest-role`, `required-presence`, `path-constraint` | `TEST` | Actual lexical/canonical manifest aliases and Plan load/Inspection role admission for the complete D-008 table | Baseline bindings have no role field/physical role reconciliation; admitted old-decision behavior cannot detect same-file different-role ambiguity | Positive lexical contradiction rejects before acquisition; runtime role ambiguity affects only dependent proof while independent findings survive | Admit actual portable physical identity before owner; include known nonowned versus unavailable, non-NFC, canonical escape and two bindings of one physical main manifest | Explicit role grants a hidden owner behind exclude or canonical alias chooses the first role; contrary table outcomes and retained independent finding assertions must fail | `EXTEND_COVERAGE` | Existing Plan and declaration owning suites with real alias/role cases | `manifest-role-admission` |
| `path-validity-evidence` | `path-constraint` | `TEST` | Actual local directories/manifests/entry files through demanded native acquisition, normalized facts and Plan verdicts | Baseline reads declaration names only and erases typed YAML errors; admitted old-decision behavior accepts a wrong source/target as long as name is permitted | Every source/root/name/entry stage returns the independently expected principal known violation or dependent unknown | Include version optional/null, other/extra-null key, scalar/null, native absolute/relative/invalid platform forms, absent/nonregular package/manifest/entry, typed invalid target and operational faults; YAML shape alone is insufficient | A failed read is treated as target absence or duplicate target YAML becomes generic unknown instead of stable violation; paired known-invalid/operational cases must fail distinctly | `EXTEND_COVERAGE` | Existing `test/dart_declarations_test.dart`, `test/dart_provenance_inputs_test.dart` and owner-scoped constrained target family | `path-validity-admission` |
| `entry-access-evidence` | `declaration-access` | `TEST` | Independent permission truth table through returned Plan file modes and actual path declarations, including source manifest outside scope | Baseline lacks declaration-owner-to-entry access; the old-decision witness cannot perform the new check | Known target scope failure, binding-owner mismatch, same-owner and cross-owner direct/layer/public results and pointers match independent expectations | Verify mode parity and independent truth, not only equality between two calls; no pubspec ownership forgery or explicit-role privilege | Same-owner shortcut runs before actual entry-owner admission and accepts a private/mismatched file; target-status and independent boundary expectations must fail | `EXTEND_COVERAGE` | Existing `test/plan_test.dart`, declaration access family and current local-target diagnosis owner | `entry-access-admission` |
| `native-walk-evidence` | `invalid-native-walk`, `valid-terminal-absence` | `TEST` | Actual native entries/links compared with shared trace and both concrete acquisition transports on each claimed host | Current trace collapses ordinary missing/file intermediates, including the both-absent counterexample | Kernel-order valid routes and terminal absence are distinguished from every invalid continuation, with truthful completed hop/prefix/parent evidence | Include recursive symlink target plus outer continuation, file plus dot, dangling alias and inaccessible parent; final endpoint equality/absence or mocks alone cannot detect the failure | Both invalid missing/../missing and valid alias/../missing end absent and appear equivalent; intermediate traversability/parent evidence and false-input rejection must fail the bad case | `EXTEND_COVERAGE` | Existing `test/physical_paths_test.dart`, `test/observations_test.dart` and synchronous resource observation family | `native-walk-admission` |
| `native-origin-evidence` | `native-origin-routes` | `TEST` | Actual prepared path/workspace/embedder origin joins with raw routes whose lexical and native endpoints differ | Current callers normalize declared/workspace/embedder native paths before trace | Actual native target determines origin and observations; existing normalized/URI controls remain unchanged | Observe existing provider transaction, no duplicated full observe and no new origin heuristic; direct trace tests alone miss caller normalization | Shared trace is repaired but caller still collapses alias/../core; actual compiler/provenance result and recorded original-route expectations must fail | `EXTEND_COVERAGE` | Existing package/workspace/Flutter provenance suites and `test/dart_provenance_inputs_test.dart` | `native-origin-admission` |
| `native-replay-evidence` | `original-route-replay`, `baseline-change-locations`, `path-constraint`, `package-entry`, `sdk-entry` | `TEST` | Actual native baselines, warm copied observations and recheck mutations, including newly acquired target manifests/entries | Current observations retain URI only and both recheck and changed diagnostic paths reconstruct it | New/old hop changes and absent appearances cause incomplete with actual old canonical/safe-absent location; normalized legacy aliases preserve output | Inspect inputs, aliases, changed_inputs, diagnostic path and actual old/final filesystem state; JSON validity or old-hop-only replay is not sufficient | Retarget yields other/core or lexical declaring/core in changed output while actual/missing appearance is missed; baseline location and incomplete assertions must fail | `EXTEND_COVERAGE` | Existing observation/provenance/declaration mutation suites, `test/dart_package_mutations_test.dart` and native process owning family | `native-replay-admission` |
| `acquisition-isolation-evidence` | `acquisition-isolation`, `override-companion`, `path-constraint` | `TEST` | Real per-project reads, independently failed files/sections, eager completed facts and cold/warm SDK failure | Existing source transaction has one file and no demanded target phase, so old evidence cannot preserve those new independent populations | Completed other-file/section facts survive and actual providers retain correct suppliers; parse state ends before yield and SDK replay excludes declaration prefixes | Distinguish actual decode/read work and listing history, inspect bounded retained state; correct final counts alone do not prove lifetime/supplier isolation | Warm prepare replays another project's source prefix or bad section clears valid source name reused as a target; observed suppliers and independent findings must fail | `EXTEND_COVERAGE` | Existing `test/dart_declarations_test.dart`, provenance input and SDK preparation owning families | `acquisition-isolation-admission` |
| `delivered-cancellation-evidence` | `delivered-cancellation` | `RUNTIME` | Actual delivered post-Plan cancellation with source/target transaction observations, runtime retirement and real process framing | Baseline has no target-demand phase; existing cancellation coverage cannot exercise its stop/retention order | No later read/decode/target operation is issued after delivery, completed findings remain, skipped demanded work is unknown and actual result is incomplete/2 | Record actual delivery/host and phase boundaries; distinguish issued sync work, bounded test seam versus stock timing, and captured CLI versus actual process | A pre-completed boolean cancellation passes while a delivered signal allows another target read; delivered event/read order and retained-result checks must fail | `EXTEND_COVERAGE` | Existing runtime/declaration cancellation and real process owning families, extending current internal seams only when necessary | `delivered-cancellation-admission` |
| `terminal-admission-evidence` | `terminal-admission` | `TEST` | Actual multiple project suppliers, terminal handles, raw row order and final reports, supplemented by emitted terminal-process observation | Baseline coverage occurs before new owner/file unknown preparation; a signature-compatible old-projection witness reports complete with the new genuine uncertainty | Raw-conflicted projects supply no verdicts; new unknowns precede coverage and counts/facts/independent violations remain authentic | Observe retirement and absence of disputed evaluation, not only final diagnostic presence; preserve project/local raw order and no intermediate publication | Raw baseline is privileged, a bad project evaluates then erases findings, or unknown arrives after coverage; supplier/assessment event and final coverage/conservation assertions must fail | `EXTEND_COVERAGE` | Existing `test/inspection_test.dart`, declaration cross-project integration and terminal lifecycle owning families | `terminal-admission-admission` |
| `source-work-evidence` | `bounded-source-work` | `TEMPORARY_REPRODUCER` | Bounded actual semantic decode/selected-read traces plus owner-lifetime inspection across roles, repeated edges, aliases, queries and terminal cleanup | Current one-file/two-section code has no established work/lifetime evidence for extended raw inputs | Source attempts and retained ownership obey the explicit per-logical-document/phase bound with no deferred parse work | Separate declaration decoding from provenance/recheck; do not add permanent production counters or use wall time/aggregate I/O as proof | Parsing is repeated for each import or hidden during freeze while report stays correct; actual phase-attributed semantic-attempt trace must fail the bound | `NONE` | None | None |
| `target-work-evidence` | `bounded-target-work` | `TEMPORARY_REPRODUCER` | Actual demanded-route and target-name decode traces with alias/project/content variants, then retained-state inspection | No current demanded-target memo exists; old per-demand decoding is the bounded negative witness | Each route is observed; name reuse is bounded by requesting project/canonical manifest/content and temporary objects end on schedule | A cheap temporary faithful trace plus current identity/functional regression owners suffices; a cache-hit counter or total read count cannot prove route completeness | Memo keyed only by name or shared across projects hides changed content/routes; independent per-route ledger/content outcomes and decode traces must fail | `NONE` | None | None |
| `entry-work-evidence` | `bounded-entry-work` | `TEMPORARY_REPRODUCER` | Plan preparation/matching and producer-lifetime traces for requested/unrequested named populations, with bounded source inspection | Current proof drops namespaces and has no selected-capture invariant; always-capture/re-resolution is the negative witness | One immutable view/index generation, only relevant short facets and no extra origin work or long-pair cache | Verify actual workloads/lifetimes, not exact helper/container names or latency; keep temporary instrumentation out of committed production | Every SDK edge computes a file despite unrelated rules or Assessment reacquires namespaces; attributed projection/origin-attempt trace and retained-state inspection must fail | `NONE` | None | None |
| `fixture-quarantine-evidence` | `fixture-quarantine` | `MANUAL_INSPECTION` | Bounded changed-owner recognition/direction review and independent ordinary-input/evidence-route comparison | New rules lack established quarantine/route accounting; current finite names alone cannot establish their native behavior | All new cases use ordinary configured facts without fixture-based privileges, production expectation calls or overstated acceptance | Retained owning tests provide ongoing functional protection; do not add a general scanner or a second fixture inventory solely for certification | A fixture-specific branch or production-derived expected result makes selected cases pass; varied ordinary input comparison and direct changed-owner dependency/recognition inspection must reject it | `NONE` | None | None |
| `normative-authority-evidence` | `walk-authority`, `replay-authority`, `origin-authority`, `override-authority`, `companion-authority`, `required-authority`, `placement-authority`, `path-authority`, `literal-authority`, `package-entry-authority`, `sdk-entry-authority` | `MANUAL_INSPECTION` | Bidirectional review of each changed normative owner against actual corresponding module/report/process behavior and the design | Current name-only/override limits and native trace/replay descriptions do not describe the selected extension | All I-001/I-003/I-004 transitions accurately state delivered scope, precedence, identity and actual evidence limits with valid changed links | Prose token matching, copied tables and parsers do not prove meaning; behavioral proof remains in its owning rows, no permanent wording test is added | Documents agree with each other but claim TS support or effective override merging; direct code/observable-route and exclusion comparison must reject the contradiction | `NONE` | None | None |
| `receipt-evidence` | `receipt-integrity` | `STRUCTURED_DATA_CHECK` | Existing independent manifest enumeration/hash owner; from repository root: `dart --suppress-analytics run contracts/run_tests.dart --manifest-only` | The bundle's changed settled files make the previous receipt stale | Exact inventory and each final byte hash agree; changed/missing/unlisted byte states are rejected | Receipt checks only inventory/bytes, not grammar, comparator semantics or runtime acceptance; preserve existing bundle boundary | A normative/schema/fixture file changes without a receipt update and other tests stay green; exact inventory/hash mismatch must fail | `UPDATE_EXISTING` | `contracts/manifest.json` | None |
| `finite-sensitivity-evidence` | `override-main`, `override-companion`, `required-presence`, `central-placement`, `path-constraint`, `literal-entry`, `package-entry`, `sdk-entry`, `facet-agreement` | `TEST` | Existing linked finite comparator and contract suites, using independently hand-specified correct and otherwise-valid wrong results | Current comparator handles only old name rules and cannot reject wrong new entry/required/placement/constraint outcomes | Correct pairs are accepted and each incorrect/omitted verdict, principal pointer or project/source/file/collection attribution is rejected in the declared domain | Supply keys, physical/source-form/completeness/occurrence facts independently; compare only new-rule owned-source and explicit binding facts, not unrelated discovery/operational diagnostics; production predicates and malformed unrelated JSON are rejected proxies | Comparator silently skips a new role while production tests pass; deliberately wrong semantic result/pointer on an otherwise valid report must be rejected | `EXTEND_COVERAGE` | Existing `test/contracts/public_contract_test.dart`, `test/contracts/public_boundary_test.dart`, linked regression registrations and `contracts/json/entrypoint_oracle.dart` | `finite-sensitivity-admission` |

## Permanent Artifact Admissions

### `owner-separation-admission`: Preserve policy and evidence ownership

Covers: `compatible-cutover`, `declaration-access`
Impact: `EXTEND_COVERAGE`
Failure family: new declaration access duplicates permission or crosses a forbidden capability boundary
Failure mode or stable invariant: only pure Plan decides shared file permission while adapters acquire facts
Verification owner: existing module-direction and Plan/Inspection access owners
Current verification gap: no declaration-owner entry consumer exists to challenge those boundaries
Failing witness: a signature-compatible old decision path cannot enforce declaration entry permission
Durable and refactor-stable value: prevents privilege bypass through a new consumer; extend nearest directions and independent permission cases instead of freezing helper names or creating another graph
Artifact target: Existing `test/module_structure_test.dart`, `test/plan_test.dart` and owner-scoped declaration access family

### `closed-generation-admission`: Admit immutable closed new policy

Covers: `closed-generation`, `required-presence`, `central-placement`, `path-constraint`, `literal-entry`, `package-entry`, `sdk-entry`
Impact: `EXTEND_COVERAGE`
Failure family: malformed new configuration or caller mutation changes admitted authority
Failure mode or stable invariant: exact references and original pointers are validated before effects and remain immutable
Verification owner: existing Plan loading and schema/runtime conformance suites
Current verification gap: new shapes and roles are rejected rather than semantically validated
Failing witness: exact new forms fail current admission and downstream old-decision witnesses ignore their restrictions
Durable and refactor-stable value: prevents false permission and unintended acquisition; extend existing load/query cases with source-owned grammar, no separate recognizer or serialization snapshot inventory
Artifact target: Existing `test/plan_test.dart`, Plan-loading family and `test/contracts/json_schema_test.dart`

### `compatible-cutover-admission`: Preserve old consumers through the new section seam

Covers: `compatible-cutover`
Impact: `EXTEND_COVERAGE`
Failure family: atomic representation replacement leaves stale or newly active consumers
Failure mode or stable invariant: old policy/query behavior and inactive acquisition remain unchanged outside selected native corrections
Verification owner: existing Plan, declaration and captured CLI owners
Current verification gap: current tests do not exercise old behavior through a native collection/occurrence replacement
Failing witness: an old-section consumer ignores the newly active override in a compatible value witness
Durable and refactor-stable value: protects a real multi-owner cutover and no-rule reads; add paired cases to current owners rather than a mirrored old/new implementation or broad snapshot suite
Artifact target: Existing `test/plan_test.dart`, `test/dart_declarations_test.dart`, `test/cli_test.dart`

### `public-delivery-admission`: Deliver new diagnostics through the actual executable

Covers: `compatible-cutover`, `override-main`, `override-companion`, `required-presence`, `central-placement`, `path-constraint`, `literal-entry`, `package-entry`, `sdk-entry`, `delivered-cancellation`
Impact: `EXTEND_COVERAGE`
Failure family: correct in-process decisions are lost or malformed at actual process/installation delivery
Failure mode or stable invariant: actual executable retains JSON2 framing, attribution, exit precedence and clean streams
Verification owner: current real check/provenance/Flutter/installed-command process owners
Current verification gap: existing process cases deliver old name rules, not new result categories or file/presence uncertainty
Failing witness: the old executable rejects new input instead of delivering its requested findings
Durable and refactor-stable value: protects external consumers at a distinct boundary; reuse prepared process owners and one bounded representative per distinct delivery risk, avoiding duplicate compiler matrices in process tests
Artifact target: Existing check/provenance/Flutter process suites and installed-command owning family described by the Dart/CI guides

### `physical-entry-admission`: Preserve actual package file and literal independence

Covers: `literal-entry`, `package-entry`
Impact: `EXTEND_COVERAGE`
Failure family: alias spelling or guessed library namespace bypasses actual package-file rules
Failure mode or stable invariant: successful canonical packageUri-relative file remains independent of decoded source spelling
Verification owner: existing genuine prepared package/Flutter origin and entry-rule owners
Current verification gap: key-only proof cannot distinguish these new target and literal decisions
Failing witness: admitted old behavior allows the actual private target and loses the custom selected namespace
Durable and refactor-stable value: catches practical alias/private-entry bypass; extend genuine origin fixtures, with finite decisions retained for cheap algebra instead of duplicating native proof in a mock
Artifact target: Existing `test/dart_package_origins_test.dart`, `test/dart_package_adversarial_test.dart`, `test/dart_flutter_test.dart` and owning entry-rule family

### `sdk-entry-admission`: Preserve selected SDK and embedder file proof

Covers: `sdk-entry`
Impact: `EXTEND_COVERAGE`
Failure family: ordinary SDK and embedder roots or keys are conflated
Failure mode or stable invariant: each successful native mapping supplies its own namespace/file with unchanged proof key
Verification owner: existing prepared SDK and Flutter mapping owners
Current verification gap: current SDK facts do not transport files for target comparison
Failing witness: admitted old SDK decisions ignore physical file restrictions
Durable and refactor-stable value: protects trusted-library boundary with distinct compiler mapping algorithms; reuse current genuine preparations and bounded mapping controls, not a copied SDK catalogue or another downloaded origin
Artifact target: Existing `test/dart_flutter_test.dart`, prepared SDK entry owning family and relevant real process owners

### `facet-agreement-admission`: Reconcile all actual positive file witnesses

Covers: `facet-agreement`, `sdk-entry`
Impact: `EXTEND_COVERAGE`
Failure family: wire dedup or incorrect uncertainty handling produces false entry permission or false incomplete
Failure mode or stable invariant: actual compatible proved peers agree before needed file comparison, with universal empty-allow denial
Verification owner: current Assessment repeated-evidence seam and adapter extraction owner
Current verification gap: repeated endpoint tests have no optional physical file dimension
Failing witness: a signature-compatible old reconciliation loses file-only dissent before coverage
Durable and refactor-stable value: protects silent false-clean and false-unknown outcomes; extend one independent operand table and real extraction controls rather than helper-call assertions or duplicate per-language reconciliation tests
Artifact target: Existing `test/inspection_test.dart` repeated-evidence family and owning named-entry adapter cases

### `placement-admission`: Inspect the complete explicit root registry

Covers: `central-placement`
Impact: `EXTEND_COVERAGE`
Failure family: unused or registration-only foreign declarations escape checking
Failure mode or stable invariant: central qualified placement checks all registered raw occurrences without granting import permission
Verification owner: existing native declaration registry and Plan admission owners
Current verification gap: only active local section bindings are currently acquired
Failing witness: a registration-only utility root is absent from the current selection and can hide a forbidden declaration
Durable and refactor-stable value: protects no-import and future-registry-entry cases at the acquisition boundary; reuse temporary source-empty roots and current provider rather than a recursive scanner or replicated root deny lists
Artifact target: Existing `test/dart_declarations_test.dart` registry/placement family and corresponding Plan admission coverage

### `raw-presence-admission`: Preserve raw occurrences and complete required absence

Covers: `override-main`, `override-companion`, `required-presence`
Impact: `EXTEND_COVERAGE`
Failure family: effective merge or incomplete enumeration corrupts native name evidence
Failure mode or stable invariant: each raw occurrence is independent and only complete native names establish absence
Verification owner: current strict native declaration transaction suite
Current verification gap: overrides and negative required evidence are absent from current flat rows
Failing witness: old selection omits overrides and old positive-only evidence cannot establish exact required presence
Durable and refactor-stable value: avoids false success or wrong missing-dependency diagnosis; extend coherent document/collection cases using current strict reads, not private map-shape tests or a second parser
Artifact target: Existing `test/dart_declarations_test.dart` native raw-name/presence family

### `manifest-role-admission`: Admit physical manifest roles without guessing

Covers: `manifest-role`, `required-presence`, `path-constraint`
Impact: `EXTEND_COVERAGE`
Failure family: lexical/canonical ownership disagreement silently grants a declaration role
Failure mode or stable invariant: the complete D-008 role table isolates dependent uncertainty and retains independent findings
Verification owner: Plan role admission and real declaration identity owners
Current verification gap: no manifest-role field or physical association exists
Failing witness: an admitted old-role witness cannot detect same physical main manifest assigned different modules
Durable and refactor-stable value: protects architectural privilege at actual alias boundaries; use bounded real aliases/ordinary names and independent expected states rather than a new physical identity registry for tests
Artifact target: Existing Plan and declaration owning suites with real alias/role cases

### `path-validity-admission`: Prove the constrained local target

Covers: `path-constraint`
Impact: `EXTEND_COVERAGE`
Failure family: name-only or catch-all decode handling permits an invalid source/package/entry
Failure mode or stable invariant: exact native form, permitted physical root, package identity and regular contained entry are proved in principal order
Verification owner: native declaration/local-demand and provenance-input owners
Current verification gap: declaration values and constrained target validity are not inspected
Failing witness: admitted old name-only behavior accepts wrong source/name/entry or erases typed invalid target distinctions
Durable and refactor-stable value: prevents silent wrong-package access; reuse actual small local packages and nearest read/decoder seam, extending stable stage outcomes instead of parsed-YAML snapshots or global exception tests
Artifact target: Existing `test/dart_declarations_test.dart`, `test/dart_provenance_inputs_test.dart` and owner-scoped constrained target family

### `entry-access-admission`: Apply the shared owner-to-entry boundary

Covers: `declaration-access`
Impact: `EXTEND_COVERAGE`
Failure family: explicit manifest role or same-owner shortcut bypasses actual target admission
Failure mode or stable invariant: scope and binding owner precede shared direct/layer/exact-public permission
Verification owner: existing Plan permission and Inspection local-target owners
Current verification gap: current file predicates require a source path rather than a legitimate declaration role
Failing witness: old decisions cannot evaluate manifest-outside-scope access without faking source ownership
Durable and refactor-stable value: prevents private/layer privilege bypass; use independent truth plus parity through current modes instead of asserting one helper name or introducing a separate test policy engine
Artifact target: Existing `test/plan_test.dart`, declaration access family and current local-target diagnosis owner

### `native-walk-admission`: Reject invalid continuations before absence

Covers: `invalid-native-walk`, `valid-terminal-absence`
Impact: `EXTEND_COVERAGE`
Failure family: an invalid kernel walk is accepted as an absent or present lexical endpoint
Failure mode or stable invariant: every intermediate is traversable before dot/child continuation and only the actual terminal may be absent
Verification owner: shared native trace and both physical observation transport owners
Current verification gap: current ordinary intermediate types are discarded and endpoint-only controls miss both-absent routes
Failing witness: missing/../missing and file/../exists collapse in the current trace despite invalid original native walks
Durable and refactor-stable value: protects a shared filesystem cause with realistic inputs; extend real native cases at both transports, using temporary fault controls only for access errors instead of a new full segment ledger or mocked resolver proof
Artifact target: Existing `test/physical_paths_test.dart`, `test/observations_test.dart` and synchronous resource observation family

### `native-origin-admission`: Preserve original path semantics at existing callers

Covers: `native-origin-routes`
Impact: `EXTEND_COVERAGE`
Failure family: a provenance caller normalizes native text before the corrected common trace
Failure mode or stable invariant: actual native declared/lock/workspace/embedder endpoint determines proof
Verification owner: current prepared provenance and resource transaction owners
Current verification gap: direct trace checks cannot detect premature normalization in origin callers
Failing witness: native alias/../core and lexical normalized path resolve to different actual directories
Durable and refactor-stable value: closes a real shared-caller bypass beyond primitive tests; reuse current prepared origin setups and a small ordinary route family, not repeated compiler matrices or another origin implementation
Artifact target: Existing package/workspace/Flutter provenance suites and `test/dart_provenance_inputs_test.dart`

### `native-replay-admission`: Preserve acquired route and baseline output identity

Covers: `original-route-replay`, `baseline-change-locations`, `path-constraint`, `package-entry`, `sdk-entry`
Impact: `EXTEND_COVERAGE`
Failure family: URI normalization or old-hop-only replay hides change or fabricates its location
Failure mode or stable invariant: every original native route and old hop is replayed, with truthful baseline changed locations
Verification owner: immutable observation, warm SDK replay and final identity owners
Current verification gap: original native routes are not stored and diagnostic projection independently parses the URI
Failing witness: raw alias/../core loses its native route in File.uri and subsequent replay/location can follow the lexical endpoint
Durable and refactor-stable value: protects freshness and user attribution through a shared immutable seam; extend existing mutation cases and warm copies, avoiding helper identity locks or a second location mirror
Artifact target: Existing observation/provenance/declaration mutation suites, `test/dart_package_mutations_test.dart` and native process owning family

### `acquisition-isolation-admission`: Preserve compact independent pre-SDK evidence

Covers: `acquisition-isolation`, `override-companion`, `path-constraint`
Impact: `EXTEND_COVERAGE`
Failure family: new file/target transactions lose completed evidence or transfer state between projects
Failure mode or stable invariant: eager completed facts survive independent faults, parse state dies before yield and SDK replay owns only its suffix
Verification owner: current declaration admission, SDK preparation and resource suppliers
Current verification gap: current one-document acquisition has no companion/local-demand population or target reuse path
Failing witness: old transaction/state boundaries cannot preserve independently completed new-file/target evidence
Durable and refactor-stable value: prevents false clean/incomplete reports and supplier poisoning; extend current owning fault cases with actual reads and bounded lifetime inspection instead of permanent YAML caches or new public hooks
Artifact target: Existing `test/dart_declarations_test.dart`, provenance input and SDK preparation owning families

### `delivered-cancellation-admission`: Stop and retain work after real signal delivery

Covers: `delivered-cancellation`
Impact: `EXTEND_COVERAGE`
Failure family: a delivered signal permits later local-demand work or loses completed findings
Failure mode or stable invariant: observed cancellation stops issuance, marks skipped work unknown and retains terminal incomplete delivery
Verification owner: invocation runtime, source/target admission and actual process owners
Current verification gap: existing cancellation cases cannot reach the new target-demand transaction boundaries
Failing witness: the baseline lacks the target phase; a compatible old-stop-boundary witness issues a later target after delivered cancellation
Durable and refactor-stable value: distinct cross-owner temporal delivery merits actual process evidence; reuse existing signal/fault boundaries and prepared setup, not an instantaneous-cancellation promise or fixture-name branch
Artifact target: Existing runtime/declaration cancellation and real process owning families, extending current internal seams only when necessary

### `terminal-admission-admission`: Preserve terminal eligibility before coverage

Covers: `terminal-admission`
Impact: `EXTEND_COVERAGE`
Failure family: new owner/file facts cross the raw gate or arrive after coverage projection
Failure mode or stable invariant: terminal retirement and raw conflicts precede eligible evaluation and new uncertainty precedes coverage
Verification owner: invocation conflict/Assessment integration and terminal lifecycle owners
Current verification gap: current coverage ordering has no new owner/file facet preparation and old tests do not exercise their actual supplier populations
Failing witness: a signature-compatible old-projection witness retains complete coverage despite genuine new file uncertainty
Durable and refactor-stable value: independently valuable cross-owner proof beyond nearest local cases; reuse real supplier/fault scenarios and authentic event/result observations rather than duplicate local suites or require production edits when current integration is already correct
Artifact target: Existing `test/inspection_test.dart`, declaration cross-project integration and terminal lifecycle owning families

### `finite-sensitivity-admission`: Reject wrong finite new-rule results

Covers: `override-main`, `override-companion`, `required-presence`, `central-placement`, `path-constraint`, `literal-entry`, `package-entry`, `sdk-entry`, `facet-agreement`
Impact: `EXTEND_COVERAGE`
Failure family: independent reference silently skips a new semantic role or accepts wrong attribution
Failure mode or stable invariant: independently correct finite results pass and otherwise-valid semantically wrong verdicts/pointers/attribution fail
Verification owner: existing linked finite contract comparator and registration owners
Current verification gap: current comparator implements only old name rules
Failing witness: wrong new entry/presence/placement/path results cannot be meaningfully compared by the current reference
Durable and refactor-stable value: protects the mandatory independent specification itself; extend the current comparator's bounded correct/wrong result pairs, never derive expectations from production or claim native/process proof from finite inputs
Artifact target: Existing `test/contracts/public_contract_test.dart`, `test/contracts/public_boundary_test.dart`, linked regression registrations and `contracts/json/entrypoint_oracle.dart`

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Existing dependency and genuine-fixture boundary | From repository root, `dart --suppress-analytics pub get --enforce-lockfile`; prepare the current pinned PUB_CACHE and genuine Git/Flutter inputs by the existing CI/Dart guides before inspection | Lock-enforced dependencies and required route fixtures are ready; preparation is separately recorded and never run by inspection |
| Dart analysis | All changed Dart owners and direct consumers | From repository root, `dart --suppress-analytics analyze` | Complete analyzer run with no unresolved diagnostics |
| DCM rules | Changed code and existing repository configuration | From repository root, `dcm analyze . --no-analytics` | Rules pass without weakened thresholds, new broad suppression or excluded existing code |
| Repository metrics | Entire source inventory under the current metrics owner | From repository root, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Complete repository scan with exit 0 and no violations; record actual runner limitations from verification.md, not an invented scanned-file guarantee |
| Full source tests | Owning behavior plus unchanged consumers and existing metrics-runner suite | From repository root, `dart --suppress-analytics test`; focused owning families named in the Matrix accompany their implementation slices | All required source/owner tests pass, with fixture skips separately reported; a subset green does not waive a required family |
| Aggregate contracts | Final normative/schema/fixture/reference consumers | From repository root, `dart --suppress-analytics run contracts/run_tests.dart` | Receipt plus recursively discovered contract tests pass, including existing derivative/parity consumers and new finite sensitivity; receipt-only is not substituted |
| Actual installed and platform routes | Existing Dart package route, filesystem/compiler inputs and public delivery | Execute current CI-guide/delivery process families on actual candidate runners, retaining current installed-command and lifecycle evidence; Matrix owns focused new outcomes | Name actual host/SDK/candidate, process results and skips; local/source/captured evidence is not remote, installed or unexecuted-platform acceptance; release/publication is not authorized here |
| Canonical route integrity | Direct-child active artifacts, current planning links and unchanged durable owners | From repository root, `python3 .agents/scripts/verify_artifacts.py --root .`; apply existing planning lifecycle and current design/contract lint/review procedure | Active paths and canonical routes remain valid, changed links resolve and no duplicate current authority is introduced |
| `architecture-reentry-evidence` | H-001–H-004 and any new source conflict | Compare implementation evidence/failures with exact design stops before dependent work or closure | Every invalidated architecture branch stops for its owning resolution; no new material choice, weaker proof, untraced fallback, runtime bridge or unapproved cost substitution is silently adopted |
| `unit-closure-evidence` | Actual atomic seams and thirteen review-sized results | Inspect each unit's producers/consumers, authored versus mechanical/deletion volume, same-unit evidence/knowledge updates and real dependency surface | Each result is committable, preserves valid intermediate state and has one dominant intent; no unused scaffolding, half migration, delayed local guard or unrelated verification tail |
| Finding disposition | Changed owners and all actual review/check findings | Review against the selected fixed base, repository standards and acceptance; apply verification.md finding ownership/deferral rules | Required findings are fixed or explicitly block completion; any authorized follow-up identifies evidence, owner and why it does not waive a failed check |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 with intentional generated/receipt and authored changes distinguished |
| Lifecycle closure | Active contract, design and coherent implemented outcome | Compare actual acceptance/integration evidence with AGENTS.md and planning lifecycle; archive each artifact only after its own completion conditions | No implementation/evidence/roadmap closure is inferred from planning or lint; acceptance and integration precede contract/design lifecycle transitions |
