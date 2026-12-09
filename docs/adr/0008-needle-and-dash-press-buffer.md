# 0008 Needle and Dash presses are buffered for 6 frames

Status: Accepted, 2026-12-09 (owner decision)

## Context

The prototype remembers a Needle or Dash key press for 6 frames (`peek()`, consumed when the action
starts), so a tap made just before the player becomes free still acts. The Strike reads only its
held level and has no buffer. The Godot port must match the prototype for the Phase 1 side-by-side
check. Inputs travel as held levels only (ADR 0006), so a buffer cannot live in the input frame.

## Decision

The simulation keeps a per-player buffer counter for the Needle (and, from P1.14, the Dash). A
press edge sets it to `Tuning.INPUT_BUFFER_FRAMES` (6); every tick it is above zero the press
counts as made; starting the action clears it; it counts down at the end of each tick, so a press
on tick T can act on ticks T..T+5. The counter is saved, loaded and hashed like any state. The
Strike stays unbuffered.

## Consequences

- A Needle tapped during recovery fires the first free tick, if within 6 frames; a press without
  enough Ink keeps waiting for the same window.
- The buffer is simulation state, so rollback re-simulates it exactly.
- Changing the window is a `Tuning` edit; removing the buffer needs a new ADR.
