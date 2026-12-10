#!/usr/bin/env python3
"""PreToolUse hook: refuse a few commands that are never right for an agent.

A hook still blocks under --dangerously-skip-permissions, where permission rules
are skipped, and it parses the command, so `git -C dir stash` is caught where a
`Bash(git stash:*)` pattern would miss it. It fails open on anything it cannot
parse. Exit 2 with the reason on stderr blocks the call.

pretool.sh runs first and skips this script for a Bash call no ban can match.
Keep the two in step, and run `guard.py --selftest` after editing either.
"""
import json
import os
import re
import shlex
import subprocess
import sys

HOME = os.path.expanduser("~")
PROTECTED = ("main", "master")
WRAPPERS = {"command", "env", "time", "noglob", "sudo", "exec"}
GIT_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}
SEARCHERS = {"find", "fd", "du", "rg", "grep", "egrep", "ag", "tree", "ls", "gfind", "gdu"}
PRINTERS = {"echo", "printf", "print", "cat", "tee", "head", "tail", "less", "more", "bat",
            "xxd", "od", "hexdump", "base64", "strings"}
SUBST_RBW_GET = re.compile(r"(\$\(|`)\s*(\S*/)?rbw\s+get\b")
BROAD = {"/", "~", "$HOME", "${HOME}", HOME, "/Users", "/Volumes", "/System", "/Library", "/private",
         "/private/var", "/private/tmp/..", "~/Library", "$HOME/Library", HOME + "/Library"}


def strip_heredocs(cmd):
    out, delim = [], None
    for line in cmd.split("\n"):
        if delim is not None:
            if line.strip() == delim:
                delim = None
            continue
        out.append(line)
        m = re.search(r"<<-?\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1", line)
        if m:
            delim = m.group(2)
    return "\n".join(out)


def segments(cmd):
    """Yield (env assignments, argv, raw tokens, the separator that ends it) per simple command."""
    cmd = strip_heredocs(cmd).replace("\\\n", " ").replace("\n", " ; ")
    # 2>&1 and <&3 are redirects, not the & that runs a command in the background.
    cmd = re.sub(r"([<>])&(\d|-)", r"\1\2", cmd)
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=";&|()")
    lex.whitespace_split = True
    seg = []
    for tok in list(lex) + [";"]:
        if tok and set(tok) <= set(";&|()"):
            if seg:
                yield split_env(seg) + (seg, tok)
            seg = []
        else:
            seg.append(tok)


def split_env(seg):
    env, i = {}, 0
    while i < len(seg):
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*)=(.*)$", seg[i])
        if m:
            env[m.group(1)] = m.group(2)
        elif os.path.basename(seg[i]) not in WRAPPERS:
            break
        i += 1
    return env, seg[i:]


def git_parts(argv):
    """Return (global -C dir or None, subcommand, its args)."""
    cdir, i = None, 1
    while i < len(argv):
        a = argv[i]
        if a in GIT_OPTS_WITH_VALUE:
            if a == "-C" and i + 1 < len(argv):
                cdir = argv[i + 1]
            i += 2
        elif a.startswith("-"):
            i += 1
        else:
            return cdir, a, argv[i + 1:]
    return cdir, None, []


def short_flag(args, letter):
    return any(re.match(r"^-[A-Za-z]*%s[A-Za-z]*$" % letter, a) for a in args)


def current_branch(cwd):
    try:
        r = subprocess.run(["git", "-C", cwd, "branch", "--show-current"],
                           capture_output=True, text=True, timeout=5)
        return r.stdout.strip()
    except Exception:
        return ""


def check_git(argv, cwd):
    cdir, sub, args = git_parts(argv)
    if sub is None:
        return None
    if sub == "stash":
        verb = next((a for a in args if not a.startswith("-")), None)
        if verb not in ("list", "show"):
            return ("git stash is banned: refs/stash is shared by every worktree and every session "
                    "in the repo, so another agent can pop your work. Park the work in a commit instead.")
    if "--no-verify" in args or (sub == "commit" and short_flag(args, "n")):
        return "--no-verify is banned: fix what the hook reports, or tell the user why it cannot pass."
    if sub == "push":
        pos = [a for a in args if not a.startswith("-")]
        refspecs = pos[1:]
        dests = [r.lstrip("+").split(":")[-1].replace("refs/heads/", "") for r in refspecs]
        if "--delete" in args or short_flag(args, "d"):
            if any(d in PROTECTED for d in dests):
                return "Deleting main/master on the remote is banned."
        if any(r.startswith(":") and r[1:].replace("refs/heads/", "") in PROTECTED for r in refspecs):
            return "Deleting main/master on the remote is banned."
    return None


def broad_search(prog, args):
    """A searcher given / or the home folder (or ~/Library) as a path: recursive for ls/grep only with -R/-r."""
    if prog in ("ls", "grep", "egrep") and not (short_flag(args, "R") or short_flag(args, "r")
                                                 or "--recursive" in args):
        return False
    return any(a.rstrip("/") in BROAD or a in BROAD for a in args if not a.startswith("-"))


def rbw_get_leaks(segs, i):
    """True when segment i is `rbw get` and its output reaches the transcript.

    Safe: piped into a command that is not a printer, or used as $(...) inside a
    command that is not a printer. Anything else (bare, redirected to a file,
    piped into cat or tee) prints or stores the password.
    """
    _, argv, _, end = segs[i]
    if {"--help", "-h", "-c", "--clipboard", "-l", "--list-fields"} & set(argv):
        return False
    for j, a in enumerate(argv):
        field = argv[j + 1] if a in ("-f", "--field") and j + 1 < len(argv) else (
            a.split("=", 1)[1] if a.startswith("--field=") else None)
        if field in ("username", "user", "uri", "uris", "name"):
            return False
    nxt = segs[i + 1][1] if i + 1 < len(segs) else []
    if end in ("|", "|&"):
        return bool(nxt) and os.path.basename(nxt[0]) in PRINTERS
    if end == ")" and i > 0:
        _, pargv, praw, pend = segs[i - 1]
        if pend == "(" and praw[-1].endswith("$"):
            return bool(pargv) and os.path.basename(pargv[0]) in PRINTERS
    return True


def check_bash(command, cwd):
    try:
        segs = list(segments(command))
    except ValueError:
        return None
    for i, (env, argv, _, _) in enumerate(segs):
        if not argv:
            continue
        prog = os.path.basename(argv[0])
        reason = None
        rbw_get = prog == "rbw" and next((a for a in argv[1:] if not a.startswith("-")), None) == "get"
        if (rbw_get and rbw_get_leaks(segs, i)) or (
                prog in PRINTERS and SUBST_RBW_GET.search(" ".join(argv[1:]))):
            reason = ("rbw get would print the password into the chat. Pipe it into the command that "
                      "needs it (`rbw get \"<item>\" | tool --password-stdin`) or pass it as "
                      "`$(rbw get \"<item>\")`. Use `rbw ls` or `rbw search` to find item names.")
        elif prog == "git":
            reason = check_git(argv, cwd)
        elif prog in ("pkill", "killall"):
            reason = ("%s is banned: a name pattern also matches other sessions' processes, and can "
                      "kill every Claude session on the Mac. Kill only PIDs you started: `kill <pid>`." % prog)
        elif prog in SEARCHERS and broad_search(prog, argv[1:]):
            reason = ("%s over / or the home folder is banned: it walks every repo and worktree, and "
                      "raises macOS privacy prompts. Search the folder you mean, or use "
                      "`mdfind -name <file>` for the whole disk." % prog)
        elif prog == "rm" and {"/", "/*"} & set(argv[1:]):
            reason = "rm of / is banned. Remove the folder you mean."
        if reason:
            return reason
    return None


def decide(event):
    tool = event.get("tool_name", "")
    inp = event.get("tool_input") or {}
    cwd = event.get("cwd") or os.getcwd()
    if tool == "Bash":
        return check_bash(inp.get("command") or "", cwd)
    if tool in ("Grep", "Glob") and broad_search("rg", [os.path.expanduser(inp.get("path") or ".")]):
        return check_bash("find /", cwd)
    return None


def selftest():
    block = [
        "git stash", "git stash push -u -m x", "git -C /tmp/x stash pop",
        "cd x && git stash", "git stash apply abc", "FOO=1 git -c a=b stash drop",
        "git commit --no-verify -m x", "git commit -nm x", "git push --no-verify",
        "git push origin :main", "git push origin --delete main",
        "echo hi\ngit stash", 'pkill -f "claude .*" -P 1', "killall node",
        "cd x && /usr/bin/pkill -f y", "sudo killall Finder",
        "find / -maxdepth 6 -name x", "find ~ -name x", "fd x /",
        "du -sh ~", "rg foo ~/", "grep -rn foo /", "find $HOME -name x", "find ~/Library -name x",
        "find /Users -name x", "rm -rf /", "rm -rf /*", "cd x && rm -fr /",
        "rbw get github", "rbw get --full github", "cd x && rbw get github", "rbw get x > /tmp/x",
        "rbw get x | cat", "rbw get x | tee f", "rbw get x | head -c 4", "echo $(rbw get x)",
        'echo "$(rbw get x)"', "rbw get x 2>&1", "rbw get x 2>&1 | cat", "rbw get -f password x", "rbw get --field totp x", "printf '%s' `rbw get x`", "/opt/homebrew/bin/rbw get x",
    ]
    allow = [
        "git stash list", "git stash show -p stash@{0}", "git status", "git commit -m 'never git stash'",
        "git push origin feature", "git push --force origin feature", "git push -f origin +feature",
        "git push origin main", "git push --force origin main", "git push -f origin HEAD:main",
        "git push origin +main", "git push --force-with-lease origin master", "git log -n 5", "git commit -m 'x' -a",
        "cat <<'EOF'\ngit stash\nEOF", "echo 'git stash'", "grep -rn 'git stash' .",
        "kill 1234", "kill $(cat x.pid)", "pgrep -fl claude", "echo pkill",
        "find ~/Coding/x -name x", "find . -name x", "fd x ~/Coding", "du -sh ~/Coding/x",
        "rg foo web/", "grep foo /etc/hosts", "ls /", "ls ~", "mdfind -name x",
        "rm -rf /tmp/x /tmp/y", "rm -rf ~/Coding/x/build",
        "rbw ls", "rbw search git", "rbw unlocked", "rbw get x | gh auth login --with-token",
        "rbw get x | pbcopy", "TOKEN=$(rbw get x) ./deploy.sh", 'export T="$(rbw get x)"',
        'curl -H "Authorization: Bearer $(rbw get x)" https://example.com', "echo rbw get",
        "grep -rn 'rbw get' .", "rbw get --help", "rbw get --help 2>&1 | grep field",
        "rbw get x 2>&1 | gh auth login --with-token", "rbw get -c github", "rbw get github --field username",
        "rbw get -l github", "rbw get --field=uris github", "git push origin main 2>&1 | tail -3",
    ]
    bad = [c for c in block if not check_bash(c, "/")] + ["ALLOWED? " + c for c in allow if check_bash(c, "/")]
    if decide({"tool_name": "Grep", "tool_input": {"pattern": "x", "path": "/"}}) is None:
        bad.append("grep tool /")
    if decide({"tool_name": "Glob", "tool_input": {"pattern": "**/x", "path": "~"}}) is None:
        bad.append("glob tool ~")
    if decide({"tool_name": "Grep", "tool_input": {"pattern": "x", "path": HOME + "/Coding"}}):
        bad.append("ALLOWED? grep tool ~/Coding")
    # pretool.sh must send every blocked case here, never pass it.
    pretool = os.path.join(os.path.dirname(os.path.realpath(__file__)), "pretool.sh")
    for c in block:
        for cwd in ("/tmp", HOME + "/Coding/x"):
            ev = json.dumps({"tool_name": "Bash", "cwd": cwd, "tool_input": {"command": c}})
            r = subprocess.run(["/bin/bash", pretool], input=ev, capture_output=True, text=True,
                               env=dict(os.environ, PRETOOL_ROUTE="1"))
            if r.stdout.strip() != "guard":
                bad.append("PRETOOL SKIPS GUARD? " + c)
    for tool, path, want in (("Grep", "~", "guard"), ("Glob", "/", "guard"), ("Grep", HOME, "guard"),
                             ("Grep", HOME + "/Coding/x", "pass"), ("Glob", None, "pass")):
        inp = {"pattern": "x"} if path is None else {"pattern": "x", "path": path}
        ev = json.dumps({"tool_name": tool, "cwd": HOME + "/Coding/x", "tool_input": inp})
        r = subprocess.run(["/bin/bash", pretool], input=ev, capture_output=True, text=True,
                           env=dict(os.environ, PRETOOL_ROUTE="1"))
        if r.stdout.strip() != want:
            bad.append("PRETOOL %s %s routes %s, not %s" % (tool, path, r.stdout.strip(), want))
    for c in bad:
        print("FAIL", c)
    print("ok" if not bad else "%d failures" % len(bad))
    return 1 if bad else 0


def main():
    if "--selftest" in sys.argv:
        return selftest()
    raw = sys.stdin.read()
    try:
        event = json.loads(raw)
        reason = decide(event)
    except Exception:
        return 0
    if reason:
        sys.stderr.write("Blocked by ~/.claude/guard.py: " + reason + "\n")
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
