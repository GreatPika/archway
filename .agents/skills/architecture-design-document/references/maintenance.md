# Architecture Design Skill Maintenance

Read this file only when changing this skill's resources or active artifact form. It is
not runtime authoring or review guidance.

When changing shared semantics or reading routes, read all of `design-rules.md` and
every affected procedure. Keep shared architecture criteria in `design-rules.md`,
mode-specific procedures in their own files, and each meaning at one owning source.

## Resource Ownership

| Resource | Stable v5 concern | Parent route | Consumers | Update trigger | Verification owner |
| --- | --- | --- | --- | --- | --- |
| `design-artifact-schema.json` | Exact `architecture-design/v5` form, profiles, grammar, mappings, and projections | Architecture Design form | Linter, template, authoring, review | A form, profile, field, reference, mapping, or projection changes | Schema-preflight and design-lint tests |
| `../scripts/design_lint.py` | Mechanical schema/vocabulary/template/artifact validation, eligible index normalization, and controlled CLI | Architecture Design form | All runtime modes | Deterministic parsing, validation, diagnostic, index-normalization, or CLI behavior changes | Design-lint tests |
| `../assets/design-artifact-template.md` | Canonical writable v5 skeleton and marker placement | Architecture Design form | Authoring and template lint | Schema-owned section, field, table, record, or marker placement changes | Exact schema/template marker parity and template lint |
| `design-rules.md` | Shared architecture criteria, evidence, selected solution, pressures, decisions, gates, assurance, handoff, blockers, diagrams, final consistency and reading routes | Architecture Design semantic rules | Authoring and review modes | A shared semantic rule or reading trigger changes | Independent terminal semantic review; whole-skill procedure audit and real use |
| `authoring.md` | Write-capable evidence, decision, admission, repair, terminal reviewer orchestration | Create/update/repair workflow | Create/update and repair modes | Intake, brainstorming, authoring order, registration, admission, repair, terminal review orchestration changes | Whole-skill procedure audit and real use |
| `reviewing.md` | Lint-first independent terminal whole-design audit, blocked routes, and exact output | Terminal review workflow | Review-only and terminal repair re-review modes | Full-artifact evidence checks, semantic audit, routes, output, or repair boundary changes | Whole-skill procedure audit and real use |
| `maintenance.md` | Skill-resource ownership, artifact-form maintenance routing, and form-version lifecycle | Architecture Design skill maintenance | Skill maintainers | A resource owner, maintenance route, or form-version lifecycle changes | skill tests |
| `../../change-contract/references/contract-vocabulary.json` | Canonical Profile, Obligations, and no-obligation tokens | Change Contract vocabulary | Contract/design authoring, review, schema, and lint | A canonical contract token is introduced, renamed, or retired | Contract-lint and design-lint integration tests |

## Artifact-Form Version Lifecycle

Changing an existing field/projection's meaning or invalidating artifacts conforming
to the declared form is form-breaking; fixing enforcement of an unchanged rule is not.
Form-breaking changes require an explicit version decision and a new schema identity.
Before that transition, obtain the active design set under
`docs/planning/README.md`.
In the same atomic transition, every member of that set must receive an explicit
disposition under that decision—for
example migration to the new sole active form, retirement from active registration, or
another authorized terminal disposition—so no repository state exposes mixed active
formats. This lifecycle rule does not authorize multi-version runtime support.

The v5 transition removes comparative F/M records, Candidate Analysis, decision
Form/Realizes fields and the Solution Proportionality gate. Preserve selected
commitments, accepted constraints, pressures and blockers when migrating an active
v4 design; update typed references and revalidate the complete v5 artifact. Historical
artifacts retain their original form. Installation does not migrate or retire designs.
