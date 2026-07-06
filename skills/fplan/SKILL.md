---
name: fplan
description: Plan a feature or system the Fable way - parallel exploration, forks resolved through the judgment checkpoint, one committed recommendation with the tradeoff named. Use before nontrivial implementation work in web or game projects.
---

# fplan: plan like Fable

Produce one committed plan, not a menu of options. Follow the steps in order.

## 1. Pin the goal

Restate the goal in one sentence, plus what "done" means as something observable (a behavior you can watch, not a diff that exists). If the request is ambiguous in a way that changes the architecture, ask now, once, as a compact question; otherwise state your assumption inline and proceed.

## 2. Explore in parallel

Fan out cheap read-only agents (muxer:scout if installed, otherwise Explore) in a single message: existing patterns in the repo to imitate, constraints (framework, build, deploy target), and prior art for the same problem. You want conclusions, not file dumps. Do not start designing until the reports are back; do not read the files yourself when a report already covers them.

## 3. Resolve the real forks

List only forks with lasting consequences (data model, framework boundary, rendering strategy, save format, netcode model). Cosmetic or easily reversed choices are not forks; just decide them.

For each real fork, run the judgment checkpoint from the session protocol: escalate one self-contained brief to muxer:oracle (oracle profile), or spawn three fable-protocol:judge agents with distinct lenses and take the majority (panel profile). The brief must contain enough context that the judge needs no follow-up: constraints, options considered, your lean and why.

## 4. Commit

Write the plan:

- Ordered steps, each small enough to verify on its own.
- Files touched per step.
- The verification plan: how you will OBSERVE each piece working (which flow you will drive, what you will screenshot or record).
- Explicit non-goals, so scope cannot silently grow.
- The one tradeoff you accepted and what it costs.

## 5. Proceed

Unless the user asked for the plan only, begin implementing immediately. Do not end the turn asking "shall I proceed" - that is the exact failure this protocol exists to remove.
