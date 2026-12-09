extends GutTest
## Integer trig table, square root, length and scaling used by the deterministic simulation.

const ONE: int = FixedMath.ONE
const N: int = Tuning.AIM_DIRECTIONS
const QUARTER: int = Tuning.AIM_DIRECTIONS / 4


func test_one_is_q16() -> void:
	assert_eq(ONE, 65536)


func test_cardinal_directions_are_exact() -> void:
	assert_eq(FixedMath.dir_vector(0), Vector2i(ONE, 0))
	assert_eq(FixedMath.dir_vector(QUARTER), Vector2i(0, ONE))
	assert_eq(FixedMath.dir_vector(QUARTER * 2), Vector2i(-ONE, 0))
	assert_eq(FixedMath.dir_vector(QUARTER * 3), Vector2i(0, -ONE))


func test_diagonal_is_rounded_one_over_root_two() -> void:
	# 65536 / sqrt(2) = 46340.95 -> 46341
	assert_eq(FixedMath.sin_dir(QUARTER / 2), 46341)
	assert_eq(FixedMath.cos_dir(QUARTER / 2), 46341)


func test_pinned_values() -> void:
	# round(65536 * sin(2 * PI * d / 256)) for d = 1, 10, 21
	assert_eq(FixedMath.sin_dir(1), 1608)
	assert_eq(FixedMath.sin_dir(10), 15924)
	assert_eq(FixedMath.sin_dir(21), 32303)


func test_every_direction_within_one_unit_of_true_sine() -> void:
	var worst: int = 0
	for d: int in N:
		var expected: int = roundi(sin(TAU * d / N) * ONE)
		worst = maxi(worst, absi(FixedMath.sin_dir(d) - expected))
	assert_lte(worst, 1)


func test_table_is_exactly_symmetric() -> void:
	for d: int in N:
		assert_eq(FixedMath.sin_dir(N - d), -FixedMath.sin_dir(d), "sin odd at %d" % d)
		assert_eq(FixedMath.cos_dir(N - d), FixedMath.cos_dir(d), "cos even at %d" % d)
		assert_eq(FixedMath.sin_dir(d + QUARTER * 2), -FixedMath.sin_dir(d), "half turn at %d" % d)


func test_directions_wrap() -> void:
	assert_eq(FixedMath.sin_dir(-1), FixedMath.sin_dir(N - 1))
	assert_eq(FixedMath.sin_dir(N), FixedMath.sin_dir(0))
	assert_eq(FixedMath.cos_dir(N * 3 + 5), FixedMath.cos_dir(5))


func test_isqrt_is_floor_square_root() -> void:
	assert_eq(FixedMath.isqrt(0), 0)
	assert_eq(FixedMath.isqrt(1), 1)
	assert_eq(FixedMath.isqrt(3), 1)
	assert_eq(FixedMath.isqrt(4), 2)
	assert_eq(FixedMath.isqrt(15), 3)
	assert_eq(FixedMath.isqrt(16), 4)
	assert_eq(FixedMath.isqrt(1_000_000_000_000_000_000), 1_000_000_000)
	assert_eq(FixedMath.isqrt(4_611_686_014_132_420_609), 2_147_483_647)


func test_isqrt_of_negative_is_zero() -> void:
	assert_eq(FixedMath.isqrt(-9), 0)


func test_vec_length() -> void:
	assert_eq(FixedMath.vec_length(Vector2i(768, 1024)), 1280)
	assert_eq(FixedMath.vec_length(Vector2i(-3, -4)), 5)
	assert_eq(FixedMath.vec_length(Vector2i.ZERO), 0)


func test_scale_to_keeps_direction() -> void:
	assert_eq(FixedMath.scale_to(Vector2i(3, 4), 10), Vector2i(6, 8))
	assert_eq(FixedMath.scale_to(Vector2i(0, -7), 256), Vector2i(0, -256))


func test_scale_to_is_mirror_symmetric() -> void:
	var v: Vector2i = Vector2i(1234, 567)
	var a: Vector2i = FixedMath.scale_to(v, 999)
	assert_eq(FixedMath.scale_to(Vector2i(-v.x, v.y), 999), Vector2i(-a.x, a.y))
	assert_eq(FixedMath.scale_to(Vector2i(v.x, -v.y), 999), Vector2i(a.x, -a.y))


func test_scale_to_small_diagonal() -> void:
	# (1, 1) to length ONE: 65536 * 1024 / ceil(sqrt(2 << 20)) = 67108864 / 1449
	assert_eq(FixedMath.scale_to(Vector2i(1, 1), ONE), Vector2i(46313, 46313))


func test_scale_to_zero_vector_is_zero() -> void:
	assert_eq(FixedMath.scale_to(Vector2i.ZERO, ONE), Vector2i.ZERO)


func test_whole_quarter_table_is_pinned() -> void:
	# Sum of sin_dir(0..64); catches a one-unit drift anywhere in the table build.
	var total: int = 0
	for d: int in QUARTER + 1:
		total += FixedMath.sin_dir(d)
	assert_eq(total, 2702808)


func test_every_unit_vector_has_unit_length() -> void:
	for d: int in N:
		var length: int = FixedMath.vec_length(FixedMath.dir_vector(d))
		assert_between(length, ONE - 1, ONE, "direction %d" % d)


func test_isqrt_at_the_int_limits() -> void:
	assert_eq(FixedMath.isqrt(1 << 62), 2_147_483_648)
	assert_eq(FixedMath.isqrt((1 << 62) - 1), 2_147_483_647)
	assert_eq(FixedMath.isqrt(9_223_372_036_854_775_807), 3_037_000_499)


func test_isqrt_ceil() -> void:
	assert_eq(FixedMath.isqrt_ceil(0), 0)
	assert_eq(FixedMath.isqrt_ceil(16), 4)
	assert_eq(FixedMath.isqrt_ceil(17), 5)
	assert_eq(FixedMath.isqrt_ceil(2), 2)


func test_scale_to_is_never_longer_than_the_target() -> void:
	var longest_over: int = 0
	for x: int in range(-40, 41):
		for y: int in range(-40, 41):
			var v: Vector2i = FixedMath.scale_to(Vector2i(x, y), ONE)
			longest_over = maxi(longest_over, FixedMath.vec_length(v) - ONE)
	assert_lte(longest_over, 0)


func test_scale_to_at_the_component_bound() -> void:
	var big: int = (1 << 20) - 1
	var a: Vector2i = FixedMath.scale_to(Vector2i(big, big), ONE)
	assert_eq(FixedMath.scale_to(Vector2i(-big, -big), ONE), -a)
	assert_between(FixedMath.vec_length(a), ONE - 2, ONE)
