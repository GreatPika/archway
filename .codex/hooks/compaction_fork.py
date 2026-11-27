#!/usr/bin/env python3
"""Fork before compaction and restore its reference via SessionStart(compact).

This hook requires a POSIX runtime for fcntl.flock and a local Codex CLI with
app-server RPC. It does not support Windows.

The per-session JSON is a receipt shared between separate hook processes, not
a second copy of chat history. Only a successful fork publishes a ready receipt.
The actual history belongs to the Codex thread store and is read through its RPC.
"""

import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
import fcntl
import json
import os
from pathlib import Path
import queue
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import uuid


HOOK_DIR = Path(__file__).resolve().parent
STATE_DIR = HOOK_DIR / ".data" / "compaction-forks"
RPC_TIMEOUT = 40


def checked_id(value):
    if not isinstance(value, str):
        raise ValueError("Missing Codex session ID")
    return str(uuid.UUID(value))


class AppServer:
    """A short-lived RPC client; it never starts a model turn."""

    def __init__(self):
        cli = os.environ.get("CODEX_CLI_PATH") or shutil.which("codex")
        if not cli:
            for app in ("ChatGPT.app", "Codex.app"):
                candidate = Path("/Applications") / app / "Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex"
                if candidate.is_file():
                    cli = str(candidate)
                    break
        if not cli:
            raise RuntimeError("Codex CLI is unavailable")
        self.messages = queue.Queue()
        self.request_id = 0
        self.stderr = tempfile.TemporaryFile()
        # Forking starts a session. Disable child hooks to avoid recursively
        # running lifecycle handlers; this does not alter the parent runtime.
        self.process = subprocess.Popen(
            [cli, "app-server", "--stdio", "-c", "features.hooks=false"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=self.stderr,
            text=True,
        )
        self.reader = threading.Thread(target=self._read, daemon=True)
        self.reader.start()

    def _read(self):
        for line in self.process.stdout:
            try:
                self.messages.put(json.loads(line))
            except ValueError:
                continue
        self.messages.put(None)

    def _send(self, value):
        self.process.stdin.write(json.dumps(value) + "\n")
        self.process.stdin.flush()

    def call(self, method, params):
        self.request_id += 1
        request_id = self.request_id
        self._send({"id": request_id, "method": method, "params": params})
        deadline = time.monotonic() + RPC_TIMEOUT
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError("Codex RPC timed out: " + method)
            try:
                message = self.messages.get(timeout=remaining)
            except queue.Empty:
                raise TimeoutError("Codex RPC timed out: " + method) from None
            if message is None:
                raise RuntimeError("Codex app-server closed before replying")
            if message.get("id") != request_id:
                continue
            if "error" in message:
                raise RuntimeError(message["error"].get("message", "Codex RPC failed"))
            return message["result"]

    def __enter__(self):
        try:
            self.call("initialize", {
                "clientInfo": {"name": "compaction-fork-hook", "version": "1.0.0"}
            })
            self._send({"method": "initialized"})
        except Exception:
            self.__exit__(None, None, None)
            raise
        return self

    def __exit__(self, *_):
        self.process.stdin.close()
        try:
            self.process.wait(timeout=3)
        except subprocess.TimeoutExpired:
            self.process.terminate()
            try:
                self.process.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
        self.reader.join(timeout=1)
        self.process.stdout.close()
        self.stderr.close()


@contextmanager
def session_lock(session_id):
    STATE_DIR.mkdir(mode=0o700, parents=True, exist_ok=True)
    with (STATE_DIR / (session_id + ".lock")).open("a") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        yield


def save_receipt(session_id, receipt):
    fd, filename = tempfile.mkstemp(prefix=session_id + ".", dir=str(STATE_DIR))
    try:
        with os.fdopen(fd, "w") as handle:
            json.dump(receipt, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(filename, STATE_DIR / (session_id + ".json"))
    finally:
        if os.path.exists(filename):
            os.unlink(filename)


def pre_compact(event):
    session_id = checked_id(event.get("session_id"))
    with session_lock(session_id):
        receipt = {
            "session_id": session_id,
            "turn_id": event.get("turn_id"),
            "trigger": event.get("trigger"),
            "status": "pending",
        }
        # Invalidate the previous receipt before trying another fork, so a
        # failed snapshot can never be advertised as the most recent one.
        save_receipt(session_id, receipt)
        with AppServer() as rpc:
            result = rpc.call("thread/fork", {
                "threadId": session_id, "excludeTurns": True, "ephemeral": False
            })
            thread = result["thread"]
            fork_id = checked_id(thread["id"])
            if fork_id == session_id or thread.get("forkedFromId") != session_id:
                raise RuntimeError("Codex did not confirm the fork's source thread")
            receipt.update({
                "status": "ready",
                "fork_id": fork_id,
                "created_at": datetime.now(timezone.utc).isoformat(),
            })
            save_receipt(session_id, receipt)
    return {"continue": True}


def recovery_command():
    import shlex
    return "python3 -B " + shlex.quote(str(HOOK_DIR / "compaction_fork.py"))


def after_compact(event):
    session_id = checked_id(event.get("session_id"))
    with session_lock(session_id):
        path = STATE_DIR / (session_id + ".json")
        if not path.exists():
            return {}
        receipt = json.loads(path.read_text())
        if receipt.get("status") != "ready" or receipt.get("session_id") != session_id:
            return {}
        fork_id = checked_id(receipt["fork_id"])
    instruction = (
        "Compaction omits details. Use fork " + fork_id + " to recover needed facts, "
        "rationale, and agreed decisions from all participants. Before continuing, "
        "verify one specific question relevant to the next step in this fork; "
        "consult it whenever details are missing or unclear. If this host offers "
        "a read_thread tool, request one page with outputs omitted and keep raw "
        "pages outside model context. First print an index of item IDs, types, "
        "and short previews, in batches with continuation markers. Choose items "
        "from this index, then print their text in chunks. Expand inconclusive or "
        "truncated previews before drawing conclusions; fetch older pages when "
        "needed. Include tool outputs only for needed evidence. Limit each printed "
        "response, including metadata, to 3000 characters. Stop when the question "
        "is answered; never replay the whole fork. Current instructions take "
        "precedence. Fallback: "
        + recovery_command() + " read " + fork_id + "; redirect stdout to a temporary "
        "file and inspect it the same way. Use nextCursor/--cursor for older pages."
    )
    return {"hookSpecificOutput": {
        "hookEventName": "SessionStart", "additionalContext": instruction
    }}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("pre", "post", "read"))
    parser.add_argument("fork_id", nargs="?")
    parser.add_argument("--cursor")
    args = parser.parse_args()
    try:
        if args.mode == "read":
            params = {"threadId": checked_id(args.fork_id), "limit": 10,
                      "itemsView": "full", "sortDirection": "desc"}
            if args.cursor:
                params["cursor"] = args.cursor
            with AppServer() as rpc:
                result = rpc.call("thread/turns/list", params)
            print(json.dumps(result, ensure_ascii=False, indent=2))
            return
        event = json.load(sys.stdin)
        if args.mode == "pre" and event.get("hook_event_name") == "PreCompact":
            result = pre_compact(event)
        elif (args.mode == "post" and event.get("hook_event_name") == "SessionStart"
              and event.get("source") == "compact"):
            result = after_compact(event)
        else:
            result = {}
        print(json.dumps(result, ensure_ascii=False))
    except Exception as error:
        if args.mode == "read":
            print("Could not read fork history: " + str(error), file=sys.stderr)
            sys.exit(1)
        result = {"systemMessage": "Compaction fork hook failed: " + str(error)}
        if args.mode == "pre":
            result.update({"continue": False,
                           "stopReason": "Compaction stopped: a pre-compaction fork could not be saved."})
        print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()
