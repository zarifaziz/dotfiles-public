#!/usr/bin/env python3
"""Keep a zellij pane's Claude conversation findable across a reboot.

Zellij serializes a pane's command line but not its pane id, so the session id
rides in the pane's own args: the `cl` fish function passes `--session-id
<uuid>`, and cc-restore reads it back out of the serialized layout.

The pane name is left to Claude, which sets the terminal title to a summary of
the conversation. This script only clears a name an older version of it forced.

The id in the args is the one the pane launched with. If the conversation later
forks, `/resume` inside the pane being the usual way, the live id stops matching
it, so the launch id -> live id mapping is recorded here for cc-restore to
follow.

  --hook    read SessionStart JSON from stdin (wired up in settings.json)
"""

import json
import os
import re
import subprocess
import sys

REGISTRY = os.path.expanduser("~/.claude/zellij-panes.tsv")
UUID_RE = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")
LAUNCH_ID_RE = re.compile(rf"--(?:session-id|resume)[= ]({UUID_RE.pattern})")


def ps_field(pid, field):
    out = subprocess.run(
        ["ps", "-o", f"{field}=", "-p", str(pid)],
        capture_output=True,
        text=True,
        check=False,
    )
    return out.stdout.strip()


def launch_id():
    """The uuid this pane's claude process was started with, if it had one.

    Matched on the process name, not the whole command line: the hook is spawned
    by a shell whose own arguments contain the string "claude" (this file's path).
    """
    pid = os.getppid()
    for _ in range(8):
        if not pid or pid == "1" or pid == 1:
            return ""
        if os.path.basename(ps_field(pid, "comm")) == "claude":
            match = LAUNCH_ID_RE.search(ps_field(pid, "args"))
            return match.group(1) if match else ""
        pid = ps_field(pid, "ppid")
    return ""


def record(launch, live, cwd, zellij_session):
    row = "\t".join([launch, live, cwd, zellij_session]) + "\n"
    rows = []
    if os.path.exists(REGISTRY):
        with open(REGISTRY) as fh:
            rows = [ln for ln in fh if not ln.startswith(f"{launch}\t")]
    rows.append(row)
    with open(REGISTRY, "w") as fh:
        fh.writelines(rows)


def main() -> int:
    pane_id = os.environ.get("ZELLIJ_PANE_ID")
    if not pane_id:
        return 0

    payload = {}
    if "--hook" in sys.argv[1:]:
        try:
            payload = json.load(sys.stdin)
        except (json.JSONDecodeError, ValueError):
            payload = {}

    # Hand the pane title back to Claude. Panes labelled by the older version of
    # this script keep their stale name until something clears it.
    subprocess.run(
        ["zellij", "action", "undo-rename-pane", "-p", pane_id],
        capture_output=True,
        check=False,
    )

    live = payload.get("session_id") or os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    launch = launch_id()
    if live and launch and launch != live:
        record(
            launch,
            live,
            payload.get("cwd") or os.getcwd(),
            os.environ.get("ZELLIJ_SESSION_NAME", ""),
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
