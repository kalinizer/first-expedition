class_name HouseholdView extends Node3D
## Shows what core/ai/Household.gd knows: who carries what, trodden ways, the dog, the wall, the washing, the pot, whoever sits at the
## table for an evening, and whoever stands outside. Only for show: it reads the session and never changes it.

const POT: float = 1.5                # how high what is in the pot stands over the floor
const DOG_WALK: float = 2.3
static var STALL: Vector3 = Vector3.INF      # where the carts stand on market day
static var WORKS: Array[Vector3] = []        # where small things are made, and stay. See SmallWorks
static var PLACES: Dictionary = {}           # where two or three stand together for a moment, see Scenes
static var FOLK: Array[Dictionary] = []      # what this world's people put up: {piece, at}
const PLACES_BY: Dictionary = {"yard": ["plaza", "barracks", "mess"], "train": ["yard", "plaza"], "gate": ["memorial", "plaza"], "well": ["infirmary", "mess", "barracks"],
	"graves": ["memorial", "plaza"], "stable": ["workshop", "smithy", "barracks"], "sill": ["barracks", "plaza"], "table": ["mess", "barracks"], "bed": ["barracks", "quarters"]}

const STAGES: int = 12                # in so many steps one sees a small work grow

const LINE: float = 4.2                # the washing line, from post to post

var crowd: CitadelCrowd
var wall_at: Vector3 = Vector3.INF
var line_at: Vector3 = Vector3.INF
var _laid: int = 0                     # the home these places were found in
var _hour: String = ""
var _things: Node3D
var _ways: Node3D
var _folk: Node3D
var _ways_day: String = ""
var _smell: Label3D
var _pot: MeshInstance3D
var _said: Label3D                     # what the guest says
var _making: MeshInstance3D            # the small work that is growing
var _made: int = -1                    # and how far it was when it was drawn
var _sacks: Dictionary = {}            # hero id -> what they have on their shoulder
var _dog: Dictionary = {}              # {pos, path, face, t, goal}
var _guest: HeroData
var _stranger: HeroData
var guest_seat: int = -1


func _ready() -> void:
	_smell = _words(26)
	_said = _words(44)


func _words(size: int) -> Label3D:
	var l: Label3D = Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = size
	l.outline_size = 10
	l.pixel_size = 0.014
	l.modulate = Color("f2e9df")
	l.outline_modulate = Color("120e10")
	l.visible = false
	add_child(l)
	return l


# ------------------------------------------------------------------ once an hour

func look(s: GameSession) -> void:
	var folk: Array = Peoples.at_home(s)
	var laid: int = hash([SupperBoard._looks_like(), ThreeTerraceCitadel.LAID, folk])          # the tables grow with the house
	if laid != _laid:
		ThreeTerraceCitadel.ROUND = ThreeTerraceCitadel.ROUND.filter(func(o: Dictionary) -> bool: return o.get("of", "") != "folk")
		_ways_day = ""
		wall_at = _ground_for(["mess", "barracks", "smithy"], 1.9, ThreeTerraceCitadel.ROOMS.map(func(room: Dictionary) -> Vector3: return room["door"][0]))
		line_at = _ground_for(["barracks", "infirmary", "mess"], 2.4, [wall_at])
		STALL = _ground_for(["plaza", "mess", "barracks"], 2.5, [wall_at, line_at])
		WORKS.clear()
		var kept: Array = [wall_at, line_at, STALL]
		for i: int in SmallWorks.PLACES:
			var at: Vector3 = _ground_for([["barracks", "mess", "plaza"], ["plaza", "smithy", "infirmary"], ["mess", "yard", "barracks"]][i % 3], 1.15, kept)
			WORKS.append(at)
			kept.append(at)
		PLACES.clear()
		FOLK.clear()
		for id: String in PLACES_BY:
			var stands: Array = folk.filter(func(f: Dictionary) -> bool: return f["by"] == id)
			var at: Vector3 = _ground_for(PLACES_BY[id], 1.3 if stands.is_empty() else 2.2, kept)
			if not stands.is_empty() and at.is_finite():          # it stands at the back, and people in front of it
				FOLK.append({"piece": stands[0]["piece"], "at": at + Vector3(0, 0, -1.0)})
				at += Vector3(0, 0, 1.0)
			elif not stands.is_empty():
				at = _ground_for(PLACES_BY[id], 1.3, kept)
			PLACES[id] = at
			kept.append(at)
		for f: Dictionary in folk.filter(func(f: Dictionary) -> bool: return f["by"] == ""):
			var at: Vector3 = _ground_for([["plaza", "barracks", "smithy", "mess"][FOLK.size() % 4], "barracks"], 0.9, kept)
			if at.is_finite():
				FOLK.append({"piece": f["piece"], "at": at})
				kept.append(at)
		_stand_folk(s)
		_laid = hash([SupperBoard._looks_like(), ThreeTerraceCitadel.LAID, folk])
	_guest = Household.guest(s)
	_stranger = Household.stranger(s)
	if _things != null:
		_things.queue_free()
	_things = Node3D.new()
	add_child(_things)
	_stand_wall(s)
	_hang_washing(s)
	_fill_pot(s)
	_week(s)
	_made = -1
	for f: Dictionary in SmallWorks.finished(s):
		if int(f["at"]) < WORKS.size() and WORKS[int(f["at"])].is_finite():
			var k: CitadelKit = CitadelKit.new()
			_small(k, f["kind"], WORKS[int(f["at"])], 1.0)
			_things.add_child(k.node())
	_stand_trees(s)
	_print_tracks(s)
	_tread(s)
	var c: ThreeTerraceCitadel = crowd.citadel
	if c != null and is_instance_valid(c):
		c.set_busy(Household.in_use(s))


## What the people of this world would have put up: their lamps, their water, their gate, their shrine.
func _stand_folk(s: GameSession) -> void:
	if _folk != null:
		_folk.queue_free()
		_folk = null
	if FOLK.is_empty():
		return
	var k: CitadelKit = CitadelKit.new()
	k.swap = GroundBuilder.materials().merged(Peoples.table()["peoples"][Peoples.of(s.root)["main"]]["swap"], true)
	for f: Dictionary in FOLK:
		k.piece(f["piece"], f["at"])
		if str(f["piece"]).ends_with("_lamp"):
			k.lamp((f["at"] as Vector3) + Vector3(0, 1.7, 0.3), 4.5, Color("ffc27a"), 0.9)
		ThreeTerraceCitadel.ROUND.append({"at": f["at"], "r": 0.5 if str(f["piece"]).ends_with("_lamp") else 1.15, "of": "folk"})
	_folk = k.node()
	add_child(_folk)


## Open ground near one of these houses, with this much room round it.
static func _ground_for(near: Array, room: float, not_by: Array) -> Vector3:
	for id: String in near:
		var home: Vector3 = ThreeTerraceCitadel.PADS[id]["at"]
		if home.y < -10.0:
			continue
		var ward: int = ThreeTerraceCitadel.terrace_of(home)
		if ThreeTerraceCitadel.WARDS[ward] != "UNLOCKED":
			continue
		for far: float in [4.0, 5.0, 6.0, 7.5, 9.0]:
			for i: int in 14:
				var way: Vector2 = Vector2.from_angle(PI / 2.0 + (i + 1) / 2 * (1 if i % 2 == 0 else -1) * TAU / 14.0) * far
				var at: Vector3 = Vector3(home.x + way.x, ThreeTerraceCitadel.FLOOR[ward], home.z + way.y)
				if HomeLife._clear(at, ward, room) and not not_by.any(func(p: Vector3) -> bool: return p.is_finite() and p.distance_to(at) < room + 1.2) \
						and not Garden.lies(ThreeTerraceCitadel.garden, ward, Vector2(at.x, at.z), room):
					return at
	return Vector3.INF


func _stand_wall(s: GameSession) -> void:
	if not wall_at.is_finite():
		return
	var k: CitadelKit = CitadelKit.new()
	k.at(wall_at)
	k.box(Vector3(-0.95, 0, 0), Vector3(0.14, 2.0, 0.14), "dark_wood")
	k.box(Vector3(0.95, 0, 0), Vector3(0.14, 2.0, 0.14), "dark_wood")
	k.box(Vector3(0, 0.75, 0), Vector3(1.8, 1.1, 0.07), "planks", "planks")
	k.box(Vector3(0, 1.92, 0.05), Vector3(2.3, 0.07, 0.42), "dark_wood", "dark_wood")
	var n: int = Household.wall(s).size()
	for i: int in mini(n, 12):                     # a slip for every note that hangs there
		k.box(Vector3(-0.68 + (i % 5) * 0.34, 1.43 - i / 5 * 0.3 + 0.03 * sin(i * 2.7), 0.05), Vector3(0.2 + 0.03 * (i % 3), 0.22, 0.01), "linen", "linen", 0.06)
	var gifts: Array = Regard.you(s).get("gifts", [])
	if not gifts.is_empty():                       # a shelf under it, for what they gave the Master
		k.box(Vector3(0, 0.5, 0.14), Vector3(1.7, 0.06, 0.34), "dark_wood", "dark_wood")
		for i: int in mini(gifts.size(), 6):
			var x: float = -0.7 + i * 0.28
			match i % 3:
				0:
					k.drum(Vector3(x, 0.56, 0.16), 0.07, 0.085, 0.16, "iron", "iron", 8)
				1:
					k.box(Vector3(x, 0.56, 0.16), Vector3(0.17, 0.13, 0.15), "planks", "planks")
				2:
					k.drum(Vector3(x, 0.56, 0.16), 0.05, 0.05, 0.13, "linen", "linen", 7)
	if Regard.you(s).has("picture"):
		k.box(Vector3(0.5, 1.02, 0.055), Vector3(0.42, 0.5, 0.012), "linen", "linen", 0.1)
	_things.add_child(k.node())


## Whether the wall is under a finger.
func wall_near(camera: Camera3D, at: Vector2, reach: float) -> bool:
	return wall_at.is_finite() and camera.unproject_position(wall_at + Vector3(0, 1.2, 0)).distance_to(at) < reach


# ------------------------------------------------------------------ the week

## Two carts with their sides let down on market day, and lights over the long supper.
func _week(s: GameSession) -> void:
	if Week.carts_here(s) and STALL.is_finite():
		var k: CitadelKit = CitadelKit.new()
		for side: int in 2:
			var c: Vector3 = STALL + Vector3(-1.35 + side * 2.7, 0, -0.5)
			for x: float in [-0.95, 0.95]:
				for z: float in [-0.5, 0.5]:
					k.box(c + Vector3(x, 0, z), Vector3(0.09, 2.15 if z < 0.0 else 1.85, 0.09), "dark_wood", "dark_wood")
			k.slope(c + Vector3(-1.15, 2.18, -0.65), c + Vector3(1.15, 2.18, -0.65), c + Vector3(1.15, 1.82, 0.85), c + Vector3(-1.15, 1.82, 0.85), "canvas_red" if side == 0 else "linen", 0.04)
			k.table(c + Vector3(0, 0, 0.2), 1.9, 0.75)
			for i: int in 5:                     # what lies on it
				var at: Vector3 = c + Vector3(-0.72 + i * 0.36, 0.6, 0.18 + 0.1 * sin(i * 2.1 + side))
				if (i + side) % 3 == 0:
					k.piece("sack", at, i * 40.0, Vector3.ONE * 0.36)
				elif (i + side) % 3 == 1:
					k.drum(at, 0.1, 0.12, 0.17, "iron" if side == 1 else "planks", "linen", 8)
				else:
					k.box(at, Vector3(0.26, 0.14, 0.2), "linen" if side == 1 else "planks", "linen")
			k.crate(c + Vector3(-0.6, 0, -0.45), 0.55, 12.0)
			k.barrel(c + Vector3(0.62, 0, -0.5), 0.75)
		_things.add_child(k.node())
	if Week.long_table(s) and not ThreeTerraceCitadel.LAID.is_empty():
		var k: CitadelKit = CitadelKit.new()
		for t: Dictionary in ThreeTerraceCitadel.LAID:
			var c: PackedVector2Array = t["poly"]
			var a: Vector3 = Vector3((c[0].x + c[3].x) / 2.0, t["y"], (c[0].y + c[3].y) / 2.0)
			var b: Vector3 = Vector3((c[1].x + c[2].x) / 2.0, t["y"], (c[1].y + c[2].y) / 2.0)
			var out: Vector3 = (b - a).normalized() * 0.5
			a -= out
			b += out
			k.drum(a, 0.06, 0.05, 2.7, "dark_wood", "dark_wood", 6)
			k.drum(b, 0.06, 0.05, 2.7, "dark_wood", "dark_wood", 6)
			var many: int = maxi(3, int(a.distance_to(b) / 0.8))
			var was: Vector3 = a + Vector3(0, 2.65, 0)
			for i: int in range(1, many + 1):
				var f: float = i / float(many)
				var now: Vector3 = a.lerp(b, f) + Vector3(0, 2.65 - 0.45 * sin(f * PI), 0)
				k.box_between(was, now, 0.035, 0.035, "dark_wood")
				if i < many:
					k.drum(now + Vector3(0, -0.24, 0), 0.05, 0.085, 0.2, "flame", "iron", 6, 1.0)
				was = now
			k.lamp(a.lerp(b, 0.5) + Vector3(0, 2.0, 0), 5.5, Color("ffc47a"), 1.1, true)
		_things.add_child(k.node())


# ------------------------------------------------------------------ small works

## Planted for somebody who is dead, by the lanterns: a little taller every day, for two months.
func _stand_trees(s: GameSession) -> void:
	var at: Vector3 = PLACES.get("graves", Vector3.INF)
	var all: Array = Customs.trees(s)
	if all.is_empty() or not at.is_finite():
		return
	var k: CitadelKit = CitadelKit.new()
	for i: int in all.size():
		var p: Vector3 = at + Vector3([0.0, -1.5, 1.5][i], 0, [-0.9, -0.5, -0.5][i])
		k.piece("tree_b" if i % 2 == 0 else "tree_a", p, 40.0 + i * 97.0, Vector3.ONE * float(all[i]["tall"]) / (5.0 if i % 2 == 0 else 4.3))
		for n: int in 7:                     # stones round its foot
			var a: float = TAU * n / 7.0
			k.box(p + Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), Vector3(0.17, 0.1, 0.13), "cobble", "cobble")
	_things.add_child(k.node())


## The one that is being made grows while one looks on.
func _grow(s: GameSession) -> void:
	var w: Dictionary = SmallWorks.now(s)
	var far: int = -1 if w.is_empty() else ceili(SmallWorks.share(s) * STAGES)
	if far == _made:
		return
	_made = far
	if _making != null:
		_making.queue_free()
		_making = null
	if far < 0 or int(w["at"]) >= WORKS.size() or not WORKS[int(w["at"])].is_finite():
		return
	var k: CitadelKit = CitadelKit.new()
	_small(k, w["kind"], WORKS[int(w["at"])], far / float(STAGES))
	_making = k.node()
	add_child(_making)


## Draws one of them as far as it has got. share 1 is finished.
static func _small(k: CitadelKit, kind: String, at: Vector3, share: float) -> void:
	k.at(at, 0.0)
	match kind:
		"roof":                                    # a little shelter for firewood
			for x: float in [-0.75, 0.75]:
				k.box(Vector3(x, 0, 0.45), Vector3(0.11, 1.15, 0.11), "dark_wood", "dark_wood")
				k.box(Vector3(x, 0, -0.45), Vector3(0.11, 1.75, 0.11), "dark_wood", "dark_wood")
				k.box_between(Vector3(x, 1.8, -0.62), Vector3(x, 1.1, 0.68), 0.09, 0.09, "dark_wood")
			k.piece("firewood", Vector3(0, 0, -0.1), 90.0, Vector3.ONE * 0.85)
			for i: int in 7:
				if (i + 0.5) / 7.0 > share:
					break
				var low: Vector3 = Vector3(0, 1.1, 0.68).lerp(Vector3(0, 1.8, -0.62), i / 7.0)
				var high: Vector3 = Vector3(0, 1.1, 0.68).lerp(Vector3(0, 1.8, -0.62), (i + 1.25) / 7.0)
				var half: Vector3 = Vector3(0.98, 0, 0)
				k.slope(high - half + Vector3(0, 0.05, 0), high + half + Vector3(0, 0.05, 0), low + half + Vector3(0, 0.10, 0), low - half + Vector3(0, 0.10, 0), "shingle")
		"bed":
			k.box(Vector3.ZERO, Vector3(1.9, 0.07, 1.0), "fresh_earth", "fresh_earth")
			for x: float in [-1.0, 1.0]:
				for z: float in [-0.55, 0.55]:
					k.box(Vector3(x, 0, z), Vector3(0.05, 0.4, 0.05), "planks", "planks")
			for i: int in 8:
				if (i + 0.5) / 8.0 > share:
					break
				k.piece("flowers", Vector3(-0.7 + (i % 4) * 0.47, 0.06, -0.22 + (i / 4) * 0.45), i * 47.0, Vector3.ONE * 0.95)
			if share >= 1.0:
				for z: float in [-0.55, 0.55]:
					k.box_between(Vector3(-1.0, 0.36, z), Vector3(1.0, 0.36, z), 0.02, 0.02, "linen")
		"scarf":
			for x: float in [-0.7, 0.7]:
				k.box(Vector3(x, 0, 0), Vector3(0.08, 1.15, 0.08), "dark_wood", "dark_wood")
			k.box_between(Vector3(-0.85, 1.12, 0), Vector3(0.85, 1.12, 0), 0.07, 0.07, "dark_wood")
			var long: float = 0.12 + 1.7 * share
			for side: int in 2:                      # over the rail, down on both sides, in stripes
				var down: float = clampf(long - side * 0.85, 0.0, 0.85)
				var n: int = ceili(down / 0.17)
				for i: int in n:
					var h: float = minf(0.17, down - i * 0.17)
					k.box(Vector3(0.05, 1.14 - i * 0.17 - h, 0.065 * (1 if side == 0 else -1)), Vector3(0.24, h, 0.035), "canvas_red" if (i + side) % 2 == 0 else "linen", "linen")
		"house":
			k.box(Vector3.ZERO, Vector3(0.09, 1.75 * clampf(share * 3.0, 0.15, 1.0), 0.09), "dark_wood", "dark_wood")
			if share > 0.34:
				k.box(Vector3(0, 1.75, 0), Vector3(0.44, 0.05, 0.4), "planks", "planks")
			if share > 0.5:
				k.box(Vector3(0, 1.8, 0), Vector3(0.34, 0.32, 0.3), "planks", "planks")
				k.box(Vector3(0, 1.93, 0.151), Vector3(0.1, 0.1, 0.01), "coal", "coal")
			if share > 0.75:
				k.slope(Vector3(-0.26, 2.12, 0.24), Vector3(-0.26, 2.12, -0.24), Vector3(0.02, 2.36, -0.24), Vector3(0.02, 2.36, 0.24), "shingle")
			if share >= 0.9:
				k.slope(Vector3(0.02, 2.36, -0.24), Vector3(0.02, 2.36, 0.24), Vector3(0.28, 2.1, 0.24), Vector3(0.28, 2.1, -0.24), "shingle")
		"bench":
			for x: float in [-0.62, 0.62]:
				k.box(Vector3(x, 0, 0.1), Vector3(0.1, 0.42, 0.36), "dark_wood", "dark_wood")
			if share > 0.25:
				k.box(Vector3(0, 0.42, 0.2), Vector3(1.6, 0.06, 0.2), "planks", "planks")
			if share > 0.45:
				k.box(Vector3(0, 0.42, -0.02), Vector3(1.6, 0.06, 0.2), "planks", "planks")
			if share > 0.6:
				for x: float in [-0.62, 0.62]:
					k.box(Vector3(x, 0.42, -0.14), Vector3(0.08, 0.55, 0.07), "dark_wood", "dark_wood")
			if share > 0.8:
				k.box(Vector3(0, 0.74, -0.1), Vector3(1.6, 0.2, 0.05), "planks", "planks")
	k.at(Vector3.ZERO)


# ------------------------------------------------------------------ the washing

static func cloth_of(visual: Dictionary) -> Array[Color]:
	var t: Dictionary = Tables.table("worlds")
	return [Palettes.lifted(t["cloths"][int(visual["cloth"])][2], 2), Palettes.lifted(t["trims"][int(visual["trim"])]["under"][2], 2)]


func _hang_washing(s: GameSession) -> void:
	if not line_at.is_finite():
		return
	var k: CitadelKit = CitadelKit.new()
	for side: float in [-1.0, 1.0]:
		k.drum(line_at + Vector3(side * LINE / 2.0, 0, 0), 0.06, 0.05, 1.9, "logs", "planks", 6)
	k.at(line_at + Vector3(-LINE / 2.0, 1.78, 0), 0.0)
	k.box(Vector3(LINE / 2.0, 0, 0), Vector3(LINE, 0.025, 0.025), "linen")
	_things.add_child(k.node())
	var who: Array = Household.on_the_line(s)
	var x: float = -LINE / 2.0 + 0.3
	for id: String in who:
		var h: HeroData = s.hero(id)
		var visual: Dictionary = h.visual if h != null else s.memorial.of(id).get("visual", {})
		if visual.is_empty():
			continue
		for c: Color in cloth_of(visual):
			if x > LINE / 2.0 - 0.25:
				return
			_cloth(line_at + Vector3(x, 1.78, 0), c, c == cloth_of(visual)[0])
			x += 0.72 if c == cloth_of(visual)[0] else 0.46


## A shirt hung by its shoulders with the sleeves down, or a pair of trousers.
func _cloth(top: Vector3, c: Color, shirt: bool) -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cut: Array = [[Vector3(0, -0.33, 0), Vector2(0.34, 0.66), 0.0], [Vector3(-0.22, -0.24, 0.01), Vector2(0.11, 0.48), -0.16], [Vector3(0.22, -0.24, 0.01), Vector2(0.11, 0.48), 0.16]] if shirt \
		else [[Vector3(0, -0.1, 0), Vector2(0.3, 0.2), 0.0], [Vector3(-0.085, -0.5, 0.005), Vector2(0.125, 0.68), -0.03], [Vector3(0.085, -0.5, 0.005), Vector2(0.125, 0.68), 0.03]]
	for part: Array in cut:
		var q: QuadMesh = QuadMesh.new()
		q.size = part[1]
		q.material = m
		var n: MeshInstance3D = MeshInstance3D.new()
		n.mesh = q
		n.position = top + part[0]
		n.rotation = Vector3(-0.1, 0, part[2])
		_things.add_child(n)


# ------------------------------------------------------------------ the kitchen

static func pot_at() -> Vector3:
	return ThreeTerraceCitadel.moved(Vector3(7.5, ThreeTerraceCitadel.MID + POT, -24.0))


func _fill_pot(s: GameSession) -> void:
	var mess: Vector3 = ThreeTerraceCitadel.PADS["mess"]["at"]
	_smell.text = ""
	if mess.y < -10.0 or not s.citadel.built("mess"):
		return
	var now: Dictionary = Household.smell(s)
	if _pot == null:
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = 0.27
		disc.bottom_radius = 0.27
		disc.height = 0.02
		_pot = MeshInstance3D.new()
		_pot.mesh = disc
		_pot.material_override = StandardMaterial3D.new()
		add_child(_pot)
	_pot.position = pot_at()
	(_pot.material_override as StandardMaterial3D).albedo_color = Color(str(now["pot"]))
	_smell.text = now["word"]
	var door: Vector3 = mess + Vector3(0, 0, 3.4)
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		if Geometry2D.is_point_in_polygon(Vector2(mess.x, mess.z), ThreeTerraceCitadel.walls_of(room)):
			door = room["door"][0]
	_smell.position = door + Vector3(0, 0.5, 0)


# ------------------------------------------------------------------ trodden ways

static func _front_of(id: String) -> Vector3:
	var at: Vector3 = ThreeTerraceCitadel.PADS[id]["at"] if ThreeTerraceCitadel.PADS.has(id) else ThreeTerraceCitadel.NOWHERE
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		if at.y > -10.0 and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), ThreeTerraceCitadel.walls_of(room)):
			return room["door"][0]
	return at


## Bare ground where feet go, darker the more of them, and grass before the doors nobody has gone to.
func _tread(s: GameSession) -> void:
	var now: String = "%d %d" % [s.get_instance_id(), s.clock.day()]
	if now == _ways_day:
		return
	_ways_day = now
	if _ways != null:
		_ways.queue_free()
	_ways = Node3D.new()
	add_child(_ways)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	var worn: Dictionary = Household.trodden(s)
	for key: String in worn:
		var a: Vector3 = _front_of(key.get_slice(">", 0))
		var b: Vector3 = _front_of(key.get_slice(">", 1))
		if a.y < -10.0 or b.y < -10.0 or float(worn[key]) < 0.06:
			continue
		var way: Array[Vector3] = [a]
		way.append_array(ThreeTerraceCitadel.path(a, b))
		for i: int in range(1, way.size()):
			any = _strip(tool, way[i - 1], way[i], 0.34 + 0.34 * float(worn[key]), 0.72 * float(worn[key])) or any
	if any:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.render_priority = -1
		var n: MeshInstance3D = MeshInstance3D.new()
		n.mesh = tool.commit()
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ways.add_child(n)
	var k: CitadelKit = CitadelKit.new()
	var grass: bool = false
	for id: String in Household.grown_over(s):
		var at: Vector3 = _front_of(id)
		if at.y < -10.0:
			continue
		for i: int in 7:
			var p: Vector3 = at + Vector3(sin(i * 2.4) * (0.25 + 0.16 * i), 0, cos(i * 2.4) * (0.2 + 0.12 * i))
			if ThreeTerraceCitadel._room_of(p) < 0:
				k.piece("grass_tuft", p, i * 47.0, Vector3.ONE * (0.8 + 0.1 * (i % 4)))
				grass = true
	if grass:
		_ways.add_child(k.node(false))


## From the beds to the kitchen and back, by somebody who was hungry, see Lasting. A left and a right foot, and deeper at the toe.
func _print_tracks(s: GameSession) -> void:
	if Lasting.prints(s) == "":
		return
	var a: Vector3 = _front_of("barracks")
	var b: Vector3 = _front_of("mess")
	if a.y < -10.0 or b.y < -10.0:
		return
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var way: Array[Vector3] = [a]
	way.append_array(ThreeTerraceCitadel.path(a, b))
	for back: float in [-1.0, 1.0]:
		var left: float = 1.0
		for i: int in range(1, way.size()):
			var along: Vector3 = way[i] - way[i - 1]
			if absf(along.y) > 0.05:
				continue                          # stairs are swept
			var side: Vector3 = along.cross(Vector3.UP).normalized()
			var ahead: Vector3 = along.normalized() * back
			for n: int in int(along.length() / 0.42):
				left = -left
				_foot(tool, way[i - 1] + along.normalized() * (n + 0.5) * 0.42 + side * (back * 0.3 + left * 0.1) + Vector3(0, 0.04, 0), ahead, side)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.16, 0.19, 0.28, 0.62)
	m.render_priority = -1
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_things.add_child(mesh)


static func _foot(tool: SurfaceTool, at: Vector3, ahead: Vector3, side: Vector3) -> void:
	for part: Array in [[0.05, 0.1, 0.06], [-0.11, 0.05, 0.045]]:            # the sole, and the heel a little behind it
		for n: int in 8:
			for p: float in [-1.0, float(n), n + 1.0]:
				var turn: float = TAU * p / 8.0
				tool.add_vertex(at + ahead * part[0] + (Vector3.ZERO if p < 0.0 else ahead * cos(turn) * part[1] + side * sin(turn) * part[2]))


## One straight bit, soft at both edges. Stairs and bridges are worn already.
static func _strip(tool: SurfaceTool, a: Vector3, b: Vector3, half: float, dark: float) -> bool:
	if absf(a.y - b.y) > 0.05 or a.distance_to(b) < 0.1:
		return false
	var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * half
	var up: Vector3 = Vector3(0, 0.035, 0)
	var mid: Color = Color(0.13, 0.09, 0.06, dark)
	var out: Color = Color(0.13, 0.09, 0.06, 0.0)
	for sign_of: float in [-1.0, 1.0]:
		var c: Array = [[a, mid], [b, mid], [b + side * sign_of, out], [a, mid], [b + side * sign_of, out], [a + side * sign_of, out]]
		if sign_of > 0.0:
			c = [[a, mid], [b + side, out], [b, mid], [a, mid], [a + side, out], [b + side, out]]
		for p: Array in c:
			tool.set_color(p[1])
			tool.add_vertex(p[0] + up)
	return true


# ------------------------------------------------------------------ carrying

static func _by_the_table() -> Vector3:
	if ThreeTerraceCitadel.LAID.is_empty():
		return _front_of("barracks")
	var t: Dictionary = ThreeTerraceCitadel.LAID[0]
	var c: PackedVector2Array = t["poly"]
	return Vector3((c[2].x + c[3].x) / 2.0, t["y"], c[2].y + 0.25)


## From where to where somebody carries, as standing places: {from, to}.
static func carry_between(row: Dictionary, n: int) -> Dictionary:
	var ends: Array = []
	for id: String in [row["from"], row["to"]]:
		var at: Vector3 = ThreeTerraceCitadel.FLIGHTS[0][0] + Vector3(0, 0, 2.0) if id == "gate" else _by_the_table() if id == "table" else _front_of(id)
		if at.y < -10.0:
			return {}
		ends.append(at + Vector3((n % 3 - 1) * 0.7, 0, 0.3))
	return {"from": ends[0], "to": ends[1]}


## What is on a shoulder, while it is on its way there and not back.
func shoulder(id: String, what: String, chin: Vector3, face: Vector2, loaded: bool) -> void:
	if not loaded:
		if _sacks.has(id):
			(_sacks[id] as Node3D).visible = false
		return
	if not _sacks.has(id) or _sacks[id].get_meta("what") != what:
		if _sacks.has(id):
			_sacks[id].queue_free()
		var k: CitadelKit = CitadelKit.new()
		match what:
			"pots":
				k.piece("crate", Vector3(0, -0.1, 0), 0.0, Vector3.ONE * 0.42)
			"scrap":
				k.box(Vector3(0, 0, 0), Vector3(0.7, 0.07, 0.1), "iron", "iron")
				k.box(Vector3(0.05, 0.07, 0.02), Vector3(0.6, 0.06, 0.08), "iron", "iron")
			"finds":
				k.box(Vector3(0, 0, 0), Vector3(0.4, 0.26, 0.3), "ashlar", "ashlar")
			_:
				k.piece("sack", Vector3(0, -0.08, 0), 90.0, Vector3.ONE * 0.62)
		_sacks[id] = k.node()
		_sacks[id].set_meta("what", what)
		add_child(_sacks[id])
	var n: Node3D = _sacks[id]
	n.visible = true
	var right: Vector3 = Vector3(-face.y, 0, face.x).normalized()
	n.position = chin + Vector3(0, -0.2, 0) + right * 0.3
	n.rotation.y = atan2(-face.y, face.x)


func drop(id: String) -> void:
	if _sacks.has(id):
		_sacks[id].queue_free()
		_sacks.erase(id)


# ------------------------------------------------------------------ every frame

## Draws the dog and whoever is not of the house.
func draw(s: GameSession, figures: LiveFigures, marks: GroundMarks, delta: float) -> void:
	var eye: MasterCamera = get_viewport().get_camera_3d() as MasterCamera
	var close: bool = eye != null and eye.distance < 26.0
	_smell.visible = close and _smell.text != ""
	for id: String in _sacks.keys():
		if home_row(id).is_empty():
			drop(id)
	_grow(s)
	_walk_dog(s, figures, marks, delta)
	_said.visible = false
	if _guest != null:
		var at: Dictionary = _guest_at(s)
		_figure(figures, marks, "guest", _guest, at["at"], at["face"], at["state"], delta)
		if close and fmod(crowd._read, 13.0) < 5.0:
			_said.text = Household.guest_says(s)
			_said.position = at["at"] + Vector3(0, CitadelCrowd.OVER_HEAD * CitadelCrowd.SIZE - (0.42 if at["state"] == "sit" else 0.0) + 0.3, 0)
			_said.visible = true
	if _stranger != null:
		var post: Vector3 = HomeLife.lookout()
		if post.is_finite():
			_figure(figures, marks, "stranger", _stranger, post, Vector2(0.3, -1).normalized(), "idle", delta)


func home_row(id: String) -> Dictionary:
	var row: Dictionary = crowd.home_life.seen.get(id, {})
	return row if row.get("at", "") == "carry" else {}


func _guest_at(s: GameSession) -> Dictionary:
	var t: int = s.clock.hour_of_day()
	if guest_seat >= 0 and Supper.on(s):
		var seat: Dictionary = crowd._board.seat(guest_seat)
		return {"at": seat["at"], "face": seat["face"], "state": "sit"}
	var at: Vector3 = _front_of("mess") if t < 20 else ThreeTerraceCitadel.moved(Vector3(-5.6, 0, 12.0)) + Vector3(0.4, 0, 2.2)
	return {"at": at + Vector3(0.9, 0, 0.5) if t < 20 else at, "face": Vector2(-0.4, 1).normalized() if t < 20 else Vector2(0, -1), "state": "idle"}


func _figure(figures: LiveFigures, marks: GroundMarks, key: String, h: HeroData, at: Vector3, face: Vector2, state: String, delta: float) -> void:
	marks.shadow(at, 0.48)
	figures.add(key + h.hero_id, CitadelCrowd._unarmed(ModularSpriteAssembler.hero_layers(h.visual, 1, false)), Carriage.row(h), at, state, crowd._lived, face, delta, 0.0, 0.0, 0.0, CitadelCrowd.SIZE,
		{"calm": true}.merged(Carriage.opts(h)))


## Ground next to somebody, not in the fire and not on somebody's feet.
func _beside(at: Vector3, id: String) -> Vector3:
	if not _dog.is_empty() and _dog.get("by", Vector3.INF) == at:
		return _dog["lay"]
	var best: Vector3 = at + Vector3(0.95, 0, 0.45)
	for i: int in 24:
		var p: Vector3 = at + Vector3(cos(0.5 + i * TAU / 8.0), 0, sin(0.5 + i * TAU / 8.0)) * (1.0 + 0.45 * (i / 8))
		if ThreeTerraceCitadel._room_of(p) < 0 and not ThreeTerraceCitadel.on_laid(p) and absf(ThreeTerraceCitadel.height_at(p.x, p.z) - at.y) < 0.05 \
				and not ThreeTerraceCitadel.ROUND.any(func(o: Dictionary) -> bool: return p.distance_to(o["at"]) < float(o["r"]) + 0.55) \
				and not crowd.actors.keys().any(func(o: String) -> bool: return o != id and p.distance_to(crowd.actors[o]["spot"]) < 0.8):
			best = p
			break
	if not _dog.is_empty():
		_dog["by"] = at
		_dog["lay"] = best
	return best


func _walk_dog(s: GameSession, figures: LiveFigures, marks: GroundMarks, delta: float) -> void:
	var now: Dictionary = Household.dog_at(s)
	if now.is_empty():
		_dog = {}
		return
	var to: Vector3 = Vector3.INF
	var lies: bool = false
	match now["at"]:
		"lantern":
			var row: int = s.memorial.fallen.find_custom(func(f: Dictionary) -> bool: return f["id"] == now["id"])
			to = ThreeTerraceCitadel.lantern_at(clampi(row, 0, ThreeTerraceCitadel.LANTERNS - 1)) + Vector3(0.75, 0, 0.55)
			lies = true
		"kitchen":
			to = _front_of("mess") + Vector3(-0.9, 0, 0.5)
		"with":
			var a: Dictionary = crowd.actors.get(now["id"], {})
			if not a.is_empty() and ThreeTerraceCitadel._room_of(a["spot"]) < 0 and (a["spot"] as Vector3).is_finite():
				to = _beside(a["spot"], str(now["id"]))
			elif not a.is_empty() and (a["spot"] as Vector3).is_finite():        # it waits outside
				to = ThreeTerraceCitadel.ROOMS[ThreeTerraceCitadel._room_of(a["spot"])]["door"][0] + Vector3(0.8, 0, 0.4)
	if not to.is_finite():
		to = ThreeTerraceCitadel.moved(Vector3(-5.6, 0, 12.0)) + Vector3(-0.9, 0, 2.5)
		lies = LobbyLife.night(s.clock.hour_of_day())
	if _dog.is_empty():
		_dog = {"pos": to, "path": [], "goal": to, "face": Vector2(1, 0.3), "t": 0.0, "lain": 9.0}
	if (_dog["goal"] as Vector3).distance_to(to) > 0.4:
		_dog["goal"] = to
		_dog["path"] = ThreeTerraceCitadel.path(_dog["pos"], to)
	var path: Array = _dog["path"]
	var state: String = "idle"
	_dog["t"] = float(_dog["t"]) + delta
	if not path.is_empty():
		state = "walk"
		_dog["lain"] = 0.0
		var pos: Vector3 = _dog["pos"]
		var flat: Vector2 = Vector2(path[0].x - pos.x, path[0].z - pos.z)
		if flat.length() <= DOG_WALK * delta:
			_dog["pos"] = path.pop_front()
		else:
			_dog["face"] = flat.normalized()
			pos += Vector3(flat.x, 0, flat.y).normalized() * DOG_WALK * delta
			pos.y = ThreeTerraceCitadel.height_at(pos.x, pos.z)
			_dog["pos"] = pos
	elif lies:
		state = "death"
		_dog["lain"] = float(_dog["lain"]) + delta * 0.35           # it lies down, it does not fall
	marks.shadow(_dog["pos"], 0.3)
	figures.add("the dog", ["body_wolf"] as Array[String], Palettes.row_for("stray"), _dog["pos"], state, float(_dog["lain"]) if state == "death" else float(_dog["t"]), _dog["face"], delta, 0.0, 0.0, 0.0, 0.5, {"calm": true, "asleep": state == "death"})
