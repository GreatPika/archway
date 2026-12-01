#!/usr/bin/env python3
"""Lint the canonical architecture-design/v5 Markdown artifact."""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections.abc import Callable
from pathlib import Path

# CLI validation must not leave generated files in the skill directory.
sys.dont_write_bytecode = True

from design_lint_model import DesignSchema, Finding, ParsedDesign
from design_lint_parser import parse_design
from design_lint_schema import load_schema as _load_schema
from design_lint_schema import load_vocabulary
from design_lint_validation import validate_checkpoint_design, validate_design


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
        findings.extend(validate(parsed))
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


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Lint an active architecture-design/v5 artifact.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=(
            f"Schema: {SCHEMA_PATH}\nContract vocabulary: JSON key 'vocabulary' "
            "in that schema, resolved relative to the schema file."
        ),
    )
    parser.add_argument("design", nargs="?", type=Path)
    parser.add_argument("--template", type=Path)
    parser.add_argument("--checkpoint")
    try:
        arguments = parser.parse_args(argv)
    except SystemExit as error:
        return int(error.code) if isinstance(error.code, int) else 2
    if (arguments.design is None) == (arguments.template is None) or (
        arguments.checkpoint is not None and arguments.template is not None
    ):
        parser.print_usage(sys.stderr)
        return 2

    path = arguments.template if arguments.template is not None else arguments.design
    assert path is not None
    try:
        if arguments.checkpoint is None:
            findings = lint_file(
                path,
                arguments.template is not None,
                schema_path=SCHEMA_PATH,
            )
        else:
            findings = lint_checkpoint_file(
                path,
                checkpoint=arguments.checkpoint,
                schema_path=SCHEMA_PATH,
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
        print(
            f"{path}:{finding.line}: {finding.code}: {finding.message}",
            file=sys.stderr,
        )
    return 1 if findings else 0


if __name__ == "__main__":
    raise SystemExit(main())
