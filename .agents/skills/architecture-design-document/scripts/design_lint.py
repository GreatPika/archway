#!/usr/bin/env python3
"""Lint the canonical architecture-design/v5 Markdown artifact."""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import tempfile
from collections.abc import Callable
from dataclasses import replace
from pathlib import Path

# CLI validation must not leave generated files in the skill directory.
sys.dont_write_bytecode = True

from design_lint_model import DesignSchema, Finding, ParsedDesign
from design_lint_parser import parse_design
from design_lint_schema import load_schema as _load_schema
from design_lint_schema import load_vocabulary
from design_lint_validation import validate_checkpoint_design, validate_design
from design_lint_validation_common import _csv_tokens


SCHEMA_PATH = (
    Path(__file__).resolve().parents[1] / "references" / "design-artifact-schema.json"
)


def load_schema(
    path: Path = SCHEMA_PATH, *, target_path: Path | None = None
) -> DesignSchema:
    return _load_schema(path, target_path=target_path)


def _collect_findings(
    parsed: ParsedDesign | None,
    parse_findings: list[Finding],
    validate: Callable[[ParsedDesign], list[Finding]],
    *,
    template: bool = False,
) -> list[Finding]:
    if template:
        return parse_findings
    findings = list(parse_findings)
    if parsed is not None:
        semantic_findings = validate(parsed)
        # An unused record still has a defined value to project. Its graph-use
        # error remains reported; it does not invalidate an independent index.
        invalid_input_lines = {
            finding.line for finding in semantic_findings
            if finding.code != "orphan-record"
        }
        validation_codes = {finding.code for finding in semantic_findings}
        for finding in semantic_findings:
            if finding.replacement is not None and (
                parse_findings
                or not finding.replacement.input_lines.isdisjoint(invalid_input_lines)
                or not finding.replacement.blocking_codes.isdisjoint(validation_codes)
            ):
                finding = replace(finding, replacement=None)
            findings.append(finding)
    if parsed is None or parse_findings:
        coverage = (
            "semantic checks did not run because no parsed design is available"
            if parsed is None else
            "semantic checks used only the parsed subset; malformed or omitted "
            "content was not fully checked"
        )
        findings.append(
            Finding(
                parse_findings[0].line if parse_findings else 1,
                "validation-incomplete",
                f"{coverage}; fix parse errors and rerun",
            )
        )
    return findings


def lint_text(
    text: str,
    template: bool = False,
    *,
    schema_path: Path = SCHEMA_PATH,
    vocabulary_path: Path | None = None,
    target_path: Path | None = None,
) -> list[Finding]:
    schema = load_schema(schema_path, target_path=target_path)
    vocabulary = None if template else load_vocabulary(schema, vocabulary_path)
    parsed, findings = parse_design(text, schema, template=template)
    return _collect_findings(
        parsed,
        findings,
        lambda design: validate_design(design, schema, vocabulary),
        template=template,
    )


def lint_checkpoint_text(
    text: str,
    *,
    checkpoint: str,
    schema_path: Path = SCHEMA_PATH,
    vocabulary_path: Path | None = None,
    target_path: Path | None = None,
) -> list[Finding]:
    schema = load_schema(schema_path, target_path=target_path)
    sections = schema.raw.get("sections")
    assert isinstance(sections, dict)
    order = sections.get("order")
    assert isinstance(order, list)
    if checkpoint not in order:
        return [Finding(1, "checkpoint", f"unknown checkpoint `{checkpoint}`")]
    vocabulary = load_vocabulary(schema, vocabulary_path)
    parsed, findings = parse_design(text, schema, checkpoint=checkpoint)
    return _collect_findings(
        parsed,
        findings,
        lambda design: validate_checkpoint_design(
            design, schema, vocabulary, checkpoint=checkpoint
        ),
    )


def lint_file(
    path: Path,
    template: bool = False,
    *,
    schema_path: Path = SCHEMA_PATH,
    vocabulary_path: Path | None = None,
) -> list[Finding]:
    return lint_text(
        path.read_text(encoding="utf-8"),
        template,
        schema_path=schema_path,
        vocabulary_path=vocabulary_path,
        target_path=Path.cwd() if template else path,
    )


def lint_checkpoint_file(
    path: Path,
    *,
    checkpoint: str,
    schema_path: Path = SCHEMA_PATH,
    vocabulary_path: Path | None = None,
) -> list[Finding]:
    return lint_checkpoint_text(
        path.read_text(encoding="utf-8"),
        checkpoint=checkpoint,
        schema_path=schema_path,
        vocabulary_path=vocabulary_path,
        target_path=path,
    )


def impact_text(
    text: str, identifiers: list[str], *, target_path: Path | None = None
) -> list[tuple[int, str]]:
    """Trace typed dependencies. Prose mentions and projection rows are leaves."""
    schema = load_schema(target_path=target_path)
    parsed, parse_findings = parse_design(text, schema)
    if parsed is None or parse_findings:
        raise ValueError("design could not be parsed; fix lint errors and rerun")
    records = [record for record in parsed.records.values() if record.kind != "contract"]
    unknown = sorted(set(identifiers) - {record.identifier for record in records})
    if unknown:
        raise ValueError(f"unknown record {', '.join(unknown)}")
    patterns = {target: re.compile(rf"(?<![\w-]){re.escape(target)}(?![\w-])") for target in identifiers}

    def found(value: str) -> list[str]:
        return [target for target, pattern in patterns.items() if pattern.search(value)]

    result = []
    dependents = {record.identifier: set() for record in records}
    roots = set(identifiers)
    for record in records:
        typed = schema.raw["references"]["records"].get(record.kind, {})
        for field, value in record.fields.items():
            if field in typed:
                targets = {token.partition("/")[0] for token in _csv_tokens(value)}
                for target in targets:
                    if target in dependents:
                        dependents[target].add(record.identifier)
                matches = sorted(targets & roots)
                verb = "references"
            else:
                matches = found(value)
                verb = "mentions"
            for target in matches:
                if target != record.identifier:
                    result.append((record.field_lines.get(field, record.line),
                                   f"{record.identifier}.{field} {verb} {target}"))
    direct = {ref for root in roots for ref in dependents[root]}
    seen = roots | direct
    pending = list(direct)
    while pending:
        new = dependents[pending.pop()] - seen
        seen.update(new)
        pending.extend(new)
    indirect = seen - roots - direct
    if indirect:
        result.append((min(parsed.records[k].line for k in indirect),
                       f"Indirect records: {', '.join(sorted(indirect))}"))
    for name in ("Architecture Closure", "Gate Closure"):
        table = parsed.tables.get(name)
        if table is None:
            continue
        for row, line in zip(table.rows, table.row_lines):
            for target in found(" ".join(row[1:])):
                result.append((line, f"{name} {row[0]} references {target}"))
    return sorted(result)


def _publish_normalized(path: Path, original: bytes, updated: bytes) -> None:
    target = path.resolve(strict=True)
    temporary: Path | None = None
    try:
        with tempfile.NamedTemporaryFile(dir=target.parent, prefix=f".{target.name}.", delete=False) as output:
            temporary = Path(output.name)
            output.write(updated)
            output.flush()
            os.fchmod(output.fileno(), target.stat().st_mode & 0o7777)
        if target.read_bytes() != original:
            raise OSError("artifact changed during index normalization; rerun lint")
        os.replace(temporary, target)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


def _normalize_file(path: Path, *, template: bool, checkpoint: str | None) -> list[Finding]:
    def validate(raw: bytes) -> list[Finding]:
        text = raw.decode("utf-8")
        if checkpoint is not None:
            return lint_checkpoint_text(text, checkpoint=checkpoint, schema_path=SCHEMA_PATH, target_path=path)
        return lint_text(text, template, schema_path=SCHEMA_PATH,
                         target_path=Path.cwd() if template else path)

    original = path.read_bytes()
    while True:
        findings = validate(original)
        corrections = {finding.line: finding for finding in findings if finding.replacement is not None}
        if not corrections:
            return findings
        lines = original.decode("utf-8").splitlines(keepends=True)
        for number, finding in corrections.items():
            assert finding.replacement is not None
            line = lines[number - 1]
            ending = line[len(line.splitlines()[0]):]
            lines[number - 1] = finding.replacement.line_text + ending
        updated = "".join(lines).encode("utf-8")
        if updated == original:
            raise ValueError("index normalization made no progress")
        _publish_normalized(path, original, updated)
        for number, finding in corrections.items():
            assert finding.replacement is not None
            print(f"{path}:{number}: normalized-{finding.code}: {finding.replacement.line_text}", file=sys.stderr)
        original = path.read_bytes()


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Normalize derived indexes and lint an active architecture-design/v5 artifact.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=(
            f"Schema: {SCHEMA_PATH}\nContract vocabulary: JSON key 'vocabulary' "
            "in that schema, resolved relative to the schema file."
        ),
    )
    parser.add_argument("design", nargs="?", type=Path)
    parser.add_argument("--template", type=Path)
    parser.add_argument("--checkpoint")
    parser.add_argument(
        "--impact", metavar="IDS",
        help="read-only: trace direct and indirect dependencies and direct mentions of comma-separated IDs",
    )
    try:
        arguments = parser.parse_args(argv)
    except SystemExit as error:
        return int(error.code) if isinstance(error.code, int) else 2
    if (arguments.design is None) == (arguments.template is None) or (
        arguments.checkpoint is not None and arguments.template is not None
    ) or (arguments.impact is not None and (arguments.design is None or arguments.checkpoint)):
        parser.print_usage(sys.stderr)
        return 2

    path = arguments.template if arguments.template is not None else arguments.design
    assert path is not None
    if arguments.impact is not None:
        try:
            identifiers = [token.strip() for token in arguments.impact.split(",") if token.strip()]
            for line, text in impact_text(path.read_text(encoding="utf-8"), identifiers, target_path=path):
                print(f"{path}:{line}: {text}")
        except (OSError, UnicodeDecodeError, json.JSONDecodeError, re.error, ValueError) as error:
            print(f"design_lint: {error}", file=sys.stderr)
            return 2
        return 0
    try:
        findings = _normalize_file(
            path, template=arguments.template is not None, checkpoint=arguments.checkpoint,
        )
    except (
        OSError,
        UnicodeDecodeError,
        json.JSONDecodeError,
        re.error,
        ValueError,
    ) as error:
        print(f"design_lint: {error}", file=sys.stderr)
        return 2

    for finding in findings:
        message = finding.message
        if finding.replacement is not None:
            message += f"; replace with `{finding.replacement.line_text}`"
        print(
            f"{path}:{finding.line}: {finding.code}: {message}",
            file=sys.stderr,
        )
    return 1 if findings else 0


if __name__ == "__main__":
    raise SystemExit(main())
