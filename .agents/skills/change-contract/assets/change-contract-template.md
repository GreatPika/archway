# Change Contract

## Goal

{{goal}}

## Source Inputs

| Category | Source ID | Location or authority |
| --- | --- | --- |
| Design | `{{design_source_id}}` | {{design_location_or_authority}} |
| Research | none | none |
| PLAN | `{{plan_source_id}}` | {{plan_location_or_authority}} |
| Other | `{{other_source_id}}` | {{other_location_or_authority}} |

## Classification

Profile: `{{profile}}`
Obligations: {{obligations}}

## Decision Trace

| Decision ID | Independent failure family | Source decision | Acceptance or evidence target |
| --- | --- | --- | --- |
| `{{decision_key}}` | {{independent_failure_family}} | {{source_decision}} | `{{decision_target_key}}` |

## Repository Evidence

- `{{evidence_location}}` / {{evidence_surface}}: {{observed_fact}} -> {{contract_consequence}}.

## Boundaries

Owner: {{owner}}
In Scope: {{in_scope}}
Out of Scope: {{out_of_scope}}
Source of Truth: {{source_of_truth}}
Compatibility: {{compatibility}}
Order Constraints: {{order_constraints}}
Temporal Surface Closure: {{temporal_surface_closure}}
All-Or-Nothing Failure Boundary: {{all_or_nothing_failure_boundary}}
Negative Proof And Fixture Quarantine: {{negative_proof_and_fixture_quarantine}}
Bounded Recognition Scope: {{bounded_recognition_scope}}
Work Budget And Cost Displacement: {{work_budget_and_cost_displacement}}

## Execution Units

Maximum of 20 units per contract.

### [ ] Unit 1: {{imperative_unit_title}}

Owner: {{unit_owner}}
Boundary: {{unit_boundary}}
Change: {{unit_change}}

Acceptance Outcomes:

| Outcome key | Starting state | System action | Observable result | Required side conditions |
| --- | --- | --- | --- | --- |
| `{{outcome_key}}` | {{starting_state}} | {{system_action}} | {{observable_result}} | {{required_side_conditions}} |

Depends On: None

## Verification Matrix

| Evidence key | Covers | Evidence class | Requires | Evidence surface | Pre-implementation witness | Pass signal | Evidence constraints and rejected proxy | Adversarial false-positive case and kill signal | Durable impact | Artifact target | Admission |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `{{verification_key}}` | `{{outcome_key}}` | `{{evidence_class}}` | None | {{verification_surface}} | {{preimplementation_witness}} | {{pass_signal}} | {{evidence_constraints_and_rejected_proxy}} | {{adversarial_false_positive_case_and_kill_signal}} | `{{durable_impact}}` | {{artifact_target}} | {{admission_reference}} |

## Permanent Artifact Admissions

{{admission_entries_or_none}}

## Verification Gate

| Check | Stage | Requires | Scope | Future command or evidence | Pass signal |
| --- | --- | --- | --- | --- | --- |
| Finding disposition | reviewed | None | {{finding_scope}} before acceptance | {{finding_evidence}} | {{finding_pass_signal}} |
| Diff hygiene | local | None | Whole change before handoff | `git diff --check` | Exit 0 |
| Lifecycle closure | closure | None | Active contract and source design at closure | {{lifecycle_evidence}} | {{lifecycle_pass_signal}} |
