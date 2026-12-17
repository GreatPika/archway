# Compatibility and paths

## Execution and analysis compatibility

- [pubspec.yaml](../../pubspec.yaml) sets the execution range and exact analyzer pin.
- Require a stable numeric three-component analysis SDK version without suffixes.
  Bound SDK, package and file language versions by both that SDK and the pinned
  analyzer's `ExperimentStatus.currentVersion`. Admit 2.12–2.19 and 3.0 onward
  within those bounds. A file override cannot exceed its package version.
  Unknown capability or incompatible versions make affected analysis incomplete.
- Support ordinary Dart packages and multiple roots with prepared package_config
  formatVersion 2. Reject TypeScript projects. Experimental flags, custom SDKs,
  Bazel/GN and custom resolver plugins are unsupported.
- Flutter additionally requires matching stable Flutter and embedded Dart
  metadata, readable SDK libraries and summary, and resolvable Flutter mappings.
  Record the Flutter version, revision and SDK manifest hash. Missing cache or
  generated inputs leave affected analysis incomplete. Never run the Flutter
  CLI, dependency installation, generators or analyzer plugins during inspection.
  Select Flutter's embedded Dart bin on PATH. Windows requires the embedded
  route. Missing internal SDK sources can leave named-part discovery incomplete.

See [assignment](../assignment/design.md#corpus-and-assignment) for file
selection and [delivery](delivery.md) for installation.

## Lexical paths

Resolve the existing native `--root` directory once, following its own link.
For policy and query paths use the [portable normalization and matching rules](lexical_reference.dart)
and [boundary tests](../../test/contracts/lexical_reference_test.dart) on every host.
Preserve case and literal percent escapes. Never probe planned paths. A literal
backslash in a POSIX filename is unrepresentable and leaves inspection incomplete.

Normalize before overlap checks. Merge redundant paths within one owner and
reject overlap between owners even for future files. Exclusions take precedence.
Invalid policy paths give `invalid_policy`, invalid positional paths `usage_error`.

## Physical paths and identity

- Follow [corpus traversal rules](../assignment/design.md#algorithm-and-evidence).
  Report reached in-scope symlinks, junctions and reparse aliases at their
  lexical paths as incomplete. Never infer a visit to an unreached segment.
- Compare canonical root and target by segments. Require exact directory-entry
  spelling after NFC. Case mismatch makes inspection incomplete. Distinct case
  entries and hardlink paths retain separate owners. NFC collisions or resolver
  aliases require a single compatible identity and owner.
- Outside corpus traversal, allow prepared package aliases to ordinary files.
  Keep the specifier, logical path, hops and canonical target. Apply
  [provenance](package-provenance.md#supported-joins) before location checks.
  Owner or status disagreement leaves coverage incomplete. Preserve known violations.
- Each input retains its original native absolute acquisition route and admitted canonical endpoint, or safely expanded terminal-absence endpoint. Recheck every original route and old hop independently. Use [input identity](../json/public-contract.md#input-identity-and-determinism) for reporting.
- Cycles, unreadable links, escapes during traversal, changing inputs and
  unconfirmed identities leave inspection incomplete. Revalidation assumes
  an ordinary working copy (`atomic_snapshot: false`). Use SDK-decoded names
  and link text. Reject uninterpretable links and disagreement between traced
  and canonical routes. Concurrent path replacement is outside this guarantee.

### Native routes and absence

Windows normalizes dot segments before following links in each route and
expanded target. POSIX expands links first. Require a directory for every
continuation, including POSIX dot segments. Preserve original native spellings,
completed hops and the first failing prefix and kind.

Confirm terminal absence only through a traversable parent and a readable
inventory excluding the name. Dangling aliases and unconfirmed notFound fail
acquisition. Analyzer negative probes may report false for a proved failed
prefix. Never invent a deep endpoint or relax direct reads. Recheck prefix,
route, failure mode and old hops independently, even when new links bypass
the prefix. Report changes at baseline locations. Uncertain proof stays unknown.

## Runtime preflight

CLI uses direct spawn with argv, without a shell. Look up an external runtime through PATH once and pin its absolute executable; reject cwd/empty PATH entries and repo-local executable substitutions. An explicitly invoked Archway installation may reside inside the repository under delivery.md; this does not authorize repo-local external runtimes. Do not execute repository wrappers, npm scripts, hooks, or project plugins. Clear NODE_OPTIONS, NODE_PATH, and loader/preload influence before version checking and runtime execution. Analyze user code as data.

Within five seconds require zero exit, closed stdin and EOF on both output
streams. Allow up to 65,536 bytes per stream and combined, inclusive.
Apply [failure precedence](../json/public-contract.md#diagnostic-baseline-and-validation-boundary).
Require readable SDK version metadata and libraries. Use the embedded analyzer.
Missing or incompatible runtimes leave affected analysis incomplete. Preserve
independent evidence. Never fall back, download or install. Allow two seconds
for cleanup after timeout or cancellation. Report unconfirmed termination and
block further launches.
