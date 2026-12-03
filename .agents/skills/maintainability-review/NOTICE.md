# Design sources

These original PikaSkills instructions synthesize the following guidance.
Upstream code, language-specific style rules and review scoring systems are not
reproduced.

- **Complexity and overengineering:** [Google, What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html),
  Design and Complexity: fit the system and current needs; inspect unnecessary
  generality and the difficulty of understanding or changing code.
- **Need, placement and proportionality:** [OpenAI Agents SDK, Maintainer Evaluation Framework](https://github.com/openai/openai-agents-python/blob/main/.agents/skills/maintainer-review/references/evaluation-framework.md),
  Unmet need and alternative design gate; PR quality and value; Better-alternative
  prompts: examine existing capability, the invariant's owning layer and permanent
  maintenance cost. SDK-specific merge policy is not part of this skill.
- **Useful simplification:** [Anthropic, code-simplifier agent](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/code-simplifier/agents/code-simplifier.md):
  reduce redundant complexity while preserving behavior and useful abstractions.
  PikaSkills uses read-only findings rather than autonomous refactoring.
- **Wrong abstractions:** [Sandi Metz, The Wrong Abstraction](https://sandimetz.com/blog/2016/1/20/the-wrong-abstraction):
  shared code can accumulate incompatible variations; textual duplication alone
  does not justify an abstraction.
- **Smells and evidence:** [Martin Fowler, Code Smell](https://martinfowler.com/bliki/CodeSmell.html):
  a smell warrants investigation of an underlying problem.
- **Legitimate migration complexity:** [Martin Fowler, Branch By Abstraction](https://martinfowler.com/bliki/BranchByAbstraction.html):
  abstraction layers and coexisting implementations can support gradual migration.
- **Failure handling:** [Abseil, Status User Guide](https://abseil.io/docs/cpp/guides/status),
  Checking Errors and Ignoring Status Results: handle failures at the appropriate
  layer; deliberately ignoring an error can be valid, for example for a cache.

The Changes/Audit modes, review boundary, coverage, finding admission and
completion statuses are PikaSkills workflow choices. Maintenance consequences
can establish a finding without an observed runtime bug.
