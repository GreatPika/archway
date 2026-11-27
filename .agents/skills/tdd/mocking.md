# Substituting Dependencies in Tests

Use real domain code by default. Substitute a dependency only at a confirmed
test seam where the test would otherwise depend on an external process,
platform service, persistent storage, time, randomness, or unavailable service.

## Choose the boundary

- For file-system and persistence effects, prefer a real temporary or
  in-memory implementation when it is cheap and proves the required behavior.
  Use a fake when the test must control an error or unavailable service.
- Control time and randomness only when they affect observable behavior.
- Substitute network or platform services at their public boundary.
- Exercise real internal behavior when practical; a call counter alone does
  not prove the outcome.

## Inject external effects normally

For new code that owns an external effect, pass a narrow, operation-specific
boundary through normal application composition. Do not add a broad wrapper or
test-only constructor parameter. If an external dependency exposes a supported
replacement seam, use it and restore any process-wide state after the test.

## Fakes at narrow ports

Do not substitute an internal collaborator merely to assert its calls. A
project-owned port may have a fake when it is the confirmed public seam through
which a test controls an external effect. Hand-written fakes or stubs are
usually sufficient. Keep one local to a proof unless several tests share the
same stable semantic seam. Give it only the responses and observable state the
test needs; it must not reproduce the production algorithm.

A call count or captured argument may support an assertion, but never be the
only observed outcome. Use a mocking library when a third-party boundary needs
many independently configured responses or interaction assertions and a
hand-written fake would obscure the test. Do not use it to mock internal domain
collaborators.

## Operation-specific ports

Expose operations for required external actions rather than a generic fetcher
with conditional test setup. A fake should return a known response for the
exercised operation so its behavior and failure path remain visible.
