extends GutTest
## Bamboo Grove matches the approved blockout (P1.7, docs/design/bamboo-grove-blockout.md).

const BAMBOO_GROVE: String = "res://data/arenas/bamboo_grove.tres"
const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4


func _grove() -> ArenaData:
	return load(BAMBOO_GROVE) as ArenaData


func test_bamboo_grove_loads() -> void:
	assert_not_null(_grove())


func test_bamboo_grove_size() -> void:
	assert_eq(_grove().size_px, Vector2i(680, 1200))


func test_bamboo_grove_obstacles_match_blockout() -> void:
	var expected: Array[Rect2i] = [
		Rect2i(90, 220, 150, 60),
		Rect2i(440, 220, 150, 60),
		Rect2i(90, 920, 150, 60),
		Rect2i(440, 920, 150, 60),
		Rect2i(250, 400, 180, 80),
		Rect2i(250, 720, 180, 80),
		Rect2i(40, 560, 110, 80),
		Rect2i(530, 560, 110, 80),
		Rect2i(300, 560, 80, 80),
	]
	var b: int = ArenaData.Kind.BAMBOO
	var r: int = ArenaData.Kind.ROCK
	assert_eq(_grove().obstacles, expected)
	assert_eq(_grove().obstacle_kinds, PackedInt32Array([b, b, b, b, r, r, r, r, r]))


func test_bamboo_grove_spawns() -> void:
	assert_eq(_grove().spawns_px, [Vector2i(340, 1120), Vector2i(340, 80)] as Array[Vector2i])
	assert_eq(_grove().spawn_facings, PackedInt32Array([NORTH, SOUTH]))


func test_bamboo_grove_burn_inset() -> void:
	assert_eq(_grove().burn_final_inset_px, Vector2i(154, 271))


func test_bamboo_grove_is_valid() -> void:
	assert_eq(_grove().validate(), PackedStringArray())
