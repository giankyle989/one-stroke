class_name PlayerState
extends RefCounted
## One player's simulation state. Every field is written by write_to and read by read_from, in
## the same order, so it is saved, restored and hashed (ADR 0006).

enum Action { IDLE, WINDUP, STRIKE, RECOVERY, CHARGE, HEAVY, HEAVY_RECOVERY, CAST, NEEDLE_RECOVERY }

const _Y: int = 2  # not-tuning: field offset
const _FACING: int = 3  # not-tuning: field offset
const _INK: int = 4  # not-tuning: field offset
const _ACTION: int = 5  # not-tuning: field offset
const _ACTION_FRAME: int = 6  # not-tuning: field offset
const _HIT_DONE: int = 7  # not-tuning: field offset
const _DEAD: int = 8  # not-tuning: field offset
const _ORIGIN_X: int = 9  # not-tuning: field offset
const _ORIGIN_Y: int = 10  # not-tuning: field offset
const _NEEDLE_BUFFER: int = 11  # not-tuning: field offset

## Number of ints this player occupies in the saved state.
const FIELD_COUNT: int = 12  # not-tuning: one per field above

## Buttons held on the last ticked frame (InputFrame.ButtonBit bits), for tap and release edges.
var held_buttons: int = 0
## Centre in sub-pixels (Tuning.SUBPX_PER_PX per px), origin at the arena's top-left.
var pos_x: int = 0
var pos_y: int = 0
## Aim direction, 0..Tuning.AIM_DIRECTIONS - 1.
var facing: int = 0
## Ink in sub-units (Ink, Tuning.INK_SUBUNITS per Ink).
var ink: int = 0
## What the player is doing; only IDLE players move, turn or start an action.
var action: Action = Action.IDLE
## Frames spent in `action` so far.
var action_frame: int = 0
## True once the current Strike has hit something (one hit per Strike).
var hit_done: bool = false
## True once killed; a dead player does nothing until the round resets.
var dead: bool = false
## Where the current Heavy Stroke lane starts (the centre when it was released), sub-px.
var origin_x: int = 0
var origin_y: int = 0
## Ticks left in which a Needle press still counts (ADR 0008); 0 when none is waiting.
var needle_buffer: int = 0


func write_to(out: PackedInt64Array, offset: int) -> int:
	out[offset] = held_buttons
	out[offset + 1] = pos_x
	out[offset + _Y] = pos_y
	out[offset + _FACING] = facing
	out[offset + _INK] = ink
	out[offset + _ACTION] = action
	out[offset + _ACTION_FRAME] = action_frame
	out[offset + _HIT_DONE] = int(hit_done)
	out[offset + _DEAD] = int(dead)
	out[offset + _ORIGIN_X] = origin_x
	out[offset + _ORIGIN_Y] = origin_y
	out[offset + _NEEDLE_BUFFER] = needle_buffer
	return offset + FIELD_COUNT


func read_from(data: PackedInt64Array, offset: int) -> int:
	held_buttons = data[offset]
	pos_x = data[offset + 1]
	pos_y = data[offset + _Y]
	facing = data[offset + _FACING]
	ink = data[offset + _INK]
	action = data[offset + _ACTION] as Action
	action_frame = data[offset + _ACTION_FRAME]
	hit_done = data[offset + _HIT_DONE] != 0
	dead = data[offset + _DEAD] != 0
	origin_x = data[offset + _ORIGIN_X]
	origin_y = data[offset + _ORIGIN_Y]
	needle_buffer = data[offset + _NEEDLE_BUFFER]
	return offset + FIELD_COUNT
