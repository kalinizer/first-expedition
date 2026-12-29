class_name CitadelCrowd extends Node3D
## Walks everyone to wherever their current activity happens and draws them doing it: at the anvil, in
## bed, on a bench, nose to nose. Only for show: it reads the session and never changes it.

const WALK: float = 3.0
const SIZE: float = 1.0
const TALL: float = 3.4                # from the ground to the top of the hair, as drawn for this camera
const PIPS: Dictionary = {"sweat": 0, "spark": 1, "eye": 2, "quarrel": 3, "sleep": 4}
const NO_OPTS: Dictionary = {}
const ABED: float = 1.0

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
## How far the legs go down behind a table, in a pond, or between the stalks.
const SUNK: Dictionary = {"eat": 0.92, "wade": 1.35}

var assembler: ModularSpriteAssembler
var marks: GroundMarks
var sparks: Sparks
var citadel: ThreeTerraceCitadel
var lifted: String = ""                # hero being dragged
var lifted_at: Vector3
var selected: String = ""
var actors: Dictionary = {}            # hero id -> {pos, path, spot, goal, state, t, face, do}
var arrivals: Dictionary = {}          # hero id -> seconds since the light brought them
var _pips: MultiMesh
var _pip_rows: Array[Array] = []
var _night: bool = false
var _chin_at: float = 0.0
var _worn: Dictionary = {}             # hero id -> {until, row, base, by_job}: what they wear, worked out twice a second, not sixty times
var _feuds_in: float = 0.0


func _ready() -> void:
	marks = GroundMarks.new()
	add_child(marks)
	assembler = ModularSpriteAssembler.new()
	add_child(assembler)
	assembler.fit_to_pitch(MasterCamera.PITCH)
	sparks = Sparks.new()
	add_child(sparks)
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2.ONE
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/pips.gdshader")
	m.set_shader_parameter("pips", load("res://assets/pips.png"))
	m.set_shader_parameter("count", float(PIPS.size()))
	q.material = m
	_pips = MultiMesh.new()
	_pips.transform_format = MultiMesh.TRANSFORM_3D
	_pips.use_custom_data = true
	_pips.mesh = q
	_pips.instance_count = 48
	_pips.visible_instance_count = 0
	_pips.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 30, 120))
	var n: MultiMeshInstance3D = MultiMeshInstance3D.new()
	n.multimesh = _pips
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _stage() -> ThreeTerraceCitadel:
	if citadel == null or not is_instance_valid(citadel):
		for c: Node in get_parent().get_children():
			if c is ThreeTerraceCitadel and not c.is_queued_for_deletion():
				citadel = c
	return citadel


func welcome(id: String) -> void:
	arrivals[id] = 0.0
	var p: Vector3 = ThreeTerraceCitadel.PADS["plaza"]["at"] + Vector3(0, 0.45, 0)
	actors[id] = _actor(p)
	actors[id]["hold"] = 2.2


func _actor(p: Vector3) -> Dictionary:
	return {"pos": p, "path": [], "spot": Vector3.INF, "goal": "", "state": "idle", "t": randf() * 3.0, "face": Vector2(1, 1), "look": Vector2(1, 1),
		"hold": 0.0, "do": "stand", "beat": randf() * 2.0, "mate": ""}


## Everyone jumps to where they should be. Used after time has been skipped.
func settle() -> void:
	for id: String in actors:
		actors[id]["goal"] = ""
		actors[id]["snap"] = true


# ------------------------------------------------------------------ where to go

## Which list of places fits this person now. Resting means bed at night and a seat by day.
func _wish(h: HeroData) -> String:
	if h.activity == "Rest":
		return "Sleep" if _night or h.fatigue > 70.0 else "Lounge"
	return h.activity


func _beds(h: HeroData) -> Array:
	var out: Array = []
	var s: GameSession = GameState.session
	if h.terrace >= 3 and s.citadel.level("quarters") > 0:
		var places: int = mini(10, 5 * s.citadel.level("quarters"))
		for i: int in places:            # the bunks above first, where people can be seen
			out.append([FacilityBuilder.suite_at((i + 5) % 10 if places > 5 else i), Vector2(0.1, 1), "sleep"])
	var cap: int = mini(20, s.citadel.housing_cap())
	var rough: Array = []
	for i: int in cap:
		var bed: Array = [FacilityBuilder.bed_at(i), Vector2(0.1, 1), "sleep"]
		if i < 8 and i + 8 < cap:
			rough.append(bed)            # under a bunk: taken last, because nobody can be seen there
		else:
			out.append(bed)
	return out + rough


func _places(h: HeroData, wish: String) -> Array:
	if wish == "Sleep":
		return _beds(h) + (CitadelPlaces.all()["Rough"] as Array)
	var out: Array = []
	var all: Dictionary = CitadelPlaces.all()
	if h.terrace >= 3 and CitadelPlaces.on_keep().has(wish):
		out.append_array(CitadelPlaces.on_keep()[wish])
	if wish == "Dig":
		var c: Vector3 = ThreeTerraceCitadel.PADS["dig"]["at"]
		if c.y < -1.0:
			return all["Lounge"]
		for s: Array in all["Dig"]:
			out.append([c + (s[0] as Vector3), s[1], s[2]])
		return out
	var open: Array = []
	var hour: int = GameState.session.clock.hour_of_day()
	for s: Array in all.get(wish, all["Lounge"]):
		if hour >= int(s[3]) and hour < int(s[4]) and (s[2] != "range" or h.weapon_row()["anim"] == "attack"):
			open.append(s)
	if WANDERS.has(wish) and not open.is_empty():
		# Not the same place every time. People who talk keep to pairs, so they all start from the same pair
		var turn: int = _block() * 7 + (absi(hash(h.hero_id)) if wish != "Talk" else 0)
		turn = posmod(turn, open.size()) if wish != "Talk" else posmod(turn, open.size() / 2) * 2
		open = open.slice(turn) + open.slice(0, turn)
	return out + open


const WANDERS: Array[String] = ["Lounge", "Talk", "Brood"]

## The day in pieces of three hours, after each of which people with nothing to do move on.
func _block() -> int:
	return int(GameState.session.clock.hours) / 3


func _spot_for(h: HeroData, wish: String) -> Array:
	var taken: Array[Vector3] = []
	for other: String in actors:
		if other != h.hero_id:
			taken.append(actors[other]["spot"])
	for s: Array in _places(h, wish) + ([] if wish == "Sleep" else _places(h, "Lounge")):
		if not taken.has(s[0]):
			return s
	# No place left: stand about on the road before the gate
	var n: int = absi(hash(h.hero_id))
	return [Vector3(-7.0 + (n % 9) * 1.6, LOW, 34.6 + (n / 9 % 2) * 1.4), Vector2(1.0 if n % 2 == 0 else -1.0, 0.6), "sleep_rough" if wish == "Sleep" else "stand", 0, 24]


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	marks.begin()
	assembler.begin()
	_pip_rows.clear()
	var s: GameSession = GameState.session
	var hidden: Array[Vector3] = []
	var bolts: Array[Dictionary] = []
	if s != null and _stage() != null:
		_night = s.clock.hour_of_day() >= 22 or s.clock.hour_of_day() < 6
		for id: String in actors.keys():
			if s.hero(id) == null:
				actors.erase(id)
				_worn.erase(id)
		for h: HeroData in s.heroes:
			if h.activity == "Tower":
				actors.erase(h.hero_id)
				continue
			if not actors.has(h.hero_id):
				actors[h.hero_id] = _actor(Vector3(0, LOW, 27))
				actors[h.hero_id]["snap"] = true
			_step(h, actors[h.hero_id], delta)
		_feuds_in -= delta
		if _feuds_in <= 0.0:                 # forty people are 780 pairs: often enough four times a second
			_feuds_in = 0.25
			_pair_up(s)
		for h: HeroData in s.heroes:
			if actors.has(h.hero_id):
				_draw(s, h, actors[h.hero_id], delta)
				hidden.append(actors[h.hero_id]["pos"])
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			hidden.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
			hidden.resize(mini(hidden.size(), 8))
			citadel.open_for(hidden, cam.global_position)
	_put_pips()
	sparks.draw(delta, bolts)
	assembler.finish()
	marks.finish()


func _step(h: HeroData, a: Dictionary, delta: float) -> void:
	a["t"] = float(a["t"]) + delta
	a["beat"] = float(a["beat"]) + delta
	if h.hero_id == lifted:
		return
	if float(a["hold"]) > 0.0:
		a["hold"] = float(a["hold"]) - delta
		return
	var wish: String = _wish(h)
	var goal: String = wish + str(_block()) if WANDERS.has(wish) else wish
	if a["goal"] != goal:
		if not a.get("snap", false) and a["goal"] != "" and float(a.get("wait", -1.0)) < 0.0:
			a["wait"] = randf() * 3.5        # nobody drops everything on the stroke of the hour
		a["wait"] = float(a.get("wait", -1.0)) - delta
		if float(a["wait"]) > 0.0 and not a.get("snap", false):
			_pose(h, a)
			return
		a["wait"] = -1.0
		a["goal"] = goal
		var spot: Array = _spot_for(h, wish)
		a["spot"] = spot[0]
		a["look"] = spot[1]
		a["do"] = spot[2]
		if a.get("snap", false):
			a["pos"] = spot[0]
			a["path"] = []
			a["snap"] = false
		else:
			a["path"] = ThreeTerraceCitadel.path(a["pos"], spot[0])
	var path: Array = a["path"]
	if path.is_empty():
		_pose(h, a)
		return
	var pos: Vector3 = a["pos"]
	var next: Vector3 = path[0]
	var flat: Vector2 = Vector2(next.x - pos.x, next.z - pos.z)
	var step: float = WALK * delta * (1.35 if path.size() > 3 else 1.0)
	if flat.length() <= step:
		pos.x = next.x
		pos.z = next.z
		path.pop_front()
	else:
		var d: Vector2 = flat.normalized()
		pos.x += d.x * step
		pos.z += d.y * step
		a["face"] = d
	pos.y = ThreeTerraceCitadel.height_at(pos.x, pos.z)
	if path.is_empty():
		pos = a["spot"]
	a["pos"] = pos
	_set_state(a, "walk")


## Two people who hate each other and stand close together do not talk about the weather.
func _pair_up(s: GameSession) -> void:
	for id: String in actors:
		actors[id]["mate"] = ""
	var ids: Array = actors.keys()
	for i: int in ids.size():
		var a: Dictionary = actors[ids[i]]
		if not (a["path"] as Array).is_empty() or not a["do"] in ["talk", "stand", "eat"]:
			continue
		for j: int in range(i + 1, ids.size()):
			var b: Dictionary = actors[ids[j]]
			if (b["path"] as Array).is_empty() and b["do"] in ["talk", "stand", "eat"] and s.bonds.feuding(ids[i], ids[j]) \
					and (a["pos"] as Vector3).distance_to(b["pos"]) < 3.2:
				a["mate"] = ids[j]
				b["mate"] = ids[i]


func _set_state(a: Dictionary, s: String) -> void:
	if a["state"] != s:
		a["state"] = s
		a["t"] = 0.0


## Repeats a movement every `every` seconds and stands easy in between. True on the frame it lands.
func _beat(a: Dictionary, state: String, every: float, length: float, easy: String = "idle") -> bool:
	var before: String = a["state"]
	if float(a["beat"]) > every:
		a["beat"] = 0.0
		a["state"] = state
		a["t"] = 0.0
		a["struck"] = false
	elif before == state and float(a["t"]) > length:
		_set_state(a, easy)
	elif before != state and before != easy:
		_set_state(a, easy)
	if a["state"] == state and float(a["t"]) > length * 0.55 and not a.get("struck", true):
		a["struck"] = true
		return true
	return false


func _pose(h: HeroData, a: Dictionary) -> void:
	var pos: Vector3 = a["pos"]
	var look: Vector2 = a["look"]
	a["face"] = look
	if a["mate"] != "" and actors.has(a["mate"]):
		var other: Vector3 = actors[a["mate"]]["pos"]
		a["face"] = Vector2(signf(other.x - pos.x + 0.001), 0.25)
		_beat(a, "attack" if absi(hash(h.hero_id)) % 2 == 0 else "hit", 1.7, 0.5)
		return
	var hand: Vector3 = pos + Vector3(look.x, 0, look.y).normalized() * 0.95
	match a["do"]:
		"dummy":
			if _beat(a, h.weapon_row()["anim"], 1.7, 0.6, "ready"):
				sparks.burst(pos + Vector3(look.x * 1.15, 1.7, -0.2), Color("d8bd72"), 4, 1.6, 0.4)
		"pair":
			_spar(h, a)
		"hammer":
			if _beat(a, "weapon_swing", 0.85, 0.5):
				sparks.burst(hand + Vector3(0, 1.2, 0), Color("ffd36a"), 7, 3.2, 0.45, 9.0, 0.7)
		"stoke":
			if _beat(a, "attack", 2.4, 0.7):
				sparks.burst(pos + Vector3(0.4, 1.9, -1.4), Color("ff8a35"), 6, 1.5, 0.8, -1.5, 0.7)
		"saw":
			if _beat(a, "attack", 0.8, 0.5):
				sparks.burst(hand + Vector3(0, 1.35, 0), Color("d8b67a"), 4, 1.1, 0.5, 7.0, 0.6)
		"chop":
			if _beat(a, "weapon_swing", 1.3, 0.5):
				sparks.burst(hand + Vector3(0, 1.35, 0), Color("c9b28a"), 2, 1.0, 0.35, 7.0, 0.6)
		"dig":
			if _beat(a, "weapon_swing", 1.15, 0.6):
				sparks.burst(hand + Vector3(0, 0.25, 0), Color("7b5a3e"), 7, 2.4, 0.6, 8.0, 1.2)
		"range":
			if _beat(a, "attack", 2.6, 0.7, "ready"):
				sparks.burst(Vector3(21.2, 1.7, pos.z), Color("d8bd72"), 4, 1.4, 0.4)
		"hoe":
			if _beat(a, "weapon_swing", 1.9, 0.6):
				sparks.burst(hand + Vector3(0, 0.25, 0), Color("7b5a3e"), 4, 1.6, 0.5, 8.0, 1.0)
		"reap":
			if _beat(a, "weapon_swing", 1.6, 0.6):
				sparks.burst(hand + Vector3(0, 1.2, 0), Color("d8bd72"), 4, 1.5, 0.6, 5.0, 0.9)
		"stir", "chant":
			_beat(a, "attack", 3.2, 0.8)
		"talk":
			_beat(a, "attack" if hash(h.hero_name) % 3 == 0 else "idle", 4.6, 0.5)
		_:
			_set_state(a, "idle")


## A bout: one strikes, the other blocks or is caught, and then the other way round.
func _spar(h: HeroData, a: Dictionary) -> void:
	var foe: String = ""
	for id: String in actors:
		var b: Dictionary = actors[id]
		if id != h.hero_id and b["do"] == "pair" and (b["path"] as Array).is_empty() and (b["pos"] as Vector3).distance_to(a["pos"]) < 2.6:
			foe = id
	if foe == "":
		_beat(a, h.weapon_row()["anim"], 1.8, 0.6, "ready")         # shadow practice until somebody comes
		return
	var clock: float = Time.get_ticks_msec() / 1000.0 / 1.15 + (a["pos"] as Vector3).z
	var mine: bool = (int(clock) % 2 == 0) == ((a["pos"] as Vector3).x < (actors[foe]["pos"] as Vector3).x)
	var t: float = fposmod(clock, 1.0) * 1.15
	var caught: bool = int(clock) * 7 % 5 == 0
	if mine:
		_set_state(a, h.weapon_row()["anim"] if t < 0.6 else "ready")
	else:
		_set_state(a, "ready" if t < 0.2 or t > 0.8 else "hit" if caught else "block")
		if t > 0.28 and int(clock) != int(a.get("bout", -1)):
			a["bout"] = int(clock)
			sparks.burst((a["pos"] as Vector3) + Vector3(signf((a["face"] as Vector2).x) * 0.8, 1.9, 0.1), Color("e8eef6"), 3 if caught else 6, 2.2, 0.3, 6.0, 0.6)


# ------------------------------------------------------------------ drawing

func _draw(s: GameSession, h: HeroData, a: Dictionary, delta: float) -> void:
	var pos: Vector3 = a["pos"]
	var state: String = a["state"]
	var still: bool = (a["path"] as Array).is_empty() and float(a["hold"]) <= 0.0
	var doing: String = a["do"] if still else "walk"
	var flash: float = 0.0
	var fade: float = 0.0
	if h.hero_id == lifted:
		pos = lifted_at + Vector3(0, 0.55, 0)
		state = "hit"
		doing = "lifted"
		marks.disc(lifted_at, 0.95, Color("38bdf8"), 3)
	elif h.hero_id == selected:
		marks.disc(pos, 0.95, Color("38bdf8"), 3)
	if arrivals.has(h.hero_id):
		var t: float = float(arrivals[h.hero_id]) + delta
		arrivals[h.hero_id] = t
		flash = clampf(1.0 - t / 1.3, 0.0, 1.0)
		fade = clampf(1.0 - t / 0.8, 0.0, 1.0)
		if t > 2.0:
			arrivals.erase(h.hero_id)
	var worn: Dictionary = _wardrobe(h)
	var layers: Array[String] = _dressed_for(worn, doing)
	var draw_at: Vector3 = pos
	var head: Vector3 = pos + Vector3(0, TALL + 0.35, 0)
	var size: float = SIZE
	var look: Vector2 = a["face"]
	match doing:
		"sleep", "cot":
			# Only the head shows; the blanket has the rest
			size = ABED * SIZE
			draw_at = pos + Vector3(0, 0.66 - _chin() * size, -0.86)
			state = "idle"
			a["t"] = 0.85                # the frame with the eyes closed
			look = Vector2(1.0 if absi(hash(h.hero_id)) % 2 == 0 else -1.0, 1.0)
			head = pos + Vector3(0, 2.3, -0.5)
			# breathing
			draw_at.y += 0.03 * sin(Time.get_ticks_msec() / 900.0 + pos.x * 3.0)
		"sleep_rough":
			state = "death"
			a["t"] = 9.0
		"eat", "wade":
			draw_at = pos - Vector3(0, SUNK[doing], 0)
			head.y -= SUNK[doing]
	if doing == "wade":
		marks.disc(pos, 0.85 + 0.12 * sin(Time.get_ticks_msec() / 500.0 + pos.x), Color("bfe2ee"), 5)
	if not doing in ["sleep", "cot", "wade"]:
		marks.shadow(Vector3(pos.x, pos.y if still else ThreeTerraceCitadel.height_at(pos.x, pos.z), pos.z) if h.hero_id != lifted else lifted_at, 0.62)
	var mood: String = _face_of(h, a, doing)
	assembler.add(layers, worn["row"], draw_at, state, float(a["t"]), look, flash, fade, 0.0, size, {"mood": mood} if mood != "" else NO_OPTS)
	# Marks over a head only when the Master can do something about it
	if h.stress >= 85.0:
		_pip_rows.append([head, "sweat"])
	elif a["mate"] != "" and still:
		_pip_rows.append([head, "quarrel"])
	elif doing in ["sleep", "sleep_rough"]:
		if fmod(Time.get_ticks_msec() / 1000.0 + pos.x * 1.7, 6.0) < 1.6:
			_pip_rows.append([head, "sleep"])
	elif doing in ["hammer", "stoke"]:
		_pip_rows.append([head, "spark"])
	elif h.trait_known and h.star_rank <= 2 and h.growth_ceiling - h.star_rank >= 3 and _anomaly_here(s, h):
		_pip_rows.append([head, "eye"])


static func _anomaly_here(s: GameSession, h: HeroData) -> bool:
	for o: HeroData in s.heroes:
		if o.is_anomaly and o != h:
			return true
	return false


func _wardrobe(h: HeroData) -> Dictionary:
	var now: int = Time.get_ticks_msec()
	var w: Dictionary = _worn.get(h.hero_id, {})
	if w.is_empty() or now > int(w["until"]):
		w = {"until": now + 500, "row": Palettes.hero_row(h.visual), "by_job": {},
			"base": ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, h.engraving_awake, h.weapon_broken())}
		_worn[h.hero_id] = w
	return w


## Nobody eats with a shield on, and a smith holds a tool.
static func _dressed_for(worn: Dictionary, doing: String) -> Array[String]:
	var known: Dictionary = worn["by_job"]
	if not known.has(doing):
		var base: Array[String] = worn["base"]
		match doing:
			"sleep", "cot":
				base = _only(base, ["head_"])          # only the head shows; the blanket has the rest
			"sleep_rough", "eat", "mourn", "talk", "read", "chant", "stand", "stir", "wade", "sell":
				base = _unarmed(base)
			"hammer", "chop", "stoke", "saw":
				base = _with_tool(base, "main_axe")
			"dig", "hoe", "reap":
				base = _with_tool(base, "main_fork")
		known[doing] = base
	return known[doing]


## What their face says while they stand still, for sheets that can draw it.
static func _face_of(h: HeroData, a: Dictionary, doing: String) -> String:
	if a["mate"] != "":
		return "angry"
	if doing == "lifted":
		return "shocked"
	if h.stress >= 70.0 or doing in ["mourn", "cot"]:
		return "worried"
	if h.fatigue >= 75.0:
		return "tired"
	return "glad" if doing in ["eat", "talk", "sell", "wade"] and h.stress < 40.0 else ""


## How high the chin is above the feet on this sheet, drawn at size 1. Read from the head with the shortest hair.
func _chin() -> float:
	if _chin_at <= 0.0:
		var m: Dictionary = assembler.meta
		for part: String in m["variants"]:
			if part.begins_with("head_"):
				var r: Dictionary = ModularSpriteAssembler.frame_rect(m, part, 4)
				var low: int = (r["at"] as Vector2i).y + (r["region"] as Rect2i).size.y
				_chin_at = maxf(_chin_at, float(int(m["cell"]) - int(m["foot"]) - low) / float(m.get("ppm", ModularSpriteAssembler.PIXELS_PER_METER)))
		_chin_at *= lerpf(1.0, 1.0 / cos(deg_to_rad(MasterCamera.PITCH)), 0.85)
	return _chin_at


static func _only(layers: Array[String], starts: Array) -> Array[String]:
	var out: Array[String] = []
	for l: String in layers:
		for s: String in starts:
			if l.begins_with(s):
				out.append(l)
	return out


static func _unarmed(layers: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for l: String in layers:
		if not l.begins_with("main_") and not l.begins_with("off_"):
			out.append(l)
	return out


static func _with_tool(layers: Array[String], tool_layer: String) -> Array[String]:
	var out: Array[String] = _unarmed(layers)
	out.append(tool_layer)
	return out


func _put_pips() -> void:
	var n: int = mini(_pip_rows.size(), _pips.instance_count)
	for i: int in n:
		var bob: float = 0.06 * sin(Time.get_ticks_msec() / 240.0 + i)
		_pips.set_instance_transform(i, Transform3D(Basis.IDENTITY, (_pip_rows[i][0] as Vector3) + Vector3(0, bob, 0)))
		_pips.set_instance_custom_data(i, Color(float(PIPS[_pip_rows[i][1]]), 0.62, 0, 0))
	_pips.visible_instance_count = n


# ------------------------------------------------------------------ for whoever asks

func position_of(id: String) -> Vector3:
	return actors[id]["pos"] if actors.has(id) else Vector3.ZERO


## The hero under a screen point, or "". Generous, because thumbs are.
func pick(camera: Camera3D, screen: Vector2, reach: float) -> String:
	var best: String = ""
	var top: float = reach
	for id: String in actors:
		var lying: bool = actors[id]["do"] in ["sleep", "cot"] and (actors[id]["path"] as Array).is_empty()
		var mid: Vector2 = camera.unproject_position((actors[id]["pos"] as Vector3) + (Vector3(0, 1.0, -0.9) if lying else Vector3(0, 1.7, 0)))
		var d: float = mid.distance_to(screen)
		if d < top:
			top = d
			best = id
	return best
