class_name Ink
extends RefCounted
## The Ink pool (P1.9), in sub-units (Tuning.INK_SUBUNITS per Ink). As in the prototype, Ink
## regenerates continuously and every action needs whole Ink. Within a tick a player regenerates
## first, then acts and drains, then receives hits and refunds.


static func full() -> int:
	return Tuning.INK_MAX * Tuning.INK_SUBUNITS


## One frame of regeneration, capped at full. Death (P1.10) must gate this call.
static func regen(p: PlayerState) -> void:
	p.ink = mini(full(), p.ink + Tuning.INK_SUBUNITS / Tuning.INK_REGEN_FRAMES)


## Spends `count` whole Ink if the pool holds them; otherwise changes nothing.
static func try_spend(p: PlayerState, count: int) -> bool:
	assert(count > 0, "spend a positive number of Ink")
	var cost: int = count * Tuning.INK_SUBUNITS
	if p.ink < cost:
		return false
	p.ink -= cost
	return true


## Adds `count` Ink, capped at full; any excess is lost (Reflect).
static func refund(p: PlayerState, count: int) -> void:
	assert(count > 0, "refund a positive number of Ink")
	p.ink = mini(full(), p.ink + count * Tuning.INK_SUBUNITS)


## One frame of Barrier drain. Returns false, with the pool at 0, once it is empty.
static func drain(p: PlayerState) -> bool:
	p.ink -= Tuning.INK_SUBUNITS / Tuning.BARRIER_INK_DRAIN_FRAMES
	if p.ink <= 0:
		p.ink = 0
		return false
	return true
