---
name: freview
description: Adversarial review of a diff or completed work - find issues through parallel lenses, then each finding must survive independent refutation before being reported. Use for pre-commit review or for judging delegate output against its brief.
---

# freview: review that survives refutation

A finding you report and later retract costs more trust than a finding you never made. Only refutation-tested findings leave this skill.

## 1. Scope

Pin down exactly what is under review: the diff range, the files, and (for delegate work) the original brief with its acceptance criteria. Review against intent, not just against "does the code look fine".

## 2. Find in parallel

Spawn finder agents in one message, each with a single lens: correctness, security, performance, simplicity/reuse, and (for user-facing work) UX/consistency. Each finder returns findings with file:line, the failure scenario (concrete inputs or state leading to the wrong outcome), and severity. A finding without a failure scenario is an opinion; finders should discard those themselves.

## 3. Dedup

Merge findings across lenses by file and root cause. Plain reasoning, not another agent.

## 4. Refute

For every nontrivial finding, spawn 2-3 fable-protocol:refuter agents in parallel, each independently trying to disprove it against the actual code. Majority refuted = the finding dies. Do not skip this for findings that feel obviously right; plausible-but-wrong is the failure mode this step exists to catch.

## 5. Report

Confirmed findings ranked by severity, each with file:line and its failure scenario. Then one line on what was checked and came back clean, so the absence of findings is informative. If nothing survived refutation, say exactly that; do not pad the report with style nits to look thorough.
