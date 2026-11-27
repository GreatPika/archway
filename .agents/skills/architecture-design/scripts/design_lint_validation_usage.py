from __future__ import annotations

from collections.abc import Mapping
from typing import cast

from design_lint_model import (
    ContractVocabulary,
    DesignSchema,
    Finding,
    ParsedDesign,
    Record,
)

from design_lint_validation_common import (
    _SYNTHETIC_KINDS,
    _csv_tokens,
    _reference_type,
    _schema_object,
    _strip_code,
)


_CAUSAL_KINDS = frozenset({"S", "E", "R", "F", "M", "P", "D", "A", "I", "H", "B"})
_RECORD_REFERENCE_FIELDS = {
    "E": ("Source",), "R": ("Basis",), "F": ("Basis",),
    "M": ("Independent authority",), "P": ("Basis", "Closure refs"),
    "D": ("Basis", "Form", "Realizes", "Depends on"), "A": ("Verifies",),
    "I": ("Required by",), "H": ("Invalidates",), "DG": ("Supports",),
    "B": ("Related",),
}

class _UsageGraph:
    def __init__(
        self,
        parsed: ParsedDesign,
        *,
        resolve_kinds: frozenset[str] | None,
    ) -> None:
        self.parsed = parsed
        self.resolve_kinds = resolve_kinds
        self.findings: list[Finding] = []
        self.canonical = {
            record.identifier: record
            for record in parsed.records.values()
            if record.kind not in _SYNTHETIC_KINDS
        }
        self.consumers: dict[str, set[str]] = {
            identifier: set() for identifier in self.canonical
        }
        self.possible_consumers: dict[str, list[tuple[str, str]]] = {}

    def _owner_line(
        self,
        owner: Record | None,
        field_name: str,
        explicit_line: int | None,
    ) -> int:
        if explicit_line is not None:
            return explicit_line
        if owner is not None:
            return owner.field_lines.get(field_name, owner.line)
        return self.parsed.body_line

    def _add_token(
        self,
        token: str,
        *,
        owner_name: str,
        field_name: str,
        owner_line: int,
        allowed: tuple[str, ...],
        consuming_kinds: frozenset[str] | None,
    ) -> None:
        identifier = token.partition("/")[0]
        actual_kind = _reference_type(identifier)
        if actual_kind not in allowed:
            self.findings.append(
                Finding(
                    owner_line,
                    "typed-edge",
                    f"{owner_name}.{field_name} accepts only "
                    f"{'/'.join(allowed)} references",
                )
            )
            return
        if identifier == "CONTRACT":
            return

        target = self.canonical.get(identifier)
        if target is None or target.kind != actual_kind:
            if self.resolve_kinds is None or actual_kind in self.resolve_kinds:
                self.findings.append(
                    Finding(
                        owner_line,
                        "typed-edge",
                        f"unknown typed reference {identifier} from "
                        f"{owner_name}.{field_name}",
                    )
                )
            return
        if identifier == owner_name:
            return
        if consuming_kinds is None or actual_kind in consuming_kinds:
            self.consumers[identifier].add(f"{owner_name}.{field_name}")

    def add(
        self,
        owner: Record | None,
        owner_name: str,
        field_name: str,
        value: str,
        rule: Mapping[str, object],
        *,
        line: int | None = None,
    ) -> None:
        allowed = tuple(cast(list[str], rule["allowed_kinds"]))
        allow_none = cast(bool, rule.get("allow_none", False))
        consumer_kinds = rule.get("consumer_kinds")
        consuming_kinds = (
            None if consumer_kinds is None else frozenset(cast(list[str], consumer_kinds))
        )
        if owner is not None:
            for kind in allowed:
                if consuming_kinds is not None and kind not in consuming_kinds:
                    continue
                examples = self.possible_consumers.setdefault(kind, [])
                example = (owner.identifier, f"{owner_name}.{field_name}")
                if len(examples) < 3 and example not in examples:
                    examples.append(example)
        tokens = _csv_tokens(value)
        if allow_none and tokens == ["none"]:
            return
        owner_line = self._owner_line(owner, field_name, line)
        for token in tokens:
            self._add_token(
                token,
                owner_name=owner_name,
                field_name=field_name,
                owner_line=owner_line,
                allowed=allowed,
                consuming_kinds=consuming_kinds,
            )

    def add_rule(self, record: Record, field: str, rule: Mapping[str, object]) -> None:
        self.add(record, record.identifier, field, record.fields.get(field, ""), rule)

    def validate_record(self, record: Record, schema: DesignSchema) -> None:
        records = cast(Mapping[str, Mapping[str, Mapping[str, object]]],
                       _schema_object(schema, "references")["records"])
        rules = records.get(record.kind, {})
        for field in _RECORD_REFERENCE_FIELDS.get(record.kind, ()):
            self.add_rule(record, field, rules[field])
        if record.kind == "M":
            obligation = _strip_code(record.fields.get("Material obligation", ""))
            if schema.id_patterns["requirement"].fullmatch(obligation) is not None:
                self.add(record, record.identifier, "Material obligation", obligation,
                         rules["Material obligation"])
        elif record.kind == "I" and record.fields.get("Resulting authority") != "unchanged":
            self.add_rule(record, "Resulting authority", rules["Resulting authority"])

    def validate_candidate(self, schema: DesignSchema) -> None:
        candidate = self.parsed.records.get("CANDIDATE")
        if candidate is None:
            return

        rules = cast(Mapping[str, object], _schema_object(schema, "references")["candidate"])
        result = _strip_code(candidate.fields.get("Result", ""))
        wrapper, separator, identifiers = result.partition(" ")
        if separator and wrapper in {"selected", "blocked"}:
            result_rules = cast(Mapping[str, Mapping[str, object]], rules["Result"])
            self.add(
                candidate,
                candidate.identifier,
                "Result",
                identifiers,
                result_rules[wrapper],
            )
        self.add(
            candidate,
            candidate.identifier,
            "Result basis",
            candidate.fields.get("Result basis", ""),
            cast(Mapping[str, object], rules["Result basis"]),
        )

    def validate_projection_tables(self, schema: DesignSchema) -> None:
        policies = cast(Mapping[str, Mapping[str, Mapping[str, object]]],
                        _schema_object(schema, "references")["projections"])
        for table_name in ("Architecture Closure", "Gate Closure"):
            table = self.parsed.tables.get(table_name)
            if table is None:
                continue
            for index, row in enumerate(table.rows):
                if len(row) < 3:
                    continue
                self.add(
                    None,
                    table_name,
                    row[0],
                    row[2],
                    policies[table_name]["Support refs"],
                    line=table.row_lines[index],
                )

    def orphan_findings(self) -> list[Finding]:
        return [
            Finding(
                record.line,
                "orphan-record",
                f"orphan record {record.identifier} has no allowed typed consumer; "
                + self._orphan_guidance(record),
            )
            for record in self.canonical.values()
            if record.kind in _CAUSAL_KINDS and not self.consumers[record.identifier]
        ]

    def _orphan_guidance(self, record: Record) -> str:
        examples = [
            field for owner, field in self.possible_consumers.get(record.kind, ())
            if owner != record.identifier
        ]
        context = (
            f"partial examples: [{'; '.join(examples)}] "
            "(field type eligibility only; other semantic conditions still apply). "
            if examples else "No eligible record-field example is available in this document. "
        )
        return (
            context + "Add a reference only where this record genuinely supports the consuming field; "
            "otherwise remove the unused record if it is not needed."
        )


def validate_usage(
    parsed: ParsedDesign,
    schema: DesignSchema,
    vocabulary: ContractVocabulary | None,
    *,
    template: bool = False,
    resolve_kinds: frozenset[str] | None = None,
    check_orphans: bool = True,
) -> list[Finding]:
    del vocabulary
    if template:
        return []

    graph = _UsageGraph(parsed, resolve_kinds=resolve_kinds)
    for record in graph.canonical.values():
        graph.validate_record(record, schema)
    graph.validate_candidate(schema)
    graph.validate_projection_tables(schema)
    if check_orphans:
        graph.findings.extend(graph.orphan_findings())
    return graph.findings
