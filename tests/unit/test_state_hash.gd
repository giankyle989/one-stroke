extends GutTest
## StateHash: 32-bit FNV-1a over each int64 as two unsigned 32-bit words (ADR 0006).
## Expected values computed independently with arbitrary-precision integers.


func test_empty_is_the_offset_basis() -> void:
	assert_eq(StateHash.of(PackedInt64Array()), 2166136261)


func test_pinned_values() -> void:
	assert_eq(StateHash.of(PackedInt64Array([1])), 3950255460)
	assert_eq(StateHash.of(PackedInt64Array([1, 2])), 1198435030)
	assert_eq(StateHash.of(PackedInt64Array([2, 1])), 3320576206)


func test_negative_values_hash_as_unsigned_words() -> void:
	assert_eq(StateHash.of(PackedInt64Array([-1])), 913903779)


func test_result_fits_in_32_bits() -> void:
	var h: int = StateHash.of(PackedInt64Array([-1, 9_223_372_036_854_775_807, 0]))
	assert_between(h, 0, 4294967295)
