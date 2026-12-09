extends GutTest
## Heavy Stroke (P1.11): charge counted from the press, release on 29/30, forced at 90, slow move
## while charging, 4-tick growing lane, 30 f recovery. A is slot 0 at (340, 1000) facing north.

const GROVE: String = "res://data/arenas/bamboo_grove.tres"
const STRIKE: int = 1 << InputFrame.ButtonBit.STRIKE
const CREEP: int = 1 << InputFrame.ButtonBit.CREEP
const NORTH: int = Tuning.AIM_DIRECTIONS * 3 / 4
const SOUTH: int = Tuning.AIM_DIRECTIONS / 4
const EAST: int = 0
const PX: int = Tuning.SUBPX_PER_PX
const A_POS: Vector2i = Vector2i(340, 1000)
const NO_MOVE: int = InputFrame.NO_MOVE
const WINDUP: int = PlayerState.Action.WINDUP
const LIVE: int = PlayerState.Action.STRIKE
const CHARGE: int = PlayerState.Action.CHARGE
const HEAVY: int = PlayerState.Action.HEAVY
const HEAVY_RECOVERY: int = PlayerState.Action.HEAVY_RECOVERY
const IDLE: int = PlayerState.Action.IDLE


func _sim() -> DuelSim:
	return DuelSim.new(ArenaGeometry.from_data(load(GROVE) as ArenaData))


## A at A_POS facing north, B at A_POS + offset (px) facing south.
func _duel(b_offset: Vector2i) -> DuelSim:
	var sim: DuelSim = _sim()
	_put(sim.players[0], A_POS, NORTH)
	_put(sim.players[1], A_POS + b_offset, SOUTH)
	return sim


func _put(p: PlayerState, pos_px: Vector2i, facing: int) -> void:
	p.pos_x = pos_px.x * PX
	p.pos_y = pos_px.y * PX
	p.facing = facing


func _tick(sim: DuelSim, a_buttons: int, a_move: int = NO_MOVE, b_buttons: int = 0) -> void:
	var inputs: Array[InputFrame] = [
		InputFrame.make(a_move, sim.players[0].facing, a_buttons),
		InputFrame.make(NO_MOVE, sim.players[1].facing, b_buttons),
	]
	assert_true(sim.tick(inputs))


## A presses on tick 1 and holds through tick `last_held`; returns after that tick.
func _hold(sim: DuelSim, last_held: int) -> void:
	for i: int in last_held:
		_tick(sim, STRIKE)


func _pos(p: PlayerState) -> Vector2i:
	return Vector2i(p.pos_x, p.pos_y)


func test_charge_starts_at_the_end_of_the_windup_and_counts_from_the_press() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -300))
	_hold(sim, 8)
	assert_eq(sim.players[0].action, WINDUP)
	_tick(sim, STRIKE)  # tick 9 = N+8
	assert_eq(sim.players[0].action, CHARGE)
	assert_eq(sim.players[0].action_frame, 8)
	_hold(sim, 22)  # through tick 31 = N+30
	assert_eq(sim.players[0].action_frame, 30)


func test_release_before_30_strikes_and_at_30_draws_the_heavy() -> void:
	var early: DuelSim = _duel(Vector2i(0, -300))
	_hold(early, 29)  # counter 28 on tick 29
	_tick(early, 0)  # tick 30 = N+29: counter 29, released
	assert_eq(early.players[0].action, LIVE, "a Strike, live on the release tick")
	var late: DuelSim = _duel(Vector2i(0, -300))
	_hold(late, 30)
	_tick(late, 0)  # tick 31 = N+30: counter 30
	assert_eq(late.players[0].action, HEAVY)
	assert_eq(late.players[0].action_frame, 0)


func test_held_to_90_forces_the_heavy_and_no_new_windup_follows() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -300))
	_hold(sim, 90)
	assert_eq(sim.players[0].action, CHARGE, "tick 90 = N+89")
	_tick(sim, STRIKE)  # tick 91 = N+90, still held
	assert_eq(sim.players[0].action, HEAVY)
	_hold(sim, 40)  # still held through recovery and beyond
	assert_eq(sim.players[0].action, IDLE, "a held button is not a new press")


func test_heavy_and_recovery_timeline() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -300))
	_hold(sim, 30)
	var seen: Array[int] = []
	_tick(sim, 0)  # release tick R
	seen.append(sim.players[0].action)
	for k: int in 34:
		_tick(sim, 0)
		seen.append(sim.players[0].action)
	var expected: Array[int] = [HEAVY, HEAVY, HEAVY, HEAVY]
	for k: int in 30:
		expected.append(HEAVY_RECOVERY)
	expected.append(IDLE)
	assert_eq(seen, expected, "R..R+3 heavy, R+4..R+33 recovery, idle at R+34")


## A charges to 30 and releases; B at `offset` (px). Ticks after the release until B dies, or -1.
func _heavy_kill_tick(offset: Vector2i) -> int:
	var sim: DuelSim = _duel(offset)
	_hold(sim, 30)
	for k: int in 6:
		_tick(sim, 0)
		if sim.players[1].dead:
			return k
	return -1


func test_lane_length_grows_over_the_four_live_ticks() -> void:
	# reach along the facing: 9600 * counter + 2150 sub-px: 8.4, 45.9, 83.4, 120.9 px
	assert_eq(_heavy_kill_tick(Vector2i(0, -45)), 1)
	assert_eq(_heavy_kill_tick(Vector2i(0, -46)), 2)
	assert_eq(_heavy_kill_tick(Vector2i(0, -83)), 2)
	assert_eq(_heavy_kill_tick(Vector2i(0, -84)), 3)
	assert_eq(_heavy_kill_tick(Vector2i(0, -120)), 3)
	assert_eq(_heavy_kill_tick(Vector2i(0, -121)), -1, "the full 150 px is never live")


func test_lane_width_and_back_edge() -> void:
	assert_eq(_heavy_kill_tick(Vector2i(32, -50)), 2, "half width 18 + R 14 = 32 px")
	assert_eq(_heavy_kill_tick(Vector2i(33, -50)), -1)
	assert_eq(_heavy_kill_tick(Vector2i(0, 14)), 0, "R behind the centre")
	assert_eq(_heavy_kill_tick(Vector2i(0, 15)), -1)


func test_charge_moves_slowly_even_when_creeping_and_turns() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -300))
	_hold(sim, 8)
	_tick(sim, STRIKE, EAST)  # tick 9: enters CHARGE, no move
	assert_eq(_pos(sim.players[0]), A_POS * PX)
	_tick(sim, STRIKE, EAST)
	assert_eq(_pos(sim.players[0]), A_POS * PX + Vector2i(307, 0))
	_tick(sim, STRIKE | CREEP, EAST)
	assert_eq(_pos(sim.players[0]), A_POS * PX + Vector2i(614, 0), "creep does not speed it up")
	var inputs: Array[InputFrame] = [
		InputFrame.make(NO_MOVE, SOUTH, STRIKE), InputFrame.make(NO_MOVE, SOUTH, 0)
	]
	sim.tick(inputs)
	assert_eq(sim.players[0].facing, SOUTH, "turns while charging")


func test_lane_origin_is_taken_before_the_release_tick_move() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -300))
	_hold(sim, 30)
	var before: Vector2i = _pos(sim.players[0])
	_tick(sim, 0, EAST)  # release while moving
	assert_eq(Vector2i(sim.players[0].origin_x, sim.players[0].origin_y), before)
	assert_eq(_pos(sim.players[0]), before + Vector2i(307, 0), "the slow move still applies")
	_tick(sim, 0, EAST)
	assert_eq(_pos(sim.players[0]), before + Vector2i(307, 0), "no move while drawing")


func test_a_strike_kills_a_charging_player() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	# B charges (held), A taps one tick later; A's Strike is live on tick 10, B never releases
	for k: int in range(1, 11):
		var a_buttons: int = STRIKE if k == 2 else 0
		_tick(sim, a_buttons, NO_MOVE, STRIKE)
	assert_eq(sim.players[1].action, CHARGE)
	assert_true(sim.players[1].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_0_WINS)


func test_mirrored_heavy_kills_slot_0() -> void:
	var sim: DuelSim = _sim()
	var size: Vector2i = Vector2i(680, 1200)
	_put(sim.players[1], size - A_POS, SOUTH)
	_put(sim.players[0], size - A_POS - Vector2i(20, -100), NORTH)
	for k: int in 30:
		_tick(sim, 0, NO_MOVE, STRIKE)
	for k: int in 4:
		_tick(sim, 0, NO_MOVE, 0)
	assert_true(sim.players[0].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_1_WINS)
	assert_eq(_heavy_kill_tick(Vector2i(20, -100)), 3, "same tick as the unmirrored duel")


func test_rollback_corrects_a_mispredicted_release() -> void:
	# truth: held to 30, released on tick 31 (HEAVY). Predictions: released early on tick 29 (a
	# Strike), or still held past the truth.
	var straight: DuelSim = _duel(Vector2i(0, -100))
	_hold(straight, 30)
	for k: int in 7:
		_tick(straight, 0)
	assert_true(straight.players[1].dead)

	var early: DuelSim = _duel(Vector2i(0, -100))
	_hold(early, 28)
	var snapshot: PackedInt64Array = early.save_state()
	for k: int in Tuning.MAX_ROLLBACK_FRAMES:
		_tick(early, 0)
	assert_true(early.load_state(snapshot))
	_hold(early, 2)
	for k: int in 7:
		_tick(early, 0)
	assert_eq(early.save_state(), straight.save_state(), "predicted an early release")

	var late: DuelSim = _duel(Vector2i(0, -100))
	_hold(late, 28)
	snapshot = late.save_state()
	_hold(late, Tuning.MAX_ROLLBACK_FRAMES)
	assert_true(late.load_state(snapshot))
	_hold(late, 2)
	for k: int in 7:
		_tick(late, 0)
	assert_eq(late.save_state(), straight.save_state(), "predicted a later release")


func test_no_turning_or_moving_in_heavy_or_its_recovery() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -50))
	_hold(sim, 30)
	_tick(sim, 0)  # R
	var at_release: Vector2i = _pos(sim.players[0])
	for k: int in 2:
		var inputs: Array[InputFrame] = [
			InputFrame.make(EAST, EAST, 0), InputFrame.make(NO_MOVE, SOUTH, 0)
		]
		sim.tick(inputs)
	assert_eq(sim.players[0].facing, NORTH, "aim ignored while drawing")
	assert_true(sim.players[1].dead, "the lane kept pointing north: B dies on R+2")

	var lone: DuelSim = _duel(Vector2i(0, -300))
	_hold(lone, 30)
	_tick(lone, 0)
	var start: Vector2i = _pos(lone.players[0])
	for k: int in 34:
		_tick(lone, 0, EAST)
	assert_eq(lone.players[0].action, IDLE, "idle at the end of R+34")
	assert_eq(_pos(lone.players[0]), start, "no move through R+34")


func test_obstacles_do_not_block_the_lane() -> void:
	# R5 (x 300..380, y 560..640) lies between A and B
	var sim: DuelSim = _sim()
	_put(sim.players[0], Vector2i(280, 600), EAST)
	_put(sim.players[1], Vector2i(396, 600), SOUTH)
	_hold(sim, 30)
	for k: int in 4:
		_tick(sim, 0)
	assert_true(sim.players[1].dead, "along 116 px <= 120.9 on R+3")


func test_early_release_strike_hits_on_the_release_tick() -> void:
	var sim: DuelSim = _duel(Vector2i(0, -70))
	_hold(sim, 29)
	assert_false(sim.players[1].dead)
	_tick(sim, 0)  # tick 30, counter 29
	assert_true(sim.players[1].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_0_WINS)


func test_heavy_and_strike_on_the_same_tick_trade() -> void:
	# A releases on tick 31 (R); its lane reaches 60 px on R+2 = tick 33. B taps on tick 25, live
	# on tick 33.
	var sim: DuelSim = _duel(Vector2i(0, -60))
	for k: int in range(1, 31):
		_tick(sim, STRIKE, NO_MOVE, STRIKE if k == 25 else 0)
	for k: int in range(31, 34):
		_tick(sim, 0)
	assert_true(sim.players[0].dead)
	assert_true(sim.players[1].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.TRADE)
