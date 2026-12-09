---
name: playtest-report
description: "Create a blank One Stroke playtest template, or turn raw playtest notes and match logs into a structured report routed to design, balance, netcode, bug and polish buckets."
argument-hint: "[new | analyze <path-to-notes>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Playtest Report

Modes: `new` (blank template, ends there, nothing saved) and `analyze <path>` (fill the template from raw notes and any match or network logs). No argument: ask which.

The owner plays and judges feel. Record what testers said and did; do not rule on whether something feels good. Network quality is measured: take rollback, desync and latency figures from logs, never from impressions.

## Template

```markdown
# Playtest Report
## Session
Date / Build (commit) on each PC / Duration / Testers / Input (KB+M, controller) / Mode (Practice vs bot, local rollback with simulated latency/loss, Steam P2P two-PC) / Arena / Type (first time, returning, targeted)
## Test Focus
## First Round
- Understood the four actions, Ink, and that one hit kills? Understood that acting reveals you?
- Could they name what killed them each time (pillar 2)?
- Emotional response; notes
## Match Data (from logs where possible)
| Match | Score | Rounds | Trades | Round lengths (s) | Burning Scroll reached | Deaths by cause (Strike, Heavy, Needle, reflected Needle, fire) |
## Network (measured)
| Match | Ping / loss | Input delay | Rollbacks | Max rollback depth | Avg depth | Desyncs (frame) | Disconnects |
## Owner Feel Notes
(the owner's own words on feel: tells, timing, Reflect window, Dash, Barrier, rollback visual pops)
## Duel Flow
### What worked
### Pain points (severity H/M/L)
### Confusion points (a tell not read, decoy vs player, why a Barrier broke, why a Reflect missed, sight and fog)
### Moments of delight (a clean read, a decoy bait, a Reflect kill, a burn-zone finish)
## Bugs
| # | Description | Severity | Reproducible | Input log / seed |
## Decision Data
- Action use per round: Strikes, Heavies, Needles, Barrier time, Reflects, Dashes, decoys struck
- Ink: rounds spent at 0 Ink, Ink wasted at max
- Stalling: rounds that reached the burn, time hidden vs engaging
- Any action never used or used every round (a counter missing?)
## Overall
Would play again / Difficulty (to learn, to master) / Pacing / Match length
## Top 3 Priorities
```

## Analyze

Read the notes and any logs. Cross-check against `docs/PROJECT_CONTEXT.md` (pillars: skill is the only advantage; every death is readable; acting reveals you; fast to learn, deep to master; and the duel table) and flag observations that conflict with them. A defect (crash, desync, wrong hit result, wrong Ink) goes in Bugs, not Pain points. Pain points are about how it plays. Leave a field empty, marked `not recorded`, rather than estimating a count.

Route findings into five buckets and name the next action:
- **Design change**: fun issues, confusion, a pillar not holding. Check the change against PROJECT_CONTEXT's current phase and out-of-scope list before proposing it; refuse items on that list and say so.
- **Balance**: numbers feel off, or one action dominates. Run `/balance-check <domain>`; changes go in `scripts/tuning.gd` or `data/arenas/*.tres`.
- **Netcode**: high rollback counts or depth, visible corrections, any desync. Desyncs are S1 bugs; route to `/bug-report` with the input log and frame of mismatch, and to the `network-programmer` agent.
- **Bugs**: use `/bug-report`, attaching the recorded input log and seed when available.
- **Polish**: friction for later; keep out of the current phase's task list.

Save only if asked, to `docs/reports/playtest-YYYY-MM-DD-<tester>.md`. Note anything the owner should verify personally.
