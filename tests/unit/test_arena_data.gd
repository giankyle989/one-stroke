extends GutTest
## ArenaData.validate() (P1.7; clearance rules P1.8). Fixture: 400 x 600 px, two rocks.

const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4
const ROCK: int = ArenaData.Kind.ROCK


func _arena() -> ArenaData:
	var a: ArenaData = ArenaData.new()
	a.size_px = Vector2i(400, 600)
	a.obstacles = [Rect2i(60, 100, 80, 60), Rect2i(260, 440, 80, 60)]
	a.obstacle_kinds = PackedInt32Array([ROCK, ROCK])
	a.spawns_px = [Vector2i(200, 560), Vector2i(200, 40)]
	a.spawn_facings = PackedInt32Array([NORTH, SOUTH])
	a.burn_final_inset_px = Vector2i(40, 80)
	return a


func _errors(a: ArenaData) -> int:
	return a.validate().size()


func test_fixture_is_valid() -> void:
	assert_eq(_arena().validate(), PackedStringArray())


func test_obstacle_outside_arena() -> void:
	var a: ArenaData = _arena()
	a.obstacles = [Rect2i(-1, 100, 80, 60), Rect2i(321, 440, 80, 60)]
	assert_eq(_errors(a), 4, "outside and too close to the wall, each twin")


func test_empty_obstacle() -> void:
	var a: ArenaData = _arena()
	a.obstacles = [Rect2i(200, 300, 0, 0)]
	a.obstacle_kinds = PackedInt32Array([ROCK])
	assert_eq(_errors(a), 1)


func test_asymmetric_layout() -> void:
	var a: ArenaData = _arena()
	a.obstacles[1] = Rect2i(261, 440, 80, 60)
	assert_eq(_errors(a), 2)


func test_asymmetric_kind() -> void:
	var a: ArenaData = _arena()
	a.obstacle_kinds[1] = ArenaData.Kind.BAMBOO
	assert_eq(_errors(a), 2)


func test_mismatched_kind_count() -> void:
	var a: ArenaData = _arena()
	a.obstacle_kinds = PackedInt32Array([ROCK])
	assert_eq(_errors(a), 1)


func test_wall_clearance_is_two_radii() -> void:
	var gap: int = Tuning.PLAYER_RADIUS_PX * 2
	var a: ArenaData = _arena()
	a.obstacles = [Rect2i(gap, 100, 80, 60), Rect2i(400 - gap - 80, 440, 80, 60)]
	assert_eq(a.validate(), PackedStringArray())
	a.obstacles = [Rect2i(gap - 1, 100, 80, 60), Rect2i(400 - gap - 79, 440, 80, 60)]
	assert_eq(_errors(a), 2)


func test_obstacle_gap_is_two_radii_euclidean() -> void:
	# corner to corner: 20 px each way is 28.28 px apart, 19 px each way is 26.87 px
	var a: ArenaData = _arena()
	a.obstacles.append(Rect2i(160, 180, 80, 60))
	a.obstacles.append(Rect2i(160, 360, 80, 60))
	a.obstacle_kinds = PackedInt32Array([ROCK, ROCK, ROCK, ROCK])
	assert_eq(a.validate(), PackedStringArray())
	a.obstacles[2] = Rect2i(159, 179, 80, 60)
	a.obstacles[3] = Rect2i(161, 361, 80, 60)
	assert_eq(_errors(a), 2)


func test_asymmetric_spawns() -> void:
	var a: ArenaData = _arena()
	a.spawns_px[1] = Vector2i(201, 40)
	assert_eq(_errors(a), 1)


func test_wrong_spawn_count() -> void:
	var a: ArenaData = _arena()
	a.spawns_px = [Vector2i(200, 560)]
	assert_eq(_errors(a), 1)


func test_facings_not_opposite() -> void:
	var a: ArenaData = _arena()
	a.spawn_facings = PackedInt32Array([NORTH, NORTH])
	assert_eq(_errors(a), 1)


func test_facing_out_of_range() -> void:
	var a: ArenaData = _arena()
	a.spawn_facings = PackedInt32Array([-SOUTH, SOUTH])
	assert_eq(_errors(a), 1)
	a.spawn_facings = PackedInt32Array([Tuning.AIM_DIRECTIONS + NORTH, SOUTH])
	assert_eq(_errors(a), 1)


func test_spawn_inside_obstacle() -> void:
	var a: ArenaData = _arena()
	a.spawns_px = [Vector2i(100, 130), Vector2i(300, 470)]
	assert_eq(_errors(a), 2)


func test_spawn_clearance_from_obstacles_is_one_radius() -> void:
	var r: int = Tuning.PLAYER_RADIUS_PX
	var a: ArenaData = _arena()
	a.spawns_px = [Vector2i(100, 160 + r), Vector2i(300, 440 - r)]
	assert_eq(a.validate(), PackedStringArray())
	a.spawns_px = [Vector2i(100, 159 + r), Vector2i(300, 441 - r)]
	assert_eq(_errors(a), 2)


func test_spawn_clearance_from_walls_is_one_radius() -> void:
	var r: int = Tuning.PLAYER_RADIUS_PX
	var a: ArenaData = _arena()
	a.spawns_px = [Vector2i(r, 300), Vector2i(400 - r, 300)]
	assert_eq(a.validate(), PackedStringArray())
	a.spawns_px = [Vector2i(r - 1, 300), Vector2i(401 - r, 300)]
	assert_eq(_errors(a), 2)


func test_inset_bounds() -> void:
	var a: ArenaData = _arena()
	a.burn_final_inset_px = Vector2i(199, 80)
	assert_eq(a.validate(), PackedStringArray())
	for bad: Vector2i in [Vector2i(200, 80), Vector2i(40, 300), Vector2i(-1, 80)]:
		a.burn_final_inset_px = bad
		assert_eq(_errors(a), 1, str(bad))


func test_obstacles_are_thicker_than_a_needle_half_step() -> void:
	# a 9.5 px half-step could skip a thinner obstacle
	var a: ArenaData = _arena()
	a.obstacles.append(Rect2i(195, 295, 10, 10))
	a.obstacle_kinds = PackedInt32Array([ROCK, ROCK, ROCK])
	assert_eq(a.validate(), PackedStringArray())
	# 9 px (2304 sub-px) is not thicker than 2432: a twin pair, both rejected
	a.obstacles[2] = Rect2i(100, 295, 9, 9)
	a.obstacles.append(Rect2i(291, 296, 9, 9))
	a.obstacle_kinds = PackedInt32Array([ROCK, ROCK, ROCK, ROCK])
	assert_eq(_errors(a), 2)
