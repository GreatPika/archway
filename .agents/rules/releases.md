# GitHub release notes

Keep published history in [GitHub Releases](https://github.com/GreatPika/archway/releases).
Draft in English outside the repository. Never move or reuse a published tag.

## Link every change

End each change bullet with one link in parentheses, or two for grouped changes.
Prefer the merged PR (`#123`). Otherwise link the full commit SHA and show its
first seven characters in code font. Extend the prefix until unique. Verify
each link against the change and the release range.

## Prepare and publish

- During preview, bump the minor version for features or breaking changes and
  the patch version for compatible fixes. Skip internal-only releases.
- [Prepare the version](../../tool/ci/README.md#preparing-package-release-identity)
  and pin the README install command to the same tag. Test the candidate and
  its examples before tagging. Verify public installation in tag CI before publishing.
- Use tag `vX.Y.Z` and title `Archway X.Y.Z`. Mark previews as prereleases.
- Lead with `## Breaking Changes` when needed. Identify affected users and give
  migration steps for SDK, policy, command and output changes.
- Use `## New Features`, `## Bug Fixes` and `## Documentation` in that order.
  Skip empty sections. Group changes since the previous tag by user outcome.
  Aim for three to five short bullets overall.
- End with a `Full Changelog` link comparing the two tags, or link the tagged
  source for the first release. Verify links and report checks and skips separately.
