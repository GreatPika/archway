# Design sources

- [DCM metric configuration](https://dcm.dev/docs/configuration/configuring-metrics/):
  path-specific thresholds, metric exclusions and non-ignorable metrics.
- [DCM Calculate Metrics](https://dcm.dev/docs/cli/metrics-caclulation/calculate-metrics/):
  suppression mechanisms, file-level metrics and report visibility.
- [SonarQube quality profiles](https://docs.sonarsource.com/sonarqube-server/quality-standards-administration/managing-quality-profiles/understanding-quality-profiles):
  active rules, configurable parameters and inherited configuration.
- [Clippy lint guidance](https://doc.rust-lang.org/stable/clippy/lints.html):
  different expectations for correctness, suspicious, complexity and style lints.
- [SonarQube issue decisions](https://docs.sonarsource.com/sonarqube-server/user-guide/issues/managing):
  false-positive and accepted-issue decisions, permissions and external-tool limits.
- [Microsoft CA1502](https://learn.microsoft.com/en-us/dotnet/fundamentals/code-analysis/quality-rules/ca1502):
  legitimate complexity exceptions, refactoring risk and analyzer false positives.
- [ESLint bulk suppressions](https://eslint.org/docs/latest/use/suppressions):
  staged adoption of rules, shared baselines and stale-entry cleanup.
- [ESLint suppression checks](https://eslint.org/docs/latest/use/configure/rules#report-unused-eslint-disable-comments):
  descriptions and unused-directive detection.
- [Ruff suppression handling](https://docs.astral.sh/ruff/linter/#error-suppression):
  selective suppression, effective configuration and unused-ignore checks.
- [SciTools Deviation Register](https://documentation.scitools.com/reports/Deviation_Register.html):
  suppression inventory, justification records and documentation gaps.

The shared [exception policy](../../rules/static-analysis.md) generalizes PikaSkills consumer
workflows. Evidence-backed justification, review modes, inventory and decision statuses
are PikaSkills policy; native tools define suppression effects and metric semantics.
