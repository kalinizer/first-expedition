class_name HomeMaker extends RefCounted
## Puts together the ground an account's settlement stands on, from the seed and from the world its people come out of:
## where the three wards lie, what they are made of and held up by, what is underneath, the light, the weather and the name.
## The answer has the shape of a row of dimensions.json, with "look" for what only DimensionBuilder needs. Never saved.

const RADII: Array[float] = [22.0, 19.0, 17.5]        # of the wards, as ThreeTerraceCitadel.RING_HOME
const WIDEST: Vector2 = Vector2(104.0, 98.0)           # what the camera and the map of the wards have room for

const VERSION: int = 2          # goes into the save. Change what a seed makes, and the old way stays here under its old number.
                                # 1: three round wards, every building square to them. 2: HomePlan

static var _made: Dictionary = {}                      # "version:root" -> row


static func row(root: int, version: int = VERSION) -> Dictionary:
	var key: String = "%d:%d" % [version, root]
	if not _made.has(key):
		if _made.size() > 40:
			_made.clear()
		_made[key] = _make(root, version)
	return _made[key]


static func _make(root: int, version: int) -> Dictionary:
	var t: Dictionary = Tables.table("home_ground")
	var w: Dictionary = OneWorld.generate(root)
	var rng: DeterministicStream = DeterministicStream.derive(root, "DIMENSION", 2)
	var end: Dictionary = t["ends"][w["end"]]
	var land: Dictionary = t["lands"][w["lands"][0]["kind"]]
	# One time in five something does not follow from the ending. No world is that tidy
	var under: String = rng.pick(end["below"]) if rng.chance(0.8) else rng.pick((t["below"] as Dictionary).keys())
	var below: Dictionary = t["below"][under]
	var hold: String = rng.pick(t["holds"]["near" if below["near"] else "far"])
	var wood: Array = land["floor"]
	var form: Array = rng.pick(t["forms"])
	var out: Dictionary = {}
	if version >= 2:
		out["plan"] = HomePlan.make(root, w["lands"][0]["kind"])
		out["island"] = out["plan"]["island"]
	for i: int in 12 if version < 2 else 0:                # a layout that has room for everything, from the seed's own row of tries
		out = _wards(DeterministicStream.derive(root, "DIMENSION", 100 + i), 8.0, i == 11)
		if _furnish(DeterministicStream.derive(root, "DIMENSION", 200 + i), out, i == 11):
			break
	out.merge(_light(DeterministicStream.derive(root, "DIMENSION", 4), t, below, bool(end.get("pale", false))))
	var rule: String = rng.pick((t["rules"] as Dictionary).keys())
	out["rule"] = rule
	out["name"] = "%s %s" % [w["capital"], rng.pick(t["names"][hold])]
	out["begin"] = "This ground stands %s over %s. %s" % [t["holds_words"][hold], below["word"], t["rules"][rule]]
	var good: String = land["good"]
	var bad: String = end["bad"][0] if end["bad"][0] != good and rng.chance(0.7) or end["bad"][1] == good else end["bad"][1]
	out["gives"] = {good: float(t["gives"][good][0]), bad: float(t["gives"][bad][1])}
	out["gives_text"] = "%s %s" % [t["gives"][good][2], t["gives"][bad][3]]
	var sides: Array = []
	for i: int in 3:                                       # one hand built it, or three
		sides.append(int(form[1]) if i == 0 or rng.chance(0.45) else int(rng.pick(t["forms"])[1]))
	out["look"] = {
		"land": w["lands"][0]["kind"],
		"floor": rng.shuffled(wood), "shade": [rng.range_f(0.95, 1.2), rng.range_f(0.95, 1.2), rng.range_f(0.95, 1.2)],
		"path": land["path"], "wall": land["wall"], "lip": land["lip"], "wall_high": rng.range_f(1.6, 3.8),
		"house": [land["house"][0], land["house"][1], rng.pick(t["houses"])], "plant": rng.shuffled(land["plant"]).slice(0, 2),
		"edge": rng.pick(land["edge"]), "hold": hold, "sides": sides, "lie": rng.pick(land["lie"]), "outer": rng.range_i(2, 5) if rng.chance(0.4) else 0, "near": below["near"],
		"heart": rng.pick(t["hearts"]), "well": rng.pick(t["wells"]), "head": rng.pick(t["heads"]),
		"around": rng.pick(end["around"]), "many": rng.range_f(0.5, 1.3), "mark": rng.pick(end["mark"]), "air": rng.pick(end["air"]),
	}
	if version >= 2:                                       # the plan decides how it lies, and its outlines need no form
		var a: Dictionary = HomePlan.table()["archetypes"][out["plan"]["archetype"]]
		var last: DeterministicStream = DeterministicStream.derive(root, "DIMENSION", 7)
		out["look"].merge({"sides": [0, 0, 0], "lie": last.pick(a["lie"]), "outer": last.range_i(a["outer"][0], a["outer"][1])}, true)
		out["begin"] = "This ground lies %s, over %s. %s" % [a["word"], below["word"], t["rules"][rule]]
	return out


## Three rings that do not touch, and two flights along the lines between them. The first never leaves toward the camera:
## the lanterns stand there. plain is the arrangement that always works.
static func _wards(rng: DeterministicStream, gap: float, plain: bool) -> Dictionary:
	var at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var way: Array[float] = [270.0, 250.0]
	for i: int in 200:
		way = [rng.range_f(188.0, 352.0), rng.range_f(0.0, 360.0)]
		at[1] = Vector2.from_angle(deg_to_rad(way[0])) * (RADII[0] + RADII[1] + rng.range_f(gap, gap + 15.0))
		at[2] = at[1] + Vector2.from_angle(deg_to_rad(way[1])) * (RADII[1] + RADII[2] + rng.range_f(gap, gap + 15.0))
		if not plain and at[0].distance_to(at[2]) > RADII[0] + RADII[2] + gap and _span(at).size.x <= WIDEST.x and _span(at).size.y <= WIDEST.y \
				and Geometry2D.get_closest_point_to_segment(at[2], at[0], at[1]).distance_to(at[2]) > RADII[2] + 3.0 \
				and Geometry2D.get_closest_point_to_segment(at[0], at[1], at[2]).distance_to(at[0]) > RADII[0] + 3.0:
			break
		at = [Vector2.ZERO, Vector2.from_angle(deg_to_rad(300.0)) * 47.0, Vector2.ZERO]
		at[2] = at[1] + Vector2.from_angle(deg_to_rad(208.0)) * 43.0
		way = [300.0, 208.0]
	var box: Rect2 = _span(at)
	var shift: Vector2 = Vector2(0, -8.0) - box.get_center()
	var flights: Array = []
	for f: int in 2:
		var along: Vector2 = Vector2.from_angle(deg_to_rad(way[f]))
		var a: Vector2 = along * (RADII[f] - 2.6)
		var b: Vector2 = -along * (RADII[f + 1] - 1.4)
		flights.append([[a.x, a.y], [b.x, b.y]])
	var far: float = maxf(box.size.x * 0.98, box.size.y * 1.08) * 1.88
	return {"rings": at.map(func(p: Vector2) -> Array: return [p.x + shift.x, p.y + shift.y]), "flights": flights,
		"island": {"focus": [0, 3, -11], "distance": far, "carry_focus": [0, 3, -11], "carry_distance": far * 0.6,
			"limits": [-box.size.x / 2.0 - 6.0, -8.0 - box.size.y / 2.0 - 4.0, box.size.x + 12.0, box.size.y + 6.0]}}


# ------------------------------------------------------------------ where the buildings stand

const GAP: float = 1.5                  # between two buildings: two people wide
const EDGE: float = 3.1                 # from the wall
const LANTERNS: Vector3 = Vector3(0, 11.6, 8.7)      # of the lower ward: middle and radius


## Puts every building of all three wards somewhere of its own. Writes out["places"]: per ward {cell: [x, z]}, how far each
## has moved from where the first settlement has it, measured from the ward's middle. false when there was no room.
static func _furnish(rng: DeterministicStream, out: Dictionary, plain: bool) -> bool:
	out["places"] = [{}, {}, {}]
	if plain:
		return true
	for t: int in 3:
		var gates: Array[Vector2] = []
		for f: int in 2:
			for e: int in 2:
				if f + e == t:
					gates.append(Vector2(out["flights"][f][e][0], out["flights"][f][e][1]))
		var row: Dictionary = Tables.table("home_ground")["wards"][t]
		var done: Dictionary = {}
		for i: int in 90:
			done = _place(rng, t, row, gates)
			if not done.is_empty():
				break
		if done.is_empty():
			return false
		for pair: Array in row.get("pairs", []):      # the first of a pair is the one nearer the way in, or its price would be a lie
			if (done[pair[0]] as Rect2).get_center().distance_to(gates[0]) > (done[pair[1]] as Rect2).get_center().distance_to(gates[0]):
				var keep: Rect2 = done[pair[0]]
				done[pair[0]] = done[pair[1]]
				done[pair[1]] = keep
		for c: Array in row["cells"]:
			var by: Vector2 = (done[c[0]] as Rect2).position - (Vector2(c[1], c[2]) - Vector2(row["home"][0], row["home"][1]))
			out["places"][t][c[0]] = [by.x, by.y]
	return true


static func _place(rng: DeterministicStream, t: int, row: Dictionary, gates: Array[Vector2]) -> Dictionary:
	var left: Array = (row["cells"] as Array).duplicate()
	left.sort_custom(func(a: Array, b: Array) -> bool:
		var x: float = (a[3] - a[1]) * (a[4] - a[2])
		var y: float = (b[3] - b[1]) * (b[4] - b[2])
		return x > y or (x == y and str(a[0]) < str(b[0])))
	var out: Dictionary = {}
	var reach: float = RADII[t] - EDGE
	for c: Array in left:
		var size: Vector2 = Vector2(c[3] - c[1], c[4] - c[2])
		var big: bool = size.x * size.y > 50.0
		for i: int in 24 if big else 60:
			var r: Rect2 = Rect2(Vector2(rng.range_f(-reach, reach - size.x), rng.range_f(-reach, reach - size.y)), size)
			if big and t > 0 and (t == 2 or i % 2 == 0):      # great houses on the smaller wards stand against the wall, or nothing else has room
				var d: Vector2 = Vector2.from_angle(rng.range_f(0.0, TAU))
				r.position = _out_to(d, size, reach) - size / 2.0
			if _fits(r, t, reach, gates, out.values()):
				out[c[0]] = r
				break
		if not out.has(c[0]):
			return {}
	return out


## The middle of a rectangle pushed this way until a corner of it is at the limit.
static func _out_to(d: Vector2, size: Vector2, reach: float) -> Vector2:
	var corner: Vector2 = Vector2(size.x / 2.0 * (1.0 if d.x >= 0.0 else -1.0), size.y / 2.0 * (1.0 if d.y >= 0.0 else -1.0))
	var along: float = corner.dot(d)
	return d * (sqrt(maxf(0.0, along * along - corner.length_squared() + reach * reach)) - along - 0.01)


static func _fits(r: Rect2, t: int, reach: float, gates: Array[Vector2], others: Array) -> bool:
	for p: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		if p.length() > reach:
			return false
	if t == 0 and (r.end.y > 8.0 or _apart(r, Vector2(LANTERNS.x, LANTERNS.y)) < LANTERNS.z):      # on the first screen, and off the graves
		return false
	for g: Vector2 in gates:
		if _apart(r, g) < 2.9:
			return false
	for o: Rect2 in others:
		if o.grow(GAP).intersects(r):
			return false
	return true


static func _apart(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


static func _span(at: Array[Vector2]) -> Rect2:
	var box: Rect2 = Rect2(at[0] - Vector2.ONE * RADII[0], Vector2.ONE * RADII[0] * 2.0)
	for i: int in [1, 2]:
		box = box.merge(Rect2(at[i] - Vector2.ONE * RADII[i], Vector2.ONE * RADII[i] * 2.0))
	return box


## Sky, light, stone and what is below, in colours that belong together. The light itself stays near white, or faces could not be read.
static func _light(rng: DeterministicStream, t: Dictionary, below: Dictionary, pale: bool) -> Dictionary:
	var hue: float = rng.randf01()                            # of the air
	var other: float = fposmod(hue + rng.pick([0.5, 0.42, 0.58, 0.33, 0.12]) + rng.range_f(-0.04, 0.04), 1.0)      # and of what shines
	var hex: Callable = func(h: float, s: float, v: float) -> String: return Color.from_hsv(fposmod(h, 1.0), s, v).to_html(false)
	var noon: String = hex.call(hue, rng.range_f(0.10, 0.22) if pale else rng.range_f(0.16, 0.42), rng.range_f(0.66, 0.84))
	var sky: Array = [noon, hex.call(rng.pick([0.10, 0.13, hue]), rng.range_f(0.05, 0.17), 1.0), hex.call(other, rng.range_f(0.30, 0.55), rng.range_f(0.50, 0.68)),
		hex.call(rng.range_f(0.0, 0.11) if rng.chance(0.7) else other, rng.range_f(0.32, 0.52), 1.0), hex.call(hue + rng.range_f(-0.06, 0.06), rng.range_f(0.45, 0.68), rng.range_f(0.17, 0.25))]
	var stone: Color = Color.from_hsv(rng.randf01(), rng.range_f(0.03, 0.10) if pale else rng.range_f(0.05, 0.24), 1.0)
	var lift: float = 1.0 / maxf(0.6, stone.get_luminance())
	var ground: Callable = func(h: float, r: Array) -> String: return hex.call(h, rng.range_f(r[0], r[1]), rng.range_f(r[2], r[3]))
	var mode: int = int(below["mode"])
	var deep: float = [hue, other, hue, rng.pick([0.08, 0.10, hue]), hue, rng.pick([0.25, 0.33, 0.12, 0.85]), hue, hue][mode]
	return {"skies": [sky], "wash": [stone.r * lift, stone.g * lift, stone.b * lift], "saturation": rng.range_f(0.66, 1.05), "lamps": [rng.pick(t["lamps"])],
		"below": {"mode": mode, "near": below["near"], "deep": ground.call(deep, below["deep"]), "line": ground.call(other if mode in [1, 6] else deep, below["line"]), "haze": Color(noon).darkened(0.30).to_html(false)}}
