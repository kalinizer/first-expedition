class_name FarLights extends RefCounted
## What a cleared floor changes in the view from home: somewhere outside the walls one light more is burning in the evening than before, on
## a stone of its own, farther out the higher the floor was. Every tenth is a big one. Nobody here lights them, and nobody knows who does.

const MOST: int = 40
const APART: float = 15.0


## The same places for the same home, so that a light never moves.
static func spots(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var box: Rect2 = ThreeTerraceCitadel.CAMERA_LIMITS.grow(30.0)
	var middle: Vector2 = box.get_center()
	var turn: float = float(int(ThreeTerraceCitadel.variant.get("scatter", 7)) % 628) / 100.0
	var i: int = 0
	while out.size() < count and i < 1600:
		i += 1
		var p: Vector2 = middle + Vector2.from_angle(turn + i * 2.39996) * (4.0 + sqrt(i) * 3.1)
		if SceneryBuilder._off(p) < 6.5 or ThreeTerraceCitadel.on_land(p, 5.0) or SceneryBuilder._in_front(p, 0.0) and SceneryBuilder._off(p) < 12.0:
			continue
		if out.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.z - p.y).length() < APART):
			continue
		out.append(Vector3(p.x, 0, p.y))
	return out


static func build(k: CitadelKit, count: int) -> void:
	var look: Dictionary = HomeDimension.row(ThreeTerraceCitadel.dimension)["look"]
	var down: float = SceneryBuilder._down(look)
	var at: Array[Vector3] = spots(mini(count, MOST))
	for i: int in at.size():
		var big: bool = (i + 1) % 10 == 0
		var wide: float = 2.3 if big else 1.5
		var p: Vector2 = Vector2(at[i].x, at[i].z)
		var foot: float = Surroundings.foot(p, 1.0)
		var base: float = maxf(down, foot) - 0.6
		var top: float = maxf(base + 2.6, minf(-1.2, base + 9.0)) + (1.6 if big else 0.4 * (i % 3))
		k.drum(Vector3(p.x, base, p.y), 1.35 * wide, 0.8 * wide, top - base, str(look["wall"]), str(look["lip"]), 7)
		k.drum(Vector3(p.x, top, p.y), 0.42 * wide, 0.66 * wide, 0.34, "iron", "coal", 8)
		k.drum(Vector3(p.x, top + 0.3, p.y), 0.44 * wide, 0.0, 1.25 * wide, "flame", "", 6, 1.0)
		k.lamp(Vector3(p.x, top + 0.9, p.y), 5.0 * wide, Color("ffb35c"), 0.3)
