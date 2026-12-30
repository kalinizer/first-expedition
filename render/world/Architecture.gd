class_name Architecture extends RefCounted
## How people build here. Three ways, each with its own walls, posts, roofs and colours; the land a Master was given decides
## which (data/architecture.json), so it is the same for that account for ever. FacilityBuilder says what a building is for,
## this says what it is built of and puts the pieces together: a roof lies on walls, walls stand between posts, posts on stone.

const FIRST: String = "highland"          # the first settlement, which has no land

static var _way: String = ""


static func table() -> Dictionary:
	return Tables.table("architecture")


## "frontier", "highland" or "sunlit".
static func way() -> String:
	if not ThreeTerraceCitadel.dimension.begins_with(HomeDimension.OWN):
		return FIRST
	var wall: String = HomeDimension.row(ThreeTerraceCitadel.dimension)["look"]["house"][0]
	return table()["by_wall"].get(wall, FIRST)


static func style() -> Dictionary:
	return table()["ways"][way()]


## An open house: a tall back and stepped sides under half a roof, so that whoever works inside is seen from above.
## c is the middle of its floor, w wide and d deep. grade 1 to 3: plain, better, best.
static func house(k: CitadelKit, c: Vector3, w: float, d: float, grade: int, floor_of: String = "") -> void:
	var s: Dictionary = style()
	var dye: Dictionary = (s["dye"] as Dictionary).merged(s["grades"][clampi(grade, 1, 3) - 1], true)
	var back: float = c.z - d / 2.0
	var y: float = c.y
	var tall: float = float(s["tall"])
	k.box(c + Vector3(0, -0.04, 0), Vector3(w + 0.1, 0.12, d + 0.1), floor_of if floor_of != "" else s["floor"])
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
