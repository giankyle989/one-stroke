class_name PlayerState
extends RefCounted
## One player's simulation state. Every field is written by write_to and read by read_from, in
## the same order, so it is saved, restored and hashed (ADR 0006).

const _Y: int = 2  # not-tuning: field offset
const _FACING: int = 3  # not-tuning: field offset
const _INK: int = 4  # not-tuning: field offset

## Number of ints this player occupies in the saved state.
const FIELD_COUNT: int = 5  # not-tuning: held_buttons, pos_x, pos_y, facing, ink

## Buttons held on the last ticked frame (InputFrame.ButtonBit bits), for tap and release edges.
var held_buttons: int = 0
## Centre in sub-pixels (Tuning.SUBPX_PER_PX per px), origin at the arena's top-left.
var pos_x: int = 0
var pos_y: int = 0
## Aim direction, 0..Tuning.AIM_DIRECTIONS - 1.
var facing: int = 0
## Ink in sub-units (Ink, Tuning.INK_SUBUNITS per Ink).
var ink: int = 0


func write_to(out: PackedInt64Array, offset: int) -> int:
	out[offset] = held_buttons
	out[offset + 1] = pos_x
	out[offset + _Y] = pos_y
	out[offset + _FACING] = facing
	out[offset + _INK] = ink
	return offset + FIELD_COUNT


func read_from(data: PackedInt64Array, offset: int) -> int:
	held_buttons = data[offset]
	pos_x = data[offset + 1]
	pos_y = data[offset + _Y]
	facing = data[offset + _FACING]
	ink = data[offset + _INK]
	return offset + FIELD_COUNT
