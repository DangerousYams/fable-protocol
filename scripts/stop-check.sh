#!/bin/bash
# fable-protocol Stop hook: block once per turn if the final assistant message ends on
# a promise, a plan, or a permission request instead of a finished outcome.
# stop_hook_active guarantees block-at-most-once semantics; fail-open on any error.
set -u

command -v python3 >/dev/null 2>&1 || exit 0
input=$(cat 2>/dev/null || true)
[ -n "$input" ] || exit 0

HOOK_INPUT="$input" python3 - <<'PY'
import json, os, re, sys

try:
    hook = json.loads(os.environ.get("HOOK_INPUT", ""))
except Exception:
    sys.exit(0)

# Already continued once from this hook: always allow the stop.
if hook.get("stop_hook_active"):
    sys.exit(0)

path = hook.get("transcript_path") or ""
if not path:
    sys.exit(0)

last_text = ""
try:
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
            except Exception:
                continue
            if entry.get("type") != "assistant" or entry.get("isSidechain"):
                continue
            content = (entry.get("message") or {}).get("content") or []
            texts = [b.get("text", "") for b in content
                     if isinstance(b, dict) and b.get("type") == "text"]
            if texts:
                last_text = "\n".join(texts)
except Exception:
    sys.exit(0)

if not last_text:
    sys.exit(0)

# Only the tail matters: a promise mid-message followed by finished work is fine.
# Promises are only a problem in the closing sentences; plans and permission asks
# get a wider window because they are structural endings.
tail = last_text[-700:]
tail_close = last_text[-300:]

promise_patterns = [
    r"\b(?:I'?ll|I will|Let me now|Next,? I(?:'ll| will))\s+\w+",   # promise of future work
]
ending_patterns = [
    r"(?:^|\n)\s*#{0,4}\s*next steps\b",                            # plan-shaped ending
    r"\b(?:would you like me to|want me to|shall I|should I (?:go ahead|proceed)|do you want me to)\b",  # permission request
    r"\blet me know (?:when|once|if) you(?:'ve| have| are|'re)?\b.{0,40}(?:and I(?:'ll| will)|so I can)\b",  # waiting on user to continue own work
]

hit = any(re.search(p, tail_close, re.IGNORECASE) for p in promise_patterns) \
    or any(re.search(p, tail, re.IGNORECASE) for p in ending_patterns)
if not hit:
    sys.exit(0)

reason = (
    "fable-protocol finish-the-turn check: your message ends on a promise, a plan, or a "
    "permission request. If the remaining work is reversible and within the user's request, "
    "do it now with tool calls and end with the outcome instead. If you are genuinely blocked "
    "on a decision only the user can make, rewrite the message so that question is the clear "
    "point of it, then stop again (this check fires at most once per turn). If the phrase was "
    "a follow-up offer after completed work, stop again unchanged."
)
print(json.dumps({"decision": "block", "reason": reason}))
sys.exit(0)
PY
exit 0
