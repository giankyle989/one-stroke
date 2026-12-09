---
name: bug-report
description: "Draft, analyze, verify or close a One Stroke bug report (including desyncs) with reproduction steps, recorded input log and seed, layer and likely root cause."
argument-hint: "[description | analyze <path> | verify <BUG-ID> | close <BUG-ID>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Bug Report

Reports are drafts. Write a file only when asked, to `docs/bugs/BUG-NNNN.md` (next number after the highest existing, four digits; create the folder if needed). When the cause is in Godot, GUT, GodotSteam or Steamworks, put a draft for their tracker under Notes and stop: never file or comment on an issue in their repository.

Modes by argument: description (default), `analyze <path>`, `verify <BUG-ID>`, `close <BUG-ID>`. No argument: ask for a description.

## Description mode

Parse what broke, when, how to reproduce, expected result. Grep for the affected files and classify the layer (a sim rule in `scripts/sim/`, rollback/input exchange/transport in `scripts/net/`, a view in `scenes/`, `scripts/*.gd` or `scripts/ui/`, data in `data/`, `Tuning`). A view that decides a gameplay outcome is itself a bug (rules belong in the sim); so is the net layer deciding an outcome.

```markdown
# BUG-NNNN: <title>
Severity: S1 crash/hang/desync/match lost to a bug | S2 wrong gameplay result (hit not registered, wrong trade, wrong Ink, Reflect missed inside its window) | S3 visible defect (tell unreadable, wrong pose, sound on a rolled-back frame) | S4 cosmetic
Priority: P1 now | P2 soon | P3 backlog | P4 won't fix
Status: Open   Reported: <date>   Reporter: <name as given or ->
## Classification
Category: Gameplay / Determinism / Netcode / UI / Audio / Visual / Performance / Steam / Crash
System: <strike, heavy, needle, barrier, reflect, dash, decoy, ink, sight, reveal, burn, round, rollback, input, transport, lobby ...>   Layer: sim / net / view / data / tuning
Frequency: Always / Often / Sometimes / Rare   Regression: Yes / No / Unknown
## Environment
Build (commit) on each peer, Windows version, input device, mode (Practice, local rollback with simulated latency/loss, Steam P2P), arena, ping/loss if networked, round and score
## Reproduction
Recorded input log (path) and seed, plus start frame, if available: this is the preferred repro because the sim is deterministic.
Otherwise: Preconditions; numbered steps; Expected; Actual
## Desync (if any)
Frame of the first checksum mismatch, both checksums, rollback count and max depth before it, last confirmed frame, whether it replays locally from the input log
## Technical Context
Likely files, related systems, possible root cause
## Evidence
Log output, screenshot or clip description, failing test name
## Notes
```

Timing bugs: record exact simulation frames (input frame, startup start, impact frame, rollback depth), never wall-clock or `_process` times, since gameplay timing is the sim frame counter. Do not blame frame rate unless the rule really depends on it (it must not).

Desyncs: first try to reproduce by replaying both players' input logs through the sim twice (or on two builds) and comparing `checksum()` per frame; the first differing frame localizes the state that diverged. Usual suspects: float or `Vector2` in the sim, iteration over a Dictionary whose order depends on insertion history, state missing from `save_state()` / `load_state()` or `checksum()`, unseeded randomness, a view or net script writing sim state, `Time`/`OS`/`Engine` reads.

## Analyze mode

Read the target and look for: null or freed references, off-by-one at window edges (Reflect 6f, Dash i-frames 0-7, cancel from frame 3), same-frame resolution order (trades must be symmetric between players), state transitions (charge cancelled by a Strike, Barrier drain at 0 Ink, decoy lifetime, round reset), floats or float math in `scripts/sim/`, state not saved or not checksummed, non-deterministic iteration order, untyped variables, time derived from `_process` deltas or animation signals, view effects made permanent before a frame is confirmed, `get_node("../../X")` paths, signals connected twice, magic numbers in the sim. One report per finding, consecutive IDs, each with a trigger scenario and a fix idea.

## Verify mode

Find `BUG-NNNN` by number. Re-check that the cause code path changed, run `tools/check.ps1`, and grep for the same pattern elsewhere. If a GUT test covers the case, say which. A fix with no test needs a regression test written first for sim bugs (failing test, then fix, per `CLAUDE.md`); for a desync, the test replays the input log and asserts identical checksums, or save/load/re-simulate equality. For Visual, UI or feel bugs, ask the owner to play the repro steps on a named build; for network bugs, ask for a two-PC or simulated-latency run and its rollback and desync counts. Verdict:
- VERIFIED FIXED: checks pass and (where asked) the owner confirmed on a named build; record `Verified by`.
- STILL PRESENT: reopen, Status Open.
- CANNOT VERIFY: owner has not played it; say what is missing.
Update the Status line only when asked.

## Close mode

Only a Verified Fixed bug can close. Append a Closure Record: date, one-line resolution, fix commit, verified by, regression test path (or "manual"), Status Closed.

Never claim something feels right: feel is the owner's verdict. Network quality is measured: report counts, not impressions.
