---
name: soak-test
description: Plan and analyze a long bot-vs-bot or recorded-input soak of One Stroke that checks checksum stability, rollback health and memory over many matches, plus an optional owner-played session.
argument-hint: "[duration: 20m | 1h | 2h | 8h] [focus: determinism | memory | stability | all]"
allowed-tools: Read, Glob, Grep, Write, PowerShell
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Soak Test

A soak is a long run with specific things to watch: checksum drift that appears only after thousands of frames, slow memory growth across rounds and matches, rollback buffers that grow, state that breaks only after N repetitions (Ink at the cap, decoys and Needles never freed, Burning Scroll not reset between rounds, score past 5), and frame-time drift. This skill writes the protocol, runs a headless soak if a runner exists, and reads the results. Network quality is measured, not felt; feel and fatigue in an owner-played session are the owner's verdict.

## 1. Arguments

Duration default `1h` of simulated play (a match is 3-6 minutes, so about 10-20 matches). `20m` for one fix, `2h` before a two-PC test, `8h` overnight before the Phase 1 gate. Headless runs may tick faster than real time; record both simulated frames and wall time. Focus default `all`; narrow focus is for regression soaks after a specific fix.

## 2. Context

Read: `docs/PROJECT_CONTEXT.md` (netcode row, match length), `docs/ARCHITECTURE.md` (one frame, checksums), `scripts/tuning.gd` (`CHECKSUM_INTERVAL_FRAMES`, `MAX_ROLLBACK_FRAMES`, `INPUT_DELAY_FRAMES`), the current phase tasks, and the latest soak or playtest note in `docs/reports/`, to avoid re-logging known issues. Budgets: 1280x720, Compatibility renderer; any memory or frame-time ceiling the owner has set (else "not set"). What exists bounds what the soak covers: no bot means no bot-vs-bot soak, no net driver means no rollback soak. Say so; do not protocol checks for code that does not exist yet.

Find a soak runner (Glob `tools/*soak*`, `tests/**/*soak*`). If none exists, offer the design below as a step for the owner's roadmap; do not build it unasked.

## 3. Soak kinds

- **Recorded-input replay**: one input log fed to two fresh simulations with the same seed and arena; checksums compared every frame. Any mismatch is a determinism bug.
- **Bot vs bot**: two bots drive one simulation through the same input path as players, match after match with varied seeds; the input log is saved so any failure can be replayed.
- **Rollback soak**: two simulation instances in one process through the net driver with simulated latency (60-150 ms), jitter and loss; checksum compared every `CHECKSUM_INTERVAL_FRAMES`, rollbacks counted.
- **Owner session** (optional): the owner plays Practice for the duration; the protocol below is filled in by hand.

## 4. What to observe

**Determinism**: checksum mismatches (must be 0); first mismatching frame, seed and input log if any (hand to `determinism-check`). Rollback count, max depth, any rollback past `MAX_ROLLBACK_FRAMES`.

**Memory**: `Performance.get_monitor` for static memory, object count and orphan nodes (confirm the 4.7 monitor names in the editor's Debugger > Monitors at T+0 and record the unit as displayed). Thresholds are ratios against this run's own T+0:
- Memory growth over 20% from T+0 after the first 15 minutes, sustained across later checkpoints: suspect a leak.
- Object count and orphan nodes should return to their T+0 value between matches; a rising floor is a leak.
- Saved-state and input-history buffers stay at their fixed size.

If nothing was measured, the verdict is NOT ASSESSED for memory.

**Stability (each checkpoint)**: no crash, hang or stalled frame counter; frame time steady; re-simulating a full rollback fits in one frame; with a view attached, audio and HUD (Ink, score) still correct and no view effect stuck from a rolled-back frame.

**Repetition checks**: after many rounds: Ink resets each round; projectiles, decoys and footprints are freed; the burn zone and timer reset each round; trades replay the round without a point; the match ends at 5 and a new one starts clean.

## 5. Checkpoints and protocol

20m: T+0, 5, 10, 15, 20. 1h: T+0, 15, 30, 45, 60. 2h: T+0, 20, 40, 60, 80, 100, 120. 8h: every hour.

```markdown
# Soak Test Protocol
> Date / Duration / Focus / Kind / Godot 4.7.x / Build commit / Seeds

## Setup
- [ ] Runner and command line recorded; input logs saved to <path>
- [ ] Monitor names confirmed: <record>
- [ ] Known issues to watch: <from latest note>

## Baseline (T+0)
| Metric | Value (unit) |
| Memory | | Object count | | Orphan nodes | | Frame time | | Sim frames | |

## Checkpoint log (repeat per checkpoint)
### T+<N>
| Metric | Value | Delta vs T+0 | Alert? |
Determinism: checksum mismatches <N>; rollbacks <N>, max depth <N>
Stability: [ ] no crash [ ] frame counter advancing [ ] frame time ok [ ] buffers fixed size
Repetition: [ ] Ink resets [ ] entities freed [ ] burn resets [ ] match flow to 5
Free notes:

## Post-session analysis
Memory trend; leak Y/N; matches and frames simulated; checksum mismatches; rollback stats; issues SOAK-001..: severity (S1 crash/desync, S2 broken rule, S3 annoying, S4 cosmetic), checkpoint, seed, description.

## Verdict
```

## 6. Verdict rules

PASS: zero checksum mismatches, no leak, stable. PASS WITH CONCERNS: minor drift in memory or frame time, fixable later. FAIL: any checksum mismatch, a confirmed leak, a crash or hang. **NOT ASSESSED**: the soak ended before its checkpoints, no runner or memory instrumentation existed, the build crashed for unrelated reasons, or the protocol was written but never run. A protocol is not a result, and a short soak cannot pass: record `NOT ASSESSED - reached T+<N> of <duration>; checkpoints <list> not reached`. NOT ASSESSED ranks above both passes and below FAIL: a desync seen at T+20 is a real finding at any length.

## 7. Output

Present the protocol, then write it only when the owner wants a file: `docs/reports/soak-test-YYYY-MM-DD-<duration>.md`. Desyncs go to `determinism-check` with the seed and input log; other bugs to `bug-report`. After a FAIL and a fix, run `smoke-check` again. Follow `CLAUDE.md`: never claim a duel feels right or tuned from a soak.
