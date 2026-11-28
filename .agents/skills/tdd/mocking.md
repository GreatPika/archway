# Substituting Dependencies in Tests

Use real domain code by default. Substitute a dependency only at a confirmed
test seam where the test would otherwise depend on an operating-system service,
plugin, persistent storage, time, randomness, or a future external
service.

## Boundaries

- File-system and persistence effects. Prefer a real temporary or in-memory
  implementation when it is cheap and proves the required behavior; use a fake
  when the test must control an error or an unavailable platform service.
- Time and randomness, when they affect observable behavior.
- A network service.

Do not
replace real rendering, domain behavior, or a native resource lifetime
with a call counter when the real path is practical to exercise.

## Inject External Effects Normally

For new code that owns an external effect, pass a narrow, operation-specific
boundary through normal application composition. Do not create a broad wrapper
or a test-only constructor parameter. A third-party plugin singleton is already
an external seam; use its established platform interface and restore it after
the test.

## Fakes at Narrow Ports

Do not substitute an internal collaborator merely to assert its implementation
calls. A port may still have a fake when it is the confirmed
public seam through which a test controls a platform or external effect.

Use a hand-written `Fake` or `Stub` by default. Keep it local to one proof
unless several tests share the same stable semantic seam. Give it the exact
responses and observable state that the test needs; it must not reproduce the
production algorithm. When replacing a plugin singleton, restore its previous
instance in `tearDown`. A call count or captured argument may support an
assertion, but never be the only observed outcome.

## Mocking Libraries

Do not add `mocktail` or `mockito` merely to avoid a small fake. Consider a
mocking library only when a third-party boundary needs many independently
configured responses or interaction assertions and a hand-written fake would
obscure the test. If one is adopted, use it only at that boundary, not for
internal domain collaborators.

## Operation-Specific Ports

If the product later adds a network integration, expose typed operations for
the required actions rather than a generic fetcher with conditional test setup.
Each fake should return one known shape, so the exercised external operation
and its failure behavior remain visible in the test.
