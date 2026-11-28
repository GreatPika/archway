# Change Contract

## Goal

Inspection classifies every Dart directive through one provenance result, including a proven containing library referenced by `part_of`, and preserves actionable, safely presented reasons when origin cannot be established. Membership proof, package origin and Plan permission remain independent; incomplete references retain independently reliable facts and violations, the existing public schema and supported origin rules remain compatible, and all provenance inputs remain subject to observation and independent revalidation.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `agreed-provenance-design` | user request |
| Research | none | none |
| PLAN | none | none |
| Other | `repository-instructions` | AGENTS.md |
| Other | `contract-workflow` | .agents/skills/change-contract/SKILL.md |
| Other | `follow-up-owner` | docs/planning/FOLLOW_UPS.md |
| Other | `product-requirements` | docs/spec/requirements.md |
| Other | `module-architecture` | docs/spec/architecture.md |
| Other | `acceptance-authority` | docs/spec/acceptance.md |
| Other | `contract-routing` | contracts/README.md |
| Other | `origin-contract` | contracts/compatibility/package-provenance.md |
| Other | `physical-compatibility` | contracts/compatibility/decisions.md |
| Other | `language-contract` | contracts/entrypoints/language-notes.md |
| Other | `public-result-contract` | contracts/json/decision.md |
| Other | `public-result-schema` | contracts/json/public-result.schema.json |
| Other | `public-schema-consumer` | test/contracts/public_contract_test.dart |
| Other | `language-scenarios` | contracts/entrypoints/language-acceptance.json |
| Other | `language-scenario-consumer` | test/dart_acceptance_examples_test.dart |
| Other | `dart-guide` | docs/implementation/dart-check.md |
| Other | `filesystem-guide` | docs/implementation/filesystem-io.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `directive-acquisition` | lib/src/inspection/dart_directives.dart |
| Other | `pub-provenance` | lib/src/inspection/dart_packages.dart |
| Other | `flutter-provenance` | lib/src/inspection/dart_flutter.dart |
| Other | `part-membership` | lib/src/inspection/dart_parts.dart |
| Other | `resource-observation` | lib/src/inspection/dart_resources.dart |
| Other | `adapter-lifecycle` | lib/src/inspection/dart_adapter.dart |
| Other | `evidence-values` | lib/src/inspection/project_evidence.dart |
| Other | `inspection-handoff` | lib/src/inspection/inspection.dart |
| Other | `policy-assessment` | lib/src/inspection/assessment.dart |
| Other | `diagnostic-owner` | lib/src/inspection/report.dart |
| Other | `inspection-paths` | lib/src/inspection/physical_paths.dart |
| Other | `native-paths` | lib/src/io/physical_paths.dart |
| Other | `origin-verification` | test/dart_package_origins_test.dart |
| Other | `adversarial-origin-verification` | test/dart_package_adversarial_test.dart |
| Other | `mutation-verification` | test/dart_package_mutations_test.dart |
| Other | `directive-verification` | test/dart_inspection_test.dart |
| Other | `part-discovery-verification` | test/dart_part_discovery_test.dart |
| Other | `workspace-verification` | test/dart_workspace_test.dart |
| Other | `flutter-verification` | test/dart_flutter_test.dart |
| Other | `public-transport-verification` | test/cli_test.dart |
| Other | `module-verification` | test/module_structure_test.dart |
| Other | `finite-contract-runner` | contracts/run_tests.dart |
| Other | `finite-contract-semantics` | contracts/json/validate_contract.dart |

## Classification

Profile: `BUG_FIX`
Obligations: `SEAM_MIGRATION`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `common-origin-owner` | A directive bypasses physical instance classification | agreed-provenance-design; follow-up-owner FU-003; origin-contract:3-13 | Unit 1; Source of Truth | `external-owner-evidence` |
| `membership-uncertainty` | Membership uncertainty suppresses a known target and its violation | language-contract:10; product-requirements:39-41; agreed-provenance-design | Unit 1; All-Or-Nothing Failure Boundary | `known-part-evidence` |
| `owner-ambiguity` | An unproven part_of owner becomes a known local target | follow-up-owner FU-003; part-membership; agreed-provenance-design | Unit 1; Bounded Recognition Scope | `ambiguous-owner-evidence` |
| `missing-lock-cause` | Missing required lock evidence becomes a generic or local result | follow-up-owner FU-007; origin-contract:21; agreed-provenance-design | Unit 1 | `missing-lock-evidence` |
| `version-conflict-cause` | A version contradiction loses its distinct cause | follow-up-owner FU-007; pub-provenance:243-285; agreed-provenance-design | Unit 1 | `version-conflict-evidence` |
| `mapping-conflict-cause` | A mapping contradiction loses its distinct cause | follow-up-owner FU-007; pub-provenance:178-208; agreed-provenance-design | Unit 1 | `mapping-conflict-evidence` |
| `reference-read-failure` | A reference read failure is generic or aborts independent acquisition | follow-up-owner FU-007; product-requirements:41; agreed-provenance-design | Unit 1; Temporal Surface Closure | `reference-fault-evidence` |
| `independent-pub-proof` | Rejected Flutter builtin proof blocks a complete pub proof | origin-contract:17; agreed-provenance-design | Unit 1; Order Constraints | `flutter-pub-evidence` |
| `diagnostic-context` | Cause/path hints disappear or replace the source diagnostic anchor at the public handoff | public-result-contract:37,86; follow-up-owner FU-007; agreed-provenance-design | Unit 1; Compatibility | `diagnostic-context-evidence` |
| `diagnostic-redaction` | New cause/path presentation exposes sensitive metadata or misrepresents a filesystem path | public-result-contract:41,86; follow-up-owner FU-007; agreed-provenance-design | Unit 1; Compatibility | `diagnostic-redaction-evidence` |
| `diagnostic-determinism` | Distinct cause-bearing diagnostics are erased or ordered nondeterministically | public-result-contract:47; diagnostic-owner:103; agreed-provenance-design | Unit 1; Compatibility | `diagnostic-order-evidence` |
| `observation-freshness` | Local reuse hides changed, absent or aliased classifier inputs | product-requirements:41; origin-contract:5,21; resource-observation | Unit 1; Temporal Surface Closure | `observation-evidence` |
| `supported-origin-compatibility` | New outcomes weaken existing local, external or verified SDK predicates | origin-contract:11-21; language-contract:9-11 | Unit 1; Compatibility | `supported-origin-evidence` |
| `bounded-local-reuse` | Repeated owner work remains or is displaced into shared stale state | agreed-provenance-design; pub-provenance:193-220,266 | Unit 1; Work Budget And Cost Displacement | `local-reuse-evidence` |
| `single-truth-boundary` | A second registry or reverse dependency becomes provenance authority | repository-instructions; module-architecture Internal libraries; agreed-provenance-design | Source of Truth; Unit 1 | `ownership-evidence` |
| `deferred-work-boundary` | This fix expands into unrelated discovery budgets, caching or release work | agreed-provenance-design; follow-up-owner FU-004, FU-005, FU-008, FU-009 | Out of Scope; Gate Finding disposition | `local-work-ownership` |
| `truthful-lifecycle` | Follow-ups or the active contract close before acceptance and integration | repository-instructions; follow-up-owner Rules; planning-lifecycle | Order Constraints; Gate Lifecycle closure | `private-owner-boundary` |

## Repository Evidence

- `lib/src/inspection/dart_directives.dart:114` / part_of extraction: proven owners are encoded directly as local, whereas namespace branches and parts call the common resolver -> route physical owner classification through that resolver after membership proof.
- `lib/src/inspection/dart_directives.dart:225` / resolution owner: compiler target validation, SDK recognition, package provenance and local path encoding are already coordinated here -> retain this orchestrator rather than add a service.
- `lib/src/inspection/dart_packages.dart:185` / applicability: no candidate for an ordinary physical reference differs from a missing package-URI mapping -> preserve internal not-applicable separately from unresolved.
- `lib/src/inspection/dart_packages.dart:279` / provenance failure: missing lock and version mismatch collapse to the same string; the catch at line 339 also collapses exceptions -> create causes at failed joins and guarded inputs before returning.
- `lib/src/inspection/dart_packages.dart:193` / repeated work: target owner and manifest are computed before repeated checks at lines 207-208, and source ownership is consulted at lines 211, 220 and 266 -> reuse these values inside the synchronous call only.
- `lib/src/inspection/dart_flutter.dart:58` / builtin proof: boolean refusal includes absent candidates, failed joins and exceptions -> retain the distinction without changing independent pub proof eligibility.
- `lib/src/inspection/dart_parts.dart:134` / named membership: the candidate owner is checked against the analyzer-containing library; URI membership is checked across contexts at line 157 -> keep the existing recognition scope and reciprocal/unique proof.
- `lib/src/inspection/dart_adapter.dart:135` / acquisition: directive evidence is appended before the project-level catch, which otherwise ends acquisition -> contain reference-owned failures while keeping source/context acquisition failures on their existing channel.
- `lib/src/inspection/dart_resources.dart:28` / observation: reads, absence, aliases and distinct identities enter retained observations -> local reuse must preserve required baseline evidence and final independent revalidation.
- `lib/src/inspection/inspection.dart:142` / diagnostic consumer: adapter unknowns currently forward only code, message, path and range -> forward existing-schema recovery hints through this handoff.
- `lib/src/inspection/report.dart:26` / diagnostic producer: hints are always empty; full-value finalization at line 103 already orders and deduplicates complete JSON including hints -> extend hint transport without adding another sorter or diagnostic registry.
- `lib/src/inspection/assessment.dart:166` / policy consumer: local targets alone enter local boundary assessment -> correct origin before assessment; do not patch Plan permission predicates.
- `lib/src/inspection/physical_paths.dart:12` / path presentation: portable relative paths and lossless file-URI decoding in lib/src/io/physical_paths.dart:9 have concrete owners -> reuse their semantics instead of printing metadata values or raw exceptions.
- `test/dart_package_adversarial_test.dart:53` / existing proof: damaged hosted metadata checks incompleteness and retained independent facts but not distinct causes -> extend this owner rather than add a parallel diagnostic suite.
- `test/dart_package_origins_test.dart:54` / genuine fixture owner: installed hosted sources can be copied with agreeing prepared metadata into broad ownership -> extend this boundary with an unchanged genuine library/part pair.
- `test/module_structure_test.dart:59` / architecture consumer: the import graph is discovered from actual files; its seam-presence list at line 109 is a required subset, not an exact file inventory -> the new Inspection leaf participates in existing graph checks without a copied topology list.
- `contracts/README.md:5` / authority consumers: public semantics and machine schema have distinct roles, while contracts/run_tests.dart:8 checks bundle hashes from actual bytes -> preserve their existing consumers and do not add an origin-schema inventory in this fix.
- `test/contracts/public_contract_test.dart:12` / schema consumer: validators read the actual public-result schema and fixture index; language-scenario consumption in test/dart_acceptance_examples_test.dart:10 reads the actual scenario document rather than an exact copied ID inventory -> retain those direct consumers and do not add a parallel origin or scenario inventory.
- `docs/planning/README.md:10` / active registry: direct directory membership registers active artifacts -> create only this contract and add no roadmap link or parallel work registry.

## Boundaries

Owner: Inspection's Dart provenance and directive-acquisition boundary, with existing Inspection/report diagnostic handoff consumers.
In Scope: FU-003 and FU-007 as one atomic private-seam replacement: a future `lib/src/inspection/dart_provenance.dart` immutable I/O-free outcome; all existing pub/Flutter/resolver consumers; proven URI/named part_of owners; safe per-reference failure transport; within-call owner/manifest reuse; owning behavioral evidence; existing follow-up lifecycle disposition after integration.
Out of Scope: Redesigning DartParts discovery, its budgets or context lifecycle; FU-004 observation indexing; FU-005 budget enforcement; cross-reference or persistent caches; new supported origins, package formats, languages or public embedding APIs; byte authenticity; dependency upgrades; release/install/remote-CI claims and FU-008/FU-009; native bridges; new documentation or proof registries. These exclusions follow the agreed design and existing separate follow-up owners, and do not waive this fix's input revalidation or retained-fact requirements.
Source of Truth: Compiler FileState supplies actual target identity; existing DartParts owns membership proof; pub/Flutter owners establish origin from the normative joins; one private immutable outcome carries that result directly to the existing resolver and diagnostic boundary. It contains proven local/external/builtin, unresolved with bounded structured causes and actual filesystem input paths, or internal not-applicable. Failed provenance maps to per-reference UNRESOLVED_IMPORT unknown; failed membership maps to DART_PART_OWNER_UNPROVEN, without reclassifying either concern in Report. No side table, mirrored origin inventory, parallel permission predicate or new certainty flag is admitted. Existing central module checks consume actual imports, finite schema checks consume their current authorities, and no exact-parity topology/schema copy is added.
Compatibility: Keep schema/policy version 1, four public resolution categories and existing edge/diagnostic fields, status/exit precedence, source spans, direct-file semantics, canonical aliases, local path normalization, and supported self/workspace/path/hosted/Git/Dart/Flutter joins. Diagnostic messages and existing recovery_hints become informative; no exact prose wording is a compatibility promise. No public API, configuration, lock format, dependency, database or persistent format migration is required. Existing requirements/contracts remain authoritative; correct any affected existing implementation documentation if the final code makes it inaccurate, without inventing a new artifact.
Order Constraints: Prove part_of membership before origin; validate target/library identity before publishing a proven resolution; verified Dart SDK proof precedes Flutter proof, then independently complete pub proof. Ordinary physical-local fallback is allowed only for a non-dart, non-aliased, portable target when both package and Flutter classifiers are not-applicable. Pub unresolved never allows that fallback. A Flutter refusal may be superseded by independently complete pub local/external proof, not by absence of evidence. Dart identities require verified SDK/Flutter proof. Replace every producer/consumer of the private result together; acquire failing behavioral evidence before the fix; remove the old string/boolean loss and part_of local shortcut in the same unit; close follow-ups only after acceptance and integration.
Temporal Surface Closure: A result and its bounded causes belong to one reference acquisition. Keep existing project/context/resource and part-index lifetimes. Capture a failing operation's real input path locally; do not use mutable last-input state. A reference-owned target lookup/read/canonicalization/parse/normalization failure yields uncertainty and allows other references to continue. Whole-source-state, context, discovery and runtime failures keep existing acquisition channels. Retain distinct observed baselines, absence and aliases for independent final revalidation; no snapshot or concurrent-replacement guarantee is added.
All-Or-Nothing Failure Boundary: Do not publish a proven origin from a partial required join. Do not roll back reliable edges or independently proven violations because another reference fails. For part, a known local/external target survives unproven membership with one separate membership unknown; independently failed origin and membership retain one unresolved edge and one diagnostic for each failed concern. Without a compiler-established part target/relationship, emit membership uncertainty without inventing an attempted provenance join. For part_of, no owner means one unresolved edge and membership uncertainty only; a proven owner with failed origin means one unresolved edge and provenance uncertainty only. Inspection never prepares or mutates inspected projects.
Negative Proof And Fixture Quarantine: Derive expected origins and violations from the normative contracts, not from the classifier under test. Use genuine prepared package metadata and unchanged installed Dart library/part bytes for hosted acceptance. Prepare fixtures outside Inspection; isolate damaged locks, mappings, manifests and synthetic SDK metadata in disposable copies; never alter shared caches or installed SDKs. A synthetic SDK helper probe can establish dispatch behavior only, not genuine Flutter/runtime acceptance. Temporary reproducers remain temporary and are not committed as permanent fixtures.
Bounded Recognition Scope: Retain current compiler targets, selected contexts, package_config v2, effective workspace/override manifests, lock and supported instance joins. Pub not-applicable means no physical package candidate for an ordinary non-package URI; missing package-URI mapping or a failed required candidate join is unresolved. Flutter not-applicable means no physical candidate in the selected verified SDK's existing packages/<name>/lib or bin/cache/pkg/<name>/lib locations; those locations establish applicability only, and candidate config/manifest/lock/embedder joins must still prove origin. A rejected candidate retains its causes unless independent complete pub proof succeeds. Without successful proof, combine the bounded relevant family causes directly in the per-reference outcome; do not replace a concrete read failure with generic refusal. URI part_of uses its actual parsed URI and proven owner FileState; named part_of uses ownerState.source.uri, never a fabricated URI from a library/package name. Validate owner FileState existence, LibraryFileKind and canonical equality in the current source context; external targets need not belong to its contextRoot. Missing or contradictory required evidence stops that proof as unresolved; do not widen discovery, parse arbitrary formats or add token/prose recognition.
Work Budget And Cost Displacement: During construction/import there is no new global initialization or inventory: construct only the shared outcome and existing owners. During query/read, perform the necessary normal provenance join for each proven part_of and reuse already-read target owner/manifest and source owner within each synchronous classification; do not repeat the same ownership walk merely to reassert the established local result. Keep required positive/negative/alias observations and final rechecks; do not move proof work to an unobserved cache, broad scan or later phase. No new mutation/update/replay, freeze/publication/install, or cleanup/rollback pass is introduced: this is read-only invocation-local classification, not a new stored owner or transaction. Existing discovery budgets and final revalidation passes remain with their current owners. No numerical runtime, memory or whole-project speedup claim is made.

## Execution Units

### [x] Unit 1: Unify Dart target provenance and preserve actionable failures

Owner: Inspection Dart provenance and direct dependency acquisition, including its diagnostic handoff.
Boundary: Atomically replace the private package/Flutter/resolver result seam and all its directive/diagnostic consumers; keep membership discovery and Plan evaluation as independent existing authorities.
Verification Profile: `BUG_FIX`
Change: Introduce the I/O-free immutable provenance outcome and migrate its existing producers and consumers together; route physically proven part_of libraries through the common FileState-based resolution path; retain per-reference structured failures and safe hints through report construction; reuse already-established owner/manifest values within one classification; retire the bypass and lossy result paths with the replacement. Maintain the existing source authorities and reconcile affected existing documentation and follow-up disposition only at their authorized lifecycle point.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `external-owner-parity` | A genuine prepared hosted library and reciprocal URI part are inspected, with the owner inside or outside broad repository ownership and with ordinary physical or supported package-alias resolution | Inspection checks an import/export branch and the selected part's part_of against that physical library | Both targets have external origin; part_of produces no spurious local-target boundary violation; identity comes from the actual analyzer owner source | All namespace branches and part targets use the common outcome; no origin inferred from names/location; included-source symlink rules remain unchanged |
| `known-part-preservation` | A part target has proven local or external origin but containing-library discovery is independently ambiguous/incomplete | Inspection acquires the part edge | The known target survives; local targets retain independently established Plan violations; a separate membership unknown makes coverage incomplete | If origin also independently fails, retain an unresolved edge plus distinct origin and membership diagnostics; do not duplicate an unattempted origin proof |
| `ambiguous-owner-rejection` | URI contexts disagree on a part_of owner, or named discovery cannot prove a unique compatible owner | Inspection checks that part_of | One unresolved edge and membership uncertainty remain; no owner is selected and no provenance certainty is invented | Retain current reciprocal/context/fixed-point proof scope and independently known findings |
| `missing-lock-diagnosis` | A proven owner or ordinary package target needs a missing selected lock | Inspection checks the affected directive | The reference is unresolved/incomplete with a distinct missing-lock cause and actionable hint for that input | A proven part_of owner is not reported as unproven membership; self/workspace and independently verified SDK cases keep existing lock exemptions; independent facts survive |
| `version-conflict-diagnosis` | Selected lock, installed manifest or effective constraint versions contradict the required instance join | Inspection checks the affected directive | The reference is unresolved/incomplete with a distinct version-conflict cause identifying the relevant input paths | No metadata version values or snippets are exposed; no fallback to local/external from incomplete evidence |
| `mapping-conflict-diagnosis` | Selected package mapping, canonical instance, package identity or effective local override contradicts the target join | Inspection checks the affected directive | The reference is unresolved/incomplete with a distinct mapping/source-conflict cause and relevant safe input paths | Keep most-specific instance ownership and alias rules; do not repair the contradiction by containment or a package name |
| `reference-fault-isolation` | One reference encounters a metadata read/parse failure, target lookup or canonicalization failure while other reliable references can be acquired | Inspection continues directive acquisition | That reference remains unresolved with its concrete structured cause under UNRESOLVED_IMPORT unknown; other known local/SDK/external facts and violations remain, including later references | Unproven membership uses DART_PART_OWNER_UNPROVEN separately; whole-source/context/discovery/runtime failures keep existing channels; no raw exception is rendered |
| `flutter-pub-independence` | A Flutter builtin candidate is rejected while pub can independently prove hosted/Git/path origin, or neither classifier can complete proof | Inspection checks the target | Complete independent pub proof supplies external/local origin; otherwise retain relevant failed-family causes as unresolved and never infer ordinary local from refusal | Verified SDK/Flutter success keeps precedence; required shared broken evidence cannot be ignored; sdk metadata/name alone is not builtin proof |
| `diagnostic-context-retention` | A failed provenance join produces a cause and relevant metadata input path | Inspection hands adapter uncertainty through Report and the existing CLI envelope | One provenance diagnostic per failed reference retains its cause/hints and original directive path/range/project | The input path belongs in the hint, not in place of the source anchor; use existing public fields and stable diagnostic meanings |
| `diagnostic-redaction` | Failed joins contain sensitive-looking metadata values and representable or unrepresentable input paths | Inspection presents the provenance failure in the public envelope | Fixed cause messages and literal hints identify safe filesystem input paths without exposing URL values, credentials, snippets or exception text | Relative paths require portable normalized NFC/lossless representation; otherwise use a lossless file URI from the real native input path; if neither is safe omit the path and retain the fixed hint; presentation failure cannot promote origin or perform new I/O |
| `diagnostic-ordering` | Independent failed joins produce different causes or hints, including at the same conditional-directive span | Inspection finalizes cause-bearing diagnostics | Cause/hint order is deterministic, complete-value duplicates collapse and distinct full diagnostics survive | Sort/dedup bounded private causes by owner/kind/path and reuse the existing complete-JSON finalizer; do not reduce identity to span/code/message or introduce another sorting owner |
| `input-freshness-preservation` | Provenance manifests, locks, overrides, absent probes or alias mappings change during observation | Inspection classifies and independently rechecks inputs | Existing changed-input/contradictory-baseline handling remains incomplete while independent facts/violations survive; classifier inputs and aliases remain in input evidence | Local reuse stores no cross-reference baseline and does not overwrite incompatible observations or invent an atomic snapshot |
| `supported-origin-preservation` | Prepared self, workspace, path, hosted, supported Git, Dart SDK and Flutter projects exercise accepted and rejected joins | Inspection checks imports, exports, parts and proven part_of | Existing supported local/external/builtin results and fail-closed rejections remain correct, including local outside-root violations and independently verified SDK packages without lock | Keep actual analyzer identity, public schema/status/exit semantics and directed Plan predicate; missing prepared fixture evidence is reported as missing, not passed |
| `local-work-ownership` | The same target/source owner and target manifest are needed more than once in one classification | Inspection performs that classification | Already-established values are reused within the call, without a second ownership search for the same role and without shared cached state | Required reads/absence/alias observations and final revalidation remain; no extra discovery, setup, replay or cleanup pass receives displaced work; unrelated budget/indexing/release work remains with the excluded FU owners |
| `private-owner-boundary` | All consumers of the existing private classifier result are migrated | Inspection acquires and reports dependency evidence | One I/O-free factual outcome and the existing resolver own the classification path; package/Flutter producers do not import policy assessment, report assembly or orchestration to reach it | Public maps are projected once at acquisition; central architecture verification consumes actual imports; no parallel registry, topology/schema mirror or permission implementation; follow-up and contract lifecycle closure remains conditional on acceptance and integration under the Gate |

Depends On: None

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `external-owner-evidence` | `external-owner-parity` | `TEST` | Real prepared package/directive tests through Inspection.check at the existing origin owner; execute import/export conditional branches and selected part_of against the same genuine owner | Current proven hosted part_of is encoded directly as local, while import classification can be external | External origin agrees for the same instance and spurious LOCAL_TARGET_OUTSIDE_SCOPE is absent, including supported physical/alias routes | Require actual analyzer facts and policy results with genuine prepared metadata; dictionary/type replacement, a package named external or a synthetic hosted lock alone cannot prove this | False positive: classify every in-root target local or mark all parts external; kill: hosted owner parity plus retained local/path/workspace controls must fail either shortcut | `EXTEND_COVERAGE` | test/dart_package_origins_test.dart | `external-owner-admission` |
| `known-part-evidence` | `known-part-preservation` | `TEST` | Existing part/discovery Inspection.check owner scenarios | Current known-part/ambiguous-owner cases establish preservation; the new failure transport has no coverage for independently simultaneous origin and membership failures | Known edges and their local violations remain beside exactly the appropriate independent unknowns | Extend the existing invariant with a damaged-origin case; generic incomplete status or helper-call assertions could hide erased facts | False positive: drop every edge when membership is uncertain; kill: assert the specific known target and its independent violation alongside membership uncertainty | `EXTEND_COVERAGE` | test/dart_part_discovery_test.dart | `part-independence-admission` |
| `ambiguous-owner-evidence` | `ambiguous-owner-rejection` | `TEST` | Retained URI context-conflict and named uniqueness scenarios through Inspection.check | Existing negative fixtures detect choosing the first owner; origin migration must not bypass these guards | Unresolved part_of, membership unknown and no fabricated selected target | Use existing source-owned context/reciprocal oracle; a green unique-owner case or mere incomplete status does not reject owner selection | False positive: choose one conflicting owner but also append a generic unknown; kill: inspect unresolved edge and absence of an invented target | `NONE` | None | None |
| `missing-lock-evidence` | `missing-lock-diagnosis` | `TEST` | Existing adversarial origin owner, extended with proven part_of and public diagnostic observations | Current missing-lock case has generic unresolved text and a proven part_of can still become local | Missing-lock-specific cause/path hint, unresolved origin and no membership error for a proven owner | Observe actual Inspection/CLI diagnostics and retained independent edges; matching an enum/private identifier or only exit 2 cannot establish the reason | False positive: label every refusal missing lock or skip part_of classification; kill: compare this fixture with version/mapping fixtures and assert unresolved part_of | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `missing-lock-admission` |
| `version-conflict-evidence` | `version-conflict-diagnosis` | `TEST` | Existing damaged-version origin scenario through Inspection.check | Current version rejection is indistinguishable from missing lock | Distinct version-conflict cause with relevant safe paths; unresolved and retained independent violation | Damage the actual required join, observe final diagnostics; a copied taxonomy table or generic unresolved test could remain green | False positive: return missing-lock wording for any failure; kill: present readable existing lock with contradicting version and require the version cause | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `version-conflict-admission` |
| `mapping-conflict-evidence` | `mapping-conflict-diagnosis` | `TEST` | Existing configured-root/override/alias adversarial origin owner | Current mapping/source rejection collapses to unresolved without its actionable cause | Mapping/source cause and real input path, unresolved target and preserved independent facts | Use coherent prepared baselines then isolate the contradiction; a version-only test or containment-based classification is an inadequate proxy | False positive: valid-looking name/physical location overrides contradictory mapping; kill: contradiction fixture must stay unresolved and identify mapping/source cause | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `mapping-conflict-admission` |
| `reference-fault-evidence` | `reference-fault-isolation` | `TEST` | Inspection.check provenance fault scenarios in the existing adversarial owner | Current caught package read fault is generic; a common target failure can reach the outer adapter catch and end acquisition | Per-reference concrete read/parse/path cause, unresolved edge, partial coverage and reliable earlier/later edges/violations | A stable nonregular metadata input can exercise a real read failure; other fault mechanisms remain owner-local and must observe Report results; callback execution or a timeout without process/result completion is not proof | False positive: emit a cause then abort the file or classify local; kill: known later edge plus independent violation must remain and the failed edge must be unresolved | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `reference-fault-admission` |
| `flutter-pub-evidence` | `flutter-pub-independence` | `TEST` | Existing Flutter/provenance verification owners; genuine prepared Flutter for builtin claims, bounded isolated metadata derivatives for dispatch | Boolean Flutter refusal cannot preserve its reason or distinguish a complete alternate pub proof from an unsafe local fallback | Hosted/Git proof remains external and path override local after rejected builtin proof; no-proof cases unresolved with retained causes | Observe final Inspection outcomes; a synthetic SDK helper is admissible for dispatch only and cannot certify installed Flutter, builtin recognition or runtime support | False positive: make any Flutter refusal terminal or convert any refusal to local; kill: independent proven pub and rejected/no-proof controls require opposite outcomes | `EXTEND_COVERAGE` | test/dart_flutter_test.dart and existing provenance-owned scenario placement | `flutter-pub-admission` |
| `diagnostic-context-evidence` | `diagnostic-context-retention` | `TEST` | Existing adversarial provenance owner through CLI.run and final JSON; reuse existing transport/schema validation | Current handoff discards hints and report construction always supplies an empty list | Cause/hint values survive the final envelope with original directive path/range/project | Trigger actual classifier failure and observe final JSON; exact prose snapshots, direct diagnostic construction or nonempty internal strings cannot prove the handoff | False positive: render correct internal cause but erase its hints or use the lock path as source; kill: compare the real directive span/path/project and actionable metadata hint in the envelope | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `diagnostic-context-admission` |
| `diagnostic-redaction-evidence` | `diagnostic-redaction` | `TEST` | Existing adversarial provenance owner with isolated malformed metadata and filesystem path derivatives | Current generic failure has no detailed cause/path presentation to exercise safe rendering | Useful fixed cause/hint survives without sensitive sentinel/snippet/URL leakage; lossless real paths or path-free fixed fallback are used | Exercise read/parse/join failures through public output; an empty diagnostic, a generic incomplete result or helper-only sanitization check could pass while recovery remains unusable | False positive: forward raw YAML/parser text or treat a metadata URL as an input path; kill: require the actionable cause and absence of metadata sentinels while checking the independent filesystem path/fallback | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `diagnostic-redaction-admission` |
| `diagnostic-order-evidence` | `diagnostic-ordering` | `TEST` | Existing adversarial provenance owner with conditional failures and final CLI diagnostics | Existing generic diagnostics do not exercise distinct cause-bearing hints at the same span | Repeated equivalent checks have deterministic cause/hint ordering; distinct full diagnostics remain and exact duplicates collapse | Assert actual complete diagnostic values and their owner-defined order; comparing counts alone or source span keys could miss hint loss | False positive: deduplicate by span/code/message or retain traversal-dependent cause order; kill: same-span different-input failures must preserve distinct sorted hints and identical-input duplicates must not multiply | `EXTEND_COVERAGE` | test/dart_package_adversarial_test.dart | `diagnostic-order-admission` |
| `observation-evidence` | `input-freshness-preservation` | `TEST` | Existing provenance input-mutation tests and their independent pre-recheck mutation seam | Existing baseline detects changed pubspec/lock/config/override/target manifest and alias evidence; these retained guards constrain the new reuse path | Changed/absent/alias observations remain attributed and rechecked; incomplete result preserves independent facts and violations | Run the retained mutation guarantees; final bytes alone or unchanged happy-path origin cannot expose an erased baseline | False positive: reuse parsed metadata across references without observing a changed alias/negative probe; kill: existing mutation fixtures require the actual changed input and retained reliable evidence | `NONE` | None | None |
| `supported-origin-evidence` | `supported-origin-preservation` | `TEST` | Existing prepared origin/workspace/directive/Flutter suites at their current owners | Existing fixtures establish baseline positive and rejection predicates; they do not alone expose the hosted part_of defect covered separately | Retained self/path/workspace/hosted/Git/SDK outcomes, no-lock verified builtin success, public shape and Plan violations remain correct | Real prepared compiler runs for origin claims; finite JSON fixtures, skipped Flutter/Git fixtures or synthetic SDK metadata cannot establish their runtime acceptance | False positive: classify every uncertain SDK target builtin, or every outside-root dependency external; kill: existing misleading-SDK and outside-root path controls must retain rejection/local violation | `NONE` | None | None |
| `local-reuse-evidence` | `local-work-ownership` | `SOURCE_QUERY` | Review classification call graph, callee reads and value lifetimes against the current repeated walks | Existing target/source ownership and target manifest are reacquired in one classify | Each already-established role is consumed from its invocation-local value; no cross-reference cache or displaced inventory exists; required observations/recheck still have owners | Semantic operation/lifetime tracing detects duplicated or displaced work; helper-name counts and a green behavior suite cannot prove this bound; no timing claim follows | False positive: add a helper that repeats the same walk or store stale results across references; kill: trace actual callees and retained state, reject repeated role traversal/shared baseline | `NONE` | None | None |
| `ownership-evidence` | `private-owner-boundary` | `SOURCE_QUERY` | Direct-consumer review plus the existing repository module-structure check selected in the Gate | Current classifier outputs cannot carry causes; the part_of shortcut is a second origin path | Every migrated producer/consumer uses the common factual result, with no reverse imports or independent origin registry | Trace actual imports/data flow and authority consumers; new filename/type existence or a copied allowlist is not proof of one origin path | False positive: add shared result but retain part_of local-map construction; kill: the consumer trace and external-owner behavioral evidence must expose the bypass | `NONE` | None | None |

## Permanent Artifact Admissions

### `external-owner-admission`: Prevent part_of origin bypass

Covers: `external-owner-parity`
Impact: `EXTEND_COVERAGE`
Failure family: proven external part_of owners bypass package provenance
Failure mode or stable invariant: directives targeting the same installed instance agree on origin and avoid false local-target violations
Verification owner: existing prepared package origin Inspection.check suite
Current verification gap: real hosted imports are covered, but their genuine reciprocal parts are not
Failing witness: current part_of directly encodes local after membership proof
Durable and refactor-stable value: prevents a user-visible false architecture violation across resolver refactors; extend the existing genuine fixture owner rather than keep a temporary probe or add a parallel harness; genuine preparation/setup cost is warranted by the source-mandated compiler/package boundary
Artifact target: test/dart_package_origins_test.dart

### `part-independence-admission`: Preserve independent part evidence

Covers: `known-part-preservation`
Impact: `EXTEND_COVERAGE`
Failure family: coupled membership and origin failures erase reliable part evidence
Failure mode or stable invariant: a failed membership proof cannot suppress independently known target facts or violations
Verification owner: existing part-discovery Inspection.check suite
Current verification gap: existing ambiguity preservation lacks simultaneous independently failed provenance and membership observations
Failing witness: current failure encoding conflates unresolved part origin with unproven owner; the distinct origin channel is absent
Durable and refactor-stable value: prevents hidden known violations; add the smallest damaged-origin case to existing ambiguity fixtures instead of duplicating positive part cases or testing private result constructors
Artifact target: test/dart_part_discovery_test.dart

### `missing-lock-admission`: Identify missing required provenance evidence

Covers: `missing-lock-diagnosis`
Impact: `EXTEND_COVERAGE`
Failure family: missing lock evidence is generic or bypassed by part_of
Failure mode or stable invariant: missing required lock remains unresolved and identifies the absent input, independently of membership
Verification owner: existing adversarial package provenance suite
Current verification gap: existing missing-lock assertions check classification/completeness but not actionable diagnostics or proven part_of
Failing witness: current missing-lock diagnostic has generic text and empty hints
Durable and refactor-stable value: helps users repair prepared metadata without weakening fail-closed behavior; extend the existing damage scenario and share setup, avoiding a second test that only repeats unresolved status
Artifact target: test/dart_package_adversarial_test.dart

### `version-conflict-admission`: Identify contradictory installed versions

Covers: `version-conflict-diagnosis`
Impact: `EXTEND_COVERAGE`
Failure family: version contradictions are indistinguishable from absent evidence
Failure mode or stable invariant: a readable but contradictory version join has a distinct actionable cause
Verification owner: existing adversarial package provenance suite
Current verification gap: damaged-version case asserts no diagnostic distinction
Failing witness: current version failure returns the same unresolved result as missing lock
Durable and refactor-stable value: prevents wrong recovery advice; extend retained version setup with public semantic assertions rather than lock exact prose or add a new matrix-only test
Artifact target: test/dart_package_adversarial_test.dart

### `mapping-conflict-admission`: Identify contradictory target mappings

Covers: `mapping-conflict-diagnosis`
Impact: `EXTEND_COVERAGE`
Failure family: inconsistent mappings or effective local evidence lose their cause
Failure mode or stable invariant: contradictory physical instance joins remain unresolved and identify their mapping/source inputs
Verification owner: existing adversarial package provenance suite
Current verification gap: configured-root/override scenarios check rejection but no actionable cause/path
Failing witness: mapping and override failures collapse to the same unresolved string
Durable and refactor-stable value: prevents misleading diagnostics and containment-based escape; extend the existing coherent scenario family without a new alias framework or independent inventory
Artifact target: test/dart_package_adversarial_test.dart

### `reference-fault-admission`: Preserve other facts after a reference fault

Covers: `reference-fault-isolation`
Impact: `EXTEND_COVERAGE`
Failure family: a failed provenance input loses its cause or aborts later reliable acquisition
Failure mode or stable invariant: per-reference read/parse/path uncertainty is actionable and cannot erase independently reliable references
Verification owner: existing adversarial provenance Inspection.check suite
Current verification gap: metadata contradiction tests do not establish concrete read-fault diagnostics or continuation after a common-target failure
Failing witness: package catch loses read cause, and unguarded common-target failures can escape to the project catch
Durable and refactor-stable value: protects both recoverability and visibility of real violations; prefer stable disposable filesystem faults, and admit an owner-local injected fault only when cheaper real faults cannot reach the required boundary; no public fault API or broad production abstraction is justified
Artifact target: test/dart_package_adversarial_test.dart

### `flutter-pub-admission`: Keep independent origin proof after builtin rejection

Covers: `flutter-pub-independence`
Impact: `EXTEND_COVERAGE`
Failure family: structured Flutter refusal incorrectly terminates or weakens pub classification
Failure mode or stable invariant: only complete independent evidence can supersede failed builtin proof; rejection alone cannot create local origin
Verification owner: existing Flutter and prepared package provenance suites
Current verification gap: boolean failure has no typed outcome, and ordinary Flutter success tests do not protect the combined refusal/pub-proof decision
Failing witness: the current private surface cannot carry the refused builtin cause alongside alternate pub evaluation
Durable and refactor-stable value: protects hosted dependencies/local overrides through future result refactors; use bounded isolated derivatives for dispatch and retained genuine Flutter cases for SDK claims, avoiding downloads, modification of installed SDKs or duplicate transport tests
Artifact target: test/dart_flutter_test.dart and existing provenance-owned scenario placement

### `diagnostic-context-admission`: Preserve actionable details at the public handoff

Covers: `diagnostic-context-retention`
Impact: `EXTEND_COVERAGE`
Failure family: provenance details or directive anchors are lost at the final diagnostic boundary
Failure mode or stable invariant: cause/path hints survive adapter-to-CLI handoff with original source anchors
Verification owner: existing adversarial provenance suite using CLI.run and existing public envelope checks
Current verification gap: generic diagnostics do not exercise cause/path transport through all consumers
Failing witness: report construction always emits empty recovery_hints and Inspection discards adapter hints
Durable and refactor-stable value: prevents loss of repair advice and mislocated diagnostics; extend existing CLI setup instead of adding helper tests, exact text snapshots or a second general schema validator
Artifact target: test/dart_package_adversarial_test.dart

### `diagnostic-redaction-admission`: Keep metadata values out of recovery advice

Covers: `diagnostic-redaction`
Impact: `EXTEND_COVERAGE`
Failure family: new detailed diagnostics expose sensitive metadata or misrepresent input paths
Failure mode or stable invariant: actionable cause/path presentation uses only fixed text and lossless actual filesystem paths
Verification owner: existing adversarial provenance suite using final public diagnostics
Current verification gap: generic current diagnostics never exercise the new metadata-sensitive cause/path surface
Failing witness: current generic result cannot present the required actionable safe-path detail
Durable and refactor-stable value: guards the confidentiality risk introduced by useful diagnostic detail; add sensitive-marker and path controls to existing damage setup, avoiding committed secrets, exact wording snapshots or a generic new sanitizer framework
Artifact target: test/dart_package_adversarial_test.dart

### `diagnostic-order-admission`: Preserve complete cause-bearing diagnostic identity

Covers: `diagnostic-ordering`
Impact: `EXTEND_COVERAGE`
Failure family: private cause ordering or partial diagnostic identity erases or reorders distinct failures
Failure mode or stable invariant: deterministic public order and deduplication use complete values, including recovery hints
Verification owner: existing adversarial provenance suite using conditional directives and final public diagnostics
Current verification gap: retained generic conditional tests do not exercise distinct hints at one source span or combined family causes
Failing witness: current unresolved results have no retained per-family causes or different hint values to present
Durable and refactor-stable value: protects distinct actionable findings through future resolver/finalizer changes; reuse conditional fixture setup and existing finalizer, without duplicating its algorithm or adding another ordering registry
Artifact target: test/dart_package_adversarial_test.dart

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Static analysis | Changed Dart owners and all direct consumers, repository root | `dart --suppress-analytics analyze` | Exit 0 with no analyzer findings |
| Repository tests | Owning Matrix coverage, retained module boundaries and cross-owner compatibility, repository root | `dart --suppress-analytics test` | Exit 0; every selected scenario identified as executed or unavailable; unavailable required provenance/Flutter evidence blocks its corresponding acceptance claim |
| Finite public contract integrity | Existing contract bundle and schema/semantic consumers, repository root | `dart contracts/run_tests.dart` | Exit 0; fixture integrity is reported separately from real compiler/Flutter evidence |
| Fixed-base review | Final intended diff and affected standards/acceptance, excluding unrelated pre-existing worktree changes | Repository code-review workflow against one recorded base, with separate standards and acceptance assessment | Required findings resolved; no source/code contradiction, unreviewed shared defect or unintended consumer migration remains |
| Finding disposition | FU-003/FU-007 and all concrete findings from implementation/review | Compare implemented outcomes and Matrix evidence with docs/planning/FOLLOW_UPS.md; retain unrelated FU owners | Each finding is fixed, blocked or deduplicated under its actual owner; FU-003/FU-007 are not declared closed before their acceptance and integration |
| Diff hygiene | Whole intended change, repository root | `git diff --check` | Exit 0 and no unrelated pre-existing edits are reverted or absorbed |
| Contract content | Active contract, repository root | `python3 .agents/skills/change-contract/scripts/contract_lint.py docs/planning/plans/2026-11-28-dart-library-provenance.md` | Exit 0; contract remains consistent with the implemented boundary or is re-entered before material scope changes |
| Active placement | Standard planning map and active artifact placement, repository root | `python3 .agents/scripts/verify_artifacts.py --root .` | Exit 0; directory membership remains the sole active registry |
| Lifecycle closure | Active contract, follow-up owner and existing source references | Manual source/lifecycle review under docs/planning/README.md after implementation evidence and integration | Follow-up disposition reflects actual accepted integration; move completed contract to matching history with its filename preserved only when its lifecycle is complete; no invented design artifact or implementation report |
