# Runtime failures and cancellation

`Inspection.check(RepositorySelection)` owns the report. Its optional test
launcher substitutes only the operating-system process boundary. Production uses
an absolute verified external Dart executable, argv without a shell, an external
working directory and a sanitized environment. No project wrapper or plugin runs.

The invocation-scoped process runner owns the Dart SDK version preflight: five
seconds and 64 KiB combined raw output. Exceeding the limit, nonzero exit,
missing/wrong SDK or cancellation produces explicit incomplete evidence.
Failure/cancellation gets a two-second cleanup window. A rejected spawn has no
child; an unconfirmed spawn/exit emits RUNTIME_CLEANUP_UNCONFIRMED and blocks later
runtime launches. A late child receives best-effort kill/reap. No process-tree or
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
Original TS-helper transport limits are not a supported interface in this branch.

Record actual host, commands, passes and skips. Socket/trace restrictions and
unrun macOS/Windows cases are gaps, not successful acceptance. Inspection performs
no dependency download/preparation, generation or project execution; a claimed
syscall/network trace must actually have completed.
