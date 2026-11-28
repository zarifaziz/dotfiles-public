#!/usr/bin/env bash
# SessionEnd hook: kill the language servers this Claude session started.
#
# The LSP plugins (rust-analyzer, gopls, pyright, typescript, lua) start one
# server per session and never stop it, so servers pile up across sessions and
# worktrees; rust-analyzer alone can hold 4-8 GB. Only this session's direct
# children are killed, so other running sessions keep theirs.

set -uo pipefail
cat >/dev/null 2>&1 || true

pid=$$
claude_pid=""
for _ in $(seq 1 12); do
    pid=$(ps -p "$pid" -o ppid= 2>/dev/null | tr -d ' ')
    [ -z "$pid" ] || [ "$pid" = "1" ] && break
    if [ "$(basename "$(ps -p "$pid" -o comm= 2>/dev/null)")" = "claude" ]; then
        claude_pid="$pid"
        break
    fi
done
[ -z "$claude_pid" ] && exit 0

for cpid in $(pgrep -P "$claude_pid" 2>/dev/null); do
    case "$(ps -p "$cpid" -o command= 2>/dev/null)" in
        */rust-analyzer*|*/gopls*|*/pyright*|*/typescript-language-server*|*/lua-language-server*)
            # Children first: rust-analyzer-proc-macro-srv, pyright workers.
            pkill -TERM -P "$cpid" 2>/dev/null || true
            kill -TERM "$cpid" 2>/dev/null || true
            ;;
    esac
done
exit 0
