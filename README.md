# fable-protocol

A Claude Code plugin that makes Opus sessions work more like Fable 5. It can't raise the model's reasoning ceiling, but a lot of what makes Fable sessions feel better is process, and process can be enforced: turns that actually finish, "done" backed by evidence from running the real thing, cheap agents doing the grunt reading, and judgment calls that get a second opinion instead of a self-approval.

Built for web and game development work. Composes with [muxer](https://github.com/DangerousYams/muxer) but does not require it.

## Two profiles

The judgment checkpoints (architecture forks, creative direction, pre-ship review) route differently depending on whether a Fable-tier escalation path exists:

| Profile | When | Checkpoint routing |
|---|---|---|
| `oracle` | muxer with its `oracle` agent is installed | One self-contained brief escalated to `muxer:oracle` (Fable, premium billing), one shot |
| `panel` | No Fable available | Three parallel `fable-protocol:judge` agents with distinct lenses (correctness, simplicity, user impact); majority verdict |

Profile resolution order: `FABLE_PROTOCOL_PROFILE` env var, then `~/.claude/fable-protocol.json` (`{"profile": "oracle"}` or `"panel"`), then auto-detect (oracle if `muxer:oracle` is found on disk, panel otherwise). If `oracle` is requested but muxer is missing, it downgrades to `panel` and says so in the injected context.

The plugin goes dormant when the session itself runs on Fable.

## What's inside

**Hooks**

- `SessionStart` injects the Fable operating protocol: finish-the-turn rules, outcome-first communication, verify-by-observation, delegation discipline, judgment checkpoints, and web/game-specific rules.
- `Stop` blocks at most once per turn when the final message ends on a promise ("I'll..."), a plan ("Next steps"), or a permission request ("Shall I..."), and tells the model to finish the work instead. `stop_hook_active` guarantees it never loops.
- `PostToolUse` on Edit/Write to user-visible files (tsx, css, svelte, shaders, `/components/`, `/scenes/`, ...) injects a reminder to verify rendered output before claiming done. Debounced to once per 15 minutes per session.

**Agents**

- `fable-protocol:judge` - one member of the three-judge panel (Opus, distinct lens per instance).
- `fable-protocol:refuter` - adversarial verifier; spawn 2-3 per uncertain claim, majority-refuted claims die.
- `fable-protocol:taste` - judges visual/feel quality from screenshots and recordings only; refuses to judge from source code.

**Skills**

- `fplan` - plan with parallel exploration, checkpointed forks, one committed recommendation.
- `fverify` - end-to-end observation pass (web: light/dark, narrow/wide screenshots; game: play/record the loop) before calling work done.
- `freview` - parallel finders per lens, then every finding must survive independent refutation.

## Install

```
/plugin marketplace add DangerousYams/fable-protocol
/plugin install fable-protocol@fable-protocol
```

Or from a local clone, pass the directory to `marketplace add` instead of the GitHub slug.

Then start a session on Opus and check that the protocol appears in session context. To force a profile:

```
export FABLE_PROTOCOL_PROFILE=panel   # or oracle
```

## Tests

```
tests/run.sh          # everything
tests/run.sh stop     # only test files whose name contains "stop"
```

Four suites, ~58 assertions: session-protocol profile resolution and fable dormancy, Stop-hook block/pass decisions across message shapes, UI-reminder matching and debounce, and manifest/structure checks. Dependencies: bash and jq (python3 for the Stop-hook suite; the `claude` CLI enables one extra validation check and is skipped cleanly when absent).

Tests are hermetic: every case overrides `HOME` or `TMPDIR` into a throwaway mktemp dir, so your real muxer install, `~/.claude` config, and debounce state are never read or written. The suite exits nonzero on any failure.

## Design notes

- All hook scripts fail open: any parse error or missing dependency (jq, python3) means the hook emits nothing and the session behaves as stock.
- The Stop hook only scans the tail (last 700 chars) of the final message, so a promise mid-message followed by finished work never triggers it. Because it blocks at most once, a false positive costs one extra model turn; the model is told to stop again unchanged if the flagged phrase was a legitimate follow-up offer.
- The panel substitutes breadth for depth: three independent Opus judgments with forced-diverse lenses approximate a stronger single judge far better than one Opus asked three times. It is still not Fable; expect the residual gap on genuinely hard calls, which is exactly what the `oracle` profile is for.

## License

MIT
