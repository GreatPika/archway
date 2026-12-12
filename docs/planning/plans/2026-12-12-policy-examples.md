# Change Contract

## Goal

Archway validates optional architecture policy examples for hypothetical file, external package and SDK library dependencies through its existing permission decisions. Both validate and check protect an allowed or denied decision and any pinned denial reason before source files exist. Example errors report their original YAML location and expected and actual decisions, and reject the policy with exit 2. Both commands offer explicit human-readable results alongside the default compatible JSON2 transport.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `examples-design` | docs/planning/designs/2026-12-12-policy-examples.md |
| Research | none | none |
| PLAN | none | none |
| Other | `request` | user request |
| Other | `repository-rules` | AGENTS.md |
| Other | `inspection-rules` | .agents/rules/repository-inspection.md |
| Other | `test-rules` | .agents/rules/testing.md |
| Other | `verification-rules` | .agents/rules/verification.md |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `product-rules` | docs/spec/requirements.md |
| Other | `module-boundaries` | docs/spec/architecture.md |
| Other | `acceptance-routes` | docs/spec/acceptance.md |
| Other | `machine-rules` | contracts/json/decision.md |
| Other | `policy-schema` | contracts/json/policy.schema.json |
| Other | `wire-schema` | contracts/json/public-result.schema.json |
| Other | `plan-decisions` | lib/src/plan/plan.dart |
| Other | `plan-loader` | lib/src/plan/policy_loader.dart |
| Other | `plan-admission` | lib/src/plan/policy_admission.dart |
| Other | `runtime-shape` | lib/src/plan/policy_schema.dart |
| Other | `lexical-paths` | lib/src/plan/repository_path.dart |
| Other | `bound-format` | lib/src/plan/project_format.dart |
| Other | `rule-inputs` | lib/src/plan/dependency_rule_admission.dart |
| Other | `check-owner` | lib/src/inspection/inspection.dart |
| Other | `use-assessment` | lib/src/inspection/assessment.dart |
| Other | `cli-dispatch` | lib/src/cli/cli.dart |
| Other | `cli-invocation` | lib/src/cli/invocation.dart |
| Other | `cli-rendering` | lib/src/cli/cli_output.dart |
| Other | `named-provenance` | contracts/compatibility/package-provenance.md |
| Other | `user-guide` | README.md |
| Other | `release-notes` | CHANGELOG.md |
| Other | `bundle-rules` | contracts/README.md |
| Other | `delivery-rules` | contracts/compatibility/delivery.md |
| Other | `bundle-receipt` | contracts/manifest.json |
| Other | `process-capture` | test/cli_process_smoke.dart |
| Other | `dart-vocabulary` | lib/src/inspection/dart_project_format.dart |
| Other | `runtime-evidence` | docs/implementation/runtime-failures.md |
| Other | `filesystem-evidence` | docs/implementation/filesystem-io.md |
| Other | `dart-evidence` | docs/implementation/dart-check.md |
| Other | `ci-evidence` | tool/ci/README.md |
| Other | `bundle-consumer` | contracts/run_tests.dart |
| Other | `path-derivative` | tool/validation/generate_policy_path_pattern.dart |
| Other | `schema-direction-check` | test/contracts/json_schema_test.dart |
| Other | `contract-cases` | test/contracts/public_contract_test.dart |
| Other | `load-cases` | test/plan_test.dart |
| Other | `acquisition-cases` | test/inspection/adapter_boundary_test.dart |
| Other | `cli-cases` | test/cli_test.dart |
| Other | `prepared-check-cases` | test/dart_inspection_test.dart |
| Other | `prepared-package-cases` | test/dart_package_adversarial_test.dart |
| Other | `module-direction-check` | test/module_structure_test.dart |

## Classification

Profile: `BEHAVIOR_CHANGE`
Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `text-option-admission` | Wrong command or value admits text or changes usage framing | examples-design R-004/R-007, D-005, A-006, I-013 | Unit 1 and Bounded Recognition Scope | `format-grammar-evidence` |
| `outcome-presentation` | Text loses an applicable diagnostic channel, summary, status or selected policy | examples-design D-005, A-006, I-013 | Unit 1, existing completed outcome | `text-renderer-evidence` |
| `compiled-text-selection` | Actual executable differs from captured rendering or status-to-exit mapping | examples-design D-005, A-006 | Unit 1, process transport | `text-process-evidence` |
| `transport-summary-authority` | Contract index or delivery summary still claims unconditional JSON or infers installation | examples-design D-005, A-009, I-005/I-006 | Unit 1, consumer summaries | `summary-evidence` |
| `normative-authority-alignment` | Requirements, architecture and machine rules contradict an exposed stage | examples-design R-006, D-001/D-004/D-005, A-008, I-001/I-002/I-003 | Units 1–3, authority transition with its producer | `authority-evidence` |
| `receipt-integrity` | Bundle consumers see stale hashes, missing files or unauthorized version change | examples-design R-008, A-010, I-007 and bundle-rules | Order Constraints and Units 1–3 | `receipt-evidence` |
| `parsed-local-domain` | Authoring schema is open, diverges from the stated local form or changes old required fields | examples-design R-002/R-007, D-001, A-001, I-004 | Unit 2, authoring shape | `parsed-file-shape-evidence` |
| `runtime-local-domain` | Invalid example shape or lexical path reaches evaluation or reports the wrong original field | examples-design R-002, D-001, A-001, I-011 | Unit 2, runtime load across enabled and disabled routes | `runtime-shape-evidence` |
| `local-access-precedence` | A permission or reason regression silently passes a local assertion | examples-design R-001/R-002, D-002, A-002 | Unit 2, shared exact-file decision | `local-decision-evidence` |
| `ownership-unknown-refusal` | An excluded, outside-scope or unowned source or target satisfies a deny assertion | examples-design R-002, D-002/D-005, A-002/A-007 | Unit 2, no-owner error | `unowned-evidence` |
| `all-rows-public-diagnostics` | A validating route drops later errors or reports incorrect YAML location, result or reason | examples-design R-003/R-004, D-004/D-005, A-006, I-013 | Unit 2, captured combined report | `example-cli-evidence` |
| `unselected-assertions` | A well-formed failed assertion blocks owner, node, subsystem, allows or export | examples-design R-007, D-004, A-004 | Unit 2, disabled semantics and route integrity | `disabled-route-evidence` |
| `failing-check-stops-acquisition` | A mismatch starts contract probes, corpus enumeration or an adapter before reporting invalid policy | examples-design R-003/R-005, D-004, A-004/A-007, I-012 | Unit 2, admission and Inspection ordering | `acquisition-evidence` |
| `admission-work-and-lifetime` | Repeated comparison, inactive work, retained rows, re-reading or replay undermines the admitted-generation budget | examples-design D-004, A-004, H-002 | Unit 2, Work Budget And Cost Displacement | `work-lifetime-evidence` |
| `load-cancellation-precedence` | Early cancellation changes hash acceptance, becomes a partial assertion result or starts later I/O | examples-design D-004, A-004 and runtime-evidence | Unit 2, Temporal Surface Closure | `load-cancellation-evidence` |
| `prepared-check-continuation` | A passing example suppresses normal inspection or fabricates findings or facts | examples-design D-004, A-005, I-012 | Unit 2, prepared project route | `prepared-check-evidence` |
| `compiled-example-exit` | Actual processes omit example evidence, leave stray output or return an incorrect OS exit | examples-design R-004, D-005, A-006 | Unit 2, runtime-free compiled case | `example-process-evidence` |
| `negative-case-isolation` | Negatives prove another failure or derive expected truth from production | examples-design D-006, A-007, I-008 and test-rules | Unit 2, Negative Proof And Fixture Quarantine and acceptance authority | `negative-evidence-audit` |
| `operator-example-guidance` | Documented examples or format fail when followed or misstate the executable upgrade prerequisite | examples-design R-007, A-011, I-009/I-010 | Units 2–3, current-source guidance and Unreleased | `operator-guide-evidence` |
| `parsed-qualified-domain` | Authoring schema rejects a new qualified form, accepts a mixed target or forks existing use-selector grammar | examples-design D-001/D-003, A-001, I-004 and repository-rules | Unit 3, one parsed use-key definition | `parsed-named-shape-evidence` |
| `runtime-qualified-domain` | Runtime shape admits an invalid named key or file/literal facet, or changes old load behavior | examples-design D-001/D-003, A-001, I-011 | Unit 3, bound Plan admission | `runtime-named-shape-evidence` |
| `qualified-permission-precedence` | Literal or target input is ignored, an earlier denial is displaced, or a missing reached input allows | examples-design R-003, D-003, A-003 | Unit 3, named decisions | `named-decision-evidence` |
| `priority-reason-uncertainty` | A proved denial is lost or an unproved priority reason satisfies a pin | examples-design R-003, D-003, A-003 | Unit 3, partial named evidence | `priority-reason-evidence` |
| `named-source-ownership` | A hypothetical named dependency acquires a module from an excluded, outside-scope or unowned source | examples-design R-002/R-005, D-003/D-005, A-003/A-007 | Unit 3, named source ownership | `unowned-named-evidence` |
| `production-named-evidence` | Example-only behavior changes actual provenance or the default named caller | examples-design D-003, A-003 and E-027/E-034 | Unit 3, existing real check evidence | `named-compatibility-evidence` |
| `exclusion-and-direction` | An evaluator or fixture starts resolving hypothetical imports, reverses a dependency or becomes policy authority | examples-design R-005, D-003/D-006, A-003/A-007 and H-001 | Out of Scope, Owner and canonical route review | `direction-evidence` |
| `architecture-reentry` | A later unmet resolution, resource or wire constraint is treated as implementation freedom | examples-design H-001/H-002/H-003 | Order Constraints and Verification Gate | `direction-evidence` |

## Repository Evidence

- `lib/src/cli/invocation.dart:15` / option admission: the existing grammar owns each option's command set and arity, and decides Mermaid separately at line 177 -> extend its format boundary and keep help as its presentation.
- `lib/src/cli/cli.dart:28` / early dispatch: usage and root-access errors occur before normal result writing, help is separate and check enters Inspection at line 59 -> carry the admitted format to operational results while keeping usage and information routes distinct.
- `lib/src/cli/cli_output.dart:125` / completed outcome: Inspection's status, payload and policy diagnostics already enter the same CLI outcome, and line 171 owns writer selection and exits -> render that result directly without duplicate status logic or a second report model.
- `contracts/json/public-result.schema.json:142` / diagnostic vocabulary: existing JSON fields admit open codes, messages, optional contextual values and RFC6901 pointers, and line 1870 provides validate invalid-policy/2 -> reuse the result schema and attribution.
- `lib/src/cli/cli.dart:117` / policy commands: validate, owner, node, subsystem, allows and export share one load -> enable assertions at the validate branch of this call, leaving the other command semantics accessible.
- `lib/src/inspection/inspection.dart:52` / check load: check independently calls the same loader and retains policy-byte observation before its Plan guard at line 86 -> activate both validating routes together when they first accept examples.
- `lib/src/plan/policy_loader.dart:61` / load sequence: accepted hash precedes synchronous admission, contract probes follow it, and a caught admission error returns related diagnostics and no Plan -> evaluate immediately at the admission owner and use the existing failure boundary.
- `lib/src/plan/policy_admission.dart:52` / generation: the candidate is built from the current parsed values before local references leave admission -> compare against that candidate and retain only diagnostics on failure.
- `lib/src/plan/policy_schema.dart:23` / runtime shape: unknown keys are rejected with their original pointers, independently of later decisions -> admit the same closed input vocabulary on all runtime load routes.
- `contracts/json/policy.schema.json:1300` / lexical authority: parsed paths already reference one coarse definition, and the generator consumes only its selected patterns -> reuse it and retain its existing byte derivative.
- `contracts/json/policy.schema.json:176` / qualified key consumers: allow, deny and entrypoint properties repeat the same two-namespace string grammar as reachability at lines 1198 and 1236 -> give that identical parsed grammar one definition in its current schema when adding the named example consumer.
- `lib/src/plan/project_format.dart:117` / bound key vocabulary: runtime admission already validates the format's qualified use selectors -> reuse its bound parameter rather than copying the shipped Dart schema vocabulary into the evaluator.
- `lib/src/plan/repository_path.dart:23` / exact-file validation: lexical normalization rejects absolute roots, directory intent and escaping parent segments without native I/O -> use it for every example file literal.
- `lib/src/plan/plan.dart:411` / file decisions: allowsPaths and the path query share pathPermission, which returns both classified endpoints with the decision -> reuse those results and compare the verdict and optional reason independently.
- `lib/src/plan/plan.dart:135` / named precedence: foreign ownership, name, file and literal are evaluated in order and a literal denial may coexist with file uncertainty -> hold the example mode inside the same named predicate and distinguish its binary verdict from priority reason.
- `lib/src/inspection/assessment.dart:1536` / existing named consumer: Assessment forwards resolved key and optional separate literal/file evidence and observes uncertainty independently -> preserve its calls and actual check behavior.
- `test/plan_test.dart:520` / verified boundary seam: existing IOOverrides observe contract-reference probes directly and the load cancellation cases at line 2700 observe actual byte acceptance -> use the existing fault boundaries, not a new production hook.
- `test/inspection/adapter_boundary_test.dart:1803` / acquisition seam: the common check tests can observe corpus inventory through existing filesystem and binding injection -> a failing case can separately detect corpus and adapter admission attempts.
- `test/dart_inspection_test.dart:947` / prepared SDK facts: current named-target tests exercise the real check path, and `test/dart_package_adversarial_test.dart:79` does so for canonical package targets -> use real prepared controls where actual evidence matters.
- `test/cli_process_smoke.dart:47` / actual command boundary: the harness launches a supplied executable from a foreign cwd with runtime PATH cleared and observes streams and OS exit -> exercise explicit text and absent files without conflating capture with actual process evidence.
- `contracts/run_tests.dart:9` / receipt consumer: the verifier independently enumerates actual bundle files and hashes bytes -> refresh after every unit changing a covered contract surface.
- `test/contracts/json_schema_test.dart:14` / existing derivative check: generated path/URI patterns are compared to their owning schema bytes -> retain their existing definitions and check with the aggregate contracts.
- `docs/spec/acceptance.md:323` / proof owners: Plan, common Inspection, captured CLI and actual process evidence have different limits -> keep direct verification with each changed boundary.
- `.agents/rules/verification.md:10` / required implementation gate: changed Dart, public contracts and lifecycle select independent checks -> keep repository-wide closure separate from focused outcome evidence.

## Boundaries

Owner: Plan owns YAML admission and hypothetical assertions over its existing path and named permission decisions. Inspection owns real evidence and its invalid-Plan acquisition guard. CLI owns invocation admission, presentation and process result.

In Scope: The examples-design R-001 through R-004 and I-001 through I-013 transitions, staged as CLI presentation, working file examples, then qualified package and SDK examples. The scope includes exact failure semantics and the source-owner and actual transport proof in A-001 through A-011.

Out of Scope: Under examples-design R-005, D-003 and H-001/H-003, no actual import resolution or provenance proof for examples, probing hypothetical files or named target metadata, acquisition adapters or new commands, expanded JSON2 structure, or new supported runtime or installation claim. Existing check remains the owner of actual evidence.

Source of Truth: Policy authors own the expectation rows. Plan is the sole permission producer and bound ProjectFormat owns runtime use-key vocabulary. Parsed policy schema defines the shipped parsed-data shape and its shared path and qualified-key vocabulary. Runtime admission enforces the same field envelope plus YAML and lexical semantics using the existing owners. Keep exact path patterns on the existing generator route. Consolidate the equivalent qualified use-key schema consumers when introducing the named example consumer. Machine semantics live in `contracts/json/decision.md`. JSON2 shape is owned by the existing public schema. Text, help and durable summaries project their respective CLI or contract authorities. Receipt bytes and independent authored verification cases convey coverage, not production meaning.

Compatibility: Add `--format text` only to validate and check. Default JSON2 framing, fields, versions, status precedence, usage errors, export and existing queries stay compatible. Accept version 2 policies with optional `examples`. Omission and an empty list add no assertion work. Upgrade the executable before adding the key. When file examples first become available, both validating commands enforce the entire admitted domain. The later named form enlarges that domain, leaving prior policies and reports valid. Existing named calls and source inspection retain their evidence and disposition.

Order Constraints: Land text only when its executable route, documentation and direct proof agree. Expose any admitted example form only with both validating consumers, same-stage authority updates and direct evidence. Complete base admission before example decisions, and all example decisions before reference probes or Plan publication. Observe policy identity as before in check. Refresh the receipt after the final byte changes in each unit touching the bundle. Re-enter architecture on examples-design H-001, H-002 or H-003 before dependent work changes the approved boundary.

Temporal Surface Closure: Preserve delivery and accepted hash behavior during existing asynchronous type, read and reference waits. The selected example pass is synchronous on one admitted Plan and adds no reentrant callback or wait. An invalid base policy keeps its earlier failure. Example failures accumulate before returning no Plan, and forbid later reference and acquisition work. Check's existing policy observation stays admissible and successful checks retain normal acquisition, replay and cancellation handling.

All-Or-Nothing Failure Boundary: The feature introduces no irreversible mutation. Plan admission publishes no partial candidate on any assertion failure. Existing result publication returns one complete invalid-policy result with every observed example failure. Default JSON, usage handling and existing export effects stay at their present boundaries.

Negative Proof And Fixture Quarantine: Exercise isolated malformed, unowned, missing-input, wrong-decision and reason-only cases through their real owners with repaired controls. Test expectations are independently authored and may not confer ownership or provenance or activate any production recognition. Observe actual refusal to issue acquisition at the injection seams already provided by the repository.

Bounded Recognition Scope: Existing policy shape admission recognizes only the optional ordered examples list and its two closed target forms by the final unit. It rejects unknown keys, invalid values and invalid lexical files at the original owning fields under normal first-error precedence. CLI option admission accepts only the authorized text mode on the two commands, retaining its existing usage and Mermaid bounds. The proof consumes authored policy inputs, bounded source ownership, JSON and actual stream outputs. No general source or documentation scanner is required.

Work Budget And Cost Displacement: Construction uses the already accepted bytes and existing single parse and base Plan generation. On enabled routes the additional semantic work is one synchronous pass and one decision per admitted row, bounded by existing lexical and permission lookups. Disabled, missing and empty examples add no semantic comparison. Mutation or reset has no example state to synchronize. A new invocation assesses its own accepted generation, and normal replay still observes its existing inputs without replaying examples. Publication retains only the existing completed Plan or error diagnostics and renders the selected completed outcome once. Queries can admit shape but perform no example comparisons. Cleanup has no new I/O, file handles or persisted state, and parse/row work expires in admission. No additional source, reference, policy or named-target acquisition may absorb displaced example work. Normal contract probes, policy observation and real check on their original paths remain authorized.

## Execution Units

### [ ] Unit 1: Render existing validate and check outcomes in explicit text

Owner: CLI invocation and completed-result presentation.
Boundary: Existing validate and check dispatch, help and result rendering. Include the transport slices of product, architecture, machine, acceptance, contract-index and delivery authorities, and the bundle receipt update.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit the explicit text option at the existing grammar, project the already completed result with its status, policy path if available, counts or coverage summary, and all applicable diagnostics. Use original YAML attribution where a policy diagnostic has a pointer. Retain default JSON2, usage/error precedence, pre-policy information modes and independent export. Update the owning format description wherever this release candidate becomes usable and refresh covered bytes.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `select-explicit-text` | Existing commands with or without format options | Parse and invoke validate, check, export and other read commands | Only validate/check accept explicit text. Applicable help advertises it. Bad value, repeated or incompatible option yields JSON usage/64 | Existing separate and equals forms apply. Usage fails before policy work. Export still admits Mermaid only |
| `render-completed-text` | Valid, invalid, negative or incomplete operational outcomes with attributable diagnostics | Render the same admitted command with and without text selection | Text shows agreed status, policy location when available, summary if available and every applicable diagnostic channel. Default JSON2 exposes its original outcome | Shared exit result. No extra load, new JSON fields, runtime behavior or format selection by result status |
| `publish-text-process` | Compiled CLI and authored available or invalid policy | Invoke actual validate and check in both selected presentations | Correct stdout contents, separate error stream, termination and OS result for success and policy failure | Compare to the existing JSON contract. Evidence is process-level on the executed host |
| `publish-transport-authorities` | CLI format is available | Publish the affected normative format and consumer summaries | The transport clauses, help and delivery reference describe the admitted exception and existing default | No claims about measured installation or feature syntax introduced in later units |
| `refresh-contract-receipt` | Covered contract bytes change in any unit | Refresh the receipt from final bundle contents | All current files and hashes agree and required revisions advance | Preserve independent policy/public versions. Refresh within each changing unit |

Depends On: None

### [ ] Unit 2: Enforce file examples in both validating commands

Owner: Plan admission, with the two existing validating command consumers.
Boundary: Closed local example form, file decision comparison, load lifecycle, failure publication and ordinary check continuity. Publish the corresponding local example slices of requirements, architecture, semantic contract, policy schema, acceptance, user guide, changelog and bundle receipt together.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Admit the optional ordered `examples` list with closed `from`, `to: {path}`, `expect` and optional `reason` rows. Source and target are exact repository file paths. Expect exactly `allowed` or `denied`, with an optional nonempty exact reason only for denied. Route validate and common check through the admission-time pass. Use the shared ownership and file decision. Emit `POLICY_EXAMPLE_MISMATCH` for known disagreement and `POLICY_EXAMPLE_UNEVALUABLE` for unavailable ownership or decision. Collect every failed row at its original `/examples/i` rule pointer and report the YAML path from the existing selected policy identity. Use the current invalid-policy boundary. Other load routes validate input shape and retain normal queries and export on failed but well-formed assertions. Record only the now-supported local form in stage guidance.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `admit-local-example-data` | Parsed policy with optional local examples | Validate the parsed shape | Valid local, omitted and empty cases pass. Invalid closed keys, types, required fields, local target shape, and expectation/reason combinations fail | Use the existing shared path and prior root requirements. Lexical ownership and exact-file semantics stay at runtime |
| `admit-local-example-yaml` | Policies with valid, invalid or lexically invalid example fields | Load normally and through enabled validation | Both routes admit valid input, reject malformed input at its original field, and normalize or reject portable exact-file spellings | Old base parser precedence and shape on all loads remain. Malformed shape never reaches assertion execution |
| `match-file-decisions` | Authored absent-file UI/Billing, same-owner, layer and grant inputs | Evaluate local assertions | Correct allowed and denied outcomes. Changes in grant, layer or public access produce the proper actual decision and reason, including denial with a different reason | Use the existing lexically classified path predicate and original decision pointer. No native lookup of hypothetical paths |
| `reject-nonowned-paths` | Source or target independently excluded, outside scope or unowned | Attempt to assert a denied local dependency | The affected row is unevaluable with undetermined/ownership_unknown and endpoint attribution | A real permission denial on an owned pair remains assertable |
| `publish-all-example-errors` | Valid base policy and several eligible rows, including a pass and separated failures | Run validate and check in default JSON and text on the selected policy | Each failure is published with its original row, code, expected and actual decisions and reason evidence, under invalid_policy/2 | Preserve selected policy and accepted hash, check invalid-plan payload, null validate payload, and authoritative diagnostic channels |
| `retain-policy-query-results` | Well-formed policy with a failed assertion | Invoke owner, node, subsystem, allows and export | Normal query and export results remain available. Shape-invalid configuration still fails load | No example comparison or changed output or grants on these routes |
| `refuse-early-acquisition` | Failing examples with a valid base policy, local contract reference and declared project | Invoke the validating load and common check | Existing invalid-policy boundary returns no Plan. No subsequent contract probe, corpus enumeration or adapter opening occurs | Existing accepted-byte observation stays. Invalid base policy wins over assertions |
| `bound-example-pass` | Enabled, disabled, absent and empty inputs and a later check replay | Load, compare, publish or reject and complete the original lifecycle | Enabled admitted rows are compared once in one generation, disabled cases perform no assertion comparisons, and raw rows expire within admission | Meet each phase bound in Work Budget And Cost Displacement. Original read, reference and replay ownership remains |
| `preserve-load-cancellation` | Cancellation delivered around the established load waits with independently controlled bytes | Invoke validating loads and the common check | Earlier cancellation ends the existing load with error/2, preserves exactly the applicable accepted hash and issues no later work | No preemption claim for synchronous validation. Preserve the existing post-admission check path |
| `continue-prepared-inspection` | A real prepared Dart project with a clean case and an independently known source violation | Run ordinary check with omitted and passing file examples | Real facts, coverage, known violation and status agree across corresponding cases | Inspect actual prepared inputs with existing acquisition rather than creating facts from examples |
| `publish-compiled-examples` | Compiled CLI, custom selected policy and missing example files | Run both commands in JSON2 and text with passing and multiple failing examples | Policy path, row, decision and reason evidence agree with the authored cases and OS exits 0/2 | No discoverable external runtime is required for this route. Keep platform and installed claims separate |
| `publish-file-authorities` | Local examples are enabled on both validating routes | Update their product, architecture and machine authorities | They describe the admitted file form, owner, timing, failure and preserved query routes with the same status and attribution as the observed commands | Keep authoring shape and semantic ownership distinct |
| `record-owner-proof-limits` | Acceptance sources and independently isolated example cases | Apply the changed product scope and evidence routes | Each negative reaches its owning guard. Acceptance records the Plan, fault/acquisition, real check, captured and actual process boundaries separately | No fixture marker or copied result owns production truth |
| `guide-local-operators` | Candidate with both validating commands and paired Billing configuration | Follow the current-source guidance and vary the two policy boundaries independently | Pair passes, loss of the grant or widened public exposure gives the correct row failure, and the guide and Unreleased entry explain usage and upgrade | Compiled route evidence applies to its actual host. Older preview and installed acceptance remain separate |

Depends On:
- Unit 1 — produces: explicit text projection from the existing CLI outcome and policy attribution; consumed as: the published text evidence for actual example diagnostics.

### [ ] Unit 3: Extend examples to package and SDK decisions

Owner: Plan named-policy admission and the shared nonlocal decision owner.
Boundary: Qualified target form and optional literal and target-file facets, existing named consumers, and synchronized schema, runtime, normative, acceptance and operator guidance slices. Retain both validating consumers through their existing admission route.
Verification Profile: `BEHAVIOR_CHANGE`
Change: Expand `to` to the mutually exclusive closed `{dependency, specifier?, target_file?}` form. Reuse the bound use-key vocabulary and shared named decision order, from exclusive owner and key rules through entry-file and exact decoded literal rules. Interpret the optional normalized exact file from the selected packageUri, SDK root or embedder library namespace as applicable. In example mode, a reached active literal rule with an omitted literal after an allowed target yields undetermined. Keep any preceding uncertainty or decisive denial and preserve the default named call. Separate known denial from unknown priority reason. Consolidate equivalent parsed use-key declarations within the owning schema for existing and new consumers without changing their grammar. Preserve actual named callers and broaden documentation and independent controls only to the admitted form.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `admit-named-example-data` | Prior file shapes and independently authored qualified, malformed and combined target forms | Validate parsed policy data | Package and SDK example targets are accepted and invalid shapes are rejected. Existing equivalent selector consumers use the same exact parsed grammar | No new copy of the pattern, no package-only grammar change and no generated path/URI derivative changes |
| `admit-named-example-yaml` | Bound qualified keys, invalid namespaces/keys, optional literal and file inputs, or mixed target forms | Load on ordinary and validating routes | Same closed target domain at runtime, literal unchanged and file compared as a normalized exact namespace-relative path without escape. Bad values fail at their original fields | Use the bound format and original load failure boundary. File-only policies retain their behavior |
| `match-named-decisions` | Authored package and SDK keys and independent literal and file inputs | Evaluate through both command routes using the shared named verdict | Exact owner/name/file/literal precedence, correct governing reason and pointer, and an unevaluable result for an unavailable decision | A reached restrictive literal cannot silently pass when absent. Earlier decided denial needs no later input |
| `separate-verdict-from-priority` | Named input with known independent literal denial and an unavailable earlier file decision | Assert denied, allowed and denied with a pinned reason independently | Bare denied passes, allowed mismatches with actual denied, and the reason pin is unevaluable with the observed independent literal evidence and unknown priority explicitly distinguished | Complete public or private file inputs confirm the independently expected alternative principal reasons |
| `reject-nonowned-named-source` | Named target and a source without a scope-aware owner | Assert a denied named use | Example rejects as unevaluable with undetermined/ownership_unknown and no synthetic named permission | Owned source with matched deny remains assertable. No adapter or provenance work issues from the example |
| `retain-real-named-use` | Prepared Dart/SDK cases using current compiler-proved named facts, with compatible hypothetical examples | Evaluate actual uses via normal check | Existing facts, actual verdicts, unknowns and their attribution retain their meanings and normal report channels | Original Assessment callers still consume proven key and independently resolved facets. Examples make no compiler or resolution claim |
| `preserve-named-owner-direction` | Closed qualified form implemented and existing normal consumers present | Inspect actual value, import and call origins and their supported routes | The same permission owner and key grammar serve their intended consumers. Example-only values gain no acquisition or provenance authority | Honor Out of Scope and re-enter architecture at the approved stops |
| `publish-named-authorities` | Both validating routes support qualified examples | Update the affected product, architecture and machine semantics | Each authority accurately reflects the input facets, exact precedence, partial denial comparison and hypothetical proof limit | Preserve the shipped shape authority and example-to-Inspection dependency direction |
| `guide-qualified-operators` | Candidate accepts package and SDK examples | Follow current-source qualified examples and the mode described in the guide | The documented inputs and format agree with actual results, including relevant facet and reason limitations | Release guidance refers to the current-source CLI and existing upgrade prerequisite |

Depends On:
- Unit 2 — produces: both enabled validating routes, shared example admission and failure reporting for file targets; consumed as: the complete route into which qualified targets and their assertions are admitted.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `format-grammar-evidence` | `select-explicit-text` | `TEST` | Captured CLI invocation/help owner in `test/cli_test.dart` | Validate and check currently reject explicit text and provide JSON usage for it | Valid forms reach operation, help is accurate, invalid forms return JSON/64 before policy access | Invoke real grammar and observe the operation boundary. A help substring alone is not admission | Renderer accepts format after touching the policy. Observe a bad option with a policy-access tripwire and require no acquisition | `EXTEND_COVERAGE` | `test/cli_test.dart` | `format-admission` |
| `text-renderer-evidence` | `render-completed-text` | `TEST` | Captured CLI with authored valid and invalid inputs and check outcome controls | CLI only writes operational JSON today | Captured text preserves the chosen result status, attribution, summary and applicable diagnostics, with the same exit as the complete default result | Include distinct envelope and check warnings, violations, unknowns and tool errors through representative reachable outcomes. Compare each expected diagnostic independently. A header or map snapshot alone is inadequate | Text keeps envelope diagnostics but drops check payload warnings or a known denial alongside incomplete results. A case with distinct populated channels must expose the missing item while status remains correct | `EXTEND_COVERAGE` | `test/cli_test.dart` | `text-rendering` |
| `text-process-evidence` | `publish-text-process` | `RUNTIME` | Existing compiled CLI process boundary with available and invalid policies | Actual validate/check processes have no text success mode | Complete text and JSON streams and expected process exits on both commands | Capture actual stdout/stderr and EOF and compare allowed status. Captured CLI status is not OS exit | Writer's captured exit is right but actual entrypoint emits JSON or exits incorrectly. OS streams and code reveal it | `NONE` | None | None |
| `summary-evidence` | `publish-transport-authorities` | `MANUAL_INSPECTION` | Contract index and installed delivery summary against CLI transport evidence | Both summaries currently describe ordinary JSON2 with no explicit validate/check text | Each summary describes the explicit exception and existing JSON default, with installed evidence kept distinct | Compare actual consumer wording and linked authority against the command and stream observations. A file edit or link alone is not proof | Delivery summary still tells script consumers all validate/check invocations are always JSON. Read its framing claim against the admitted text case | `NONE` | None | None |
| `authority-evidence` | `publish-transport-authorities`, `publish-file-authorities`, `publish-named-authorities` | `MANUAL_INSPECTION` | Requirements, architecture and machine authorities against accepted scope and actual stage outputs | Requirements currently disallow operational human output and example admission does not exist | Exact authority scope matches the exposed route, including additive syntax, processing order, status, output and named uncertainty at the applicable stage | Review each authority at its owning role with actual outcomes from this Matrix. Do not infer behavior from documentation | Decision text describes both commands but an architecture clause still lets check open an adapter first. Compare call order evidence with both authoritative clauses | `NONE` | None | None |
| `receipt-evidence` | `refresh-contract-receipt` | `STRUCTURED_DATA_CHECK` | From repository root, `dart --suppress-analytics run contracts/run_tests.dart --manifest-only` plus fixed-base version/revision comparison | Changing the currently covered files without renewing the receipt produces a hash mismatch | The receipt consumer confirms full byte coverage and separate comparison confirms required revision advances and stable wire/policy versions | Use the real bundle inventory and exact bytes. A test count or subset of hashes is inadequate | All hashes are refreshed but public version is changed or a file is omitted. Full coverage and base metadata comparison reject the candidate | `NONE` | None | None |
| `parsed-file-shape-evidence` | `admit-local-example-data` | `TEST` | Existing parsed-policy contract suite in `test/contracts/public_contract_test.dart` | The closed v2 parsed-data schema rejects `examples` even when the file form is valid | Independent accepted and rejected rows match required structure and both disabled controls pass | Exercise actual schema definition with isolated invalid changes and repaired controls. Runtime loading does not prove this consumer | Schema simply opens arbitrary keys. Include unknown keys and a wrong expectation/reason pairing whose positive repair must be accepted | `EXTEND_COVERAGE` | `test/contracts/public_contract_test.dart` | `local-parsed-shape` |
| `runtime-shape-evidence` | `admit-local-example-yaml` | `TEST` | Plan load example-admission suite at real YAML boundary | Runtime root parser rejects `examples` before legal file input can be compared | Valid/omitted/empty shapes load, original errors are correct on ordinary and enabled routes, and exact-path cases follow existing semantics | Check independent original field errors, valid counterparts, normalized separators/NFC, directory spellings and over-root escape. Schema pass does not prove runtime | Disabled caller bypasses exact file checks or error moves to root. A malformed disabled-route policy must fail on the exact child field | `ADD` | Plan-owned example admission test family | `local-runtime-shape` |
| `local-decision-evidence` | `match-file-decisions` | `TEST` | Real Plan example admission and existing lexical query controls | The current load rejects examples instead of checking the two absent Billing paths | Authored passing and failing pairs reflect same-owner, direct grant, layers and exact public logic and known governing pointers | No source files at those paths. Derive expected results independently, and vary one principal rule at a time. Query output alone is not assertion proof | A validator tests only denied and accepts wrong reason. Keep the verdict denied while changing its reason, and require the exact reason mismatch on the same row | `ADD` | Plan-owned example admission test family | `local-file-verdicts` |
| `unowned-evidence` | `reject-nonowned-paths` | `TEST` | Real Plan example load with independently varied endpoint classifications | No current assertion route distinguishes a bad path from an expected denial | Each bad endpoint yields unevaluable ownership_unknown and the owned denial control passes | Exercise source and target independently for each non-owner status. Merely observing nonzero exit is insufficient | Example stops on unrelated invalid policy or coerces unowned to deny. Valid base and owned positive/negative controls isolate the owner and evidence | `ADD` | Plan-owned example admission test family | `local-ownership-errors` |
| `example-cli-evidence` | `publish-all-example-errors` | `TEST` | Captured real validate/check with selected policy and mixed outcomes | Both commands currently report a root schema error for a valid examples list | Both presentations report all independent failures with correct codes, pointers, actual/expected results and preserved result schema/exit | Author expected values from separate input, not from Plan or another renderer. Check exact diagnostic count/channels and accepted byte hash | Reporter returns just the first failure in correct format or confuses governing pointer with example row. Require a later distinct location, separate pointer context and exact count on both routes | `EXTEND_COVERAGE` | `test/cli_test.dart` | `example-reporting` |
| `disabled-route-evidence` | `retain-policy-query-results` | `TEST` | Existing captured CLI query and export boundary | The new well-formed failing assertion cannot currently be queried because the root key is rejected | Owner, node, subsystem, allows and export perform their normal route on well-formed failed assertions and reject malformed shape | Compare authored original query and export properties. A successful owner alone does not close another shared dispatch branch | Unconditional load enforces assertions on export only. Explicit export with a well-formed failing row must still emit its graph, while malformed shape refuses | `EXTEND_COVERAGE` | `test/cli_test.dart` | `assertion-route-isolation` |
| `acquisition-evidence` | `refuse-early-acquisition` | `TEST` | Common Inspection with a declared project and existing adapter/filesystem observation, including Plan contract-probe seam | Current invalid key proves only generic shape refusal. A valid list does not reach the proposed acquisition gate | Otherwise valid failing row yields expected diagnostic and zero reference, corpus and adapter attempts. A modified valid example reaches the ordinary route | Observe each operation directly and keep accepted policy observation allowed. Empty reported final coverage is not refusal evidence | Adapter or corpus ran and its results were discarded. Independent sentinel records attempts even when result arrays are empty | `EXTEND_COVERAGE` | `test/inspection/adapter_boundary_test.dart` | `example-acquisition-refusal` |
| `work-lifetime-evidence` | `bound-example-pass` | `TEMPORARY_REPRODUCER` | Direct temporary observation on actual Plan admission, publication, query, replay and failure boundaries | Current closed root cannot exercise example work. It establishes the original load/probe/replay baseline | Count one comparison per enabled admitted row, zero when disabled, no displaced I/O or replay work, and no retained raw rows on returned paths | Observe work/retention during or at the boundary, including synchronous operation and ownership of retained state. Compare enabled and disabled controls and existing reads. Do not infer from final diagnostics or add a test-only production hook | Extra loop makes identical report or parse state survives through returned Plan. Direct comparison observation and a retained-state check detect them even with exact output | `NONE` | None | None |
| `load-cancellation-evidence` | `preserve-load-cancellation` | `TEST` | Existing controlled Dart load waits in `test/plan_test.dart` and bound check result when needed | Existing cancellation tests cover byte waits without admitted examples | Early delivered cancellation retains correct hash when accepted, has no partial example outcome and starts no later acquisition | Control type, byte-read and reference wait delivery with existing fault behavior and observe issued work plus result. Do not infer asynchronous refusal from a canceled flag alone | Lost cancellation after bytes are accepted returns invalid example result or wrong hash. Release actual waited bytes and cancellation in both meaningful orders and assert the existing precedence | `EXTEND_COVERAGE` | `test/plan_test.dart` | `example-load-cancellation` |
| `prepared-check-evidence` | `continue-prepared-inspection` | `TEST` | Real prepared Dart Inspection owner in `test/dart_inspection_test.dart` | Existing checks inspect source but reject the new key, giving no continuation through a passing assertion | Matched empty/omitted and passing controls preserve expected clean and violating real results, coverage, attribution and facts | Use authored source and independently known actual violation. Policy hash can differ by exact bytes. A no-project check proves no continuation | Check returns clean for examples and skips actual analysis. Known edge and violation, plus acquired coverage, fail the control | `EXTEND_COVERAGE` | `test/dart_inspection_test.dart` | `check-continuation` |
| `example-process-evidence` | `publish-compiled-examples` | `RUNTIME` | Owning `dart run test/cli_process_smoke.dart <executable>` route from repository root with a compiled candidate | Executable rejects any examples list and has no text mode | Actual validate/check processes expose required success and failure evidence and OS 0/2 in JSON2 and text under cleared runtime PATH | Check executable stdout framing, stderr, actual exit and independently authored row diagnostics. Captured method return cannot substitute | Captured CLI passes but entrypoint changes code or writes extra output. Process stdout/stderr/exit detects the divergence | `EXTEND_COVERAGE` | `test/cli_process_smoke.dart` | `compiled-example-transport` |
| `negative-evidence-audit` | `record-owner-proof-limits` | `MANUAL_INSPECTION` | Acceptance owner and direct observations from negative Plan, check and transport cases | Acceptance currently has no examples route and current test cases may hit only unknown root | Maintained acceptance identifies valid independent observations and exact owner for each negative, separately from compiled or real source evidence | Inspect authored fixture expectations and observe intended negative guard and repaired control. A prose test or generic exit is not proof | Example is rejected by a missing base field in both invalid and repaired inputs. Original pointer and admitted repaired control expose unrelated failure | `NONE` | None | None |
| `operator-guide-evidence` | `guide-local-operators`, `guide-qualified-operators` | `RUNTIME` | Current-source CLI using the documented configuration and explicit invocation, with fixed-base comparison of release guidance | Current-source user guidance has no runnable examples and reference commands lack text | Documented local pair passes and exposes each independently induced regression. Named forms and facet limits match authored controls. Guide and Unreleased prerequisites are exact | Use the command and policy claims as the workflow input. Compare amended guide and release facts to measured output without parsing prose as policy proof | Documentation matches status prose but a stale field/example or older executable assumption fails. Candidate execution and version boundary review reveal both | `NONE` | None | None |
| `parsed-named-shape-evidence` | `admit-named-example-data` | `TEST` | Existing parsed-policy suite and direct schema reference inspection at the affected consumers | No named example form is parsed, and equivalent named-key patterns currently occur at multiple current use consumers | Both exact namespaces and valid facets pass, mixed or malformed forms fail and all equivalent consumers reference one current definition with unchanged accepted language | Exercise independently authored values through each existing same-grammar context and new form. Inspect references to rule out copied literals. No product truth from fixture parity | A correct new named row works but an old reachability selector drifts or a separate regex is added. Test old controls and trace all equivalent references | `EXTEND_COVERAGE` | `test/contracts/public_contract_test.dart` | `named-parsed-shape` |
| `runtime-named-shape-evidence` | `admit-named-example-yaml` | `TEST` | Same real Plan YAML admission for ordinary and enabled routes | Named example targets are unavailable and there is no example-facet normalization | Both exact qualified namespaces and closed form supported. Illegal key, facet, escape or mixed targets fail at original fields | Include original literal byte values after YAML decoding, safe lexical normalization and invalid root/escape controls. Use an independent shape expectation | Parser guesses a key from the literal or strips a forbidden path prefix. Explicit malformed forms and unchanged source attribution fail the case | `ADD` | Plan-owned example admission test family | `named-runtime-shape` |
| `named-decision-evidence` | `match-named-decisions` | `TEST` | Authored named Plan examples with captured normal command controls | The shared named call can return allowed when no literal is supplied, and no example route selects a stricter reached rule | Both commands exercise example-mode named decisions, exact reason and controlling pointer. Named inputs satisfy early denial and independently distinguish target and literal precedence | Use independent expected owner/name/target/literal cases, both namespaces, supplied and missing reached facets, same key with differing values and unmodified normal caller controls | All key-only cases pass while literal rules are bypassed. Under a reached restrictive literal rule, omitted input must fail as unevaluable and supplied denied input must show its exact rule | `ADD` | Plan-owned example admission test family | `named-policy-verdicts` |
| `priority-reason-evidence` | `separate-verdict-from-priority` | `TEST` | Real Plan admission with authored independent literal denial and incomplete earlier target facet | The named predicate supplies a denial with fileUnknown but example matching is absent | Three expectations produce independently expected pass, mismatch and unevaluable, with completion controls proving the two possible principal reasons | Compare available literal evidence and unavailable principal reason separately. Equal binary status without reason attribution is inadequate | An evaluator treats the literal reason as principal whenever derived or rejects every partial denial. Bare denied success and reason-pinned failure kill opposite false positives | `ADD` | Plan-owned example admission test family | `named-priority-reasons` |
| `unowned-named-evidence` | `reject-nonowned-named-source` | `TEST` | Real named example admission and original source-ownership boundary | No current named example protects a bad source from an apparent denial | Each non-owned source rejects with ownership_unknown. A valid source reaches normal named permission | Separate fixture scope/exclude/unowned cases from any other input fault. Observe the named owned-source pass and expected boundary failure | Key rule denial wrongly matches before classifying source. Use the same denied key with owned and unowned sources and require distinct outcomes | `ADD` | Plan-owned example admission test family | `named-source-ownership` |
| `named-compatibility-evidence` | `retain-real-named-use` | `RUNTIME` | Real prepared SDK/package cases at the current `test/dart_inspection_test.dart` and `test/dart_package_adversarial_test.dart` owners, plus temporary paired candidate runs | The actual named route is the existing reference. Example acceptance is absent on these policies | Existing actual facts, denial and uncertainty retain original attribution with baseline and passing example controls | Observe original compiler-proved operands under prepared cases. Retain existing real suites as ongoing proof and keep the paired candidate observation temporary | A case replaces compiler facts with hypothetical keys and observes a correct denied count. Establish actual directive, resolved target and distinct report location on the real route | `NONE` | None | None |
| `direction-evidence` | `preserve-named-owner-direction` | `SOURCE_QUERY` | Production symbol/reference and import trace, plus affected dependency direction in `test/module_structure_test.dart` | Current named permission and check are separate owners with no example caller | Actual enabled load consumes shared decisions only, with bound format and no resolver or new dependency direction. The published boundary matches source stop conditions | Inspect declaration, references and actual call/imports and dynamic command consumer. This proves direction and scope, not runtime verdicts | New helper guesses a named key and uses its own matcher while same outputs pass fixtures. Trace actual production callers and dependency graph to detect competing policy and unauthorized acquisition | `NONE` | None | None |

## Permanent Artifact Admissions

### `format-admission`: Explicit operational format grammar

Covers: `select-explicit-text`
Impact: `EXTEND_COVERAGE`
Failure family: Format selection can admit a wrong command or phase
Failure mode or stable invariant: Only the two admitted commands accept text and invalid usage never touches the policy
Verification owner: Captured CLI grammar and help
Current verification gap: The suite has no admitted CLI text selection
Failing witness: Valid validate/check text invocations return usage/64 today
Durable and refactor-stable value: Distinguishes grammar admission from status rendering with no runtime setup
Artifact target: `test/cli_test.dart`

### `text-rendering`: Explicit presentation preserves the outcome

Covers: `render-completed-text`
Impact: `EXTEND_COVERAGE`
Failure family: The presentation loses an operational diagnostic, attribution or exit coupling
Failure mode or stable invariant: Both views publish the same completed status and diagnostic evidence through their defined streams
Verification owner: Captured CLI operational outcomes
Current verification gap: Existing JSON assertions cannot catch dropped text diagnostics
Failing witness: Admitted text presentation of an invalid or incomplete result is absent
Durable and refactor-stable value: Stream-level protection for the presentation boundary independent of method shape
Artifact target: `test/cli_test.dart`

### `local-parsed-shape`: File examples in parsed policy shape

Covers: `admit-local-example-data`
Impact: `EXTEND_COVERAGE`
Failure family: Parsed schema excludes valid local examples or permits invalid shape
Failure mode or stable invariant: The closed optional file form respects the established policy shape
Verification owner: Parsed-policy contract suite
Current verification gap: Existing schema admissions have no local example shape
Failing witness: A valid future-file example is rejected as an unknown root key
Durable and refactor-stable value: Protects external schema consumers independently of YAML runtime
Artifact target: `test/contracts/public_contract_test.dart`

### `local-runtime-shape`: File example runtime admission

Covers: `admit-local-example-yaml`
Impact: `ADD`
Failure family: Runtime shape/lexical check admits a malformed local example or loses its original pointer
Failure mode or stable invariant: Every load uses the closed local form and shared exact-file rules
Verification owner: Plan example admission
Current verification gap: No YAML example shape suite exists
Failing witness: A well-formed local row is refused at the root vocabulary
Durable and refactor-stable value: Protects actual YAML behavior and exact operational diagnostics at the owning boundary
Artifact target: Plan-owned example admission test family

### `local-file-verdicts`: Future-file decisions and exact reason

Covers: `match-file-decisions`
Impact: `ADD`
Failure family: Wrong local permission or reason satisfies the assertion
Failure mode or stable invariant: Match the actual shared decisions with absent files and distinct reason-only regressions
Verification owner: Plan example admission
Current verification gap: Existing permission tests do not exercise equality against authored expected decisions
Failing witness: The current Plan load rejects the Billing paired examples
Durable and refactor-stable value: Detects regressions in shared decision projection without creating source fixtures or compiler setup
Artifact target: Plan-owned example admission test family

### `local-ownership-errors`: No-owner local paths

Covers: `reject-nonowned-paths`
Impact: `ADD`
Failure family: Unknown ownership is accepted as a denial
Failure mode or stable invariant: Both independently missing owners fail despite a denied expectation
Verification owner: Plan example admission
Current verification gap: Path queries expose undetermined but no example assertion checks it
Failing witness: Current load reports a root schema error instead of a row ownership error
Durable and refactor-stable value: Directly protects user typos from false green with isolated lexical inputs
Artifact target: Plan-owned example admission test family

### `example-reporting`: Complete captured example error report

Covers: `publish-all-example-errors`
Impact: `EXTEND_COVERAGE`
Failure family: Diagnostic evidence is lost or misattributed after admission
Failure mode or stable invariant: All failed rows survive normal validating CLI routes and both presentations
Verification owner: Captured CLI command composition
Current verification gap: Existing captured cases cannot compare example diagnostics, aggregation or text parity
Failing witness: Example policies return one unrelated root-schema failure today
Durable and refactor-stable value: End-to-end route and row attribution proof beyond the owning Plan result
Artifact target: `test/cli_test.dart`

### `assertion-route-isolation`: Other read commands admit shape without asserting

Covers: `retain-policy-query-results`
Impact: `EXTEND_COVERAGE`
Failure family: Shared load broadens example execution to unrelated commands
Failure mode or stable invariant: Well-formed failed assertions affect only validate and check
Verification owner: Captured CLI query and export dispatch
Current verification gap: Existing queries cannot load the optional examples list
Failing witness: Owner and export reject a well-formed failing example as an unknown root key
Durable and refactor-stable value: Protects troubleshooting queries and independent export transport across internal load changes
Artifact target: `test/cli_test.dart`

### `example-acquisition-refusal`: Failed examples prevent outward work

Covers: `refuse-early-acquisition`
Impact: `EXTEND_COVERAGE`
Failure family: A candidate admitted for assertions starts reference, corpus or adapter work before a failed result
Failure mode or stable invariant: Failed example admission refuses those operations with a valid base and declared project
Verification owner: Common check acquisition and Plan load fault seams
Current verification gap: Generic invalid-policy refusal does not establish refusal for well-formed failing examples
Failing witness: The current invalid-shape route cannot return the intended example mismatch or its phase attribution
Durable and refactor-stable value: Observes prohibited operations directly with cheap bound fault evidence
Artifact target: `test/inspection/adapter_boundary_test.dart`

### `example-load-cancellation`: Cancel the validating load at existing waits

Covers: `preserve-load-cancellation`
Impact: `EXTEND_COVERAGE`
Failure family: New synchronous comparison moves the externally delivered cancellation result
Failure mode or stable invariant: Accepted hashes and later operation refusal follow the existing wait and publication boundary
Verification owner: Existing load cancellation suite
Current verification gap: Current cases do not traverse enabled example loads
Failing witness: The candidate route cannot exercise cancellation and otherwise admit the examples configuration on the current implementation
Durable and refactor-stable value: Retains existing temporal proof during future changes to the validating load path
Artifact target: `test/plan_test.dart`

### `check-continuation`: Passing examples preserve actual inspection

Covers: `continue-prepared-inspection`
Impact: `EXTEND_COVERAGE`
Failure family: Passing examples suppress or replace actual source facts
Failure mode or stable invariant: Real clean and violating outcomes survive the admitted examples path
Verification owner: Existing prepared Dart end-to-end checks
Current verification gap: No real check with the optional examples field reaches normal compiler analysis
Failing witness: A known prepared project turns into invalid policy solely from a well-formed examples list today
Durable and refactor-stable value: Detects false clean early termination that a runtime-free CLI test cannot observe
Artifact target: `test/dart_inspection_test.dart`

### `compiled-example-transport`: Actual executable framing and exit

Covers: `publish-compiled-examples`
Impact: `EXTEND_COVERAGE`
Failure family: Actual operating-system CLI flow diverges from captured result for example policies
Failure mode or stable invariant: Both report modes preserve result evidence, output framing and actual exit on the executable path
Verification owner: Existing CLI process smoke suite
Current verification gap: No standalone compiled examples route with text or new diagnostic evidence
Failing witness: The executable reports unrelated root-schema error for a valid pair
Durable and refactor-stable value: Independent real transport contract with runtime discovery disabled and little fixture setup
Artifact target: `test/cli_process_smoke.dart`

### `named-parsed-shape`: Qualified shape and existing schema consumers

Covers: `admit-named-example-data`
Impact: `EXTEND_COVERAGE`
Failure family: Named example data changes the admitted language or adds a fragile copied selector grammar
Failure mode or stable invariant: Existing equivalent consumers and new example targets share the same parsed key definition and exact domain
Verification owner: Parsed-policy contract suite
Current verification gap: No named example shape uses the existing key vocabulary
Failing witness: Valid parsed package and SDK examples have no admitted target form
Durable and refactor-stable value: Keeps lasting shape evidence where the authoring schema is consumed, with independently authored qualified keys
Artifact target: `test/contracts/public_contract_test.dart`

### `named-runtime-shape`: Qualified runtime shape and literal boundaries

Covers: `admit-named-example-yaml`
Impact: `ADD`
Failure family: Invalid named target or facet bypasses runtime admission
Failure mode or stable invariant: Closed exclusivity and original field errors under the existing bound format and path rules
Verification owner: Plan example admission
Current verification gap: Existing key and entrypoint rules are not tested as example inputs
Failing witness: Runtime does not admit any closed named example form today
Durable and refactor-stable value: Covers the new configuration boundary rather than recertifying the existing key oracle
Artifact target: Plan-owned example admission test family

### `named-policy-verdicts`: Named permission precedence under hypothetical inputs

Covers: `match-named-decisions`
Impact: `ADD`
Failure family: Example mode bypasses owner/name/target/literal precedence
Failure mode or stable invariant: Each reached input uses the existing shared precedence and a needed missing literal cannot falsely allow
Verification owner: Plan example admission
Current verification gap: Existing ordinary named callers can deliberately omit the literal and no validating example tests that consequence
Failing witness: A reached closed literal role currently returns unrestricted permission when no literal is supplied
Durable and refactor-stable value: Cheap exact-input coverage for reason and precedence without prepared-package overhead
Artifact target: Plan-owned example admission test family

### `named-priority-reasons`: Binary denial and priority reason

Covers: `separate-verdict-from-priority`
Impact: `ADD`
Failure family: Proved denial or unknowable priority reason is incorrectly matched
Failure mode or stable invariant: Both decision-only and reason-pin comparisons retain independent evidence
Verification owner: Plan example admission
Current verification gap: Existing actual named uncertainty tests do not compare a reason-pinned hypothetical assertion
Failing witness: Existing named result can carry denied and fileUnknown together but no row distinguishes their consequences
Durable and refactor-stable value: Detects opposite false-green and false-red regressions with a single independently authored input family
Artifact target: Plan-owned example admission test family

### `named-source-ownership`: Named use needs a source owner

Covers: `reject-nonowned-named-source`
Impact: `ADD`
Failure family: An unknown source is accepted because its target appears denied
Failure mode or stable invariant: Resolve scope-aware source ownership before granting any named result to an example
Verification owner: Plan example admission
Current verification gap: Local path proofs do not reach the separate named source route
Failing witness: Current shape rejection preempts the intended named ownership error
Durable and refactor-stable value: Protects the same user-visible typo guarantee on the distinct qualified target branch
Artifact target: Plan-owned example admission test family

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Focused changed-owner checks | Plan load, Inspection, CLI and affected contract suites | Run their focused owning tests from the root under verification-rules. Prepare the pinned Dart dependencies and any selected fixtures beforehand with `dart --suppress-analytics pub get --enforce-lockfile` and the current CI fixture guidance | Focused evidence covers the specified owners with no applicable omitted or failed case |
| Dart analysis | Production, shared contract and test code | From root, `dart --suppress-analytics analyze` | Exit 0 on final Dart files |
| DCM rules | Repository Dart owners | From root, `dcm analyze . --no-analytics` | Completed analysis with no unresolved violations |
| DCM metrics | Repository-wide final scan | From root, `dart --suppress-analytics run tool/dcm_metrics/check_metrics.dart` | Exit 0 with `complete: true` and no unresolved metrics violations |
| Full source and aggregate contracts | All Dart source owners and normative bundle | From root, `dart --suppress-analytics test` and `dart --suppress-analytics run contracts/run_tests.dart` with the prepared environment required by verification-rules | Both complete successfully on the selected final checkout with actual failed, blocked and skipped coverage recorded explicitly |
| Canonical route and authority closure | Actual CLI/Plan/Inspection linkage, direct consumers, documentation and current source owners | Fixed-base review of authoritative declarations and real call/import/scheme references. Compare changed guidance and links to their owners. Reconcile residual cross-unit work and receipt freshness without repeating unit measurements | One effective policy and status owner, no unresolved source mirror or wrong route, all impacts covered and no examples work displaced across units |
| Finding disposition | Repository standards and product acceptance against fixed base | Apply verification-rules to every finding and compare standards and acceptance independently | Required findings resolved and no unresolved condition counted as passing |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active contract and its source design | `python3 .agents/scripts/verify_artifacts.py --root .` from repository root plus planning lifecycle after acceptance and integration | Placement and references are valid. Work is closed and artifacts moved only once their owning lifecycle completes |
