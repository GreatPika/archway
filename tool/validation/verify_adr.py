"""Check docs/adr from the repository root using the Python standard library."""

import re
import sys
from datetime import date
from pathlib import Path

DOCS = Path("docs/adr")
NAME = re.compile(r"(ADR-[0-9]{4})-[a-z0-9]+(?:-[a-z0-9]+)*\.md")


def require(condition, message):
    if not condition:
        raise ValueError(message)


HEADER = re.compile(
    r"- Status: (?P<status>accepted|superseded|retired)\n"
    r"- Date: (?P<date>[0-9]{4}-[0-9]{2}-[0-9]{2})\n"
    r"- Implementation state: (?:implemented|partially implemented|modeled)\n"
    r"- Current owners:\n(?P<owners>(?:  - \S+\n)+)"
    r"- Supersedes: (?P<previous>none|ADR-[0-9]{4}(?:, ADR-[0-9]{4})*)\n"
    r"- Superseded by: (?P<next>none|ADR-[0-9]{4})\n"
    r"- Retired on: (?P<retired>none|[0-9]{4}-[0-9]{2}-[0-9]{2})"
)
SECTIONS = ["Context", "Decision", "Rationale", "Consequences",
            "Current owners and enforcement"]


def parse(key, text):
    header, *body = re.split(r"^## (.+)$", text, flags=re.MULTILINE)
    record = HEADER.fullmatch(header.partition("\n")[2].strip())
    require(record, f"{key}: invalid metadata")
    require(body[::2] == SECTIONS and all(part.strip() for part in body[1::2]),
            f"{key}: missing, empty or unordered sections")
    try:
        date.fromisoformat(record["date"])
        if record["retired"] != "none":
            date.fromisoformat(record["retired"])
    except ValueError as error:
        raise ValueError(f"{key}: {error}") from error
    for line in record["owners"].splitlines():
        owner = Path(line[4:])
        require(not owner.is_absolute() and ".." not in owner.parts and
                owner.parts and "\\" not in line and ":" not in line and
                owner.as_posix() == line[4:], f"{key}: invalid owner {line}")
        if record["status"] == "accepted":
            require(owner.exists() and Path.cwd() in owner.resolve().parents,
                    f"{key}: missing or external owner {owner}")
    return record.groupdict()


def check_lifecycle(records):
    for key, row in records.items():
        successor = row["next"]
        retired = row["retired"]
        require((successor != "none") == (row["status"] == "superseded"),
                f"{key}: successor and status disagree")
        require((retired != "none") == (row["status"] == "retired") and
                (retired == "none" or retired >= row["date"]),
                f"{key}: inconsistent retirement date")
        previous = [] if row["previous"] == "none" else row["previous"].split(", ")
        require(len(previous) == len(set(previous)), f"{key}: duplicate predecessor")
        for old in previous:
            require(old in records and old != key and records[old]["next"] == key,
                    f"{key}: invalid predecessor {old}")
        if successor != "none":
            require(successor in records and successor != key and
                    key in records[successor]["previous"].split(", "),
                    f"{key}: invalid successor {successor}")
            require(records[successor]["date"] >= row["date"],
                    f"{key}: replacement predates decision")

    checked = set()
    for key in records:
        seen = set()
        while key != "none" and key not in checked:
            require(key not in seen, f"{key}: replacement cycle")
            seen.add(key)
            key = records[key]["next"]
        checked.update(seen)


def verify():
    catalog = (DOCS / "README.md").read_text(encoding="utf-8")
    entries = []
    records = {}
    for path in sorted(DOCS.iterdir()):
        if path.name == "README.md":
            continue
        match = NAME.fullmatch(path.name)
        require(match and path.is_file() and not path.is_symlink(), f"invalid filename {path}")
        key = match[1]
        require(key not in records, f"{key}: duplicate ID")
        text = path.read_text(encoding="utf-8")
        title = text.partition("\n")[0]
        require(re.fullmatch(rf"# {key}: [^\[\]\n]+", title), f"{key}: invalid title")
        entries.append(f"- [{title[2:]}]({path.name})")
        records[key] = parse(key, text)
    require(entries and catalog.count("## Catalog") == 1 and
            catalog.split("## Catalog")[1].strip().splitlines() == entries,
            "catalog must list each decision once by ID with its exact title and filename")
    check_lifecycle(records)
    return len(records)


if __name__ == "__main__":
    try:
        print(f"Verified {verify()} ADRs")
    except (ValueError, OSError) as error:
        sys.exit(f"ADR check failed: {error}")
