# ADR-0011: Share bounded acquisition across private bindings

- Status: accepted
- Date: 2026-12-23
- Implementation state: implemented
- Current owners:
  - lib/src/cli
  - lib/src/policy_loading
  - lib/src/core/plan
  - lib/src/core/assessment
  - lib/src/inspection
  - lib/src/observations
  - lib/src/adapters/dart
- Supersedes: ADR-0003, ADR-0005, ADR-0006, ADR-0010
- Superseded by: none
- Retired on: none

## Context

Private bindings already combine formats in one inspection, but reusable acquisition
mechanisms remain in Dart and core evidence still encodes Dart semantics. Maintainers
need one allocation for extracting demonstrated mechanisms without moving compiler
lifetimes into policy assessment or introducing speculative supplier APIs.

This decision retains the four predecessors' constraints, including ADR-0010's
preparation and recovery chain through [ADR-0009](ADR-0009-overlap-adapter-preparation.md)
and [ADR-0001](ADR-0001-select-dart-in-cli.md). It governs private boundaries; the
public CLI remains Dart-only, with unchanged commands, policy v4, result v6,
diagnostics, ordering, streams, statuses and installed behavior. No migration is required.

## Decision

### Responsibility and dependency direction

The accepted allocation is:

| Owner | Responsibility after extraction |
| --- | --- |
| CLI | Capture bindings once; compose the shipped Dart supplier. |
| Policy Loading | Validate and compile policy against the captured immutable formats. |
| Plan | Decide shared permissions from detached format and policy data. |
| Assessment | Own detached identities, coverage, evidence publication, declarations, graph qualification and judgment. |
| Inspection | Coordinate sessions and shared bounded acquisition, scheduling, proof reduction and entry-local configuration traces. |
| Observations | Admit physical endpoints, record and verify original routes, capture preparation inputs and bound temporary derivations. |
| Dart | Choose native sources, eligibility and semantics; supply detached facts and language findings through the shared contracts. |

Plan and Assessment must contain no knowledge of Dart as an inspected language,
generated dialect data, compiler handles or native callbacks. Adapters use narrow
exports from shared owners. Outside CLI composition, shared owners cannot reach
adapters or analyzer; adapters cannot call policy loading or the assessment engine. Keep analyzer
contexts, parsing, lazy getters, language and SDK capability checks, SDK and Flutter
selection, Pub and Git joins, package configuration, YAML interpretation, part
ownership and native error classification in Dart. Inspection uses prepared
projects without installs, generators or execution of project code.

Extract demonstrated mechanisms before a second supplier ships. Speculative
registries, cross-language bases, generic services and embedding APIs still require
a second implementation. Alternate suppliers and expected results remain private
controls; unknown public adapters fail policy loading before acquisition. Add no
public language, dynamic plugin API or grammar engine and preserve native resolution.

### Binding, preparation and session lifetime

CLI captures one immutable binding collection for Policy Loading and Inspection.
Reject duplicate identities before opening; derive formats and openers from that
collection. Plan retains no runtime handles. Use one independent discovery and
assignment, one permission graph, assessment and report, with sorted project IDs.
Freeze context candidates and assign each file once independently of compiler
success or exclusions.

Open each used binding once on first use. An explicit operational opening failure
affects that binding; admission failure affects that project. Retain failed
suppliers' original inputs and continue independent bindings. Only the first overall
project, even an empty view, may prepare during discovery. Require inert opening,
isolated preparation, paired start and discard operations, and no cancellation;
validate pairing on every opening. Never substitute a later capable binding.
Transfer prepared resources to the issuing session or discard after failed admission.
Finish discovery, full local recovery and preparation before admission; freeze all
admissions before any acquisition. Bind sessions to their issuing requests. Drain
issued work before restoring sinks or retiring contexts; detach all sessions before
independent cleanup, then reconcile, assess and verify original routes. Failed
discovery or replay delivery requires full local recovery and an incomplete result,
even when recovery obtains all facts.

### Detached relations and evidence publication

Suppliers provide immutable relations with a nonempty wire label and graph
participation, compared by both fields, plus an independent branch value. Each
format assigns one meaning per label without a runtime registry. Dart retains
zero-based branches for import and export and null for both part directions;
only its reverse part relation skips file and module cycles, required paths and
local or named reachability. Direct accountability is independent of participation.
Assessment never infers meaning from a label.

Policy Loading compiles format-supported options into detached project requests.
For an active language option the supplier provides the existing finding template.
Pass recovery text through the binding. Route every surviving named or local fact,
including unresolved facts without a permission pair, through self checks, supplied findings,
direct rules and ordinary permission findings in that order. Preserve original
labels, branches, repeated-slot order and witnesses, including null-as-zero
comparison; report supplied values where required by the public schema.

Assessment owns source and context identities, coverage and typed diagnostics.
Admit positive members in order only after descriptor, inventory and resource
checks succeed; retain collision quarantine and membership validation without a
per-context complement scan. Bind recording to the original cell or its private
stage. Complete fallible operand work and attribution before jointly publishing
the original fact and locus, with no callback between writes. Track loci only for
repeats. Transfer settled lists and original facts once in admission order; serial
work records directly. Keep earlier commits after later failures. Distinguish
unattempted, complete, incomplete and operationally failed work, including clean
empty success and partial work without edges. Unknown evidence stays separate from
tool errors; violations can coexist with incomplete coverage. Consume repeats once
in final assessment and release transferred stages. Never query a live compiler
from Assessment.

### Bounded execution

Inspection owns a bounded FIFO file window per project. Dart retains current
capacity and controls eligibility in the original context. Admit issued work
synchronously, remove the head in constant time, wait for the oldest at capacity,
then publish the settled prefix before parsing more. Yield once per nonempty drain.
Drain before serial collection, at context end and on every exit, including
cancellation, before sink restoration or retirement. Keep parsing and issued work
in the cell zone, stop issuance on observed cancellation, retain issued errors with
their cell, release parsed state on settlement and publish exactly once.

Inspection supplies separate ordered operand batches, ranked folder reads and
pending-read sharing. Dart supplies lazy iterators, barriers and native admission
limits. Issue operands in source order with cancellation checks before and after
advancing. Settle all issued work before ordered publication; cancellation leaves
incomplete work, other errors retain their stack and committed prefix at their slot.
Dispatch one folder read per timer turn in the issuing zone, lowest position first
with stable ties and the existing age bound against starvation. Priority state is
project-local. Share only pending reads of the same operation by context identity,
path and proof owner. Remove the key and empty bucket before cancellation checks
and native entry, allowing fresh synchronous reentry or retry. Preserve immediate
results without suspension, release guarded resources once on every path and leave
no pending work after drain. Keep these distinct orders and limits separate.

### Proof, diagnostics and observations

Inspection owns per-attempt proven, inapplicable and unresolved outcomes; missing
evidence is not inapplicability. Normalize unresolved causes by unique supplier key
in sorted order. Dart selects applicable evidence, precedence, keys and recovery
text. Join compiler targets to the selected package mapping, manifest and applicable
origin evidence before location rules. Path or package spelling alone never proves
origin. Conflicts leave the affected reference unresolved while independent facts
remain usable.

Shared configuration traces retain caller, ordinal, unresolved edges, anchors and
read failures. Query shortest paths in native tie order and cycles through the
specified departure without I/O; release traces after the entry. Observations owns
diagnostic URI filtering by supplied schemes, retaining only scheme, host, port and
path, removing credentials, query and fragment, and using the existing safe fallback
for malformed, control-containing or oversized inputs.

Observations owns completed kind and canonical endpoint checks, capture and replay.
Capture actual preparation inputs before journal deduplication on success or failure.
The invocation-local binding retains capture and outcome, replays into every later
project before returning or rethrowing, and releases both at invocation end. Each
project keeps its own journal. Preserve every original route and link hop for final
verification under [ADR-0002](ADR-0002-recheck-original-inputs.md); continue after
failures and report each distinct failure. Recovery cannot establish an atomic snapshot.

Extraction alone may reuse derivations after fresh physical observations. Compare
entire private byte copies at the same native path, refresh byte hits and preserve
separate manifest and ordinary eligibility, entry and byte limits. Reuse inventories
only on complete ordered equality within independent inventory and child limits.
Ordinary recording shortcuts require prior successful admission with the same native
key, project, role, kind, observed and canonical URI and digest, with no corpus root
or hops. Aliases and capture bypass shortcuts. Preserve oldest eviction, oversize
bypass and the separate shortcut limit. Reject nested extraction without changing
active state and clear derivations on every exit. Cleanup releases state without
new acquisition, derivation, publication or replay; final verification is independent.

## Rationale

Common mechanisms have demonstrated producers and lifetimes. Extracting them at
their owning boundaries permits private suppliers to share execution without
standardizing native language meaning. Independent discovery exposes missing
coverage; detached assessment retains known violations despite ambiguous inputs.
Proven origin avoids exempting local dependencies by spelling or location. Distinct
scheduling orders preserve lazy observation, part ownership, attribution and
cancellation; constant-time FIFO removal avoids shifting retained work. Fresh-input
reuse saves repeated derivation without hiding route mutations.

## Consequences

At each move, update the [root policy](../../architecture.yaml), narrow exports,
examples and exact file exceptions with their first actual consumers. Scope async
and collection access to scheduling and typed data to digest work; retain unrelated
necessary uses and remove obsolete grants. Establish and prove replacements, switch
all production and private consumers and retire old routes in the same compatible
change. Keep one live path, no dual writer or fallback, and revert the entire local
switch on failure. No compiler work may move into detached queries or cleanup.

Preserve synchronous fast paths, native work counts and current bounds. Verify each
independently adoptable runtime change and the integrated result against the design's
recorded baseline on identical prepared inputs, SDK, machine and installation mode.
Decide output parity, work counts and performance independently. Compare startup,
acquisition and end-to-end median and p95 separately for every workload, cold and warm,
source and installed; record paired spread and peak memory, count operations outside
timing, reject reproducible slowdowns and repeat inconclusive pairs. Missing evidence
blocks its own claim. Ready-window microbenchmarks do not prove command performance.

Reopen architecture and compatibility before accepting a required format that the
detached domain, relation, option or wire model cannot represent. Reopen scheduling
and lifetimes with failing traces and paired measurements if speed or observation
order would require looser bounds, changed cancellation or skipped route checks.

## Current owners and enforcement

Composition is in
[CLI](../../lib/src/cli/cli.dart) and the
[binding boundary](../../lib/src/inspection/inspection_adapter_binding.dart),
with independent [discovery](../../lib/src/inspection/corpus.dart), detached
[evidence](../../lib/src/core/assessment/project_evidence.dart) and the
[observation ledger](../../lib/src/observations/observed_inputs.dart).
The schema generator publishes common shapes to
[Policy Loading](../../lib/src/policy_loading/policy_schema.g.dart) and selector
patterns to [Dart](../../lib/src/adapters/dart/policy_selectors.g.dart);
Plan retains captured format data without a generated dialect.
Policy Loading compiles declared structure options into detached request values;
Dart selects fact-bound finding templates for generic application by Assessment.
The shared [file window](../../lib/src/inspection/ordered_file_window.dart)
publishes in admission order; Dart retains eligibility and capacity.
Inspection shares immediate and pending [continuations](../../lib/src/inspection/continuation.dart)
and [ordered operand batches](../../lib/src/inspection/ordered_operand_batch.dart);
Dart retains lazy inputs, cancellation classification and the 24-operand limit.
The shared [include trace](../../lib/src/inspection/include_trace.dart) owns
entry-local graph storage and queries; Dart binds native options and anchors.
[URI projection](../../lib/src/observations/diagnostic_uri.dart) filters diagnostics
using Dart's scheme and fallback choices.
Inspection shares [ranked reads](../../lib/src/inspection/ranked_reads.dart)
and [pending reads](../../lib/src/inspection/pending_reads.dart).
Per-attempt [origin outcomes and cause reduction](../../lib/src/inspection/origin_proof.dart)
are shared; Dart retains native successful facets, sort keys and proof semantics.
Preparation capture and replay use [recording](../../lib/src/observations/observation_recording.dart)
and [binding preparation](../../lib/src/observations/preparation.dart);
[extraction derivations](../../lib/src/observations/extraction_derivations.dart) retain fresh-input equality data.
Their current limits remain with those implementations and owning tests.

Maintainers changing these boundaries must keep this record's paths and implementation
state current as moves land. The [ADR catalog](README.md) is the entry point; validate
history with `python3 tool/validation/verify_adr.py`. Existing
[binding](../../test/inspection/adapter_boundary_test.dart),
[assignment](../../test/inspection/assignment_test.dart),
[lifecycle](../../test/inspection/session_lifecycle_test.dart),
[report](../../test/inspection/report_integration_test.dart),
[origin](../../test/dart_package_origins_test.dart),
[discovery](../../test/parallel_inspection_test.dart) and
[replay](../../test/parallel_replay_test.dart) checks retain their guarantees.
The [accepted contract](../planning/plans/2026-12-22-language-neutral-core.md)
owns per-cutover evidence, negative controls, workload measurements and integration
acceptance. Documentation acceptance establishes this allocation; runtime, dependency,
parity, shared-operation and performance claims remain due with their corresponding
production changes and again on the integrated tree.
