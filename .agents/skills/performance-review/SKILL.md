---
name: performance-review
description: Review performance in code changes or a scoped audit.
---

# Performance Review

Review read-only. Evaluate execution time, throughput and resource use against
the project's workloads, budgets and runtime behavior.

## Scope

- **Changes:** review problems introduced or worsened by the assigned diff, unit
  or commit range, including effects on callers and dependencies.
- **Audit:** review existing code throughout the requested scope.

Honor an explicit mode. Otherwise use Changes for a comparison and Audit for
files, directories or symbols; default to Changes. Without a target, Changes
compares HEAD with staged, unstaged and untracked source changes. Resolve other
comparison endpoints before reviewing; ask the caller about missing or
contradictory inputs. Audit requires a scope.

## Review

1. Inventory scoped files and declarations. Use Serena LSP to trace entry points,
   callers, data flow and dependencies under the
   [repository inspection rules](../../rules/repository-inspection.md).
   Read scoped source files and files containing scoped declarations in full.
   Establish relevant input sizes and distributions, call frequency, concurrency,
   resource limits and runtime/library semantics from project evidence. Include
   startup, batch, library and development-tool paths when in scope. Record the
   source and supporting evidence state. Adjacent code supplies evidence without expanding
   the assigned scope.
2. Apply every relevant check below to each scoped unit. Trace the costly work
   through its consumers and existing mitigations, including caching, batching,
   limits and lazy evaluation. Use available profiles, traces, query plans and
   benchmarks; distinguish measured results from code-backed estimates.
   Request missing measurements when they determine the conclusion. Run checks
   only within the caller's authorized read-only scope.
3. Confirm that reviewed source and supporting evidence still match their
   recorded state before reporting.

## Checks

- **Algorithms:** evaluate time and space growth at supported input sizes.
  Inspect repeated scans, searches, sorts and combinatorial work; distinguish
  necessary processing from avoidable amplification.
- **Repeated work:** inspect repeated parsing, validation, computation,
  initialization, rebuilding, logging and instrumentation. Check work performed
  before it is needed, after cancellation or repeatedly for unchanged inputs.
  Check fast paths against actual case frequencies and the cost of the general path.
- **API and data movement:** inspect per-item boundary crossings, I/O round
  trips, queries, transfers, serialization and copies. Check fetched versus
  consumed data and existing query/index behavior; evaluate batching or streaming
  against latency, memory and required ordering.
- **Memory:** inspect allocation churn, container growth, representation size,
  locality, buffering, retained objects and resource release. Reuse, pools and
  caches must account for retained capacity and lifetime as well as allocation savings.
- **Critical paths:** trace dependencies that determine response, frame, startup
  or job time. Inspect blocking work on shared execution threads and avoidable
  serialization; distinguish reduced latency from reduced total resource use.
- **Concurrency:** inspect contention, expensive work under locks, task granularity,
  scheduling overhead, fan-out, queues and pool limits. Weigh lock amortization
  against longer hold times; preserve cross-shard invariants when sharding.
  Investigate false sharing for independent concurrent accesses involving writes.
  Evaluate parallelism against available CPU, memory bandwidth and downstream capacity.
- **Code footprint:** where relevant, inspect generated code, specialization,
  inlining and dependency size for build/load costs, memory and instruction-cache
  pressure. Use the target runtime's behavior rather than source length.
  Require profiles for rewrites aimed at compiler behavior; inspect generated
  code when available.

## Findings and completion

A finding identifies a location, reachable workload or supported usage, the cost
mechanism and consequence, and a correction direction with its tradeoffs.
Ground impact in measurements or a source-backed operation/space estimate with
explicit assumptions; label estimates and unknowns. Assess benefit against added
complexity, memory, coordination and compatibility while preserving behavior,
ownership, lifetimes and diagnostic obligations.

Small cumulative costs and library code can matter without a single hotspot.
Treat patterns as investigation leads; neither a pattern nor an isolated
microbenchmark establishes an application-wide regression. Use representative,
comparable measurements for numerical speedup claims. Missing decisive evidence
remains unresolved rather than becoming a finding or a clean verdict.

Use descriptive finding titles without severity labels.
Report mode, scope, comparison for Changes, reviewed state, coverage, findings
and unresolved checks with the evidence needed to resolve them. Group units only
when their reviewed checks and conclusions match. Use `COMPLETE` when every
scoped unit has been checked, decisive questions are resolved and evidence is
unchanged; otherwise use `INCOMPLETE`, retaining established findings.
A complete review without findings says `No performance issues found in scope.`
