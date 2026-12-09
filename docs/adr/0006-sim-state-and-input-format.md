# 0006 Simulation state, input frame and checksum format

Status: Accepted, 2026-12-09

## Context

The rollback driver (Phase 1 task 7) saves the simulation every frame, restores it when a remote
input arrives late, and compares checksums with the peer every second (ADR 0002). Inputs cross
the network from an untrusted peer. These formats are expensive to change once the net layer and
the handshake depend on them.

## Decision

- **State.** `DuelSim.save_into(buf)` / `save_state()` write the whole state to one flat
  `PackedInt64Array`: `[STATE_FORMAT_VERSION, arena content hash, frame, player 0 fields..., player 1 fields...]`
  (version 2, P1.8: the arena hash makes peers on different arena data fail the checksum; the
  arena itself is constant during a match and lives in `ArenaGeometry`, outside the saved state).
  Each `PlayerState` writes and reads its own fields in one fixed order. `load_state` rejects data
  of the wrong length or version and changes nothing. `save_into` reuses the caller's buffer so the
  rollback ring does not allocate. `STATE_FORMAT_VERSION` is bumped whenever the layout changes and
  is exchanged in the net handshake so mismatched builds refuse to play.
- **Checksum.** `checksum()` is `StateHash.of(save_state())`: a hash of exactly the saved data, so a
  field cannot be saved without being compared. `StateHash` is 32-bit FNV-1a over each int64 as two
  unsigned 32-bit words, low word first, masked after every multiply (no overflow).
- **Input frame.** `InputFrame` holds `move_dir` (0..`AIM_DIRECTIONS`-1 or `NO_MOVE` = -1), `aim`
  (0..`AIM_DIRECTIONS`-1) and button bits STRIKE, NEEDLE, BARRIER, DASH, CREEP. Packed into one
  32-bit word: aim bits 0-7, `move_dir + 1` in bits 8-16 (0 = no move), buttons bits 17-21, bits
  22-31 reserved. An all-zero word is the idle frame, so a zero-filled or unsent slot never means
  "walk". (The design review proposed `NO_MOVE` = all ones; changed so zero is idle.)
  `from_packed` accepts any int and always yields a valid frame; rejecting malformed packets is the
  net layer's job.
- **Buttons are held levels, never edges.** Prediction repeats the last input; a repeated edge bit
  would fire phantom Needles or Dashes. The simulation derives presses and releases from the held
  buttons it stored on the previous frame.
- **Slots.** `tick(inputs)` takes inputs by player slot (0, 1), never local/remote, and keeps no
  reference to the inputs or to arrays passed to `load_state`.
- **Wire form.** `tick` simulates each input as `from_packed(to_packed(input))`, so a local frame
  with out-of-range fields is read exactly as the peer reads its packet; otherwise the peers desync.
- **For the packet format (P1.38):** since zero is idle and `from_packed` corrects silently, the net
  layer marks which inputs are present by frame number and count, never by a nonzero word, and
  rejects a received word unless `from_packed(p).to_packed() == p`.

## Consequences

- Twin-run and rollback-equivalence tests are possible from the start and gate every later step.
- Every new state field must be added to `PlayerState.write_to`/`read_from` (or the header) and
  `FIELD_COUNT`, with a `STATE_FORMAT_VERSION` bump; the "every element changes the checksum" test
  covers it automatically.
- The view must latch Needle and Dash taps that fall between physics ticks (P1.20), since a press
  shorter than a tick would otherwise never be held on any frame.
- `AIM_DIRECTIONS` cannot exceed 256 without a format change.
