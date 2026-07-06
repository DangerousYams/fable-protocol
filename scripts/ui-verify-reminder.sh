#!/bin/bash
# fable-protocol PostToolUse hook (Edit|Write|MultiEdit): after a user-visible file changes,
# remind the model once per 15 minutes to verify rendered output before claiming done.
# Fail-open on any error.
set -u

command -v jq >/dev/null 2>&1 || exit 0
input=$(cat 2>/dev/null || true)
[ -n "$input" ] || exit 0

file_path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""' 2>/dev/null || true)
session_id=$(printf '%s' "$input" | jq -r '.session_id // "nosession"' 2>/dev/null || true)
[ -n "$file_path" ] || exit 0

case "$file_path" in
  *.tsx|*.jsx|*.css|*.scss|*.sass|*.less|*.vue|*.svelte|*.html|*.htm|\
  *.glsl|*.vert|*.frag|*.shader|*.wgsl|\
  */components/*|*/ui/*|*/scenes/*|*/styles/*|*/shaders/*) : ;;
  *) exit 0 ;;
esac

# Debounce: at most one reminder per session per 15 minutes.
flag="${TMPDIR:-/tmp}/fable-protocol-ui-${session_id}"
if [ -f "$flag" ]; then
  now=$(date +%s)
  mtime=$(stat -f %m "$flag" 2>/dev/null || stat -c %Y "$flag" 2>/dev/null || echo 0)
  [ $((now - mtime)) -lt 900 ] && exit 0
fi
touch "$flag" 2>/dev/null || true

msg="fable-protocol: ${file_path} is user-visible. Before reporting this work done, verify the rendered result by observation: web = screenshot light+dark and a narrow viewport with real content; game = run it and watch or record the loop. For nontrivial visual or feel changes, hand the artifacts to fable-protocol:taste. Reading the code cannot confirm it looks or feels right."

jq -n --arg ctx "$msg" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}'
exit 0
