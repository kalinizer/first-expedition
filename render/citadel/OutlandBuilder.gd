class_name OutlandBuilder extends RefCounted
## What stands on land that was won outside the old wall, see Outland: a field, the graves, planks out over the edge; and the
## stakes round a piece they are still at.

const OVER: float = 5.2                     # how far the planks go beyond the wall


static func build(k: CitadelKit, look: Dictionary, _lamp: Color) -> void:
	for l: Dictionary in ThreeTerraceCitadel.land:
		if not l["done"]:
			_staked(k, l)
		elif l["use"] != "":
			var at: Transform3D = frame(l["use"])
			k.at(at.origin, rad_to_deg(at.basis.get_euler().y))
			match l["use"]:
				"field":
					_field(k, look)
				"graves":
					_graves(k, l.get("dead", []))
				_:
					_planks(k, l, look)
	k.at(Vector3.ZERO)


## The middle of a use and how it lies: x along the wall, z out of it. The graves lie as the camera looks at them.
static func frame(use: String) -> Transform3D:
	var cell: Dictionary = ThreeTerraceCitadel._plan["cells"]["0/" + use]
	var at: Vector2 = cell["at"]
	var out: Vector2 = (at - Vector2(ThreeTerraceCitadel.RING[0].x, ThreeTerraceCitadel.RING[0].y)).normalized()
	var yaw: float = cell["yaw"]
	if use != "graves":
		yaw += roundf((atan2(out.x, out.y) - yaw) / (PI / 2.0)) * PI / 2.0
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, ThreeTerraceCitadel.FLOOR[0], at.y))


static func has(use: String) -> bool:
	return ThreeTerraceCitadel.planned() and (ThreeTerraceCitadel._plan["cells"] as Dictionary).has("0/" + use)


## Where people are there: [place, the way they face, what they do].
static func spots(wish: String) -> Array:
	var out: Array = []
	if wish == "Mourn" and has("graves"):
		var size: Vector2 = _toward_us("graves")
		for i: int in 3:                                 # before the first, the second and the last stone of the front row
			var at: Vector3 = _stone(size, maxi(3, floori(size.x / 1.2)), [0, 1, maxi(3, floori(size.x / 1.2)) - 1][i])
			out.append(_spot(["graves", at.x, at.z + 1.0], -1.0, "kneel"))
	elif wish == "Own" and has("field"):
		out.append(_spot(["field", -1.9, 0.0], 1.0, "dig"))
		out.append(_spot(["field", 1.7, 0.0], -1.0, "dig"))
	if wish in ["Rest", "Lounge", "Own", "Brood"]:
		for use: String in ["jetty", "lookout"]:
			if has(use):
				out.append(_spot([use, -0.8, 0.9], 1.0, "sit"))
				out.append(_spot([use, 0.8, 0.9], 1.0, "sit"))
	return out


static func _spot(s: Array, face: float, pose: String) -> Array:
	var f: Transform3D = frame(s[0])
	var way: Vector3 = f.basis * Vector3(0, 0, face)
	return [f * Vector3(s[1], 0, s[2]), Vector2(way.x, way.z), pose]


static func _field(k: CitadelKit, look: Dictionary) -> void:
	var size: Array = Outland.uses()["field"]["size"]
	var wide: float = size[0]
	var deep: float = size[1]
	var rng: DeterministicStream = DeterministicStream.new(int(ThreeTerraceCitadel.variant["scatter"]) + 7)
	var crop: String = {"reed": "reeds", "cap": "mushroom"}.get(look["plant"][0], "sheaf")
	for i: int in 5:
		var z: float = (i - 2) * deep / 5.0
		if i == 2:
			continue                                 # the row people walk in
		k.box(Vector3(0, 0, z), Vector3(wide - 0.5, 0.13, 0.62), Land.earth(), Land.earth())
		for j: int in 9:
			var x: float = (j - 4) * (wide - 1.2) / 8.0 + rng.range_f(-0.1, 0.1)
			var big: float = rng.range_f(0.75, 1.0)
			if i % 3 == 0:
				k.piece("bush", Vector3(x, 0.05, z), rng.range_f(0, 360), Vector3.ONE * big * 0.5)
			else:
				k.piece(crop, Vector3(x, 0.1, z), rng.range_f(0, 360), Vector3.ONE * big * (1.7 if crop == "sheaf" else 0.7))
	for s: float in [-1.0, 1.0]:
		k.piece("fence", Vector3(s * wide / 2.0, 0, -deep / 4.0), 90.0, Vector3(deep / 4.0, 0.8, 1.0))
		k.piece("fence", Vector3(s * wide / 2.0, 0, deep / 4.0), 90.0, Vector3(deep / 4.0, 0.8, 1.0))
	k.piece("bucket", Vector3(wide / 2.0 - 0.8, 0, 0.1), 0.0)


## One stone for everybody who was lost, and after the first dozen no more: the rest have their lantern. The stones look toward
## the camera on whatever side of the settlement they are, or one would see a row of edges.
static func _graves(k: CitadelKit, dead: Array) -> void:
	var size: Vector2 = _toward_us("graves")
	var wide: int = maxi(3, floori(size.x / 1.2))
	for i: int in dead.size():
		var at: Vector3 = _stone(size, wide, i)
		_grave(k, at, str(dead[i]), i)
		if i % 3 == 0:
			k.piece("flowers", at + Vector3(0.15, 0, 0.5), i * 40.0, Vector3.ONE * 0.7)


## Each people marks the place in its own way: see Customs.
static func _grave(k: CitadelKit, at: Vector3, people: String, i: int) -> void:
	var lean: float = 0.02 * ((i * 7) % 5 - 2)
	match people:
		"courts", "gates":                     # a high slab on a step, and something that smokes before it
			k.box(at, Vector3(0.66, 0.14, 0.5), "castle", "castle")
			k.box(at + Vector3(lean, 0.14, -0.06), Vector3(0.34, 0.92, 0.2), "castle", "castle")
			k.drum(at + Vector3(0, 0.14, 0.17), 0.07, 0.09, 0.09, "clay", "dirt")
		"pulo":                                # a low white box and a cross of wood
			k.box(at, Vector3(0.6, 0.26, 0.9), "linen", "linen")
			k.box(at + Vector3(0, 0.26, -0.32), Vector3(0.07, 0.78, 0.06), "dark_wood", "dark_wood")
			k.box(at + Vector3(0, 0.72, -0.32), Vector3(0.44, 0.07, 0.06), "dark_wood", "dark_wood")
		"longship":                            # stones in the shape of a boat, the one at the bow the highest
			for n: int in 10:
				var a: float = TAU * n / 10.0
				var bow: float = absf(sin(a))
				k.box(at + Vector3(cos(a) * 0.4 * (1.0 - 0.55 * bow * bow), 0, sin(a) * 0.72), Vector3(0.14, 0.16 + 0.34 * bow * bow, 0.12), "castle", "castle")
		"riders":                              # a heap of stones with a pole in it, and a blue cloth on that
			for n: int in 9:
				var r: float = 0.34 - 0.15 * (n / 5) - 0.1 * (n / 8)
				k.box(at + Vector3(cos(n * 1.4) * r, 0.17 * (n / 5) + 0.14 * (n / 8), sin(n * 1.4) * r), Vector3(0.3, 0.2, 0.26), "castle", "castle")
			k.box(at + Vector3(0, 0.3, 0), Vector3(0.05, 0.95, 0.05), "dark_wood", "dark_wood")
			k.box(at + Vector3(0.15, 0.98, 0), Vector3(0.26, 0.2, 0.05), "banner_blue_plain", "banner_blue_plain")
		"river":                               # steps, each smaller than the one under it
			for n: int in 4:
				k.box(at + Vector3(0, 0.2 * n, 0), Vector3(0.92 - 0.23 * n, 0.2, 0.92 - 0.23 * n), "sand", "sand")
		"rings":                               # one tall stone nobody has cut
			k.drum(at + Vector3(lean * 2.0, 0, 0), 0.27, 0.13, 1.3, "castle", "castle", 5)
		"forum":                               # a pillar that was broken on purpose
			k.box(at, Vector3(0.56, 0.16, 0.56), "castle", "castle")
			k.drum(at + Vector3(0, 0.16, 0), 0.19, 0.17, 0.72, "castle", "castle", 10)
			k.drum(at + Vector3(0.05, 0.88, 0), 0.16, 0.06, 0.13, "castle", "castle", 7)
		"terraces":                            # a little house of stones without mortar, with an open door
			for side: float in [-1.0, 1.0]:
				k.box(at + Vector3(side * 0.28, 0, 0), Vector3(0.2, 0.5, 0.6), "castle", "castle")
			k.box(at + Vector3(0, 0, -0.22), Vector3(0.4, 0.5, 0.16), "castle", "castle")
			k.box(at + Vector3(0, 0.5, 0), Vector3(0.9, 0.13, 0.74), "castle", "castle")
		"gardens":                             # a flat stone among flowers
			k.box(at, Vector3(0.62, 0.12, 0.95), "castle", "castle")
			for side: float in [-1.0, 1.0]:
				k.piece("flowers", at + Vector3(side * 0.5, 0, 0.1), side * 50.0, Vector3.ONE * 0.6)
		_:
			k.piece("grave", at, 3.0 * ((i * 7) % 5 - 2), Vector3.ONE * (1.15 + 0.06 * ((i * 3) % 4)))


static func _stone(size: Vector2, wide: int, i: int) -> Vector3:
	return Vector3((i % wide - (wide - 1) / 2.0) * 1.2, 0, -size.y / 2.0 + 0.7 + (i / wide) * 2.0)


## How wide and deep a use is as the camera sees it.
static func _toward_us(use: String) -> Vector2:
	return ThreeTerraceCitadel._plan["cells"]["0/" + use]["size"]


static func _planks(k: CitadelKit, l: Dictionary, look: Dictionary) -> void:
	var size: Array = Outland.uses()[l["use"]]["size"]
	var wide: float = size[0]
	var from: float = -float(size[1]) / 2.0
	var f: Transform3D = frame(l["use"])
	var line: PackedVector2Array = ThreeTerraceCitadel.OUTLINE[0]
	var way: int = l["way"]
	var wall: Vector3 = f.affine_inverse() * Vector3(line[way].x, f.origin.y, line[way].y)
	var end: float = wall.z + OVER
	var n: int = roundi((end - from) / 0.5)
	for i: int in n:
		var z: float = lerpf(from, end, (i + 0.5) / n)
		k.box(Vector3(0.05 * ((i * 7) % 3 - 1), 0.02, z), Vector3(wide - 0.14 * ((i * 5) % 3), 0.1, (end - from) / n * 0.93), "planks", "planks", 0.0, 0.9)
	var down: float = SceneryBuilder._down(look) - 0.5 - f.origin.y
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (wide / 2.0 - 0.3), -0.3, (wall.z + end) / 2.0), Vector3(0.24, 0.3, OVER), "dark_wood")
		for z: float in [wall.z + 1.4, end - 0.3]:
			k.drum(Vector3(s * (wide / 2.0 - 0.3), down, z), 0.24, 0.17, 0.75 - down, "dark_wood", "logs", 7)
		if l["use"] == "lookout":
			k.piece("railing", Vector3(s * (wide / 2.0 - 0.1), 0.1, (wall.z + end) / 2.0), 90.0, Vector3(OVER / 2.0, 1.0, 1.0))
		# the wall is open where the planks go through, and closed again with a rail up to where it stands
		var corner: Vector3 = f.affine_inverse() * Vector3(line[posmod(way - 1, 48)].x, f.origin.y, line[posmod(way - 1, 48)].y)
		if signf(corner.x) != s:
			corner = f.affine_inverse() * Vector3(line[posmod(way + 1, 48)].x, f.origin.y, line[posmod(way + 1, 48)].y)
		var near: Vector3 = Vector3(s * wide / 2.0, 0, wall.z)
		var gap: Vector3 = corner - near
		k.piece("railing", (corner + near) / 2.0, rad_to_deg(atan2(-gap.z, gap.x)), Vector3(gap.length() / 2.0, 1.0, 1.0))
	if l["use"] == "lookout":
		k.piece("railing", Vector3(0, 0.1, end - 0.1), 0.0, Vector3(wide / 2.0, 1.0, 1.0))
	else:
		k.piece("barrel", Vector3(-wide / 2.0 + 0.5, 0.1, end - 1.6), 0.0, Vector3.ONE * 0.8)
		k.drum(Vector3(wide / 2.0 - 0.35, 0.1, end - 0.9), 0.12, 0.1, 0.6, "logs", "logs", 7)
	k.piece("lantern", Vector3(wide / 2.0 - 0.3, 0.8, end - 0.3), 0.0)


## Whether a field, the graves or planks are here.
static func used(p: Vector2, near: float) -> bool:
	return Outland.uses().keys().any(func(use: String) -> bool: return has(use) and HomePlan._apart(Layout.corners(ThreeTerraceCitadel._plan["cells"]["0/" + use]), p) < near)


## Whether the wall is open at this spot, because planks go through.
static func open_at(p: Vector2) -> bool:
	for l: Dictionary in ThreeTerraceCitadel.land:
		if l["done"] and Outland.planks(l["use"]):
			var line: PackedVector2Array = ThreeTerraceCitadel.OUTLINE[0]
			for d: int in [-1, 0]:
				if p.distance_to((line[posmod(int(l["way"]) + d, 48)] + line[posmod(int(l["way"]) + d + 1, 48)]) / 2.0) < 0.2:
					return true
	return false


## Poles and rope where the new wall will be, and what they bring for it on the inside of the old one.
static func _staked(k: CitadelKit, l: Dictionary) -> void:
	var middle: Vector2 = Vector2(ThreeTerraceCitadel.SEED_RING[0].x, ThreeTerraceCitadel.SEED_RING[0].y)
	var at: Vector2 = ThreeTerraceCitadel.SEED_OUTLINE[0][l["way"]]
	var y: float = ThreeTerraceCitadel.FLOOR[0]
	var new: PackedVector2Array = Outland.grown(ThreeTerraceCitadel.SEED_OUTLINE[0], middle, l["way"])
	var before: Vector3 = Vector3.ZERO
	k.at(Vector3.ZERO)
	for d: int in range(-Outland.REACH, Outland.REACH + 1):
		var p: Vector2 = new[posmod(int(l["way"]) + d, 48)]
		var top: Vector3 = Vector3(p.x, y + 0.9, p.y)
		k.drum(Vector3(p.x, y - 6.0, p.y), 0.13, 0.09, 7.0, "logs", "planks", 6)
		if before != Vector3.ZERO:
			k.box_between(before, top, 0.06, 0.06, "rope")
		before = top
	var inward: Vector2 = (middle - at).normalized()
	var heap: Vector2 = at + inward * 1.6
	k.at(Vector3(heap.x, y, heap.y), rad_to_deg(atan2(-inward.x, -inward.y)))
	k.piece("block_pile", Vector3(-1.6, 0, 0), 10.0, Vector3.ONE * 0.8)
	k.piece("lumber", Vector3(1.5, 0, 0.1), -8.0, Vector3.ONE * 0.8)


## Where the people with shovels stand for it: inside the old wall, in front of the heaps.
static func dig_at(way: int) -> Vector3:
	var middle: Vector2 = Vector2(ThreeTerraceCitadel.SEED_RING[0].x, ThreeTerraceCitadel.SEED_RING[0].y)
	var at: Vector2 = ThreeTerraceCitadel.SEED_OUTLINE[0][way].move_toward(middle, 3.6)
	return Vector3(at.x, ThreeTerraceCitadel.FLOOR[0], at.y)
