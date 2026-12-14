# Runtime failures and cancellation

`Inspection.check(RepositorySelection)` owns the report. Its optional test
launcher substitutes only the operating-system process boundary. Production uses
an absolute verified external Dart executable, argv without a shell, an external
working directory and a sanitized environment. No project wrapper or plugin runs.

The invocation-scoped process runner owns the Dart SDK version preflight: five
seconds and 65536 bytes (64 KiB) combined raw stdout and stderr output, with
65536-byte individual stream ceilings. Output exactly at a bound is accepted;
exceeding a stream ceiling takes precedence over the combined ceiling when the
same event crosses both. Success still requires zero exit, stdin closure and
both output EOFs before the deadline, not exit alone.

The runner captures the first failing event at its original guard. Detached typed
limit evidence retains the actual configured bound and scope; a deadline retains
its Duration in microseconds and the then-missing process/pipe completions.
Dart publication identifies the SDK version preflight with
RUNTIME_DEADLINE_EXCEEDED or RUNTIME_OUTPUT_LIMIT_EXCEEDED, including the actual
time/byte bound and stream or combined scope. Each affected project retains one
DART_SDK_UNAVAILABLE stage summary alongside that specific cause and a literal
hint to repair or select an external SDK before rerunning check. Spawn refusals
retain the known operation, exception type and OS code; nonzero exits and
cancellation retain their original operation and reason under the compatible
family code. Arbitrary provider text, arguments and environment values are not
published. Later events do not replace the first cause. Warm projects reuse the
same preparation result and observations without another launch.

Failure/cancellation gets a two-second cleanup window. A rejected spawn has no
child; an unconfirmed spawn/exit emits RUNTIME_CLEANUP_UNCONFIRMED and blocks later
runtime launches. Its separately published diagnostic identifies the same
preflight and never replaces the original failure. Confirmed exit followed by
stalled local stdin/stream disposal does not claim unconfirmed child termination.
A refused later launch keeps the launch-guard operation. A late child receives
best-effort kill/reap. No process-tree or
universal OS cleanup guarantee is claimed.

The executable owns and releases its SIGINT subscription. Cancellation during
synchronous analyzer work is not instantaneous. Independently verified facts and
violations remain in incomplete reports. Invalid policy prevents runtime launch.
The same signal reaches Plan loading on direct policy commands and `check`.
Pending policy type, byte-read and local-reference waits release the logical
result as error/2 with POLICY_LOAD_CANCELLED, without awaiting physical I/O
interruption. A pre-completed signal returns this early error; `check` then
reports policy_valid and analysis_complete false. Once a valid Plan has loaded,
Inspection cancellation remains incomplete/2 with INSPECTION_CANCELLED and
retains independently acquired facts and violations. A byte array accepted
before cancellation keeps its exact policy hash; cancellation before acceptance
leaves that hash null. Synchronous policy parsing/validation reaches a stop
boundary only when control next yields.
After cleanup and output flush the entrypoint exits with its result code; this
prevents an unconfirmed child handle keeping the CLI VM alive, but does not itself
prove child termination. Broken streams/forced termination can prevent delivery.

The declaration cancellation family in `test/dart_declarations_test.dart` delivers
real Futures after Plan loading at source/companion and demanded-target
boundaries. Earlier projects complete cold and warm SDK preparation before the
canceled project's native acquisition. Completed native findings remain;
skipped source collections and target details stay unknown. Synchronous reads
already issued may finish; later independent reads and semantic reductions stop
when the runtime observes delivery. Final input rechecks remain permitted.
These bounded native hooks do not establish exact inner-phase OS signal timing;
the compiled policy-loading SIGINT family and actual executable process suites
own their separate signal and terminal framing evidence.

Run `dart test test/runtime_failure_test.dart` for deterministic OS-boundary faults
and the retained process suites for actual exit/EOF/cancellation behavior. Preserve
real subprocess tests and no-project-code tripwires when changing the runner.
The controlled runner cases vary actual Duration and stdout/stderr/combined
bounds and independently sized chunks, including exact-bound success and the
first-event precedence. Inspection cases check the real five-second/65536-byte
preflight configuration, warm project attribution, independent cleanup and late
arrival. A separately compiled native tripwire supplies the real nonzero-exit
witness. Controlled fault evidence does not establish installed execution,
unexecuted platforms or universal cleanup. Original TS-helper transport limits
are not a supported interface in this branch.

Inspection observes cancellation at its existing stage boundaries: policy
observation after accepted Plan loading, source enumeration, project admission,
assignment, source acquisition, terminal session retirement, conflict
qualification/assessment and final input revalidation. INSPECTION_CANCELLED names
the stage where delivery was observed and the actual retained known-file,
analyzed-file, fact and project counts, including zero. These counts describe
qualified report evidence, not a forecast of skipped work. Existing coverage
retains each project's actual status, candidates and progress. Start no new
optional acquisition after observed delivery; already-issued work can settle.
Retirement and independent final replay remain mandatory. A cancelled SDK
preflight keeps its original runtime cause and any independent cleanup finding;
the final cancellation diagnostic does not replace either one. Independently
known violations and positive facts survive; absence-based reachability warnings
are published only after the original completeness predicate succeeds.

After terminal retirement, merge and qualify conflicting original observations
before Assessment. INPUT_CHANGED uses the ledger's existing safe location and
identifies earlier incompatible suppliers separately from changes found during
final replay. A conflict survives even when final bytes match the first supplier.
Only actual participants in an incompatible route, canonical or old-hop bucket
contribute project IDs; unrelated successful observations do not become causal.
Late changes never reassign files or requalify already retained findings. Distinct
external resources retain their absolute encoded URIs in messages and null
repository paths, so exact-value normalization cannot collapse them.

Final replay resets rechecked to false on every invocation and uses the sole
existing every-original-row/every-old-hop traversal, in original order. Each
failed attempt synchronously appends detached operation, actual resource, safe
reason and recovery evidence to the optional Inspection collector. The fixed
collector has no caller-provided executable callback or mutable ledger access.
Every distinct failure reaches tool_errors as INPUT_RECHECK_FAILED, even when
several attempts fail; later checks and actual changed inputs survive. No second
pass, retry or diagnostic probe is issued. Expected negative-route and
InvalidIntermediate comparisons retain their existing change verdicts. Without
the collector, traversal still finishes before rethrowing the first original
exception with its original stack. A previous successful replay cannot leave
rechecked true after a later failure. Only a traversal with no failed attempt sets
it true; actual changes independently prevent complete. After replay, finalize
the original completeness conjunction and status/exit precedence. Unexpected
failures outside existing catches continue to propagate.

The [public identity and conflict decision](../../contracts/json/decision.md#input-identity-and-determinism)
owns wire semantics; the [filesystem guide](filesystem-io.md) owns physical
route, kind, alias and working-copy limits. This guide owns runtime and
cancellation recovery. Refresh contracts/manifest.json only when its normative
bundle bytes change, retaining policy/public schema versions.

Record actual host, commands, passes and skips. Socket/trace restrictions and
unrun macOS/Windows cases are gaps, not successful acceptance. Inspection performs
no dependency download/preparation, generation or project execution; a claimed
syscall/network trace must actually have completed.
