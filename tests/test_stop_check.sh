#!/bin/bash
# stop-check.sh: block on promise/plan/permission endings, stay silent on finished work.
# Windows under test: promises scan the last 300 chars, plan headings and permission
# asks the last 700, and blocking happens at most once (stop_hook_active).
set -u
here=$(cd "$(dirname "$0")" && pwd)
. "$here/helpers.sh"
S="$here/../scripts/stop-check.sh"

command -v python3 >/dev/null 2>&1 || { echo "  skip: python3 not available"; finish; exit $?; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mk() { # file final-assistant-text
  {
    jq -nc '{type:"user",message:{role:"user",content:"go"}}'
    jq -nc '{type:"assistant",message:{role:"assistant",content:[{type:"text",text:"working on it"}]}}'
    jq -nc '{type:"assistant",isSidechain:true,message:{role:"assistant",content:[{type:"text",text:"I will explore the repo now"}]}}'
    jq -nc --arg t "$2" '{type:"assistant",message:{role:"assistant",content:[{type:"text",text:$t}]}}'
  } > "$1"
}

run() { # transcript stop_hook_active
  printf '{"session_id":"s1","transcript_path":"%s","stop_hook_active":%s}' "$1" "$2" | "$S"
}

filler="Traced the UV overflow to the sampler wrap mode and rebuilt the atlas padding. "

# --- must block ---
mk "$tmp/promise.jsonl" "Found the bug in render.ts. I'll fix the shader and then update the tests."
out=$(run "$tmp/promise.jsonl" false)
assert_valid_json "promise ending emits valid JSON" "$out"
assert_jq "promise ending blocks" '.decision' "block" "$out"
assert_contains "block reason names the check" "finish-the-turn" "$out"

mk "$tmp/permission.jsonl" "The refactor is mapped out. Would you like me to go ahead and apply it?"
assert_jq "permission ask blocks" '.decision' "block" "$(run "$tmp/permission.jsonl" false)"

mk "$tmp/plan.jsonl" "Investigation finished.

## Next steps
- fix the sampler wrap mode in render.ts and rebuild the atlas
- add a regression test for UV overflow at the texture seam
- rerun the visual diff at both viewports and compare against baseline"
assert_jq "next-steps plan ending blocks (700-char window)" '.decision' "block" "$(run "$tmp/plan.jsonl" false)"

mk "$tmp/wait-on-user.jsonl" "The migration script is staged. Let me know once you have run the backup and I'll apply it to production."
assert_jq "waiting-on-user-to-continue blocks" '.decision' "block" "$(run "$tmp/wait-on-user.jsonl" false)"

# --- must stay silent ---
mk "$tmp/done.jsonl" "Fixed. The shader now clamps UVs; all 42 tests pass and the screenshot shows the artifact gone."
assert_silent "finished work passes" "$(run "$tmp/done.jsonl" false)"

assert_silent "stop_hook_active always passes (block-once)" "$(run "$tmp/promise.jsonl" true)"

long=$(printf "$filler%.0s" 1 2 3 4 5 6 7 8)
mk "$tmp/early-promise.jsonl" "I'll start by reading the file. ${long} Done: fix applied, all tests pass, screenshots attached."
assert_silent "fulfilled early promise outside 300-char window passes" "$(run "$tmp/early-promise.jsonl" false)"

mk "$tmp/followup.jsonl" "Done and verified, tests pass. Let me know if you also want dark mode support."
assert_silent "follow-up offer after completed work passes" "$(run "$tmp/followup.jsonl" false)"

# Last real assistant message is finished; a later sidechain line carries a promise.
mk "$tmp/sidechain-last.jsonl" "Done: fix verified end to end, screenshots attached."
jq -nc '{type:"assistant",isSidechain:true,message:{role:"assistant",content:[{type:"text",text:"Next steps: I will scan the remaining files."}]}}' \
  >> "$tmp/sidechain-last.jsonl"
assert_silent "sidechain messages are ignored" "$(run "$tmp/sidechain-last.jsonl" false)"

# --- resilience (all fail-open) ---
assert_silent "missing transcript passes" "$(run "/nonexistent/nope.jsonl" false)"
assert_silent "malformed hook JSON passes" "$(echo 'garbage' | "$S")"
assert_silent "empty hook input passes" "$(printf '' | "$S")"
printf 'not json\n{"broken\n' > "$tmp/corrupt.jsonl"
assert_silent "corrupt transcript lines pass" "$(run "$tmp/corrupt.jsonl" false)"

finish
