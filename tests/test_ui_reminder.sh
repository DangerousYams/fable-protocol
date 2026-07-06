#!/bin/bash
# ui-verify-reminder.sh: fires on user-visible files, debounces per session,
# ignores everything else. TMPDIR is overridden so debounce flags stay isolated.
set -u
here=$(cd "$(dirname "$0")" && pwd)
. "$here/helpers.sh"
S="$here/../scripts/ui-verify-reminder.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

run() { # session file
  printf '{"session_id":"%s","tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$1" "$2" \
    | TMPDIR="$tmp" "$S"
}

# --- fires on user-visible files ---
out=$(run sesA /proj/src/components/Nav.tsx)
assert_valid_json "tsx edit emits valid JSON" "$out"
assert_jq "tsx edit targets PostToolUse" '.hookSpecificOutput.hookEventName' "PostToolUse" "$out"
assert_contains "reminder names the file" "/proj/src/components/Nav.tsx" "$out"
assert_contains "reminder demands rendered verification" "rendered result" "$out"

assert_contains "shader file fires" "water.frag" "$(run sesB /game/assets/water.frag)"
assert_contains "path under /scenes/ fires regardless of extension" "level1.ts" "$(run sesC /game/src/scenes/level1.ts)"
assert_contains "css file fires" "theme.css" "$(run sesD /proj/styles-src/theme.css)"

# --- debounce ---
assert_silent "second edit in same session is debounced" "$(run sesA /proj/src/components/Other.tsx)"
assert_contains "different session is not debounced" "Other.tsx" "$(run sesE /proj/src/components/Other.tsx)"

# --- ignores non-UI work ---
assert_silent "backend file is silent" "$(run sesF /proj/src/db/schema.ts)"
assert_silent "plain markdown is silent" "$(run sesG /proj/docs/notes.md)"

# --- resilience ---
assert_silent "missing file_path is silent" "$(printf '{"session_id":"sesH","tool_input":{}}' | TMPDIR="$tmp" "$S")"
assert_silent "garbage input is silent" "$(echo 'garbage' | TMPDIR="$tmp" "$S")"

finish
