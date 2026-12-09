class_name PlayerState
extends RefCounted
## One player's simulation state. Every field is written by write_to and read by read_from, in
## the same order, so it is saved, restored and hashed (ADR 0006).

## Number of ints this player occupies in the saved state.
const FIELD_COUNT: int = 1

## Buttons held on the last ticked frame (InputFrame.ButtonBit bits), for tap and release edges.
var held_buttons: int = 0


func write_to(out: PackedInt64Array, offset: int) -> int:
	out[offset] = held_buttons
	return offset + FIELD_COUNT


func read_from(data: PackedInt64Array, offset: int) -> int:
	held_buttons = data[offset]
	return offset + FIELD_COUNT
