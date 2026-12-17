# Archway public machine contract

[Policy](policy.schema.json) · [Results](public-result.schema.json) · [Export diagnostics](export-diagnostics.schema.json)

## CLI grammar

```text
archway [--root ROOT] COMMAND [OPTIONS] [OPERANDS]

init [--template dart] [--dry-run]
validate [--policy PATH] [--format text]
owner [--policy PATH] PATH
node [--policy PATH] [--limit N] [--offset N]
node [--policy PATH] ID
node [--policy PATH] --path PATH
subsystem [ID] [--policy PATH]
allows [--policy PATH] FROM_ID TO_ID
allows [--policy PATH] --paths FROM TO
check [--policy PATH] [--format text]
export [--policy PATH] --format mermaid|html [--explorer-dictionary PATH] [--out PATH [--overwrite]]
```

Use each option once. Single values accept `--name=value`. The `--` delimiter ends option parsing.
`--root` can follow the command. The default is `architecture.yaml` without parent lookup.
Help and version print text and exit 0 without loading policy. Usage errors stay JSON.

## Exact status/exit mapping

```text
Policy version: 3
JSON schema version: 3

ok: 0
negative: 1
invalid_policy: 2
incomplete: 2
error: 2
usage_error: 64
```

Policy and response versions evolve independently. Require exact integers and version incompatible changes.
Return one UTF-8 JSON object plus LF on stdout by default. Keep nulls and empty arrays.
Only export sends JSON diagnostics to stderr, with the document on stdout or in `--out`.

Reject usage errors before side effects. Access failures, unknown IDs and init conflicts give `error`.
Follow policy links to a regular file. Type or read failures give `POLICY_READ_FAILED` without a hash.
Invalid policy stops inspection. Before publication, `POLICY_LOAD_CANCELLED` gives `error`.
Keep only a fully acquired hash and start no queries, adapters or writes. During inspection,
`INSPECTION_CANCELLED` gives `incomplete`. Settle issued work and retain proved findings.
Incompleteness outranks violations. Keep check findings and policy warnings out of duplicate envelope diagnostics.
Validate and check warn `EMPTY_PLAN` exactly when both projects and nodes are empty.
Unmatched paths, denied or undetermined permissions and complete checks with violations give `negative`.
Warnings never change status. See [query cases](../../test/query_cli_test.dart) and [cancellation](../../test/policy_loading_cancellation_test.dart).

## Writes

[Init](../../test/bootstrap_test.dart) preflights both names case-insensitively in ASCII, including dangling links.
Dry-run returns planned contents even on conflict. Create exclusively. Never auto-delete.
Report `partial` when any creation remains or absence is uncertain. Otherwise a failed write is `rolled_back`.

[Export](../../test/catalogue_export_test.dart) renders before writing. Reject linked routes and nonregular targets.
Overwrite only after proving the target differs from the policy and dictionary. Concurrent replacement
and interrupted writes have no atomicity guarantee. Escape user data. Local links resolve from the HTML directory.

HTML accepts a UTF-8 [dictionary](../../lib/src/cli/explorer_dictionary.dart) with exactly `version` (1), `locale` and `entries`.
Match the [English keys](../../tool/explorer/src/english_dictionary.js), entry kinds and placeholders.
Plural entries require `other`. Missing keys use English.

## Policy shape and parser rules

Apply [YAML admission](../../lib/src/plan/policy_yaml.dart), schema checks and [portable path rules](../compatibility/decisions.md#lexical-paths)
before semantic checks. Preserve original pointers. Check IDs, parents, cycles and layer membership
before grants. At the lowest common ancestor the source branch must rank no later than the target.
Layers grant nothing. Check grants before ownership overlaps, public membership and [examples](../../test/plan/policy_examples_test.dart).
Only validate and check evaluate examples, before reference probes. Unknown ownership cannot prove denial.

## Named direct dependency bans

Queries work without source reads. For exact file pairs, unknown ownership gives `undetermined`.
Otherwise the first matching ban wins. ID queries skip bans. Ordinary access allows the same owner,
then requires a direct grant and, for files, public visibility. Grants never propagate.
Inspection reports every matching ban alongside ordinary denials, including path matches on unowned files.
See [permission decisions](oracle/policy.dart) and [direct selectors](../../lib/src/plan/direct_dependency_rules.dart).

## External dependency use rules

Check [package ownership](../../test/contracts/external_dependencies_contract_test.dart), then the module's key rule,
[canonical file](../compatibility/package-provenance.md#dependency-identity) and literal decoded specifier.
Exact deny precedes allow. Omitted allow is open. Empty allow denies even without file evidence.
Missing evidence affects only dependent decisions. Keep independent denials.

## Selected package declaration rules

Registration, [manifest roles](../../test/inspection/declaration_roles_test.dart), declaration rights and source access are independent.
Select [raw declarations](../../test/dart_declarations_test.dart) before SDK work. Retain overridden occurrences.
Central placement precedes section deny, then allow. Required names need complete main-section evidence
to prove absence. A nonmapping section is unknown for declarations but empty for structural presence.
For [local paths](../../test/dart_package_constraints_test.dart) check source, physical root, name, entry and access in order.

## Structural rules

[Structure](../../test/inspection/structure_integration_test.dart) leaves grants and the [source corpus](../assignment/design.md#corpus-and-assignment)
unchanged. One witness survives unrelated gaps. Absence needs complete relevant evidence.
[Discovery](../../test/inspection/discovery_test.dart) probes do not authorize descent. [Membership](../../test/inspection/membership_test.dart)
requires a unique package even under nesting. Exact special claims precede ordinary [placement](../../test/inspection/placement_test.dart).
Only a unique match satisfies occupancy. For [path bans](../../test/inspection/forbidden_paths_test.dart), a proved branch wins
over uncertain peers. Apply [required file checks](../../test/inspection/required_files_test.dart) only at active, proved addresses.

## Cycles and reachability

Declared cycles warn. Observed module cycles violate policy even when all grants allow access.
File cycles within a module are opt-in. Report one [cycle](oracle/dependency_cycles.dart) per cyclic component.
Use [qualified edges](../assignment/design.md#qualified-module-dependency-projection). `except_from` removes starts only.
`ignore_edges` masks directed pairs per rule. Warn on unused pairs only after complete analysis and replay.
Choose one shortest positive-length [witness](oracle/reachability.dart) per violated rule.
Break ties by the full reverse vertex sequence, local before named, then path or key and full URI.

## Input identity and determinism

Hash exact file bytes with SHA-256, including malformed policy bytes. Hash inventories as compact
UTF-8 JSON of sorted immediate `[name, kind]` pairs. Preserve proved absence and original native routes.
[Replay](../../test/input_mutations_test.dart) every original input, inventory and alias hop independently.
A failed replay leaves `rechecked` false. Report late changes at baseline locations without reassignment.

Sort inputs by kind/location, paths by normalized spelling, catalogues and contexts by ID,
candidates by project/context, facts by source/range/kind/specifier/target and diagnostics by
path/range/code/pointer/project/message. Null sorts first. Deduplicate exact values within channels only.

## Cross-project observation conflicts

Choose baselines in policy and corpus order, then project ID and observation order. Before deduplication,
[conflicts](../../test/observations_test.dart) in kind, presence, digest or alias destination invalidate every dependent
project including the baseline supplier. Preserve descriptors, actual candidates and independent findings.
Later agreement cannot repair a conflict. Reconcile remaining evidence by directive occurrence and operand
ordinal. Withhold disputed endpoints. Missing peers never veto proof.

[Assignment](../assignment/design.md#algorithm-and-evidence) and extraction progress are separate.
Count complete and partial files as analyzed. Conflicted projects are partial even without attempts.
Otherwise wholly unproved admission fails. A close failure preserves file coverage but prevents completion.
A complete report requires full traversal, assignment, extraction, successful close and unchanged replay.

## Diagnostic baseline and validation boundary

Keep unknowns, tool errors, violations and warnings separate. Preserve project, RFC 6901 pointer,
severity and ordered hints. Never execute hints. Use 1-based UTF-16 ranges with exclusive ends.
Directive spans must be nonempty. For unrepresentable or external inputs leave path and range null.
Never expose credentials, source, raw exceptions or environment data. Diagnostics add no probes.

[Runtime preflight](../compatibility/decisions.md#runtime-preflight) preserves the first failure. Simultaneous stream overflow
outranks combined overflow. Report cleanup uncertainty separately. [Admission](../../test/inspection/adapter_boundary_test.dart)
retains typed causes plus one summary per affected project and stage. Generic-only failures keep their own detail.
