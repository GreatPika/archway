# Changelog

## Unreleased

- Add experimental opt-in version 2 `examples` for hypothetical exact-file, package
  and SDK-library permissions. Validate and check compare all rows before acquisition; known
  mismatches and unknown ownership reject the policy with original YAML row,
  expected/actual evidence and exit 2 in default JSON2 or explicit text. Denied
  expectations may pin an exact reason. Queries/export admit shape without
  assertion comparison; omitted/empty examples add no row work. Upgrade the
  executable before adding the key: older loaders reject it. Planned files need
  not exist; named inputs declare independent exact decoded literals and
  namespace-relative target files without resolution proof. Missing reached facets
  and unknown asserted priority reasons are unevaluable; known independent denial
  still satisfies a bare denied expectation. Actual-use semantics are unchanged.

- Add opt-in version 2 `forbidden_reachability` rules for confirmed direct or
  indirect file chains, structural/path selectors and terminal package/SDK
  dependencies, with exact directed exceptions scoped to one rule. Omission or
  `{}` keeps these bans off. Complete violations exit 1 with the original-edge
  proof; incomplete analysis retains known violations, exits 2 and withholds
  unused-exception warnings. Complete warning-only results remain ok/0.
  Upgrade the executable before adding the key; older loaders reject it.
  This is current-source behavior with the existing JSON2 response fields.

- Make `check` fail on confirmed code dependency cycles between modules, even
  when every access is allowed. Each cyclic component reports a real closed
  module chain and all original edge locations. Declared `allows` cycles remain
  warnings; incomplete analysis retains known cycle findings and exits 2.
  Opt into same-module file cycles with the version 2 root Boolean
  `intra_module_file_cycles: true`; omission and false keep this rule off.
  Upgrade the executable before adding the key; older loaders reject it.

- Require policy version 2 with a subsystem list. `archway init` generates
  a flat version 2 policy with `subsystems: []`. Use
  `archway subsystem` for the catalogue and `archway subsystem ID` for a
  subsystem's ancestry, immediate children and local layers. The published
  v0.2.0 preview does not have these commands.
- Emit JSON schema 2 for ordinary responses, including early failures and init,
  and for export diagnostics. The
  response schema version is independent of the policy and package versions.
  Update strict consumers to handle JSON2 before upgrading, or stay pinned to
  v0.2.0 for JSON1. See [policy and JSON response versions](README.md#policy-and-json-response-versions).
- Finalize the initial unpublished JSON2 version metadata by omitting dormant
  Node/TypeScript placeholders. Published v0.2.0 JSON1 remains unchanged; future
  incompatible published shapes still require a response schema increment.
- Admit prepared stable Dart SDK patches by identity and language capability
  instead of an exact-version list. The package manifest owns CLI execution
  requirements; the selected SDK and locked analyzer jointly bound SDK,
  prepared-package and file language admission. Unknown language capability
  remains incomplete through the existing failure paths. This does not certify
  future SDKs or unexecuted platforms; published tags retain their historical
  compatibility.
- Require tag-free YAML. Every explicit tag,
  including nonspecific `!`, core/custom/verbatim tags, and every `%TAG`
  directive now returns `POLICY_PARSE_ERROR` / `invalid_policy` / exit 2.
  Ordinary quoted/block strings containing tag-looking text, comments and
  `%YAML 1.2` directives retain their meaning. Parsed policy shapes and public
  JSON2 are unchanged by this syntax change.
- Migrate manually by removing tag directives and writing ordinary collections
  and numbers; quote values whose intended type is string (`!!str 123` becomes
  `"123"`, `!!int 1` becomes `1`, and `!!seq []` becomes `[]`). Blind tag stripping
  can change types. There is no automatic stripping or coercion. This change
  applies to unreleased sources; the immutable published `v0.2.0` tag is unchanged.

- Reject portable path components named `COM¹`, `COM²`, `COM³`, `LPT¹`, `LPT²`
  or `LPT³`, regardless of case or extension. If a project uses one of these
  names, rename that component (for example, `COM¹.dart` to
  `serial-port-1.dart`) and update its imports, policy paths and CLI arguments.
  The published v0.2.0 preview is unchanged.

## 0.2.0

Dart-only executable preview, installed from the immutable `v0.2.0` Git tag
with Dart SDK 3.13.3 or 3.14.0. Distribution remains through Git, not pub.dev.
Policy and public JSON schema versions remain 1.

- Remove the old Archway build hook, C/FFI filesystem bridges and native assets.
  The Dart SDK owns compilation and the complete installed application bundle;
  moving an individual executable out of that bundle is not supported.
- Use `dart:io` for filesystem operations. Existing outputs require explicit
  overwrite; stable links and nonregular output entries are refused before
  opening. File creation, checks and opening are separate operations.
- Retire raw OS link-byte fidelity, handle-relative no-follow writes and custom
  process-tree cleanup. Operations assume an ordinary working copy and do not
  protect against concurrent path replacement or promise an atomic snapshot.
- Leave files created by a failed init in place and report residual paths for
  manual recovery. `rolled_back` means no created path remains, not automatic
  removal. Existing policies and public JSON layouts need no migration; users
  relying on the previous filesystem guarantees must account for this change.
- Support Dart 3.14.0 alongside 3.13.3 with pinned analyzer 14.7.0, and retain
  complete-value report deduplication and directive provenance improvements.
- Classify existing export targets before attempting creation, including
  dangling links, with consistent conflict diagnostics on supported hosts.
- Verify installed root Git identity and version from SDK bundle metadata;
  exercise the original candidate commit through install/update/reinstall and
  uninstall, with installation sources unavailable during command checks.

Automated checks cover the declared Linux, macOS and Windows CI runners and
report actual hosts, cases and fixture skips. Prepared Flutter acceptance is
reported separately. There is no additional manual OS/filesystem release matrix.

## 0.1.0

Initial preview, published at the immutable `v0.1.0` Git tag. It shipped an
Archway build hook and bundled native filesystem bridges, unlike 0.2.0.

- Declare module ownership, public files and explicit direct dependencies in a
  version 1 architecture policy.
- Validate policies, query ownership and permissions, inspect prepared Dart
  projects, and export declared dependencies as Mermaid.
- Initialize architecture.yaml and ARCHITECTURE.md.
- Install the SDK-built executable package using Dart SDK 3.13.3.

Historical platform results for this revision do not establish acceptance of
0.2.0. The old tag remains unchanged.
