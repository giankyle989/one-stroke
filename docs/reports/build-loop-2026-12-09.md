# Build loop - 2026-12-09

Run: `/build-loop --push`. Start: tree clean, `check.ps1 -Fast` green, `50c4e0b` pushed.
P1.3 is the owner's read-through; nothing depends on it, so the loop leaves it unticked for the owner.

## P1.5 - Input frame, game state, checksum, tick

**Goal.** The simulation skeleton every later step builds on: a validated input frame, a game state
that ticks one frame per call, and save/load/checksum that make rollback and desync detection possible.

**Acceptance criteria.**
1. `InputFrame` holds `move_dir` (`NO_MOVE` or 0..`AIM_DIRECTIONS`-1), `aim` (0..`AIM_DIRECTIONS`-1) and
   button bits STRIKE, NEEDLE, BARRIER, DASH, CREEP; `to_packed()`/`from_packed()` round-trip every
   field at its extremes.
2. `from_packed()` of any int (peer data is untrusted) yields a valid frame: out-of-range move becomes
   `NO_MOVE`, unknown bits are dropped; it never errors.
3. A new `DuelSim` is at frame 0 with 2 players, no buttons held.
4. `tick(inputs)` advances the frame by exactly 1 and stores each player's held buttons (needed for
   tap/release edges in later steps). A wrong number of inputs is rejected without advancing.
5. `load_state(save_state())` reproduces the state exactly; wrong-length data is rejected (returns
   false, state unchanged).
6. Twin run: two sims fed the same scripted inputs have equal checksums on every frame.
7. Rollback equivalence: save at frame 50, tick 20 frames with mispredicted inputs, load, re-tick with
   the true inputs -> identical state to a straight run.
8. `checksum()` changes when any state field changes; a known state has a pinned checksum, so a
   format change shows up as a test failure.

**Files (all sim).** `scripts/sim/input_frame.gd`, `scripts/sim/player_state.gd`,
`scripts/sim/duel_sim.gd`, `scripts/sim/state_hash.gd`; tests `test_input_frame.gd`,
`test_duel_sim.gd`, `test_state_hash.gd`; helper `tests/helpers/input_script.gd` if it pays off.

**Design.** State serialises to a flat `PackedInt64Array` (cheap copy for the rollback ring, cheap
compare). Checksum: 32-bit FNV-1a over the 32-bit halves of each element, masked after every
multiply so no int ever overflows. Positions are not added yet: movement (P1.8) adds them with the
arena. Events API is deferred to the first step that emits one (P1.10), per ARCHITECTURE.

**Open questions.** None that block: no design rule is decided here.

**ADR?** Yes, short: state layout and checksum format (0006).

**Design review (`network-programmer`), all adopted:**
1. MUST: `checksum()` = `StateHash.of(save_state())`, so nothing can be saved but not hashed. AC8 becomes "changing any single element of the save array changes the checksum"; AC5 also checks save(load(x)) == x.
2. MUST: input bit layout pinned in ADR 0006: aim bits 0-7, move bits 8-16 with `NO_MOVE` = 511, buttons bits 17-21, bits 22-31 reserved; `from_packed` masks to 32 bits first and maps any aim or move outside the range to valid values; a test pins one packed int.
3. MUST: buttons are held levels only, never edges (prediction repeats the last input; a repeated edge would fire phantom Needles/Dashes). `tick` inputs are indexed by player slot, never local/remote.
4. SHOULD: state header: element 0 = `STATE_FORMAT_VERSION` (also for the net handshake), element 1 = frame; `load_state` rejects a wrong version.
5. SHOULD: hash each element as two masked unsigned 32-bit words; pin the empty hash; add `save_into(buf)` that reuses the buffer for the rollback ring.
6. SHOULD: the sim keeps no reference to caller data (inputs, loaded arrays); `load_state` writes into existing objects; null inputs are rejected like a wrong count.

Noted for P1.20: the view must latch Needle/Dash taps that fall between physics ticks.

Pinned values computed independently (PowerShell bigint FNV-1a): empty 2166136261, [1] 3950255460,
[-1] 913903779, [1,2] 1198435030, [2,1] 3320576206, new sim [1,0,0,0] 1048580676; packed
(aim 3, move 64 stored as 65, STRIKE|CREEP) 2244867 (corrected after the move encoding changed to direction + 1).

**Built.** `InputFrame`, `PlayerState`, `DuelSim`, `StateHash` in `scripts/sim/`; ADR 0006. One
deviation from the design review: `NO_MOVE` = -1 and packs as 0 (move stored as direction + 1), so an
all-zero word is the idle frame and a zero-filled slot can never mean "walk". `Button` was renamed
`ButtonBit` (it shadowed Godot's `Button` class).

**Review.** Scope: PASS (twice). `network-programmer` and `qa-tester` independently found the same
bug: `tick` stored a hand-built local frame's raw button bits while the peer simulates the masked
packed word, which is a desync. Reproduced (checksum 1276876291 instead of 3417523602), fixed by
having `tick` simulate `from_packed(to_packed(input))`, regression test added. Also added:
rollback at depths 1, 8 and 20 with a check that the misprediction really changed state; the
move-field edge (stored 256 = direction 255, 257 = no move); over-long and zero-filled (version 0)
loads rejected; aim expectation derived from `AIM_DIRECTIONS`. Packet-format rules for P1.38 noted
in ADR 0006. Rejected: none.

**Try it.** Nothing visible changes; no launch needed.

## P1.5 committed: 2d133be (pushed)

## P1.6 - Bamboo Grove map design (stopped for owner approval)

Draft by `level-designer`: `docs/design/bamboo-grove-blockout.md`. It ports the prototype
layout: 680 x 1200 px, 4 bamboo clumps and 5 rocks (axis-aligned rectangles), point-symmetric
through (340, 600); spawns (340, 80) and (340, 1120), about 1073 px apart = 5.96 s at the
prototype's 3 px/f run; rock R1 blocks every spawn-to-spawn sightline; Burning Scroll as an inset
rectangle shrinking to 30.0% at 40 s with three rocks left as cover. Tuning proposals (radius,
run, creep, Dash, Needle, Strike range) cited to prototype lines. Coverage figures are estimates.

**Open questions (owner):**
1. Cover: the prototype hides about 60-80% of the arena, not the one third PROJECT_CONTEXT
   targets. Port as-is for the side-by-side check and measure later, or thin rocks now? Is "one
   third" over the whole arena or the visible screen?
2. Are all obstacles "low" (Strikes pass over), as in the prototype? Do tall edges exist?
3. Keep the rock-heavy mix (5 rocks, 4 bamboo) for an arena named Bamboo Grove?
4. Camera: the GDD says "portrait 3/4 view" and the prototype view is portrait (about 480 x 1020 px
   visible), but PROJECT_CONTEXT sets a 1280 x 720 landscape viewport, which shows about 30% less
   ahead. Which is intended? And should player 1's camera rotate 180 degrees so both see the same arena?
5. After 40 s the safe area holds at 30% with no limit, so rounds can pass 45 s. Keep shrinking?
6. Line of sight: exact integer segment-vs-rectangle test (edges do not block); matters for the
   10 px sight slits at x 240-250 and 430-440. (Technical; P1.16 unless the owner objects.)

**P1.6 approved** by the owner: port as-is. Decisions in the blockout doc, section 8. Camera
orientation stays open until P1.21.

---
# Run 2: `/build-loop until P1.15` (no push)

## P1.7 - Arena Resource and Bamboo Grove `.tres`

**Goal.** An `ArenaData` Resource holding one arena's content in integer px, and
`data/arenas/bamboo_grove.tres` matching the approved blockout exactly.

**Acceptance.**
- Size 680 x 1200 px; 9 obstacles exactly as the blockout table (B1-B4 bamboo, R1-R5 rock), as
  `Rect2i` (position, size) in px.
- Spawns by slot: slot 0 (340, 1120) facing north = aim 192, slot 1 (340, 80) facing south = aim 64
  (aim 0 = +x, 64 = +y; `FixedMath.dir_vector`).
- Final burn inset (154, 271) px.
- `validate()` returns no errors for Bamboo Grove and reports: an obstacle outside the arena, a
  layout or spawn pair that is not point-symmetric through the centre, a spawn inside an obstacle,
  wrong spawn count, an inset that leaves no safe area.

**Files.** `scripts/data/arena_data.gd` (data), `data/arenas/bamboo_grove.tres` (data, generated by
Godot from a headless script, not hand-written), `tests/unit/test_arena_data.gd`.

**Open questions.** None. Player radius and gap rules wait for P1.8 (radius enters `Tuning` there).
**ADR.** No. **Design review.** Skipped: mechanical port of the blockout `level-designer` just wrote
and the owner approved.

## P1.8 - Movement: run, creep, bounds, obstacle collision (plan)

**Goal.** Players spawn from the arena and move by their input frames at run or creep speed,
clamped to the arena and pushed out of obstacles, all in integer sub-pixels.

**Acceptance.**
- `Tuning`: `PLAYER_RADIUS_PX` 14, `RUN_SPEED_SUBPX` 768, `CREEP_SPEED_SUBPX` 333 (approved blockout
  section 6, from the prototype).
- `PlayerState` gains `pos_x`, `pos_y` (sub-px) and `facing` (aim units); saved, loaded, hashed;
  `STATE_FORMAT_VERSION` 2.
- `DuelSim.new(arena)` spawns slot 0 at (340, 1120) px x 256 facing 192, slot 1 at (340, 80) px
  facing 64 for Bamboo Grove. The arena is constant content, converted to sub-px once; not saved.
- Each tick: `facing = aim`. If `move_dir != NO_MOVE`: step = `dir_vector(move_dir) * speed / ONE`
  (truncates toward zero), speed = creep while CREEP is held, else run. Then collision: for each
  obstacle, push the centre out to distance R from the rect (face contact: exact axis push to
  edge +/- R; corner: `scale_to` along the corner vector; centre inside: nearest face). Then clamp
  to [R, W - R] x [R, H - R].
- Running east from rest moves exactly 768 sub-px per frame; creeping 333.
- Point symmetry: slot 1 given the point-mirrored inputs (move and aim + 128) of slot 0 stays at
  the mirrored position every frame for a long mixed input run.
- Determinism: twin runs, save/tick/load/re-tick, checksum changes when any new field changes.

**Files.** `scripts/tuning.gd`, `scripts/sim/player_state.gd`, `scripts/sim/duel_sim.gd`, new
`scripts/sim/arena_geometry.gd` (sim-side copy of the arena in sub-px), tests.
**Open questions.** None for movement. **ADR.** No (ADR 0006 covers the state layout).

## P1.7 outcome

**Built.** `ArenaData` (`scripts/data/arena_data.gd`) with `validate()` and point-twin helpers;
`data/arenas/bamboo_grove.tres` written by Godot's `ResourceSaver` from a throwaway headless script.
**Review.** Scope: PASS. `qa-tester`: spawn facings outside 0..255 passed validation (fixed, now
reported); `assert_gt` tests tightened to exact error counts; added empty obstacle, spawn on the
far edge, inset boundary tests; facings derived from `Tuning.AIM_DIRECTIONS`. Tests split into
`test_arena_data.gd` and `test_bamboo_grove.gd` (lint method limit). Rejected: none.
**Try it.** Nothing visible.

**Design review (`network-programmer`), all adopted.** MUST: the centre-inside tie-break was
asymmetric; now the step is refused (restores the pre-step position), which mirrors. MUST: the sim
keeps its own sub-px copy (`ArenaGeometry`), never the shared Resource, and refuses an arena that
fails `validate()`. SHOULD: `validate()` now enforces 2R between obstacles (Euclidean) and from
walls, and spawns at least R from walls and obstacles; contact uses integer squared distance with
exact axis pushes and `scale_to` only at corners; the arena content hash is in the state header
(v2), so different arena data fails the checksum and `load_state`; symmetry test drives a long
seeded run and asserts it really hit things. NIT: slot order 0 then 1 is documented.

## P1.8 outcome

**Built.** `ArenaGeometry` (sim copy of the arena, sub-px, content hash), `Movement.apply`
(run 768 / creep 333 sub-px per frame, exact axis push at faces, `scale_to` at corners, step
refused if the centre would land on an obstacle, wall clamp), `PlayerState` pos/facing, state v2.
**Review.** Scope: PASS. `network-programmer`: no MUST/SHOULD; NITs applied (assert on a rejected
arena in `DuelSim._init`, geometry documented read-only and shareable). `qa-tester`: added the
side-wall clamp, all four face pushes with exact values, slot 1 creep. Its "null arena crashes"
finding is handled by the assert: `from_data` returning null is the failure path, documented.
Rejected: none.
**Try it.** Nothing visible yet (views start at P1.20).

## P1.9 - Ink pool (plan)

**Goal.** Each player has an Ink pool: max 3, regenerating, with spend and refund rules that the
actions in P1.10-P1.14 call.

**Acceptance.**
- Ink is stored in sub-units: `Tuning.INK_SUBUNITS` 300 per Ink (divisible by both
  `INK_REGEN_FRAMES` 150 and `BARRIER_INK_DRAIN_FRAMES` 60, so regen is exactly 2 and Barrier drain
  exactly 5 sub-units per frame, no remainder drift).
- Players start with full Ink: 900. (The prototype refills at every round start; the round reset
  itself is P1.15.)
- Order in a tick, per player: regen first, then actions and Barrier drain (later steps), then
  hits and refunds; so a spend on the frame Ink reaches 300 succeeds (proto:194, 239).
- Every tick, each player gains 300 / 150 = 2 sub-units, capped at 900 (continuous, as the
  prototype: `ink = min(INKMAX, ink + 1/150)` every frame, proto:194). From 0 it takes exactly 150
  frames to reach 1 Ink and 450 to refill.
- `Ink.try_spend(p, n)` succeeds only if `ink >= n * 300` (whole Ink, proto:187-189), subtracting
  exactly `n * 300`; otherwise it changes nothing and returns false.
- `Ink.refund(p, n)` adds `n * 300` capped at 900 (Reflect, proto:239).
- `Ink.drain(p)` subtracts 5 per frame, floored at 0 (Barrier, proto:206), returning false when
  empty: a result <= 0 clamps to 0 and returns false (the guard ends at exactly 0). Used by P1.13.
  Worked example (regen then drain each frame, from full): 895 after frame 1, then -3 per frame,
  empty on frame 300.
- `INK_SUBUNITS` is divisible by `INK_REGEN_FRAMES` and `BARRIER_INK_DRAIN_FRAMES` (Tuning test).
- Regen stops only while dead (P1.10 adds death).
- The field is saved, loaded and hashed (`STATE_FORMAT_VERSION` 3).

**Files.** `scripts/tuning.gd`, `scripts/sim/ink.gd` (new), `player_state.gd`, `duel_sim.gd`, tests.
**Open question resolved by the prototype.** "+1 every 2.5 s" is read as continuous regen with a
whole-Ink spend threshold, as the prototype does (the owner chose to port the prototype as-is);
regen continues during the Barrier, so net drain is 3 sub-units per frame.
**Design review.** `systems-designer` checks the reading against PROJECT_CONTEXT and the GDD.

**Design review (`systems-designer`).** Agreed with continuous regen, whole-Ink spend and 300;
applied: Tuning divisibility guard, regen-first order, drain ends at <= 0, refund at 750 gives 900
(the extra is lost), regen frozen only while dead, round reset noted for P1.15.
Flagged as owner-level but already settled by "port the prototype as-is": regen continues during
the Barrier (a full Barrier lasts 300 frames, 180 without regen; GDD 10 "Barrier balance" is
open), and the Strike stays free (GDD 10 "Strike cost" is open). Logged for the owner, not a stop.

## P1.9 outcome

**Built.** `Ink` (regen 2/frame capped at 900, whole-Ink `try_spend`, capped `refund`, Barrier
`drain` ending at <= 0), `PlayerState.ink`, state v3, `Tuning.INK_SUBUNITS` 300 with divisibility
guard. Process note: the tests were written before the code but not run red in between.
**Review.** Scope: PASS. `network-programmer`: no MUST/SHOULD; NITs applied (`count > 0` asserts,
regen doc says death must gate it). `qa-tester`: added rollback re-simulation with Ink below full
(depths 1, 8, 20; 200 at frame 100) and a tick after load (123 -> 125); negative counts covered by
the asserts. Rejected: none.
**Owner to note.** Regen keeps running during the Barrier (prototype behaviour; a full Barrier lasts
300 frames, 180 without regen) and the Strike stays free; both follow "port as-is", GDD 10 lists
them as open.

## Stopped before P1.10

Context is long; stopping with P1.9 committed. Resume with `/build-loop until P1.15` at P1.10
(Strike). P1.10 notes from the prototype: windup 8 f, then 3 active frames (`F.sa`, needs a Tuning
constant), recovery 20 f; no movement in windup/strike/recovery; facing updates only when idle;
hit if centre distance <= 62 + 14 px and (distance < 21 px or within the 90-degree arc); the
press is an edge from `held_buttons`, computed before it is overwritten; both hitting on the same
frame is a trade (each melee check ignores the attacker's own pending death).

---
# Run 3: `/build-loop until P1.15` (no push), resumed at P1.10

## P1.10 - Strike, kill, same-frame trade (plan)

**Goal.** A tapped Strike winds up, hits in a 90-degree arc in front, recovers, and kills; two kills
on the same frame are a trade.

**Acceptance (prototype order, proto:320: step both players, then melee for slot 0, then slot 1,
then pending deaths resolve).**
- Each player has an action state (IDLE, WINDUP, STRIKE, RECOVERY) with a frame counter and a
  duration; plus `dead`. Saved, loaded, hashed; the duel `outcome` (NONE, SLOT_0_WINS, SLOT_1_WINS,
  TRADE) is in the header. `STATE_FORMAT_VERSION` 4.
- A Strike starts on a press edge (STRIKE held now, not held last frame), only from IDLE. Press on
  tick N: WINDUP; STRIKE (hitbox live) on ticks N+8..N+10 (`STRIKE_STARTUP_FRAMES` 8, new
  `STRIKE_ACTIVE_FRAMES` 3 from proto `F.sa`); RECOVERY 20 f; IDLE again at the end of tick N+31, so
  the next press is read on N+32.
- Only IDLE players move and turn (facing = aim); WINDUP, STRIKE and RECOVERY stand still facing
  where they were (proto:197-209).
- Hit: centre distance <= `STRIKE_RANGE_PX` 62 + R 14 = 76 px, and either distance < 1.5 R = 21 px
  (new `STRIKE_POINT_BLANK_PX` 21, proto:219) or the target inside the arc (edge included) of
  `STRIKE_ARC_DEGREES` 90 around facing (the prototype's 0.8 rad, about 92 degrees, is rounded to the
  GDD's 90). Integer test: dot product with the Q16 facing vector against `cos_dir(32)`. Obstacles
  do not block Strikes (all edges low).
- A hit marks the target pending; a melee check skips a dead or already-pending target, but not an
  attacker who is pending, so two Strikes landing on the same frame both connect: trade, no point.
  After the checks, pending players die. One death: the other slot wins.
- Dead players do nothing (no regen, no movement). Once `outcome` is set the duel is frozen
  (frames still count) until round flow (P1.15).
- Mirror: point-mirrored setups give mirrored results.

**Files.** `scripts/tuning.gd`, `scripts/sim/player_state.gd`, `scripts/sim/duel_sim.gd`, new
`scripts/sim/strike.gd` (hit test), tests. **ADR.** No. **Not here.** Heavy (charge on a held
Strike, P1.11), Barrier block (P1.13), Dash invulnerability (P1.14), Splash Reveal (P1.17), events
for the view (with the view steps).

**Design reviews, all adopted.** `systems-designer` confirmed the timeline (press N, live N+8..N+10,
next press N+32). Changes: the arc edge is inclusive (proto `<= .8`); the press tick turns to aim
but does not move; tests release STRIKE before N+8 (P1.11 makes a held Strike charge; until then a
hold strikes on N+8); `hit_done` added now (one hit per Strike, needed by the Barrier pushback).
`network-programmer`: range is checked first, all with squared integer distances (76 px gate =
378535936, point blank 21 px = 28901376); pending deaths are a local array in `tick`, never saved;
the press edge is computed before `held_buttons` is overwritten, and `held_buttons` updates every
tick even while dead or frozen; the half arc is derived (`AIM_DIRECTIONS * STRIKE_ARC_DEGREES / 720`
= 32); slot-1-first and rollback-across-a-hit tests; no saved duration (derived from the state).
Arc test chosen: inside iff `dot >= 0` and `|cross| * cos(h) <= dot * sin(h)` with h = 32 aim
units; at 45 degrees cos = sin in the table, so the 45-degree edge is exactly inclusive, with no
squares and no overflow.
**For the owner (not a stop).** No input buffer: a Strike pressed during recovery and still held
when recovery ends is lost (prototype behaviour, felt more online). The arc is the GDD's 90
degrees, not the prototype's 0.8 rad (about 92).

## P1.10 outcome

**Built.** `Strike.hits` (range gate, point blank, inclusive arc via cross/dot), action states
IDLE/WINDUP/STRIKE/RECOVERY with frame counters, `hit_done`, `dead`, duel `outcome` in the header,
state v4; regen and stepping skip the dead; the duel freezes once decided.
**Review.** Scope: PASS. `network-programmer`: no MUST/SHOULD; NIT deferred: `load_state` does
not range-check `outcome`/`action` (fine while states only come from our own ring; check it in the
desync-dump tool, P1.40). `qa-tester`: added the end of the live window (N+10 hits, N+11 does not),
a post-hit state round trip (dead, hit_done, outcome, action), and Strike costs no Ink (0 -> 18
after 9 ticks); fixed the plan's "strictly inside" wording. Rejected: none.
**Try it.** Nothing visible yet.

## P1.10 committed

## P1.11 - Heavy Stroke (plan)

**Goal.** Holding Strike past the windup charges; releasing after 30 frames draws a 150 x 36 px
lane slash ahead, then 30 frames of recovery. (Barrier break waits for the Barrier, P1.13.)

**Acceptance (proto:201-203, 218-219).**
- At the end of the windup (tick N+8), if STRIKE is still held the player enters CHARGE instead of
  striking. Each CHARGE tick the counter rises first; then if STRIKE is released, or the counter
  reaches the new `HEAVY_MAX_CHARGE_FRAMES` 90 (proto `hmax`), the player releases: a HEAVY slash
  if the counter >= `HEAVY_CHARGE_FRAMES` 30, else a normal Strike (live that tick).
- While charging the player turns to aim and moves at the new `SLOW_SPEED_SUBPX` 307 (1.2 px/f,
  approved blockout section 6), including on the release tick (the prototype applies the charge's
  slow move after the release).
- HEAVY lasts `HEAVY_DRAW_FRAMES` 4 ticks (counter 0..3), the hitbox checked each tick after
  stepping; then HEAVY_RECOVERY for `HEAVY_RECOVERY_FRAMES` 30, then IDLE. No movement or turning
  in HEAVY or its recovery.
- Lane hitbox, from the player's centre along facing (both fixed during HEAVY): with along =
  dot(target - centre, facing) and across = |cross|, a hit iff along >= -R, along <= len + 0.6 R and
  across <= `HEAVY_WIDTH_PX` / 2 + R, where len = `HEAVY_LENGTH_PX` x counter / 4 (0, 37.5, 75,
  112.5 px on the 4 live ticks, as in the prototype, which never draws the full 150). 0.6 R = new
  `HEAVY_TIP_EXTRA_SUBPX` 2150 (8.4 px). All in exact integer comparisons on the Q16 dot/cross.
- One hit per slash (`hit_done`), kill and trade rules as P1.10. Obstacles never block it.
- A Strike landing on a charging player kills them (they are not protected).
- State: two new action values (CHARGE, HEAVY, HEAVY_RECOVERY); no new fields;
  `STATE_FORMAT_VERSION` 5 (action meanings changed).

**Files.** `tuning.gd`, `player_state.gd`, `duel_sim.gd`, `strike.gd` (lane test), `movement.gd`
(speed parameter), tests. **ADR.** No.
**Not here.** Barrier break (P1.13), bamboo debris and decoy cuts (views, P1.18), Splash Reveal
while charging (P1.17).

**Design reviews, all adopted.** `systems-designer` (blocking): the counter does not reset on
entering CHARGE (proto:201 switches state without `go()`), so 30 and 90 count from the press:
CHARGE from N+8; a release on N+9..N+29 gives a Strike live that tick, on N+30 or later a HEAVY;
held, it is forced at N+90. HEAVY live on R..R+3 (length 0 / 9600 / 19200 / 28800 sub-px),
HEAVY_RECOVERY from R+4, IDLE at R+34, next press R+35. The lane origin is the centre before the
release tick's slow move (proto stores `hx, hy` in `startStrike`, then moves): two new saved
fields `origin_x`, `origin_y`. Order on a CHARGE tick: counter, turn to aim, release check
against this tick's held level (never the edge), then the slow move. `network-programmer`:
length multiplies before dividing by `HEAVY_DRAW_FRAMES`; slow speed replaces creep (307 even
with CREEP held); release on 29/30, auto-release at 90 with the button still held (no new
windup), rollback moving the release earlier/later; the three actions are appended after
RECOVERY; `HEAVY_TIP_EXTRA_SUBPX` documented as 0.6 R truncated.
**For the owner (not a stop; port as-is).** A short hold Strikes one tick later than a tap (on the
release tick, from N+9). The full 150 px is never live: reach peaks at 112.5 + 8.4 px, as in the
prototype, though PROJECT_CONTEXT says "~150 px".

## P1.11 outcome

**Built.** CHARGE (counter from the press, release on the held level, forced at 90, slow move
307 ignoring creep, turns to aim), HEAVY (4 live ticks, lane from the pre-move origin), HEAVY
RECOVERY 30; `Strike.lane_hits`; `Movement.move`; `origin_x/y`; state v5.
**Review.** Scope: PASS (asked that P1.13 carry the Barrier break: added to the roadmap step).
`network-programmer`: no MUST/SHOULD; NIT checked: a Strike released from CHARGE measures from the
centre after the slow move, which is what the prototype's `melee` does (it uses `p.x` for Strikes,
`hx` only for Heavies). `qa-tester`: added early and late release mispredictions across the 30
boundary, no turning/moving in HEAVY and its recovery (idle at R+34), obstacles not blocking the
lane (R5 between, 116 px), the early-release Strike's hit tick, a Heavy-vs-Strike trade.
Rejected: none.

## P1.11 committed

## P1.12 - Ink Needle (plan)

**Goal.** A tapped Needle costs 1 Ink, casts for 12 frames, then flies straight at 19 px/f up to
560 px, dying in obstacles and walls and killing the opponent it touches.

**Acceptance (proto:187, 181, 205, 230-245).**
- A NEEDLE press edge from IDLE with at least 1 whole Ink starts CAST and spends 1 Ink
  (`NEEDLE_INK_COST`); without Ink nothing happens. Priority when several presses land on one
  tick, as in `act()`: Strike, then Needle (then Barrier, Dash later). The press tick turns to aim
  and does not move; CAST and its recovery neither move nor turn.
- CAST counts 1..12 (`NEEDLE_CAST_FRAMES`); on the tick it reaches 12 the needle spawns at the
  centre + facing x (R + 6 px) and the player enters NEEDLE_RECOVERY for the new
  `NEEDLE_RECOVERY_FRAMES` 10 (proto `nr`), then IDLE.
- A needle moves in 2 half-steps per tick: each half-step = facing vector x new
  `NEEDLE_SPEED_SUBPX` 4864 (19 px) / 2 per axis (2432 along the facing, truncated per axis), and
  adds 2432 to its travelled distance. After each half-step it dies if its point is strictly
  inside an obstacle, outside the arena (x < 0, x > W, y < 0, y > H), or past the new
  `NEEDLE_RANGE_PX` 560 (travelled > 143360). Otherwise, if its point is closer than the new
  `NEEDLE_HIT_RADIUS_PX` 17 (R + 3) to the opponent's centre (squared, strict), the opponent is
  marked pending (kill rules as P1.10) and the needle dies. A dead or pending opponent is skipped.
- Needles spawned this tick move on this tick (proto: `step`, then `melee`, then `updNeedles`).
- Needles are saved state: a fixed pool of new `NEEDLE_SLOTS` 4 slots, each [active, x, y,
  half_vx, half_vy, owner, travelled, origin_x, origin_y] (origin = thrower's centre, for the
  trail in P1.17). A new needle takes the lowest free slot; needles update in slot order. Bound:
  one needle per player per 22 frames, each lives at most 30 frames, so at most 2 per player.
  `STATE_FORMAT_VERSION` 6.
- The duel freezes needles too once decided.

**Files.** `tuning.gd`, `player_state.gd` (CAST, NEEDLE_RECOVERY), new `scripts/sim/needle.gd`
(pool, update), `duel_sim.gd`, tests. **ADR.** No.
**Not here.** Barrier block and Reflect (P1.13), Dash invulnerability (P1.14), decoys (P1.18),
trail and Splash Reveal (P1.17), burning edge (P1.19).

**Design reviews.** `systems-designer`: timeline confirmed with numbers (press N; spawn and first
move on N+12; a target 100 px ahead is hit on N+15 at half-step 7; recovery N+13..N+22; next press
N+23, so the bound is one needle per 23 frames; a needle dies on half-step 59, within 30 ticks; at
most 2 per player). A player at 299 Ink sub-units regenerates to 300 on the press tick and can cast.
`network-programmer` (to apply): the pool is 4 fixed slots fully overwritten by `load_state`, free
slot found by scanning saved `active` flags; a full pool spawns nothing but still spends the Ink;
the half-step is computed once at spawn as `f * (NEEDLE_SPEED_SUBPX / 2) / ONE` and stored, with
an even-speed guard; the Ink gate is in sub-units; mirrored needle trade test; pending-target skip
test; the spawn point is only tested from the first half-step, as in the prototype; dead slots are
zeroed; `ArenaData.validate()` should require obstacles thicker than a half-step (9.5 px). Both:
re-prove the pool bound when Reflect (P1.13) resets a needle's range.

## Stopped at P1.12: owner decision needed

The prototype buffers Needle and Dash presses for 6 frames (`peek()`, proto:247, 262; consumed by
`clr`): a Needle tapped during a Strike's recovery still casts when the player becomes free, if
within 6 frames. The Strike has no buffer. The plan reads the press edge only, so such a tap is
lost. Porting the buffer as-is means a per-player buffer counter in the saved sim state (inputs
stay held levels, ADR 0006). This changes feel and the input contract, so it is the owner's call:
1. Port it: 6-frame buffer for Needle and Dash in the sim (recommended for the side-by-side
   prototype comparison).
2. Edge only, like the Strike.
Resume with `/build-loop until P1.15` after deciding; the P1.12 plan above is ready to build.

## P1.12 resumed (owner: "Port the 6f buffer")

Owner chose option 1: ADR 0008. A NEEDLE press edge sets `needle_buffer` = 6; it counts as
pressed while above 0, is cleared when the cast starts, and counts down at the end of each live
tick (window T..T+5). A buffered press without enough Ink keeps waiting inside the window. The
Strike stays unbuffered. Dash will use the same rule in P1.14.
Built as planned plus the review findings: `Needle` pool class (`launch`, `half_step`, `touches`,
`clear`), `NEEDLE_HALF_STEPS` 2 in Tuning instead of a literal, `ArenaData.validate()` rejects
obstacles no thicker than a half-step (9.5 px). State v6 (needle_buffer + 4 x 9 needle fields);
pins re-derived independently in PowerShell (v5 reconstruction reproduced the old pins first).

## P1.12 outcome

**Review.** Scope: PASS. `network-programmer`: no MUST; applied SHOULD: `Needle.launch` does its
products in 64-bit `int` (Vector2i parts are 32-bit) and a waiting buffer (Ink short) survives a
load. Confirmed the buffer window matches `peek()` (6 processed ticks) and that a same-tick Strike
leaves the Needle buffer alone, as `clr` only runs on cast. `qa-tester`: added the press turning
while CAST and recovery neither move nor turn, a pending target ignored (the needle flies on), the
strict 17 px hit radius at 4352 vs 4351, x == W and an obstacle edge not stopping a needle, a
decided duel freezing needles and the buffer, and the 9 px thin-obstacle edge (twin pair). Tests
split into `test_needle.gd` (flight) and `test_needle_buffer.gd` (cast and buffer) for the lint
method limit. Rejected: none.
**Carry to P1.13.** Reflect resets a needle's range and swaps its owner: re-prove the 4-slot bound.

## P1.12 committed

## Stopped after P1.12: context length

Resume with `/build-loop until P1.15` in a fresh session. Next: P1.13 Barrier and Reflect
(includes the Heavy Stroke breaking the Barrier; re-prove the 4-slot needle bound under Reflect).
