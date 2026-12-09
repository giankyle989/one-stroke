class_name ArenaData
extends Resource
## One arena's content in integer pixels (docs/ARCHITECTURE.md, data layer). Origin top-left, +x
## east, +y south. Every arena is point-symmetric through its centre so both spawns are equal
## (docs/design/bamboo-grove-blockout.md, section 1). The simulation converts to sub-pixels.

enum Kind { BAMBOO, ROCK }

## Arena width and height.
@export var size_px: Vector2i = Vector2i.ZERO
## Axis-aligned obstacles: block movement, sight and Needles. Every edge is low (Strikes cross).
@export var obstacles: Array[Rect2i] = []
## Kind of each obstacle, parallel to `obstacles`; art only, no rule depends on it.
@export var obstacle_kinds: PackedInt32Array = PackedInt32Array()
## Spawn centre per player slot.
@export var spawns_px: Array[Vector2i] = []
## Starting aim per player slot, in aim units (0 = +x, AIM_DIRECTIONS / 4 = +y).
@export var spawn_facings: PackedInt32Array = PackedInt32Array()
## Burning Scroll inset per side at full burn; the safe rectangle is the arena shrunk by it.
@export var burn_final_inset_px: Vector2i = Vector2i.ZERO


## Point twin of `p` through the arena centre.
func mirror_point(p: Vector2i) -> Vector2i:
	return size_px - p


## Point twin of `r` through the arena centre.
func mirror_rect(r: Rect2i) -> Rect2i:
	return Rect2i(size_px - r.position - r.size, r.size)


## Every content error, empty when the arena is usable.
func validate() -> PackedStringArray:
	var errors: PackedStringArray = PackedStringArray()
	var bounds: Rect2i = Rect2i(Vector2i.ZERO, size_px)
	if obstacle_kinds.size() != obstacles.size():
		errors.append(
			(
				"obstacle_kinds has %d entries for %d obstacles"
				% [obstacle_kinds.size(), obstacles.size()]
			)
		)
	for i: int in obstacles.size():
		var r: Rect2i = obstacles[i]
		if not bounds.encloses(r) or r.size.x <= 0 or r.size.y <= 0:
			errors.append("obstacle %d %s is empty or outside the arena" % [i, r])
		var twin: int = obstacles.find(mirror_rect(r))
		if twin < 0:
			errors.append("obstacle %d %s has no point twin" % [i, r])
		elif twin < obstacle_kinds.size() and i < obstacle_kinds.size():
			if obstacle_kinds[twin] != obstacle_kinds[i]:
				errors.append("obstacle %d and its twin %d differ in kind" % [i, twin])
	_validate_spawns(errors)
	var safe: Vector2i = size_px - burn_final_inset_px * 2
	if burn_final_inset_px.x < 0 or burn_final_inset_px.y < 0 or safe.x <= 0 or safe.y <= 0:
		errors.append("burn inset %s leaves no safe area" % [burn_final_inset_px])
	return errors


func _validate_spawns(errors: PackedStringArray) -> void:
	if spawns_px.size() != 2 or spawn_facings.size() != 2:
		errors.append(
			"need 2 spawns and 2 facings, got %d and %d" % [spawns_px.size(), spawn_facings.size()]
		)
		return
	if mirror_point(spawns_px[0]) != spawns_px[1]:
		errors.append("spawns %s and %s are not point twins" % [spawns_px[0], spawns_px[1]])
	for f: int in spawn_facings:
		if f < 0 or f >= Tuning.AIM_DIRECTIONS:
			errors.append("spawn facing %d is not an aim direction" % f)
	var half_turn: int = Tuning.AIM_DIRECTIONS / 2
	if posmod(spawn_facings[0] + half_turn, Tuning.AIM_DIRECTIONS) != spawn_facings[1]:
		errors.append(
			"spawn facings %d and %d are not opposite" % [spawn_facings[0], spawn_facings[1]]
		)
	for s: Vector2i in spawns_px:
		if not Rect2i(Vector2i.ZERO, size_px).has_point(s):
			errors.append("spawn %s is outside the arena" % [s])
		for r: Rect2i in obstacles:
			if r.has_point(s):
				errors.append("spawn %s is inside obstacle %s" % [s, r])
