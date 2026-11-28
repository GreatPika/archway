---
name: change-verification
description: Use before declaring a repository change complete; follow the target repository's local verification rules.
---

# Change Verification

Read `.agents/rules/verification.md` relative to the root of the target repository
and execute the entire process defined there.

If the file is missing, report that local verification rules are not defined and
do not claim successful verification.
