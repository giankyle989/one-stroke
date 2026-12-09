extends GutTest
## ArenaData.validate() (P1.7).

const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4


func _valid_arena() -> ArenaData:
	var a: ArenaData = ArenaData.new()
	a.size_px = Vector2i(100, 200)
	a.obstacles = [Rect2i(10, 20, 30, 40), Rect2i(60, 140, 30, 40)]
	a.obstacle_kinds = PackedInt32Array([ArenaData.Kind.ROCK, ArenaData.Kind.ROCK])
	a.spawns_px = [Vector2i(50, 180), Vector2i(50, 20)]
	a.spawn_facings = PackedInt32Array([NORTH, SOUTH])
	a.burn_final_inset_px = Vector2i(20, 40)
	return a


func test_valid_fixture_is_valid() -> void:
	assert_eq(_valid_arena().validate(), PackedStringArray())


func test_obstacle_outside_arena_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.obstacles = [Rect2i(-1, 20, 30, 40), Rect2i(71, 140, 30, 40)]
	assert_eq(a.validate().size(), 2)


func test_asymmetric_layout_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.obstacles[1] = Rect2i(61, 140, 30, 40)
	assert_eq(a.validate().size(), 2)


func test_asymmetric_kind_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.obstacle_kinds[1] = ArenaData.Kind.BAMBOO
	assert_eq(a.validate().size(), 2)


func test_asymmetric_spawns_are_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.spawns_px[1] = Vector2i(51, 20)
	assert_eq(a.validate().size(), 1)


func test_facings_not_opposite_are_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.spawn_facings = PackedInt32Array([NORTH, NORTH])
	assert_eq(a.validate().size(), 1)


func test_spawn_inside_obstacle_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.spawns_px = [Vector2i(20, 30), Vector2i(80, 170)]
	assert_eq(a.validate().size(), 2)


func test_wrong_spawn_count_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.spawns_px = [Vector2i(50, 180)]
	assert_eq(a.validate().size(), 1)


func test_mismatched_kind_count_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.obstacle_kinds = PackedInt32Array([ArenaData.Kind.ROCK])
	assert_eq(a.validate().size(), 1)


func test_inset_leaving_no_safe_area_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.burn_final_inset_px = Vector2i(50, 40)
	assert_eq(a.validate().size(), 1)


func test_negative_inset_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.burn_final_inset_px = Vector2i(-1, 40)
	assert_eq(a.validate().size(), 1)


func test_facing_out_of_range_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.spawn_facings = PackedInt32Array([-SOUTH, SOUTH])
	assert_eq(a.validate().size(), 1)
	a.spawn_facings = PackedInt32Array([Tuning.AIM_DIRECTIONS + NORTH, SOUTH])
	assert_eq(a.validate().size(), 1)


func test_empty_obstacle_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.obstacles = [Rect2i(50, 100, 0, 0)]
	a.obstacle_kinds = PackedInt32Array([ArenaData.Kind.ROCK])
	assert_eq(a.validate().size(), 1)


func test_spawn_outside_arena_is_reported() -> void:
	var a: ArenaData = _valid_arena()
	a.spawns_px = [Vector2i(0, 100), Vector2i(100, 100)]
	assert_eq(a.validate().size(), 1)
	a.spawns_px = [Vector2i(-1, 100), Vector2i(101, 100)]
	assert_eq(a.validate().size(), 2)


func test_inset_boundaries() -> void:
	var a: ArenaData = _valid_arena()
	a.burn_final_inset_px = Vector2i(49, 40)
	assert_eq(a.validate(), PackedStringArray())
	a.burn_final_inset_px = Vector2i(20, 100)
	assert_eq(a.validate().size(), 1)
