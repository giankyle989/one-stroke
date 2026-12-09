class_name Needle
extends RefCounted
## One Ink Needle slot (P1.12). The duel keeps a fixed pool of Tuning.NEEDLE_SLOTS slots, all saved
## whether in flight or not; a slot is free when `active` is false, and a freed slot is zeroed so
## saved states stay readable. Every field is written by write_to and read by read_from, in order.

## Number of ints one slot occupies in the saved state.
const FIELD_COUNT: int = 9  # not-tuning: one per field below

var active: bool = false
## Point position in sub-pixels.
var x: int = 0
var y: int = 0
## Movement per half-step, fixed at spawn and never recomputed (keeps mirrored needles exact).
var half_vx: int = 0
var half_vy: int = 0
## Player slot that threw it; the other slot is the target.
var owner: int = 0
## Sub-pixels flown so far, against Tuning.NEEDLE_RANGE_PX.
var travelled: int = 0
## Thrower's centre at the throw, for the trail (P1.17).
var origin_x: int = 0
var origin_y: int = 0


## Starts a needle from `thrower` (slot `slot`) along its facing.
func launch(thrower: PlayerState, slot: int) -> void:
	var f: Vector2i = FixedMath.dir_vector(thrower.facing)
	var gap: int = (Tuning.PLAYER_RADIUS_PX + Tuning.NEEDLE_SPAWN_GAP_PX) * Tuning.SUBPX_PER_PX
	var half: int = Tuning.NEEDLE_SPEED_SUBPX / Tuning.NEEDLE_HALF_STEPS
	# 64-bit int products (Vector2i parts are 32-bit), each truncated once toward zero, so a
	# point-mirrored throw gives exactly negated values
	active = true
	x = thrower.pos_x + f.x * gap / FixedMath.ONE
	y = thrower.pos_y + f.y * gap / FixedMath.ONE
	half_vx = f.x * half / FixedMath.ONE
	half_vy = f.y * half / FixedMath.ONE
	owner = slot
	travelled = 0
	origin_x = thrower.pos_x
	origin_y = thrower.pos_y


## Moves one half-step. Returns false if the needle died: outside the arena, strictly inside an
## obstacle, or past its range. The caller clears it.
func half_step(arena: ArenaGeometry) -> bool:
	x += half_vx
	y += half_vy
	travelled += Tuning.NEEDLE_SPEED_SUBPX / Tuning.NEEDLE_HALF_STEPS
	if x < 0 or y < 0 or x > arena.width or y > arena.height:
		return false
	if travelled > Tuning.NEEDLE_RANGE_PX * Tuning.SUBPX_PER_PX:
		return false
	for k: int in arena.rect_count():
		var r: Rect2i = arena.rect(k)
		if x > r.position.x and x < r.end.x and y > r.position.y and y < r.end.y:
			return false
	return true


## True if the point is closer than the hit radius (player radius + margin) to `target`'s centre.
func touches(target: PlayerState) -> bool:
	var dx: int = target.pos_x - x
	var dy: int = target.pos_y - y
	var r: int = (Tuning.PLAYER_RADIUS_PX + Tuning.NEEDLE_HIT_MARGIN_PX) * Tuning.SUBPX_PER_PX
	return dx * dx + dy * dy < r * r


func clear() -> void:
	active = false
	x = 0
	y = 0
	half_vx = 0
	half_vy = 0
	owner = 0
	travelled = 0
	origin_x = 0
	origin_y = 0


func write_to(out: PackedInt64Array, offset: int) -> int:
	var values: Array[int] = [
		int(active), x, y, half_vx, half_vy, owner, travelled, origin_x, origin_y
	]
	for k: int in FIELD_COUNT:
		out[offset + k] = values[k]
	return offset + FIELD_COUNT


func read_from(data: PackedInt64Array, offset: int) -> int:
	var k: int = offset
	active = data[k] != 0
	k += 1
	x = data[k]
	k += 1
	y = data[k]
	k += 1
	half_vx = data[k]
	k += 1
	half_vy = data[k]
	k += 1
	owner = data[k]
	k += 1
	travelled = data[k]
	k += 1
	origin_x = data[k]
	k += 1
	origin_y = data[k]
	return offset + FIELD_COUNT
