extends GutTest
## Movement on Bamboo Grove (P1.8): run and creep steps, arena bounds, obstacle push-out, point
## symmetry. Positions are sub-pixels (256 per px). R1 is the rock at x 250..430, y 400..480 px.

const GROVE: String = "res://data/arenas/bamboo_grove.tres"
const EAST: int = 0
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4
const WEST: int = Tuning.AIM_DIRECTIONS / 2
const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH_EAST: int = Tuning.AIM_DIRECTIONS / 8
const CREEP: int = 1 << InputFrame.ButtonBit.CREEP
const PX: int = Tuning.SUBPX_PER_PX
const R: int = Tuning.PLAYER_RADIUS_PX * Tuning.SUBPX_PER_PX
const SLOT_FIELDS_START: int = 4  # after the header: version, arena, frame, outcome
const X_FIELD: int = 1
const Y_FIELD: int = 2


func _sim() -> DuelSim:
	return DuelSim.new(ArenaGeometry.from_data(load(GROVE) as ArenaData))


func _move(sim: DuelSim, move_0: int, move_1: int, buttons: int = 0, frames: int = 1) -> void:
	for i: int in frames:
		var inputs: Array[InputFrame] = [
			InputFrame.make(move_0, 0, buttons), InputFrame.make(move_1, 0, buttons)
		]
		assert_true(sim.tick(inputs))


## Puts slot 0 at (x, y) through the saved state, as a rollback would.
func _place(sim: DuelSim, x: int, y: int) -> void:
	var state: PackedInt64Array = sim.save_state()
	state[SLOT_FIELDS_START + X_FIELD] = x
	state[SLOT_FIELDS_START + Y_FIELD] = y
	assert_true(sim.load_state(state))


func _pos(sim: DuelSim, slot: int) -> Vector2i:
	return Vector2i(sim.players[slot].pos_x, sim.players[slot].pos_y)


func test_spawns_from_the_arena() -> void:
	var sim: DuelSim = _sim()
	assert_eq(_pos(sim, 0), Vector2i(340, 1120) * PX)
	assert_eq(_pos(sim, 1), Vector2i(340, 80) * PX)
	assert_eq(sim.players[0].facing, NORTH)
	assert_eq(sim.players[1].facing, SOUTH)


func test_geometry_rejects_an_invalid_arena() -> void:
	var bad: ArenaData = (load(GROVE) as ArenaData).duplicate()
	bad.spawns_px = [Vector2i(340, 1120), Vector2i(341, 80)]
	assert_null(ArenaGeometry.from_data(bad))
	assert_null(ArenaGeometry.from_data(null))


func test_geometry_copies_the_arena() -> void:
	var data: ArenaData = (load(GROVE) as ArenaData).duplicate()
	var geometry: ArenaGeometry = ArenaGeometry.from_data(data)
	var before: int = geometry.content_hash
	data.obstacles[0] = Rect2i(0, 0, 1, 1)
	assert_eq(geometry.content_hash, before)
	assert_eq(geometry.content_hash, 4069552293)
	assert_eq(geometry.width, 680 * PX)
	assert_eq(geometry.height, 1200 * PX)


func test_run_and_creep_steps() -> void:
	var sim: DuelSim = _sim()
	_move(sim, EAST, WEST)
	assert_eq(_pos(sim, 0), Vector2i(340 * PX + 768, 1120 * PX))
	assert_eq(_pos(sim, 1), Vector2i(340 * PX - 768, 80 * PX))
	_move(sim, EAST, WEST, CREEP)
	assert_eq(_pos(sim, 0), Vector2i(340 * PX + 768 + 333, 1120 * PX))
	assert_eq(_pos(sim, 1), Vector2i(340 * PX - 768 - 333, 80 * PX))


func test_diagonal_step_truncates_each_axis() -> void:
	assert_eq(FixedMath.sin_dir(SOUTH_EAST), 46341)
	var sim: DuelSim = _sim()
	_move(sim, SOUTH_EAST, InputFrame.NO_MOVE)
	assert_eq(_pos(sim, 0), Vector2i(340 * PX + 543, 1120 * PX + 543))
	_move(sim, SOUTH_EAST, InputFrame.NO_MOVE, CREEP)
	assert_eq(_pos(sim, 0), Vector2i(340 * PX + 543 + 235, 1120 * PX + 543 + 235))


func test_no_move_stands_still_and_facing_follows_aim() -> void:
	var sim: DuelSim = _sim()
	var inputs: Array[InputFrame] = [
		InputFrame.make(InputFrame.NO_MOVE, 77, 0), InputFrame.make(InputFrame.NO_MOVE, 200, 0)
	]
	sim.tick(inputs)
	assert_eq(_pos(sim, 0), Vector2i(340, 1120) * PX)
	assert_eq(sim.players[0].facing, 77)
	assert_eq(sim.players[1].facing, 200)


func test_walls_clamp_to_one_radius() -> void:
	var sim: DuelSim = _sim()
	_move(sim, SOUTH, NORTH, 0, 100)
	assert_eq(_pos(sim, 0), Vector2i(340 * PX, 1200 * PX - R))
	assert_eq(_pos(sim, 1), Vector2i(340 * PX, R))


func test_side_walls_clamp_to_one_radius() -> void:
	var sim: DuelSim = _sim()
	_move(sim, EAST, WEST, 0, 120)
	assert_eq(_pos(sim, 0), Vector2i(680 * PX - R, 1120 * PX))
	assert_eq(_pos(sim, 1), Vector2i(R, 80 * PX))


func test_face_contact_pushes_exactly_to_one_radius() -> void:
	# each face of R1, approached 100 sub-px outside R; a step of 768 lands 2916 from the face
	var cases: Array[Array] = [
		[Vector2i(340 * PX, 400 * PX - R - 100), SOUTH, Vector2i(340 * PX, 400 * PX - R)],
		[Vector2i(340 * PX, 480 * PX + R + 100), NORTH, Vector2i(340 * PX, 480 * PX + R)],
		[Vector2i(250 * PX - R - 100, 440 * PX), EAST, Vector2i(250 * PX - R, 440 * PX)],
		[Vector2i(430 * PX + R + 100, 440 * PX), WEST, Vector2i(430 * PX + R, 440 * PX)],
	]
	for c: Array in cases:
		var sim: DuelSim = _sim()
		var start: Vector2i = c[0]
		_place(sim, start.x, start.y)
		_move(sim, c[1], InputFrame.NO_MOVE)
		assert_eq(_pos(sim, 0), c[2], "moving %d" % c[1])


func test_running_into_a_face_stops_there() -> void:
	var sim: DuelSim = _sim()
	_move(sim, InputFrame.NO_MOVE, SOUTH, 0, 200)
	assert_eq(_pos(sim, 1), Vector2i(340 * PX, 400 * PX - R))


func test_corner_contact_pushes_along_the_corner_vector() -> void:
	# step (543, 543) from offset (-2600, -2600) lands at (-2057, -2057) from R1's corner, inside R;
	# the push rescales that to length R: 3584 / sqrt(2) = 2534.3, truncated to 2534
	var sim: DuelSim = _sim()
	_place(sim, 250 * PX - 2600, 400 * PX - 2600)
	_move(sim, SOUTH_EAST, InputFrame.NO_MOVE)
	assert_eq(_pos(sim, 0), Vector2i(250 * PX - 2534, 400 * PX - 2534))


func test_landing_inside_an_obstacle_restores_the_previous_position() -> void:
	# unreachable at these speeds (a step is shorter than R); the rule is mirror-symmetric
	var sim: DuelSim = _sim()
	_place(sim, 340 * PX, 400 * PX - 768)
	_move(sim, SOUTH, InputFrame.NO_MOVE)
	assert_eq(_pos(sim, 0), Vector2i(340 * PX, 400 * PX - 768))


func _mirror_move(d: int) -> int:
	if d == InputFrame.NO_MOVE:
		return d
	return posmod(d + WEST, Tuning.AIM_DIRECTIONS)


func _clearance_squared(geometry: ArenaGeometry, p: Vector2i) -> int:
	var best: int = -1
	for k: int in geometry.rect_count():
		var r: Rect2i = geometry.rect(k)
		var c: Vector2i = p.clamp(r.position, r.end)
		var d: int = (p - c).length_squared()
		if best < 0 or d < best:
			best = d
	return best


func test_mirrored_inputs_give_mirrored_positions_every_frame() -> void:
	var sim: DuelSim = _sim()
	var size: Vector2i = Vector2i(sim.arena.width, sim.arena.height)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2024
	var blocked_frames: int = 0
	var asymmetric_frames: int = 0
	var too_close_frames: int = 0
	var move: int = InputFrame.NO_MOVE
	var buttons: int = 0
	for i: int in 3000:
		if i % 25 == 0:
			move = rng.randi_range(-1, Tuning.AIM_DIRECTIONS - 1)
			buttons = CREEP if rng.randi_range(0, 3) == 0 else 0
		var aim: int = rng.randi_range(0, Tuning.AIM_DIRECTIONS - 1)
		var before: Vector2i = _pos(sim, 0)
		var inputs: Array[InputFrame] = [
			InputFrame.make(move, aim, buttons),
			InputFrame.make(_mirror_move(move), _mirror_move(aim), buttons),
		]
		sim.tick(inputs)
		if move != InputFrame.NO_MOVE:
			var speed: int = Tuning.CREEP_SPEED_SUBPX if buttons else Tuning.RUN_SPEED_SUBPX
			var step: Vector2i = FixedMath.dir_vector(move) * speed / FixedMath.ONE
			if _pos(sim, 0) - before != step:
				blocked_frames += 1
		if _pos(sim, 1) != size - _pos(sim, 0):
			asymmetric_frames += 1
		if sim.players[1].facing != _mirror_move(sim.players[0].facing):
			asymmetric_frames += 1
		if _clearance_squared(sim.arena, _pos(sim, 0)) < (R - 2) * (R - 2):
			too_close_frames += 1
	assert_eq(asymmetric_frames, 0)
	assert_eq(too_close_frames, 0, "never deeper than 2 sub-px inside the radius")
	assert_gt(blocked_frames, 100, "the run really hit walls and obstacles")


func test_save_tick_load_retick_matches() -> void:
	var a: DuelSim = _sim()
	_move(a, SOUTH_EAST, WEST, 0, 30)
	var saved: PackedInt64Array = a.save_state()
	_move(a, NORTH, SOUTH, CREEP, 30)
	var after: PackedInt64Array = a.save_state()
	assert_true(a.load_state(saved))
	_move(a, NORTH, SOUTH, CREEP, 30)
	assert_eq(a.save_state(), after)
