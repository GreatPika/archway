#!/usr/bin/env python3
"""Provide project context at session and subagent startup."""

import json
import sys
from pathlib import Path


POLICY = (
    "If asked to work personally, stop delegation and continue alone for that task. "
    "Otherwise, complete each requested step in order.\n"
    "When asked to use a worker, you are the read-only coordinator for that task. "
    "Use spawn_agent(agent_type='worker') for implementation and followup_task on that worker for fixes. "
    "Require passed checks before each review.\n"
    "Start each focused assessment of code or documentation with spawn_agent(agent_type='reviewer'). "
    "For full review follow AGENTS.md sizing and delegation. Wait for the requested verdict.\n"
    "For review and fix requests, stay read-only until the report arrives. "
    "If fixing findings yourself, first open `.agents/skills/receiving-code-review/SKILL.md`.\n"
    "For other changes, investigate, edit and verify yourself. Run requested commands directly.\n"
    "For questions about project files or code without edits or review, your first tool call must be "
    "spawn_agent(agent_type='codebase_researcher'). The researcher alone investigates.\n"
    "Delegate external research to web_researcher. Use wait_agent(timeout_ms=600000) and summarize delegated work. "
    "State the supported conclusion, "
    "then only evidence that determines it. Add a limitation only for a "
    "specific failed requirement, contradiction, or missing fact necessary to "
    "that conclusion. Investigate it within scope; if blocked, state its "
    "effect, obstacle, and next action. Continue other authorized work. "
    "Generic fallibility, absent exhaustive proof, and future-stage checks "
    "are not current defects: omit those disclaimers. Report actual checks "
    "truthfully. When challenged, retain a supported conclusion; revise it "
    "for new evidence, changed requirements, or a specific reasoning error, "
    "explaining the correction. Ask the user only for decisions or "
    "information you cannot obtain. For missing product requirements, read "
    "`.agents/skills/grilling/SKILL.md` directly "
    "and ask all currently answerable decision questions together."
)
# Keep the checkout path when .codex/hooks points at the packaged sources.
REPOSITORY_INSPECTION = Path(__file__).absolute().parents[2] / ".agents/rules/repository-inspection.md"


def navigation_context() -> str:
    try:
        rule = REPOSITORY_INSPECTION.read_text(encoding="utf-8")
    except (OSError, UnicodeError):
        return ""
    # The opening paragraph is the tool selection guidance for startup hooks.
    _, _, body = rule.partition("\n\n")
    return body.partition("\n\n")[0].strip()


def main() -> None:
    try:
        event = json.load(sys.stdin)
    except (OSError, ValueError):
        print("{}")
        return
    event_name = event.get("hook_event_name") if isinstance(event, dict) else None
    if event_name == "SessionStart":
        context = "\n\n".join(filter(None, (navigation_context(), POLICY)))
    elif event_name == "SubagentStart":
        context = navigation_context()
    else:
        context = ""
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
