---
schema: architecture-design/v5
date: 2026-12-12
commit: cf5682df9e3e013ce337445b5b9ada72995e91fa
branch: main
disposition: READY_FOR_CONTRACT
outcome: R-001
---

# Design: Named dependency reachability bans

## Basis

### Sources

| ID | Kind | Locator | Use |
| --- | --- | --- | --- |
| S-001 | user | user request | Four requested behaviors, third-party boundary, main and Serena instructions, and confirmation of the selected solution. The request uses [Import Linter](https://import-linter.readthedocs.io/en/stable/contract_types/forbidden/), [dependency-cruiser](https://github.com/sverweij/dependency-cruiser/blob/main/doc/rules-reference.md#prevent-modules-from-being-reached-via-via-with-reachable) and [Nx](https://nx.dev/docs/kb/enforce-module-boundaries) as precedents. |
| S-002 | repository | `AGENTS.md` | Specification authority, verification limits and fixed-base review |
| S-003 | repository | `docs/spec/requirements.md` | Policy, confirmed dependencies and check outcome |
| S-004 | repository | `docs/spec/architecture.md` | Owners, dependency direction and current graph lifetime |
| S-005 | repository | `docs/spec/acceptance.md` | Independent acceptance routes |
| S-006 | repository | `contracts/json/decision.md` | Diagnostic channels, policy compatibility and proof precedent |
| S-007 | repository | `contracts/json/policy.schema.json` | Closed parsed-policy shape |
| S-008 | repository | `contracts/json/public-result.schema.json` | Public diagnostic fields |
| S-009 | repository | `contracts/assignment/design.md` | Corpus, qualification, cycles and input replay |
| S-010 | repository | `lib/src/plan/policy_schema.dart` | Runtime policy shape admission |
| S-011 | repository | `lib/src/plan/policy_admission.dart` | Forest admission and Plan construction |
| S-012 | repository | `lib/src/plan/plan.dart` | Ownership and ancestry |
| S-013 | repository | `lib/src/plan/repository_path.dart` | Portable lexical path handling |
| S-014 | repository | `lib/src/plan/project_format.dart` | Neutral exact dependency selector vocabulary |
| S-015 | repository | `lib/src/inspection/assessment.dart` | Qualified-fact pass and boundary handoff |
| S-016 | repository | `lib/src/inspection/code_dependency_cycles.dart` | Existing graph pair retention and evidence rank |
| S-017 | repository | `lib/src/inspection/inspection.dart` | Final recheck, completeness and status |
| S-018 | repository | `lib/src/inspection/project_evidence.dart` | Neutral fact, range and endpoint types |
| S-019 | repository | `lib/src/cli/cli.dart` | Production check dispatch |
| S-020 | repository | `lib/src/cli/cli_output.dart` | Existing result serialization |
| S-021 | repository | `contracts/json/oracle/linked.dart` | Existing independent inventory route and fixture scope |
| S-022 | repository | `test/module_structure_test.dart` | Executable dependency and capability boundary |
| S-023 | repository | `contracts/README.md` | Bundle receipt and conformance limits |
| S-024 | repository | `contracts/manifest.json` | Current bundle inventory and revision fields |
| S-025 | repository | `README.md` | Current-source policy opt-in guidance |
| S-026 | repository | `CHANGELOG.md` | Unreleased consumer-visible changes |
| S-027 | prior_design | `docs/history/designs/2026-12-12-dependency-cycles.md` | Accepted cycle behavior and graph constraints |
| S-028 | prior_design | `docs/planning/designs/2026-12-02-packages-placement-and-occupancy.md` | Neighboring structure design and its proposed common boundaries |

### Source Coverage

| Kind | Sources or none |
| --- | --- |
| prior_design | S-027, S-028 |
| research | none |
| plan | none |
| user | S-001 |
| repository | S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026 |
| other | none |

### Evidence

| ID | Source | Locator | Observed fact |
| --- | --- | --- | --- |
| E-001 | S-002 | `lines 3-6` | Specifications, contracts and acceptance criteria are authoritative and conflicts block dependent work. |
| E-002 | S-002 | `lines 21-26` | Fixed-base review and behavior-first tests are required. Finite validation cannot certify actual compiler, platform, process, CLI or installation behavior. |
| E-003 | S-003 | `lines 240-244` | Policy-only allows and source check are separate commands. Incompleteness takes precedence and warnings leave the exit code unchanged. |
| E-004 | S-003 | `lines 251-256` | Confirmed resolution distinguishes local, external, builtin and unresolved evidence. Direct access and qualified cycle findings are independent. |
| E-005 | S-004 | `lines 338-343` | Plan owns pure policy, common Inspection owns check, adapters supply facts, and CLI owns transport. Common Inspection cannot reach concrete Dart or analyzer. |
| E-006 | S-004 | `lines 436-455` | The current terminal cycle projection keeps compact adjacency and expires before independent replay. |
| E-007 | S-005 | `lines 323-333` | Plan, finite, neutral Assessment, real compiler and CLI checks establish distinct evidence at existing seams. |
| E-008 | S-006 | `lines 26-38` | Check publishes separate diagnostic channels and gives incomplete evidence precedence over violations. |
| E-009 | S-006 | `lines 783-816` | Code-cycle findings put all transition locations in the message and use the first transition as the structured anchor. |
| E-010 | S-007 | `lines 1098-1111` | The required root fields and portable path shape are closed. |
| E-011 | S-008 | `lines 142-185` | The public diagnostic has an open code vocabulary within its uppercase pattern, a message and nullable rule pointer, range and project fields. |
| E-012 | S-009 | `lines 14-16` | Positive facts for ambiguous contexts may survive as partial evidence. They cannot establish a complete interpretation. |
| E-013 | S-009 | `lines 44-52` | Stage F consumes surviving facts after qualification. For cycles it uses confirmed forward relations across projects without filtering by permission verdict. |
| E-014 | S-009 | `lines 54-83` | Cycle traversal borrows ranked pair evidence and releases graphs before replay. Independent late changes preserve qualified findings. |
| E-015 | S-010 | `lines 9-37` | Runtime validation admits an explicit root key set and rejects unknown keys at their policy pointers. |
| E-016 | S-011 | `lines 269-309` | Semantic admission validates forest, layers and normalized paths before constructing Plan. |
| E-017 | S-012 | `lines 416-433` | The target-first permission route returns the applicable ownership and decision together. |
| E-018 | S-012 | `lines 495-502` | Plan derives ancestry from its validated parent chain. |
| E-019 | S-012 | `lines 571-588` | Ownership resolves exclusion, scope and declared ownership in that order. |
| E-020 | S-013 | `lines 9-49` | The lexical normalizer handles separators, NFC, dot segments and portability and refuses wildcard characters. |
| E-021 | S-013 | `lines 84-95` | Repository paths distinguish root, directory prefix and exact file. |
| E-022 | S-014 | `lines 117-128` | The bound format validates exact namespace and native name tokens. |
| E-023 | S-015 | `lines 960-967` | Repeated evidence is reconciled before fact projection and coverage reporting. |
| E-024 | S-015 | `lines 1409-1478` | Qualified projection skips conflicted projects and withheld facts before visiting each surviving direct fact. |
| E-025 | S-015 | `lines 1837-1848` | Public fact projection retains the named target kind and identity URI and omits the internal dependency key. |
| E-026 | S-016 | `lines 10-58` | The current collector separates module and optional same-owner file pairs and retains one original representative per pair. |
| E-027 | S-016 | `lines 95-112` | The original edge rank uses source, start and end coordinates, project and context. |
| E-028 | S-017 | `lines 304-361` | Findings are assembled before recheck. Completeness follows input changes, cancellation, errors and coverage. Status uses that final completeness. |
| E-029 | S-018 | `lines 244-286` | An adapter fact carries the physical source, context and full directive span, with forward relation and reverse membership distinguished. |
| E-030 | S-018 | `lines 288-323` | Neutral targets carry a canonical local URI and optional path, a proved named key and identity URI, or unresolved status. |
| E-031 | S-019 | `lines 59-71` | CLI check uses the concrete binding and forwards the Inspection report. Other policies follow the policy-only route. |
| E-032 | S-020 | `lines 124-129` | CLI maps the report status and passes its payload through. |
| E-033 | S-020 | `lines 170-178` | CLI writes the JSON result once and returns its mapped exit code. |
| E-034 | S-021 | `lines 218-270` | The linked comparator can require an independent edge inventory and has an explicit owned-source precondition. It compares diagnostics separately from facts. |
| E-035 | S-022 | `lines 180-196` | Standard encoding capability is granted to exact libraries. |
| E-036 | S-022 | `lines 406-423` | The module verifier classifies the existing cycle leaf as Assessment. |
| E-037 | S-023 | `lines 51-68` | The contract receipt covers exact amended bundle bytes and separate revisions. |
| E-038 | S-024 | `lines 2-10` | The bundle records policy version 2 and public schema version 2 independently of design and artifact revisions. |
| E-039 | S-025 | `lines 101-136` | Current-source policy guidance gives the opt-in and upgrade rule separately from the released preview. |
| E-040 | S-026 | `lines 3-11` | The Unreleased log records dependency-check changes and their opt-in behavior. |
| E-041 | S-027 | `lines 145-161` | The accepted cycle design keeps owned-module and optional same-owner file eligibility, source evidence rank and one bounded terminal pass before replay. |
| E-042 | S-028 | `lines 199-215` | The structure design keeps demand-specific evidence completeness and proposes future shared boundaries for its structural consumers. |

### Requirements

| ID | Kind | Statement | Basis | Open shape |
| --- | --- | --- | --- | --- |
| R-001 | outcome | Add named reachability bans to archway check that detect a direct or indirect confirmed file dependency even when direct permissions allow every edge. | S-001 | Internal library decomposition and verification harness remain open. |
| R-002 | user_decision | Use the agreed optional policy v2 block `forbidden_reachability`. Allow multiple module, subsystem and path selectors, with an external package or SDK library as a terminal target. | S-001 | The rule catalog and values belong to each repository policy. Internal matcher representation is open. |
| R-003 | constraint | Use real confirmed file chains in the common engine for the bound adapter. An independent service file must not join a chain merely because it belongs to the same module. | S-001, E-004, E-013 | Adapter-specific acquisition remains within the existing fact contract. |
| R-004 | user_decision | Exempt a specific directed edge for one named rule. A surviving alternative path violates the rule. Warn about an unmatched exemption only after a complete analysis. | S-001 | Independent occurrences may supply evidence for the same exact pair. |
| R-005 | user_decision | Report one shortest confirmed chain with the rule name and every original location. Preserve findings under incomplete analysis and treat missing proof as inconclusive when analysis is incomplete. | S-001, E-008 | Existing diagnostic text framing can encode the chain and locations. |
| R-006 | exclusion | Traversal through a third-party package into its own dependency is a separate package-manager graph feature. Keep new adapters, resolver changes and runtime or symbol-level reachability outside this design. | S-001, E-004, E-005 | A later design can establish another graph and its own coverage contract. |
| R-007 | repository_rule | Keep decisions with Plan and Inspection at their existing boundaries and preserve confirmed cycle semantics and qualified evidence provenance. Preserve independent source and process acceptance. | E-001, E-002, E-005, E-007, E-035, E-036, E-041 | Owning libraries can split within their existing dependency directions. |
| R-008 | constraint | Preserve policy v2, JSON2, existing query and fact meanings, and established check status precedence. The opt-in requires an executable that accepts the new key. Use the established bundle receipt for contract amendments. | E-003, E-008, E-011, E-015, E-037, E-038, E-039, E-040 | The new diagnostic codes occupy the existing channels. |

## Future Pressures

| ID | Pressure | Basis | Treatment | Closure refs | Accepted cost or risk |
| --- | --- | --- | --- | --- | --- |
| P-001 | Reach beyond the first nonlocal dependency | R-006, S-001 | deferred | D-003 | Downstream dependency chains need a separate acquisition, proof and completeness model. |
| P-002 | Concurrent use with file-cycle checks and later bindable adapter vocabularies | R-003, R-007, E-026, E-030 | absorbed | D-003, D-004 | The shared projection retains distinct file pairs and may visit the reachable graph for each named rule. Existing adapter bindings supply their own vocabulary and facts. |

## Decision Register

### D-001 — Named policy and Plan admission
- Concerns: `form`, `owner`, `in_scope`, `policy`, `recognition`, `compatibility`
- Lock: Plan owns one immutable optional map under the key fixed by R-002. Omission and an empty map disable it. Keys use the current policy identifier grammar and name separate rules. Each rule has nonempty OR lists `from` and `to` and an optional `ignore_edges` list. Each selector is a closed one-field mapping. Both lists admit `module`, `subsystem` and `path`. Only `to` also admits `dependency`, using the exact bound vocabulary of E-022. Require a declared module or subsystem of the requested kind. Each closed exception has `from` as an exact repository file and `to` as either an exact repository file under `path` or a pair of `dependency` and `uri`. The named endpoint URI is the exact full proved target identity, compared without spelling rewrite. Normalize local exception paths as files. Retain the first original pointer of a duplicate normalized exception pair within its rule. Reject invalid shape, tokens, paths and references at their original pointers before Plan publication and adapter admission. Recognize only the closed optional root block and its declared fields in the existing policy boundary. The existing closed root and required fields apply as in R-008.
- Open: Private policy classes, entry iteration and schema composition. The working Plan leaf is `lib/src/plan/reachability_rules.dart` with admission through the existing runtime schema, semantic loader and immutable Plan.
- Basis: R-001, R-002, R-004, R-007, R-008, E-010, E-015, E-016, E-020, E-022
- Depends on: none
- Contract targets: `classification`, `owner`, `scope`, `policy`, `recognition`, `compatibility`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The closed optional block has a single admission point and uses already validated identities and ancestry.

### D-002 — File selectors
- Concerns: `policy`, `source_of_truth`
- Lock: Plan owns selector meaning. Modules and all descendant modules of a subsystem use scope-aware Plan ownership and existing ancestry. A path selector matches the canonical repository-relative file independently of its owner. Plain paths use the existing exact and directory-prefix normalization and comparison. A glob normalizes separators and NFC, remains case sensitive and repository rooted, and has nonempty portable components with no dot or parent component or trailing separator. Within a component `*` matches zero or more characters without crossing a separator. A whole `**` component consumes zero or more components. Adjacent stars outside a whole `**` component and other wildcard constructs are invalid. Reuse literal portability checks, compile bounded pattern tokens once with the Plan and match without filesystem work or exponential backtracking. These patterns belong solely to the new path selector.
- Open: Compiled tokens and bounded dynamic matching representation. Exact and prefix matching stay with the existing path functions.
- Basis: R-002, R-003, R-007, E-018, E-019, E-020, E-021
- Depends on: D-001
- Contract targets: `policy`, `source_of_truth`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A component pattern expresses selections across future paths while retaining the repository's existing path identity and ownership authorities.

### D-003 — Qualified static file dependencies
- Concerns: `owner`, `out_of_scope`, `source_of_truth`, `dependency`
- Lock: Common Assessment owns the graph and its verdicts. In the existing Stage F visit after raw supplier invalidation and repeated-fact qualification, consume the original confirmed forward import, export and part facts. Include positive conditional arms, type-only facts and independently denied access. Unresolved evidence and reverse part membership provide no graph edge. Combine surviving context-tagged facts as a conservative static relation across files and projects. Preserve each witness step's attribution and existing incomplete coverage for ambiguous assignments. Use canonical repository-relative paths for local vertices. Unowned files can participate and a confirmed repository target outside the acquired corpus can be a terminal path match. Only independently acquired source facts give a file outgoing edges. A local target outside the repository has no path vertex in this graph. For structural matches reuse assigned source ownership and target classification from existing Plan decisions. For named targets use the adapter-proved dependency key and full identity URI from the fact, independent of entry-file availability, quoted specifier or direct external permission. A named target has no outgoing edges. Apply R-006 at that boundary. Preserve existing Plan, adapter and CLI dependency directions and the existing cycle edge eligibility, verdicts and witnesses.
- Open: The working shared projection is `lib/src/inspection/code_file_dependencies.dart`, fed from `assessment.dart` and lent to `code_dependency_cycles.dart` for the same-owner view. Equivalent private factoring within common Assessment is open.
- Basis: R-001, R-003, R-006, R-007, E-005, E-012, E-013, E-017, E-023, E-024, E-025, E-029, E-030, E-041, E-042
- Depends on: D-002
- Contract targets: `owner`, `scope`, `source_of_truth`, `dependency`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The direct qualified fact stream carries the proven file connection and the precise named key at the same owner. Projecting module IDs or reparsing public facts would discard evidence required by the feature.

### D-004 — Rule-local traversal and bounded graph lifetime
- Concerns: `state_data`, `policy`, `order`
- Lock: Inside synchronous terminal Assessment, derive one forward file projection in D-003's existing visit. Retain one original representative per exact ordered pair with E-027's rank. Partition the projection into distinct same-owner local pairs and all remaining eligible pairs. File-cycle checking borrows the first partition. Reachability reads both. Allocate no additional reachability projection when inactive, no second copy of same-owner pairs with both rules active and no reverse adjacency or per-rule graph copy. Check ignore-pair membership once against the qualified projection independent of traversal. For each rule search in breadth-first layers from all matching sources, masking its exact pairs. Require a positive-length witness, including a real return to an otherwise matching source. Among equally short paths choose the least sequence read from endpoint to source. Compare local targets before named targets, local vertices by canonical path, and named targets by dependency key then full URI, using repository text order. Check the final edge before suppressing already visited destinations. Evaluate source selection once per source and target selection lazily at most once per reached file per rule. Use the existing traversal record for local target membership. For R active rules and a graph with V vertices and E pairs, bound graph search by O(R(V+E)) plus selector work, and retain O(V) scratch for one rule at a time. Each glob comparison is bounded by O(P × L) for pattern length P and path length L. Check configured exceptions by exact pair lookup. Discard graph and scratch before replay. Only diagnostics and compact unmatched-exception information cross that boundary. Add no acquisition, persistent cache or later graph work.
- Open: The working traversal leaf is `lib/src/inspection/dependency_reachability.dart`. Queue, typed keys, predecessor representation and tie implementation are open within the output and work bounds.
- Basis: R-001, R-003, R-004, R-005, R-007, E-006, E-014, E-026, E-027, E-041
- Depends on: D-003
- Contract targets: `state_data`, `policy`, `order`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The prior same-owner partition can be shared without widening the cycle traversal. Positive breadth-first search gives a shortest proof with rule-specific masks and bounded reusable scratch.

### D-005 — Positive proof and completion-gated warnings
- Concerns: `owner`, `compatibility`, `order`, `temporal`
- Lock: Assessment emits one `REACHABILITY_FORBIDDEN` error per rule with a witness. Anchor the diagnostic to the original rule and first edge's source path, full span and project. The message contains the name, ordered vertices and each original edge location with project and context attribution. Use unambiguous quoted endpoint and path identities in the message. Inspection alone decides whether to publish `REACHABILITY_EXCEPTION_UNUSED` in warnings. A warning names the pair and rule and points to the first original exception entry. There is no source range or project attribution for a missing fact. After synchronous projection the existing pre-recheck hook and independent async recheck may expose input mutation, recheck failure or delivered cancellation. These events can affect final completeness but cannot reopen the graph or erase qualified findings. Materialize warnings only after Inspection's existing conjunction for complete coverage, recheck and absence of unknowns or errors. Preserve R-008 in the existing report envelope and CLI writer, with `negative`/1 on complete violations and `incomplete`/2 on incomplete runs. Warnings leave the exit status unchanged.
- Open: Diagnostic wording and internal handoff record are open within the stated proof and attribution contract. Existing Inspection diagnostic construction and report publication remain the seams.
- Basis: R-004, R-005, R-007, R-008, E-008, E-009, E-011, E-028, E-029, E-031, E-032, E-033
- Depends on: D-004
- Contract targets: `owner`, `compatibility`, `order`, `temporal`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: A qualified chain is positive evidence. Unmatched exceptions require final completeness, including independently replayed input observations.

### D-006 — Independent finite and production evidence
- Concerns: `negative_proof_fixture`
- Lock: Keep an independent finite reachability oracle in the contract test boundary. It consumes authored qualified inputs with expected named keys and an inventory pinned independently from the report. Reject missing, extra, fabricated or misattributed evidence at the fixture comparison boundary before accepting a report judgment. Compare the inventory to public fact rows while keeping internal keys in the authored evidence. Independently determine selector sets and shortest positive paths with the rule-local masks, then compare diagnostic multiset, channels and original pointers and locations. A bounded model may enumerate simple prefixes and a final positive edge. Retain the current owned-only precondition of the legacy linked checks. Use a separate finite route and the existing neutral Inspection seam for cases outside that precondition. Fixture vocabulary and recognizers stay test-only. Real compiler provenance, qualified projection, recheck, process and installation claims each require their owning routes.
- Open: The working finite reference is `contracts/json/oracle/reachability.dart`. Fixture representation and integration with eligible linked cases may vary within the existing test boundary.
- Basis: R-001, R-003, R-004, R-005, R-007, E-002, E-007, E-025, E-034, E-037
- Depends on: D-005
- Contract targets: `negative_proof_fixture`, `acceptance`, `evidence`, `verification`, `durable_impact`, `unit_family`
- Rationale: The expectation can expose simultaneous removal of a fact and its finding, which an oracle that trusts report facts alone cannot detect.

## Impact Register

### I-001 — Product requirements
- Action: update
- Surface: `docs/spec/requirements.md` check behavior
- Required by: D-001, D-003, D-005
- Resulting authority: R-001, R-002, R-003, R-004, R-005, R-006
- Contract requirement: Specify the opt-in outcome, positive proof, warning and completeness behavior and the terminal dependency scope.

### I-002 — Architecture and graph lifetime
- Action: update
- Surface: `docs/spec/architecture.md` Plan and Inspection ownership
- Required by: D-002, D-003, D-004, D-005
- Resulting authority: D-002, D-003, D-004, D-005
- Contract requirement: Describe the existing owners, shared same-owner pairs, work bounds and the F to G handoff.

### I-003 — Policy and diagnostic semantics
- Action: update
- Surface: `contracts/json/decision.md` policy, proof and status semantics
- Required by: D-001, D-002, D-004, D-005, D-006
- Resulting authority: D-001, D-002, D-004, D-005, D-006
- Contract requirement: Specify admitted selectors, exception identity and pointers, deterministic proof ranking, channels, status and finite evidence scope in the existing versions.

### I-004 — Parsed policy shape
- Action: update
- Surface: `contracts/json/policy.schema.json` optional root key and its closed nested shapes
- Required by: D-001, D-002
- Resulting authority: D-001, D-002
- Contract requirement: Add the opt-in parsed shape while preserving the existing required root fields and shared literal path pattern. Keep semantic admission with Plan.

### I-005 — Qualified fact interpretation
- Action: update
- Surface: `contracts/assignment/design.md` qualified Stage F projection
- Required by: D-003, D-004, D-005
- Resulting authority: D-003, D-004, D-005
- Contract requirement: Specify which original facts support the new projection and when the graph ends. Preserve the existing code-cycle eligibility and independent recheck contract.

### I-006 — Acceptance authority
- Action: update
- Surface: `docs/spec/acceptance.md` reachability evidence families
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Define the independent Plan, graph, qualification, freshness, compiler and process acceptance routes with the limits in the Assurance Register.

### I-007 — Executable Plan policy
- Action: update
- Surface: The Plan admission and policy owners in S-010 through S-014
- Required by: D-001, D-002
- Resulting authority: D-001, D-002
- Contract requirement: Implement the admitted model and selector behavior at the existing Plan boundaries. The authored policy remains the source of rule instances.

### I-008 — Executable Inspection projection
- Action: update
- Surface: The terminal fact pass and graph owners in S-015 and S-016
- Required by: D-003, D-004, D-005
- Resulting authority: D-003, D-004, D-005
- Contract requirement: Wire qualified facts into the shared projection, preserve cycle and access behavior and produce positive proof before recheck.

### I-009 — Executable import guardrail
- Action: update
- Surface: `test/module_structure_test.dart` exact production reach and capability rules
- Required by: D-003
- Resulting authority: R-007, D-003
- Contract requirement: Classify the new common Inspection leaves as Assessment and limit any required encoding capability to its actual consumer.

### I-010 — Finite reachability reference
- Action: create
- Surface: The finite reachability reference under `contracts/json/oracle/`
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Add the independent comparison using authored input. Keep verification reference data outside production.

### I-011 — Bundle receipt
- Action: update
- Surface: `contracts/manifest.json` coverage, hashes and revision metadata
- Required by: R-008
- Resulting authority: R-008
- Contract requirement: Refresh the receipt after the normative contract and reference files have their final bytes. Advance applicable design and artifact revisions while retaining the policy and public version fields.

### I-012 — User opt-in guidance
- Action: update
- Surface: `README.md` current-source policy guidance
- Required by: D-001, D-005
- Resulting authority: R-002, R-004, R-005, R-008
- Contract requirement: Show a usable named rule and explain the upgrade prerequisite, the scope of an exact exception and the report behavior. Link to I-003.

### I-013 — Unreleased behavior entry
- Action: update
- Surface: `CHANGELOG.md` Unreleased section
- Required by: D-001, D-005
- Resulting authority: R-001, R-004, R-005, R-008
- Contract requirement: Record the opt-in finding, warning and upgrade behavior against the current-source result.

### I-014 — Linked contract consumer
- Action: update
- Surface: `contracts/json/oracle/linked.dart` diagnostic comparison boundary
- Required by: D-006
- Resulting authority: D-006
- Contract requirement: Admit reachability comparisons for eligible finite cases with an independent inventory. Preserve the legacy owned-source precondition and ordinary comparison behavior.

### I-015 — Executable warning and status publication
- Action: update
- Surface: `lib/src/inspection/inspection.dart` projection and completion boundary
- Required by: D-005
- Resulting authority: D-005
- Contract requirement: Retain positive findings and admit unmatched-exception warnings only after the existing completeness predicate.

## Assurance Register

### A-001 — Policy admission and generation isolation
- Verifies: R-002, R-008, D-001/owner, D-001/policy, D-001/recognition, D-001/compatibility, I-007
- Claim: Plan admits exactly the defined opt-in configuration and its references without eager acquisition, and the admitted values stay bound to the accepted Plan generation.
- Failure: Malformed, wrong-kind or unknown selectors, malformed exact exceptions or out-of-bound paths yield a usable Plan, incorrect pointer or adapter admission. An older policy or an already-admitted Plan changes meaning.
- Oracle: Independently classify authored accepted and rejected policies across the closed shape, token, path, reference and normalized duplicate domains. Observe Plan publication, original pointers, later mutation of caller values and policy bytes, and whether actual adapter acquisition begins. Also observe policy-only queries and matched omitted and empty policies.
- Proxy risk: Parsed JSON shape acceptance cannot prove semantic references, pointers, pre-acquisition refusal or immutable ownership.
- Evidence constraints: Exercise actual YAML Plan admission and parsed-data shape checks separately. Use an independently supplied expectation for normalized identities and pointers and observe the common acquisition boundary.
- Architecture seam: Plan load and the bound common check entry.

### A-002 — Endpoint selection and real file connections
- Verifies: R-001, R-003, D-002/policy, D-002/source_of_truth
- Claim: The configured sets select the intended canonical endpoints and yield a verdict only for an actual file chain.
- Failure: Module adjacency fabricates a chain, a subsystem omits a deep child, glob crosses a forbidden boundary, or an unowned or out-of-corpus file gains hidden ownership or synthetic outgoing edges.
- Oracle: Supply independently expected source and target sets over exact paths, prefixes, zero and multiple glob segments, literal normalization, nested subsystems, unowned and excluded or outside-scope identities. Compare check proof and finding absence against the authored actual edges, including a split service and a connected control with all direct permissions granted.
- Proxy risk: Matching modules or seeing expected file counts can pass while the chain is false.
- Evidence constraints: Use positive and negative endpoint controls and separate data from the production path matcher. Include bound alternate vocabulary and a canonical local target outside the acquired corpus as a terminal path match.
- Architecture seam: Plan selectors consumed through common Inspection.

### A-003 — Fact qualification and owner boundaries
- Verifies: R-007, D-003/owner, D-003/source_of_truth
- Claim: The common graph consumes only D-003's qualified source evidence and stays within Assessment's dependency boundary.
- Failure: A withheld, reverse, unresolved or fabricated edge participates, an independently permitted forward fact is dropped, or an adapter or Plan is given a report-policy responsibility.
- Oracle: Map independently authored original facts and conflicts to expected admitted edges and findings. Observe the actual common check before and after separately exercising raw conflicts, repeated endpoint disagreement, ambiguous partial context evidence, cross-project edges, conditional arms, reverse membership and direct access denial.
- Proxy risk: Final JSON validity or a happy-path cycle cannot prove fact qualification or production dependency direction.
- Evidence constraints: Observe both a would-be forbidden path withheld by qualification and an independent positive path that must survive.
- Architecture seam: Common Assessment qualification and the repository's production module boundary.

### A-004 — Shortest proof and edge exceptions
- Verifies: R-004, R-005, D-004/policy
- Claim: Each finding is the selected shortest positive path of its own unmasked graph and unmatched pairs follow D-005.
- Failure: A suppressed edge persists, a second rule is suppressed, an unmasked alternative disappears, an empty path is reported or arrival order changes the selected witness.
- Oracle: Compare the actual proof with independent shortest-path expectations on direct, longer alternative, tie, disconnected, overlapping source and target, real self-edge and cyclic inputs. Use exact exceptions and permutations of facts, and include existing-but-unreachable and missing exception pairs.
- Proxy risk: Correct severity or path length can conceal a wrong transition, tied witness or other rule's lost verdict.
- Evidence constraints: Compare the witness endpoints and original evidence on every transition, including two different URI targets with one named key and a scoped exception that matches only one.
- Architecture seam: Common Inspection checked against an independent finite graph and exact diagnostics.

### A-005 — Graph work and existing cycle behavior
- Verifies: D-004/state_data, D-004/order, I-008
- Claim: The execution follows D-004's work and lifetime bounds and preserves current cycle outputs in every opt-in combination.
- Failure: Reachability work runs while disabled, pairs or facts are copied on the dual opt-in path, expensive selector work repeats per incoming edge, or graph state survives projection or changes cycle meaning.
- Oracle: Observe actual admission visits, indexed pairs, selector applications, live scratch, relevant I/O and release across disabled, either-enabled, dual-enabled, sparse, dense, wide and deep inputs. Compare actual old access and cycle diagnostics against independently expected original pairs and spans. Observe the terminal projection interval through replay and a second invocation.
- Proxy risk: Elapsed time, unchanged counts or measuring only emitted witnesses can conceal duplicated retention and work displaced into another phase.
- Evidence constraints: Temporary direct measurement must distinguish facts, unique pairs, live graph, per-rule scratch and per-vertex selector work. Keep instrumentation outside production policy. Exercise each opt-in combination and attempts to use graph state after projection.
- Architecture seam: Terminal Assessment and the independent replay boundary.

### A-006 — Positive findings and complete-only warnings
- Verifies: D-005/owner, D-005/order, D-005/temporal, I-015
- Claim: Final report channels reflect the proof and the completeness of the whole invocation.
- Failure: An unmatched exception warns during an incomplete run, a known violation disappears, or an inconclusive search yields success after a late failure.
- Oracle: In otherwise matched checks observe positive and empty searches with eligible absent exceptions under complete, initial partial and independently late mutation, recheck-failure and cancellation conditions. Observe the boundary before recheck and the final report, including qualified proof retention, actual replay outcome, complete flag, status and precisely attributable warning.
- Proxy risk: A synthetic status flag or an early analysis predicate cannot show that a late error suppresses warnings.
- Evidence constraints: Use actual observed input revalidation or a permitted failure at that seam. Compare to a complete control using the same qualified graph. The positive witness must survive when only completeness is lost.
- Architecture seam: Inspection's terminal projection, independent recheck and finalized report.

### A-007 — Real compiler identity and spans
- Verifies: R-003, R-005
- Claim: Real Dart routes yield evidence for the exact canonical local and proved named target and original directive ranges.
- Failure: A spelling supplies an invented key, a local lookalike becomes an external target, a legitimate named terminal is missed, or a directive span is inaccurate.
- Oracle: Prepare real Dart and Flutter cases with actual local import and export chains, conditional branches, aliases, proof of a hosted package, and proved SDK-library and Flutter targets. Compare actual check evidence and original text coordinates to authored source and independently known origin. Include lookalike local and unresolved negative controls.
- Proxy risk: An alternate adapter or a finite key proves no real compiler or provenance behavior.
- Evidence constraints: Use prepared pinned toolchains and report only exercised origin, compiler and host cases. Independently identify real compiler targets and the original branch ranges.
- Architecture seam: Existing real-project Inspection check and the Dart binding.

### A-008 — Public check transport and compatibility
- Verifies: D-005/compatibility
- Claim: Existing JSON2 transport and exit precedence publish the new outcomes with the agreed per-edge proof.
- Failure: A finding or warning is placed in the wrong channel, proof is lost, output shape or framing drifts, or a requested route has the wrong OS exit.
- Oracle: Capture the existing CLI seam and separately invoke the real compiled command on authored negative, clean with warning, mixed incomplete and inactive policies. Compare one complete JSON line, independent exact result fields and proof, stderr, analysis status and actual exit. Test the installed command separately when claiming installation acceptance.
- Proxy risk: In-process exit mapping or schema validation cannot certify framing, an OS exit or the installed launcher.
- Evidence constraints: Keep captured CLI, actual compiled, installed and host-specific evidence separately attributable. Compare the primary anchor and each edge's source range against an independent expectation.
- Architecture seam: Existing CLI run, report writer and executable routes.

### A-009 — Negative controls and fixture quarantine
- Verifies: D-006/negative_proof_fixture, I-010
- Claim: The finite reference exposes false verdicts and coherent loss of input evidence without fixture behavior entering production.
- Failure: A report drops a fact and its finding together, changes an endpoint, key, range, pointer or diagnostic channel, or introduces fixture recognition in production and still passes the relevant comparison.
- Oracle: Against a separate authored inventory and independent finite expectations, admit the correct report and reject each corruption, including a non-witness occurrence removed from inventory. Verify the production binding refuses alternate fixture configuration before acquisition and check the production direction boundary for fixture consumers.
- Proxy risk: Schema-valid reports, a reference that reuses the production matcher or a positive case alone cannot establish independent judgment.
- Evidence constraints: Keep expected typed keys outside serialized facts. Compare actual report rows to the pinned inventory, independently verify the selected verdict, and maintain the legacy owned-source guard on its own route.
- Architecture seam: Finite contract comparator and existing common versus production binding boundary.

### A-010 — Product specification transition
- Verifies: I-001
- Claim: The durable requirements state the approved product behavior and scope.
- Failure: A product requirement omits a requested case or promises dependency traversal beyond the first named target.
- Oracle: Reconcile the resulting requirements against R-001 through R-006 and the independently exercised outcomes in A-002, A-004 and A-006.
- Proxy risk: Presence of the policy key in prose does not establish the complete product contract.
- Evidence constraints: Compare the current owner directly, including its existing check status and direct access descriptions.
- Architecture seam: Product requirements authority.

### A-011 — Architecture specification transition
- Verifies: I-002
- Claim: The owner and lifetime documentation accurately describes the implemented boundaries and work.
- Failure: The document assigns policy to the adapter or describes a different lifetime or duplicate adjacency rule.
- Oracle: Compare the changed owner text to D-002 through D-005, then correlate it with production dependency and lifetime observations from A-003 and A-005.
- Proxy risk: A file list alone cannot prove authority or lifetime.
- Evidence constraints: Verify ownership, reused state, acquisition order and unchanged direction separately.
- Architecture seam: Architecture specification and Assessment's qualified projection.

### A-012 — Machine contract transition
- Verifies: I-003
- Claim: The normative machine semantics match the admitted rule and exact public findings.
- Failure: A consumer derives a different accepted shape, exception identity, proof or status from the contract.
- Oracle: Compare the normative contract directly to D-001, D-002, D-004, D-005 and D-006 and to the independently observed admission, proof and transport domains in A-001, A-004, A-006 and A-008.
- Proxy risk: The unchanged field schema cannot certify explanation, pointers, tie handling or exit precedence.
- Evidence constraints: Use explicit input/output examples that can be checked against the actual command. Keep versions tied to their existing owners.
- Architecture seam: Machine policy and result contract.

### A-013 — Parsed policy schema transition
- Verifies: I-004
- Claim: The parsed schema accepts the agreed shape and preserves the old literal path and root shapes.
- Failure: The schema disagrees with the shape owner or admits a wildcard into existing literal fields.
- Oracle: Apply the amended schema to a separately authored accepted and rejected parsed-policy set covering new and unchanged root and path fields. Compare the explicit shape outcomes with runtime shape admission, separating semantic checks.
- Proxy risk: Equality of field names cannot ensure equivalent nested shape or literal path behavior.
- Evidence constraints: Observe real schema validation and runtime admission separately. Use old, omitted, enabled and malformed cases.
- Architecture seam: Parsed policy schema and runtime shape admission.

### A-014 — Assignment contract transition
- Verifies: I-005
- Claim: The qualified dependency contract states exactly the eligible fact model and its relation to cycles and replay.
- Failure: The amended authority permits incompatible source evidence, weakens cycle eligibility or misstates replay precedence.
- Oracle: Reconcile the amended Stage F authority with D-003 through D-005 and the actual qualified and late outcomes in A-003, A-005 and A-006.
- Proxy risk: The fact schema can allow a row even when it is ineligible for a reachability proof.
- Evidence constraints: Include disjoint cycle and reachability cases, qualified terminal targets and independent late recheck cases.
- Architecture seam: Assignment and qualified direct fact contract.

### A-015 — Acceptance specification transition
- Verifies: I-006
- Claim: The durable acceptance matrix specifies the independent evidence boundary for each supported route.
- Failure: The acceptance authority substitutes finite, captured or proxy results for real compiler, process or installation outcomes.
- Oracle: Map each documented acceptance requirement to the direct observation and evidence limitations in A-001 through A-009, then check that the measured results are attributed only to their executed routes.
- Proxy risk: Test names or a green aggregate do not establish which case ran or which boundary it proved.
- Evidence constraints: Require separate finite, neutral, real compiler, captured CLI and actual process observations when claiming those outcomes.
- Architecture seam: Acceptance specification.

### A-016 — Bundle receipt transition
- Verifies: I-011
- Claim: The receipt accounts for the exact final contract files and appropriate version and revision values.
- Failure: A missing or changed byte is accepted by a stale receipt or a version is incremented to mask receipt drift.
- Oracle: Compare the amended file inventory and independent digest observations to the final receipt and check version and revision metadata against the policy and wire authorities.
- Proxy risk: Reading the manifest alone does not prove its file coverage or digests.
- Evidence constraints: Evaluate the final bundle after contract and reference updates. Receipt verification establishes recorded inventory and bytes only.
- Architecture seam: Contract bundle receipt.

### A-017 — Current-source opt-in guidance
- Verifies: I-012
- Claim: The README gives a working example and the correct upgrade and result expectations.
- Failure: Following the documented example yields invalid policy, a different proof or unexpected warning or exit.
- Oracle: Use the documented configuration with an independently described source graph and compare observed policy admission, status and proof to the linked machine contract and the stated upgrade prerequisite.
- Proxy risk: A syntactically plausible snippet can reference a nonexistent owner or demonstrate a different reachability outcome.
- Evidence constraints: Use the stated build context and appropriate owner declarations. Compare actual documented behavior to the applicable measured route.
- Architecture seam: Current-source user guidance.

### A-018 — Release note transition
- Verifies: I-013
- Claim: The Unreleased note accurately identifies the new opt-in behavior.
- Failure: It claims unconditional enforcement, release availability or a different compatibility or status rule.
- Oracle: Compare the final Unreleased wording with R-001, R-004, R-005 and R-008 and the independently observed active and inactive cases of A-008.
- Proxy risk: Mentioning the feature name alone can conceal an incorrect rollout or status claim.
- Evidence constraints: Verify only current-source behavior and keep any published version claim tied to actual release evidence.
- Architecture seam: Unreleased changelog.

### A-019 — Linked comparator scope and routing
- Verifies: I-014
- Claim: The existing linked entry compares reachability findings only through its declared evidence scope and preserves its legacy verdict domain.
- Failure: A reachability finding is accepted outside its appropriate channel or without the required input, or a legacy owned-source check changes meaning.
- Oracle: Compare accepted and rejected linked outcomes for identical fixture inputs with and without the reachability inventory. Include a legacy owned-source case, a deliberate owned-source precondition violation and misplaced reachability diagnostics. Compare each rejection with an independently specified expected route.
- Proxy risk: The standalone reference alone cannot verify which linked inputs and diagnostic channels reach it.
- Evidence constraints: Separate linked rejection and the standalone finite or common Inspection cases beyond the linked domain.
- Architecture seam: Existing linked contract comparator.

### A-020 — Production import and capability boundaries
- Verifies: D-003/dependency, I-009
- Claim: Common reachability uses the existing Assessment dependency family and only its needed encoding capability.
- Failure: A production adapter reaches policy assessment, a common leaf reaches concrete analyzer or IO, or the new capability is broader than the real rendering consumer.
- Oracle: Observe the actual admitted production dependency graph across the policy, Assessment, adapter and CLI boundaries. Compare with the repository's independently owned direction rules and check refusal of a concrete forbidden reach or extra capability.
- Proxy risk: Seeing the new files listed in the guardrail does not prove permitted and prohibited dependency directions.
- Evidence constraints: Use the existing production module verifier and an independently expected negative direction or capability control.
- Architecture seam: Repository production module boundary.

## Stop Conditions

### H-001 — A fact cannot establish a canonical endpoint
- Trigger: Current qualified evidence cannot identify a required local endpoint or proved named dependency through the existing neutral fact boundary, or cross-context qualification creates an unsupported chain claim.
- Invalidates: D-003, D-004, A-002, A-003, A-007
- Resolution requires: Re-enter architecture with the exact evidence gap and its compatibility and scope implications before changing acquisition, qualification or path identity.

### H-002 — Shared projection exceeds the approved lifecycle
- Trigger: Required results need a second graph, repeated qualification, extra native acquisition, state retained through replay or a material increase outside D-004's work bounds.
- Invalidates: D-004, D-005, A-005, A-006
- Resolution requires: Reopen the affected ownership and cost decision with direct evidence before moving work across stages or adding state.

### H-003 — Public or package graph scope changes
- Trigger: A consumer requires structured per-edge fields outside JSON2's current shape, a new policy dialect, or traversal beyond a terminal third-party or SDK target.
- Invalidates: D-001, D-003, D-005, I-003, A-008
- Resolution requires: Obtain a new product and compatibility decision with its own fact and verification boundary.

## Contract Interface

- Profile: `BEHAVIOR_CHANGE`
- Obligations: `SOURCE_OF_TRUTH_SINGULARITY`, `TEMPORAL_SURFACE_CLOSURE`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`
- ADR Impact: none
- Sources: S-001, S-002, S-003, S-004, S-005, S-006, S-007, S-008, S-009, S-010, S-011, S-012, S-013, S-014, S-015, S-016, S-017, S-018, S-019, S-020, S-021, S-022, S-023, S-024, S-025, S-026, S-027, S-028
- Requirements: R-001, R-002, R-003, R-004, R-005, R-006, R-007, R-008
- Commitments: D-001, D-002, D-003, D-004, D-005, D-006
- Assurance: A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020
- Impacts: I-001, I-002, I-003, I-004, I-005, I-006, I-007, I-008, I-009, I-010, I-011, I-012, I-013, I-014, I-015
- Stops: H-001, H-002, H-003

## Diagrams

None: D-003 through D-005 identify the producer, projection, graph lifetime and the distinct publication point for complete-only warnings.

## Readiness Matrix

### Architecture Closure

| Concern | Status | Support refs |
| --- | --- | --- |
| owner | closed | D-001, D-003, D-005 |
| in_scope | closed | D-001 |
| out_of_scope | closed | D-003 |
| source_of_truth | closed | D-002, D-003 |
| compatibility | closed | D-001, D-005 |
| order | closed | D-004, D-005 |
| policy | closed | D-001, D-002, D-004 |
| dependency | closed | D-003 |
| state_data | closed | D-004 |
| migration_retirement | not_applicable | R-008, E-015, E-038 |
| temporal | closed | D-005 |
| atomicity | not_applicable | E-028, E-033, R-008 |
| negative_proof_fixture | closed | D-006 |
| recognition | closed | D-001 |

### Gate Closure

| Gate | Status | Support refs |
| --- | --- | --- |
| Owner-Level Fix | pass | D-001, D-003, D-005, A-001, A-003, A-006, E-005, E-024, E-028 |
| Ownership | pass | D-001, D-003, D-005, A-001, A-003, A-006 |
| Source-Of-Truth Singularity | pass | D-002, D-003, A-002, A-003 |
| Source-Truth Minimality | pass | D-002, D-003, A-002, A-003, E-005, E-030 |
| Boundary-Owned Policy | pass | D-001, D-002, D-004, A-001, A-002, A-004 |
| Dependency Direction | pass | D-003, A-020 |
| Outcome-Proof Fit | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020 |
| Verification | pass | A-001, A-002, A-003, A-004, A-005, A-006, A-007, A-008, A-009, A-010, A-011, A-012, A-013, A-014, A-015, A-016, A-017, A-018, A-019, A-020 |
| Future Pressure | pass | P-001, P-002 |
| Handoff Consumability | pass | CONTRACT, H-001, H-002, H-003 |
| Negative Proof And Fixture Quarantine | pass | D-006, A-009 |
| State/Data Ownership | pass | D-004, A-005 |
| Sequenced Migration And Retirement | not_applicable | R-008, E-015, E-038 |
| Temporal Surface Closure | pass | D-005, A-006 |
| All-Or-Nothing Failure Boundary | not_applicable | E-028, E-033, R-008 |
| Bounded Recognition Scope | pass | D-001, A-001 |

## Open Blockers

None
