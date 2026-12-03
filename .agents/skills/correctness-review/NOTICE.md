# Design sources

These original PikaSkills instructions synthesize the following primary guidance;
they do not reproduce upstream prompts or impose language-specific mechanisms.

- **Concrete bugs and evidence:** [OpenAI Codex, Review Rubric](https://github.com/openai/codex/blob/main/codex-rs/prompts/templates/review/rubric.md)
  requires discrete actionable failures, supported scenarios and actual affected
  consumers rather than unstated assumptions. Its priorities, confidence fields,
  JSON schema and diff-only location requirements are not adopted for scoped Audit.
- **Functional review:** [Google, What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html),
  Functionality, Every Line and Context, addresses edge cases, concurrency and
  interactions beyond green tests.
- **Bug and error inspection:** Anthropic's [Code Reviewer](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/feature-dev/agents/code-reviewer.md)
  and [Silent Failure Hunter](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/pr-review-toolkit/agents/silent-failure-hunter.md)
  cover logic, absent values, races, leaks, propagation, fallbacks and cleanup.
  Their scoring, severity, project-specific logging and universal error-feedback
  demands are not imported.
- **Failure invariants and resource ownership:** [C++ Core Guidelines](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines),
  E.4, E.17 and Resource Management, relate error handling to invariants and explicit
  resource ownership. RAII, smart pointers and exception syntax are not universal.
- **Partial effects:** [Microsoft, Restore state when methods don't complete due to exceptions](https://learn.microsoft.com/en-us/dotnet/standard/exceptions/best-practices-for-exceptions#restore-state-when-methods-dont-complete-due-to-exceptions)
  illustrates failure between debit and credit. Compensation depends on the
  operation's contract; external effects are not assumed reversible.
- **Cancellation and dependent work:** [Go, Pipelines and cancellation](https://go.dev/blog/pipelines)
  explains blocked producers and retained resources when consumers stop early.
  Channels and goroutines are examples, not required implementations.
- **Suspension and state:** [Swift SE-0306, Actor reentrancy](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0306-actors.md#actor-reentrancy)
  explains state changes across suspension and logical races despite serialized
  actor execution. Apply only the reviewed runtime's interleaving model.

Changes/Audit routing, read-only authority, named check grouping, coverage and
completion statuses are PikaSkills workflow choices. Existing project contracts
retain authority over outcomes and permitted partial results.
