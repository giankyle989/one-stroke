---
name: quick-design
description: "Write a short spec for a small One Stroke change (a tuning adjustment, a minor rule tweak) that fits the current phase and does not need a PROJECT_CONTEXT rewrite."
argument-hint: "[brief description of the change]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Quick Design

The lightweight path for work under about a day or two. `docs/PROJECT_CONTEXT.md` stays the source of truth: a spec here proposes a change, and the owner decides. Specs go in `docs/specs/<kebab-title>-YYYY-MM-DD.md`, written only when asked. Follow `CLAUDE.md` for the build itself (failing test first for sim changes, `tools/check.ps1`, scope-reviewer, commit).

## 1. Gate first

Read PROJECT_CONTEXT: Current phase task list, Fixed decisions, Out of scope, and `docs/ROADMAP.md`. Refuse and say why if the change is on the out-of-scope list (Ranked Duel, Pairs or team play, dedicated servers, gameplay that differs between players, anything bought or unlocked that affects play, loot boxes, more than the four actions plus movement, hazards other than the Burning Scroll, hitstop or freeze frames, gore, story, non-Steam platforms) or belongs to a later phase. If it changes a pillar, a fixed decision (match format, Ink max and regen, netcode numbers, art direction), the action set, or needs a new autoload (needs an ADR), it is not quick: tell the owner to edit PROJECT_CONTEXT or write an ADR (`docs/adr/NNNN-kebab-title.md`) first.

## 2. Classify

- **Tuning**: numbers only (startup, recovery, windows, Ink costs, reveal and decoy durations, burn timing, speeds in sub-pixel units). Edit `scripts/tuning.gd` or `data/arenas/*.tres`.
- **Tweak**: small behaviour change, no new states (for example whether a Dash cancel into Barrier keeps the remaining i-frames).
- **Addition**: adds 1-2 states or interactions to an existing rule (a new interaction between decoy and Needle, a new sim event the view needs).
- **New small system**: standalone, under about two days, with no cross-layer ripple.

Bigger than that: stop and redirect to the owner / ADR / PROJECT_CONTEXT update.

## 3. Context scan

Read the PROJECT_CONTEXT and GDD sections for the rule, the numbers in `Tuning`, related arena data, `docs/ARCHITECTURE.md` layers, and existing specs in `docs/specs/` (name each, say whether it agrees; "no conflicts" alone is not enough). Decide the layer: a rule goes in `scripts/sim/` (RefCounted, integers only, one `tick(inputs)` per frame, state saved, loaded and checksummed, no magic numbers); presentation goes in the view; content goes in `.tres`. The net layer never gets rules.

## 4. Spec

**Tuning:**
```
# Quick Spec: <title>   Type: Tuning   Date
| Parameter | Old | New | Rationale |   (frames and ms at 60 f/s, or sub-pixel units)
Source section in PROJECT_CONTEXT; within documented range? (if outside, say whether PROJECT_CONTEXT needs updating)
Effect on other numbers and the counter matrix (reaction time 12-15f, punish windows, Ink economy, input delay and rollback window) - show the arithmetic
Acceptance: Tuning reads the new value; a sim test asserts the rule with exact numbers; owner plays X and judges feel
```

**Tweak / Addition:**
```
# Quick Spec: <title>   Type   Layer (sim/view/data)   Date
Change summary (1-2 sentences) and the player-facing reason (which pillar it serves)
Current rule: quote PROJECT_CONTEXT; New rule: precise enough to implement without questions, frame by frame
Counters: every action still has a counter, and the change applies identically to both players
Time: all timing via the sim frame counter, never `_process` deltas or animation length
Determinism: new state named, and added to save_state/load_state/checksum
Affected: sim class, events emitted, view reaction (cancellable or waits for confirmed frame), data, tests
Acceptance (testable, exact numbers): ...  Regression: ...  Determinism test: ...
PROJECT_CONTEXT update needed? Which section and the new text
```

**New small system:** overview, sim rules, tuning knobs (name, default, range, why; all in `Tuning`, in frames and integer units), state to save and checksum, acceptance criteria including one for the owner's feel check, ADR needed?

## 5. Finish

Show the draft, revise on request. If PROJECT_CONTEXT must change, show old vs new text and apply only on the owner's yes. Hand off: next step is the build workflow in `CLAUDE.md` (a design-heavy step gets the `game-designer` or `systems-designer` review first); feel is the owner's verdict.
