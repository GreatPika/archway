# Dart filesystem operations and physical paths

Archway uses `dart:io` for filesystem operations. The private
[PhysicalPaths](../../lib/src/io/physical_paths.dart) owner traces link targets
and canonical paths; [file output](../../lib/src/io/file_output.dart) validates
regular files and owns UTF-8 writes, flush and close.

## Supported working-copy model

Checks assume an ordinary working copy. `FileSystemEntity.type` without following
links checks stable entries; `Link.target` supplies the SDK's decoded target text;
`resolveSymbolicLinks` supplies canonical paths. These observations do not prove
raw OS name/link-byte fidelity or form a filesystem transaction.

Plan checks the selected policy target with `FileSystemEntity.type` while
following links before reading bytes. Only a regular file target is admitted, so
regular-file aliases remain supported. Missing, nonregular and inaccessible
targets, including metadata or read failures, return `POLICY_READ_FAILED` with
error/2 and no policy hash. The type check and byte read are separate
observations; concurrent replacement is outside the supported working-copy
model.

Cancellation delivered during the type, byte-read or local contract-reference
wait ends the logical Plan load with `POLICY_LOAD_CANCELLED`, error/2 and no Plan.
The policy hash is null before complete bytes have been accepted by the read
wait; once accepted, their exact-byte hash survives later cancellation. This
does not cancel an already-issued SDK request at the OS boundary. The loader
starts no later filesystem operation after observing cancellation.

Output checks and opening are separate operations. `File.create(exclusive: true)`
reserves a new path, followed by a separate open for writing. An existing export
needs explicit overwrite; intermediate links/non-directories and final links or
nonregular entries are rejected before opening. Only an explicit overwrite of an
existing ordinary output resolves the selected policy route once, checks that the
resolved target is an ordinary file and performs at most one native same-file
comparison before passing the output to the in-place writer. See the
[export decision](../../contracts/json/decision.md#export-has-a-separate-transport) for refusal semantics
and working-copy limits.

Init checks both fixed names, including ASCII-case variants and dangling links,
before writes. After failure it leaves created paths in place, reports residuals
and requires manual recovery. The legacy `rolled_back` outcome means no created
path remains, including failure before creation; it does not promise deletion.

## Physical observations

Dart Pub owner search uses a strict manifest existence admission owned by
`DartResources`, separate from analyzer's optional marker availability probes.
Only the current operation's terminal absence, successful parent traversal and
complete readable parent inventory excluding the exact basename permit searching
an enclosing owner. Listing/search refusal, a hidden listed terminal, late
inventory failure or a native false following recorded presence remain attributed
`File.exists` failures. Restoring access before independent replay cannot erase
the original refusal; a later lookup acquires fresh evidence. Compatible pending
missing lookups may share only the complete sealed operation under the
[architecture's scope and lifetime](../spec/architecture.md); individual native
qualification never answers absence or records a speculative inventory.

- Literal `exclude` skips subtrees before following scope prefixes. A basename
  cutoff uses the no-follow directory kind from the existing parent inventory
  when the walk reaches it. Included source links are refused and leave
  traversal incomplete.
- Source and opt-in package-discovery requests share one root-to-child async
  progression with independent masks and exclusions. A current directory
  inventory locally admits the exact next segment of every pending boundary;
  shared prefixes are not pre-admitted in separate walks. Actual child kind,
  original route, endpoint and typed absence proofs remain separate native work.
  An exact-file source scope grants no descendant rights. Discovery cannot add
  source files or repair a failed narrow boundary through a broad success.
  A source failure at or before admission retains each original scope path,
  including directory intent, in its diagnostic. Descendant failures inside an
  admitted scope use the actual child path. Completion gaps still qualify the
  actual failed logical prefix independently of diagnostic attribution.
  Capture the issuing read, listing, metadata/kind or route/canonical stage before
  its refusal loses the actual attempted resource or verified failed component.
  Keep only detached safe reason and recovery values, preserving the original
  exception and stack for callers. Otherwise indistinct content-read failure uses
  `INPUT_READ_FAILED`; a failed read never proves absence. Source and search-only
  gaps remain separate and qualify only their dependent claims. A genuine
  directory-kind witness survives listing failure without an inventory/hash.
- Inspect MAIN and configured source-root obligations before child ordering.
  Freeze selected bindings' exact expected MAIN/root endpoint purposes before
  traversal, independently of broad search bounds/exclusions. These purposes
  authorize only prefix/endpoint proof. They cannot descend for search or sources,
  and their compact provenance cannot repair the bounded observed candidate set.
  Candidate detection requires regular no-follow MAIN plus any existing exact
  configured endpoint, including file/link/supported-special roots. Nested roots require their
  actual endpoint. Expected roots are checked even when detection fails.
  A stable regular-file or confirmed-missing prefix can prove an impossible
  continuation through an actual private negative-route observation; do not
  substitute an ENOTDIR result or parent inventory for typed proof. A forbidden
  link retains a known invalid-kind negative and hidden-domain uncertainty.
- Structural present kind-only witnesses claim no bytes or public content row.
  Reuse the current full source/inventory proof when it already supplies the
  necessary child kind and route. Otherwise bracket every actual component
  no-follow and independently resolve real endpoints. Stop at a forbidden link
  before `readLink` or target work, without fabricating its canonical endpoint.
  Allowed root/outer aliases keep their actual independent hop witnesses.
  Structural typed absence retains its public absent resolution baseline and
  fresh readable-parent proof. Its explicit no-follow mode survives project
  copies and replay, including when a former missing/prefix endpoint becomes a
  link. Existing ordinary native alias-enabled observations retain their rights.
- Active exact required-file rows use one transient logical-target group after
  existing source/native inputs join and handles retire. Reuse adequate proof
  only on that same original no-follow route, preserving its admitted root and
  link rights; canonical aliases cannot substitute. New targets use existing
  kind-only or typed-absence acquisition, with no bytes for present extensionless
  files. A failed continuation independently acquires its actual prefix and
  refused original route. Parent inventories never create target absence.
  Repeated rows share target/owner work while retaining separate pointers. Probes
  add no sources, ownership or compiler contexts; physical presence cannot fill
  scope-hidden/unreadable C evidence. Delivered cancellation stops further
  optional issuance, preserves completed prefix/target facts, and leaves final
  every-original/every-hop replay mandatory. New raw qualifications refresh the
  shared affected-path view and the pure conditional relation once; unchanged
  inputs retain the original relation without repeating the C join.
  Keep compact refusal detail separately from the unchanged proof map for an
  actually attempted target. A failed metadata component is reported under each
  affected original rule path, project and pointer in the existing unknown branch;
  absent and known invalid-kind/route proofs keep their original verdicts.
  A skipped cancelled probe has no refusal detail. Diagnostic capture issues no
  extra component probe, content read or retry.
- Dart target and package-library endpoints come from their own completed
  provider admissions, under [architecture](../spec/architecture.md). Required-kind
  projection adds no native sample. Library existence keeps the native predicate,
  failed-prefix fallback and existence-error boundary; all library inventories and
  children remain checked before physical containment. Independent selected-root,
  compiler/manifest agreement and final replay cannot borrow this receipt.
- Corpus content reads and independent content replay select native synchronous
  operations only within the sampling and scheduling limits owned by
  [architecture](../spec/architecture.md). They require a plain alias-free route,
  no active I/O override or canonical observation callback, a fresh no-follow
  regular kind and an independently sampled eligible size. Other sizes, aliases
  and observed operations retain asynchronous acquisition. Late kind and route
  checks and canonical brackets still precede reads; known nonregular entries
  are never opened. Initial policy observation keeps its existing transport.
  Event delivery before optional corpus file acquisition is followed by a new
  cancellation check. Started work settles. Replay yields without abandoning
  mandatory work, and asynchronous inventories retain ordered child validation
  with bounded event-delivery opportunities.
- The sole observation ledger compares known route/kind facets and optional
  content proof. Hash-less kind evidence can agree with richer content; later
  contradictory content still conflicts with every supplier. Affected original
  routes include rows without project IDs and gate structural claims before
  coverage. Keep every acquired original and old hop for fresh independent
  replay after handle retirement, continuing after earlier replay failures.
  Directory entries expire at their visit; compact immutable completion facts
  preserve finished children through cancelled parents, never infer completion
  from an empty unknown array, and retain each request's exclusions/gaps.
- POSIX backslashes remain literal until portability validation. NFC/case
  ambiguity cannot choose an owner. Hardlinks remain distinct paths.
- Extraction-only recording equality follows the bounds and lifetime owned by
  [architecture](../spec/architecture.md). A directory hit still completes the
  current no-follow listing and every child validation; compare exact native
  directory spelling and ordered full child path/kind pairs before reusing its
  digest. Fresh observer evidence survives. Mismatches hash normally; failures
  and excess bypass retention. The bounded ordinary-journal shortcut runs after
  acquisition and never bypasses capture, aliases, refusals or conflicts. Both
  derived stores are empty before extraction and released on every extraction
  exit before retirement and independent replay; they supply no filesystem facts.
- Missing or duplicate decoded inventory names fail before traversal. Exact
  distinctions between malformed raw names are outside the SDK text boundary.
- For Inspection inputs, ordered link-hop witnesses precede canonicalization,
  including intermediate routes and absent child probes. On Windows, `dart:io`
  normalizes dot segments before following links; the shared trace applies that
  order to the original route and each expanded link target. On POSIX, links
  expand before following dot segments. The trace retains the current component
  kind through recursive link expansion and outer continuation: every remaining
  component requires a real directory, including `.` and `..` on POSIX. A
  missing or non-directory intermediate raises `InvalidIntermediate` with
  completed hops, the first failing prefix/kind and any confirmed missing-parent
  inventory. Replay retains caller-supplied original native routes. Corpus
  routes built from repository path components use native separators. Corpus
  route comparisons fold equivalent Windows separators while preserving case,
  Unicode spelling, dot segments and lexical aliases.
- Plain absolute ASCII POSIX paths can reuse lexical segments and cumulative
  prefixes within one Pub classification under the limits and ownership in
  [architecture](../spec/architecture.md). The same conservative I/O predicate
  permits direct file URI projection only for unreserved spelling without dot
  segments or repeated separators. Escaped, Unicode, backslash, relative and
  other uncertain spelling retains native URI handling. Reuse never supplies
  a native kind or an expanded link target: the root and each prefix are sampled
  afresh, links return to recursive native traversal, and missing-parent proof
  and the file-read route remain unchanged. Scoped arguments prevent callbacks
  and replay from inheriting the table; classification exit clears it on both
  success and failure.
- A `TerminalAbsent` trace requires a missing actual terminal and a readable
  inventory of its traced parent that does not contain the terminal name. A
  native parent-dot lookup must also confirm directory traversal: a readable
  directory without search permission cannot establish terminal absence.
  Dangling aliases are refused. An unreadable/indeterminate parent or a listed
  name with native `notFound` raises `UnconfirmedAbsence`, preserving completed
  hops and the failing prefix instead of recording absence. Both acquisition
  transports require this typed terminal evidence before publishing an absent
  observation. A refused analyzer read supplies its existing no-follow terminal
  sample to the trace without reacquiring that leaf; recursive targets retain
  their own native queries. Analyzer negative existence queries can return the
  native `false` after an invalid continuation. The shared resource owner first
  acquires the actual first failed prefix (regular file, confirmed absence, or
  supported native-kind refusal) and a compact private negative-route fact
  referencing that observation. The latter retains the original refused route,
  failure mode and completed hops, without copying prefix content/hash or
  inventing a full endpoint/alias. Only stable acquired proof exposes typed
  `InvalidIntermediate`; unavailable or unstable proof is operational unknown.
  Prefix content replays through its own row; the negative route and every old
  hop replay independently, detecting a new hop bypassing an unchanged prefix.
  Changes are attributed to the actual original failed-prefix baseline. Warm
  supplier copies preserve this mode. Optional probes use the same admission
  without repeating prefix acquisition; unresolved link targets and unconfirmed
  absence still fail the query, and direct acquisition/reads remain refused.
- Demanded local declarations use this same resource owner for original actual
  and permitted root routes, regular MAIN bytes/canonical identity, and entry
  files. One native walk expands the original parent route and retains its
  literal terminal component before final-alias expansion. The shared synchronous
  transaction reads that normalized parent/leaf route once through analyzer,
  retaining its own exception/device safeguards and the original leaf name.
  Type-before-open and original-route/canonical evidence use the same acquisition;
  supplied bytes are not reacquired, and failed content reads are never retried for
  evidence. Error paths retain the original requested route and incoming analyzer
  exception stacks; the derived read route ends with the synchronous transaction. Strict data-invalid target facts are distinct from
  inaccessible, unconfirmed, unexpected or unstable acquisition. Portable entry
  admission compares the actual canonical file without backslash or Unicode
  renaming, before Plan ownership. Project-local semantic name memo reuse never
  omits an actual route read, root/role proof or final independent replay.
- Confirmed FIFO/Unix-domain socket refusal keeps a private native-kind witness
  inside the same observation ledger: original route, actual kind/canonical
  endpoint and completed hops, without a content read or fabricated input hash.
  One actual endpoint-parent inventory is public; lossless aliases remain public
  separately. The witness joins raw observed/canonical/hop conflict admission,
  warm supplier copies and final independent full-route/kind replay plus every
  old-hop check. Replacement by regular/directory/absence or alias retarget marks
  the original/baseline leaf changed without opening its new endpoint. Unstable,
  inaccessible or unconfirmed evidence cannot create a known refusal.
- Conflicting route observations invalidate affected discovery/facts; stable
  distinct routes to the same target are allowed. Independently known violations
  survive changed-input reporting.
- Both acquisition transports retain the original native absolute route as an
  immutable replay fact. Present entries retain their admitted canonical
  endpoint; confirmed terminal absence retains its actual safely expanded
  endpoint in the same baseline slot. Warm SDK copying preserves these facts
  while reattributing the supplier. Observed URIs preserve dot segments and are
  only output/conflict keys; final replay never reconstructs a route from them.
- A valid accepted policy whose ordinary normalized physical baseline fails
  retains its already established kind/digest privately for the same mandatory
  original-route replay. It supplies no canonical input row, alias or physical
  conflict claim. That replay compares only accepted kind/content, so a stable
  alias cannot appear changed solely because its first canonicalization failed.
  Successful physical baselines and later standalone hop refusals retain their
  real identities. Pre-Plan and unbaselined raw-dot routes keep their existing
  behavior and issue no additional diagnostic acquisition.
- Every original route and every completed old hop is independently rechecked,
  even after another failure. This detects newly introduced links as well as old
  link retargets and absent-target appearance. Inputs and aliases retain baseline
  endpoints. For meaningful raw-dot changes, the shared location projection also
  uses that baseline in `changed_inputs` and `INPUT_CHANGED`; an outside baseline
  has an absolute endpoint URI and no invented repository diagnostic path.
  Normalized legacy changed aliases retain their observed-location convention;
  their external `canonical_file_uri` is an absolute normalized observed URI,
  not necessarily a realpath. See the
  [identity contract](../../contracts/json/decision.md#input-identity-and-determinism).
  Revalidation covers an observation window, with `atomic_snapshot` false.
  Native declared/lock/workspace folder routes and raw embedder file mappings
  preserve joined native text through the resource observe/append/alias
  transaction. Their owners admit the required kind and consume the acquired
  canonical fact without a second full observation. Genuine URI metadata retains
  URI resolution semantics; canonical and normalized hop URIs are decoded only
  as admitted facts, never as original native replay routes.

For CLI root selection, native resolution runs first on the original path so the
CLI can distinguish missing targets from operational failures. After native
resolution succeeds, Archway still traces the original route before admitting
the resolved directory. Admission errors are returned before policy reads or
command effects. Admission does not establish access to the directory contents;
failures during later filesystem operations retain their command diagnostics.

Dart resource reads reject stable nonregular entries before synchronous opening.
Physical containment or package spelling alone never proves external package
origin; use the [Dart origin guide](dart-check.md).

## Verification

Use a stable Dart SDK satisfying the package manifest and prepared dependencies;
analysis additionally requires the [language capability boundary](dart-check.md).
Record the actual SDK and host. The source suite exercises
ordinary links, case/NFC ambiguity, input changes, init conflicts/residuals and
export behavior. Installed process suites exercise the actual executable and
public streams, init, linked-policy reads, check and file export through the
SDK-managed installation. No C compiler, FFI fixtures or native build preparation
is needed.

For fixtures that call `Inspection.check` directly, create the repository under
a resolved temporary directory and derive filesystem overrides from that same
root. A symlink in `TMPDIR` then leaves the repository paths and fault
injection paths aligned.

Automated CI runs filesystem and installed-process checks on Linux, macOS and
Windows. Record actual runner hosts and executed cases, with failures and fixture
skips reported separately. See the [CI guide](../../tool/ci/README.md) for fixture
preparation and limits.

Named entry-file facets project only already proved canonical namespace/target
paths through native relative text. They add no filesystem observation, alias
transaction or replay path. Portable/NFC equality is admission of that optional
short facet, never permission to rename a native file or weaken its base origin.
Literal percent/hash and case stay exact; POSIX backslash and NFD requiring
rewriting leave the requested facet unavailable. Original input ledgers and
independent rechecks continue unchanged. Ordinary SDK proof uses the verified SDK
root as its namespace; Flutter embedder proof uses the selected embedder library.
Both reuse successful canonical target proof without another observation or
route. The ordinary mapping check admits regularity and canonical identity in
one shared native record transaction. See [Dart proof](dart-check.md#prepared-pub-origins).
