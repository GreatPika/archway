# Integrating a language

Use this guide to design, implement and review an adapter under
[ADR-0016](adr/ADR-0016-language-adapter-responsibilities.md).
Only Dart uses its native analyzer in place of Tree-sitter and SCIP.

Define the supported project layouts, tool versions, configurations, dependency
forms and package sources in the language design. For each proposed addition,
name the required outcome, the gap in existing support and a case that exposes
it. Omit additions without all three.

## 1. Reuse existing capabilities

| Archway provides | The adapter supplies |
| --- | --- |
| [Plan](../lib/src/core/plan/plan.dart) decides ownership and permissions for existing and planned paths. | A static project format usable without language tools. |
| [Inspection](../lib/src/inspection/inspection.dart) discovers files and coordinates project sessions. | Configuration identities and source membership for each context. |
| [Execution](../lib/src/execution/) schedules bounded work. [Runtime](../lib/src/runtime/runtime_process.dart) manages child processes and cancellation. | Language operations, tool requirements and cleanup. |
| [Observations](../lib/src/observations/observed_inputs.dart) rechecks original inputs. | Records of reads and probes that affect results, including failed lookups. |
| [SCIP](../lib/src/adapters/scip/scip.dart) decodes indexes, normalizes coordinates and matches candidates. | The index, Tree-sitter sites and any necessary resolution evidence. |
| [Assessment](../lib/src/core/assessment/assessment.dart) assigns files and checks declarations, structure, cycles, reachability and coverage. | Facts and gaps for each source and context, plus requested declarations. |
| [CLI](../lib/src/cli/cli.dart) runs queries, checks and exports for all languages. | One binding shared by policy loading and inspection. |

## 2. Implement the language semantics

1. Define [`ProjectFormat`](../lib/src/core/plan/project_format.dart) with source
   extensions, manifest and declaration sections, package names, namespaces and
   specifier comparison. Declare configuration, multiple contexts and type-only
   support where applicable.
2. Use `ProjectRequest.expectedFiles` as supplied, even when the compiler
   excludes files. Report all context memberships and discovery failures.
   Let Assessment distinguish missing, failed and ambiguous assignments.
   Never install dependencies, run generators or execute project code.
3. Use the language's Tree-sitter grammar to find dependency sites independently
   of SCIP. Preserve the operand range, specifier, relation, graph participation
   and type-only semantics. Flag unsupported or ambiguous sites as gaps.
4. Match sites to SCIP candidates with `ScipIndex.join` against the same source
   bytes and context. Supply language resolution when the index alone cannot
   establish the target. Classify local files, external packages and builtins
   by resolved identity. A package name alone cannot prove origin.
5. For each named dependency that needs an entry file, set `entryFile` or
   `entryFileFailure` on its `DirectNamedTarget`. Supply requested manifest
   declarations separately. Locate gaps and give recovery steps.

## 3. Connect the adapter

- Create an [`InspectionAdapterBinding`](../lib/src/inspection/inspection_adapter_binding.dart)
  with the format, version, diagnostics and opener. For each admitted request,
  return a [`ProjectSession`](../lib/src/core/assessment/project_evidence.dart)
  tied to that request. Record context membership at admission, collect facts
  in `ProjectEvidence` during acquisition and release resources on retirement.
- Check ownership and imports against the [root policy](../architecture.yaml).
  Use the [guarded Node session](../lib/src/adapters/guarded_scip/session.dart)
  only for compatible tools. A different runtime still needs bounded execution,
  verified inputs and cancellation. Justify any separate setup or installer.
- For private tests, pass the binding in `InspectionBindings` to the CLI constructor.
  Before adding it to the shipped CLI, [revise](adr/README.md#lifecycle)
  the [binding restriction](adr/ADR-0013-admit-guarded-typescript.md#decision)
  inherited by [ADR-0015](adr/ADR-0015-qualify-mixed-checks.md#decision).
  Update affected [contracts](../contracts/README.md), readers and help.

## 4. Prove the integration

Test both a single-language policy and a mixed policy.
For each supported form and configuration, compare file membership, dependency
kind, target, location and gaps per context against independent expectations.

| Exercise | Required observation |
| --- | --- |
| Before creating sources, run `validate`, `owner`, `allows --paths` and `export --format mermaid`. | Planning works without language tools. Check an allowed pair and a pair denied by one unconditional rule with a non-null pointer. |
| Prepare the real project and run `check --detail full`. | A clean project returns `ok`. Adding the denied dependency yields `negative` with the expected edge, location and that rule pointer. |
| Where supported, forbid only `type_only: true` for an otherwise allowed pair. | The path query is undetermined. Inspection rejects the type-only use and allows the runtime use. |
| Query a package with `allows --dependency`, then inspect its use. | The query applies the namespace rule. Inspection identifies the resolved package and any required entry file. |
| Forbid A reaching C with `forbidden_reachability` in a graph containing only A → B → C. | `REACHABILITY_FORBIDDEN` shows both edges in order. |
| Add an unresolved import beside the denied dependency. | `incomplete` identifies the gap and retains the violation. |
| For SCIP adapters, omit a document, then separately supply a conflicting target. | Missing documents leave partial coverage and preserve independently resolved facts. Conflicting targets produce a gap without a false edge. |
| Run `export --actual --format mermaid`. | Compare uses and gaps with the full check and declarations with the manifest. |
| In separate runs, change a recorded input before recheck or withhold a required tool. | Each case yields `incomplete`. Independent projects still contribute evidence. |

Follow the [public contract](../contracts/json/public-contract.md) for exact
outputs. When integration boundaries or acceptance criteria change, update
this guide and verify its links and examples against the owning code and tests.
