# Architecture decisions

Read the applicable **accepted** decision before changing a boundary. Add an
ADR when a choice constrains future work and its reason would be hard to
recover from code. Keep exact behavior in [contracts](../../contracts/README.md)
and internal limits with their implementations and tests. The
[root policy](../../architecture.yaml) maps modules to source paths and contracts.

## Format

Use the next stable `ADR-NNNN-short-slug.md` for one decision.
Keep every header field and all five sections in the order shown in
[ADR-0004](ADR-0004-share-plan-decisions.md).
Date records acceptance. Where no approval date was recorded, use the date
the decision took effect. Implementation state is `modeled`, `partially implemented`
or `implemented`. Keep accepted owners current using repository-relative paths.
Explain the choice in the record itself.

## Lifecycle

- **accepted** governs current work. Correct paths, typos and implementation
  state in place. Change the substance through a new decision.
- **superseded** points to one successor. In the same change list all replaced
  IDs under the successor's `Supersedes`, separated by comma and space.
- **retired** ends a decision without replacement. Set `Retired on` and leave
  `Superseded by` as `none`.

Keep superseded and retired records unchanged for historical context. Never
reuse IDs. Use `none` for inapplicable fields. List every record once in ID order.
Run `python3 tool/validation/verify_adr.py` from the repository root.

## Catalog

- [ADR-0001: Select the Dart adapter in the CLI](ADR-0001-select-dart-in-cli.md)
- [ADR-0002: Recheck every original input route](ADR-0002-recheck-original-inputs.md)
- [ADR-0003: Bound concurrent Dart acquisition](ADR-0003-bound-dart-acquisition.md)
- [ADR-0004: Use one permission decision for queries and inspection](ADR-0004-share-plan-decisions.md)
- [ADR-0005: Separate evidence collection from policy assessment](ADR-0005-separate-acquisition-and-assessment.md)
- [ADR-0006: Classify dependencies from the resolved package instance](ADR-0006-prove-package-origin.md)
- [ADR-0007: Admit Dart SDKs by language capability](ADR-0007-admit-sdk-by-capability.md)
- [ADR-0008: Use Dart filesystem APIs for inspection and writes](ADR-0008-use-dart-io.md)
- [ADR-0009: Allow adapter preparation during shared file discovery](ADR-0009-overlap-adapter-preparation.md)
- [ADR-0010: Compose private inspection bindings](ADR-0010-compose-private-inspection-bindings.md)
- [ADR-0011: Share bounded acquisition across private bindings](ADR-0011-share-bounded-acquisition.md)
- [ADR-0012: Isolate bounded execution](ADR-0012-isolate-bounded-execution.md)
- [ADR-0013: Admit a guarded TypeScript binding](ADR-0013-admit-guarded-typescript.md)
- [ADR-0014: Replace public contracts together](ADR-0014-replace-public-contracts.md)
- [ADR-0015: Qualify mixed checks](ADR-0015-qualify-mixed-checks.md)
- [ADR-0016: Separate language evidence from architectural decisions](ADR-0016-language-adapter-responsibilities.md)
