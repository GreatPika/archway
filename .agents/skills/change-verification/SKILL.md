---
name: change-verification
description: Use before declaring a repository change complete; follow the target repository's local verification rules.
---

# Change Verification

Read `.agents/rules/verification.md` relative to the target repository root.
Run all checks required by local rules and the workflow for this diff and
stage in order. Parallelize independent checks only within a step where allowed.

1. Run fast checks, fix failures and confirm they pass.
2. Only then start expensive checks on frozen inputs.

If the file is missing, report that local verification rules are not defined and
do not claim successful verification.
