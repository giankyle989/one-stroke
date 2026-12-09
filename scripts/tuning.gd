extends Node
## Every global rule number, in simulation frames (60 per second) and integer units.
## Starting values from docs/PROJECT_CONTEXT.md ("The duel") and the GDD; subject to playtesting.
## The simulation reads these constants (the one allowed Node access, ADR 0001).

# Simulation and netcode (ADR 0002)
const SIM_HZ: int = 60
const SUBPX_PER_PX: int = 256
const AIM_DIRECTIONS: int = 256
const INPUT_DELAY_FRAMES: int = 2
const MAX_ROLLBACK_FRAMES: int = 8
const CHECKSUM_INTERVAL_FRAMES: int = 60
const DISCONNECT_GRACE_FRAMES: int = 600

# Movement (docs/design/bamboo-grove-blockout.md section 6, from the prototype)
const PLAYER_RADIUS_PX: int = 14
const RUN_SPEED_SUBPX: int = 768
const CREEP_SPEED_SUBPX: int = 333
## Moving while charging a Heavy Stroke or holding the Barrier (1.2 px per frame, truncated).
const SLOW_SPEED_SUBPX: int = 307

# Match
const ROUNDS_TO_WIN: int = 5

# Strike
const STRIKE_STARTUP_FRAMES: int = 8
const STRIKE_ACTIVE_FRAMES: int = 3
const STRIKE_RECOVERY_FRAMES: int = 20
const STRIKE_RANGE_PX: int = 62
## Closer than this (centre to centre), a Strike hits whatever the facing (1.5 player radii).
const STRIKE_POINT_BLANK_PX: int = 21
const STRIKE_ARC_DEGREES: int = 90

# Heavy Stroke (hold Strike)
const HEAVY_CHARGE_FRAMES: int = 30
## Counted from the press, like HEAVY_CHARGE_FRAMES; a hold this long releases by itself.
const HEAVY_MAX_CHARGE_FRAMES: int = 90
const HEAVY_DRAW_FRAMES: int = 4
const HEAVY_RECOVERY_FRAMES: int = 30
const HEAVY_LENGTH_PX: int = 150
const HEAVY_WIDTH_PX: int = 36
## How far past the drawn length the lane reaches: 0.6 player radii, truncated (prototype).
const HEAVY_TIP_EXTRA_SUBPX: int = 2150

# Ink Needle
const NEEDLE_CAST_FRAMES: int = 12
const NEEDLE_INK_COST: int = 1
const NEEDLE_RECOVERY_FRAMES: int = 10
## 19 px per frame, flown in NEEDLE_HALF_STEPS steps; must divide by NEEDLE_HALF_STEPS.
const NEEDLE_SPEED_SUBPX: int = 4864
const NEEDLE_HALF_STEPS: int = 2
const NEEDLE_RANGE_PX: int = 560
## The needle appears this far beyond the thrower's edge.
const NEEDLE_SPAWN_GAP_PX: int = 6
## A needle hits when its point is closer than the player radius plus this margin.
const NEEDLE_HIT_MARGIN_PX: int = 3
## Saved needle slots; one needle per player per 23 frames living at most 30 frames needs 2 each.
const NEEDLE_SLOTS: int = 4
## A Needle press keeps counting as pressed for this many ticks, from its own (ADR 0008).
const INPUT_BUFFER_FRAMES: int = 6

# Barrier and Reflect
const BARRIER_ACTIVE_DELAY_FRAMES: int = 2
const BARRIER_INK_DRAIN_FRAMES: int = 60
const REFLECT_WINDOW_FRAMES: int = 6
const REFLECT_INK_REFUND: int = 1

# Dash
const DASH_FRAMES: int = 12
const DASH_INVULN_FRAMES: int = 8
const DASH_CANCEL_FROM_FRAME: int = 3
const DASH_INK_COST: int = 1

# Ink
const INK_MAX: int = 3
const INK_REGEN_FRAMES: int = 150
## Ink is stored in sub-units: divisible by the regen and Barrier drain frames, so both are whole.
const INK_SUBUNITS: int = 300

# Stealth and reveal
const FOOTPRINT_FADE_FRAMES: int = 60
const SPLASH_REVEAL_FRAMES: int = 36
const DECOY_FRAMES: int = 48

# Burning Scroll
const BURN_START_FRAMES: int = 1200
const BURN_FULL_FRAMES: int = 2400
const BURN_FINAL_AREA_PERCENT: int = 30

# Round end
const KILL_SEQUENCE_FRAMES: int = 120
