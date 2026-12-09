# Architecture

`docs/PROJECT_CONTEXT.md` is the source of truth for design and scope. This file describes how the
code is layered so the simulation stays deterministic, testable and rollback-safe. Decisions
behind it: `docs/adr/`.

## Layers

| Layer | Where | Rules |
|---|---|---|
| Data | `data/**/*.tres` + Resource scripts in `scripts/data/` | Content only (arenas: obstacles, spawns, sizes in integer units). No logic beyond small helpers. |
| Simulation | `scripts/sim/` | `RefCounted` classes, no `Node`, scene tree, `Input`, `Time`, `OS` or `Engine`. Integers only: no `float`, no `Vector2` (use `Vector2i`), no float math (`sin`, `sqrt`, `atan2`...); trig comes from integer tables. Advances one fixed frame per `tick(inputs)`. Randomness, if any, is a seeded generator whose state is part of the game state. All state can be saved and restored (`save_state()` / `load_state()`) and hashed (`checksum()`). Global rule numbers come from `Tuning` constants. Fully unit-tested with exact numbers. |
| Net | `scripts/net/` | Rollback driver, input exchange and Steam transport. May use Nodes and GodotSteam. Feeds frames of inputs to the simulation; never decides gameplay outcomes. |
| View | `scenes/` + view scripts (`scripts/*.gd`, `scripts/ui/`) | Reads input actions into an input frame, draws the simulation state, plays effects from simulation events. Holds no gameplay rules. Layout and drawing numbers may live here. |
| Autoloads | `scripts/tuning.gd` | `Tuning`: constants only. A new autoload needs an ADR. |

## The Tuning exception

Simulation scripts may read `Tuning` constants even though `Tuning` is an autoload Node. Nothing
else in the simulation may touch a Node. Two checks guard the layer:

- `tools/check_magic_numbers.ps1`: literals in `scripts/sim/` are only `0`, `1`, `-1` unless the line ends with `# not-tuning: <reason>`.
- `tools/check_determinism.ps1`: no floats, float math, wall-clock time, engine singletons, input or nodes in `scripts/sim/` unless the line ends with `# det-ok: <reason>`.

## Inputs

One input frame per player per tick: movement direction, creep flag, aim (one of
`Tuning.AIM_DIRECTIONS` integer directions), and button bits (strike held, needle, barrier held,
dash). The local view, the bot and the network all produce the same input-frame type, so the
simulation cannot tell them apart.

## Events

The simulation reports what happened as events (for example `{type: REFLECT, frame, player}`)
collected per tick. Because a rolled-back frame can be re-simulated, the view treats events as
"confirmed" only once the frame is no longer subject to rollback, except cosmetic effects it can
cancel. The view never re-derives outcomes. The exact API is decided in the Phase 1 task 2 plan.

## One frame

The view's `_physics_process` (60 Hz) reads input actions into an input frame and hands it to the
net driver. The driver schedules it `Tuning.INPUT_DELAY_FRAMES` ahead, sends it to the peer, and
ticks the simulation once with the best inputs it has (predicting a missing remote input by
repeating the last one). When a remote input arrives that differs from the prediction, the driver
loads the saved state of that frame and re-simulates up to the present (at most
`Tuning.MAX_ROLLBACK_FRAMES`). Every `Tuning.CHECKSUM_INTERVAL_FRAMES` the peers compare
`checksum()`; a mismatch ends the match as a desync. The view then draws the current state.

## Folder map

See "Folder layout" in `docs/PROJECT_CONTEXT.md`.
