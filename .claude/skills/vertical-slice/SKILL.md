---
name: vertical-slice
description: Plan, check and debrief the Phase 1 vertical slice (Godot port of the prototype, Bamboo Grove, Practice with the bot, rollback, Steam P2P on Spacewar) with a falsifiable validation question and a PROCEED, PIVOT, KILL or NOT ASSESSED verdict.
argument-hint: "[plan | debrief | report]"
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Vertical Slice

The slice answers: does the duel survive the move from the browser prototype to a deterministic, rollback-netcoded Godot build, and does it still play the same across two PCs? In PROJECT_CONTEXT this is **Phase 1**: Godot port of the prototype, one arena (Bamboo Grove), Duel mode, Practice with the bot, local rollback with simulated latency, Steam P2P through Spacewar (app 480). Its gate has two halves: the owner signs off the Godot duel side by side with the prototype, and two PCs finish a first-to-5 match over Steam P2P with no desync. It is the highest-risk moment for scope creep: cut polish, never determinism or tells, and never add anything not on the Phase 1 list (no store page, Easy Anti-Cheat, cosmetics, Moon Bridge or Paper House).

Only valid while the current phase in PROJECT_CONTEXT is 1, or to debrief it. If a later phase is current, say so and stop. The slice is built in this repo under the normal layout (`scripts/sim/` for rules, `scripts/net/` for rollback and Steam, views for drawing), step by step per `docs/ROADMAP.md` and `CLAUDE.md`, not in a throwaway folder. Code that is not production quality does not enter `scripts/sim/`.

## 1. Load context

Read `docs/PROJECT_CONTEXT.md` (pillars, Phase 1 row, gate and tasks, fixed decisions, out of scope), `docs/ARCHITECTURE.md`, `docs/ROADMAP.md` (which steps are ticked), and the ADR filenames in `docs/adr/`. Open `docs/prototype/one-stroke-prototype.html` only for the behaviors being compared. Findings from any earlier playtest or soak in `docs/reports/`.

## 2. Validation question (plan)

Write one falsifiable question with both halves:

> Does the Godot duel match the prototype's actions, tells and timing closely enough that the owner signs it off side by side, and do two PCs finish a first-to-5 match over Steam P2P with zero desyncs at [N] ms latency, within [X] weeks?

Pillars to test: "every death is readable" (each action's tell visible and audible), "acting reveals you" (Splash Reveal, Needle trail, decoy), "skill is the only advantage" (identical simulation on both PCs). Define measurable success criteria, for example: every row of the action table behaves at its frame values in exact-number tests; the owner lists no behavior difference he does not accept; a recorded-input soak shows zero checksum mismatches; the two-PC match logs rollback counts, max depth and round-trip latency, with zero desyncs.

Scope discipline: the seven Phase 1 tasks and nothing else. Anything on the "Out of scope" list is refused. Placeholder ink shapes are acceptable until the art steps. If scope feels bigger than planned, cut polish (fewer cosmetic effects, simpler fog edge), not determinism, tests or tells. Set a hard time limit; passing it means the scope was wrong, so stop and reassess.

Get the owner's confirmation before building. Log progress step by step (what was built and how long), because the velocity log is the most honest production-rate data available.

## 3. Build

Follow the `CLAUDE.md` workflow for every step: failing test first for sim changes, `tools/check.ps1` green, launch the game without blocking, stage, `scope-reviewer`, commit. No hard-coded gameplay values: everything in `Tuning` or `data/arenas/*.tres`. No timing from `_process`, frame rate or animations. Run `/determinism-check` after each sim or net step.

**Sunk-cost checkpoint after the rollback step (task 6)**: if local rollback with simulated latency still desyncs or cannot re-simulate within a frame, stop and surface the blocker (an architecture assumption is wrong, see ADR 0002) before starting Steam work.

Playtest as early as the duel runs against the bot. Best signal for the port half: the owner plays the prototype and the Godot build back to back, noting each difference. For the network half: two PCs on different networks, logs kept.

## 4. Debrief (owner plays the full slice from a fresh launch, no dev shortcuts)

Ask one question at a time, and press vague answers for the specific moment:

1. Did a full first-to-5 Practice match against the bot complete without help?
2. Side by side with the prototype: which actions, tells or timings differ, and which differences do you accept?
3. Could you always tell what killed you? When exactly could you not?
4. Two-PC match: did it finish? Desyncs, rollback counts, max depth, latency (measured numbers only)?
5. As the developer: is this architecture sound for three arenas and the Playtest? What took longer than expected?
6. PROCEED, PIVOT or KILL, and the specific reason.

**PROCEED is unavailable if a gate item is NO**: the owner has signed off the side-by-side comparison (the owner's verdict, never yours), a two-PC first-to-5 match finished with zero desyncs, no critical bug blocks a match. Any NO means PIVOT or KILL, named in the report.

**NOT ASSESSED** is a verdict: the side-by-side or the two-PC match has not happened yet. It ranks above PROCEED and below PIVOT and KILL, and is never recorded as PROCEED.

## 5. Report

Write `docs/reports/vertical-slice-YYYY-MM-DD.md` only when the owner asks:

```
## Vertical Slice Report - <date>
Verdict: PROCEED | PIVOT | KILL | NOT ASSESSED  (reason)
Validation question and result
Gate: side-by-side sign-off (owner's words); two-PC match (desyncs, rollbacks, max depth, latency)
Port differences vs the prototype: accepted / to fix
Technical findings: determinism, rollback cost per frame, Steam P2P issues, engine issues
Velocity log: step by step, actual not estimated
Lessons learned: assumptions broken, surprises, what to change for Phase 2
Recommended next steps
```

## 6. After the verdict

- **PROCEED**: the gate is passed only with both halves met. Next: the owner approves the Phase 2 (Steam Playtest) gate draft; update PROJECT_CONTEXT's phase section only when the owner confirms.
- **PIVOT**: ask what worked and should be kept, and what specifically failed (port fidelity, determinism, rollback cost, Steam transport, readability). Record it. Revise design via `quick-design` and decisions via `architecture-decision`, then re-run.
- **KILL**: sound only if two or more apply: desyncs persist after the sim is integer-only and fully checksummed; rollback re-simulation cannot fit in a frame on target hardware; the owner cannot read deaths even in the prototype comparison; architecture issues would rebuild over half of what exists; this is the third attempt. Otherwise one targeted PIVOT may recover it. Record in the report.
- **NOT ASSESSED**: say why, finish the debrief, and do not treat the slice as passed.

Constraints: slice work respects ADR 0001 (sim/view split) and ADR 0002 (deterministic rollback sim). Network quality is measured: report numbers, never impressions.
