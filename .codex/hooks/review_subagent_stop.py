#!/usr/bin/env python3
"""Require one evidence check before a configured reviewer stops."""

import json
import sys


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
    "do not merely confirm that you checked."
)

CODE_REVIEW_CHECK = (
    "You have attempted to finish the review. Audit the work behind your "
    "answer before responding again. Did you read every line of the assigned "
    "diff or zone, obtain complete outputs rather than rely on truncated ones, "
    "and complete every applicable review layer in order? Recheck whether "
    "Layer 3 applies to changed names, declarations, files, or code ownership. "
    "If it does, explicitly inspect naming and cohesion. For each finding, "
    "identify a concrete scenario reachable under supported use, the problem "
    "introduced by this change, and the affected user, consumer, or invariant. "
    "Weigh impact as well as likelihood; do not dismiss a rare but serious "
    "failure. Recommend a fix proportionate to the problem and the existing "
    "contract. Require additional abstractions or checks only when you can "
    "identify a concrete need for them. If anything remains unread or "
    "unchecked, inspect it now and revise your answer. Do not merely state "
    "that you complied."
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
