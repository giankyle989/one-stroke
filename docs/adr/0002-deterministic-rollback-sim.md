# 0002 Deterministic fixed-point simulation for rollback

Status: Accepted, 2026-12-09

## Context

Matches are peer-to-peer with no server (GDD 8.4). Both clients run the full simulation and
exchange only inputs; a desync ends the match. Floating-point results can differ between CPUs,
compilers and platforms (Windows now; Linux, Steam Deck and macOS later), and rollback needs the
whole state to be saved, restored and compared cheaply.

## Decision

- The simulation runs at 60 Hz fixed step and uses integers only. Positions are in sub-pixel
  units (`Tuning.SUBPX_PER_PX` = 256 per pixel); vectors are `Vector2i`. Aim is one of
  `Tuning.AIM_DIRECTIONS` (256) directions; trigonometry and square roots come from integer tables
  or integer routines inside `scripts/sim/`. (Claude's call on 256/256; revisit with the owner if
  movement or aim feels coarse in the side-by-side check.)
- Randomness, if any, is a seeded generator whose state is part of the game state. No wall-clock
  time, no engine physics.
- Every state field is covered by `save_state()`, `load_state()` and `checksum()`.
- Inputs are delayed `Tuning.INPUT_DELAY_FRAMES` (2); late remote inputs trigger rollback of up
  to `Tuning.MAX_ROLLBACK_FRAMES` (8). Peers compare checksums every
  `Tuning.CHECKSUM_INTERVAL_FRAMES` (60); a mismatch ends the match as a desync.
- `tools/check_determinism.ps1` fails the check on floats, float math, engine singletons, nodes,
  physics or unseeded randomness in `scripts/sim/`; `# det-ok: <reason>` marks a reviewed exception.

## Consequences

- Determinism is testable headless: the same recorded inputs give the same checksum; save, tick,
  load and re-tick equals a straight run.
- Each client holds the hidden opponent's position, so map hacks stay possible until the Phase 4
  servers (accepted trade-off, GDD 8.4-8.5).
- Re-simulating up to 8 frames must fit inside one 16.6 ms frame; keep the simulation lean.
- Open (GDD section 10): validate the 2-frame delay and 8-frame window at 60-150 ms latency.
