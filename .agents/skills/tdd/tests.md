# Good and Bad Tests

Use the real public interface and substitute only an external effect at a
confirmed seam. The example concerns a file-selection operation whose caller
receives either a selected file, cancellation, or an error.

## Behavior-focused test

```text
Given: the external selector reports cancellation
When: the caller invokes the public select-file operation
Then: the caller receives the documented cancellation result
```

This test observes a contract the caller uses. It survives changes to the
adapter's internal calls. The test fixture restores any replaced process-wide
selector after the scenario.

## Implementation-detail test

```text
Given: a mock external selector
When: the public select-file operation runs
Then: the mock's call counter equals one
```

The test may stay green when cancellation, selected content, or error handling
is wrong. A captured argument or call count can support a behavior assertion
but should not be its only observed outcome.

Red flags:

- mocking an internal collaborator;
- testing a private method;
- asserting only call counts or internal order;
- breaking under a behavior-preserving refactor;
- naming the implementation step rather than the promised behavior;
- reading storage or dependency state instead of the public result.

## Tautological test

```text
Bad:  assert(result.status == result.status)
Good: assert(result.status == documented_cancelled_status)
```

The good expectation comes from an independent contract value. The bad
expectation repeats the result and cannot detect a regression.
