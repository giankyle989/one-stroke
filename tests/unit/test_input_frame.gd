extends GutTest
## InputFrame: held-level buttons, aim, movement direction, and the packed wire format (ADR 0006).

const STRIKE: int = 1 << InputFrame.ButtonBit.STRIKE
const NEEDLE: int = 1 << InputFrame.ButtonBit.NEEDLE
const BARRIER: int = 1 << InputFrame.ButtonBit.BARRIER
const DASH: int = 1 << InputFrame.ButtonBit.DASH
const CREEP: int = 1 << InputFrame.ButtonBit.CREEP
const ALL_BUTTONS: int = STRIKE | NEEDLE | BARRIER | DASH | CREEP


func _frame(move_dir: int, aim: int, buttons: int) -> InputFrame:
	return InputFrame.make(move_dir, aim, buttons)


func _assert_frame(f: InputFrame, move_dir: int, aim: int, buttons: int) -> void:
	assert_eq(f.move_dir, move_dir, "move_dir")
	assert_eq(f.aim, aim, "aim")
	assert_eq(f.buttons, buttons, "buttons")


func test_idle_frame() -> void:
	_assert_frame(InputFrame.idle(), InputFrame.NO_MOVE, 0, 0)


func test_idle_packs_to_zero() -> void:
	# A zero-filled or unsent word must decode as standing still, never as walking.
	assert_eq(InputFrame.idle().to_packed(), 0)
	_assert_frame(InputFrame.from_packed(0), InputFrame.NO_MOVE, 0, 0)


func test_aim_directions_fit_the_aim_bits() -> void:
	assert_lte(Tuning.AIM_DIRECTIONS, 1 << InputFrame.AIM_BITS)


func test_pinned_packed_layout() -> void:
	# aim 3 in bits 0-7, move 64 stored as 65 in bits 8-16, STRIKE|CREEP in bits 17-21
	assert_eq(_frame(64, 3, STRIKE | CREEP).to_packed(), 2244867)


func test_round_trip_at_every_extreme() -> void:
	var last: int = Tuning.AIM_DIRECTIONS - 1
	for move_dir: int in [0, last, InputFrame.NO_MOVE]:
		for aim: int in [0, last]:
			for buttons: int in [0, STRIKE, CREEP, ALL_BUTTONS]:
				var back: InputFrame = InputFrame.from_packed(
					_frame(move_dir, aim, buttons).to_packed()
				)
				_assert_frame(back, move_dir, aim, buttons)


func test_garbage_all_ones_is_valid() -> void:
	var aim: int = 255 % Tuning.AIM_DIRECTIONS
	_assert_frame(InputFrame.from_packed(-1), InputFrame.NO_MOVE, aim, ALL_BUTTONS)


func test_bits_above_32_are_ignored() -> void:
	_assert_frame(InputFrame.from_packed(1 << 40), InputFrame.NO_MOVE, 0, 0)


func test_reserved_bits_are_dropped() -> void:
	_assert_frame(InputFrame.from_packed(1 << 22), InputFrame.NO_MOVE, 0, 0)


func test_out_of_range_move_becomes_no_move() -> void:
	_assert_frame(InputFrame.from_packed(300 << 8), InputFrame.NO_MOVE, 0, 0)


func test_move_field_edge() -> void:
	# stored value is direction + 1: 256 is the last direction, 257 is out of range
	assert_eq(InputFrame.from_packed(256 << 8).move_dir, 255)
	assert_eq(InputFrame.from_packed(257 << 8).move_dir, InputFrame.NO_MOVE)


func test_make_normalizes_out_of_range_fields() -> void:
	_assert_frame(
		_frame(-7, Tuning.AIM_DIRECTIONS + 5, ALL_BUTTONS | (1 << 9)),
		InputFrame.NO_MOVE,
		5,
		ALL_BUTTONS
	)


func test_is_held_reads_level_bits() -> void:
	var f: InputFrame = _frame(InputFrame.NO_MOVE, 0, BARRIER | DASH)
	assert_true(f.is_held(InputFrame.ButtonBit.BARRIER))
	assert_true(f.is_held(InputFrame.ButtonBit.DASH))
	assert_false(f.is_held(InputFrame.ButtonBit.STRIKE))
