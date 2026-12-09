extends GutTest
## DuelSim skeleton: ticking, held buttons, save/load, checksum, determinism, rollback (ADR 0006).

const STRIKE: int = 1 << InputFrame.ButtonBit.STRIKE
const NEEDLE: int = 1 << InputFrame.ButtonBit.NEEDLE
const BUTTON_RANGE: int = 1 << InputFrame.BUTTON_BITS
const GROVE: String = "res://data/arenas/bamboo_grove.tres"


func _sim() -> DuelSim:
	return DuelSim.new(ArenaGeometry.from_data(load(GROVE) as ArenaData))


## Scripted inputs for both slots, seeded so every run is identical.
func _script(frames: int, seed_value: int) -> Array[PackedInt64Array]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[PackedInt64Array] = []
	for i: int in frames:
		var pair: PackedInt64Array = PackedInt64Array()
		for slot: int in DuelSim.PLAYER_COUNT:
			pair.append(rng.randi())
		out.append(pair)
	return out


func _inputs(pair: PackedInt64Array) -> Array[InputFrame]:
	return [InputFrame.from_packed(pair[0]), InputFrame.from_packed(pair[1])]


func _run(sim: DuelSim, script: Array[PackedInt64Array], from: int, to: int) -> void:
	for i: int in range(from, to):
		assert_true(sim.tick(_inputs(script[i])), "tick %d" % i)


func _held(buttons_a: int, buttons_b: int) -> Array[InputFrame]:
	return [
		InputFrame.make(InputFrame.NO_MOVE, 0, buttons_a),
		InputFrame.make(InputFrame.NO_MOVE, 0, buttons_b),
	]


func test_new_sim() -> void:
	var sim: DuelSim = _sim()
	assert_eq(sim.frame, 0)
	assert_eq(sim.players.size(), 2)
	for p: PlayerState in sim.players:
		assert_eq(p.held_buttons, 0)


func test_new_sim_checksum_is_pinned() -> void:
	# [version 6, arena, frame 0, outcome 0,
	#  (held, x, y, facing, ink, action, action_frame, hit_done, dead, origin_x, origin_y,
	#   needle_buffer) x 2, 4 empty needle slots x 9 fields]
	assert_eq(DuelSim.STATE_FORMAT_VERSION, 6)
	var expected: PackedInt64Array = [6, 4069552293, 0, 0]
	expected.append_array([0, 87040, 286720, 192, 900, 0, 0, 0, 0, 0, 0, 0])
	expected.append_array([0, 87040, 20480, 64, 900, 0, 0, 0, 0, 0, 0, 0])
	var empty_slots: PackedInt64Array = PackedInt64Array()
	empty_slots.resize(Tuning.NEEDLE_SLOTS * Needle.FIELD_COUNT)
	expected.append_array(empty_slots)
	assert_eq(_sim().save_state(), expected)
	assert_eq(_sim().checksum(), 2168897966)


func test_tick_advances_one_frame_and_stores_held_levels_by_slot() -> void:
	var sim: DuelSim = _sim()
	for i: int in 3:
		assert_true(sim.tick(_held(STRIKE, NEEDLE)))
		assert_eq(sim.frame, i + 1)
		assert_eq(sim.players[0].held_buttons, STRIKE, "slot 0 keeps its held level")
		assert_eq(sim.players[1].held_buttons, NEEDLE, "slot 1 keeps its held level")
	assert_true(sim.tick(_held(0, 0)))
	assert_eq(sim.players[0].held_buttons, 0)


func test_wrong_input_count_is_rejected() -> void:
	var sim: DuelSim = _sim()
	var one: Array[InputFrame] = [InputFrame.idle()]
	var three: Array[InputFrame] = [InputFrame.idle(), InputFrame.idle(), InputFrame.idle()]
	assert_false(sim.tick(one))
	assert_false(sim.tick(three))
	assert_eq(sim.frame, 0)


func test_null_input_is_rejected() -> void:
	var sim: DuelSim = _sim()
	var with_null: Array[InputFrame] = [InputFrame.idle(), null]
	assert_false(sim.tick(with_null))
	assert_eq(sim.frame, 0)


func test_save_load_round_trips_both_ways() -> void:
	var script: Array[PackedInt64Array] = _script(40, 7)
	var a: DuelSim = _sim()
	_run(a, script, 0, 40)
	var saved: PackedInt64Array = a.save_state()
	var b: DuelSim = _sim()
	assert_true(b.load_state(saved))
	assert_eq(b.save_state(), saved)
	assert_eq(b.checksum(), a.checksum())
	assert_eq(b.frame, 40)


func test_load_rejects_wrong_length_and_version() -> void:
	var sim: DuelSim = _sim()
	sim.tick(_held(STRIKE, 0))
	var before: PackedInt64Array = sim.save_state()
	var short: PackedInt64Array = before.duplicate()
	short.resize(before.size() - 1)
	assert_false(sim.load_state(short))
	var wrong_version: PackedInt64Array = before.duplicate()
	wrong_version[0] = DuelSim.STATE_FORMAT_VERSION + 1
	assert_false(sim.load_state(wrong_version))
	var long: PackedInt64Array = before.duplicate()
	long.append(0)
	assert_false(sim.load_state(long))
	var zero_filled: PackedInt64Array = PackedInt64Array()
	zero_filled.resize(before.size())
	assert_false(sim.load_state(zero_filled), "an unwritten ring slot has version 0")
	var other_arena: PackedInt64Array = before.duplicate()
	other_arena[1] += 1
	assert_false(sim.load_state(other_arena), "a state from another arena")
	assert_eq(sim.save_state(), before, "state unchanged after rejected loads")


func test_save_into_reuses_the_buffer() -> void:
	var sim: DuelSim = _sim()
	sim.tick(_held(STRIKE, NEEDLE))
	var buf: PackedInt64Array = PackedInt64Array()
	sim.save_into(buf)
	assert_eq(buf, sim.save_state())
	sim.tick(_held(0, STRIKE))
	sim.save_into(buf)
	assert_eq(buf, sim.save_state(), "same buffer overwritten in place")


func test_checksum_covers_every_element_of_the_state() -> void:
	var sim: DuelSim = _sim()
	_run(sim, _script(5, 11), 0, 5)
	var saved: PackedInt64Array = sim.save_state()
	var base: int = StateHash.of(saved)
	assert_eq(sim.checksum(), base)
	for i: int in saved.size():
		var changed: PackedInt64Array = saved.duplicate()
		changed[i] += 1
		assert_ne(StateHash.of(changed), base, "element %d" % i)


func test_twin_runs_match_every_frame() -> void:
	var script: Array[PackedInt64Array] = _script(300, 42)
	var a: DuelSim = _sim()
	var b: DuelSim = _sim()
	var mismatches: int = 0
	for i: int in 300:
		a.tick(_inputs(script[i]))
		b.tick(_inputs(script[i]))
		if a.checksum() != b.checksum():
			mismatches += 1
	assert_eq(mismatches, 0)


func test_slot_order_matters() -> void:
	var a: DuelSim = _sim()
	var b: DuelSim = _sim()
	a.tick(_held(STRIKE, 0))
	b.tick(_held(0, STRIKE))
	assert_ne(a.checksum(), b.checksum())


func test_rollback_and_resimulate_equals_straight_run() -> void:
	var truth: Array[PackedInt64Array] = _script(100, 3)
	var wrong: Array[PackedInt64Array] = _script(100, 99)
	var straight: DuelSim = _sim()
	_run(straight, truth, 0, 100)

	for depth: int in [1, Tuning.MAX_ROLLBACK_FRAMES, 20]:
		var rolled: DuelSim = _sim()
		_run(rolled, truth, 0, 50)
		var snapshot: PackedInt64Array = rolled.save_state()
		_run(rolled, wrong, 50, 50 + depth)
		var reference: DuelSim = _sim()
		_run(reference, truth, 0, 50 + depth)
		assert_ne(rolled.save_state(), reference.save_state(), "mispredicted, depth %d" % depth)
		assert_true(rolled.load_state(snapshot))
		_run(rolled, truth, 50, 100)
		assert_eq(rolled.save_state(), straight.save_state(), "after rollback, depth %d" % depth)


func test_tick_uses_the_wire_form_of_local_input() -> void:
	# A hand-built local frame with junk bits must simulate exactly as the peer, which only ever
	# sees the packed word, would simulate it; otherwise the peers desync.
	var junk: InputFrame = InputFrame.idle()
	junk.buttons = -1
	junk.move_dir = 300
	junk.aim = 9999
	var local: DuelSim = _sim()
	var remote: DuelSim = _sim()
	local.tick([junk, InputFrame.idle()])
	remote.tick([InputFrame.from_packed(junk.to_packed()), InputFrame.idle()])
	assert_eq(local.players[0].held_buttons, 31)
	assert_eq(local.players[0].facing, 15, "aim 9999 keeps its low 8 bits")
	assert_eq(
		local.checksum(),
		1864963891,
		"STRIKE in the junk starts a windup (action 1), facing 15; the NEEDLE press waits (5)"
	)
	assert_eq(local.checksum(), remote.checksum())


func test_sim_keeps_no_reference_to_caller_data() -> void:
	var sim: DuelSim = _sim()
	var inputs: Array[InputFrame] = _held(STRIKE, NEEDLE)
	sim.tick(inputs)
	var after_tick: int = sim.checksum()
	inputs[0].buttons = 0
	inputs[1] = InputFrame.idle()
	assert_eq(sim.checksum(), after_tick, "mutating tick inputs changes nothing")

	var data: PackedInt64Array = sim.save_state()
	var other: DuelSim = _sim()
	other.load_state(data)
	var after_load: int = other.checksum()
	data[2] = 999
	data[3] = BUTTON_RANGE - 1
	assert_eq(other.checksum(), after_load, "mutating the loaded array changes nothing")
