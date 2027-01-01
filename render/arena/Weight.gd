class_name Weight extends RefCounted
## How heavy a blow is, and what follows from that in the picture. The fight never reads any of it.

const HEAVY_BLOW: float = 0.4          # from here on the ground, the cloth and the small things answer
const SHORT: float = 0.03              # seconds the two stand still after the lightest blow
const LONG: float = 0.17               # and after the heaviest


## How heavy a blow is, 0 to 1: how much of them it took, and more when it went home or came down from far up.
static func of(amount: float, max_hp: float, crit: bool, heavy: bool) -> float:
	var w: float = amount / maxf(1.0, max_hp) * 4.0 + (0.25 if crit else 0.0)
	if heavy:
		w = maxf(w, 0.6) + 0.1
	return clampf(w, 0.0, 1.0)


static func freeze(w: float) -> float:
	return lerpf(SHORT, LONG, clampf(w, 0.0, 1.0))
