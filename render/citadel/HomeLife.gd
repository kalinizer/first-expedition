class_name HomeLife extends Node3D
## Where people are seen to do what core/ai/Hearth.gd says they do, and the few things that stand there for it: dice and chimes at the
## fire, a tub, a brazier for the watch. It also says whose line it is now. Only for show: it reads the session and never changes it.

const WATER: float = 0.8              # how high it stands in the tub
const BREAK: float = 7.0               # after the last line, before the first is heard again
const AGAIN: float = 26.0              # from one playing of the tune to the next

var seen: Dictionary = {}              # see Hearth.seen
var _lines: Array = []
var _at: int = 0
var _left: float = 2.0
var _things: Node3D
var _tub: Vector3 = Vector3.INF
var _steam: CitadelAir
var _plays_at: Vector3 = Vector3.INF
var _plays_in: float = 1.5
var _rung: int = -1                    # the day the gate was last heard shutting
var _answer: float = -1.0              # until the village rings back
var _bow: MeshInstance3D


## Works out who goes where for this hour: hero id -> {kind, at, face, do}. busy: whoever has somewhere else to be.
func look(s: GameSession, busy: Callable, bed_of: Callable) -> Dictionary:
	seen = Hearth.seen(s)
	_lines = Hearth.spoken(s, seen)
	_at = 0
	_left = 2.0
	_tub = Vector3.INF
	_plays_at = Vector3.INF
	var out: Dictionary = {}
	var k: CitadelKit = CitadelKit.new()
	var any: bool = false
	var taken: Array[Vector3] = []
	for id: String in seen:
		if busy.call(id):
			continue
		var row: Dictionary = seen[id]
		var spot: Array = []
		match row["at"]:
			"fire", "play":
				spot = _by_the_fire(int(row["n"]), taken)
				if spot[2] == "stand" and Customs.on_heels(s, id):
					spot[2] = "kneel"
			"roof":
				var roofs: Array = eaves()
				if int(row["n"]) / 2 < roofs.size():
					var r: Dictionary = roofs[int(row["n"]) / 2]
					var side: float = -0.45 if int(row["n"]) % 2 == 0 else 0.45
					spot = [r["at"] + r["along"] * side, (Vector2(-signf(side) * 0.5, 1.0)).normalized(), "stand"]
			"snow":
				spot = [CitadelCrowd._near(_first("Talk"), _all_spots()), Vector2(1, 0.3).normalized(), "shovel"]
			"watch":
				var post: Vector3 = lookout()
				if post.is_finite():
					spot = [post + Vector3(-0.62 if int(row["n"]) == 0 else 0.62, 0, 0), Vector2(0.45 if int(row["n"]) == 0 else -0.45, 1).normalized(), "stand"]
					if int(row["n"]) == 0:
						k.brazier(post + Vector3(0, 0, -0.75), 0.7)
						any = true
			"bath":
				_tub = tub()
				if _tub.is_finite():
					spot = [_tub, Vector2(0.3, 1).normalized(), "bath"]
					_staves(k, _tub)
					k.bench(_tub + Vector3(1.25, 0, 0.2), 0.7)
					k.box(_tub + Vector3(1.25, 0.42, 0.2), Vector3(0.4, 0.16, 0.3), "linen", "linen")
					any = true
			"work":
				var i: int = int(SmallWorks.now(s)["at"])
				if i < HouseholdView.WORKS.size() and HouseholdView.WORKS[i].is_finite():
					spot = [HouseholdView.WORKS[i] + Vector3(0.25, 0, 1.15), Vector2(-0.2, -1).normalized(), {"roof": "hammer", "bed": "dig", "scarf": "stand", "house": "saw", "bench": "saw"}[row["kind"]]]
			"scene":
				if row["where"] == "fire":
					spot = _by_the_fire(4 if row["pose"] == "kneel" else int(row["n"]), taken)        # beside the log, not on it
					if spot[2] == "stand" and (row["pose"] == "kneel" or Customs.on_heels(s, id)):
						spot[2] = "kneel"
				elif HouseholdView.PLACES.get(row["where"], Vector3.INF).is_finite():
					# In a loose half circle that is open to whoever looks on
					var mid: Vector3 = HouseholdView.PLACES[row["where"]]
					var many: int = int(row["of"])
					var turn: float = PI * (0.5 if many == 1 else 1.0 - float([0, many - 1, 1, 2][int(row["n"])]) / (many - 1))
					var off: Vector3 = Vector3(cos(turn) * 0.85, 0, -sin(turn) * 0.55)
					spot = [mid + off, Vector2(0.3, 1).normalized() if many == 1 else Vector2(-off.x, 0.25).normalized(), "talk" if row["pose"] in ["", "lie"] else row["pose"]]
			"stall":
				if HouseholdView.STALL.is_finite():
					spot = [HouseholdView.STALL + Vector3([-1.7, 1.0, -0.9, 1.9][int(row["n"]) % 4], 0, 0.95 + 0.12 * (int(row["n"]) % 2)), Vector2(0.1 * (int(row["n"]) % 3 - 1), -1).normalized(), "stand"]
			"carry":
				var ends: Dictionary = HouseholdView.carry_between(row, int(row["n"]))
				if not ends.is_empty():
					out[id] = {"kind": "carry", "at": ends["from"], "to": ends["to"], "face": Vector2(0, 1), "do": "stand"}
			"odd":
				for i: Dictionary in Household.odd_things(s):
					if i["kind"] == row["kind"]:
						var by: Vector3 = Vector3(Garden.points(i)[0].x, ThreeTerraceCitadel.FLOOR[int(i["ward"])], Garden.points(i)[0].y)
						var at: Vector3 = CitadelCrowd._near(by, taken)
						spot = [at, Vector2(by.x - at.x, by.z - at.z).normalized(), "stand"]
			"bed":
				spot = bed_of.call(id)
			"fetch":
				var bed: Array = bed_of.call(row["with"])
				if not bed.is_empty():
					var foot: Vector2 = (bed[1] as Vector2).normalized()
					spot = [bed[0] + Vector3(foot.x, 0, foot.y) * 1.35, -foot, "talk"]
		if spot.is_empty():
			continue
		taken.append(spot[0])
		out[id] = {"kind": row["at"], "at": spot[0], "face": spot[1], "do": spot[2]}
		if row["at"] == "play":
			_plays_at = spot[0]
			_plays_in = 1.5
			var ahead: Vector3 = Vector3(spot[1].x, 0, spot[1].y).normalized()
			_chimes(k, spot[0] + ahead * 0.62)
			any = true
		elif row["what"] == "dice" and int(row["n"]) == 0:
			_dice(k, (_seats()[0][0] + _seats()[1][0]) * 0.5 + Vector3(0, 0, 0.62) if _seats().size() > 1 else spot[0] + Vector3(0, 0, 0.6))
			any = true
	for thing: Dictionary in Scenes.things(s):
		var by: Vector3 = HouseholdView.PLACES.get(thing["at"], Vector3.INF)
		if thing["at"] == "fire" and not _seats().is_empty():
			by = (_seats()[0][0] + _seats()[1][0]) * 0.5
		if by.is_finite():
			_lay(k, thing["thing"], by + Vector3(0, 0, 0.45))
			any = true
	if _things != null:
		_things.queue_free()
		_things = null
	if any:
		_things = k.node()
		add_child(_things)
	var barred: Dictionary = s.hearth.get("barred", {})
	if s.clock.hour_of_day() == Lasting.BARS and int(barred.get("day", 0)) == s.clock.day() and _rung != s.clock.day():
		_rung = s.clock.day()
		_answer = 2.6 if Lasting.answered(s) else -1.0
		Sound.play("bell", -17.0, 1.0, true)
	_arch(Scenes.now(s).get("k", "") == "rainbow")
	if _steam != null:
		_steam.queue_free()
		_steam = null
	if _tub.is_finite():
		_steam = CitadelAir.new()
		add_child(_steam)
		_steam.steam(_tub + Vector3(0, WATER + 0.1, 0))
	return out


## Who speaks now: {who, text}, or {} in between.
func line() -> Dictionary:
	return _lines[_at] if _at < _lines.size() else {}


## heard: how loud something is from where one looks, or -INF. here: whether somebody has got where they were going.
func go_on(delta: float, heard: Callable, here: Callable) -> void:
	if delta <= 0.0:
		return
	if _answer > 0.0:
		_answer -= delta
		if _answer <= 0.0:
			Sound.play("bell", -25.0, 0.84, true)
	if not _lines.is_empty():
		_left -= delta
		if _left <= 0.0:
			_at = (_at + 1) % (_lines.size() + 1)
			_left = Talk.seconds(_lines[_at]["text"]) if _at < _lines.size() else BREAK
	if _plays_at.is_finite() and seen.keys().any(func(id: String) -> bool: return seen[id]["at"] == "play" and here.call(id)):
		_plays_in -= delta
		if _plays_in <= 0.0:
			_plays_in = AGAIN
			var db: float = heard.call(_plays_at)
			if is_finite(db):
				Sound.tune(Hearth.melody(GameState.session), db)


## A rainbow behind the houses, for as long as they look at it.
func _arch(on: bool) -> void:
	if _bow != null:
		_bow.queue_free()
		_bow = null
	if not on or not (HouseholdView.PLACES.get("yard", Vector3.INF) as Vector3).is_finite():
		return
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands: Array[Color] = [Color(0.5, 0.3, 0.8, 0.0), Color(0.42, 0.34, 0.85, 0.3), Color(0.25, 0.6, 0.8, 0.32), Color(0.35, 0.75, 0.35, 0.34), Color(0.95, 0.85, 0.3, 0.36),
		Color(0.95, 0.55, 0.2, 0.34), Color(0.9, 0.25, 0.2, 0.28), Color(0.9, 0.2, 0.2, 0.0)]
	var mid: Vector3 = HouseholdView.PLACES["yard"] + Vector3(5, -5, -12)          # where the camera has it over the roofs
	for i: int in 48:
		for n: int in bands.size() - 1:
			for c: Array in [[i, n], [i + 1, n], [i + 1, n + 1], [i, n], [i + 1, n + 1], [i, n + 1]]:
				var turn: float = PI * float(c[0]) / 48.0
				var colour: Color = bands[c[1]]
				colour.a *= smoothstep(0.0, 0.5, sin(turn))          # it has no feet
				tool.set_color(colour)
				tool.add_vertex(mid + Vector3(cos(turn), sin(turn), 0) * (15.0 + 0.34 * c[1]))
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	_bow = MeshInstance3D.new()
	_bow.mesh = tool.commit()
	_bow.material_override = m
	_bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bow)


## The one thing a moment is about, on the ground in front of them. Roughly as large as life, so that one can tell what it is from above.
static func _lay(k: CitadelKit, thing: String, p: Vector3) -> void:
	k.at(p)
	match thing:
		"stool":
			k.drum(Vector3(0, 0.36, 0), 0.24, 0.24, 0.07, "planks", "planks")
			for i: int in 3:
				k.box(Vector3(cos(TAU * i / 3.0) * 0.16, 0, sin(TAU * i / 3.0) * 0.16), Vector3(0.06, 0.37, 0.06), "dark_wood")
		"bench":
			k.box(Vector3(0, 0.34, 0), Vector3(1.25, 0.08, 0.34), "planks", "planks")
			k.box(Vector3(-0.45, 0, 0), Vector3(0.1, 0.34, 0.28), "dark_wood")
			k.box(Vector3(0.5, 0, 0.03), Vector3(0.1, 0.34, 0.2), "dark_wood")
			k.box(Vector3(0.62, 0, 0.2), Vector3(0.16, 0.1, 0.16), "castle")           # the stone under the short leg
		"broom":
			k.box_between(Vector3(-0.5, 0.05, 0.1), Vector3(0.35, 0.08, 0), 0.05, 0.05, "planks")
			k.box_between(Vector3(0.3, 0.09, 0), Vector3(0.66, 0.09, -0.03), 0.16, 0.24, "thatch")
		"pot":
			k.drum(Vector3.ZERO, 0.16, 0.23, 0.3, "clay", "dirt")
			k.box_between(Vector3(0, 0.3, 0), Vector3(0.1, 0.62, 0.02), 0.03, 0.03, "dark_wood")
			k.box_between(Vector3(0.05, 0.45, 0), Vector3(-0.13, 0.55, 0), 0.025, 0.025, "dark_wood")
		"pot_big":
			k.drum(Vector3.ZERO, 0.3, 0.36, 0.42, "iron", "iron")
		"crate":
			k.crate(Vector3(-0.2, 0, 0), 0.5, 0.2)
			k.crate(Vector3(0.38, 0, 0.1), 0.36, -0.3)
		"ladder":
			for x: float in [-0.22, 0.22]:
				k.box_between(Vector3(x, 0, 0.1), Vector3(x, 2.5, -0.55), 0.07, 0.07, "planks")
			for i: int in 7:
				var up: float = (i + 1) / 8.0
				k.box(Vector3(0, 2.5 * up, 0.1 - 0.65 * up), Vector3(0.44, 0.05, 0.05), "planks")
		"barrel":
			k.barrel(Vector3.ZERO, 0.9, "water")
		"bucket":
			k.drum(Vector3.ZERO, 0.15, 0.21, 0.3, "planks", "water")
		"bread":
			k.box(Vector3.ZERO, Vector3(0.8, 0.5, 0.5), "planks", "planks")
			k.drum(Vector3(-0.15, 0.5, 0), 0.17, 0.11, 0.13, "dark_wood", "clay")
			k.drum(Vector3(0.2, 0.5, 0.05), 0.14, 0.09, 0.11, "dark_wood", "clay")
		"candle":
			k.box(Vector3.ZERO, Vector3(0.34, 0.5, 0.34), "dark_wood", "planks")
			k.drum(Vector3(0, 0.5, 0), 0.05, 0.045, 0.16, "linen", "linen", 6, 0.5)
			k.lamp(Vector3(0, 0.85, 0), 2.6, Color("ffc27a"), 0.9, true)
		"cards":
			k.box(Vector3.ZERO, Vector3(0.6, 0.34, 0.42), "planks", "planks")
			for i: int in 5:
				k.box(Vector3(-0.2 + 0.1 * i, 0.34, 0.05 * sin(i * 2.3)), Vector3(0.07, 0.012, 0.1), "linen", "linen", 0.06)
		"boots":
			for x: float in [-0.14, 0.16]:
				k.box(Vector3(x, 0, 0), Vector3(0.12, 0.26, 0.13), "dark_wood", "dark_wood")
				k.box(Vector3(x, 0, 0.12), Vector3(0.12, 0.1, 0.18), "dark_wood", "dark_wood")
		"book", "paper":
			k.box(Vector3.ZERO, Vector3(0.5, 0.55, 0.38), "planks", "planks")
			k.box(Vector3(0, 0.55, 0), Vector3(0.34, 0.05 if thing == "book" else 0.012, 0.24), "dark_wood" if thing == "book" else "linen", "linen", 0.06)
		"bundle":
			k.drum(Vector3.ZERO, 0.24, 0.12, 0.26, "linen", "linen")
		"boards":                              # across the mud, two of them sunk in already
			for i: int in 6:
				k.box(Vector3(-1.5 + 0.58 * i, [0.02, 0.03, -0.03, 0.03, 0.01, -0.04][i], 0.12 * sin(i * 2.1)), Vector3(0.46, 0.07, 1.5), "planks", "planks")
		"bird":                                # the one that stayed, on a post
			k.box(Vector3(0, 0, 0), Vector3(0.11, 1.25, 0.11), "dark_wood", "dark_wood")
			k.drum(Vector3(0, 1.27, 0), 0.06, 0.1, 0.1, "dark_wood", "dark_wood", 7)
			k.drum(Vector3(0, 1.37, 0), 0.1, 0.05, 0.1, "dark_wood", "dark_wood", 7)
			k.drum(Vector3(0.07, 1.45, 0.03), 0.06, 0.05, 0.1, "dark_wood", "dark_wood", 7)
			k.box_between(Vector3(0.11, 1.5, 0.04), Vector3(0.2, 1.48, 0.06), 0.03, 0.03, "sand")
			k.box_between(Vector3(-0.06, 1.36, 0), Vector3(-0.3, 1.3, -0.03), 0.03, 0.1, "dark_wood")
		"door":
			k.box(Vector3(0, 0, -0.9), Vector3(0.95, 1.8, 0.09), "planks", "planks")
			k.box(Vector3(-0.5, 0, -0.95), Vector3(0.1, 1.9, 0.1), "dark_wood")
			k.box(Vector3(0.5, 0, -0.95), Vector3(0.1, 1.9, 0.1), "dark_wood")
			k.box(Vector3(0.3, 0.95, -0.83), Vector3(0.09, 0.09, 0.08), "iron")
	k.at(Vector3.ZERO)


# ------------------------------------------------------------------ places

static func _first(wish: String) -> Vector3:
	var all: Array = CitadelCrowd.moved(CitadelCrowd.SPOTS, wish)
	return all[0][0] if not all.is_empty() else Vector3.ZERO


static func _all_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for wish: String in CitadelCrowd.SPOTS:
		for e: Array in CitadelCrowd.moved(CitadelCrowd.SPOTS, wish):
			out.append(e[0])
	return out


## The seats round the fire: the two that share the board first.
static func _seats() -> Array:
	var all: Array = CitadelCrowd.moved(CitadelCrowd.SPOTS, "Lounge").slice(0, 4)
	return [all[2], all[3], all[0], all[1]] if all.size() == 4 else all


static func _by_the_fire(n: int, taken: Array[Vector3]) -> Array:
	var all: Array = _seats()
	if n < all.size():
		return all[n]
	var fire: Vector3 = ThreeTerraceCitadel.moved(Vector3(-5.6, 0, 12.0))
	var used: Array[Vector3] = taken.duplicate()
	for e: Array in all:
		used.append(e[0])
	var at: Vector3 = CitadelCrowd._near(fire, used)
	return [at, Vector2(fire.x - at.x, fire.z - at.z).normalized(), "stand"]


## In front of each house, close under its edge: {at, along}. The yard has no roof, and the side the camera sees is the front.
static func eaves() -> Array:
	var out: Array = []
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		var walls: PackedVector2Array = ThreeTerraceCitadel.walls_of(room)
		var y: float = (room["door"][0] as Vector3).y
		var yard: Vector3 = ThreeTerraceCitadel.PADS["yard"]["at"]
		if y < -10.0 or Geometry2D.is_point_in_polygon(Vector2(yard.x, yard.z), walls):
			continue
		var mid: Vector2 = Vector2.ZERO
		for p: Vector2 in walls:
			mid += p / walls.size()
		var best: Dictionary = {}
		for i: int in walls.size():
			var a: Vector2 = walls[i]
			var b: Vector2 = walls[(i + 1) % walls.size()]
			var along: Vector2 = (b - a).normalized()
			var far: Vector2 = along.orthogonal()
			far = far if far.dot((a + b) * 0.5 - mid) > 0.0 else -far
			if far.y > float(best.get("front", 0.3)) and a.distance_to(b) > 2.0:
				best = {"front": far.y, "a": a, "b": b, "along": along, "far": far}
		if best.is_empty():
			continue
		for share: float in [0.22, 0.78, 0.35, 0.65]:             # not in the doorway
			var p: Vector2 = (best["a"] as Vector2).lerp(best["b"], share) + (best["far"] as Vector2) * 0.42
			var at: Vector3 = Vector3(p.x, y, p.y)
			var doors: bool = (room["door"] as Array).any(func(d: Vector3) -> bool: return Vector2(d.x - at.x, d.z - at.z).length() < 1.1)
			if ThreeTerraceCitadel.terrace_of(at) >= 0 and absf(ThreeTerraceCitadel.height_at(at.x, at.z) - y) < 0.05 and not ThreeTerraceCitadel.on_laid(at) and not doors \
					and (ThreeTerraceCitadel._room_of(at) < 0):
				var l: Vector2 = best["along"]
				out.append({"at": at, "along": Vector3(l.x, 0, l.y) * (1.0 if l.x >= 0.0 else -1.0)})
				break
	return out


## Where the watch stands: out at the edge of the lowest ward, on open ground.
static func lookout() -> Vector3:
	var ring: Vector3 = ThreeTerraceCitadel.RING[0]
	for a: float in [2.5, 0.6, 2.2, 0.9, 2.8, 0.3, 1.9, 1.2]:
		var way: Vector2 = Vector2.from_angle(a)
		for inside: float in [1.7, 2.8, 4.0]:
			var p: Vector2 = Vector2(ring.x, ring.y) + way * (ThreeTerraceCitadel.edge(0, way) - inside)
			if _clear(Vector3(p.x, ThreeTerraceCitadel.FLOOR[0], p.y), 0, 1.3):
				return Vector3(p.x, ThreeTerraceCitadel.FLOOR[0], p.y)
	return Vector3.INF


## Beside the infirmary where there is ground for it, otherwise near the beds.
static func tub() -> Vector3:
	for id: String in ["infirmary", "barracks", "mess"]:
		var home: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
		if home.y < -10.0:
			continue
		var ward: int = ThreeTerraceCitadel.terrace_of(home)
		if ThreeTerraceCitadel.WARDS[ward] != "UNLOCKED":
			continue
		for far: float in [3.0, 4.0, 5.0, 6.0, 7.5]:
			for i: int in 16:
				var way: Vector2 = Vector2.from_angle(PI / 2.0 + (i + 1) / 2 * (1 if i % 2 == 0 else -1) * TAU / 16.0) * far
				var at: Vector3 = Vector3(home.x + way.x, ThreeTerraceCitadel.FLOOR[ward], home.z + way.y)
				if _clear(at, ward, 1.5):
					return at
	return Vector3.INF


## Open ground all round a place, where it is also seen and nobody has work to do.
static func _clear(at: Vector3, ward: int, room: float) -> bool:
	for i: int in 17:                              # the middle, half way out, and the edge
		var p: Vector3 = at + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * (room if i < 8 else room * 0.5 if i < 16 else 0.0)
		if not ThreeTerraceCitadel.on_ward(p, ward) or ThreeTerraceCitadel.terrace_of(p) != ward or absf(ThreeTerraceCitadel.height_at(p.x, p.z) - at.y) > 0.01 \
				or ThreeTerraceCitadel._room_of(p) >= 0 or ThreeTerraceCitadel.on_laid(p):
			return false
	for o: Dictionary in ThreeTerraceCitadel.ROUND:
		if absf((o["at"] as Vector3).y - at.y) < 2.0 and at.distance_to(o["at"]) < float(o["r"]) + room:
			return false
	for id: String in CitadelCrowd.SOLID:
		if at.distance_to(ThreeTerraceCitadel.PADS[id]["at"]) < room + 1.6:
			return false
	for i: int in ThreeTerraceCitadel.LANTERNS:
		if at.distance_to(ThreeTerraceCitadel.lantern_at(i)) < room * 0.8:
			return false
	return not CitadelCrowd._behind_a_house(at) and not CitadelCrowd._too_close(at, _all_spots(), room)


# ------------------------------------------------------------------ things

func _dice(k: CitadelKit, at: Vector3) -> void:
	k.drum(at, 0.3, 0.3, 0.34, "dark_wood", "planks", 9)
	for p: Vector2 in [Vector2(-0.08, 0.02), Vector2(0.07, 0.09), Vector2(0.03, -0.1)]:
		k.box(at + Vector3(p.x, 0.34, p.y), Vector3(0.07, 0.07, 0.07), "linen", "linen")


func _chimes(k: CitadelKit, at: Vector3) -> void:
	k.box(at, Vector3(0.1, 0.5, 0.1), "dark_wood")
	k.box(at + Vector3(0, 0.5, 0), Vector3(0.86, 0.05, 0.3), "dark_wood", "dark_wood")
	for i: int in 7:
		k.box(at + Vector3(-0.36 + i * 0.12, 0.55, 0), Vector3(0.08, 0.03, 0.26 - i * 0.02), "iron", "iron")


## A round tub: staves standing in a ring, two hoops, and water a hand below the rim.
func _staves(k: CitadelKit, at: Vector3) -> void:
	k.drum(at + Vector3(0, 0.05, 0), 0.6, 0.62, WATER - 0.05, "water", "water", 14, 0.25)
	const MANY: int = 14
	for i: int in MANY:
		var a: float = TAU * i / MANY
		k.at(at + Vector3(sin(a), 0, cos(a)) * 0.66, rad_to_deg(a))
		k.box(Vector3.ZERO, Vector3(0.33, 0.96, 0.09), "planks", "dark_wood")
		for y: float in [0.2, 0.68]:
			k.box(Vector3(0, y, 0.03), Vector3(0.345, 0.07, 0.09), "iron", "iron")
	k.at(Vector3.ZERO)
