extends GutTest
## Strike (P1.10): press edge, 8 f windup, 3 live frames, 20 f recovery, 76 px range, 90-degree
## arc (edge inclusive), 21 px point blank, kill, same-frame trade. A is slot 0, B is slot 1.

const GROVE: String = "res://data/arenas/bamboo_grove.tres"
const STRIKE: int = 1 << InputFrame.ButtonBit.STRIKE
const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4
const EAST: int = 0
const PX: int = Tuning.SUBPX_PER_PX
const A_POS: Vector2i = Vector2i(340, 1000)
const IDLE: int = PlayerState.Action.IDLE
const WINDUP: int = PlayerState.Action.WINDUP
const LIVE: int = PlayerState.Action.STRIKE
const RECOVERY: int = PlayerState.Action.RECOVERY


func _sim() -> DuelSim:
	return DuelSim.new(ArenaGeometry.from_data(load(GROVE) as ArenaData))


## A at A_POS facing north; B at A_POS + offset (px) facing south.
func _duel(b_offset: Vector2i) -> DuelSim:
	var sim: DuelSim = _sim()
	_put(sim.players[0], A_POS, NORTH)
	_put(sim.players[1], A_POS + b_offset, SOUTH)
	return sim


func _put(p: PlayerState, pos_px: Vector2i, facing: int) -> void:
	p.pos_x = pos_px.x * PX
	p.pos_y = pos_px.y * PX
	p.facing = facing


func _tick(sim: DuelSim, a_buttons: int, b_buttons: int, a_move: int = InputFrame.NO_MOVE) -> void:
	var a_aim: int = sim.players[0].facing
	var b_aim: int = sim.players[1].facing
	var inputs: Array[InputFrame] = [
		InputFrame.make(a_move, a_aim, a_buttons),
		InputFrame.make(InputFrame.NO_MOVE, b_aim, b_buttons)
	]
	assert_true(sim.tick(inputs))


## A taps on the first tick; returns after `ticks` ticks in all.
func _a_taps(sim: DuelSim, ticks: int) -> void:
	_tick(sim, STRIKE, 0)
	for i: int in ticks - 1:
		_tick(sim, 0, 0)


func test_half_arc_is_32_directions_and_trig_is_antisymmetric() -> void:
	assert_eq(Tuning.AIM_DIRECTIONS * Tuning.STRIKE_ARC_DEGREES % 720, 0)
	assert_eq(Strike.half_arc(), 32)
	var half_turn: int = Tuning.AIM_DIRECTIONS / 2
	for d: int in Tuning.AIM_DIRECTIONS:
		assert_eq(FixedMath.cos_dir(d + half_turn), -FixedMath.cos_dir(d), "cos %d" % d)
		assert_eq(FixedMath.sin_dir(d + half_turn), -FixedMath.sin_dir(d), "sin %d" % d)


func test_timeline_without_a_target() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -200))
	var expected: Array[int] = []
	for k: int in range(1, 33):
		if k <= 8:
			expected.append(WINDUP)
		elif k <= 11:
			expected.append(LIVE)
		elif k <= 31:
			expected.append(RECOVERY)
		else:
			expected.append(IDLE)
	var seen: Array[int] = []
	_tick(sim, STRIKE, 0)
	seen.append(sim.players[0].action)
	for k: int in range(2, 33):
		_tick(sim, 0, 0)
		seen.append(sim.players[0].action)
	assert_eq(seen, expected)


func test_hit_lands_on_the_ninth_tick() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	_a_taps(sim, 8)
	assert_false(sim.players[1].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.NONE)
	_tick(sim, 0, 0)
	assert_true(sim.players[1].dead)
	assert_false(sim.players[0].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_0_WINS)
	assert_true(sim.players[0].hit_done)


func test_press_during_recovery_is_lost_and_a_new_edge_strikes() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -200))
	_a_taps(sim, 30)
	_tick(sim, STRIKE, 0)  # tick 31, recovering
	_tick(sim, STRIKE, 0)  # tick 32, becomes idle
	_tick(sim, STRIKE, 0)  # tick 33, still held: no new edge
	assert_eq(sim.players[0].action, IDLE)
	_tick(sim, 0, 0)
	_tick(sim, STRIKE, 0)
	assert_eq(sim.players[0].action, WINDUP)


func test_press_tick_turns_but_does_not_move_and_windup_is_frozen() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -200))
	var inputs: Array[InputFrame] = [
		InputFrame.make(EAST, EAST, STRIKE), InputFrame.make(InputFrame.NO_MOVE, SOUTH, 0)
	]
	sim.tick(inputs)
	assert_eq(sim.players[0].facing, EAST, "turns on the press tick")
	assert_eq(Vector2i(sim.players[0].pos_x, sim.players[0].pos_y), A_POS * PX, "does not move")
	inputs = [InputFrame.make(SOUTH, NORTH, 0), InputFrame.make(InputFrame.NO_MOVE, SOUTH, 0)]
	sim.tick(inputs)
	assert_eq(sim.players[0].facing, EAST, "no turning in windup")
	assert_eq(Vector2i(sim.players[0].pos_x, sim.players[0].pos_y), A_POS * PX, "no moving")


func test_range_is_76_px() -> void:
	var hit: DuelSim = _duel(Vector2i(0, -76))
	_a_taps(hit, 9)
	assert_true(hit.players[1].dead)
	var miss: DuelSim = _duel(Vector2i(0, -77))
	_a_taps(miss, 12)
	assert_false(miss.players[1].dead)
	assert_eq(miss.outcome, DuelSim.Outcome.NONE)


func test_arc_edge_is_inclusive() -> void:
	var edge: DuelSim = _duel(Vector2i(-50, -50))
	_a_taps(edge, 9)
	assert_true(edge.players[1].dead, "exactly 45 degrees")
	var outside: DuelSim = _duel(Vector2i(-51, -49))
	_a_taps(outside, 12)
	assert_false(outside.players[1].dead, "45.8 degrees")


func test_point_blank_hits_behind() -> void:
	var hit: DuelSim = _duel(Vector2i(0, 20))
	_a_taps(hit, 9)
	assert_true(hit.players[1].dead, "20 px behind")
	var miss: DuelSim = _duel(Vector2i(0, 21))
	_a_taps(miss, 12)
	assert_false(miss.players[1].dead, "21 px behind")


func test_same_frame_hits_trade() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	_tick(sim, STRIKE, STRIKE)
	for i: int in 8:
		_tick(sim, 0, 0)
	assert_true(sim.players[0].dead)
	assert_true(sim.players[1].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.TRADE)


func test_earlier_strike_wins_for_either_slot() -> void:
	var a_first: DuelSim = _duel(Vector2i(0, -70))
	_tick(a_first, STRIKE, 0)
	_tick(a_first, 0, STRIKE)
	for i: int in 7:
		_tick(a_first, 0, 0)
	assert_eq(a_first.outcome, DuelSim.Outcome.SLOT_0_WINS)
	assert_false(a_first.players[0].dead)

	var b_first: DuelSim = _duel(Vector2i(0, -70))
	_tick(b_first, 0, STRIKE)
	_tick(b_first, STRIKE, 0)
	for i: int in 7:
		_tick(b_first, 0, 0)
	assert_eq(b_first.outcome, DuelSim.Outcome.SLOT_1_WINS)
	assert_false(b_first.players[1].dead)


func test_point_mirrored_duel_gives_the_mirrored_result() -> void:
	# B strikes A from A's mirrored setup: same timing, slots swapped
	var sim: DuelSim = _sim()
	var size: Vector2i = Vector2i(680, 1200)
	_put(sim.players[1], size - A_POS, SOUTH)
	_put(sim.players[0], size - A_POS - Vector2i(-50, -50), NORTH)
	_tick(sim, 0, STRIKE)
	for i: int in 8:
		_tick(sim, 0, 0)
	assert_true(sim.players[0].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_1_WINS)


func test_frozen_after_the_outcome() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	_a_taps(sim, 9)
	sim.players[1].ink = 0
	var a_before: Vector2i = Vector2i(sim.players[0].pos_x, sim.players[0].pos_y)
	var action_before: int = sim.players[0].action
	_tick(sim, STRIKE, 0, EAST)
	assert_eq(sim.frame, 10, "frames still count")
	assert_eq(Vector2i(sim.players[0].pos_x, sim.players[0].pos_y), a_before)
	assert_eq(sim.players[0].action, action_before)
	assert_eq(sim.players[1].ink, 0, "the dead do not regenerate")
	assert_eq(sim.players[0].held_buttons, STRIKE, "held level still tracked")


func test_rollback_across_a_hit() -> void:
	var straight: DuelSim = _duel(Vector2i(0, -70))
	_a_taps(straight, 12)
	var rolled: DuelSim = _duel(Vector2i(0, -70))
	_a_taps(rolled, 7)
	var snapshot: PackedInt64Array = rolled.save_state()
	_tick(rolled, STRIKE, STRIKE, EAST)
	_tick(rolled, STRIKE, STRIKE, EAST)
	assert_true(rolled.load_state(snapshot))
	for i: int in 5:
		_tick(rolled, 0, 0)
	assert_eq(rolled.save_state(), straight.save_state())
	assert_eq(rolled.outcome, DuelSim.Outcome.SLOT_0_WINS)


func _b_steps_in_after(a_ticks: int) -> DuelSim:
	var sim: DuelSim = _duel(Vector2i(0, -200))
	_a_taps(sim, a_ticks)
	_put(sim.players[1], A_POS + Vector2i(0, -70), SOUTH)
	_tick(sim, 0, 0)
	return sim


func test_live_window_ends_after_three_frames() -> void:
	var last_live: DuelSim = _b_steps_in_after(10)
	assert_true(last_live.players[1].dead, "tick N+10 is live")
	assert_eq(last_live.outcome, DuelSim.Outcome.SLOT_0_WINS)
	var recovering: DuelSim = _b_steps_in_after(11)
	assert_false(recovering.players[1].dead, "tick N+11 is recovery")
	assert_eq(recovering.outcome, DuelSim.Outcome.NONE)


func test_a_post_hit_state_round_trips() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	_a_taps(sim, 9)
	var saved: PackedInt64Array = sim.save_state()
	var other: DuelSim = _sim()
	assert_true(other.load_state(saved))
	assert_eq(other.save_state(), saved)
	assert_eq(other.outcome, DuelSim.Outcome.SLOT_0_WINS)
	assert_true(other.players[1].dead)
	assert_false(other.players[0].dead)
	assert_true(other.players[0].hit_done)
	assert_false(other.players[1].hit_done)
	assert_eq(other.players[0].action, LIVE)
	assert_eq(other.players[0].action_frame, 0)


func test_strike_costs_no_ink() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	sim.players[0].ink = 0
	_a_taps(sim, 9)
	assert_true(sim.players[1].dead)
	assert_eq(sim.players[0].ink, 9 * (Tuning.INK_SUBUNITS / Tuning.INK_REGEN_FRAMES))
