# Change Contract

## Goal

Every policy-reading Archway command rejects stable unsupported policy targets before reading and completes with its defined structured failure when loading is cancelled, while ordinary policies, supported policy aliases, exact-byte identity, post-load Inspection evidence, and the existing Dart package and public transport contracts retain their semantics.

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `selected-loading-solution` | user request |
| Research | none | none |
| PLAN | none | none |
| Other | `repository-instructions` | AGENTS.md |
| Other | `follow-up-owner` | docs/planning/FOLLOW_UPS.md |
| Other | `product-requirements` | docs/spec/requirements.md |
| Other | `module-architecture` | docs/spec/architecture.md |
| Other | `acceptance-boundary` | docs/spec/acceptance.md |
| Other | `public-decisions` | contracts/json/decision.md |
| Other | `public-schema` | contracts/json/public-result.schema.json |
| Other | `export-schema` | contracts/json/export-diagnostics.schema.json |
| Other | `bundle-authority` | contracts/README.md |
| Other | `bundle-receipt` | contracts/manifest.json |
| Other | `bundle-consumer` | contracts/run_tests.dart |
| Other | `bundle-verification` | test/contracts/contract_runner_test.dart |
| Other | `semantic-consumer` | contracts/json/validate_contract.dart |
| Other | `schema-consumer` | test/contracts/public_contract_test.dart |
| Other | `delivery-boundary` | contracts/compatibility/delivery.md |
| Other | `filesystem-boundary` | docs/implementation/filesystem-io.md |
| Other | `runtime-boundary` | docs/implementation/runtime-failures.md |
| Other | `loader-owner` | lib/src/plan/policy_loader.dart |
| Other | `selection-values` | lib/src/plan/policy_definition.dart |
| Other | `command-routing` | lib/src/cli/cli.dart |
| Other | `command-transport` | lib/src/cli/cli_output.dart |
| Other | `inspection-routing` | lib/src/inspection/inspection.dart |
| Other | `process-entrypoint` | bin/archway.dart |
| Other | `loader-verification` | test/plan_test.dart |
| Other | `command-verification` | test/cli_test.dart |
| Other | `process-verification` | test/cli_process_smoke.dart |
| Other | `process-capture` | test/support/process_support.dart |
| Other | `alias-verification` | test/physical_paths_test.dart |
| Other | `runtime-verification` | test/runtime_failure_test.dart |
| Other | `package-checks` | tool/ci/README.md |
| Other | `package-workflow` | .github/workflows/dart-package.yml |
| Other | `planning-lifecycle` | docs/planning/README.md |
| Other | `contract-workflow` | .agents/skills/change-contract/SKILL.md |
| Other | `solution-workflow` | .agents/skills/develop-solution/SKILL.md |

## Classification

Profile: `BUG_FIX`
Obligations: `PUBLIC_API_CHANGE`, `TEMPORAL_SURFACE_CLOSURE`, `ALL_OR_NOTHING_FAILURE_BOUNDARY`, `SOURCE_OF_TRUTH_SINGULARITY`, `NEGATIVE_PROOF_AND_FIXTURE_QUARANTINE`, `WORK_BUDGET_CLOSURE`

## Decision Trace

| Decision ID | Independent failure family | Source decision | Contract location | Acceptance or evidence target |
| --- | --- | --- | --- | --- |
| `regular-targets` | Stable special policy targets enter blocking reads, or supported aliases are over-rejected | follow-up-owner FU-001; selected-loading-solution | Unit 1; In Scope | `policy-target-admission` |
| `read-error-transport` | A read failure is mislabeled invalid_policy or sent over the wrong export channel | public-decisions sections Exact status/exit mapping and Export; command-routing; selected-loading-solution | Unit 1; Compatibility | `read-failure-transport` |
| `type-wait-cancellation` | Cancellation waits forever on the new metadata preflight | selected-loading-solution; follow-up-owner loading-stage requirement | Unit 2; Temporal Surface Closure | `loading-type-cancellation` |
| `byte-wait-cancellation` | SIGINT cannot finish a pending policy read | follow-up-owner FU-001; selected-loading-solution | Unit 2; Temporal Surface Closure | `loading-read-cancellation` |
| `reference-wait-cancellation` | Cancellation waits forever after bytes are available but before a Plan exists | loader-owner local contract probe; selected-loading-solution | Unit 2; Temporal Surface Closure | `loading-reference-cancellation` |
| `acquisition-order` | Hash is lost after accepted bytes or invented for cancellation before acquisition | public-decisions exact-byte identity; selected-loading-solution acquisition rule | Unit 2; Compatibility | `loading-acquisition-order` |
| `cancelled-work-quiescence` | A cancelled load starts subsequent work or exposes a late unhandled error | selected-loading-solution | Unit 2; All-Or-Nothing Failure Boundary | `loading-quiescence` |
| `cancel-state-lifetime` | Signal listeners accumulate per wait or retain completed policy data | selected-loading-solution local holder lifecycle | Unit 2; Work Budget And Cost Displacement | `loading-cancellation-lifetime` |
| `post-plan-evidence` | Forwarding early cancellation changes valid-Plan incomplete reports or discards independent findings | runtime-boundary; public-decisions incomplete precedence; selected-loading-solution | Unit 2; Compatibility | `post-load-cancellation` |
| `input-authority` | Documentation keeps the old unsupported-input boundary or stale bundle hashes | bundle-authority; filesystem-boundary; selected-loading-solution | Unit 1; Source of Truth | `input-contract-alignment` |
| `loading-authority` | Early cancellation semantics or byte-acquisition identity disagree across their normative consumers | public-decisions; module-architecture; runtime-boundary; selected-loading-solution | Unit 2; Source of Truth | `loading-contract-alignment` |
| `excluded-route` | The fix restores native delivery, atomic-path or universal cleanup guarantees outside the accepted route | follow-up-owner exclusions; delivery-boundary; filesystem-boundary | Out of Scope; Verification Gate route integrity | `loading-cancellation-lifetime` |
| `bounded-proof` | A callback or an early FIFO rejection is reported as actual signal-time process completion | follow-up-owner acceptance; acceptance-boundary; selected-loading-solution | Negative Proof And Fixture Quarantine; Verification Matrix | `read-signal-process` |
| `verification-and-lifecycle` | Fixture success or an unintegrated implementation is reported as completed platform work | repository-instructions; acceptance-boundary; package-checks; planning-lifecycle | Verification Gate | `loading-contract-alignment` |

## Repository Evidence

- `user request` / selected solution authority (conversation source, with no repository line): The selected user-request solution is the FU-001 solution developed in the current conversation: Plan owns a followed-target regular-file preflight and logical cancellation of every loading wait; both production callers forward the existing cancellation future; bin owns SIGINT, flush and explicit exit. Early cancellation uses the new open-vocabulary diagnostic `POLICY_LOAD_CANCELLED` with `error`/2 and no Plan. Complete-byte acquisition occurs when the active read gate accepts its successful byte array; exact hash is retained if that event precedes cancellation, including cancellation before the loader continuation, and is null otherwise. One local cancellation holder observes the signal once and releases data-bearing callbacks. Test-only SDK I/O overrides may hold a real entrypoint at a selected loading boundary; they add no production seam. The requested scope also includes the explicit early-cancel compatibility notice and correction of the existing export read-error wording. -> preserve these selected boundaries without redesign during implementation.
- `docs/planning/FOLLOW_UPS.md:37` / accepted defect: FU-001 assigns policy input rejection and loading cancellation to Plan plus CLI routing, preserves regular-policy links, and requires actual process completion/output -> retain that owner and direct process oracle.
- `lib/src/plan/policy_loader.dart:12` / acquisition: the loader awaits raw bytes without type or cancellation input -> add the policy boundary here instead of a single-command guard.
- `lib/src/plan/policy_loader.dart:22` / identity: hash is computed from complete raw bytes before parsing -> preserve that truth and close cancellation ordering around acquisition.
- `lib/src/plan/policy_loader.dart:100` / loading lifetime: local contract existence is awaited during semantic loading -> cancellation must cover this wait as well as type and bytes.
- `lib/src/cli/cli.dart:88` / direct consumers: check invokes Inspection and the other read commands invoke loadPlan -> forward the same signal on both production paths without moving Plan loading into CLI.
- `lib/src/inspection/inspection.dart:34` / orchestration: Inspection loads Plan before constructing its runtime guard -> runtime cancellation alone cannot close the loading stage.
- `lib/src/inspection/inspection.dart:227` / report mapping: a missing Plan uses loaded status and a present check report with policy_valid false -> preserve the early-failure report instead of returning a query-shaped null payload.
- `bin/archway.dart:12` / signal ownership: bin consumes SIGINT and awaits CLI before unsubscribe, stream flush and explicit exit -> a logical loader result must release that existing exit path without awaiting pending OS I/O.
- `docs/spec/architecture.md:19` / module truth: Plan owns bytes, hash and load diagnostics, while CLI owns transport and Inspection owns Report -> no new universal service, worker or public embedding pipeline.
- `contracts/json/decision.md:9` / public identity: raw-byte hash and nullability are contract values -> document loader acquisition for cancelled loads, not lower-level kernel completion.
- `contracts/json/decision.md:22` / error precedence: policy read failure is error, not invalid_policy -> retain error/2 for unreadable or nonregular targets.
- `contracts/json/decision.md:74` / documentation discrepancy: the export paragraph calls policy failures invalid_policy without distinguishing reads, although the generic contract and CLI propagate read errors -> correct that sentence with the owning read-boundary change; keep parse/validation failures invalid_policy.
- `contracts/json/decision.md:86` / diagnostic vocabulary: later uppercase codes may be added without deleting existing meanings -> introduce POLICY_LOAD_CANCELLED without schema-version or policy-format migration.
- `lib/src/cli/cli_output.dart:116` / transport consumer: export uses the separate diagnostics channel while ordinary commands use the public envelope -> preserve channels for both read and cancellation failures.
- `test/cli_process_smoke.dart:36` / existing process owner: child exit and both streams are bounded, decoded and schema-checked -> extend this failure-family owner rather than add a parallel command harness.
- `test/physical_paths_test.dart:317` / existing compatibility oracle: a stable linked policy retains physical input identity -> reuse this coverage to reject an overbroad no-link policy guard.
- `test/runtime_failure_test.dart:51` / affected expectations: pre-completed cancellation currently reaches valid-policy incomplete reports -> update those early expectations explicitly and preserve separate post-Plan cancellation proof.
- `contracts/README.md:17` / derived receipt authority: amendments require regenerating the bundle inventory while retaining policy/public version metadata -> refresh the receipt in each unit that amends contract bytes.
- `contracts/run_tests.dart:8` / direct receipt consumer: verifyManifest derives actual paths and SHA-256 values from bundle bytes and rejects missing, extra and mismatched entries -> the manifest is a distinct byte-integrity receipt, not a second semantic policy owner.
- `test/contracts/contract_runner_test.dart:67` / receipt oracle: mutation, absence and unlisted bundle files are already rejected -> reuse this owner; do not add a feature-local copied inventory or parity validator.
- `test/contracts/public_contract_test.dart:12` / schema consumer: fixtures load canonical public/export schemas and semantic validators directly -> keep diagnostic vocabulary open and consume the same schemas in process proof.
- `docs/implementation/filesystem-io.md:8` / filesystem limit: SDK type checks and opening are separate observations of an ordinary working copy -> no handle-consistent or concurrent-replacement claim.
- `docs/implementation/runtime-failures.md:16` / cancellation limit: synchronous work, broken streams and universal OS cleanup are limited explicitly -> retain these limits when defining bounded loading exit.
- `docs/planning/README.md:9` / artifact registry: dated direct children are the active registry -> keep this contract active until the governing integration/evidence lifecycle closes.

## Boundaries

Owner: Plan policy loading is the primary owner. CLI and Inspection consume its result and forward the existing cancellation future; the executable retains SIGINT, stream-flush and process-exit ownership. Existing process, Plan, physical-path and runtime verification owners retain their respective proof concerns.
In Scope: FU-001 only: followed-target regular-file admission; unsupported/unreadable target error mapping; logical cancellation of type, byte and local-contract waits; acquisition-order hash; both production routes; no subsequent loader work after cancellation; callback lifecycle; public/export/check responses; existing normative documentation and derived bundle receipt alignment.
Out of Scope: FU-004/FU-005; C/FFI, native companions, raw-name fidelity, handle-relative or atomic replacement protection, custom Windows process infrastructure, process-tree/universal OS cleanup, a new child/isolate/reader/cache service, public embedding APIs, a policy-byte size cap, a new production timeout or hard bound on indivisible synchronous work, changes to init/help/version or post-Plan Inspection semantics, publication and remote deployment. These exclusions follow FU-001's accepted route, the selected solution, and delivery/filesystem/runtime boundaries.
Source of Truth: Plan alone owns current load-stage state, acquired bytes/hash, admission and load diagnostics. Existing public decisions and schemas own externally visible meanings; the filesystem/runtime/architecture guides describe their respective boundaries. Tests consume these owners rather than mirror command or diagnostic inventories. The accepted small signal holder is derived event state: its delivered flag changes once when the one signal listener observes completion, and its data-bearing wake callback is cleared after each wait and final return. The manifest's distinct owner is bundle integrity: its derived paths/hashes describe current bundle bytes, it is refreshed after amendments, verifyManifest consumes it before dispatch, and mutation/missing/extra-entry rejection directly verifies its invariant. It does not own behavior or replace canonical text/schemas; no new receipt or registry is introduced.
Compatibility: Policy/public schema versions and shapes, ordinary command results, linked-policy identity and existing diagnostics retain their meanings. Optional named cancelled on loadPlan leaves existing source callers valid and adds no public embedding promise. Early cancelled loading becomes error/2 plus POLICY_LOAD_CANCELLED: query payload null, check report present with policy_valid and analysis_complete false, export stdout empty and diagnostics JSON on stderr. This explicitly changes the old pre-completed-cancel check result from incomplete to early error. Post-Plan Inspection cancellation remains incomplete with independent findings retained. Hash is exact after the active read gate accepts complete bytes; cancellation winning before that handler accepts bytes yields null, even if lower-level I/O has physically finished. Bytes already accepted retain exact hash when cancellation arrives before the continuation or during a reference wait. Document these boundaries and correct the export read-error sentence; no version migration or closed diagnostic allowlist is added.
Order Constraints: Type admission precedes the loader's byte read. Signal observation is established once per load; check delivered state before issuing each operation and immediately after each await before new semantic work, another operation or Plan publication. Finalize the exact hash of bytes already accepted before applying the post-read cancellation check. Forward the optional signal and update affected early-cancel expectations in the same cancellation unit. Update each changed behavioral authority and its bundle receipt with its owning unit; preserve existing post-Plan proof before retiring old early-cancel expectations.
Temporal Surface Closure: Cover pre-completed signal, pending type, pending read, pending local reference, read-success/cancellation delivery ordering, late success/error and a later independent invocation. Delivery observed before a new operation forbids that operation; delivery while an active wait is pending releases it. Once that wait accepts successful bytes its result remains acquired bytes and their hash is finalized before cancellation mapping. Signal errors are treated as cancellation. Existing SDK internals may continue an already-issued read until completion or process exit; no further loader-owned operations or Plan/query/adapter/export work may follow cancellation. Synchronous parsing/validation observes cancellation at its next asynchronous boundary and is not instantly interruptible.
All-Or-Nothing Failure Boundary: Unsupported targets and cancelled loads never publish a Plan, start an adapter, execute a query, write export output or modify repository files. Existing files remain intact. They yield the appropriate single complete failure response with no fabricated hash, facts or complete-policy claim. This is a logical-result boundary, not a filesystem transaction or guaranteed interruption/reaping of an OS request. Late I/O completion cannot publish a second response or restart the loading pipeline.
Negative Proof And Fixture Quarantine: Use isolated temporary roots, healthy captured streams, direct-child deadlines and cleanup on every timeout. Plain executable scenarios own stable FIFO rejection and regular/link compatibility. Controlled signal scenarios invoke the real entrypoint, wait for an observable barrier after entering the selected loading operation, send actual SIGINT, and require exit plus both EOF and the correct schema/diagnostic/channel. SDK I/O overrides are test-only fault sources; selected target admission remains genuine, successful policy bytes/hash expectations are independent, and production receives no test flag or hook. A FIFO rejected before SIGINT, a callback alone, sleeps without a loading barrier or synthetic success receipts cannot prove signal-time completion. Unsupported host cases are explicit coverage gaps, never passes. Test fixtures cannot mutate the maintainer checkout or run project code.
Bounded Recognition Scope: This fix has no new scanner, analyzer, syntax recognizer or schema-validation architecture. Admission is the existing SDK's followed target type, accepted exactly when file; it is not a general filesystem or raw-byte recognizer. Public schema validation reuses the canonical validators and open diagnostic vocabulary.
Work Budget And Cost Displacement: Construction/import/reset: one per-load signal listener/holder, one followed type observation and no persistent cache/worker; import/reset has no additional owned phase. Query/read: at most one active loader-issued I/O operation, existing whole-byte read/hash and validation work remain permitted, and each asynchronous loading wait is cancellable; no metadata wait or deferred coroutine may become a new uncancellable loading phase. Mutation/update/replay: policies and local contract documents are read-only; no mutation/replay phase exists. Freeze/publication/install: a completed Plan is published only after validation without delivered cancellation; existing SDK installation remains unchanged and no loading work moves to a new process or installation hook. Cleanup/rollback: clear the current data-bearing callback, observe late success/error and release the existing bin exit route without awaiting stalled I/O; no automatic file rollback or universal OS cleanup is claimed. An unresolved Future retains only the small cleared holder per load; the current SDK read may retain its own operation/buffers until settle/exit. Per-wait listeners, retained Plan/byte graphs on the signal, new reader pipelines and displaced post-cancel loader work are forbidden. The two-second post-barrier process-test deadline is a verification bound on healthy local cases, not a universal production wall-clock SLA.

## Execution Units

### [ ] Unit 1: Reject unsupported policy targets at the loading boundary

Owner: Plan policy input admission, with CLI transport consumers.
Boundary: The policy target before raw-byte acquisition; supported aliases and existing read-failure response semantics remain intact.
Verification Profile: `BUG_FIX`
Change: Require the followed policy target to be a regular SDK file before reading. Map unsupported targets and metadata/read filesystem failures to the existing read error. Align the filesystem guide and the public export read-error wording with that behavior, and refresh the existing contract-bundle receipt for amended contract bytes.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `policy-target-admission` | Stable FIFO, device, socket, directory, missing target or link to an unsupported target; alternatively an ordinary regular policy or supported regular-policy link | A read command loads the selected policy | Unsupported/unreadable targets return POLICY_READ_FAILED, error/2 and null hash within the bounded process deadline; regular policies and supported links retain their exact-byte hash and ordinary results | Exercise the direct query and check routes; preserve linked physical identity; no input mutation, native helper or claim of protection against concurrent replacement |
| `read-failure-transport` | An unreadable/nonregular policy selected by ordinary read commands or Mermaid export, including file-output export | CLI reports the failed load | Ordinary commands emit one public JSON plus LF on stdout; export emits one export-diagnostics JSON plus LF on stderr with empty stdout; actual exit is 2 and check retains its report | Canonical schemas, error status and POLICY_READ_FAILED; neither output creation nor overwrite occurs; parse/validation failures retain invalid_policy |
| `input-contract-alignment` | The current export paragraph overgeneralizes policy failures and the bundle receipt describes current contract bytes | The owning policy-input change updates its normative descriptions and derived receipt | Existing public decisions distinguish read errors from invalid policy and the filesystem guide describes followed regular-target admission; the bundle receipt matches amended bytes | No duplicate diagnostic/command inventory, no policy/public version change, no new semantic source; only affected revision metadata advances |

Depends On: None

### [ ] Unit 2: Complete cancellation across policy loading and its consumers

Owner: Plan load lifecycle and its atomic CLI/Inspection signal consumers; bin retains executable lifetime ownership.
Boundary: A single load attempt from signal observation through Plan publication or cancellation, including all asynchronous policy/reference waits and the resulting public response.
Verification Profile: `BUG_FIX`
Change: Add the optional cancellation input to loadPlan and forward it on both production routes. Implement one load-local signal holder and cancellable waits, explicit acquisition-order hash and no subsequent loader work on cancellation. Preserve bin's exit route and post-Plan Inspection semantics. Update affected early-cancellation expectations, the existing JSON/runtime/filesystem/architecture authorities and the derived bundle receipt together with this behavior.

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `loading-type-cancellation` | A pre-completed signal or a controlled pending policy type operation before bytes exist | The load observes cancellation, with actual SIGINT in the process scenario | No Plan; POLICY_LOAD_CANCELLED, error/2 and null hash; the CLI exits and both streams reach EOF within two seconds after the loading barrier/signal | No byte read or adapter/query/export action begins after delivered cancellation; the policy selection remains genuine and ordinary response channels apply |
| `loading-read-cancellation` | A genuine regular selected policy passes type admission, but its controlled read has an outstanding real OS request | SIGINT reaches the real executable entrypoint during that wait | POLICY_LOAD_CANCELLED, error/2, null hash and actual exit plus both EOF within two seconds | Direct CLI and check callers both forward the signal; export uses stderr JSON and writes no output; no await for physical I/O cancellation or second response |
| `loading-reference-cancellation` | Complete real policy bytes have been accepted, but a local contract existence probe is pending and no Plan exists | SIGINT reaches the real entrypoint during the reference wait | POLICY_LOAD_CANCELLED, error/2, exact independent raw-byte hash, and actual exit plus both EOF within two seconds; check has its report with policy_valid and analysis_complete false | No invalid_policy mapping, fabricated evidence, query/adapter work or file mutation; the reference fault is distinct from type or byte admission |
| `loading-acquisition-order` | Controlled read and cancellation delivery can be ordered around acceptance of a known complete byte array | A load arbitrates read success and cancellation | Read success accepted before cancellation retains the independent exact hash even before the continuation; cancellation delivered first yields null; lower-level future completion without byte acceptance also yields null | All cancelled results have no Plan and the same error diagnostic; neither partial buffers nor physical syscall timing establish acquisition |
| `loading-quiescence` | Cancellation wins while a load operation is pending and that operation later succeeds or fails; a later independent invocation is possible | The cancelled attempt settles and late I/O completes, then a new load is requested | The cancelled attempt starts no subsequent loader operation and publishes no Plan or additional response; late errors are observed; the later uncancelled load retains normal behavior | Existing SDK internals of the already-issued request may continue; no permanent global cancellation state or asynchronous work is redirected into a new pipeline |
| `loading-cancellation-lifetime` | A signal remains unresolved while successful or cancelled loading waits finish | The load releases its owned callbacks | There is one signal listener per load, not per wait; its cleared holder retains no policy bytes, Plan, operation completer or selection graph | Pending I/O may retain its own resources until settle/exit; a tiny holder may remain on a never-future; make no unsupported heap-release or embedding promise |
| `post-load-cancellation` | A valid Plan has been returned and Inspection has acquired independent evidence | Cancellation occurs during the existing Inspection lifecycle | The report remains incomplete/2 with INSPECTION_CANCELLED and independently reliable facts/violations retained | Early policy cancellation cannot relabel this as a global load failure; actual report values, not only absence of runtime launches, establish the boundary |
| `loading-contract-alignment` | Existing authorities describe only post-load cancellation and exact-byte identity without the cancelled-acquisition boundary | The owning lifecycle change updates its behavioral authorities and receipt | Public decisions define early cancellation, acquisition ordering and check/export shapes; runtime/filesystem/architecture guides agree on ownership, logical cancellation and limits; amended contract bytes match the derived receipt | Explicit compatibility notice for pre-completed-cancel check; schemas and policy/public versions stay unchanged; no mirrored inventories or product timeout/SLA are introduced |

Depends On:

- Unit 1 — produces: followed-target policy admission and its metadata wait; consumed as: the cancellable pre-read phase of the complete load attempt.

## Verification Matrix

| Evidence key | Covers | Evidence class | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `target-process` | `policy-target-admission` | `RUNTIME` | Existing CLI process owner with plain executable unsupported-target cases and retained regular/link cases; reuse physical-path alias proof | FU-001 records the compiled CLI hanging on a stable policy FIFO; current loader has no preflight | Actual bounded exit/EOF, correct failure or ordinary result and independent hash; supported alias identity remains intact | Genuine SDK target types, isolated root and real executable; reject a mocked type response, callback-only test or rejection of all links | A guard rejects FIFO but also every regular alias; regular/link positive controls must fail that implementation. A guard still reads FIFO must hit the deadline and fail with cleanup | `EXTEND_COVERAGE` | test/cli_process_smoke.dart | `target-admission` |
| `read-error-channel` | `read-failure-transport` | `RUNTIME` | Existing CLI process owner, including export file-output failure | The rejected-policy branch currently can hang; the export prose misstates read failure mapping | Actual error/2, POLICY_READ_FAILED, schema-valid single LF response on the correct stream, present check report and unchanged output target | Observe raw streams, exit, EOF and before/after output state; reject only calling the formatter or validating a synthetic fixture | Correct diagnostic on stdout for export, a null check payload or created export file can pass a code-only assertion; channel/report/state assertions kill each case | `UPDATE_EXISTING` | test/cli_process_smoke.dart | None |
| `type-signal-process` | `loading-type-cancellation` | `RUNTIME` | Real-entrypoint process fault coverage for pending type and pre-completed signal coverage at the Plan/Inspection boundary | No signal is currently passed to loadPlan; a new ungated metadata wait would remain uncancellable | Barrier before byte acquisition, actual signal-time exit2 plus both EOF, null hash and POLICY_LOAD_CANCELLED; pre-completed cancellation starts no later loading phase | Controlled SDK metadata fault without a new production seam; reject a callback firing or a process killed before the handler ran | Type/read-only gating can pass a read test while type remains pending; hold type indefinitely and require the two-second result/EOF oracle | `EXTEND_COVERAGE` | Plan/CLI policy-loading cancellation process family under test/ with support under test/support/ | `active-loading-waits` |
| `read-signal-process` | `loading-read-cancellation` | `RUNTIME` | Real-entrypoint process fault coverage for pending native byte read, exercising direct/check routes and export transport | Existing bin consumes SIGINT while both loading routes still await readAsBytes | After a marker issued from the active read, actual SIGINT produces error2/cancellation response and both EOF within two seconds | Genuine regular target admission; test-only SDK read fault issues real pending I/O; raw process capture owns cleanup. Reject a stable FIFO rejected before signal, arbitrary sleeps or a fake completion receipt | A cancellation future completes but the OS request keeps the VM alive; actual exit plus both EOF and correct diagnostic must fail that implementation | `EXTEND_COVERAGE` | Plan/CLI policy-loading cancellation process family under test/ with support under test/support/ | `active-loading-waits` |
| `reference-signal-process` | `loading-reference-cancellation` | `RUNTIME` | Real-entrypoint process fault at local contract existence after native policy read | Current local reference wait is uncancellable and precedes Plan construction | Barrier at the reference probe; exit2/EOF; independent hash, correct error diagnostic and non-null false/false check report | Policy bytes/type remain real; only the selected metadata fault is controlled; expected SHA comes from original bytes independently of the loader. Reject the raw-read scenario as proof of this stage | A raw-read-only fix passes the earlier scenario but hangs on exists; holding the reference future kills it. Missing hash, invalid_policy or a null check report also fails | `EXTEND_COVERAGE` | Plan/CLI policy-loading cancellation process family under test/ with support under test/support/ | `active-loading-waits` |
| `hash-delivery-order` | `loading-acquisition-order` | `TEST` | Plan loading seam with deterministic delivery orders and known raw-byte hash | No early-cancel acquisition result exists in the current loader; a naive race can discard an already accepted byte array | Accepted-success-first gives exact hash; cancel-first and lower-future-complete-before-handler give null; every cancelled result has no Plan | Control event delivery through SDK test I/O, not private gate names; use an independent expected digest; reject a cancellation callback or hash produced from the returned value | Returning null for every cancelled load passes a pre-read case; the accepted-success-first control must fail it. Hashing late bytes is killed by cancel-first | `EXTEND_COVERAGE` | test/plan_test.dart | `acquisition-identity` |
| `late-load-work` | `loading-quiescence` | `TEST` | Plan loading seam with observable I/O-boundary faults, late completion/error and an independent subsequent invocation | A whole coroutine raced at the caller could return cancellation while continuing policy work | No later loader I/O/Plan/response from the cancelled attempt, no unhandled late error and normal later load | Observe external operation effects and returned values, not helper invocation sequence; reject process exit alone as proof of logical quiescence | A detached loader returns the expected diagnostic then probes another reference; a sentinel on that boundary must fail. Delivering a late error must also fail if unhandled | `EXTEND_COVERAGE` | test/plan_test.dart | `cancelled-work-retirement` |
| `signal-reference-lifetime` | `loading-cancellation-lifetime` | `SOURCE_QUERY` | Bounded review of the changed loader's signal subscription, fields, callback captures and finalization on success/error/cancel | Current loader has no cancellation listener; per-wait listeners would introduce a new retained-data risk | Exactly one listener per load and cleared data-bearing references on each terminal path; any residual signal root reaches only the small holder | Trace real references and all exits; this proves structural retention constraints only, not OS cleanup or heap timing. Reject a private class-name search or an unconditional dispose call with live captures | A cleared field coexists with a signal closure capturing bytes/completer elsewhere; root-to-capture tracing must reject it | `NONE` | None | None |
| `post-plan-report` | `post-load-cancellation` | `TEST` | Existing runtime-failure owner via `dart test test/runtime_failure_test.dart`, with a valid Plan and retained independent evidence; preserve its existing runtime fault cases | Existing pre-completed-cancel scenarios only prove the former early-to-postload path and will change | Actual incomplete/2 report retains INSPECTION_CANCELLED and independently expected facts/violations after a post-Plan signal | Trigger the existing supported Inspection cancellation boundary after evidence acquisition; reject an early cancelled load or merely asserting zero launches | Mapping every cancelled check to error/false would pass early tests; the valid-Plan and nonempty independently expected evidence assertions must fail it | `EXTEND_COVERAGE` | test/runtime_failure_test.dart | `post-plan-retention` |
| `input-authority-alignment` | `input-contract-alignment` | `MANUAL_INSPECTION` | Owning filesystem/public text and the existing bundle receipt/consumer relationship | Current loader lacks the documented future admission; export text overgeneralizes invalid_policy | Semantic comparison agrees on regular-target admission/read error precedence and requires derived receipt refresh with the unit | Compare actual behavior and normative meaning, not wording tokens; aggregate integrity is separately required in the Gate | A docs-only statement changes while loader still reads FIFO, or a text edit leaves a stale receipt; behavioral rows and aggregate Gate prevent false closure | `UPDATE_EXISTING` | docs/implementation/filesystem-io.md; contracts/json/decision.md; contracts/manifest.json | None |
| `loading-authority-alignment` | `loading-contract-alignment` | `MANUAL_INSPECTION` | Existing public/runtime/filesystem/architecture authorities and their direct consumers | Early cancellation/acquisition semantics are absent, and current early runtime test expectations reflect the old stage | Required descriptions and explicit check compatibility notice agree with actual result/identity/owner boundaries; receipt refresh is required | No new duplicate constants, diagnostic lists or schemas; reject prose-only claims as runtime proof and source-code spelling checks | Runtime docs imply physical read abortion or check docs retain the old pre-completed result; semantic comparison rejects them despite valid links | `UPDATE_EXISTING` | contracts/json/decision.md; contracts/manifest.json; docs/implementation/runtime-failures.md; docs/implementation/filesystem-io.md; docs/spec/architecture.md | None |

## Permanent Artifact Admissions

### `target-admission`: Policy target admission

Covers: `policy-target-admission`
Impact: `EXTEND_COVERAGE`
Failure family: stable unsupported policy objects reach a blocking read or supported regular aliases are rejected
Failure mode or stable invariant: the SDK followed target must be regular, with ordinary file/link results retained
Verification owner: existing CLI process acceptance with retained physical-path alias coverage
Current verification gap: the existing FIFO scenario concerns export output, not policy input
Failing witness: FU-001's stable architecture.yaml FIFO leaves the compiled read command alive
Durable and refactor-stable value: process termination and supported input semantics matter across private reader changes; extending the existing scenario owner avoids another harness and carries bounded local execution cost
Artifact target: test/cli_process_smoke.dart

### `active-loading-waits`: Signal-time completion across loading waits

Covers: `loading-type-cancellation`, `loading-read-cancellation`, `loading-reference-cancellation`
Impact: `EXTEND_COVERAGE`
Failure family: a current asynchronous policy-loading wait prevents SIGINT from completing the command
Failure mode or stable invariant: every loading wait releases the public result and executable exit path on delivered cancellation
Verification owner: Plan/CLI real-entrypoint process fault coverage
Current verification gap: current cancellation tests supply Futures at Inspection runtime boundaries and do not send SIGINT during loading
Failing witness: FU-001's actual policy-read process remains alive after SIGINT; type and local-reference waits lack any load-stage cancellation input
Durable and refactor-stable value: protects a CLI hang and both forwarding routes with observable loading barriers, actual signals and exit/EOF; one cohesive driver covers the wait variants, and its bounded setup cost is justified because callbacks or cheaper in-process tests cannot detect a live VM
Artifact target: Plan/CLI policy-loading cancellation process family under test/ with support under test/support/

### `acquisition-identity`: Cancelled-load byte identity

Covers: `loading-acquisition-order`
Impact: `EXTEND_COVERAGE`
Failure family: cancellation races lose an accepted exact-byte hash or invent a hash for unaccepted late bytes
Failure mode or stable invariant: byte acceptance before cancellation determines hash retention, including delivery before the continuation
Verification owner: Plan loading seam
Current verification gap: ordinary hash tests do not order cancellation against byte delivery
Failing witness: the current loader has no cancelled acquisition outcome; an unconditional null cancellation result cannot satisfy the accepted-success case
Durable and refactor-stable value: public identity can otherwise depend on scheduling; deterministic owner-level cases are cheap and provide protection the process deadline tests cannot reliably schedule
Artifact target: test/plan_test.dart

### `cancelled-work-retirement`: Retire the cancelled loading pipeline

Covers: `loading-quiescence`
Impact: `EXTEND_COVERAGE`
Failure family: a logically cancelled load continues later loading operations or exposes late asynchronous errors
Failure mode or stable invariant: only the already-issued SDK request may finish; no new loader pipeline or global cancellation contamination follows
Verification owner: Plan loading seam
Current verification gap: process exit masks late logical work, and current loader tests have no cancellation
Failing witness: cancellation at a caller alone cannot stop the existing coroutine from continuing after its pending operation completes
Durable and refactor-stable value: low-cost controlled I/O observations guard the actual stop boundary and late-error handling; they avoid asserting gate internals or adding another process scenario
Artifact target: test/plan_test.dart

### `post-plan-retention`: Preserve post-Plan cancellation reports

Covers: `post-load-cancellation`
Impact: `EXTEND_COVERAGE`
Failure family: early-cancellation routing replaces the valid-Plan incomplete result and loses independent Inspection evidence
Failure mode or stable invariant: a post-Plan signal retains incomplete status and reliable findings with INSPECTION_CANCELLED
Verification owner: existing Inspection runtime-failure suite
Current verification gap: the early completed-signal expectations must change and cannot continue proving the post-Plan boundary
Failing witness: a generic cancellation-to-global-error implementation would satisfy early cancellation while violating the existing incomplete-report contract
Durable and refactor-stable value: an independently prepared valid-Plan evidence case prevents loss of findings; reuse the existing fixture/cancellation owner rather than duplicate all runtime failures, keeping added execution and diagnosis cost bounded
Artifact target: test/runtime_failure_test.dart

## Verification Gate

| Check | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- |
| Static analysis | Changed Plan/CLI/Inspection and test support, prepared root package | `dart --suppress-analytics analyze` from repository root | Exit 0 with no analyzer issues |
| Source regression | Whole source suite, existing owner checks and updated early-cancel expectations after fixture preparation | `dart --suppress-analytics test` from repository root | Exit 0; actual passes/failures/skips recorded, no source mutation during the run |
| Contract bundle integrity | Both units' amended normative bundle bytes and existing schema/semantic consumers | `dart contracts/run_tests.dart` from repository root | Exit 0 after manifest integrity and established suites; version metadata preserved and affected revision metadata advanced; finite fixtures are not process/platform proof |
| Package route integrity | Existing SDK-managed installed-command and installation-lifecycle routes | Run the established package-workflow installed-command and lifecycle stages through their current canonical entrypoints, with the candidate revision and existing preparation; do not add a new release route | Actual installed regular/link policy reads and ordinary outputs retain behavior; existing lifecycle evidence remains valid; no bridge, worker protocol, new dependency or publication is introduced |
| Platform evidence accounting | Existing two-SDK Linux/macOS/Windows workflow and capability-dependent signal/FIFO scenarios | Existing package-workflow results identify actual SDK/host, executed scenarios and explicit skips; source results are not substituted for unrun hosts | Every claimed route has direct executed evidence; unsupported SIGINT/FIFO cases remain named gaps and cannot be reported as passes |
| `scope-integrity` | Changed-owner closure and accepted route exclusions | Bounded diff and direct-consumer review against Source Inputs, including callback roots, public mappings, generated receipt and production/test separation | No excluded native/atomic/timeout/embedding infrastructure, unauthorized test seam, competing source or unresolved direct consumer remains |
| Finding disposition | FU-001, the export wording discrepancy, and every concrete implementation/review finding | Deduplicate FU-001 under this contract while active; remove its inventory entry when this owner supersedes it under FOLLOW_UPS rules; close the read-error discrepancy with Unit 1; dispose every later finding under the repository workflow | No required fix is deferred; FU-004/FU-005 are not absorbed; historical evidence and unrelated inventory remain intact |
| Fixed-base review | Integrated changed-owner range | Review the implementation against a fixed base, assessing repository standards and acceptance criteria separately | Both judgments close for the actual integrated range, with every blocking finding resolved |
| Contract integrity | Active contract content and final declared sources | `python3 .agents/skills/change-contract/scripts/contract_lint.py docs/planning/plans/2026-11-28-policy-loading-cancellation.md`; the applicable fresh contract review after any amendment | Structural lint and source-grounded review close for the final active artifact |
| Diff hygiene | Whole change | `git diff --check` | Exit 0 |
| Lifecycle closure | Active contract placement, references and final integration lifecycle | `python3 .agents/scripts/verify_artifacts.py --root .`; manual review against planning-lifecycle and repository-instructions | Active file remains a dated direct child until all required evidence and integration close; then move it to matching history with filename/references preserved; no implementation or platform completion is inferred from authoring or fixture checks |
