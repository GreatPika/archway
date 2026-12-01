from __future__ import annotations

from collections.abc import Mapping
from typing import cast

from design_lint_model import ContractVocabulary, DesignSchema, Finding, ParsedDesign
from design_lint_validation_common import (
    _csv_tokens,
    _is_meaningful,
    _ordered_records,
    _reference_type,
    _schema_object,
)


def validate_pressures(
    parsed: ParsedDesign,
    schema: DesignSchema,
    vocabulary: ContractVocabulary | None,
    *,
    template: bool = False,
) -> list[Finding]:
    del vocabulary
    if template:
        return []
    policy = _schema_object(schema, "pressure")
    findings: list[Finding] = []
    for record in _ordered_records(parsed, "P", "Future Pressures"):
        for field in cast(list[str], policy["header"])[1:]:
            if not _is_meaningful(record.fields.get(field, ""), schema):
                findings.append(
                    Finding(
                        record.field_lines.get(field, record.line),
                        "meaningful-field",
                        f"{record.identifier}.{field} must be meaningful",
                    )
                )
    return findings


def _validate_checkpoint_pressure_references(
    parsed: ParsedDesign, schema: DesignSchema
) -> list[Finding]:
    records = cast(Mapping[str, Mapping[str, Mapping[str, object]]],
                   _schema_object(schema, "references")["records"])
    policy = records["P"]["Closure refs"]
    allowed = cast(list[str], policy["allowed_kinds"])
    findings: list[Finding] = []
    for record in _ordered_records(parsed, "P", "Future Pressures"):
        references = _csv_tokens(record.fields.get("Closure refs", ""))
        if policy.get("allow_none", False) and references == ["none"]:
            continue
        for reference in references:
            kind = _reference_type(reference.partition("/")[0])
            if kind not in allowed:
                findings.append(
                    Finding(
                        record.field_lines.get("Closure refs", record.line),
                        "typed-edge",
                        f"only {', '.join(sorted(allowed))} references are allowed; found " + reference,
                    )
                )
    return findings
