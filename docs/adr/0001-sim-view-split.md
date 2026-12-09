# 0001 Simulation/view split

Status: Accepted, 2026-12-09

## Context

One Stroke is a one-hit-kill duel decided by frame data (8f Strike startup, 6f Reflect window,
8f Dash invulnerability) and played over deterministic rollback. If gameplay lives in scene
scripts tied to `_process`, Godot physics or animations, it can neither be unit-tested with exact
numbers nor re-simulated identically on two machines.

## Decision

Gameplay lives in `scripts/sim/` as `RefCounted` classes with no `Node`, scene tree, `Input`,
`Time`, `OS` or `Engine`. It advances only through `tick(inputs)`, one fixed frame at a time.
Tuning numbers come from `Tuning` (the one allowed read of an autoload). `scripts/net/` holds the
rollback driver and transport and may use Nodes. Views in `scenes/` turn input actions into input
frames and draw simulation state and events. The folder layout in `docs/PROJECT_CONTEXT.md`
includes `scripts/sim/`, `scripts/net/`, `scripts/data/`, `tests/`, `tools/` and `addons/gut/`.

## Consequences

- Action timing, hits, trades, Ink and the Burning Scroll are tested headless with exact numbers.
- Views must not hold gameplay rules; the scope reviewer, the magic-number check and the
  determinism check enforce the boundary.
- The simulation needs an event API so the view does not re-derive outcomes (Phase 1 task 2).
