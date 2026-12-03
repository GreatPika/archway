# Attribution

Derived from [OpenClaw test-audit skill](https://github.com/openclaw/openclaw/tree/ffd163fb3214a498867ec997db413324a7a57ff6/.agents/skills/test-audit).
The [upstream MIT license](https://github.com/openclaw/openclaw/blob/ffd163fb3214a498867ec997db413324a7a57ff6/LICENSE) is included verbatim in [LICENSE](LICENSE).

These upstream references were verified on 2026-11-02. This local adaptation
preserves project-independent workflow and Codex integration changes; it is not
represented as an unchanged copy of that revision.

Peter Steinberger's [authoring-gate change](https://github.com/openclaw/openclaw/commit/a8714eea9a15adb80dffaebe5883229382635a0b)
records the upstream test-audit workflow. The copyright holder is retained exactly
as stated in the upstream LICENSE: OpenClaw Foundation.

The local workflow is named `test-review` and separates read-only Changes/Audit
from explicitly assigned caller-owned pruning. Shared
[testing rules](../../rules/testing.md) combine its proof-quality guidance with
PikaSkills' marginal-value policy; admission, retention and retirement use that
single owner. The campaign retains baseline, keeper and preservation checks
without imposing a repository-specific branch or landing workflow.
