class_name Movement
extends RefCounted
## Run, creep, arena bounds and obstacle push-out (P1.8), in sub-pixels. Every rule here is
## point-symmetric: a mirrored input gives the mirrored position, so neither spawn is favoured.
## ArenaData.validate() keeps obstacles two radii apart and from walls, so a player touches at
## most one thing per frame and the obstacle order cannot change the result.


## Applies one frame of `input` to `p`. `input` is already in its wire form.
static func apply(p: PlayerState, input: InputFrame, arena: ArenaGeometry) -> void:
	p.facing = input.aim
	var speed: int = Tuning.RUN_SPEED_SUBPX
	if input.is_held(InputFrame.ButtonBit.CREEP):
		speed = Tuning.CREEP_SPEED_SUBPX
	move(p, input.move_dir, speed, arena)


## Moves `p` one frame toward `move_dir` (or not at all for NO_MOVE) at `speed` sub-px.
static func move(p: PlayerState, move_dir: int, speed: int, arena: ArenaGeometry) -> void:
	if move_dir == InputFrame.NO_MOVE:
		return
	# division truncates toward zero, so opposite directions give exactly opposite steps
	var step: Vector2i = FixedMath.dir_vector(move_dir) * speed / FixedMath.ONE
	var r: int = Tuning.PLAYER_RADIUS_PX * Tuning.SUBPX_PER_PX
	var x: int = p.pos_x + step.x
	var y: int = p.pos_y + step.y
	for k: int in arena.rect_count():
		var o: int = k * ArenaGeometry.RECT_FIELDS
		var cx: int = clampi(x, arena.rects[o], arena.rects[o + ArenaGeometry.X1])
		var cy: int = clampi(y, arena.rects[o + 1], arena.rects[o + ArenaGeometry.Y1])
		var dx: int = x - cx
		var dy: int = y - cy
		if dx == 0 and dy == 0:
			# Centre on or inside the obstacle: unreachable while a step is shorter than R, and
			# any fixed tie-break would favour one side, so refuse the step instead.
			x = p.pos_x
			y = p.pos_y
			break
		if dx * dx + dy * dy >= r * r:
			continue
		if dx == 0:
			y = cy + (r if dy > 0 else -r)
		elif dy == 0:
			x = cx + (r if dx > 0 else -r)
		else:
			var push: Vector2i = FixedMath.scale_to(Vector2i(dx, dy), r)
			x = cx + push.x
			y = cy + push.y
	p.pos_x = clampi(x, r, arena.width - r)
	p.pos_y = clampi(y, r, arena.height - r)
