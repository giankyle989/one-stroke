---
name: perf-profile
description: "Find One Stroke performance risks (rollback re-simulation cost, save/load/checksum cost, hot _physics_process code, per-frame allocation, draw cost, load time) and rank fixes; static analysis that names what needs runtime profiling."
argument-hint: "[system-name | full]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Performance Profile

Static analysis finds candidates; only runtime profiling confirms them. Never optimize without measuring, and never report headroom you did not measure.

## Inputs and budgets

- Scope from the argument: one system or `full`.
- Fixed by PROJECT_CONTEXT and ADR 0002: a 60 Hz fixed-step sim (16.67 ms per frame), 2 frames of input delay, up to `Tuning.MAX_ROLLBACK_FRAMES` (8) of rollback, checksum every `Tuning.CHECKSUM_INTERVAL_FRAMES`. That makes the structural worst case per rendered frame: one `load_state()`, up to 9 `tick()` calls (8 re-simulated plus the current one), a `save_state()` per re-simulated frame, plus net, view and draw, all inside 16.67 ms on the minimum-spec PC. Report this as the rollback re-sim budget.
- Any finer split (how many ms the sim may take per tick, the minimum-spec machine, memory, load time) comes from the owner or `docs/PROJECT_CONTEXT.md`; none is stated beyond Windows, Compatibility renderer, 1280x720. A metric with no committed budget is `NOT ASSESSED - no budget set`, not a pass. Ask the owner if one is needed. If there is no profiler data, say the estimates are static.
- If there is no code in scope (zero files read), the result is `NOT ASSESSED - NO DATA`.

## What to look for (GDScript, Godot 4.7 Compatibility)

- **Sim (`scripts/sim/`)**: cost of one `tick()` times 9; line-of-sight and fog queries (integer raycasts against every obstacle per player per tick: O(obstacles), can they be culled by grid?); Needle and decoy updates; burn-edge tests. No allocation of new objects, Arrays or Dictionaries in steady-state `tick()`; integer trig from tables, not recomputed.
- **Save/load/checksum**: `save_state()` runs every frame and `load_state()` on every rollback; deep-copying Dictionaries or Arrays, `var_to_bytes`, or hashing the whole state each frame can dominate the budget. Prefer flat typed arrays or a ring buffer of preallocated snapshots; checksum only on the interval frame.
- **Net (`scripts/net/`)**: packet handling per frame, input history buffers that grow, GodotSteam polling cost, allocation per packet. Rollback count and depth under 60-150 ms latency are measured, not guessed (GDD 10).
- **View CPU**: every `_process`/`_physics_process`; the view reacting to every re-simulated frame instead of only the final state; spawning effects for predicted frames then cancelling them; repeated `get_node`/`find_child` instead of cached `@onready`/`@export` references; string formatting every frame instead of on change; untyped code that is slow (static typing helps the VM).
- **Memory and allocation**: events created per tick (multiplied by re-sims), arrays rebuilt each frame, signals never disconnected, nodes created for each ink splash, footprint or bamboo debris and never freed (consider pooling), textures larger than needed.
- **Rendering (Compatibility)**: ink-wash fog and line-of-sight masks drawn full-screen each frame, `CanvasItem` shaders on large areas (paper grain, wet brush), overdraw from splashes and the Burning Scroll fire, particle counts (`CPUParticles2D` is often safer on Compatibility), custom `_draw` redrawn every frame without need, Y-sorting cost in the 3/4 view. Check the Godot 4.7 docs for renderer limits; the model's knowledge may predate 4.7.
- **I/O**: `load()` vs `preload` of scenes during a round (a hitch mid-round is a gameplay problem), resource loading when entering a match; load at lobby or round transitions.
- **Hitches vs average**: a single long frame delays local input sending and forces deeper rollbacks on the peer. Gameplay timing must still come from the sim frame counter, never from `_process` deltas; never "fix" a hitch by skipping or pausing sim frames, and never let a frame-time spike change sim results (determinism).

## Report (save to `docs/reports/perf-<scope>-YYYY-MM-DD.md` only if asked)

```
## Performance Profile: <scope>
### Budgets
| Metric | Budget | Estimate | Status OK / WARNING / OVER / NOT ASSESSED |
(rows: rollback re-sim worst case per frame, tick cost, save/load cost, checksum cost, draw, memory, load time)
### Hotspots
| # | Location file:line | Issue | Est. impact | Fix effort S/M/L |
### Recommendations (ranked)
1. Title - location, expected gain, risk, approach
### Quick wins (< 1 hour)
### Needs runtime profiling (Godot profiler / monitors / Visual Profiler, a headless benchmark of N ticks plus 8-frame rollbacks)
```

Close with the top 3 hotspots and the next action. For M or L fixes, ask the owner: do it now, defer, or cut scope (`/scope-check`). Keep NOT ASSESSED rows in any saved file. For a design-level change (C# for a hot path, a different snapshot format, a smaller rollback window), write an ADR (`docs/adr/`) rather than burying it in a patch.
