# Design sources

These original PikaSkills instructions synthesize the following guidance;
upstream prompts and formal compliance procedures are not reproduced.

- **Task compliance:** [Superpowers, Task Reviewer Prompt](https://github.com/obra/superpowers/blob/main/skills/subagent-driven-development/task-reviewer-prompt.md),
  Spec Compliance and Do Not Trust the Report: compare implementation with the
  task brief and binding constraints; investigate missing, extra or misunderstood
  work and verify implementation claims. Its combined quality review, diff-only
  reading policy and verdict format are not adopted.
- **Consumer outcomes:** [Google, What to look for in a code review](https://google.github.io/eng-practices/review/reviewer/looking-for.html),
  Design, Functionality and Tests: examine actual user-facing behavior,
  integration and whether verification can detect broken behavior.
- **Requirements and evidence:** [NASA, SWE-194 — Delivery Requirements Verification](https://swehb.nasa.gov/spaces/SWEHBVD/pages/102695529/SWE-194%2B-%2BDelivery%2BRequirements%2BVerification),
  Rationale, Guidance and Objective Evidence: relate current requirements and
  approved changes to verification procedures and results. NASA-specific delivery
  gates and mandatory traceability artifacts are not imposed on other projects.

Changes/Audit routing, source authority, completeness statuses and the conditional
Change Contract adapter are PikaSkills workflow choices. The existing contract
rulebook retains ownership of its semantics.
