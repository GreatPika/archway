# Archway Dart-only implementation contract

The CLI accepts version 2 policies and defaults to JSON2 for ordinary results,
early failures and initialization, with JSON2 export diagnostics. Only validate
and check additionally accept explicit `--format text` for human-readable
operational results on stdout, sharing status, diagnostics and exits with JSON.
Usage errors remain JSON; help/version and Mermaid export stay separate. The
[transport contract](json/decision.md#transport-and-versioning) owns the exact
boundary; policy/public versions remain unchanged. The existing schemas/reference
accept only schema_version 2. Both allows modes require nullable rule_pointer.
Root modules have null parent_id and empty ancestor_ids. Strict JSON
consumers must update before upgrading the CLI or retain the previous pinned
release. Policy and package release versions are independent of the response
version. There is one writer, with no compatibility flag or automatic policy
migration. Version 2 requires subsystems, with optional module/subsystem parents.
only modules own files and permissions. Optional local layers partition immediate
children and constrain direct grants by first-to-later/equal LCA branch rank;
file access additionally needs exact public membership. No grants are inherited.
The zero-operand subsystem command returns the complete ID-sorted catalogue
with responsibility, nullable parent_id and total. A flat policy returns an empty list.
One optional ID returns complete ancestry, typed immediate children and declared
ordered layers (null when absent), with members sorted by ID. Unknown/module IDs
return UNKNOWN_SUBSYSTEM_ID/error2/null payload. Extra operands, path and
pagination options are usage errors before effects. Initialization creates a version 2
policy with an empty subsystem list. Current sources require tag-free YAML under the
[parser rules](json/decision.md#policy-shape-and-parser-rules). The immutable
published release is unchanged. Experimental current-source optional
[policy examples](json/decision.md#policy-examples) pin hypothetical
exact-file, package and SDK-library permissions in validate/check before acquisition. Queries/export only
admit their exclusive target shape. Named facets are hypothetical independent
inputs without resolution proof; unknown asserted priority reasons are unevaluable. Failed assertions use existing invalid_policy/2 diagnostics;
upgrade before adding `examples`, since older loaders reject it. TypeScript project declarations are unsupported.
Optional package and SDK-library allow/deny rules plus exclusive package-to-module assignments extend the existing [policy/check semantics](json/decision.md#external-dependency-use-rules) without changing dialect versions, JSON2 or query projections. Upgrade the CLI before opting in; older binaries reject the key. [Package provenance](compatibility/package-provenance.md#internal-semantic-identity) owns proof-bound internal names. Plan/Inspection owner tests cover owner-before-deny-before-allow and assignment without grants; captured CLI and existing real check process routes establish their respective behavior; finite linked fixtures use explicit name inputs and cannot certify physical origin or process execution. Explicit selected-package [declaration rules](json/decision.md#selected-package-declaration-rules) add independent raw dependencies/dev_dependencies/dependency_overrides name checks before SDK preparation, with active overrides selecting both raw manifest files without changing source counts or origin classification. Real declaration tests cover explicit bindings, strict whole-document failure, independent findings, inactive read controls and SDK-owned observation replay; finite names cannot certify acquisition, and captured/actual process routes retain their separate transport claims. Upgrade before opting into overrides; companion occurrences now retain their actual files, independent failures and confirmed optional-absence evidence; main dependencies/dev_dependencies required lists and optional static module owners are admitted with exact first pointers and scope-aware ownership. Only complete native main-name scans prove required absence; invalid Pub keys retain independent unknowns, and failed/skipped scans never imply absence. Central declarations add exact logical placement across every explicitly registered root, including registration-only bindings and both raw files. Allowed references need static roles; actual eligible MAIN identities reconcile physical roles before coverage without suppressing independent findings. Unregistered manifests and source use permissions remain separate. Complete native section source:path/roots/entrypoint constraints inspect actual local packages and share the existing file permission engine from a resolved declaration-owner ID. Source-first acquisition releases parse state before yields; demanded routes retain typed validity, actual MAIN/entry identity and independent rechecks, with project-local compact name reuse only after each fresh route read. Path-only roles come from actual demands, not registration probes. Principal placement/name/source/root/name/entry/access and conditional unknowns preserve existing local codes and truthful counts. Module entrypoints now admit exact qualified package:/dart: keys with specifier and target allow/deny roles. Owner/name denials remain principal; literal comparisons use exact nonempty decoded strings without normalization and add no native reads. Actual compiler aliases, exports and conditional arms establish literal/key independence with local/unresolved controls; finite correct/wrong verdict and attribution challenges remain separate from AOT/probe delivery. Package targets compare the successful canonical packageUri-relative file,
including Flutter SDK packages; custom namespaces, physical aliases and public-to-
private symlinks remain distinct from exact literal spelling. Requested native
files requiring portable/NFC rewriting make only the facet unavailable. All actual
compatible proved peers must agree before wire dedup and coverage; empty target
allow is known without synthetic unknown and retains agreed exact deny precedence.
One shared immutable capture view and short facets add no native reads or long-pair
cache. Independent finite occurrence-scoped file/null facts and wrong/omitted
verdict, pointer and attribution challenges do not certify native proof; actual
prepared source and process owners retain that role. Ordinary SDK target files are
relative to the verified SDK root (`lib/io/io.dart`), while Flutter embedder files
are relative to the selected embedder library (`ui/ui.dart`). Ordinary mappings
preserve the raw prefix key and full public URI; embedder mappings preserve the
full successful lookup key without grammar filtering. Both use the same selective
capture and target verdict, without another mapping or native read. Version 2 policies accept any selection of these three sections; actual manifests cover independent section verdicts, isolated section/entry faults and one decode per selected logical document, shared by active main-manifest sections. The existing [prepared Flutter route](../docs/implementation/dart-check.md#prepared-flutter) separately exercises selected SDK-package and exact embedder-key permissions; bounded mapping substitutions certify only their mapping/recovery seam.

The [public machine contract](json/decision.md#transport-and-versioning) governs
the current tool-version metadata. Private helper delivery/protocol is removed.

| Concern | Normative source | Verification |
| --- | --- | --- |
| CLI, JSON, init, policy, public entrypoints | `json/decision.md`, `json/*.schema.json` | `json/validate_contract.dart`, finite conformance tests in [`test/contracts`](../test/contracts) |
| Project/context assignment | `assignment/design.md` | `assignment/assignment_reference.dart`, assignment tests |
| Runtime, platforms, paths | `compatibility/decisions.md` | lexical/path reference and actual platform tests |
| Standard Dart installation | `compatibility/delivery.md` | actual Git install/update/uninstall and installed command tests |
| Package provenance | `compatibility/package-provenance.md` | genuine prepared Dart/Flutter fixtures |
| Re-exports, conditional URIs and parts | `entrypoints/language-notes.md` | language acceptance scenarios and real Dart tests |

From the repository root, prepare dependencies with `dart pub get`, then run
`dart run contracts/run_tests.dart`. The runner checks file coverage and SHA-256
against `manifest.json`, then uses normal recursive Dart test discovery in
`test/contracts`. To verify only the bundle receipt without running tests, use
`dart run contracts/run_tests.dart --manifest-only`. CI verifies the receipt
first, then exercises conformance through normal full-source test discovery.
Regenerate the receipt inventory after bundle amendments; retain policy/public
version metadata and advance artifact/design revisions appropriately.

The local `$defs.versions` in `json/public-result.schema.json` is the version-shape
authority. When it changes, manually synchronize the independently usable local
projection in `json/export-diagnostics.schema.json` in the same change. The named
`standalone export versions match canonical public versions` test in
`test/contracts/public_contract_test.dart` compares both exact local bindings and
the complete definitions using the suite's already parsed schema maps. It neither
loads another schema nor changes either map. Refresh the byte receipt only after
schema, response fixture and normative-text changes are final. Manifest-only mode
checks inventory and bytes; it does not run that structural parity check.

After changing `$defs.path.pattern` or `$defs.namedExceptionUri.allOf` in the
policy schema, regenerate Plan's checked-in Dart patterns from the repository root with
`dart run tool/validation/generate_policy_path_pattern.dart`. The existing
JSON schema conformance suite checks the expressions and the exact derivative
bytes without writing. A valid bundle receipt alone does not prove freshness.

Schemas define structure; normative text defines semantic constraints, ordering,
identity, arithmetic and ownership. Finite fixtures are not proof of real analyzer,
CLI, filesystem or installed-platform acceptance. Some neutral policy/path/edge
fixtures use `.ts` names or generic historical fact kinds: they protect portable
semantics, not support for TypeScript analysis. Dart-only context fixtures describe
the current implementation. Read [acceptance](../docs/spec/acceptance.md) for the
additional measured gates. Missing/unknown results must never be reported as zero
failures or passed platform coverage.

The aggregate runner hashes the acceptance-scenario JSON files; it does not execute
every scenario in `compatibility/adversarial-cases.json`,
`compatibility/observation-acceptance.json` or `entrypoints/language-acceptance.json`.
Their verification references identify separate runtime tests where available.
`test/dart_acceptance_examples_test.dart` checks the language inventory and executes
exactly the `dart-public-without-allows` and `dart-private-sameowner` source examples
through prepared Dart inspection. Other rows remain specifications unless their
corresponding integration or platform tests have actually run.
