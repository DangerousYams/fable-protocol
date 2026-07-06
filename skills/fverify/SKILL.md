---
name: fverify
description: End-to-end verification pass - drive the real app and observe behavior before calling work done. Web - screenshots in light/dark and narrow/wide with real content. Game - play or record the loop and judge feel. Run before reporting any nontrivial change complete.
---

# fverify: verify by observation

"Done" is a claim about behavior, so the evidence must be observed behavior. Follow the steps in order and report what you saw, not what should happen.

## 1. Name the observable

Write down the user-visible behavior this change should produce (and, for fixes, the broken behavior that should now be gone). This is your pass/fail criterion; if you cannot name one, the change is not verifiable and you should say so instead of running this skill as theater.

## 2. Run the real thing

Start the dev server or game build the way a user would. Watch startup output and the console for errors; a clean boot is the entry ticket, not the verification.

## 3. Drive the changed flow

Exercise the specific flow the change affects, not just the happy boot path.

**Web**: screenshot the rendered result in light and dark themes, at a narrow (mobile) and a wide viewport, with realistic content lengths (long titles, empty states, many items). Check the browser console and failed network requests while driving the flow.

**Game**: play the loop the change touches. If feel changed (movement, combat, camera, animation timing), record a GIF of the interaction. Judge input response, easing, and weight from the recording, not from the constants in the code.

## 4. Judge taste when taste changed

For nontrivial visual or feel changes, hand the screenshots or recording plus the design intent to fable-protocol:taste and act on its ranked list. Do not self-certify aesthetics from the code.

## 5. Run the mechanical checks

Tests, typecheck, lint - whatever the project has. These are necessary and cheap; they are not a substitute for steps 2-4.

## 6. Report evidence

State what you observed with the artifacts (screenshot paths, command output). Failures verbatim, including your own: "the narrow viewport clips the nav" is a finding, not something to quietly fix and omit. If anything was not verified, say which part and why.
