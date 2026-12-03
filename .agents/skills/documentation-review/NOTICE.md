# Design sources

These original PikaSkills instructions synthesize the following guidance;
upstream prompts and project-specific style requirements are not reproduced.

- **Scoped editorial review and meaning preservation:** [OpenAI Cookbook, Docs Editor](https://github.com/openai/openai-cookbook/blob/main/.codex/skills/docs-editor/SKILL.md)
  and its [editorial checklist](https://github.com/openai/openai-cookbook/blob/main/.codex/skills/docs-editor/resources/style-guide.md)
  cover local rules, technical accuracy, examples, links and concise wording while
  preserving literals, conditions, modality and uncertainty. Cookbook-specific
  publication files, severity labels and automatic edits are not adopted.
- **Implementation and documentation coverage:** [OpenAI Agents JS, Docs Sync](https://github.com/openai/openai-agents-js/blob/main/.agents/skills/docs-sync/SKILL.md)
  and its [coverage checklist](https://github.com/openai/openai-agents-js/blob/main/.agents/skills/docs-sync/references/doc-coverage-checklist.md)
  bounds review by topic or diff, checks documentation against implementation and
  implementation against documentation, and separates audit from authorized edits.
  Its English-only scope, SDK paths and release policy are not universal rules.
- **Reader intent and redundant content:** [Sentry, Technical Documentation](https://github.com/getsentry/sentry-docs/blob/master/.claude/skills/technical-docs/SKILL.md)
  addresses task-oriented organization, repeated examples and concise explanations
  retaining needed context. Its SDK formatting and page patterns are not imposed.
- **Useful context and repeated routes:** [Google, Cross-references and linking](https://developers.google.com/style/cross-references)
  recommends relevant destinations and concise local context, and permits repeated
  links for distinct entry points. The distinction between useful repetition and
  duplicated manual authority is a PikaSkills ownership rule.
- **Task-dependent completeness:** [Diátaxis, How-to guides](https://diataxis.fr/how-to-guides/)
  grounds procedural content in the reader's goal and separates it from tutorials,
  explanation and reference. Its four-part organization is not mandatory.

Changes/Audit routing, read-only authority, source discovery, coverage and completion
statuses are PikaSkills workflow choices. Existing README rules remain their own
canonical source; other document rules remain owned by the target project.
