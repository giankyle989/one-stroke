# 0005 Fixed-point number format and integer trig

Status: Accepted, 2026-12-09

## Context

ADR 0002 makes the simulation integer-only, with trigonometry from integer tables. Two machines
must build the same table, and Godot's float `sin()` comes from the platform's math library,
which is not guaranteed to round identically on Windows, Linux and macOS. Mirror-symmetric arenas
also need results that flip sign exactly when an input flips sign.

## Decision

- `scripts/sim/fixed_math.gd` (`FixedMath`) holds the integer math. Unit vectors and trig values
  are Q16: `FixedMath.ONE` = 65536 is 1.0. Positions stay in sub-pixels (`Tuning.SUBPX_PER_PX`).
- The sine table covers one quadrant of `Tuning.AIM_DIRECTIONS` and is built on first use from an
  integer Taylor series in Q30, rounded to Q16. Every entry is within 1 unit of the true sine.
  Other quadrants and cosine come from exact symmetry.
- Square roots use integer Newton iteration (`isqrt` floor, `isqrt_ceil` ceiling), valid for
  every non-negative int. `scale_to` gains 10 extra bits of precision and divides by the rounded-up
  length, so its result is never longer than the target (a speed cap built on it holds); very
  short inputs may come out slightly short. It accepts components below 2^20 (arena-scale
  sub-pixel vectors) and targets below 2^32.
- Divisions truncate toward zero (GDScript integer division), so negating an input negates the
  output exactly. Do not replace them with `>>` on signed values, which rounds toward negative
  infinity and breaks mirror symmetry.
- Helpers are named so the determinism check does not mistake them for float methods
  (`vec_length`, not `length`).

## Consequences

- Tests pin exact table values and symmetry; a change to the table shows up as a test failure.
- Direction from a vector (integer atan2) is not built yet; it comes with the step that needs it
  (the bot's aim).
- Changing `AIM_DIRECTIONS` must keep it divisible by 4.
