#!/bin/bash
# The PreToolUse hook. A Bash, Grep or Glob call that cannot trip guard.py passes
# here with no Python start, so most tool calls pay almost nothing. Anything
# else goes to guard.py, which refuses or passes.
#
# The filter must match a superset of what guard.py bans. guard.py --selftest
# checks that every blocked case routes there; PRETOOL_ROUTE=1 prints the route.

IFS= read -r -d '' input
risky='stash|verify|push|commit|kill|rbw'
broad='(^|[[:space:]"'\''=\\])(/|/\*|~|\$HOME|\$\{HOME\}|/Users|'"$HOME"'|/Volumes|/System|/Library|/private|/private/var|/private/tmp/\.\.|~/Library|\$HOME/Library|'"$HOME"'/Library)/?([[:space:]"'\'';|&)\\]|$)'
if [[ $input =~ \"tool_name\":[[:space:]]*\"Bash\" ]] && ! [[ $input =~ $risky ]] && ! [[ $input =~ $broad ]]; then
  [ -n "$PRETOOL_ROUTE" ] && { echo pass; exit 0; }
  exit 0
fi
if [[ $input =~ \"tool_name\":[[:space:]]*\"(Grep|Glob)\" ]] && ! [[ $input =~ $broad ]]; then
  [ -n "$PRETOOL_ROUTE" ] && { echo pass; exit 0; }
  exit 0
fi
[ -n "$PRETOOL_ROUTE" ] && { echo guard; exit 0; }
exec "$(dirname "$0")/guard.py" <<<"$input"
