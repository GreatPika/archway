#!/usr/bin/env python3
"""Provide repository guidance for user prompts and subagent starts."""

import json
import sys
from pathlib import Path


REPOSITORY_INSPECTION = Path(__file__).resolve().parents[2] / ".agents/rules/repository-inspection.md"
POLICY = (
    "Before answering a repository question, identify the facts needed for a "
    "reliable answer. Verify missing facts with one or more focused "
    "`codebase_researcher` agents; investigate independent gaps in parallel "
    "and follow up if needed. Never ask the user for facts you can find "
    "yourself. If material facts remain unverified, state the gap instead of "
    "guessing. Ask the user only for decisions or information you cannot "
    "obtain. When the task needs user decisions, use `$grilling` to map the "
    "decision tree and ask all currently answerable questions in one round."
)


def main() -> None:
    try:
        event = json.load(sys.stdin)
    except (OSError, ValueError):
        print("{}")
        return
    event_name = event.get("hook_event_name") if isinstance(event, dict) else None
    if event_name not in ("UserPromptSubmit", "SubagentStart"):
        print("{}")
        return

    try:
        context = REPOSITORY_INSPECTION.read_text(encoding="utf-8").strip()
    except (OSError, UnicodeError):
        context = ""
    if event_name == "UserPromptSubmit":
        context = f"{context}\n\n{POLICY}" if context else POLICY
    if not context:
        print("{}")
        return
    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": event_name,
                    "additionalContext": context,
                }
            },
            ensure_ascii=False,
        )
    )


if __name__ == "__main__":
    main()
