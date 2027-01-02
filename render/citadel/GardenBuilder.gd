class_name GardenBuilder extends RefCounted
## Builds what the Master laid out between the buildings, see Garden. A path of the settlement's own kind is not built but trodden:
## GroundBuilder lays it into the floor with the ways that are there already.


static func build(k: CitadelKit, list: Array, look: Dictionary, lamp: Color) -> void:
	for item: Dictionary in list:
		if not item["kind"] in ["way", "bare"] and ThreeTerraceCitadel.ruined(item["ward"]) <= 0.0:
			_one(k, item, look, lamp)
	k.at(Vector3.ZERO)
	k.dyed = 0


static func _one(k: CitadelKit, item: Dictionary, look: Dictionary, lamp: Color) -> void:
	var row: Dictionary = Garden.kinds()[item["kind"]]
	var at: PackedVector2Array = Garden.points(item)
	var y: float = ThreeTerraceCitadel.FLOOR[int(item["ward"])]
	if row.has("surface"):
		k.at(Vector3.ZERO)
		_strip(k, at, float(row["wide"]), y + 0.045, row["surface"])
		return
	if row.has("piece"):
		var high: float = float(row.get("high", 1.0))
		for i: int in range(1, at.size()):
			var a: Vector2 = at[i - 1]
			var b: Vector2 = at[i]
			var n: int = maxi(1, roundi(a.distance_to(b) / float(row["long"])))
			var one: float = a.distance_to(b) / n
			for j: int in n:
				var p: Vector2 = a.lerp(b, (j + 0.5) / n)
				k.at(Vector3(p.x, y, p.y), rad_to_deg(atan2(-(b - a).y, (b - a).x)))
				k.piece(row["piece"], Vector3.ZERO, 0.0, Vector3((one + 0.04) / float(row["long"]), high, 1.0), {"trim": look["lip"]} if item["kind"] == "rail" else {"ashlar": look["wall"]} if item["kind"] == "wall" else {})
		return
	k.at(Vector3(at[0].x, y, at[0].y), float(item["deg"]))
	if item["kind"] == "mark":                        # four pegs and a rope round what is to go
		var c: Array[Vector3] = [Vector3(-1.3, 0, -1.3), Vector3(1.3, 0, -1.3), Vector3(1.3, 0, 1.3), Vector3(-1.3, 0, 1.3)]
		for i: int in 4:
			k.drum(c[i], 0.07, 0.05, 0.62, "logs", "planks", 6)
			k.box_between(c[i] + Vector3(0, 0.5, 0), c[(i + 1) % 4] + Vector3(0, 0.5, 0), 0.05, 0.05, "rope")
		return
	if row.has("grows"):
		GroundBuilder._plant(k, Vector3.ZERO, look["plant"][0], 3.0, DeterministicStream.new(int(item["line"][0]) * 31 + int(item["line"][1])))
	if row.has("fire"):
		k.brazier(Vector3.ZERO, 0.85)
	if item["kind"] == "trophy":
		_trophy(k, Garden.table()["trophies"][item["hue"]])
		return
	if row.get("odd", false):
		_odd(k, item["kind"])
		return
	k.dyed = Dress.dye(item["hue"])
	for t: Array in row.get("things", []):
		k.piece(t[0], Vector3(t[1], t[2], t[3]), t[4], Vector3.ONE * float(t[5]), {"petal": "banner_blue_plain"} if item["hue"] != "" else {})
	k.dyed = 0
	if row.has("light"):
		var l: Array = row["light"]
		k.lamp(Vector3(l[0], l[1], l[2]), l[3], lamp, l[4])


## What is put down for them to make something of, see Household.
static func _odd(k: CitadelKit, kind: String) -> void:
	match kind:
		"chair":
			for p: Vector2 in [Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(-0.2, 0.2), Vector2(0.2, 0.2)]:
				k.box(Vector3(p.x, 0, p.y), Vector3(0.07, 0.45, 0.07), "dark_wood")
			k.box(Vector3(0, 0.45, 0), Vector3(0.52, 0.07, 0.52), "planks", "planks")
			for x: float in [-0.22, 0.22]:
				k.box(Vector3(x, 0.5, -0.22), Vector3(0.06, 0.75, 0.06), "dark_wood")
			for y: float in [0.72, 0.98, 1.18]:
				k.box(Vector3(0, y, -0.22), Vector3(0.42, 0.09, 0.04), "planks")
		"mirror":
			k.box(Vector3(0, 0, 0), Vector3(0.9, 0.1, 0.5), "dark_wood", "dark_wood")
			k.box(Vector3(0, 0.1, -0.04), Vector3(0.84, 1.75, 0.08), "dark_wood", "dark_wood")
			k.box(Vector3(0, 0.2, 0.012), Vector3(0.66, 1.52, 0.02), "iron", "", 0.08)
		"ball":
			for i: int in 5:
				var a: float = -PI / 2.0 + PI * i / 5.0
				k.drum(Vector3(0, 0.24 + 0.24 * sin(a), 0), maxf(0.02, 0.24 * cos(a)), maxf(0.02, 0.24 * cos(a + PI / 5.0)), 0.24 * (sin(a + PI / 5.0) - sin(a)), "canvas_red" if i % 2 == 0 else "linen", "linen", 12)
		"box":
			k.box(Vector3.ZERO, Vector3(0.9, 0.5, 0.6), "dark_wood", "planks")
			for x: float in [-0.3, 0.3]:
				k.box(Vector3(x, 0, 0), Vector3(0.08, 0.52, 0.63), "iron", "iron")
			k.box(Vector3(0, 0.28, 0.31), Vector3(0.14, 0.17, 0.05), "gold", "gold")
		"stone":
			k.box(Vector3.ZERO, Vector3(0.95, 0.14, 0.6), "ashlar", "trim")
			k.box(Vector3(0, 0.14, 0), Vector3(0.7, 1.1, 0.24), "trim", "trim")
		"pole":
			k.drum(Vector3.ZERO, 0.08, 0.07, 2.1, "logs", "planks", 7)
			for e: Array in [[1.72, 24.0, 0.46], [1.42, -38.0, -0.42], [1.14, 74.0, 0.4]]:
				var was: Transform3D = k._turn
				k._turn = was * Transform3D(Basis(Vector3.UP, deg_to_rad(e[1])), Vector3(0, e[0], 0))
				k.box(Vector3(e[2], 0, 0), Vector3(0.9, 0.2, 0.05), "planks", "planks")
				k._turn = was


## Everything that came back stands on the same two stones, so that one sees from afar what is a trophy and what is a cart.
static func _trophy(k: CitadelKit, row: Dictionary) -> void:
	k.box(Vector3.ZERO, Vector3(1.9, 0.16, 1.5), "ashlar", "trim")
	k.box(Vector3(0, 0.16, 0), Vector3(1.6, 0.12, 1.2), "trim", "trim")
	var y: float = 0.28
	for t: Array in row.get("things", []):
		k.piece(t[0], Vector3(t[1], float(t[2]) + y, t[3]), t[4], Vector3.ONE * float(t[5]))
	match row.get("shape", ""):
		"horn", "chain", "scale", "antler":
			k.piece("pillar_low", Vector3(0, y, 0), 0.0, Vector3(1.3, 0.8, 1.3))
			prize(k, row, y + 0.9)
		"crown":
			k.piece("pillar_low", Vector3(0, y, 0), 0.0, Vector3(1.3, 0.8, 1.3))
			k.piece("rug", Vector3(0, y + 0.86, 0), 0.0, Vector3(0.28, 1.0, 0.28))
			k.drum(Vector3(0, y + 0.92, 0), 0.26, 0.29, 0.13, "gold", "gold", 16)
			for i: int in 8:
				var a: float = TAU * i / 8.0
				k.drum(Vector3(cos(a) * 0.27, y + 1.04, sin(a) * 0.27), 0.05, 0.0, 0.16 if i % 2 == 0 else 0.1, "gold", "", 5)
				if i % 2 == 0:
					k.piece("shard", Vector3(cos(a) * 0.28, y + 0.95, sin(a) * 0.28), 0.0, Vector3.ONE * 0.16, {"crystal": "ember"})
		"ribs":
			for i: int in 4:
				var z: float = -0.45 + i * 0.3
				var big: float = [0.8, 1.0, 0.95, 0.7][i]
				for s: float in [-1.0, 1.0]:
					var last: Vector3 = Vector3(s * 0.15, y + 0.08, z)
					for j: int in range(1, 7):
						var a: float = j / 6.0 * PI * 0.86
						var next: Vector3 = Vector3(s * (0.25 + sin(a) * 0.55 * big), y + (1.0 - cos(a)) * 0.78 * big, z)
						k.box_between(last, next, 0.17 - j * 0.014, 0.19 - j * 0.016, "bone")
						last = next
			for i: int in 6:                                # the backbone they stand on
				k.drum(Vector3(0, y, -0.62 + i * 0.25), 0.27, 0.19, 0.2, "bone", "", 7)
		"shell":
			k.drum(Vector3(0, y, 0), 0.34, 0.62, 0.5, "bone", "dark", 9)
			for i: int in 9:
				var a: float = TAU * i / 9.0
				var h: float = [0.55, 0.2, 0.7, 0.9, 0.5, 0.15, 0.35, 0.8, 0.4][i]
				k.drum(Vector3(cos(a) * 0.5, y + 0.46, sin(a) * 0.5), 0.2, 0.0, h, "bone", "", 3)


## The thing itself, without what it stands on: a boss carries it, see BossView.
static func prize(k: CitadelKit, row: Dictionary, y: float) -> void:
	match str(row.get("shape", "")):
		"horn":
			var last: Vector3 = Vector3(-0.42, y + 0.34, 0)
			for i: int in range(1, 8):
				var a: float = i / 7.0
				var next: Vector3 = Vector3(-0.42 + 0.84 * a, y + 0.34 - sin(a * PI) * 0.26 + a * 0.16, 0)
				k.box_between(last, next, 0.07 + a * 0.15, 0.07 + a * 0.15, "gold" if i in [3, 7] else "bone")
				last = next
		"chain":
			for i: int in 12:
				var a: float = TAU * i / 12.0
				k.drum(Vector3(cos(a) * 0.34, y + 0.06 + 0.1 * (sin(a) + 1.0), sin(a) * 0.3), 0.09, 0.09, 0.05, "gold", "gold", 8)
			k.drum(Vector3(0, y + 0.02, 0.42), 0.17, 0.17, 0.06, "gold", "gold", 6)
		"scale":
			k.drum(Vector3(0, y, 0), 0.12, 0.42, 0.34, "ember", "dark", 6)
			k.drum(Vector3(0, y + 0.34, 0), 0.42, 0.06, 0.30, "ember", "", 6)
		"antler":
			var at: Vector3 = Vector3(-0.1, y, 0)
			for i: int in 4:
				var next: Vector3 = at + Vector3(0.10 + 0.05 * i, 0.26, 0.02)
				k.box_between(at, next, 0.12 - i * 0.02, 0.12 - i * 0.02, "bone")
				k.box_between(next, next + Vector3(-0.24 + 0.05 * i, 0.18, 0.05), 0.06, 0.06, "bone")
				at = next
		"crown":
			k.drum(Vector3(0, y, 0), 0.26, 0.29, 0.13, "gold", "gold", 16)
			for i: int in 8:
				var a: float = TAU * i / 8.0
				k.drum(Vector3(cos(a) * 0.27, y + 0.12, sin(a) * 0.27), 0.05, 0.0, 0.16 if i % 2 == 0 else 0.1, "gold", "", 5)
		_:
			for i: int in 3:                                # a ring of keys
				var a: float = -0.5 + i * 0.5
				k.box_between(Vector3(0, y + 0.4, 0), Vector3(sin(a) * 0.42, y + 0.02, 0.03 * i), 0.06, 0.06, "iron")
			k.drum(Vector3(0, y + 0.4, 0), 0.12, 0.12, 0.06, "iron", "", 10)


## A band of paving along a line, its corners filled.
static func _strip(k: CitadelKit, at: PackedVector2Array, wide: float, y: float, tile: String) -> void:
	var both: Array[PackedVector2Array] = sides(at, wide)
	IslandBuilder.band(k, both[0], both[1], y, tile, 0.95)


## The two edges of something this wide (half of it) along a line.
static func sides(at: PackedVector2Array, wide: float) -> Array[PackedVector2Array]:
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for i: int in at.size():
		var before: Vector2 = (at[i] - at[maxi(i - 1, 0)]).normalized()
		var after: Vector2 = (at[mini(i + 1, at.size() - 1)] - at[i]).normalized()
		var way: Vector2 = (before + after).normalized() if before + after != Vector2.ZERO else before
		var side: Vector2 = Vector2(-way.y, way.x) * wide / maxf(0.5, way.dot(after if after != Vector2.ZERO else before))
		left.append(at[i] + side)
		right.append(at[i] - side)
	return [left, right]
