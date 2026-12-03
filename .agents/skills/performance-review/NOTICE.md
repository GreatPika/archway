# Design sources

These original PikaSkills instructions synthesize the following engineering
guidance; they do not reproduce upstream code or prescribe its language-specific
implementations.

- **Algorithms, repeated work, API costs, memory, coordination and code size:**
  [Jeff Dean and Sanjay Ghemawat, Performance Hints](https://abseil.io/fast/hints.html),
  updated December 16, 2025. The guide covers estimation, profiling, bulk APIs,
  data representation, allocations, unnecessary work, generated code and
  synchronization. Its concrete examples mostly concern single-binary C++;
  its scope excludes distributed-system and ML-hardware tuning.
- **Data access:** [Microsoft, Efficient Querying](https://learn.microsoft.com/en-us/ef/core/performance/efficient-querying)
  explains query plans, indexes, round trips, fetched data, buffering and streaming
  tradeoffs. EF-specific APIs are not requirements of this skill.
- **Blocking and critical paths:** [Node.js, Don't Block the Event Loop](https://nodejs.org/learn/asynchronous-work/dont-block-the-event-loop)
  and [Flutter, Performance best practices](https://docs.flutter.dev/perf/best-practices)
  illustrate shared execution threads and frame work; apply the reviewed runtime's
  execution model.
- **Backpressure:** [Node.js, Backpressuring in Streams](https://nodejs.org/learn/modules/backpressuring-in-streams)
  explains accumulation when producers outpace consumers.
- **Measurement limits:** [Abseil, Beware microbenchmarks bearing gifts](https://abseil.io/fast/39)
  explains why isolated benchmark results may disagree with whole-application
  performance.

The review-only boundary, Changes/Audit modes, coverage, finding admission and
completion statuses are PikaSkills workflow choices. Source-backed estimates
and measured effects remain distinct; no universal workload or improvement
threshold is imported from the examples.
