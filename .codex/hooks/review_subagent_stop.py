#!/usr/bin/env python3
"""Require one evidence check before a configured reviewer stops."""

import json
import sys


POST_AUDIT_RESPONSE = (
    "If the recipient has the previous report, reply in one line when it is "
    "unchanged or give only corrections. Otherwise, or on request, return the "
    "full report."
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

CODE_REVIEW_CHECK = (
    "Before finalizing, audit the review:\n"
    "- Coverage: verify full reads of the assigned diff or Audit scope and "
    "required context. Confirm all nine sequential-code-review passes covered "
    "that scope in order without preloading. Retrieve truncated ranges.\n"
    "- Independence: treat prior review reports as leads. Independently verify "
    "findings and verdict against inspected current primary evidence.\n"
    "- Consistency: revisit earlier findings, no-issue decisions and completion "
    "statuses affected by later evidence, even when sources are unchanged.\n"
    "- Report: follow the skill's Synthesis and completion, including Finding "
    "admission. Preserve each pass's coverage, required records and unresolved "
    "checks.\n"
    "Perform missing or affected checks before responding. "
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
    if agent_type == "code_reviewer":
        reason = CODE_REVIEW_CHECK
    elif agent_type in ("design_reviewer", "contract_reviewer"):
        reason = REVIEW_CHECK
    else:
        print("{}")
        return

    print(json.dumps({"decision": "block", "reason": reason}))


if __name__ == "__main__":
    main()
