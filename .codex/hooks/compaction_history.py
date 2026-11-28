#!/usr/bin/env python3
"""Remind Codex how to recover original history after compaction, without copying it."""

import json
import sys
import uuid


def after_compact(event):
    if event.get("hook_event_name") != "SessionStart" or event.get("source") != "compact":
        return {}
    session_id = str(uuid.UUID(event["session_id"]))
    instruction = (
        "Context was compacted. The original conversation is thread " + session_id + ". "
        "When earlier facts, rationale, or decisions are missing or uncertain, "
        "use read_thread with this threadId (turnLimit: 1, includeOutputs: false), "
        "following page.nextCursor to older turns; inspect the original messages "
        "before relying on them. Store raw pages outside model context, print only "
        "relevant excerpts (at most 3000 characters per output), and request tool "
        "outputs only when needed; increase maxOutputCharsPerItem when a needed "
        "item is truncated. If source output is still absent with includeOutputs: "
        "true, report it as unavailable rather than repeating an unchanged read. "
        "If history is unavailable (including unsupported "
        "temporary side chats), report that limitation and rely only on available "
        "summary/evidence instead of inventing details."
    )
    return {"hookSpecificOutput": {
        "hookEventName": "SessionStart", "additionalContext": instruction,
    }}


def main():
    try:
        result = after_compact(json.load(sys.stdin))
    except Exception as error:
        result = {"systemMessage": "History recovery reminder unavailable: " + str(error)}
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()
