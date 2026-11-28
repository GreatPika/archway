# Good and Bad Tests

Use the real interface and substitute only the external plugin
boundary.

## Good Tests

**Behavior-focused**: observe the result the caller receives, not the adapter's
internal plugin call.

Characteristics:

- Tests behavior users or callers care about.
- Uses a public interface.
- Survives an internal refactor of the adapter.
- Describes what happens, not how it is implemented.
- Has one logical outcome.

## Bad Tests

**Implementation-detail tests**: coupled to internal structure rather than the
caller-visible result.

The test may remain green even if cancellation, selected bytes, or error
redaction is wrong. A captured argument or call count can support a behavior
assertion, but it must not be the only observed outcome.

Red flags:

- Mocking an internal collaborator.
- Testing a private method.
- Asserting only call counts or order.
- A test that breaks when a refactor preserves behavior.
- A test name that describes how rather than what.
- Reading plugin or storage state instead of the public result.

**Tautological tests**: their expected value comes from the result under test,
so they pass by construction.
