class_name ArenaGeometry
extends RefCounted
## The simulation's own copy of an arena, in sub-pixels. Built once from an ArenaData that passes
## validate(); it never keeps the Resource, which is shared through the resource cache and could
## be changed by a view or the editor. Constant during a match, so not part of the saved state;
## content_hash goes in the state header instead, so peers on different arena data never agree.
## Read-only after from_data(): one geometry may be shared by several sims (sync tests).

const RECT_FIELDS: int = 4  # not-tuning: x0, y0, x1, y1
const SPAWN_FIELDS: int = 3  # not-tuning: x, y, facing
const X1: int = 2  # not-tuning: field offset
const Y1: int = 3  # not-tuning: field offset

var width: int = 0
var height: int = 0
## Obstacles as [x0, y0, x1, y1] per rect, in .tres order.
var rects: PackedInt64Array = PackedInt64Array()
## Spawns as [x, y, facing] per player slot.
var spawns: PackedInt64Array = PackedInt64Array()
var content_hash: int = 0


## A geometry for `data`, or null if `data` is missing or fails ArenaData.validate().
static func from_data(data: ArenaData) -> ArenaGeometry:
	if data == null or not data.validate().is_empty():
		return null
	var g: ArenaGeometry = ArenaGeometry.new()
	var s: int = Tuning.SUBPX_PER_PX
	g.width = data.size_px.x * s
	g.height = data.size_px.y * s
	for r: Rect2i in data.obstacles:
		g.rects.append_array([r.position.x * s, r.position.y * s, r.end.x * s, r.end.y * s])
	for i: int in data.spawns_px.size():
		var p: Vector2i = data.spawns_px[i] * s
		g.spawns.append_array([p.x, p.y, data.spawn_facings[i]])
	var all: PackedInt64Array = PackedInt64Array([g.width, g.height])
	all.append_array(g.rects)
	all.append_array(g.spawns)
	g.content_hash = StateHash.of(all)
	return g


func rect_count() -> int:
	return rects.size() / RECT_FIELDS


func rect(k: int) -> Rect2i:
	var o: int = k * RECT_FIELDS
	return Rect2i(rects[o], rects[o + 1], rects[o + X1] - rects[o], rects[o + Y1] - rects[o + 1])
