class_name InputFrame
extends RefCounted
## One player's input for one simulation frame (ADR 0006). The local view, the bot and the
## network all produce this type, so the simulation cannot tell them apart.
## Buttons are held levels, never "pressed this frame" edges: the simulation derives edges from
## the previous frame, so a predicted repeat of the last input never creates a new press.
##
## Packed layout (one 32-bit word): aim bits 0-7, move_dir + 1 in bits 8-16 (0 = NO_MOVE, so an
## all-zero word is the idle frame),
## buttons bits 17-21 in ButtonBit order, bits 22-31 reserved and dropped on read.

enum ButtonBit { STRIKE, NEEDLE, BARRIER, DASH, CREEP }

const AIM_BITS: int = 8  # not-tuning: packed format
const MOVE_BITS: int = 9  # not-tuning: packed format, room for 0 = no move plus 256 directions
const BUTTON_BITS: int = 5  # not-tuning: one bit per ButtonBit
const MOVE_SHIFT: int = AIM_BITS
const BUTTON_SHIFT: int = AIM_BITS + MOVE_BITS
const NO_MOVE: int = -1

const _AIM_MASK: int = (1 << AIM_BITS) - 1
const _MOVE_MASK: int = (1 << MOVE_BITS) - 1
const _BUTTON_MASK: int = (1 << BUTTON_BITS) - 1
const _WORD_BITS: int = 32  # not-tuning: the packed frame is one 32-bit word
const _WORD_MASK: int = (1 << _WORD_BITS) - 1

## Direction of movement (0..Tuning.AIM_DIRECTIONS - 1), or NO_MOVE when standing still.
var move_dir: int = NO_MOVE
## Aim direction, 0..Tuning.AIM_DIRECTIONS - 1.
var aim: int = 0
## Held buttons, one bit per ButtonBit.
var buttons: int = 0


static func idle() -> InputFrame:
	return InputFrame.new()


## A frame with every field brought into range: a move outside the directions means standing
## still, aim wraps, unknown button bits are dropped. Never fails, whatever the input.
static func make(move: int, aim_dir: int, held: int) -> InputFrame:
	var f: InputFrame = InputFrame.new()
	f.move_dir = move if move >= 0 and move < Tuning.AIM_DIRECTIONS else NO_MOVE
	f.aim = posmod(aim_dir, Tuning.AIM_DIRECTIONS)
	f.buttons = held & _BUTTON_MASK
	return f


## Decodes a packed word. Peer data is untrusted: any int yields a valid frame.
static func from_packed(packed: int) -> InputFrame:
	var word: int = packed & _WORD_MASK
	var move_field: int = (word >> MOVE_SHIFT) & _MOVE_MASK
	return make(move_field - 1, word & _AIM_MASK, (word >> BUTTON_SHIFT) & _BUTTON_MASK)


func to_packed() -> int:
	return (
		(aim & _AIM_MASK)
		| (((move_dir + 1) & _MOVE_MASK) << MOVE_SHIFT)
		| ((buttons & _BUTTON_MASK) << BUTTON_SHIFT)
	)


func is_held(button: ButtonBit) -> bool:
	return (buttons >> button) & 1 == 1
