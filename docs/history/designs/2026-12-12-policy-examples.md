---
schema: architecture-design/v5
date: 2026-12-12
commit: b6917fdfdaa593b8ee475d6f4b0d76f9c545dda4
branch: feat/forbidden-reachability
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Policy examples

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Feature request and confirmation of the selected solution. [Easement policy examples](https://github.com/mokevnin/easement/blob/main/docs/configuration.md#policy-examples) and [OPA Policy Testing](https://www.openpolicyagent.org/docs/policy-testing) are cited as precedents. Archway behavior comes from the request and confirmed decisions. |
| S-002 | repository | `AGENTS.md` | Repository authorities and verification rules |
| S-003 | repository | `docs/spec/requirements.md` | Existing product and transport requirements |
| S-004 | repository | `docs/spec/architecture.md` | Module ownership and supported entry points |
| S-005 | repository | `docs/spec/acceptance.md` | Independent verification routes |
| S-006 | repository | `contracts/json/decision.md` | Machine transport, admission, decisions and diagnostic semantics |
| S-007 | repository | `contracts/json/policy.schema.json` | Shared parsed-data shape and path vocabulary |
| S-008 | repository | `contracts/json/public-result.schema.json` | Existing JSON2 diagnostics and statuses |
| S-009 | repository | `lib/src/plan/plan.dart` | Ownership, path permission and named dependency precedence |
| S-010 | repository | `lib/src/plan/policy_loader.dart` | Accepted bytes, cancellation, contract probes and diagnostic publication |
| S-011 | repository | `lib/src/plan/policy_admission.dart` | Synchronous policy admission boundary |
| S-012 | repository | `lib/src/plan/policy_schema.dart` | Runtime closed policy shape |
| S-013 | repository | `lib/src/plan/repository_path.dart` | Lexical exact-file normalization |
| S-014 | repository | `lib/src/plan/project_format.dart` | Bound dependency vocabulary |
| S-015 | repository | `lib/src/plan/dependency_rule_admission.dart` | Existing literal and entry-file input grammar |
| S-016 | repository | `lib/src/inspection/inspection.dart` | Check load, policy observation, acquisition and result boundary |
| S-017 | repository | `lib/src/inspection/assessment.dart` | Production consumers of named verdicts and uncertainty |
| S-018 | repository | `lib/src/cli/cli.dart` | Command dispatch and policy-only publication |
| S-019 | repository | `lib/src/cli/invocation.dart` | Option admission and help text |
| S-020 | repository | `lib/src/cli/cli_output.dart` | Common result, exit mapping and stream ownership |
| S-021 | repository | `contracts/compatibility/package-provenance.md` | Named identity, literal, and namespace file meanings |
| S-022 | repository | `README.md` | Current-source user guidance and release distinction |
| S-023 | repository | `CHANGELOG.md` | Unreleased feature and upgrade notices |
| S-024 | repository | `contracts/README.md` | Contract entry point and receipt procedure |
| S-025 | repository | `contracts/compatibility/delivery.md` | Installed-command transport summary |
| S-026 | repository | `contracts/manifest.json` | Version fields and bundle receipt |
| S-027 | repository | `test/cli_process_smoke.dart` | Existing real process transport and exit observation |
| S-028 | repository | `lib/src/inspection/dart_project_format.dart` | Shipped package and SDK namespaces |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | none |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 3-19` | Product requirements, architecture, acceptance, and exact contracts have named repository owners. |
| E-002 | S-002 | `lines 21-29` | Behavior changes use test-driven development and fixed-base review. Fixture validation does not establish process or platform acceptance. |
| E-003 | S-003 | `lines 5-7` | Policies support future owned paths and query declared decisions before code exists. |
| E-004 | S-003 | `lines 234-246` | Validate and check have different acquisition roles. The current reference restricts operational text to Mermaid export. |
| E-005 | S-004 | `lines 336-343` | Plan owns validation and permission. Inspection owns evidence acquisition. CLI owns transport and selects the concrete binding. |
| E-006 | S-004 | `lines 738-747` | Plan load, common Inspection and captured CLI are distinct supported verification seams. CLI is the sole supported external interface. |
| E-007 | S-005 | `lines 323-335` | Pure Plan cases, real inspection, captured streams and actual executable acceptance have separate proof limits. |
| E-008 | S-006 | `lines 5-14` | Default operational JSON output is a single UTF-8 object with LF, with fixed versioned keys and a separate export transport. |
| E-009 | S-006 | `lines 25-38` | Invalid policy is exit 2 and prevents adapters. Accepted-byte hashing and cancellation use the existing load boundary. |
| E-010 | S-006 | `lines 765-769` | Diagnostics have open codes and an RFC6901 rule pointer into the parsed policy. |
| E-011 | S-006 | `lines 1001-1017` | The CLI contract enumerates validate and check options, existing usage errors and separate Mermaid export formatting. |
| E-012 | S-007 | `lines 1269-1277` | Parsed policy has closed root shape and a fixed required-key set. |
| E-013 | S-007 | `lines 1300-1303` | A shared path definition owns coarse path syntax in the parsed-data schema. |
| E-014 | S-008 | `lines 142-195` | The public diagnostic definition admits uppercase codes, a message and nullable rule pointer, range, project and path. |
| E-015 | S-008 | `lines 1854-1884` | Validate already admits a successful payload and an invalid-policy/2 case with null payload. |
| E-016 | S-009 | `lines 135-174` | The named predicate evaluates exclusive owner and name rules, then entry file, then literal. A missing file can leave file uncertainty alongside an independent literal denial. An omitted literal currently skips its role. |
| E-017 | S-009 | `lines 386-422` | File queries delegate through pathPermission, which normalizes and classifies both paths once and returns ownership with the decision. Direct grant precedes layers. |
| E-018 | S-009 | `lines 469-484` | Missing ownership is undetermined. A direct cross-module grant is gated by exact target public membership. |
| E-019 | S-010 | `lines 35-87` | The loader hashes accepted bytes, admits the policy, probes local references, and already returns all diagnostics from an admission error with no Plan. |
| E-020 | S-011 | `lines 16-90` | One synchronous admission builds the Plan from the parsed policy before returning local contract references. |
| E-021 | S-012 | `lines 14-79` | Runtime policy shape is closed and produces its original field pointer on an invalid key or value. |
| E-022 | S-013 | `lines 23-73` | The portable lexical normalizer rejects exact-file directory spellings and root escape without native I/O. |
| E-023 | S-014 | `lines 115-128` | ProjectFormat validates existing exact qualified use keys. |
| E-024 | S-015 | `lines 99-129` | Entrypoint literals admit nonempty strings. File literals also undergo existing exact-file validation. |
| E-025 | S-016 | `lines 51-105` | Check maps load diagnostics, observes policy identity and gates corpus enumeration and adapter opening on an admitted Plan. |
| E-026 | S-016 | `lines 356-393` | The report preserves load status without a Plan and emits separate diagnostic channels, coverage and facts. |
| E-027 | S-017 | `lines 1525-1572` | Production passes independently established named key, literal and optional file to Plan, preserving target uncertainty beside negative findings. |
| E-028 | S-018 | `lines 51-72` | CLI dispatches check through Inspection and other read commands through a policy-only route. |
| E-029 | S-018 | `lines 111-180` | Policy commands consume one load, project invalid admission directly and otherwise run the selected query or export. |
| E-030 | S-019 | `lines 13-27` | The shared option grammar currently limits format to export. |
| E-031 | S-019 | `lines 234-243` | Validate, check and global help describe current grammar and transport. |
| E-032 | S-020 | `lines 90-149` | The common outcome owns one status-to-exit mapping and a closed JSON2 projection with selected policy and accepted hash. |
| E-033 | S-020 | `lines 166-187` | One CLI renderer writes one JSON result and handles the existing independent export route. |
| E-034 | S-021 | `lines 19-37` | Proven key, decoded literal and canonical namespace-relative file are independent production inputs. Physical aliases can affect the comparison file. |
| E-035 | S-022 | `lines 83-106` | User examples and current-source guidance distinguish preparation, CLI commands and the immutable preview. |
| E-036 | S-023 | `lines 3-20` | Unreleased entries document opt-in behavior and the executable upgrade prerequisite. |
| E-037 | S-024 | `lines 3-13` | The contract index currently summarizes JSON2 transport and policy dialect compatibility. |
| E-038 | S-024 | `lines 51-68` | The bundle receipt covers final contract bytes and keeps design and artifact revisions separate from public versions. |
| E-039 | S-025 | `lines 63-76` | The delivery summary describes installed JSON2 framing and the package-version boundary. |
| E-040 | S-026 | `lines 2-7` | The receipt records policy version and public schema version independently of design and artifact revisions. |
| E-041 | S-027 | `lines 53-89` | Existing compiled-process verification directly observes stdout, stderr, schema and OS exit with runtime discovery disabled. |
| E-042 | S-028 | `lines 8-27` | The shipped Dart format binds `package` and `dart` to the shared exact use-key grammar. |
| E-043 | S-006 | `lines 1090-1128` | Named entry rules admit independent literal and file roles. File comparison uses the selected canonical package, SDK, or embedder namespace and precedes literal comparison. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Let a policy author pin allowed and denied hypothetical dependencies in architecture.yaml and detect a policy regression before source files exist. Cover a public Billing API and a private Billing file as independent UI cases. | S-001, E-003 | Private model and comparison decomposition are open. |
| R-002 | user_decision | Use an optional v2 examples list with a source file, a local file or qualified package/SDK target, and an allowed or denied expectation. A denied example can pin an exact reason. A path without an owner is an example error. | S-001 | Authored cases and literals are project input. Internal identifiers are open. |
| R-003 | user_decision | Run every admitted example in validate and check on the existing Plan mechanism before source analysis. A proved denial with an unknown priority reason can satisfy a bare denied expectation, while an asserted reason requires a known priority reason. | S-001 | Internal caller plumbing is open within D-004. |
| R-004 | user_decision | Publish failures with the YAML location, expected and actual decisions and the cause. Use invalid_policy and exit 2, with default JSON2 and explicit text on validate and check. | S-001, E-008, E-009, E-010 | Exact message phrasing and text layout are open within D-005. |
| R-005 | exclusion | Examples do not acquire example files, adapters, compiler or resolver evidence. Actual import resolution, physical target proof, package metadata and additional commands are outside this change. | S-001, E-005, E-027, E-034 | A future proof route would need its own authorized scope. |
| R-006 | repository_rule | Keep product, semantic contract, architecture and acceptance authorities consistent. Distinguish finite, captured CLI, compiler and actual executable evidence. | E-001, E-002, E-006, E-007 | Local test decomposition is open. |
| R-007 | constraint | Preserve current machine versions, shapes, status precedence, unrelated query/export behavior and released compatibility. Require executable upgrade before opting into the newly admitted key. | S-001, E-008, E-009, E-012, E-015, E-035, E-036, E-037, E-039, E-040 | New example codes occupy the current JSON2 diagnostic vocabulary. |
| R-008 | repository_rule | Refresh the bundle receipt after final amended contract bytes and advance applicable design and artifact revisions while retaining policy and public versions. | E-038, E-040 | Receipt verification follows the existing bundle boundary. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | A single qualified dependency may be governed by more than one literal or canonical entry file. | R-002, E-016, E-027, E-034, E-043 | absorbed | D-003 | Authors supply the relevant independent inputs to test entrypoint behavior. Resolution remains outside the example. |
| P-002 | CI consumes the existing strict JSON2 envelope while authors need readable example failures. | R-004, R-007, E-008, E-010, E-014 | absorbed | D-005 | Expected and actual decisions and reasons are visible in the JSON diagnostic message. Existing structured code and pointer provide attribution without a protocol migration. |

## Decision Register

### D-001 — Policy shape and bounded recognition
- Concerns: `form`, `owner`, `in_scope`, `policy`, `recognition`, `compatibility`
- Lock: Plan owns one optional ordered `examples` list in version 2. Omission and an empty list disable example execution. Each closed row has `from`, `to`, `expect`, and optional `reason` only when `expect` is `denied`. The expectation is exactly `allowed` or `denied`. A reason is a nonempty string matched exactly to the existing reason vocabulary at evaluation. No second reason registry is introduced. Both `from` and local `to: {path}` are exact portable repository-relative file literals. The other closed target form has `dependency` and optional `specifier` and `target_file`, following D-003. The two forms are exclusive. Recognize only these fields at the existing closed policy admission boundary on every load route. Reject malformed shape and invalid literals with the existing invalid-policy diagnostic at the original invalid field, stopping at the ordinary first admission error. Keep the accepted policy versions and existing required fields. Older executables reject the opt-in key.
- Open: Private representation, validation factoring, and schema composition within the existing owners.
- Basis: R-001, R-002, R-007, E-012, E-013, E-020, E-021, E-022
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `policy`, `recognition`, `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The same policy language is loaded on every route and parser failure retains its existing precedence.

### D-002 — Local decisions and ownership
- Concerns: `owner`, `source_of_truth`, `policy`
- Lock: Plan evaluates local examples with the shared exact-file predicate behind `Plan.allowsPaths`, consuming the original ownership results and the decision together. Respect scope and exclusion before ownership, then same owner, direct permission, local layer and exact public precedence. A non-owned endpoint makes the example unevaluable as `undetermined/ownership_unknown`, including excluded, outside-scope and unowned paths. Matching decisions satisfy the expectation subject to any exact reason assertion. This route adds no existence check or real edge.
- Open: How the existing decision and endpoint ownership records are conveyed inside Plan.
- Basis: R-001, R-002, R-003, R-005, E-003, E-005, E-017, E-018, E-022
- Depends on: D-001
- Contract targets: `owner`, `source_of_truth`, `policy`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The existing path operation provides both the definitive lexical ownership state and the same governing rule used by the query.

### D-003 — Named decisions and missing inputs
- Concerns: `out_of_scope`, `source_of_truth`, `policy`, `dependency`
- Lock: Classify the normalized exact source once with Plan ownership. The named target uses the bound exact use-key vocabulary, including Dart package and SDK keys. An optional `specifier` is the exact nonempty decoded string used by literal rules. An optional `target_file` uses existing portable exact-file normalization with no escape from the corresponding namespace, whose meaning is E-034 and E-043. The user declares these as independent inputs to the permission decision. They confer no resolution, provenance or existence proof. Consume the shared named precedence for foreign ownership, key rules, file rules and literal rules. A decisive earlier denial needs no later input. In the example-only mode, an omitted required literal after an allowed target yields an undetermined decision. Earlier target uncertainty retains its precedence. Preserve the default behavior of existing named callers. An unknown decision makes the example unevaluable. A proved independent denial with an unknown earlier target satisfies a bare denied expectation and contradicts an allowed expectation. Any asserted denial reason is unevaluable on that path because the priority reason is unknown. Compare a supplied reason only against a determined principal reason. Plan uses format metadata and never imports Inspection to evaluate an example. Apply R-005.
- Open: Internal parameter and result representation for the example-only named behavior.
- Basis: R-002, R-003, R-005, E-005, E-016, E-022, E-023, E-024, E-027, E-034, E-042, E-043
- Depends on: D-001, D-002
- Contract targets: `scope`, `source_of_truth`, `policy`, `dependency`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A key, literal, and canonical file select different existing rules. For example, a literal denial proves a ban even when the missing file could select a different, earlier denial.

### D-004 — Load route, lifetime and failure boundary
- Concerns: `owner`, `order`, `state_data`, `temporal`
- Lock: Only validate and common Inspection.check opt into semantic example evaluation. Plan admission owns the one synchronous pass over every well-formed row from the accepted policy bytes, after successful base semantic admission and before local contract probes and Plan publication. A base admission failure retains its existing precedence. The loader keeps its existing async byte acceptance, hash, cancellation delivery and policy observation boundaries. The synchronous pass adds no yield or callback to external acquisition and requires no new cancellation or mutation guard. On the enabled path omission or an empty list adds no row work. Evaluate each row once against that admitted candidate Plan, with work bounded by the declared rows and their existing lexical and permission lookups. The rows and YAML parse state remain admission-local, with no new result state on Plan, cache, second read or deferred work. Only failures become diagnostics. Complete the loop even after an individual row fails. A failed pass returns the accumulated admission diagnostics and no published Plan. Common check retains the existing policy-byte observation and invalid-plan failure path, with no corpus traversal or adapter opening for that result. A pass reaches the normal check lifecycle. Other read command routes admit the shape and skip assertion comparison.
- Open: Placement of private functions and the additive route selection within the existing load/admission boundary.
- Basis: R-003, R-005, R-007, E-005, E-009, E-019, E-020, E-025, E-026, E-028, E-029
- Depends on: D-002, D-003
- Contract targets: `owner`, `order`, `state_data`, `temporal`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The candidate Plan and original rows coexist during admission. Evaluating after load would retain rows across local reference work and need a late-failure route in each consumer. Unconditional evaluation would repeat all rows in unrelated commands and remove their ability to inspect a failed assertion.

### D-005 — Command diagnostics and explicit text
- Concerns: `owner`, `compatibility`, `recognition`
- Lock: Plan admission emits one error per failed example with `POLICY_EXAMPLE_MISMATCH` for known disagreement and `POLICY_EXAMPLE_UNEVALUABLE` for unavailable decision, ownership or asserted priority reason. The original `/examples/i` is `rule_pointer`. Each message identifies the expected decision and optional reason, actual decision and available reason, and why the row did not match. Attribute non-ownership to its endpoint and show the controlling policy pointer when known. When denied with an unknown priority reason, identify any independently known literal denial as such. The selected YAML file is the existing envelope `policy_path`. Source ranges and project IDs are inapplicable to these row diagnostics. Both commands use the existing invalid_policy/2 result with envelope diagnostics and the established command-specific payload. CLI owns format selection and renders the same completed outcome in either view. Default JSON2 stays complete with the existing framing and keys. Admit `--format text` for validate and check only through the existing option boundary. An admitted text invocation writes a human-readable status, available selected policy, validate counts or check coverage summary, and all envelope and applicable check-channel diagnostics to stdout. It includes each example's policy path and pointer and the same decision evidence. Preserve JSON for usage errors, status-to-exit mapping, help/version behavior and Mermaid export. Reject unsupported format values or commands via existing usage admission.
- Open: Text layout, precise wording and factoring in the CLI renderer within these visible requirements.
- Basis: R-004, R-007, R-008, E-004, E-005, E-008, E-009, E-010, E-011, E-014, E-015, E-026, E-030, E-031, E-032, E-033
- Depends on: D-004
- Contract targets: `owner`, `compatibility`, `recognition`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Existing diagnostic fields carry YAML attribution, and one status owner preserves machine and process exit agreement. The changed transport contract is covered by R-008.

### D-006 — Independent negative evidence
- Concerns: `negative_proof_fixture`
- Lock: Independently authored invalid example shapes fail at Plan admission. Independently authored unowned paths, missing needed facets, wrong verdicts, and wrong reason-only expectations fail the real example route under D-002 through D-005. Give negative inputs separate admitted controls so a different failure cannot satisfy the case. Fixture-only values and expectations stay in verification. Neither the example evaluator nor production policy schema recognizes a fixture marker. Observe refused corpus/adapter acquisition at common check and confirm ordinary successful inspection still acquires its own evidence. Keep captured CLI, compiled process and real compiler evidence distinct.
- Open: Case representation, recording method and test suite allocation within the existing module and process seams.
- Basis: R-001, R-002, R-003, R-006, E-002, E-006, E-007, E-025, E-041
- Depends on: D-005
- Contract targets: `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: Positive controls and independent expected decisions expose false successes, wrong reasons and acquisition that a final exit code alone cannot distinguish.

## Impact Register

### I-001 — Product scope
- Action: update
- Surface: `docs/spec/requirements.md` policy and CLI outcomes
- Required by: D-001, D-004, D-005
- Resulting authority: R-001, R-002, R-003, R-004, R-005, R-007
- Contract requirement: Record the optional examples, their hypothetical scope, validating commands and explicit text exception to default JSON transport.

### I-002 — Architecture boundaries
- Action: update
- Surface: `docs/spec/architecture.md` Plan admission, Inspection gate and CLI presentation
- Required by: D-002, D-003, D-004, D-005
- Resulting authority: D-002, D-003, D-004, D-005
- Contract requirement: Describe the one admission pass, existing decision owners, temporary lifetime, acquisition boundary and renderer responsibility at their current owners.

### I-003 — Semantic and CLI contract
- Action: update
- Surface: `contracts/json/decision.md` policy, entrypoint, grammar, transport and status semantics
- Required by: D-001, D-002, D-003, D-004, D-005
- Resulting authority: D-001, D-002, D-003, D-004, D-005
- Contract requirement: Specify example shape, portable literals, exact matching and incomplete priority evidence, route precedence, reported fields and codes, explicit text and preserved JSON2. Keep the byte hash and existing check failure envelope.

### I-004 — Parsed-data schema
- Action: update
- Surface: `contracts/json/policy.schema.json` closed policy root and example forms
- Required by: D-001
- Resulting authority: D-001
- Contract requirement: Add the optional example shape under the current v2 root and existing shared path and named-key vocabulary. Preserve the prior required keys.

### I-005 — Contract entry summary
- Action: update
- Surface: `contracts/README.md` summary of default JSON2 transport and policy additions
- Required by: D-001, D-005
- Resulting authority: D-001, D-005
- Contract requirement: Describe the text exception and version/upgrade posture by pointing to I-003.

### I-006 — Installed transport summary
- Action: update
- Surface: `contracts/compatibility/delivery.md` installed CLI result summary
- Required by: D-005
- Resulting authority: D-005
- Contract requirement: Qualify the JSON2 statement with explicit text for the two commands. Keep installed acceptance separate from source and captured results.

### I-007 — Bundle receipt
- Action: update
- Surface: `contracts/manifest.json` covered bytes and revision metadata
- Required by: R-008
- Resulting authority: R-008
- Contract requirement: Follow R-008 after normative contract and schema edits are final.

### I-008 — Acceptance authority
- Action: update
- Surface: `docs/spec/acceptance.md` policy examples evidence families
- Required by: D-006
- Resulting authority: R-006, D-006
- Contract requirement: Record what the Plan, fault/acquisition, real prepared check, captured CLI and compiled executable routes separately establish and their claim boundaries.

### I-009 — User guide
- Action: update
- Surface: `README.md` current-source policy examples and command guidance
- Required by: D-001, D-005
- Resulting authority: R-001, R-002, R-004, R-007
- Contract requirement: Show the paired UI/Billing example, qualified target forms and explicit text invocation. State the upgrade prerequisite and link to I-003 for exact rules.

### I-010 — Release note
- Action: update
- Surface: `CHANGELOG.md` Unreleased policy and CLI behavior
- Required by: D-001, D-005
- Resulting authority: R-001, R-004, R-007
- Contract requirement: Record the opt-in key, validating commands, report/exit effect and upgrade prerequisite for current-source users.

### I-011 — Executable Plan boundary
- Action: update
- Surface: Plan runtime schema, decision, admission and load owners in S-009 through S-012
- Required by: D-001, D-002, D-003, D-004
- Resulting authority: D-001, D-002, D-003, D-004
- Contract requirement: Implement closed admission and single-generation evaluation over the existing shared permissions. Return failures through the existing invalid policy boundary.

### I-012 — Common check route
- Action: update
- Surface: `lib/src/inspection/inspection.dart` load-mode selection and existing invalid Plan guard
- Required by: D-004
- Resulting authority: D-004
- Contract requirement: Exercise enabled examples through the normal common check entry and keep source acquisition, report validity and continuation governed by D-004.

### I-013 — CLI routes and presentations
- Action: update
- Surface: CLI invocation grammar/help, policy route and renderer in S-018 through S-020
- Required by: D-004, D-005
- Resulting authority: D-004, D-005
- Contract requirement: Enable evaluation for validate, wire text selection and help through the existing command ownership, and keep status and transport behavior in D-005.

## Assurance Register

### A-001 — Closed shape and original admission pointers
- Verifies: R-002, D-001/owner, D-001/policy, D-001/recognition, D-001/compatibility, I-004, I-011
- Claim: Actual policy admission accepts the stated cases and rejects malformed configuration before example evaluation, consistently across load routes.
- Failure: An invalid target combination, absent field, value type, expectation/reason combination, disallowed key or invalid exact-file spelling admits a Plan or is attributed to the wrong location.
- Oracle: Compare independently classified valid, omitted, empty and invalid rows with runtime YAML admission and parsed schema results at their respective boundaries. Observe exact original runtime failure pointers on malformed rows, and exact-file normalization and rejection at the runtime owner. Exercise ordinary load and a validating route.
- Proxy risk: Schema-only checks cannot prove lexical normalization, runtime errors or route parity.
- Evidence constraints: Distinguish coarse parsed-data shape from later exact path semantics. Isolate each malformed field and repair it to an admitted control. Include both target forms and unknown row and target keys.
- Architecture seam: Plan load and the existing authoring schema.

### A-002 — File permission and ownership regression
- Verifies: R-001, R-002, D-002/owner, D-002/source_of_truth, D-002/policy, I-011
- Claim: Local assertions pin the same lexical file permission and applicable reason, including both future Billing outcomes.
- Failure: Private permission changes unnoticed, a reason-only regression passes, an owned missing file is refused, or any no-owner case satisfies a denial expectation.
- Oracle: Declare independently expected same-owner, cross-owner public and private outcomes for future file paths. Change grant, layer and public selection separately, retaining a denied result with a changed reason in one control. Compare decisions, failure kind and original row pointers. Vary source and target ownership independently through excluded, outside-scope and unowned cases.
- Proxy risk: Using Plan to generate the expected values can confirm the same broken permission twice.
- Evidence constraints: Keep the example paths absent and the expected reason and attribution authored independently. Include a control for denied expectations without a reason.
- Architecture seam: Plan admission on the validating routes and the existing file policy query boundary.

### A-003 — Qualified precedence and uncertain reason
- Verifies: R-001, R-003, D-003/source_of_truth, D-003/policy, D-003/dependency, I-011
- Claim: Named examples compare the existing owner/name/file/literal decisions with the uncertainty distinctions in D-003.
- Failure: Missing reached inputs silently allow, an earlier denial is displaced, a real independent denial disappears, or an unknown principal reason satisfies a pinned reason.
- Oracle: Independently set expected results for both namespaces, a foreign owner, open and closed key rules, a decisive target denial, and different literals on one key. Vary supplied and omitted target and literal inputs. Include an independent literal denial with two possible target outcomes and verify that bare denied passes, allowed mismatches and pinned reason is unevaluable. Verify baseline named calls and actual check diagnostics still preserve the prior evidence boundary.
- Proxy risk: Testing only exact keys with no entry rules cannot detect loss of either entry facet or incorrect precedence.
- Evidence constraints: Use declared named inputs on Plan tests and keep production evidence controls independently acquired. Compare exact reason values and controlling attribution. No fixture name gains production authority.
- Architecture seam: Plan's shared named predicate through admission and the existing Inspection consumer.

### A-004 — Complete evaluation, disabled routes and acquisition refusal
- Verifies: R-003, R-005, D-004/owner, D-004/order, D-004/state_data, D-004/temporal, I-011, I-012
- Claim: The pass is bounded to one accepted generation and enabled commands, completes all rows and respects D-004's time and acquisition boundary.
- Failure: Early or duplicate example evaluation, loss of a later failure, reread or retained row state, corpus or adapter activity before an invalid result, or changed cancellation precedence.
- Oracle: Observe policy acceptance, example comparison, reference probes, corpus and adapter boundaries through a full enabled or disabled invocation. Exercise an early failed row followed by independent failing rows, omitted/empty lists, invalid base policy, a disabled query, and cancellation during the admitted existing load waits. Measure additional comparisons and acquisition in the enabled and disabled controls and verify no row state survives publication. Compare the returned byte hash and diagnostics against the selected input.
- Proxy risk: Empty final coverage or a single failure cannot reveal a started adapter, discarded additional rows or repeated evaluation.
- Evidence constraints: Use direct boundary observations with projects configured for the failing check. Observe work and state in their owning phase independently of output counts. Existing policy identity observation remains admissible. Compiled process framing is separate.
- Architecture seam: Policy admission/lifecycle and the bound common check acquisition seam.

### A-005 — Normal check continuation
- Verifies: R-003, I-012
- Claim: Passing examples preserve ordinary source analysis and its own findings.
- Failure: Passing examples skip real inspection, suppress independent findings, fabricate edges or alter completeness/status.
- Oracle: Run actual common check against a prepared Dart project with an independently expected direct finding and a clean control. Compare each with omission and passing hypothetical examples, observing facts, coverage, finding attribution, validity and status.
- Proxy risk: A passing check with no declared project cannot distinguish continuation from a no-op.
- Evidence constraints: Use real prepared source and compare with a matched disabled baseline. Ignore the expected difference in exact policy byte hash between policies.
- Architecture seam: Inspection.check on prepared sources.

### A-006 — CLI grammar, diagnostic parity and operating-system exit
- Verifies: R-004, R-007, D-005/owner, D-005/compatibility, D-005/recognition, I-013
- Claim: JSON and explicit text expose the same failed examples and status with the specified public transport and actual exit.
- Failure: A command skips a row, emits the wrong code or YAML location, omits expected/actual evidence, uses the wrong output stream or returns a different process exit.
- Oracle: Invoke validate and check normally with independently authored passing and multiple failing policies, including a custom selected YAML path. Compare the full existing JSON2 shape, status, error codes, locations and expected/actual reasons to the authored cases. Compare explicit text for the same diagnostic evidence and summary. Check unsupported formats, usage framing, help, export and query controls. Run the compiled executable and compare observed stdout/stderr and OS 0 or 2 with the expected status.
- Proxy risk: Captured CLI results do not prove executable framing or OS exit. Valid JSON alone does not prove example decisions.
- Evidence constraints: The no-runtime process case uses planned paths and no SDK project requirement. Transport assertions do not establish platform or installed coverage beyond the measured route.
- Architecture seam: CLI.run and the actual compiled process boundary.

### A-007 — Negative case isolation
- Verifies: D-006/negative_proof_fixture, I-008
- Claim: Each required negative case rejects at its owner with direct evidence and an independently admitted control.
- Failure: A malformed case proves only a different failure, a verdict expectation is copied from production or verification markers influence production decisions.
- Oracle: For each negative class in D-006 exercise the production entry with one isolated invalid condition and a repaired control. Observe the expected failure, its owning stage and exact pointer or verdict, including actual absence of acquisition when required. Independently audit the acceptance routes and test-only provenance of their expected values.
- Proxy risk: A generic nonzero exit or a recognized test marker can hide omission of the actual rule.
- Evidence constraints: Keep independent oracle values outside production. Finite inputs, compiled process observations and compiler proof retain their stated evidence limits.
- Architecture seam: Existing Plan, common check, CLI and acceptance owners.

### A-008 — Normative scope and architecture transitions
- Verifies: I-001, I-002, I-003
- Claim: Product, architecture and machine authorities describe their committed parts of the same feature.
- Failure: A current authority still forbids explicit operational text, places examples in adapter/compiler work, or conflicts on status, YAML attribution or named evidence.
- Oracle: Independently trace each applicable normative statement in the amended authorities against the accepted decisions and the respective CLI, Plan, and Inspection observations in A-001 through A-006. Check formerly absolute JSON-only language and the admission-to-inspection call direction explicitly.
- Proxy risk: File edits and lint cannot establish semantic agreement with the actual command routes.
- Evidence constraints: Check each authority at its own role. They may reference the semantic owner rather than copy its exact grammar.
- Architecture seam: Product, architecture and semantic contract authorities.

### A-009 — Supported transport summaries
- Verifies: I-005, I-006
- Claim: The contract entry and delivery guidance describe the exact default and explicit format boundary and their evidence limits.
- Failure: A consumer is told all results must be JSON under the newly admitted text invocation or that text changes JSON2/versioning or certifies installation.
- Oracle: Read the two amended summaries with the new semantic transport contract. Compare their claims to the separately observed CLI streams and command selection from A-006. Check that the delivery summary still distinguishes installed acceptance.
- Proxy risk: A link or matching version number does not establish the exception or its acceptance boundary.
- Evidence constraints: Treat the machine contract as transport authority and the summaries as consumers.
- Architecture seam: Contract index and package delivery summary.

### A-010 — Receipt coverage and versions
- Verifies: R-008, I-007
- Claim: The bundle receipt covers the amended bytes and retains both public version fields.
- Failure: The receipt omits a changed contract, hashes prior bytes, or changes public versions without authority.
- Oracle: Independently compare actual final bundle file inventory and SHA-256 bytes to the receipt. Compare its version fields and applicable advanced revisions with the fixed base and I-007.
- Proxy risk: A receipt that matches a subset of files does not cover missing files. Receipt success does not prove behavior.
- Evidence constraints: Assess receipt after final contract bytes and separately from implementation and transport conformance.
- Architecture seam: Existing contract bundle receipt.

### A-011 — User and release guidance
- Verifies: I-009, I-010
- Claim: Current-source guidance and the Unreleased entry accurately describe the feature, its upgrade prerequisite and reported result.
- Failure: The paired example cannot run against the stated policy, the format command is invalid, or the guidance advertises behavior for an older executable.
- Oracle: Read the amended guidance for version/upgrade and exit semantics, and use the documented example shape and format invocation against the candidate. Observe the paired pass. Remove its public grant and widen its private exposure in separate runs, comparing the original row pointers and expected and actual decisions in the resulting failures. Compare release claims with the semantic contract and the measured route.
- Proxy risk: A prose-only check misses a broken example or wrong command.
- Evidence constraints: Use current-source executable observations, keep the published preview separate, and do not infer installation acceptance.
- Architecture seam: User-facing guide and release notes.

## Stop Conditions

### H-001 — Real resolution or wider policy inputs
- Trigger: An accepted requirement needs example input to prove actual package, SDK, or file resolution, or the shared Plan vocabulary cannot express a required target without new provenance.
- Invalidates: D-003, D-004, A-003
- Resolution requires: Reopen the affected scope and acquisition decision before adding resolver or adapter dependence.

### H-002 — Admission lifetime or work changes
- Trigger: Evaluating all rows requires retention after load, an additional policy or example-target read, wider execution than the selected commands, or new outward work before failed admission resolves.
- Invalidates: D-004, I-002, A-004
- Resolution requires: Reopen route ownership and verify the changed lifetime, failure and cost with direct evidence before moving work.

### H-003 — Machine transport or status changes
- Trigger: A consumer requires additional structured JSON2 fields, a different example failure status, or text on another command.
- Invalidates: D-005, I-003, A-006
- Resolution requires: Obtain a new compatibility and command decision and its direct consumer evidence.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `PUBLIC_API_CHANGE`, `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013
- Stops: H-001, H-002, H-003

## Diagrams

None: D-002 through D-005 describe the shared predicates, load gate and output boundary in order.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-002, D-004, D-005 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-003 |
| source_of_truth | closed | D-002, D-003 |
| compatibility | closed | D-001, D-005 |
| order | closed | D-004 |
| policy | closed | D-001, D-002, D-003 |
| dependency | closed | D-003 |
| state_data | closed | D-004 |
| migration_retirement | not_applicable | R-007, E-008, E-012, E-040 |
| temporal | closed | D-004 |
| atomicity | not_applicable | R-005, E-019, E-025, E-033 |
| negative_proof_fixture | closed | D-006 |
| recognition | closed | D-001, D-005 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-002, D-004, D-005, A-001, A-002, A-004, A-006, E-005 |
| Ownership | pass | D-001, D-002, D-004, D-005, A-001, A-002, A-004, A-006 |
| Source-Of-Truth Singularity | pass | D-002, D-003, A-002, A-003 |
| Source-Truth Minimality | pass | D-002, D-003, A-002, A-003, E-016, E-017 |
| Boundary-Owned Policy | pass | D-001, D-002, D-003, A-001, A-002, A-003 |
| Dependency Direction | pass | D-003, A-003 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011 |
| Future Pressure | pass | P-001, P-002 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003 |
| Negative Proof And Fixture Quarantine | pass | D-006, A-007 |
| State/Data Ownership | pass | D-004, A-004 |
| Sequenced Migration And Retirement | not_applicable | R-007, E-008, E-012, E-040 |
| Temporal Surface Closure | pass | D-004, A-004 |
| All-Or-Nothing Failure Boundary | not_applicable | R-005, E-019, E-025, E-033 |
| Bounded Recognition Scope | pass | D-001, D-005, A-001, A-006 |

## Open Blockers

None
