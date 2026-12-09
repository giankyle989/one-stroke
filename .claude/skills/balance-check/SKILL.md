---
name: balance-check
description: "Check One Stroke frame data, Ink economy, the counter matrix and arena/round numbers for outliers, dominant options and uncounterable actions against docs/PROJECT_CONTEXT.md."
argument-hint: "[frames|ink|counters|round|arena|path-to-data-file]"
user-invocable: true
allowed-tools: Read, Glob, Grep
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Balance Check

Read-only analysis. Feel is the owner's verdict: report numbers and risks, never claim a duel feels right. Write a report to `docs/reports/balance-check-<domain>-YYYY-MM-DD.md` only if asked.

## 1. Inputs (record FOUND or ABSENT for each)

- `scripts/tuning.gd` (every number, in frames and integer sub-pixel units), `data/arenas/*.tres`, the sim code in `scripts/sim/` where a rule is coded rather than tuned.
- Targets: `docs/PROJECT_CONTEXT.md` (duel table, Ink, signature mechanics, match and round lengths, arena rules) and `docs/GAME_DESIGN_DOCUMENT.md` 3.3-3.5, 4, 5.1 and 10 (open balance questions).
- A section whose input is ABSENT, or whose value has no stated target, is `NOT ASSESSED - NO DATA`. Do not estimate it. Zero data means a verdict of NOT ASSESSED, which is a valid answer. Content not built yet (later arenas) is not an outlier.

## 2. Domain (from the argument; ask if none)

- **frames**: per action startup, active, recovery and windows at 60 f/s: Strike 8f startup, 20f recovery; Heavy 30f charge, slash drawn over 4f, 30f recovery; Needle 12f cast, ~300 ms (~18f) to mid range; Barrier active 2f after input; Reflect 6f window; Dash 12f, invulnerable 0-7, cancellable from frame 3, 0f recovery. Check timing against the reaction rationale (GDD 3.5: ~200-250 ms is 12-15f): Strike startup must stay under reaction time, Needle at range and the Heavy charge must stay above it so they can be answered on sight. Check each punish: is every recovery longer than the fastest answer that should punish it at the intended range? Check input delay (2f) and the rollback window (8f) against the tightest windows: a 6f Reflect window with 2f delay and late remote inputs is a known risk; say what the numbers imply, the owner measures it.
- **ink**: max 3, +1 per 2.5 s (150f), +1 on a successful Reflect, costs (Needle 1, Dash 1, Barrier 1 per second held, Strike and Heavy 0). Check that a player can never be locked out of every defence for long (an empty player can only Strike and move: how many frames until the next Barrier or Dash?), that Barrier cannot be held indefinitely (GDD 10: Heavy Stroke plus Ink drain must be enough; show the arithmetic of hold time from 3 Ink against regen), and that Reflect refunds cannot form an Ink loop with no sink (Needle trades that net positive Ink for the defender forever).
- **counters**: build the matrix of every action (Strike, Heavy, Needle, Barrier, Reflect, Dash, decoy, creep/run) against every answer. Rule: every action has a counter and none can be repeated without risk (GDD 3.3). A row with no counter, or a counter that the frame data makes impossible at the intended range, is CRITICAL. Check the specific pairs: Barrier vs Heavy (the Heavy must break it in time), Strike during a Heavy charge, Dash i-frames vs the Heavy's 4f draw and the Needle's travel, a Strike or Needle aimed at the dash end point, Reflect vs Strike (Strikes are never reflected).
- **round**: round length target 20-45 s and match 3-6 min at first to 5; Burning Scroll start at 20 s (1200f) and ~30% area at 40 s (2400f); splash reveal 0.6 s (36f), footprints 1 s, decoy 0.8 s (48f); spawn distance ~6 s of walking. Check the burn rate leaves no safe stall spot, that a trade replays the round without a point, and that reveal and footprint timings keep pillar 3 (acting reveals you) true for every action except walking and creeping.
- **arena**: mirror symmetry, no spawn sight line at round start, about one third out of sight from any open position, obstacles block movement, sight and Needles but not Strikes over low edges. Report what the arena data lets you check; sight coverage needs the sim or a tool, otherwise `NOT ASSESSED`.
- **file path**: load it and infer the domain.

## 3. Method

Compare each named value with its target: a value outside it is a row in Outliers. A value with no target is listed under "Values That Need Attention" as `no stated range - not judged`. Show arithmetic in frames (for example Barrier hold time from 3 Ink with regen every 150f) so the owner can check it. Numbers live in `Tuning` (or arena `.tres`); recommend changing them there, never hard-coding them in `scripts/sim/` (only `0`, `1`, `-1` allowed). Both players share the same numbers: any proposal that makes them differ is out of scope (pillar 1).

## 4. Output

```
## Balance Check: <domain>
### Data Sources (FOUND / ABSENT)
### Health: NOT ASSESSED / HEALTHY / CONCERNS / CRITICAL ISSUES
### Outliers
| Value | Target | Actual | Issue |
### Counter Matrix (action x answer: counters / is countered / no interaction)
### Dominant or Uncounterable Options
### Frame and Ink Timeline (table by frame for the scenario checked)
### Recommendations
| Priority | Issue | Suggested change in Tuning or .tres | Impact |
### Needs Owner Playtest
```

Health by worst finding, first match wins: CRITICAL (an action with no counter, one option dominates, a defence is impossible by the frame data, or an Ink loop has no sink), CONCERNS (outliers a tuning pass fixes), NOT ASSESSED (no data or no stated range; name which), HEALTHY (every value judged, none outside target).

Any change to a number that PROJECT_CONTEXT states needs a doc update in the same change; a change to sim rules needs a failing test first. The owner confirms by playing.
