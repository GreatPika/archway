---
name: change-verification
description: Use before declaring a repository change complete; follow the target repository's local verification rules.
---

# Change Verification

Read `.agents/rules/verification.md` relative to the target repository root.
If the file is missing, report that local verification rules are not defined and
do not claim successful verification.

Run checks required for this diff at their assigned stage. Reuse passing
results for unchanged inputs. Parallelize independent checks only within
a step where allowed.

## Local verification

1. Run fast checks, fix failures and confirm they pass.
2. Only then start expensive checks on frozen inputs.

Local success permits handoff and review. Workers return local results
and leave CI to the caller.

## Required CI — main agent or contract Lead only

Run each required CI check at the first stage that can prove its target,
after local checks and any review and fixes. Explicit project or contract
stages take precedence. Use the reviewed snapshot, including a candidate
commit if CI needs one. Publish only with authorization.

For the target revision, reuse passing CI results, await active runs and
start only missing checks. Retry infrastructure failures once service resumes.
After fixes, repeat affected checks and any required review before retrying CI. Report pending
or failed required CI and withhold completion until it passes.
