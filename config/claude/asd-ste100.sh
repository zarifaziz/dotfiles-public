session=$(jq -r '.session_id // "unknown"')
marker="${TMPDIR:-/tmp}/claude-asd-ste100-$session"

# Inject once per session; later prompts get empty stdout, which adds nothing.
[ -e "$marker" ] && exit 0
: > "$marker"

cat ~/.claude/ASD-STE100.md
