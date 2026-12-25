# Review Findings

Workers decide local unit findings. Resolve disputes with the reviewer
before rejecting a finding. Lead decides unresolved disagreements,
cross-unit issues and findings from the consolidated final report.

Apply **REQUIRED SUB-SKILL:** receiving-code-review to each new or changed
finding before deciding or assigning work. Stop if unavailable. Verify shared
facts once per current state. Reassess decisions when their basis changes.

Assign exactly one disposition per finding. Link rejected duplicates to the original.

- `ACCEPTED_BLOCKING`: a confirmed contract, correctness, security,
  compatibility, reliability, diff-introduced maintainability,
  required-evidence, or stable-invariant defect;
- `ACCEPTED_ADVISORY`: a concrete improvement not required for safe completion;
- `REJECTED`: an unverified report, equivalent valid implementation, style or
  private-shape preference, speculative hardening, duplicate, unsupported debt,
  or permanent-artifact request without its required admission evidence.

Never derive blocking status from priority. A permanent-artifact request needs
a concrete failure mode and the exact admission key or specific missing or
incorrect admission. Require no admission basis otherwise.

For each `ACCEPTED_BLOCKING` finding, record the requirement, evidence checked,
technical verdict, owning boundary, rejected local patch when relevant and
verification to rerun.

Do not implement `ACCEPTED_ADVISORY` or `REJECTED` findings merely to close the
review. Do not reject a concrete, evidence-backed, durable report solely for
being outside the contract. Route it through `$change-verification`, deduplicate it, or record it in
`docs/planning/FOLLOW_UPS.md` without interrupting the unit.
