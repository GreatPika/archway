# GitHub release notes

Keep published history in [GitHub Releases](https://github.com/GreatPika/archway/releases).
Draft in English outside the repository. Cover changes since the previous tag
using the [Codex format](https://github.com/openai/codex/releases/tag/rust-v0.177.0).

- Use tag `vX.Y.Z` and title `Archway X.Y.Z`. Mark previews as prereleases.
- Lead with `## Breaking Changes` when needed. Explain who is affected, what
  changed and how to migrate, including policy, JSON or SDK requirements.
- Use `## New Features`, `## Bug Fixes`, `## Documentation` and `## Chores`
  in that order. Skip empty sections. Group related changes into one short
  bullet per outcome, ending with PR references like `(#123, #124)` or commit links.
- End with `## Changelog`. Write `Full Changelog:` followed by the GitHub
  comparison URL for the previous and current tags, then list merged PRs
  as `- #123 Title @author`. For the first release, link the tagged source.
- Verify the tag, version, links and examples against the
  [release candidate](../../tool/ci/README.md#preparing-package-release-identity).
  Report only checks actually run and identify relevant skips.
