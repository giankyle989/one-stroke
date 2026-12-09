class_name DuelSim
extends RefCounted
## The deterministic duel simulation (ADR 0001, ADR 0002, ADR 0006). Advances one fixed frame per
## tick(); its whole state saves to a flat PackedInt64Array for rollback, and checksum() hashes
## exactly that array, so no field can be saved without also being compared between peers.
##
## Saved layout: [STATE_FORMAT_VERSION, frame, player 0 fields..., player 1 fields...].
## The simulation never keeps a reference to data passed in (inputs or loaded arrays).

## Bump whenever the saved layout changes; peers on different versions must not play.
const STATE_FORMAT_VERSION: int = 1
const PLAYER_COUNT: int = 2  # not-tuning: one-versus-one is fixed (PROJECT_CONTEXT)

const _VERSION_INDEX: int = 0
const _FRAME_INDEX: int = 1
const _HEADER_SIZE: int = 2  # not-tuning: version and frame

var frame: int = 0
var players: Array[PlayerState] = []


func _init() -> void:
	for i: int in PLAYER_COUNT:
		players.append(PlayerState.new())


## Advances one frame. `inputs` is indexed by player slot (0 and 1), never local/remote.
## Returns false, and changes nothing, unless there is exactly one non-null input per player.
func tick(inputs: Array[InputFrame]) -> bool:
	if inputs.size() != PLAYER_COUNT or inputs.has(null):
		return false
	for i: int in PLAYER_COUNT:
		# Simulate the wire form: the peer only ever sees the packed word, so a hand-built local
		# frame with out-of-range fields must be read exactly as the peer reads it.
		var input: InputFrame = InputFrame.from_packed(inputs[i].to_packed())
		players[i].held_buttons = input.buttons
	frame += 1
	return true


func state_size() -> int:
	return _HEADER_SIZE + PLAYER_COUNT * PlayerState.FIELD_COUNT


## Writes the whole state into `buf`, resizing it only if needed, so a rollback ring can reuse
## its buffers without allocating.
func save_into(buf: PackedInt64Array) -> void:
	if buf.size() != state_size():
		buf.resize(state_size())
	buf[_VERSION_INDEX] = STATE_FORMAT_VERSION
	buf[_FRAME_INDEX] = frame
	var offset: int = _HEADER_SIZE
	for p: PlayerState in players:
		offset = p.write_to(buf, offset)


func save_state() -> PackedInt64Array:
	var buf: PackedInt64Array = PackedInt64Array()
	save_into(buf)
	return buf


## Restores a state from save_state()/save_into(). Rejects (returns false, changes nothing) data
## of the wrong length or format version.
func load_state(data: PackedInt64Array) -> bool:
	if data.size() != state_size() or data[_VERSION_INDEX] != STATE_FORMAT_VERSION:
		return false
	frame = data[_FRAME_INDEX]
	var offset: int = _HEADER_SIZE
	for p: PlayerState in players:
		offset = p.read_from(data, offset)
	return true


func checksum() -> int:
	return StateHash.of(save_state())
