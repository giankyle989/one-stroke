class_name Strike
extends RefCounted
## The Strike hit test (P1.10), in integers. A target is hit when its centre is within
## STRIKE_RANGE_PX + R of the attacker's and either closer than STRIKE_POINT_BLANK_PX or inside the
## STRIKE_ARC_DEGREES arc around the attacker's facing, edge included. Obstacles never block a
## Strike (every edge is low). All tests are exact and point-symmetric.


## Half the arc, in aim units (32 for 90 degrees out of 256).
static func half_arc() -> int:
	return Tuning.AIM_DIRECTIONS * Tuning.STRIKE_ARC_DEGREES / 720  # not-tuning: 2 x 360 degrees


static func hits(attacker: PlayerState, target: PlayerState) -> bool:
	var dx: int = target.pos_x - attacker.pos_x
	var dy: int = target.pos_y - attacker.pos_y
	var d2: int = dx * dx + dy * dy
	var reach: int = (Tuning.STRIKE_RANGE_PX + Tuning.PLAYER_RADIUS_PX) * Tuning.SUBPX_PER_PX
	if d2 > reach * reach:
		return false
	var blank: int = Tuning.STRIKE_POINT_BLANK_PX * Tuning.SUBPX_PER_PX
	if d2 < blank * blank:
		return true
	# Inside the arc iff the angle to the target is at most half_arc: dot >= 0 and
	# |cross| * cos(half) <= dot * sin(half). Range is gated first, so nothing overflows.
	var f: Vector2i = FixedMath.dir_vector(attacker.facing)
	var dot: int = dx * f.x + dy * f.y
	if dot < 0:
		return false
	var cross: int = dx * f.y - dy * f.x
	var h: int = half_arc()
	return absi(cross) * FixedMath.cos_dir(h) <= dot * FixedMath.sin_dir(h)
