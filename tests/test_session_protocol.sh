#!/bin/bash
# session-protocol.sh: profile resolution, fable dormancy, downgrade note, output shape.
# HOME is overridden per case so the real machine's muxer install never leaks in.
set -u
here=$(cd "$(dirname "$0")" && pwd)
. "$here/helpers.sh"
S="$here/../scripts/session-protocol.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Isolated homes: one bare, one with a fake muxer oracle (repo layout),
# one with a fake oracle in the plugin cache layout.
mkdir -p "$tmp/home-bare"
mkdir -p "$tmp/home-repo-oracle/muxer/agents" && touch "$tmp/home-repo-oracle/muxer/agents/oracle.md"
mkdir -p "$tmp/home-cache-oracle/.claude/plugins/cache/somewhere/muxer/9.9.9/agents" \
  && touch "$tmp/home-cache-oracle/.claude/plugins/cache/somewhere/muxer/9.9.9/agents/oracle.md"

opus_input='{"model":"claude-opus-4-8","session_id":"t"}'

run() { # home extra-env...
  local home="$1"; shift
  printf '%s' "$opus_input" | env -u FABLE_PROTOCOL_PROFILE HOME="$home" "$@" "$S"
}

# --- auto-detect ---
out=$(run "$tmp/home-bare")
assert_valid_json "auto/no-oracle emits valid JSON" "$out"
assert_jq "auto/no-oracle hookEventName" '.hookSpecificOutput.hookEventName' "SessionStart" "$out"
ctx=$(printf '%s' "$out" | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "auto/no-oracle resolves to panel" "Active judgment profile: panel." "$ctx"
assert_contains "panel checkpoint names the judge agents" "THREE fable-protocol:judge" "$ctx"
assert_not_contains "panel text does not route to oracle" "muxer:oracle" "$ctx"
assert_contains "protocol carries finish-the-turn rule" "FINISH THE TURN" "$ctx"

ctx=$(run "$tmp/home-repo-oracle" | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "auto/repo-layout oracle resolves to oracle" "Active judgment profile: oracle." "$ctx"
assert_contains "oracle checkpoint routes to muxer:oracle" "muxer:oracle" "$ctx"

ctx=$(run "$tmp/home-cache-oracle" | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "auto/cache-layout oracle resolves to oracle" "Active judgment profile: oracle." "$ctx"

# --- env override beats auto-detect ---
ctx=$(printf '%s' "$opus_input" | HOME="$tmp/home-repo-oracle" FABLE_PROTOCOL_PROFILE=panel "$S" \
  | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "env panel overrides oracle-on-disk" "Active judgment profile: panel." "$ctx"

# --- config file resolution ---
mkdir -p "$tmp/home-cfg/.claude"
echo '{"profile":"panel"}' > "$tmp/home-cfg/.claude/fable-protocol.json"
cp -R "$tmp/home-repo-oracle/muxer" "$tmp/home-cfg/muxer"
ctx=$(run "$tmp/home-cfg" | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "config-file panel overrides oracle-on-disk" "Active judgment profile: panel." "$ctx"

# --- oracle requested but unavailable: downgrade with note ---
ctx=$(printf '%s' "$opus_input" | HOME="$tmp/home-bare" FABLE_PROTOCOL_PROFILE=oracle "$S" \
  | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "oracle-without-muxer downgrades to panel" "Active judgment profile: panel" "$ctx"
assert_contains "downgrade is announced" "muxer:oracle is not installed" "$ctx"

# --- dormant on fable sessions ---
out=$(echo '{"model":"claude-fable-5"}' | HOME="$tmp/home-bare" "$S")
assert_silent "fable session gets no protocol" "$out"

# --- resilience ---
out=$(echo 'not json at all' | HOME="$tmp/home-bare" "$S"; echo "rc=$?")
assert_contains "garbage input exits 0" "rc=0" "$out"
out=$(printf '' | HOME="$tmp/home-bare" "$S"; echo "rc=$?")
assert_contains "empty input exits 0" "rc=0" "$out"

finish
