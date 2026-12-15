"""Exercise the ADR check through its command-line interface."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

CHECK = Path(__file__).resolve().parents[2] / "tool/validation/verify_adr.py"


class DecisionChecks(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.docs = self.root / "docs/adr"
        self.docs.mkdir(parents=True)
        (self.root / "owner.dart").touch()
        self.catalog = self.docs / "README.md"
        self.catalog.write_text("## Catalog\n")

    def record(self, number, status="accepted", previous="none", successor="none",
               retired="none"):
        key = f"ADR-{number:04}"
        path = self.docs / f"{key}-example.md"
        with self.catalog.open("a") as catalog:
            catalog.write(f"- [{key}: Example]({path.name})\n")
        path.write_text(f"""# {key}: Example

- Status: {status}
- Date: 2026-01-01
- Implementation state: implemented
- Current owners:
  - owner.dart
- Supersedes: {previous}
- Superseded by: {successor}
- Retired on: {retired}

## Context

Problem.

## Decision

Choice.

## Rationale

Reason.

## Consequences

Cost.

## Current owners and enforcement

Guard.
""")
        return path

    def check(self, error=None):
        run = subprocess.run([sys.executable, CHECK], cwd=self.root,
                             text=True, capture_output=True)
        self.assertEqual(run.returncode, int(error is not None), run.stderr)
        if error:
            self.assertIn(error, run.stderr)

    def test_catalog_matches_titles_and_files_once(self):
        self.record(1)
        self.check()
        original = self.catalog.read_text()
        for bad in (original.replace("Example", "Old"), original + original,
                    "## Catalog\n", original.replace("example.md", "wrong.md")):
            self.catalog.write_text(bad)
            self.check("catalog")


    def test_live_record_has_valid_metadata_sections_and_local_owners(self):
        path = self.record(1)
        original = path.read_text()
        for old, new in (("01-01", "02-30"), ("accepted", "draft"),
                         ("implemented", "planned"), ("owner.dart", "absent.dart"),
                         ("owner.dart", "../owner.dart"), ("Reason.", ""),
                         ("## Context", "## Decision"), ("- Date:", "- Status:")):
            path.write_text(original.replace(old, new))
            self.check("ADR-0001")


    def test_replacement_requires_reciprocal_links_and_can_end_in_retirement(self):
        one = self.record(1, "superseded", successor="ADR-0003")
        self.record(2, "superseded", successor="ADR-0003")
        three = self.record(3, previous="ADR-0001, ADR-0002")
        self.check()
        original = three.read_text()
        for old, new in (("ADR-0002", "ADR-0001"), ("ADR-0001", "ADR-0009"),
                         ("ADR-0001, ", ""), ("accepted", "retired"),
                         ("Retired on: none", "Retired on: 2026-01-02")):
            three.write_text(original.replace(old, new))
            self.check("ADR-")
        three.write_text(original.replace("accepted", "retired").replace(
            "Retired on: none", "Retired on: 2026-02-01"))
        (self.root / "owner.dart").unlink()
        self.check()
        one.write_text(one.read_text().replace("ADR-0003", "ADR-0001"))
        self.check("ADR-0001")

    def test_closed_cycle_has_no_current_decision(self):
        self.record(1, "superseded", "ADR-0002", "ADR-0002")
        self.record(2, "superseded", "ADR-0001", "ADR-0001")
        self.check("cycle")


if __name__ == "__main__":
    unittest.main()
