#!/usr/bin/env python3
"""Require one evidence check before a configured reviewer stops."""

import json
import sys


POST_AUDIT_RESPONSE = (
    "The caller needs a self-contained final answer in the assigned format. "
    "Include each finding with evidence and any unchecked items, even if unchanged. "
    "For a clean review, give only the required verdict and coverage."
)

REVIEW_CHECK = (
    "Before finalizing, check what you actually inspected: every line of the "
    "assigned review scope, every "
    "required source location, the relevant current "
    "code, and every required review step. Was any read sampled or tool output "
    "truncated? If anything is missing or uncertain, fetch the missing ranges "
    "in small chunks, redo the affected checks, and reassess your verdict. "
    "Ground every material finding and the final verdict in artifact, source, "
    "or repository evidence you actually inspected. If you cannot identify "
    "that evidence, check it before responding. Do the work before responding; "
    "do not merely confirm that you checked. "
    + POST_AUDIT_RESPONSE
)

ASSIGNMENT_CHECK = (
    "Check only the assigned scope against current primary evidence. "
    "Verify each finding and verdict independently. Recover truncated ranges "
    "and complete missing checks. Reassess conclusions affected by later evidence. "
    "For full code review or an assigned zone only, confirm complete diff or "
    "Audit coverage, required context and all nine passes in order without "
    "preloading. Apply the skill's synthesis, finding and reporting rules. "
    + POST_AUDIT_RESPONSE
)


def main() -> None:
    try:
        event = json.load(sys.stdin)
    except (OSError, ValueError):
        print("{}")
        return

    if not isinstance(event, dict) or (
        event.get("hook_event_name") != "SubagentStop"
        or event.get("stop_hook_active") is True
    ):
        print("{}")
        return

    agent_type = event.get("agent_type")
    if agent_type == "reviewer":
        reason = ASSIGNMENT_CHECK
    elif agent_type in ("design_reviewer", "contract_reviewer"):
        reason = REVIEW_CHECK
    else:
        print("{}")
        return

    print(json.dumps({"decision": "block", "reason": reason}))


if __name__ == "__main__":
    main()
