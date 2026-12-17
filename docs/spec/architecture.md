# Archway architecture

## Four modules

The CLI is the sole public interface. See [contracts](../../contracts/README.md)
for behavior and the [ADR catalog](../adr/README.md) for rationale.

| Owner | Responsibility | Entry point |
| --- | --- | --- |
| CLI | Select the Dart binding, admit arguments, compose commands and render completed results | [CLI.run](../../lib/src/cli/cli.dart) |
| Plan | Load and validate policy, publish an immutable model and decide permissions | [loadPlan](../../lib/src/plan/policy_loader.dart), [Plan](../../lib/src/plan/plan.dart) |
| Inspection | Collect evidence, assign files, assess reliable facts, recheck inputs and produce the report | [Inspection.check](../../lib/src/inspection/inspection.dart) |
| Bootstrap | Create the two starter files exclusively and account for conflicts and residual paths | [Bootstrap.initialize](../../lib/src/bootstrap/bootstrap.dart) |

## Internal libraries

`bin/archway.dart` enters through CLI composition only. Libraries under
`lib` never import the executable. Each handwritten source is a separate
Dart library with explicit acyclic imports and exports. No handwritten
`part` directives, shared model bucket or imports back into orchestration.
Keep types with their owner. Dart parts in inspected projects remain supported.

Keep the four owners. Introduce an adapter registry, cross-language base class,
generic service layer or public embedding API only when a second implementation
demonstrates a concrete need.

- CLI calls Plan, Inspection and Bootstrap. Only CLI selects the concrete
  [Dart binding](../../lib/src/inspection/dart_adapter.dart). It supplies the
  same immutable project format to policy queries and checks. The format owns
  extensions, manifest name, declaration roles, capabilities and native vocabulary.
- Plan has no Inspection or analyzer dependency. The model cannot import
  the loader, admission, YAML or filesystem I/O. Its loader owns I/O. Admitted
  values and predicates are pure. Inspection uses those predicates directly.
- Common Inspection cannot reach the concrete binding, Dart format or analyzer,
  even indirectly. Adapter operations can consume configuration, lexical values
  and evidence primitives, but cannot reach policy loading or evaluation,
  Assessment or Report. Context code cannot prepare SDKs or launch processes.
  Process code cannot acquire analyzer objects.
- The Dart adapter owns native decoding, package and SDK evidence, and compiler
  handles. Assessment receives immutable facts and uncertainty without native
  handles, I/O or URI interpretation. The observation ledger stays outside both
  Assessment and adapter acquisition.
- Bootstrap runs independently of Inspection. Shared [filesystem operations](../../lib/src/io/)
  depend only on Dart and own physical tracing and regular-file output. CLI
  owns export policy. Bootstrap owns initialization and manual recovery outcomes.

## Checking Archway

The [root policy](../../architecture.yaml) owns production paths, cross-module
entry points, grants, required files, callbacks, cycles and named reachability
rules. The executable and shared I/O have separate nodes alongside the four
modules. Public files here are internal entry points for other modules.

After `dart pub get --enforce-lockfile`, run these from the repository root:

```sh
dart run bin/archway.dart check --format text
dart test test/self_check_test.dart
dart run bin/archway.dart export --format html --out .dart_tool/architecture.html --overwrite
```

The optional HTML export shows declared permissions. The [self-check](../../test/self_check_test.dart)
runs the checkout's CLI against the root policy. Inspection checks independent
libraries, canonical namespace URIs and self-dependencies during ordinary fact
collection. The policy restricts external imports by module, entry point and
exact source. It requires a direct CLI dependency on the Dart adapter and
requires every analyzer user to be reachable from that adapter. The
`common-direction` rule isolates common code from Dart internals.

For a boundary change, inspect the affected consumers, update the owning rule
and exercise the affected [test interface](#existing-test-interfaces).

## Execution flows

### Policy and output

CLI admits syntax before effects. Plan loads the selected bytes once and keeps
their hash and original policy pointers. Its cancellation observer spans policy
type, byte and local contract-reference waits. Release each wake callback on
completion or exit. A cancelled load starts no further work. Already issued
SDK requests may finish, and accepted bytes retain their hash.

Use `owner`, `node`, `subsystem` and `allows` to query declarations, including
future paths. They require no analysis SDK. Plan owns the single permission
predicate and denial pointer used by queries, inspection, declaration entry
access and policy examples. Only validate and check evaluate examples, after
base admission and before local reference probes. Example assertions use the
same predicates with hypothetical inputs. Discard rows and scratch after
admission. Plan retains no example state. Only policy admission constructs
the validated model. It uses [generated path patterns](../../contracts/README.md#updating-contracts)
without loading the schema or generator at runtime. Declaration access uses an
admitted owner ID without manufacturing a source file.

CLI renders the declared projection for Mermaid. HTML export takes the same
validated Plan, using its subsystem details and declared module edges. The
[explorer](../../tool/explorer/) renders this projection. Its compressed Dart
template is checked in for standalone AOT delivery.
After changing the UI, run `npm ci --ignore-scripts`, `npm run build` and
`npm test` in that directory. The build test checks the generated bytes and
CI tests the UI separately from Dart installation.

CLI selects text or JSON before
serialization. The check text view belongs to Report and exists only while
rendering. A lazy failed-coverage index and one ordered unknown pass group
assignment consequences without altering rows, inferring causes from prose or
recomputing completeness. Neither the default JSON route nor policy failures
build that view. See [command semantics](../../contracts/json/public-contract.md).

### Inspection

Follow the [assignment sequence](../../contracts/assignment/design.md#algorithm-and-evidence).
Invalid policy stops inspection. After Plan publication, Inspection owns
cancellation and preserves completed evidence.

1. Enumerate the independent source corpus once, even with no projects. Share
   traversal with bounded discovery while retaining separate exclusions,
   completed children and gaps per purpose. An exact probe grants no descent.
   On cancellation skip copying or sorting unused children.
2. Open the inert binding once after enumeration, only for declared projects.
   Run the before-project callback immediately before each dispatch.
   Acquire selected declarations before SDK work. Complete original context
   admissions before extraction. Freeze one logical candidate view and assign
   each file once. Extract from eligible original sessions, including compatible
   repeats. Assignment never filters out reliable evidence from an ambiguous file.
3. Settle issued work. Await one close for each returned collection, detach
   handles even on failure and attempt every remaining close. Merge observations
   before assessing repeated suppliers. Exclude raw conflicts before qualifying
   endpoints, ownership roles or dependent coverage.
4. Evaluate surviving facts through Plan, retain independent violations and
   project actual progress. Build [cycle and reachability graphs](../../contracts/assignment/design.md#qualified-module-dependency-projection)
   during the same visit. Release graphs before final replay.
5. Reobserve every original route and old hop independently, including after
   cancellation or earlier failure. Finalize completeness and unused-exception
   warnings only after replay. A late change never triggers reassignment.

[Plan's direct dependency index](../../lib/src/plan/direct_dependency_rules.dart)
supplies the first proved ban to file queries and examples. Assessment reports
every match during its qualified fact visit.

### Structural checks

Use one immutable package membership relation over acquired sources, all
competing roots and known gaps. Keep logical bindings distinct from physical
directory and manifest identities. A nearest root cannot resolve ambiguity.
A missing witness requires complete evidence for the relevant domain.

Conditional required files use that relation before probing. Only active rows
probe exact targets, grouped by address with separate original pointers.
Reuse adequate same-route proofs. Recompute the relation and affected-path
projection once only if probes grow raw qualification sets. Probes cannot
create corpus membership, compiler contexts, grants or ownership.

Share source and owner indexes across placement, occupancy and forbidden paths.
Preserve original owns entries through normalization. Qualify source placement
before checking forbidden paths against sources, main manifests and coverage.
A known match survives an unrelated gap. Placement and path-only rules add
no traversal or repeated ownership queries. Keep owner-independent checks
available even when SDK preparation fails. Exact decisions belong to the
[structural contract](../../contracts/json/public-contract.md#optional-current-node-occupancy).

## Evidence boundary

[Project evidence](../../lib/src/inspection/project_evidence.dart) separates
actual admissions from policy decisions. Keep the original observations in
one [ledger](../../lib/src/inspection/observed_inputs.dart). Synchronous and
asynchronous acquisition share pure validation and observation assembly.
Each transport owns its native calls and canonical checks. A target or library
endpoint comes from its own completed provider operation. Record before the
native existence predicate and retain only positive receipts. Validate every
library and inventory child before containment filtering. Project required kinds
without another read. Preserve distinct existence and canonical-folder failures.

Use [proved package identities](../../contracts/compatibility/package-provenance.md)
independently of literal spelling. Preserve compiler aliases as separate rows.
Reconcile required file facets across actual suppliers before output deduplication.
A file-only dispute leaves compatible base facts intact. Keep direct resolution
independent of part membership. Separate manifest roles from import permissions.
A single transient role association joins eligible source and demanded main
manifests before coverage. A request by another project cannot create a source
obligation. Preserve independent name and placement findings on role conflicts.

Native producers detach safe causes, actual operation, resource, coordinates
and literal hints before releasing handles. The project publisher owns stage
attribution. Only Report normalizes exact duplicates within a channel. It
counts failed assignments during qualified coverage, without another stored
total. Diagnostic rendering adds no reads, retries, resolution or execution.
The replay collector may append detached failures synchronously without
reentering the ledger. Without a collector, rethrow the first fault after
all originals have been visited.

Tracing analysis option includes is synchronous and local to one entry, parse session
and factory. Reject nested capture without disturbing its caller. Only
observed resolution and read outcomes can identify an include chain. Use
a completed cached node at most once for warning admission. Early projection
can use already captured parent text. Never retry an incomplete cache or
resolve a URI for a message. Release text, graphs, native objects, callbacks
and cached results on every exit. Only detached diagnostics survive.

## Resource and lifetime constraints

### Plan and assessment

- Keep original declarations and pointers for one Plan generation. Validate
  the forest and layer partitions in O(N + L) for N declarations and L layer
  entries. Check declared grants against layer order during synchronous hierarchy
  admission. Build local rank indexes for admission and reuse one source branch
  map across its grants. Ancestry and lowest common ancestor walks cost O(H) for
  height H. Release the layer validation indexes before Plan publication. No
  all-pairs or ancestor tables. Sort copies for queries.
- Use one pure iterative cycle solver for declared grants and acquired graphs.
  Borrow outgoing edges and use vertex-linear scratch.
- Build ordinary rule indexes once in O(R) for R entries. Their exact
  membership checks cost O(E + D + Q) across edges, declarations and queries.
  Static placement costs O(rows + exceptions + coordinate width). Drop temporary
  join indexes after use.
- Build direct-ban indexes once in time linear in selector and exception input.
  Visit matching target buckets and directory prefixes. With a missing entry,
  visit entry buckets for the proved key. Sort K distinct candidates in
  O(K log K) plus source-selector work. Share one immutable capture view of
  ordinary target allow/deny keys and exact direct entry keys. Retain file facets
  from existing proofs without new I/O.
- Compile globs once. Match pattern length P against path length L in O(P × L)
  without regex backtracking. Reachability for R rules costs O(R(V + E)) plus
  selector work with O(V) scratch per rule. Share forward pairs across consumers.
  No reverse graph, per-rule adjacency copy or edge sort. Retain only findings
  and compact unmatched exceptions after traversal.
- Decode each selected logical declaration document once. Release raw parse
  state and consumed demands before yielding. After fresh acquisition, memoize
  only name and validity by requester, canonical main manifest and content
  identity. Release the memo at acquisition end.

### Acquisition

One runtime guard and one SDK preparation result, including failure, live for
the check. Capture preparation observations before deduplication and attribute
them to each warm project. No cross-invocation cache. The process owner records
the first failure independently of cleanup. Apply [preflight and cleanup bounds](../../contracts/compatibility/decisions.md#runtime-preflight).
Late children receive best-effort disposal without extending the wait.

[DartParts](../../lib/src/inspection/dart_parts.dart) builds one named-part
owner index per project collection. All contexts share its candidate and
elapsed-time limits. Count each distinct (context, path) pair once. The limits
cover analyzed-file and package-library inventories, seed loading, directive
traversal and owner extraction. Check elapsed time between steps and after
synchronous calls. A running operation can exceed the limit without interruption.
Earlier project enumeration and later resolved-library queries fall outside
this budget. Exhaustion leaves ownership uncertain and preserves independent facts.

DartAdapter admits at most 128 live cells per original context, including a
parsed serial barrier. Parse synchronously in admission order. Only clean
namespace-only units may overlap on the same isolate. Drain before parts,
parse gaps, language refusals, observers and I/O overrides. Acquire lazy
compiler state in directive order after earlier operands settle.

Share only queued canonical-folder and missing-manifest operations. Separate
them by kind, exact normalized plain absolute POSIX path, provenance owner
and original context. Seal waiters before callbacks, cancellation checks or
provider work. Never reuse settled results. Each missing-manifest caller
first proves no-follow terminal notFound and literal parent-dot directory
access. Repeat full [absence admission](../../contracts/compatibility/decisions.md#native-routes-and-absence)
at dispatch. Only typed terminal absence permits enclosing-owner search.
Keep configured library observations and manifest reads independent.
Serial, uncertain and overridden requests proceed inline.

Check cancellation before optional admission, dispatch and native work.
Settle all waiters, including cancelled queues. Finish issued operations
and active serial parts. Journal observations immediately. Isolate cell
failures and publish original facts in admission and directive order before
later part ownership. Drain and release cells before switching contexts or
retiring. Yield between windows.

### Bounded reuse

All stores start empty. Clear them on success, cancellation and failure before
retirement and replay. They never replace fresh filesystem evidence.

| Scope | Bound | Admission and fallback |
| --- | --- | --- |
| One Pub classification | 128 paths, each under 1,024 code units and at most 32 components | Only lexical segments and cumulative prefixes of plain absolute ASCII POSIX paths with URI-unreserved components, no dot segments or repeated separators. Apply the same predicate to direct file URI projection. Otherwise use native conversion. Sample every prefix afresh. Links return to native tracing. No callback or replay inherits the table. |
| One project's extraction | Separate YAML and JSON tables of 16 exact paths each, at most 16,384 UTF-16 units per text | Reuse immutable successful decodes only after a fresh recorded read with identical path and full text. Freeze JSON recursively. Keep YAML spans and aliases. Validate and derive overrides per caller. Never use for preparation, declarations, SDK facts or part discovery. |
| Deferred project acquisition | FIFO of 128 directories and 8,192 children total, including empty entries and replacements | Reuse only a digest after fresh no-follow listing and validation of every child. Compare exact native directory spelling and ordered full child paths and native kinds. Keep fresh observer evidence. |
| Deferred project acquisition | Separate FIFO of 128 retained ordinary observations | Skip only journal key construction after exact equality of route, project, role, kind, observed and canonical identities and content hash. Only plain present content without hops or corpus evidence qualifies. Preserve capture and conflict checks. |

Failures and overflow bypass new retention. Never prewarm these stores.
The project journal remains authoritative.

### Scheduling

Corpus content acquisition and independent content replay may synchronously
sample native kinds and resolve ordinary files only on plain alias-free routes
without active I/O overrides or the canonical observation callback. Their byte
transport samples a fresh no-follow regular kind and an independent file stat;
only sizes 1 through 65,536 bytes permit synchronous reads. Final no-follow and
route checks, canonical brackets and issuing-operation refusal guards remain
in place. Aliases, other sizes and overridden/observed operations use the
asynchronous transport. Initial policy observation, declarations, SDK
preparation and compiler-provider reads retain their existing settings.
Corpus yields to event delivery before optional file acquisition and checks
cancellation again before issuance. Started acquisitions settle and retain
their evidence. Mandatory content replay also yields before file acquisition,
without abandoning any original on cancellation. Directory acquisition remains
asynchronous, validates every listed entry in order and offers event delivery
at least every 32 entries. These limits describe scheduling and sampling,
not an atomic filesystem snapshot or permission cache.

## Existing test interfaces

These are module seams for this implementation, not a promised embedding API:

1. `loadPlan` with temporary policy files, asserting resulting queries/diagnostics.
2. `Inspection.check` against real prepared projects, asserting complete reports and preserved independent evidence under failure.
3. `Bootstrap.initialize` in temporary directories, asserting both returned outcomes and filesystem contents.
4. `CLI.run` with captured streams and exit code, asserting the real public grammar and transport.

Prefer externally observable module results over internal call sequence tests. Internal production/fault-test dependencies may inject filesystem/process failures for timeout, write failure and residual-reporting cases; they add no public seam and do not certify real compiler/runtime behavior. Pure algorithms remain tested through their owning module. The CLI is the sole supported external interface; no public compile/collect/assess pipeline, Dart embedding contract or plugin ABI is introduced.
