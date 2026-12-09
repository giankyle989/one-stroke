class_name DuelSim
extends RefCounted
## The deterministic duel simulation (ADR 0001, ADR 0002, ADR 0006). Advances one fixed frame per
## tick(); its whole state saves to a flat PackedInt64Array for rollback, and checksum() hashes
## exactly that array, so no field can be saved without also being compared between peers.
##
## Saved layout: [STATE_FORMAT_VERSION, arena content hash, frame, outcome, player 0 fields...,
## player 1 fields...].
##
## One tick, as in the prototype: each player in slot order steps (regen, then its action or
## movement), then each Strike is checked in slot order, then hit players die. A hit marks its
## target pending; an attacker who is itself pending still hits, so two kills on one frame are a
## trade.
## Once `outcome` is set the duel is frozen (frames and held buttons still update) until the round
## flow resets it (P1.15).
## The simulation never keeps a reference to data passed in (inputs or loaded arrays).

enum Outcome { NONE, SLOT_0_WINS, SLOT_1_WINS, TRADE }

## Bump whenever the saved layout changes; peers on different versions must not play.
const STATE_FORMAT_VERSION: int = 5  # not-tuning: format version, bumped by hand
const PLAYER_COUNT: int = 2  # not-tuning: one-versus-one is fixed (PROJECT_CONTEXT)

const _VERSION_INDEX: int = 0
const _ARENA_INDEX: int = 1
const _FRAME_INDEX: int = 2  # not-tuning: header slot
const _OUTCOME_INDEX: int = 3  # not-tuning: header slot
const _HEADER_SIZE: int = 4  # not-tuning: version, arena, frame, outcome

var frame: int = 0
var outcome: Outcome = Outcome.NONE
var players: Array[PlayerState] = []
var arena: ArenaGeometry


## A new duel on `geometry` (from ArenaGeometry.from_data), players on their spawns.
func _init(geometry: ArenaGeometry) -> void:
	assert(geometry != null, "ArenaGeometry.from_data rejected the arena")
	arena = geometry
	for i: int in PLAYER_COUNT:
		var p: PlayerState = PlayerState.new()
		var o: int = i * ArenaGeometry.SPAWN_FIELDS
		p.pos_x = arena.spawns[o]
		p.pos_y = arena.spawns[o + 1]
		p.facing = arena.spawns[o + ArenaGeometry.SPAWN_FIELDS - 1]
		p.ink = Ink.full()
		players.append(p)


## Advances one frame. `inputs` is indexed by player slot (0 and 1), never local/remote.
## Returns false, and changes nothing, unless there is exactly one non-null input per player.
func tick(inputs: Array[InputFrame]) -> bool:
	if inputs.size() != PLAYER_COUNT or inputs.has(null):
		return false
	var pending: Array[bool] = [false, false]
	for i: int in PLAYER_COUNT:
		# Simulate the wire form: the peer only ever sees the packed word, so a hand-built local
		# frame with out-of-range fields must be read exactly as the peer reads it.
		var input: InputFrame = InputFrame.from_packed(inputs[i].to_packed())
		var p: PlayerState = players[i]
		var pressed: int = input.buttons & ~p.held_buttons
		p.held_buttons = input.buttons
		if outcome == Outcome.NONE and not p.dead:
			Ink.regen(p)
			_step(p, input, pressed)
	if outcome == Outcome.NONE:
		for i: int in PLAYER_COUNT:
			_melee(i, pending)
		_resolve(pending)
	frame += 1
	return true


## One player's action and movement for this frame. `pressed` holds the buttons newly pressed.
func _step(p: PlayerState, input: InputFrame, pressed: int) -> void:
	match p.action:
		PlayerState.Action.IDLE:
			if pressed & (1 << InputFrame.ButtonBit.STRIKE):
				p.facing = input.aim
				_enter(p, PlayerState.Action.WINDUP)
			else:
				Movement.apply(p, input, arena)
		PlayerState.Action.WINDUP:
			p.action_frame += 1
			if p.action_frame >= Tuning.STRIKE_STARTUP_FRAMES:
				if input.is_held(InputFrame.ButtonBit.STRIKE):
					# still held: charge, counting on from the press (the counter is not reset)
					p.action = PlayerState.Action.CHARGE
				else:
					_release(p, PlayerState.Action.STRIKE)
		PlayerState.Action.CHARGE:
			p.action_frame += 1
			p.facing = input.aim
			var held: bool = input.is_held(InputFrame.ButtonBit.STRIKE)
			if not held or p.action_frame >= Tuning.HEAVY_MAX_CHARGE_FRAMES:
				if p.action_frame >= Tuning.HEAVY_CHARGE_FRAMES:
					_release(p, PlayerState.Action.HEAVY)
				else:
					_release(p, PlayerState.Action.STRIKE)
			# the charge's slow move applies on the release tick too, after the lane origin is set
			Movement.move(p, input.move_dir, Tuning.SLOW_SPEED_SUBPX, arena)
		PlayerState.Action.HEAVY:
			p.action_frame += 1
			if p.action_frame >= Tuning.HEAVY_DRAW_FRAMES:
				_enter(p, PlayerState.Action.HEAVY_RECOVERY)
		PlayerState.Action.HEAVY_RECOVERY:
			p.action_frame += 1
			if p.action_frame >= Tuning.HEAVY_RECOVERY_FRAMES:
				_enter(p, PlayerState.Action.IDLE)
		PlayerState.Action.STRIKE:
			p.action_frame += 1
			if p.action_frame >= Tuning.STRIKE_ACTIVE_FRAMES:
				_enter(p, PlayerState.Action.RECOVERY)
		PlayerState.Action.RECOVERY:
			p.action_frame += 1
			if p.action_frame >= Tuning.STRIKE_RECOVERY_FRAMES:
				_enter(p, PlayerState.Action.IDLE)


## Starts a live Strike or Heavy Stroke from the current centre and facing.
func _release(p: PlayerState, action: PlayerState.Action) -> void:
	_enter(p, action)
	p.hit_done = false
	p.origin_x = p.pos_x
	p.origin_y = p.pos_y


func _enter(p: PlayerState, action: PlayerState.Action) -> void:
	p.action = action
	p.action_frame = 0


## Slot `i`'s live Strike against the other slot. Skips a dead or already-hit target, never a
## pending attacker.
func _melee(i: int, pending: Array[bool]) -> void:
	var p: PlayerState = players[i]
	var other: int = 1 - i
	var o: PlayerState = players[other]
	if p.dead or p.hit_done or o.dead or pending[other]:
		return
	var hit: bool = false
	if p.action == PlayerState.Action.STRIKE:
		hit = Strike.hits(p, o)
	elif p.action == PlayerState.Action.HEAVY:
		hit = Strike.lane_hits(p, o)
	if hit:
		p.hit_done = true
		pending[other] = true


func _resolve(pending: Array[bool]) -> void:
	if not pending[0] and not pending[1]:
		return
	for i: int in PLAYER_COUNT:
		if pending[i]:
			players[i].dead = true
	if pending[0] and pending[1]:
		outcome = Outcome.TRADE
	elif pending[0]:
		outcome = Outcome.SLOT_1_WINS
	else:
		outcome = Outcome.SLOT_0_WINS


func state_size() -> int:
	return _HEADER_SIZE + PLAYER_COUNT * PlayerState.FIELD_COUNT


## Writes the whole state into `buf`, resizing it only if needed, so a rollback ring can reuse
## its buffers without allocating.
func save_into(buf: PackedInt64Array) -> void:
	if buf.size() != state_size():
		buf.resize(state_size())
	buf[_VERSION_INDEX] = STATE_FORMAT_VERSION
	buf[_ARENA_INDEX] = arena.content_hash
	buf[_FRAME_INDEX] = frame
	buf[_OUTCOME_INDEX] = outcome
	var offset: int = _HEADER_SIZE
	for p: PlayerState in players:
		offset = p.write_to(buf, offset)


func save_state() -> PackedInt64Array:
	var buf: PackedInt64Array = PackedInt64Array()
	save_into(buf)
	return buf


## Restores a state from save_state()/save_into(). Rejects (returns false, changes nothing) data
## of the wrong length, format version or arena.
func load_state(data: PackedInt64Array) -> bool:
	if data.size() != state_size() or data[_VERSION_INDEX] != STATE_FORMAT_VERSION:
		return false
	if data[_ARENA_INDEX] != arena.content_hash:
		return false
	frame = data[_FRAME_INDEX]
	outcome = data[_OUTCOME_INDEX] as Outcome
	var offset: int = _HEADER_SIZE
	for p: PlayerState in players:
		offset = p.read_from(data, offset)
	return true


func checksum() -> int:
	return StateHash.of(save_state())
