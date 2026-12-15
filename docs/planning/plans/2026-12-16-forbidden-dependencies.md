# Change Contract

## Goal

Archway enforces optional named bans on confirmed direct dependencies and answers the same local file decisions for owned planned paths. A policy can select sources by module, subsystem, exact file or directory and targets by local module, exact file or directory, proved package, exact package entry or Dart SDK library. Exact source exceptions affect one named rule. Inspection reports rule, source, target and directive attribution while existing access, reachability and incomplete-analysis behavior remain compatible.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | none | none |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `repo-invariants` | AGENTS.md |
| Other | `verify-rules` | .agents/rules/verification.md |
| Other | `test-rules` | .agents/rules/testing.md |
| Other | `lifecycle` | docs/planning/README.md |
| Other | `architecture` | docs/spec/architecture.md |
| Other | `plan-verdict` | docs/adr/ADR-0004-share-plan-decisions.md |
| Other | `qualified-facts` | docs/adr/ADR-0005-separate-acquisition-and-assessment.md |
| Other | `proved-origin` | docs/adr/ADR-0006-prove-package-origin.md |
| Other | `contract-bundle` | contracts/README.md |
| Other | `policy-shape` | contracts/json/policy.schema.json |
| Other | `result-shape` | contracts/json/public-result.schema.json |
| Other | `cli-semantics` | contracts/json/decision.md |
| Other | `assignment` | contracts/assignment/design.md |
| Other | `package-origin` | contracts/compatibility/package-provenance.md |
| Other | `guide` | README.md |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `policy-projection` | A new or removed root property or selector rule reaches only one validator | request; repo-invariants; policy-shape; architecture | Unit 1 | `policy-projection-proof` |
| `compatibility` | The new policy changes the wire shape or existing disabled behavior | request; cli-semantics; result-shape | Unit 2 | `compatibility-proof` |
| `policy-validation` | An invalid rule is accepted or its error points at the wrong entry | request; policy-shape; cli-semantics | Unit 2 | `policy-validation-proof` |
| `direct-local` | A positive public grant defeats a matching direct local ban | request; plan-verdict; cli-semantics | Unit 2 | `direct-local-proof` |
| `exception-scope` | A listed file bypasses ordinary boundaries or another named rule | request; plan-verdict | Unit 2 | `exception-scope-proof` |
| `occurrence-attribution` | Per-pair matching loses a directive or reports the wrong original location | request; assignment; cli-semantics | Unit 2 | `occurrence-attribution-proof` |
| `named-provenance` | A package alias or local override is treated as the literal import name | request; proved-origin; package-origin | Unit 2 | `named-provenance-proof` |
| `entry-uncertainty` | Unavailable entry evidence erases a known violation or manufactures uncertainty for an excepted rule | request; qualified-facts; package-origin; cli-semantics | Unit 2 | `entry-uncertainty-proof` |
| `examples-priority` | Policy examples diverge from runtime decisions or claim a principal reason without proof | plan-verdict; cli-semantics; request | Unit 2 | `examples-priority-proof` |
| `rule-lifetime` | Target selection scans unrelated rules per edge or moves policy work into acquisition | architecture; qualified-facts; request | Unit 2 | `rule-lifetime-proof` |
| `graph-and-ownership` | New policy reaches the Dart producer or existing declaration and reachability owners | architecture; plan-verdict; qualified-facts; assignment | Unit 2 | `graph-and-ownership-proof` |

## Repository Evidence

- `contracts/json/policy.schema.json:5` / root and selector shape: the schema owns closed policy properties and defines the public named grammar at line 1572 -> derive the affected runtime shape rather than maintaining independent root and named allowlists.
- `lib/src/plan/policy_schema.dart:24` / runtime root validation: the runtime checks a manually enumerated root vocabulary and validates named selectors through the bound format at line 1146 -> make generated public policy data the input for the shipped validator while preserving YAML-specific failures and bound proof identities.
- `tool/validation/generate_policy_path_pattern.dart:8` / reproducible projection: existing generation derives checked-in patterns from schema and the schema tests compare exact bytes -> extend this bounded generator and its freshness gate for root names and the public selector grammar.
- `lib/src/plan/plan.dart:408` / shared local permission: planned files have normalized paths and lexical ownership; check consumes a separate ordinary local decision at line 421 -> one Plan matcher can project the first direct denial to the file query while preserving existing diagnostics in inspection.
- `lib/src/inspection/assessment.dart:1724` / qualified occurrence visit: raw conflicts and withheld occurrences are filtered before assessment, and the named file facet is reconciled at line 2154 -> match only surviving proved direct relations and preserve independent positive facts during incompleteness.
- `lib/src/plan/plan.dart:88` / capture demand: one immutable set is supplied to the adapter through the existing request -> union only exact package-entry selector keys and use the existing pure projection from proved target and namespace.
- `lib/src/inspection/code_file_dependencies.dart:28` / graph projection: reverse part membership is excluded and parallel pairs collapse -> direct inspection consumes occurrences before graph reduction and leaves reachability on its existing route.
- `contracts/json/decision.md:14` / compatibility: diagnostic codes can be extended and JSON2 owned path decisions carry an original pointer -> use `DEPENDENCY_FORBIDDEN` in violations and existing `not_allowed` for owned path results.
- `contracts/json/public-result.schema.json:691` / ownership gate: only two owned endpoints can yield an allowed or denied path decision -> preserve `undetermined/ownership_unknown` and its null pointer otherwise, while inspection may report a confirmed path-only ban independently.
- `contracts/json/oracle/linked.dart:262` / independent verdict evidence: the linked oracle compares diagnostics and anchors -> preserve existing access expectations separately from the new rule matcher and use independent expected endpoints and positions.

## Boundaries

Owner: Plan owns policy admission, exact matching, rules and pointers. Assessment owns qualification consumption and attributed diagnostics. The Dart adapter owns proved native identity and entry evidence. CLI owns existing command transport.
In Scope: Optional policy v2 `forbidden_dependencies` and its local, package and SDK selectors, command and example projections, independent contract verification, and the bounded derivation of affected policy shape.
Out of Scope: New commands, traversal or transitive direct verdicts, new adapters, changes to native resolution or package acquisition, declaration-entry permissions, module-ID verdicts, persistence changes and a general-purpose runtime schema evaluator. Existing reachability, cycle and declaration consumers remain independent.
Source of Truth: `contracts/json/policy.schema.json` owns public shape and `contracts/json/decision.md` owns behavior and precedence. Generate the runtime closed root vocabulary, the shipped Dart policy grammar and the bounded shape descriptors for the new rule section from the schema using the existing build-time derivative. The checked-in derivative has no editable policy data and an exact-byte freshness check. The bound format owns native vocabulary and proof identity; alternate formats retain their vocabulary, and proved native keys are never filtered by policy selector syntax. Plan is the sole runtime direct-rule evaluator.
Compatibility: Policy v2 and response v2 retain their versions. Omitted and empty rules produce existing behavior. New policies require an executable that accepts the optional key. `allows --paths` uses existing fields and `not_allowed` with an original rule pointer for a match between two owned files. If either source or target is excluded, outside scope or unowned, return the existing `undetermined/ownership_unknown` and null pointer. Check adds the diagnostic code to its existing violations channel and respects existing status precedence. No CLI operand or output field is added.
Order Constraints: Schema and derivative update together before runtime activation. One unit activates the optional rule shape and both consumers together. Reconcile raw and repeated evidence before matching, preserve ordinary diagnostics independently, then apply existing sorting, replay and completion handling. Update changed normative text and independent oracle coverage together and refresh bundle receipts last.
Temporal Surface Closure: The generation is published only after closed shape, normalization and structural references are validated. Examples run at the existing pre-acquisition point. Direct findings come from surviving facts in the current Assessment visit and survive subsequent independent coverage gaps or recheck failures.
All-Or-Nothing Failure Boundary: Invalid policy publishes no Plan, starts no adapter work and uses the current invalid-policy transport. A known occurrence-level finding and an unrelated unavailable facet may coexist.
Negative Proof And Fixture Quarantine: Author policy, dependency proof keys, entry facets, expected source positions and graph controls independently. Preserve original malformed pointers, known-negative controls, withholding, exact exception boundaries, former status routes and adapter separation.
Bounded Recognition Scope: Project only the root allowed-property set, existing public use-selector expression and closed shapes needed by the new field from the schema. Stop generation on unsupported shapes for that projection. Runtime retains YAML scalar typing, pointer ordering, normalization, format and reference semantics. Path matching is literal; exceptions and package entries are exact files.
Work Budget And Cost Displacement: Generation runs at build/update time, and uses one bounded schema projection. On admission build requested target-kind indexes once in work linear in selector and exception rows plus their input width. Preserve one immutable generation, one existing named-entry demand set and constant-time exact membership. Query and assessment use matching exact/module/key buckets and canonical directory prefixes, then examine only associated candidates and their source selectors and exceptions. Reuse possessed endpoint and ownership facts. Empty rules skip the matcher. Keep no per-pair, per-context or cross-generation cache. Update and replay build no new rule pass; no foreground or deferred work moves to acquisition, cleanup or rollback. There is no policy mutation or installation phase for these rules.

## Execution Units

### [ ] Unit 1: Derive the affected runtime policy vocabulary from its schema

Owner: Plan policy admission and the existing policy schema derivative.
Boundary: Closed root vocabulary and shipped Dart policy selector syntax. Native proof vocabulary and semantic checks stay with their existing owners.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Extend the existing build-time policy schema derivative and wire the shipped runtime root and named policy checks to its output. Retain the existing finite format route for alternate bindings and YAML-specific diagnostic precedence. Record derivative ownership and freshness in the existing contract maintenance guidance.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `policy-projection-outcome` | Schema properties and `useSelector` evolve under a versioned source schema | Build and use the shipped policy validator and compare with the public schema | The closed root keys and policy dependency grammar follow the schema through the generated Dart projection | Runtime still reports original pointers, YAML typing and native proof vocabulary keep their existing meanings, and stable bytes are checked after generation |

Depends On: None

### [ ] Unit 2: Enforce named direct dependency bans across the existing commands

Owner: Plan matcher and common Inspection Assessment, with existing CLI and contract consumers.
Boundary: Admit an optional map keyed by the current policy identifier grammar. Nonempty `from` and `to` lists are unions. `from` accepts `module`, `subsystem` and `path`. `to` accepts `module`, `path`, whole `dependency` keys and the closed pair `{dependency: package:name, target_file: file.dart}`. `except_from` accepts optional exact `{path: ...}` rows.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Extend the schema-derived closed shape for the block, validate and freeze the rules at admission, and reuse normalized literal paths, scope-aware ownership and proved named endpoints. A trailing slash selects a directory; an exact exception masks only its own rule. In a path query between owned files the first matching YAML rule yields the original denial pointer before ordinary same-owner, allows and public evaluation. Without two owners the query uses the current ownership-unknown projection. For each surviving confirmed import, export, conditional operand, part or part_of occurrence, emit every matching rule independently from existing results. Evaluate package-entry uncertainty only for applicable candidates that require the facet. Extend current policy examples, user guidance and independent linked result verification.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `compatibility-outcome` | An old policy, the same policy with an empty block, and a policy with a matching rule | Use existing CLI validation, file query and check routes | Omitted and empty blocks preserve command outcomes and wire fields; configured policy adds its rule pointer for owned path matches or its violation in check within the existing v2 envelope | IDs queries still report declared module access; a path query without two owned files is undetermined with a null pointer; no public payload field, response reason or version is added |
| `policy-validation-outcome` | A valid base policy with independently modified selector, path, exception, mapping or reference | Validate and check the policy | Both routes reject malformed shape or invalid semantic input with its original pointer and the current schema/path diagnostic family | Lexical failures have `POLICY_PATH_INVALID`; malformed shapes and unknown/wrong-kind structural selector IDs have `POLICY_SCHEMA_INVALID`. Invalid policies publish no Plan and start no compiler acquisition |
| `direct-local-outcome` | Two exact paths matching a rule with a public target and a declared grant, no physical files at query time | Query with `allows --paths`, then check a prepared source project with the same direct dependency | The owned path query is denied at the first matching rule pointer; inspection reports every matching rule independent of the ordinary result | Inspection's path alternatives use canonical file/directory semantics without ownership gates. File-query and local example projections preserve the two-owner precondition. Module/subsystem selection uses scope-aware declared ownership and descendant ancestry. Keep existing positive and negative base results |
| `exception-scope-outcome` | An exact source exception, a nearby source file, a second matching rule and ordinary grants or denials | Query local paths and check confirmed local and named use | Only the excepted rule skips that exact source; remaining rules and ordinary restrictions retain their own results and pointers | Compare normalized exact file identity; no directory or glob bypass and no positive grant from an exception |
| `occurrence-attribution-outcome` | A prepared project has imports, exports, conditional arms and confirmed part and part_of relations, including duplicate pairs at distinct ranges and an indirect-only control | Check the prepared project in JSON and text | Matching direct occurrences produce `DEPENDENCY_FORBIDDEN`; the diagnostic identifies the rule, actual target, source, project and complete directive range | Use canonical paths or proved dependency key with safe resolved identity. Unresolved/withheld facts do not produce speculative bans. Existing Report sorting and exact deduplication apply. Reachability still checks indirect chains |
| `named-provenance-outcome` | A prepared external package with a canonical entry and alias, a different entry, a local override and a proved SDK library | Check direct named uses with whole-package, entry-only and SDK selectors | Whole-package selectors follow the proved key across its entries; an exact entry selector follows the canonical file across aliases; SDK selectors follow the proved library key | The local override remains local; the original specifier or public URI alone cannot establish the key or namespace file. Exact package entries use `target_file` relative to the verified package library namespace |
| `entry-uncertainty-outcome` | A reconciled named fact has a proved key but its required entry file is missing or disputed and the same occurrence has an independent known match | Check applicable, excepted, and whole-key alternatives including a repeated-supplier conflict | Inspection preserves the known violation and publishes the existing required-entry unknown with incomplete status only where an applicable rule still needs the file | An exception or a proved whole-key alternative settles its own rule. A separate unresolved applicable rule retains its uncertainty. Reuse the existing one-per-occurrence entry-evidence reporting boundary |
| `examples-priority-outcome` | Local and named examples include matching rules and one case of a missing applicable entry file beside another known denial | Run `validate` and `check` on the examples and compare hypothetical decisions | For two owned local operands or a known direct named match, the projected direct denial gives `denied/not_allowed` and first proved direct rule attribution. An ownership-unknown local example follows the file query. Legacy known denial can satisfy bare denied when only a new direct match is uncertain; pinned precedence can remain unevaluable | If no definitive denial exists and a matching rule still needs entry proof the example is undetermined. The first proved rule decides attribution even if an earlier rule still needs evidence. No device or file proof is acquired by examples |
| `rule-lifetime-outcome` | A mixture of disjoint exact targets, directory targets and package entry targets is loaded, queried, checked and replayed | Admit one generation and assess direct relations through the existing consumers | One immutable target index accounts for selector rows once and candidate evaluation visits the matched buckets, including eligible directory prefixes and requested package keys | Use one entry-file demand view, qualification before matching, no new I/O or pair cache, no displaced scan or reevaluation during replay or cleanup |
| `graph-and-ownership-outcome` | Policies configure direct bans alongside reachability, ordinary permissions and declaration-entry permissions | Validate declared module access and inspect real direct/indirect evidence | Module queries and declaration-entry checks keep their existing decisions; graph evidence and findings are independent; Assessment consumes detached facts after reconciliation | New Plan evaluators fall under the existing no-adapter-policy dependency family. No new verification-only production hook |

Depends On:
- Unit 1 — produces: schema-derived closed root and shipped selector vocabulary; consumed as: the admission shape and policy key boundary for the optional rules.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `policy-projection-proof` | `policy-projection-outcome` | `STRUCTURED_DATA_CHECK` | Existing schema derivative freshness and Plan shape conformance | The current generator carries path/URI patterns only, while Dart enumerates policy keys and computes the selector grammar independently | A synthetic schema change changes the generated accepted domain, derivative bytes match, and runtime/schema controls agree on valid and invalid real policies | Mutate generator input and exercise the live runtime consumer against independent shape cases. A green manifest or matching current snapshots alone is insufficient | A hard-coded generator prints the correct current key set. A temporary added/removed property and a changed selector pattern must alter the projection deterministically | `EXTEND_COVERAGE` | test/contracts/json_schema_test.dart and existing Plan shape conformance | `policy-projection-admission` |
| `compatibility-proof` | `compatibility-outcome` | `TEST` | CLI query and linked policy contracts with real commands | No valid opted-in policy currently exists; a new enum token would fail v2 shape | Old and empty-block decisions, status and reports agree under the same inputs. Owned denial uses `not_allowed` with a rule pointer; a matching path query without two owned files stays `undetermined/ownership_unknown` with a null pointer | Compare operational fields rather than literal policy hashes after changing YAML. A version number assertion alone is insufficient | An implementation returns a new reason, adds a field, or emits a denial for a path pair with an unowned operand. Validate responses with the original v2 schema and check the explicit ownership control | `EXTEND_COVERAGE` | Existing query CLI and public contract coverage | `compatibility-admission` |
| `policy-validation-proof` | `policy-validation-outcome` | `TEST` | Policy schema plus actual Plan loading and invalid check route | Any opted-in root property currently fails at the root key, so valid rules and field-specific errors are absent | Valid cases publish the policy; malformed and semantic cases fail at the exact offending mapping or element | Compare schema-eligible inputs separately from semantic failures and verify an admitted valid control. Checking only `invalid_policy` is insufficient | A validator rejects every rule or accepts a directory exception after normalization. Check the valid control and the original invalid-field pointer | `EXTEND_COVERAGE` | Existing Plan shape and policy structure schema suites | `policy-validation-admission` |
| `direct-local-proof` | `direct-local-outcome` | `TEST` | Existing path CLI and real prepared Dart check with a linked independent oracle | The future public path currently returns `allowed/declared_allow`; the check has no named direct denial | Independently enumerated path/module/subsystem control cases give exact decisions, matched rule pointers and scoped owners before and after file creation. An unowned path control observes query uncertainty and a positive inspection finding for the confirmed occurrence | Assert both observable entry points and separate owned/unowned, descendant/outside and adjacent directory cases. A shared helper returning denied twice is insufficient | An implementation runs only after resolving a compiler target or compares raw prefixes. Query absent files and verify that `lib2/` does not match `lib/` | `EXTEND_COVERAGE` | Existing query and Dart inspection owner suites | `direct-local-admission` |
| `exception-scope-proof` | `exception-scope-outcome` | `TEST` | Plan path and Assessment exception cases through their real boundaries | The runtime has no rule-local source exception to exercise | The exempt occurrence falls through to base or a second rule; its sibling still fails the first rule; check retains independent base violations | Use independently declared second rule and failing base case. An adapter that simply passes is insufficient | A blanket file skip appears correct with one rule and open grants; require the second rule and base violation on the exempt occurrence | `EXTEND_COVERAGE` | Existing Plan and Inspection boundary suites | `exception-scope-admission` |
| `occurrence-attribution-proof` | `occurrence-attribution-outcome` | `TEST` | Prepared Dart runtime check with independently enumerated operands and report expectations | Existing graph reachability can report a witness but folds pairs and excludes reverse part membership | Exact expected occurrence-by-rule findings, original anchors and status match; an indirect-only control receives only the configured reachability finding | Enumerate fixture directives, ranges and targets independently of report facts. Counts and graph witnesses are insufficient | A per-pair graph evaluator gives one correct diagnostic for two directives. Exact range multiset and part_of/conditional controls expose the lost rows | `EXTEND_COVERAGE` | Existing Dart inspection and check contract owner suites | `occurrence-attribution-admission` |
| `named-provenance-proof` | `named-provenance-outcome` | `TEST` | Prepared package provenance fixture and real Dart SDK route | External-use rules already receive proof facets; named direct bans do not use any of them today | Exact expected rule/target/range combinations cover alias, different entry, local override and the SDK hit | Choose expectations from independently prepared proof relationships. A fake adapter that returns the desired proof cannot establish the real Dart path | Compare literal `package:` spelling instead of the proof. The alias and local override controls must disagree with that implementation | `EXTEND_COVERAGE` | Existing Dart package origins and adversarial provenance suites | `named-provenance-admission` |
| `entry-uncertainty-proof` | `entry-uncertainty-outcome` | `TEST` | Existing repeated-supplier Assignment test seam and real command partial report | Entry uncertainty exists for ordinary use rules only; it cannot currently be attributed to a direct-rule candidate | Exact diagnostics and partial coverage coexist with the positive match; unrelated source and same-rule whole-key controls do not require the facet | Provide competing base-compatible file facets and independent expected reports. A source parse failure that makes everything incomplete is insufficient | Treat missing as nonmatch or request file evidence for every opted-in package. Expected status, known finding and no-duty controls expose either defect | `EXTEND_COVERAGE` | Existing Inspection assignment and prepared Dart adversarial suites | `entry-uncertainty-admission` |
| `examples-priority-proof` | `examples-priority-outcome` | `TEST` | Existing policy examples loading acceptance | Current examples evaluate base permissions only, never a named direct rule or its required-entry priority | Independent allowed/denied, pinned/unpinned, local/named, earlier-unknown/later-known cases report the exact verdict category and example pointer | Use real loader admission and require reachability of expected branch. A test confined to the matcher cannot prove examples use it | Known direct denial is reported unevaluable merely because another rule may match, or earlier unknown hides a wrong pinned legacy reason. Controls distinguish both states | `EXTEND_COVERAGE` | test/plan/policy_examples_test.dart | `examples-priority-admission` |
| `rule-lifetime-proof` | `rule-lifetime-outcome` | `SOURCE_QUERY` | Owner-level traversal and resource proof over the final code and production import graph | Current code has no direct matcher, so it lacks a bounded cost argument for the new policy surface | Derive work from all construction, query and assessment loops and lifetimes; confirm actual empty/disjoint guards and exclusive proof demand consumers | Inspect real call paths and candidate boundaries over an input with disjoint exact keys and over repeated/project lifecycle paths. Timings and the existence of a map do not prove the bound | A map is built at publication but every decision scans all buckets or rebuilds them. Show each traversal and reject any unrelated full rule scan | `NONE` | None | None |
| `graph-and-ownership-proof` | `graph-and-ownership-outcome` | `STATIC_ANALYSIS` | Module graph verifier and unchanged-route coverage | The current module check cannot reject an adapter path to a new policy evaluator until its owner role covers that evaluator | A structurally reachable adapter route to the new matcher fails the existing module owner check; linked and real check controls preserve existing graph and declaration meanings | Verify actual production graph and a bare adapter-to-evaluator violation through the verifier, and inspect the existing declaration consumer path. Imports under approved directories alone are insufficient | An added helper escapes query classification and can be imported by the adapter. An independent graph counterexample must fail | `EXTEND_COVERAGE` | test/module_structure_test.dart and existing declaration/reachability owner checks | `graph-and-ownership-admission` |

## Permanent Artifact Admissions

### `policy-projection-admission`: Schema-owned root and selector projection

Covers: `policy-projection-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: A new or removed root property or selector rule reaches only one validator
Failure mode or stable invariant: The closed root keys and policy dependency grammar follow the schema through the generated Dart projection
Verification owner: Existing schema derivative freshness and Plan shape conformance
Current verification gap: The current generator carries path/URI patterns only, while Dart enumerates policy keys and computes the selector grammar independently
Failing witness: A hard-coded generator prints the correct current key set. A temporary added/removed property and a changed selector pattern must alter the projection deterministically
Durable and refactor-stable value: A synthetic schema change changes the generated accepted domain, derivative bytes match, and runtime/schema controls agree on valid and invalid real policies
Artifact target: test/contracts/json_schema_test.dart and existing Plan shape conformance

### `compatibility-admission`: Opt-in transport compatibility

Covers: `compatibility-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: The new policy changes the wire shape or existing disabled behavior
Failure mode or stable invariant: Omitted and empty blocks preserve command outcomes and wire fields; configured policy adds its rule pointer or violation within the existing v2 envelope
Verification owner: CLI query and linked policy contracts with real commands
Current verification gap: No valid opted-in policy currently exists; a new enum token would fail v2 shape
Failing witness: An implementation returns a new reason, adds a field, or emits a denial for a path pair with an unowned operand. Validate responses with the original v2 schema and check the explicit ownership control
Durable and refactor-stable value: Old and empty-block decisions, status and reports agree under the same inputs. Owned denial uses `not_allowed` with a rule pointer; a matching path query without two owned files stays `undetermined/ownership_unknown` with a null pointer
Artifact target: Existing query CLI and public contract coverage

### `policy-validation-admission`: Direct dependency policy admission

Covers: `policy-validation-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: An invalid rule is accepted or its error points at the wrong entry
Failure mode or stable invariant: Both routes reject malformed shape or invalid semantic input with its original pointer and the current schema/path diagnostic family
Verification owner: Policy schema plus actual Plan loading and invalid check route
Current verification gap: Any opted-in root property currently fails at the root key, so valid rules and field-specific errors are absent
Failing witness: A validator rejects every rule or accepts a directory exception after normalization. Check the valid control and the original invalid-field pointer
Durable and refactor-stable value: Valid cases publish the policy; malformed and semantic cases fail at the exact offending mapping or element
Artifact target: Existing Plan shape and policy structure schema suites

### `direct-local-admission`: Shared local direct permission

Covers: `direct-local-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: A positive public grant defeats a matching direct local ban
Failure mode or stable invariant: The owned path query is denied at the first matching rule pointer; inspection reports every matching rule independent of the ordinary result
Verification owner: Existing path CLI and real prepared Dart check with a linked independent oracle
Current verification gap: The future public path currently returns `allowed/declared_allow`; the check has no named direct denial
Failing witness: An implementation runs only after resolving a compiler target or compares raw prefixes. Query absent files and verify that `lib2/` does not match `lib/`
Durable and refactor-stable value: Independently enumerated path/module/subsystem control cases give exact decisions, matched rule pointers and scoped owners before and after file creation. An unowned path control observes query uncertainty and a positive inspection finding for the confirmed occurrence
Artifact target: Existing query and Dart inspection owner suites

### `exception-scope-admission`: Rule-local exact source exception

Covers: `exception-scope-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: A listed file bypasses ordinary boundaries or another named rule
Failure mode or stable invariant: Only the excepted rule skips that exact source; remaining rules and ordinary restrictions retain their own results and pointers
Verification owner: Plan path and Assessment exception cases through their real boundaries
Current verification gap: The runtime has no rule-local source exception to exercise
Failing witness: A blanket file skip appears correct with one rule and open grants; require the second rule and base violation on the exempt occurrence
Durable and refactor-stable value: The exempt occurrence falls through to base or a second rule; its sibling still fails the first rule; check retains independent base violations
Artifact target: Existing Plan and Inspection boundary suites

### `occurrence-attribution-admission`: Direct occurrence eligibility and attribution

Covers: `occurrence-attribution-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: Per-pair matching loses a directive or reports the wrong original location
Failure mode or stable invariant: Matching direct occurrences produce `DEPENDENCY_FORBIDDEN`; the diagnostic identifies the rule, actual target, source, project and complete directive range
Verification owner: Prepared Dart runtime check with independently enumerated operands and report expectations
Current verification gap: Existing graph reachability can report a witness but folds pairs and excludes reverse part membership
Failing witness: A per-pair graph evaluator gives one correct diagnostic for two directives. Exact range multiset and part_of/conditional controls expose the lost rows
Durable and refactor-stable value: Exact expected occurrence-by-rule findings, original anchors and status match; an indirect-only control receives only the configured reachability finding
Artifact target: Existing Dart inspection and check contract owner suites

### `named-provenance-admission`: Proved package and SDK target identity

Covers: `named-provenance-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: A package alias or local override is treated as the literal import name
Failure mode or stable invariant: Whole-package selectors follow the proved key across its entries; an exact entry selector follows the canonical file across aliases; SDK selectors follow the proved library key
Verification owner: Prepared package provenance fixture and real Dart SDK route
Current verification gap: External-use rules already receive proof facets; named direct bans do not use any of them today
Failing witness: Compare literal `package:` spelling instead of the proof. The alias and local override controls must disagree with that implementation
Durable and refactor-stable value: Exact expected rule/target/range combinations cover alias, different entry, local override and the SDK hit
Artifact target: Existing Dart package origins and adversarial provenance suites

### `entry-uncertainty-admission`: Independent findings under missing entry proof

Covers: `entry-uncertainty-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: Unavailable entry evidence erases a known violation or manufactures uncertainty for an excepted rule
Failure mode or stable invariant: Inspection preserves the known violation and publishes the existing required-entry unknown with incomplete status only where an applicable rule still needs the file
Verification owner: Existing repeated-supplier Assignment test seam and real command partial report
Current verification gap: Entry uncertainty exists for ordinary use rules only; it cannot currently be attributed to a direct-rule candidate
Failing witness: Treat missing as nonmatch or request file evidence for every opted-in package. Expected status, known finding and no-duty controls expose either defect
Durable and refactor-stable value: Exact diagnostics and partial coverage coexist with the positive match; unrelated source and same-rule whole-key controls do not require the facet
Artifact target: Existing Inspection assignment and prepared Dart adversarial suites

### `examples-priority-admission`: Shared policy example verdict and priority

Covers: `examples-priority-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: Policy examples diverge from runtime decisions or claim a principal reason without proof
Failure mode or stable invariant: For two owned local operands or a known direct named match, the projected direct denial gives `denied/not_allowed` and first proved direct rule attribution. An ownership-unknown local example follows the file query. Legacy known denial can satisfy bare denied when only a new direct match is uncertain; pinned precedence can remain unevaluable
Verification owner: Existing policy examples loading acceptance
Current verification gap: Current examples evaluate base permissions only, never a named direct rule or its required-entry priority
Failing witness: Known direct denial is reported unevaluable merely because another rule may match, or earlier unknown hides a wrong pinned legacy reason. Controls distinguish both states
Durable and refactor-stable value: Independent allowed/denied, pinned/unpinned, local/named, earlier-unknown/later-known cases report the exact verdict category and example pointer
Artifact target: test/plan/policy_examples_test.dart

### `graph-and-ownership-admission`: Evaluation owner boundary

Covers: `graph-and-ownership-outcome`
Impact: `EXTEND_COVERAGE`
Failure family: New policy reaches the Dart producer or existing declaration and reachability owners
Failure mode or stable invariant: Module queries and declaration-entry checks keep their existing decisions; graph evidence and findings are independent; Assessment consumes detached facts after reconciliation
Verification owner: Module graph verifier and unchanged-route coverage
Current verification gap: The current module check cannot reject an adapter path to a new policy evaluator until its owner role covers that evaluator
Failing witness: An added helper escapes query classification and can be imported by the adapter. An independent graph counterexample must fail
Durable and refactor-stable value: A structurally reachable adapter route to the new matcher fails the existing module owner check; linked and real check controls preserve existing graph and declaration meanings
Artifact target: test/module_structure_test.dart and existing declaration/reachability owner checks

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Preparation | Prepared SDK and dependency fixtures | `dart --suppress-analytics pub get --enforce-lockfile` and the prepared `PUB_CACHE` requirements in `tool/ci/README.md` | Locked dependencies and required fixture cache available |
| Static analysis | Changed Dart and direct consumers | `dart --suppress-analytics analyze` | Exit 0 |
| DCM rules | Repository Dart | `dcm analyze . --no-analytics` | Exit 0 |
| DCM metrics | Repository Dart | `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Complete repository scan and exit 0 |
| Source suite | Full repository | `dart --suppress-analytics test` | Exit 0 with optional fixture and host skips reported |
| Aggregate contracts | Policy schema, normative text, fixtures and receipts | `dart --suppress-analytics run contracts/run_tests.dart` | Manifest hashes and tests pass |
| CLI transport | Public query and check routes | Existing prepared CLI route with JSON and explicit text, original ranges, exit status and matched policy | Both forms preserve observable attribution and status precedence |
| Authority and links | Policy guidance, architecture text, derivative and actual routes | Inspect changed links, original owners and real public consumers against the Matrix | Every changed link resolves and authored behavior agrees with consumers and evidence |
| Finding disposition | Complete diff from fixed base | Apply the repository verification rules to every discovered impact and finding | All required findings resolved or reported under the governing policy |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active contract and final integration | `python3 .agents/scripts/verify_artifacts.py --root .` and the planning lifecycle | Active work is integrated and the completed contract is filed in history |
