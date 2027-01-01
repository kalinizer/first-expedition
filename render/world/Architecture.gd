class_name Architecture extends RefCounted
## How people build here. Three ways, each with its own walls, posts, roofs and colours; the land a Master was given decides
## which (data/architecture.json), so it is the same for that account for ever. FacilityBuilder says what a building is for,
## this says what it is built of and puts the pieces together: a roof lies on walls, walls stand between posts, posts on stone.

const FIRST: String = "highland"          # the first settlement, which has no land

static var worn: Dictionary = {}          # what the building that is being built was chosen to be made of, see Dress


static func table() -> Dictionary:
	return Tables.table("architecture")


## "frontier", "highland" or "sunlit".
static func way() -> String:
	if not ThreeTerraceCitadel.dimension.begins_with(HomeDimension.OWN):
		return FIRST
	var wall: String = HomeDimension.row(ThreeTerraceCitadel.dimension)["look"]["house"][0]
	return table()["by_wall"].get(wall, FIRST)


static func style() -> Dictionary:
	var wall: Dictionary = Dress.rows("walls").get(worn.get("walls", ""), {})
	var cover: Dictionary = Dress.rows("roof").get(worn.get("roof", ""), {})
	var s: Dictionary = table()["ways"][wall.get("way", way())]
	if wall.is_empty() and cover.is_empty():
		return s
	s = s.duplicate()
	s["gable"] = wall.get("gable", s["gable"])
	s["roof"] = cover.get("piece", s["roof"])
	s["ridge"] = cover.get("ridge", s["ridge"])
	return s


## What goes on the pieces of a house of this grade instead of their own surfaces. What the Master chose comes last.
static func dyes(s: Dictionary, grade: int = 0) -> Dictionary:
	var out: Dictionary = (s["dye"] as Dictionary).duplicate()
	if grade > 0:
		out.merge(s["grades"][mini(grade, 3) - 1], true)
	for part: String in ["walls", "roof"]:
		if worn.has(part):
			out.merge(Dress.rows(part)[worn[part]]["dye"], true)
	return out


static func door() -> Dictionary:
	return {"planks": Dress.rows("door")[worn["door"]]["show"]} if worn.has("door") else {}


## An open house: a tall back and stepped sides under half a roof, so that whoever works inside is seen from above.
## c is the middle of its floor, w wide and d deep. grade 1 to 3: plain, better, best.
static func house(k: CitadelKit, c: Vector3, w: float, d: float, grade: int, floor_of: String = "") -> void:
	var s: Dictionary = style()
	var dye: Dictionary = dyes(s, maxi(grade, 1))
	var back: float = c.z - d / 2.0
	var y: float = c.y
	var tall: float = float(s["tall"])
	k.dry = true
	k.box(c + Vector3(0, -0.04, 0), Vector3(w + 0.1, 0.12, d + 0.1), floor_of if floor_of != "" else s["floor"])
	k.dry = false
	_line(k, "plinth", Vector3(c.x - w / 2.0, y - 0.07, c.z + d / 2.0), Vector3(c.x + w / 2.0, y - 0.07, c.z + d / 2.0), 1.0, 0.0, dye)
	_line(k, s["wall"], Vector3(c.x - w / 2.0, y, back), Vector3(c.x + w / 2.0, y, back), 2.0, 0.0, dye, tall / 2.3)
	for side: float in [-1.0, 1.0]:
		var x: float = c.x + side * w / 2.0
		_line(k, s["wall"], Vector3(x, y, back), Vector3(x, y, back + d * 0.34), 2.0, 90.0, dye, tall * 0.80 / 2.3)
		_line(k, s["low"], Vector3(x, y, back + d * 0.34), Vector3(x, y, back + d * 0.74), 2.0, 90.0, dye)
		_line(k, "plinth", Vector3(x, y - 0.07, back), Vector3(x, y - 0.07, c.z + d / 2.0), 1.0, 90.0 * side, dye)
		k.piece(s["post"], Vector3(x, y, back), 0.0, Vector3(1.05, tall / 2.3, 1.05), dye)
		k.piece(s["post"], Vector3(x, y, back + d * 0.34), 0.0, Vector3(0.9, tall * 0.82 / 2.3, 0.9), dye)
		k.piece(s["post_low"], Vector3(x, y, back + d * 0.74), 0.0, Vector3.ONE, dye)
	roof(k, Vector3(c.x, y + tall, back), w + 0.9, s, dye)


## The roof over a wall that runs along x: the front half long, the back half short, gables at both ends.
static func roof(k: CitadelKit, on: Vector3, w: float, s: Dictionary, dye: Dictionary, deep: float = 0.86) -> void:
	var n: int = maxi(1, roundi(w))
	var one: float = w / n
	var steep: float = float(s["steep"])
	var ridge: float = on.z - 0.30
	k.opens = true
	for i: int in n:
		var x: float = on.x - w / 2.0 + (i + 0.5) * one
		k.piece(s["roof"], Vector3(x, on.y, ridge + deep), 0.0, Vector3(one, steep, deep), dye)
		k.piece(s["ridge"], Vector3(x, on.y, ridge + deep), 0.0, Vector3(one, steep, deep), dye)
	# The far side is hardly ever seen: one sheet of the same cover
	var cover: String = {"roof_slate": "slate", "roof_shingle": "shingle", "roof_tile": "tile", "roof_thatch": "thatch"}[s["roof"]]
	var up: float = on.y + 1.5 * steep
	k.slope(Vector3(on.x + w / 2.0, up, ridge), Vector3(on.x - w / 2.0, up, ridge), Vector3(on.x - w / 2.0, on.y - 0.05, ridge - 0.9), Vector3(on.x + w / 2.0, on.y - 0.05, ridge - 0.9), dye.get(cover, cover))
	for side: float in [-1.0, 1.0]:
		var x: float = on.x + side * (w / 2.0 + 0.02)
		k.piece("barge", Vector3(x, on.y, ridge + deep), 0.0, Vector3(1.0, steep, deep), dye)
		var g: float = x - side * 0.42                            # the gable, filled up to the rafters
		var top: Vector3 = Vector3(g, on.y + 1.42 * steep, ridge)
		var a: Vector3 = Vector3(g, on.y - 0.06, ridge + deep * 1.65)
		var b: Vector3 = Vector3(g, on.y - 0.06, ridge - 0.86)
		k.quad(a, top, top, b, s["gable"], [Vector2(0, 1.5), Vector2(1.2, 0), Vector2(1.2, 0), Vector2(2.4, 1.5)], 0.75, 0.6)
	k.opens = false


## A whole house: four walls, windows, a door to the front and a roof that covers all of it. People inside stay in sight because
## everything over and before them opens round them. door_at: how far the front door stands from the middle. dormers: windows in the roof.
static func closed(k: CitadelKit, c: Vector3, w: float, d: float, grade: int, floor_of: String, door_at: float, dormers: int) -> void:
	var s: Dictionary = style()
	var dye: Dictionary = dyes(s, maxi(grade, 1))
	var tall: float = float(s["tall"]) + 0.45        # people are drawn tall, and a door has to look as if they fit through it
	var high: float = tall / 2.3
	var x0: float = c.x - w / 2.0
	var x1: float = c.x + w / 2.0
	var z0: float = c.z - d / 2.0
	var z1: float = c.z + d / 2.0
	k.dry = true
	k.box(c + Vector3(0, -0.04, 0), Vector3(w + 0.1, 0.12, d + 0.1), floor_of)
	k.dry = false
	_line(k, s["wall"], Vector3(x0, c.y, z0), Vector3(x1, c.y, z0), 2.0, 0.0, dye, high)
	_line(k, "plinth", Vector3(x0, c.y - 0.07, z1 + 0.12), Vector3(x1, c.y - 0.07, z1 + 0.12), 1.0, 0.0, dye)
	for x: float in [x0, x1]:
		k.piece(s["post"], Vector3(x, c.y, z0), 0.0, Vector3(1.05, high, 1.05), dye)
	k.opens = true
	_line(k, s["wall"], Vector3(x0, c.y, z1), Vector3(x1, c.y, z1), 2.0, 0.0, dye, high)
	for x: float in [x0, x1]:
		_line(k, s["wall"], Vector3(x, c.y, z0), Vector3(x, c.y, z1), 2.0, 90.0, dye, high)
		k.piece(s["post"], Vector3(x, c.y, z1), 0.0, Vector3(1.0, high * 0.84, 1.0), dye)
	k.piece("door", Vector3(c.x + door_at, c.y, z1 + 0.20), 0.0, Vector3(1.35, 1.40, 1.0), dye.merged(door(), true))
	var n: int = maxi(2, floori(w / 1.9))
	for i: int in n:
		var x: float = x0 + (i + 0.5) * w / n
		if absf(x - c.x - door_at) > 1.6:
			k.piece("window", Vector3(x, c.y + 1.20, z1 + 0.22), 0.0, Vector3(0.95, 1.28, 0.9), dye)
			k.lamp(Vector3(x, c.y + 1.3, z1 + 0.9), 2.8, Color("ffc070"), 0.9)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.24, 0.24]:
			k.piece("window", Vector3(c.x + side * (w / 2.0 + 0.22), c.y + 1.20, c.z + z * d), 90.0 * side, Vector3(0.95, 1.28, 0.9), dye)
	k.piece("lantern", Vector3(c.x + door_at + 1.2, c.y + 2.05, z1 + 0.36))
	k.lamp(Vector3(c.x + door_at + 1.2, c.y + 2.3, z1 + 0.9), 4.2, Color("ffb860"), 1.4)
	# Two courses of roof to the front, one over the other, and a plain sheet behind
	var steep: float = clampf(float(s["steep"]), 0.72, 0.95) * 0.68
	var deep: float = (d / 2.0 + 0.45) / 3.4
	var step: float = 1.5 * steep
	var m: int = maxi(1, roundi(w + 0.9))
	var one: float = (w + 0.9) / m
	for i: int in m:
		var x: float = x0 - 0.45 + (i + 0.5) * one
		k.piece(s["roof"], Vector3(x, c.y + tall - 0.10, c.z + deep * 2.7), 0.0, Vector3(one, steep, deep), dye)
		k.piece(s["roof"], Vector3(x, c.y + tall - 0.10 + step, c.z + deep), 0.0, Vector3(one, steep, deep), dye)
		k.piece(s["ridge"], Vector3(x, c.y + tall - 0.10 + step, c.z + deep), 0.0, Vector3(one, steep, deep), dye)
	var cover: String = {"roof_slate": "slate", "roof_shingle": "shingle", "roof_tile": "tile", "roof_thatch": "thatch"}[s["roof"]]
	var top: float = c.y + tall - 0.10 + step * 2.0
	k.slope(Vector3(x1 + 0.45, top, c.z), Vector3(x0 - 0.45, top, c.z), Vector3(x0 - 0.45, c.y + tall - 0.2, z0 - 0.45), Vector3(x1 + 0.45, c.y + tall - 0.2, z0 - 0.45), dye.get(cover, cover))
	for side: float in [-1.0, 1.0]:                      # gables, their boards, and a round of light in each
		var g: float = c.x + side * (w / 2.0 + 0.05)
		var a: Vector3 = Vector3(g, c.y + tall - 0.06, z1 + 0.1)
		var b: Vector3 = Vector3(g, c.y + tall - 0.06, z0 - 0.1)
		var peak: Vector3 = Vector3(g, top - 0.16, c.z)
		if side > 0.0:
			k.quad(a, peak, peak, b, s["gable"], [Vector2(0, 2.6), Vector2(d / 2.0, 0), Vector2(d / 2.0, 0), Vector2(d, 2.6)], 0.9, 1.0)
		else:
			k.quad(b, peak, peak, a, s["gable"], [Vector2(0, 2.6), Vector2(d / 2.0, 0), Vector2(d / 2.0, 0), Vector2(d, 2.6)], 0.9, 1.0)
		k.piece("window", Vector3(g + side * 0.04, c.y + tall + 0.45, c.z), 90.0 * side, Vector3(0.7, 0.75, 0.8), dye)
		var e: float = c.x + side * (w / 2.0 + 0.47)
		k.box_between(Vector3(e, top + 0.04, c.z), Vector3(e, c.y + tall - 0.2, z1 + 0.5), 0.10, 0.24, dye.get("beam_dark", "beam_dark"))
		k.box_between(Vector3(e, top + 0.04, c.z), Vector3(e, c.y + tall - 0.2, z0 - 0.5), 0.10, 0.24, dye.get("beam_dark", "beam_dark"))
	for i: int in dormers:                                # a little house front standing in the slope
		var x: float = c.x + (float(i) - (dormers - 1) / 2.0) * w / maxf(dormers, 1.6)
		var at: Vector3 = Vector3(x, c.y + tall + step * 0.60, c.z + deep * 2.1)
		k.box(at + Vector3(0, -0.5, -0.5), Vector3(1.15, 1.45, 1.1), dye.get("plaster", "plaster") if s["gable"] == "planks" else s["gable"])
		k.piece("window", at + Vector3(0, -0.12, 0.08), 0.0, Vector3(0.66, 0.74, 0.8), dye)
		k.lamp(at + Vector3(0, 0.3, 0.8), 2.4, Color("ffc070"), 0.8)
		k.at(at + Vector3(0, 0.92, -0.45), 0.0)
		for side: float in [-1.0, 1.0]:
			k.slope(Vector3(0, 0.62, 0.85 * side), Vector3(0, 0.62, -0.85 * side), Vector3(0.82 * side, -0.06, -0.85 * side), Vector3(0.82 * side, -0.06, 0.85 * side), dye.get(cover, cover))
		k.quad(Vector3(-0.62, 0, 0.56), Vector3(0, 0.56, 0.56), Vector3(0, 0.56, 0.56), Vector3(0.62, 0, 0.56), s["gable"], [Vector2(0, 0.6), Vector2(0.6, 0), Vector2(0.6, 0), Vector2(1.2, 0.6)])
		k.at(Vector3.ZERO)
	k.opens = false


## Pieces of one length laid from a to b, stretched a little so that they come out even.
static func _line(k: CitadelKit, name: String, a: Vector3, b: Vector3, length: float, yaw: float, dye: Dictionary, high: float = 1.0) -> void:
	var l: float = a.distance_to(b)
	var n: int = maxi(1, roundi(l / length))
	for i: int in n:
		k.piece(name, a.lerp(b, (i + 0.5) / n), yaw, Vector3(l / n / length, high, 1.0), dye)


## A small house nobody enters, by the walls and the roof the land gives it. No lamp: its windows are enough.
static func cottage(k: CitadelKit, p: Vector3, yaw: float, wall: String, cover: String, big: float = 1.0) -> void:
	var kind: String = {"frontier": "cottage_frontier", "highland": "cottage_highland", "sunlit": "cottage_sunlit"}[table()["by_wall"].get(wall, FIRST)]
	k.piece(kind, p, yaw, Vector3.ONE * big, _dyes(wall, cover))


static func _dyes(wall: String, cover: String) -> Dictionary:
	var out: Dictionary = {}
	if cover in ["slate", "roof", "thatch", "canvas", "leaf"]:
		var over: String = {"canvas": "hay", "leaf": "ivy"}.get(cover, cover)
		out = {"shingle": over, "slate": over, "roof": over}
	match wall:
		"planks", "logs": out["plaster"] = "planks" if wall == "planks" else "stucco"
		"moss_wall", "cliff": out["castle"] = wall
		"ashlar": out["castle"] = "ashlar"
	return out
