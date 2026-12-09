extends GutTest
## Ink pool (P1.9): sub-units, continuous regen, whole-Ink spend, refund, Barrier drain.

const GROVE: String = "res://data/arenas/bamboo_grove.tres"
const UNIT: int = Tuning.INK_SUBUNITS
const FULL: int = Tuning.INK_MAX * Tuning.INK_SUBUNITS


func _sim() -> DuelSim:
	return DuelSim.new(ArenaGeometry.from_data(load(GROVE) as ArenaData))


func _idle(sim: DuelSim, frames: int) -> void:
	for i: int in frames:
		assert_true(sim.tick([InputFrame.idle(), InputFrame.idle()]))


func _player(ink: int) -> PlayerState:
	var p: PlayerState = PlayerState.new()
	p.ink = ink
	return p


func test_sub_units() -> void:
	assert_eq(UNIT, 300)
	assert_eq(FULL, 900)
	assert_eq(UNIT / Tuning.INK_REGEN_FRAMES, 2, "regen per frame")
	assert_eq(UNIT / Tuning.BARRIER_INK_DRAIN_FRAMES, 5, "Barrier drain per frame")


func test_players_start_full() -> void:
	var sim: DuelSim = _sim()
	assert_eq(sim.players[0].ink, FULL)
	assert_eq(sim.players[1].ink, FULL)


func test_regen_is_one_ink_per_150_frames_and_caps() -> void:
	var sim: DuelSim = _sim()
	sim.players[0].ink = 0
	sim.players[1].ink = FULL - 1
	_idle(sim, 1)
	assert_eq(sim.players[0].ink, 2)
	assert_eq(sim.players[1].ink, FULL, "capped")
	_idle(sim, 149)
	assert_eq(sim.players[0].ink, UNIT, "1 Ink after 150 frames")
	_idle(sim, 300)
	assert_eq(sim.players[0].ink, FULL, "full after 450 frames")
	_idle(sim, 10)
	assert_eq(sim.players[0].ink, FULL)


func test_spend_needs_whole_ink() -> void:
	var p: PlayerState = _player(UNIT - 1)
	assert_false(Ink.try_spend(p, 1))
	assert_eq(p.ink, UNIT - 1, "unchanged")
	p.ink = UNIT
	assert_true(Ink.try_spend(p, 1))
	assert_eq(p.ink, 0)
	p.ink = UNIT * 2 + 7
	assert_true(Ink.try_spend(p, 2))
	assert_eq(p.ink, 7, "fraction kept")
	assert_false(Ink.try_spend(p, 1))


func test_spend_on_the_frame_ink_reaches_one() -> void:
	# regen runs first in a tick, so the frame that reaches 300 can already spend
	var p: PlayerState = _player(UNIT - 2)
	Ink.regen(p)
	assert_true(Ink.try_spend(p, 1))


func test_refund_caps_and_loses_the_excess() -> void:
	var p: PlayerState = _player(750)
	Ink.refund(p, 1)
	assert_eq(p.ink, FULL)
	p.ink = 0
	Ink.refund(p, 1)
	assert_eq(p.ink, UNIT)


func test_drain() -> void:
	var p: PlayerState = _player(FULL)
	assert_true(Ink.drain(p))
	assert_eq(p.ink, FULL - 5)
	p.ink = 6
	assert_true(Ink.drain(p))
	assert_eq(p.ink, 1)
	p.ink = 5
	assert_false(Ink.drain(p), "reaching exactly 0 ends the Barrier")
	assert_eq(p.ink, 0)
	p.ink = 3
	assert_false(Ink.drain(p))
	assert_eq(p.ink, 0, "clamped")


func test_full_barrier_lasts_300_frames_with_regen() -> void:
	var p: PlayerState = _player(FULL)
	var frames: int = 0
	var holding: bool = true
	while holding:
		frames += 1
		Ink.regen(p)
		holding = Ink.drain(p)
		if frames == 1:
			assert_eq(p.ink, FULL - 5, "regen is capped on the first frame")
	assert_eq(frames, 300)
	assert_eq(p.ink, 0)


func test_ink_is_saved_and_hashed() -> void:
	var sim: DuelSim = _sim()
	sim.players[1].ink = 123
	var saved: PackedInt64Array = sim.save_state()
	var other: DuelSim = _sim()
	assert_ne(other.checksum(), sim.checksum())
	assert_true(other.load_state(saved))
	assert_eq(other.players[1].ink, 123)
	_idle(other, 1)
	assert_eq(other.players[1].ink, 125, "regen continues from the loaded value")


func _empty_sim() -> DuelSim:
	var sim: DuelSim = _sim()
	for p: PlayerState in sim.players:
		p.ink = 0
	return sim


func _run(sim: DuelSim, seed_value: int, from: int, to: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in to:
		var inputs: Array[InputFrame] = [
			InputFrame.from_packed(rng.randi()), InputFrame.from_packed(rng.randi())
		]
		if i >= from:
			sim.tick(inputs)


func test_rollback_resimulates_regen_below_full() -> void:
	var straight: DuelSim = _empty_sim()
	_run(straight, 3, 0, 100)
	assert_eq(straight.players[0].ink, 200)
	assert_eq(straight.players[1].ink, 200)
	for depth: int in [1, Tuning.MAX_ROLLBACK_FRAMES, 20]:
		var rolled: DuelSim = _empty_sim()
		_run(rolled, 3, 0, 50)
		var snapshot: PackedInt64Array = rolled.save_state()
		_run(rolled, 99, 50, 50 + depth)
		assert_true(rolled.load_state(snapshot))
		_run(rolled, 3, 50, 100)
		assert_eq(rolled.save_state(), straight.save_state(), "depth %d" % depth)
