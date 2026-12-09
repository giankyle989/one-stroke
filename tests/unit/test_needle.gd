extends GutTest
## Ink Needle (P1.12) with its 6-frame press buffer (ADR 0008). A is slot 0, B slot 1. Sub-px:
## 256 per px; half-step 2432 (9.5 px); spawn 20 px ahead; hit radius 17 px; range 560 px.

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


func test_speed_is_even_and_the_pool_has_four_slots() -> void:
	assert_eq(Tuning.NEEDLE_SPEED_SUBPX % Tuning.NEEDLE_HALF_STEPS, 0, "whole sub-px half-steps")
	assert_eq(_sim().needles.size(), 4)


func test_cast_spawn_and_first_flight_tick() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(sim, NEEDLE)
	assert_eq(sim.players[0].action, CAST)
	assert_eq(sim.players[0].ink, 600, "regen capped at 900, then 1 Ink spent")
	_until(sim, 12)
	assert_eq(sim.players[0].action_frame, 11)
	assert_eq(_active(sim), 0)
	_until(sim, 13)  # N+12
	assert_eq(sim.players[0].action, NEEDLE_RECOVERY)
	var n: Needle = sim.needles[0]
	assert_true(n.active)
	assert_eq(n.owner, 0)
	assert_eq(Vector2i(n.half_vx, n.half_vy), Vector2i(0, -2432))
	assert_eq(Vector2i(n.x, n.y), Vector2i(87040, 1000 * PX - 5120 - 4864), "spawned and moved")
	assert_eq(n.travelled, 4864)
	assert_eq(Vector2i(n.origin_x, n.origin_y), Vector2i(340, 1000) * PX)


func test_hits_a_target_100_px_ahead_on_n_plus_15() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH, Vector2i(340, 900))
	_tick(sim, NEEDLE)
	_until(sim, 15)
	assert_false(sim.players[1].dead)
	_until(sim, 16)
	assert_true(sim.players[1].dead)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_0_WINS)
	assert_false(sim.needles[0].active)
	assert_eq(sim.needles[0].x, 0, "a dead slot is zeroed")


func test_obstacle_stops_it() -> void:
	# north from y 1000 into R2 (y 720..800): half-step 19 lands strictly inside, on tick N+21
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(sim, NEEDLE)
	_until(sim, 21)
	assert_eq(_active(sim), 1)
	_until(sim, 22)
	assert_eq(_active(sim), 0)


func test_range_ends_it() -> void:
	# east along the open row y = 1100: dies on half-step 59 (travelled 143488 > 143360), tick N+41
	var sim: DuelSim = _duel(Vector2i(40, 1100), EAST)
	_tick(sim, NEEDLE)
	_until(sim, 41)
	assert_eq(_active(sim), 1)
	assert_eq(sim.needles[0].travelled, 58 * 2432)
	_until(sim, 42)
	assert_eq(_active(sim), 0)


func test_the_arena_edge_ends_it() -> void:
	# spawn at x 620 px; half-step 7 passes x 680 px, on tick N+15
	var sim: DuelSim = _duel(Vector2i(600, 1100), EAST)
	_tick(sim, NEEDLE)
	_until(sim, 15)
	assert_eq(_active(sim), 1)
	_until(sim, 16)
	assert_eq(_active(sim), 0)


func test_diagonal_half_step_truncates_once() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), SOUTH_EAST)
	_tick(sim, NEEDLE)
	_until(sim, 13)
	var n: Needle = sim.needles[0]
	assert_eq(Vector2i(n.half_vx, n.half_vy), Vector2i(1719, 1719), "46341 * 2432 / 65536")
	assert_eq(Vector2i(n.x, n.y), Vector2i(87040 + 3620 + 3438, 256000 + 3620 + 3438))


func test_needles_trade() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH, Vector2i(340, 900))
	_tick(sim, NEEDLE, NEEDLE)
	_until(sim, 16)
	assert_eq(sim.outcome, DuelSim.Outcome.TRADE)


func test_mirrored_needles_fly_mirrored() -> void:
	var sim: DuelSim = _sim()
	var size: Vector2i = Vector2i(680, 1200) * PX
	_put(sim.players[0], Vector2i(200, 650), NORTH)
	_put(sim.players[1], Vector2i(480, 550), SOUTH)
	_tick(sim, NEEDLE, NEEDLE)
	var mismatches: int = 0
	for k: int in 40:
		_tick(sim, 0)
		var a_needle: Needle = null
		var b_needle: Needle = null
		for n: Needle in sim.needles:
			if n.active and n.owner == 0:
				a_needle = n
			elif n.active and n.owner == 1:
				b_needle = n
		if (a_needle == null) != (b_needle == null):
			mismatches += 1
		elif (
			a_needle != null
			and Vector2i(b_needle.x, b_needle.y) != size - Vector2i(a_needle.x, a_needle.y)
		):
			mismatches += 1
	assert_eq(mismatches, 0)


func test_a_full_pool_spawns_nothing_but_the_ink_is_spent() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(sim, NEEDLE)
	_until(sim, 12)
	for n: Needle in sim.needles:
		n.active = true
		n.owner = 1
		n.x = 600 * PX
		n.y = 1100 * PX
	_until(sim, 13)
	for n: Needle in sim.needles:
		assert_eq(n.owner, 1)
	assert_eq(sim.players[0].action, NEEDLE_RECOVERY)
	assert_eq(sim.players[0].ink, 600 + 12 * 2)


func test_mid_flight_state_round_trips_and_rolls_back() -> void:
	var sim: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(sim, NEEDLE)
	_until(sim, 15)
	var saved: PackedInt64Array = sim.save_state()
	var other: DuelSim = _sim()
	assert_true(other.load_state(saved))
	assert_eq(other.save_state(), saved)
	_until(sim, 20)
	_until(other, 20)
	assert_eq(other.save_state(), sim.save_state())

	var straight: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(straight, 0)
	_tick(straight, 0)
	_tick(straight, NEEDLE)
	_until(straight, 30)
	var rolled: DuelSim = _duel(Vector2i(340, 1000), NORTH)
	_tick(rolled, 0)
	_tick(rolled, 0)
	var snapshot: PackedInt64Array = rolled.save_state()
	_until(rolled, 2 + Tuning.MAX_ROLLBACK_FRAMES)  # predicted: no press
	assert_true(rolled.load_state(snapshot))
	_tick(rolled, NEEDLE)
	_until(rolled, 30)
	assert_eq(rolled.save_state(), straight.save_state())


func test_a_pending_target_is_ignored_and_the_needle_flies_on() -> void:
	var sim: DuelSim = _sim()
	var b: Vector2i = Vector2i(sim.players[1].pos_x, sim.players[1].pos_y)
	_place(sim, 0, 0, b, Vector2i.ZERO)
	_place(sim, 1, 0, b, Vector2i.ZERO)
	_tick(sim, 0)
	assert_eq(sim.outcome, DuelSim.Outcome.SLOT_0_WINS)
	assert_false(sim.needles[0].active)
	assert_true(sim.needles[1].active)


func test_the_hit_radius_is_strict() -> void:
	var miss: DuelSim = _sim()
	var b: Vector2i = Vector2i(miss.players[1].pos_x, miss.players[1].pos_y)
	_place(miss, 0, 0, b + Vector2i(4352, 2432), Vector2i(0, -2432))
	_tick(miss, 0)
	assert_true(miss.needles[0].active, "passes at exactly 17 px")
	assert_false(miss.players[1].dead)
	var hit: DuelSim = _sim()
	_place(hit, 0, 0, b + Vector2i(4351, 2432), Vector2i(0, -2432))
	_tick(hit, 0)
	assert_true(hit.players[1].dead)


func test_wall_and_obstacle_edges_do_not_stop_it() -> void:
	var sim: DuelSim = _sim()
	_place(sim, 0, 0, Vector2i(680, 1100) * PX, Vector2i.ZERO)
	_place(sim, 1, 0, Vector2i(250, 760) * PX, Vector2i.ZERO)  # R2's left edge
	_tick(sim, 0)
	assert_true(sim.needles[0].active, "x == W is inside")
	assert_true(sim.needles[1].active, "an obstacle edge is not inside")


func test_a_decided_duel_freezes_needles_and_the_buffer() -> void:
	var sim: DuelSim = _sim()
	var n: Needle = _place(sim, 0, 0, Vector2i(340, 1100) * PX, Vector2i(2432, 0))
	sim.outcome = DuelSim.Outcome.SLOT_0_WINS
	_tick(sim, NEEDLE)
	assert_eq(Vector2i(n.x, n.y), Vector2i(340, 1100) * PX)
	assert_eq(n.travelled, 0)
	assert_eq(sim.players[0].needle_buffer, 0)
