extends GutTest
## Ink Needle (P1.12): the cast, its recovery and the 6-frame press buffer (ADR 0008). A is
## slot 0, B slot 1. Sub-px: 256 per px.

const GROVE: String = "res://data/arenas/bamboo_grove.tres"
const STRIKE: int = 1 << InputFrame.ButtonBit.STRIKE
const NEEDLE: int = 1 << InputFrame.ButtonBit.NEEDLE
const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4
const EAST: int = 0
const SOUTH_EAST: int = Tuning.AIM_DIRECTIONS / 8
const PX: int = Tuning.SUBPX_PER_PX
const NO_MOVE: int = InputFrame.NO_MOVE
const IDLE: int = PlayerState.Action.IDLE
const WINDUP: int = PlayerState.Action.WINDUP
const CAST: int = PlayerState.Action.CAST
const NEEDLE_RECOVERY: int = PlayerState.Action.NEEDLE_RECOVERY


func _sim() -> DuelSim:
	return DuelSim.new(ArenaGeometry.from_data(load(GROVE) as ArenaData))


func _put(p: PlayerState, pos_px: Vector2i, facing: int) -> void:
	p.pos_x = pos_px.x * PX
	p.pos_y = pos_px.y * PX
	p.facing = facing


## A at `a` facing `a_facing`; B at `b` facing south.
func _duel(a: Vector2i, a_facing: int, b: Vector2i = Vector2i(340, 80)) -> DuelSim:
	var sim: DuelSim = _sim()
	_put(sim.players[0], a, a_facing)
	_put(sim.players[1], b, SOUTH)
	return sim


func _tick(sim: DuelSim, a_buttons: int, b_buttons: int = 0) -> void:
	var inputs: Array[InputFrame] = [
		InputFrame.make(NO_MOVE, sim.players[0].facing, a_buttons),
		InputFrame.make(NO_MOVE, sim.players[1].facing, b_buttons),
	]
	assert_true(sim.tick(inputs))


## Ticks with no buttons until `sim.frame` reaches `frame`.
func _until(sim: DuelSim, frame: int) -> void:
	while sim.frame < frame:
		_tick(sim, 0)


func _active(sim: DuelSim) -> int:
	var n: int = 0
	for needle: Needle in sim.needles:
		if needle.active:
			n += 1
	return n


func _inputs(a_move: int, a_aim: int, a_buttons: int) -> Array[InputFrame]:
	return [InputFrame.make(a_move, a_aim, a_buttons), InputFrame.make(NO_MOVE, SOUTH, 0)]


## Slot `k` in flight for `owner` at `pos` (sub-px) with half-step `half` (sub-px).
func _place(sim: DuelSim, k: int, owner: int, pos: Vector2i, half: Vector2i) -> Needle:
	var n: Needle = sim.needles[k]
	n.active = true
	n.owner = owner
	n.x = pos.x
	n.y = pos.y
	n.half_vx = half.x
	n.half_vy = half.y
	return n


func test_recovery_and_next_press() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(sim, NEEDLE)
	_until(sim, 22)
	assert_eq(sim.players[0].action, NEEDLE_RECOVERY)
	_until(sim, 23)  # N+22
	assert_eq(sim.players[0].action, IDLE)
	_tick(sim, NEEDLE)  # N+23
	assert_eq(sim.players[0].action, CAST)


func test_no_ink_no_cast_and_the_buffer_waits_for_ink() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	sim.players[0].ink = 297
	_tick(sim, NEEDLE)
	assert_eq(sim.players[0].action, IDLE, "299 after regen: not enough")
	_tick(sim, 0)
	assert_eq(sim.players[0].action, CAST, "301 on the next tick, still buffered")
	assert_eq(sim.players[0].ink, 1)


func test_a_299_pool_regens_to_cast_on_the_press_tick() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	sim.players[0].ink = 299
	_tick(sim, NEEDLE)
	assert_eq(sim.players[0].action, CAST)


func test_the_buffer_expires_after_six_ticks() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	sim.players[0].ink = 0
	_tick(sim, NEEDLE)
	_until(sim, 6)
	assert_eq(sim.players[0].needle_buffer, 0)
	sim.players[0].ink = 900
	_until(sim, 10)
	assert_eq(sim.players[0].action, IDLE)


func test_a_needle_tapped_in_strike_recovery_fires_when_free() -> void:
	# a tap on tick 1 recovers until the end of tick 32; tick 33 is the first free tick
	var in_time: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(in_time, STRIKE)
	_until(in_time, 27)
	_tick(in_time, NEEDLE)  # tick 28: window 28..33
	_until(in_time, 33)
	assert_eq(in_time.players[0].action, CAST)

	var too_early: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(too_early, STRIKE)
	_until(too_early, 26)
	_tick(too_early, NEEDLE)  # tick 27: window 27..32
	_until(too_early, 33)
	assert_eq(too_early.players[0].action, IDLE)


func test_strike_beats_needle_on_the_same_tick() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(sim, STRIKE | NEEDLE)
	assert_eq(sim.players[0].action, WINDUP)
	assert_eq(sim.players[0].ink, 900)


func test_the_press_turns_then_cast_and_recovery_hold_still() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	var start: Vector2i = Vector2i(sim.players[0].pos_x, sim.players[0].pos_y)
	assert_true(sim.tick(_inputs(NO_MOVE, EAST, NEEDLE)))
	assert_eq(sim.players[0].facing, EAST)
	for k: int in 11:
		assert_true(sim.tick(_inputs(NORTH, NORTH, 0)))
	assert_eq(sim.players[0].action, CAST)
	assert_true(sim.tick(_inputs(NORTH, NORTH, 0)))  # N+12: launch
	assert_eq(Vector2i(sim.needles[0].half_vx, sim.needles[0].half_vy), Vector2i(2432, 0))
	for k: int in 9:
		assert_true(sim.tick(_inputs(NORTH, NORTH, 0)))
	assert_eq(sim.players[0].action, NEEDLE_RECOVERY)
	assert_eq(sim.players[0].facing, EAST)
	assert_eq(Vector2i(sim.players[0].pos_x, sim.players[0].pos_y), start)


func test_a_waiting_buffer_survives_a_rollback() -> void:
	var straight: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	straight.players[0].ink = 297
	_tick(straight, NEEDLE)  # 299 after regen: waiting, buffer 5
	var snapshot: PackedInt64Array = straight.save_state()
	_until(straight, 6)
	var rolled: DuelSim = _sim()
	assert_true(rolled.load_state(snapshot))
	assert_eq(rolled.players[0].needle_buffer, 5)
	_until(rolled, 6)
	assert_eq(rolled.players[0].action, CAST)
	assert_eq(rolled.save_state(), straight.save_state())
