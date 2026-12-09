class_name FixedMath
extends RefCounted
## Integer math for the deterministic simulation (ADR 0002, ADR 0005).
## Unit vectors and trig values are Q16: FixedMath.ONE is 1.0. The sine table is built from an
## integer Taylor series, never from the platform's float sin(), so every machine gets the same
## table. Divisions truncate toward zero, which keeps results mirror-symmetric.

const Q16_SHIFT: int = 16  # not-tuning: Q16 number format
const ONE: int = 1 << Q16_SHIFT

const _Q30_SHIFT: int = 30  # not-tuning: working precision of the table build
const _Q30: int = 1 << _Q30_SHIFT
const _PI_Q30: int = 3373259426  # not-tuning: round(pi * 2^30)
const _QUADRANTS: int = 4  # not-tuning: a full turn has four quadrants
const _SCALE_SHIFT: int = 10  # not-tuning: extra precision bits in scale_to
const _SCALE: int = 1 << _SCALE_SHIFT

## Sine of the first quadrant, Q16, indices 0..quarter inclusive. Built on first use.
static var _quarter_sin: PackedInt64Array = PackedInt64Array()


## Sine of aim direction `dir` (0..Tuning.AIM_DIRECTIONS - 1, wraps), Q16.
static func sin_dir(dir: int) -> int:
	if _quarter_sin.is_empty():
		_build_table()
	var quarter: int = Tuning.AIM_DIRECTIONS / _QUADRANTS
	var d: int = posmod(dir, Tuning.AIM_DIRECTIONS)
	var i: int = d % quarter
	var q: int = d / quarter
	# Odd quadrants mirror the table; the second half of the turn negates it.
	var value: int = _quarter_sin[quarter - i] if (q & 1) == 1 else _quarter_sin[i]
	return -value if q >= (_QUADRANTS >> 1) else value


## Cosine of aim direction `dir`, Q16.
static func cos_dir(dir: int) -> int:
	return sin_dir(dir + Tuning.AIM_DIRECTIONS / _QUADRANTS)


## Unit vector (Q16) for aim direction `dir`. Direction 0 points along +x, a quarter along +y.
static func dir_vector(dir: int) -> Vector2i:
	return Vector2i(cos_dir(dir), sin_dir(dir))


## Floor of the square root of `n`; 0 for n <= 0. Valid for every non-negative int.
static func isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x: int = n
	var y: int = (x >> 1) + (x & 1)  # ceil(n / 2) without overflowing at the int limit
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


## Ceiling of the square root of `n`; 0 for n <= 0.
static func isqrt_ceil(n: int) -> int:
	var r: int = isqrt(n)
	return r + 1 if r * r < n else r


## Floor of the Euclidean length of `v`.
static func vec_length(v: Vector2i) -> int:
	return isqrt(v.x * v.x + v.y * v.y)


## `v` rescaled toward length `target_length`, same direction; zero stays zero. The result is
## never longer than `target_length` (it may fall slightly short for very short `v`), so a speed
## cap built on it holds. Components must stay below 2^20 in magnitude and `target_length` below
## 2^32.
static func scale_to(v: Vector2i, target_length: int) -> Vector2i:
	if v == Vector2i.ZERO:
		return Vector2i.ZERO
	var squared: int = (v.x * v.x + v.y * v.y) << (_SCALE_SHIFT + _SCALE_SHIFT)
	var scaled_length: int = isqrt_ceil(squared)
	return Vector2i(
		v.x * target_length * _SCALE / scaled_length, v.y * target_length * _SCALE / scaled_length
	)


static func _build_table() -> void:
	var quarter: int = Tuning.AIM_DIRECTIONS / _QUADRANTS
	var half_unit: int = 1 << (_Q30_SHIFT - Q16_SHIFT - 1)
	var table: PackedInt64Array = PackedInt64Array()
	table.resize(quarter + 1)
	for k: int in quarter + 1:
		var x: int = _PI_Q30 * (k + k) / Tuning.AIM_DIRECTIONS
		table[k] = (_taylor_sin_q30(x) + half_unit) >> (_Q30_SHIFT - Q16_SHIFT)
	_quarter_sin = table


## sin(x) for 0 <= x <= pi/2, both Q30, by Taylor series until the terms vanish.
static func _taylor_sin_q30(x: int) -> int:
	var x2: int = x * x / _Q30
	var term: int = x
	var total: int = x
	var n: int = 1
	while term != 0:
		var two_n: int = n + n
		term = -term * x2 / _Q30 / (two_n * (two_n + 1))
		total += term
		n += 1
	return total
