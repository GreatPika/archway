# Static analysis

Apply these rules when addressing static-analysis diagnostics or authoring/reviewing
their suppressions, including lint and metric checks. Project configuration owns
enabled checks, metric definitions and thresholds; project exception requirements
also apply. Required checks remain binding until an exception is permitted.

## Justified exceptions

### Diagnostic applicability

Establish what the diagnostic means and whether it applies to the affected code.

### Justification validity

An exception needs an evidenced reason: a design or compatibility trade-off,
an analyzer limitation, or a project-approved deferral. Compare design trade-offs
with a reasonable correction. Verify analyzer limitations against the affected
version and behavior; verify deferrals against the owning decision, scope and any
review/removal conditions. Generated or externally owned code needs evidence of
its source and editing constraints.

### Safety and accepted risk

For correctness or security diagnostics, establish why the warned failure cannot
occur under the applicable contracts, or verify authorized acceptance of that
specific risk under project policy. Readability alone does not establish safety.

### Recorded rationale

Record the reason beside the suppression or in the project's supported exception
record; a generic dismissal of the warning is insufficient.

### Obsolete suppressions

Remove suppressions shown to be obsolete or ineffective in the relevant analyzer
and build configurations.

## Suppression scope

Suppress only the specific rule/metric for the code needing the exception, using
the narrowest supported mechanism. File-level checks may require file-level
exceptions. A local exception does not justify disabling unrelated checks,
excluding an entire file or relaxing shared thresholds. Broader exceptions need
evidence covering their entire scope and any required project approval.

### Recurring exceptions

When the same exception recurs across files, reassess the shared abstraction,
boundary or analyzer policy. Repetition alone justifies neither more local
ignores nor changing global policy.

## Metric-specific decisions

Metrics are investigation signals, not design targets. Improve the owning design
when a warning exposes a real problem. Preserve cohesive code when splitting or
wrapping it merely lowers a number. A threshold violation alone neither proves
a design defect nor justifies suppressing it.
