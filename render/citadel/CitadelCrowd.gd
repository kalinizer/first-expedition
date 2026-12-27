class_name CitadelCrowd extends Node3D
## Walks everyone to wherever their current activity happens and draws them. Only for show: it reads
## the session and never changes it.

const WALK: float = 2.3

var assembler: ModularSpriteAssembler
var marks: GroundMarks
var lifted: String = ""                # hero being dragged
var lifted_at: Vector3
var selected: String = ""
var actors: Dictionary = {}            # hero id -> {pos, path, spot, goal, state, t, face, phase}
var arrivals: Dictionary = {}          # hero id -> seconds since the light brought them


func _ready() -> void:
	marks = GroundMarks.new()
	add_child(marks)
	assembler = ModularSpriteAssembler.new()
	add_child(assembler)
	assembler.fit_to_pitch(MasterCamera.PITCH)


func welcome(id: String) -> void:
	arrivals[id] = 0.0
	var p: Vector3 = ThreeTerraceCitadel.PADS["plaza"]["at"] + Vector3(0, 0.28, 0)
	actors[id] = _actor(p)
	actors[id]["hold"] = 2.2


func _actor(p: Vector3) -> Dictionary:
	return {"pos": p, "path": [], "spot": Vector3.INF, "goal": "", "state": "idle", "t": randf() * 3.0, "face": Vector2(1, 1), "hold": 0.0}


## Everyone jumps to where they should be. Used after time has been skipped.
func settle() -> void:
	for id: String in actors:
		actors[id]["goal"] = ""
		actors[id]["snap"] = true


func _spot_for(id: String, activity: String) -> Vector3:
	var taken: Array[Vector3] = []
	for other: String in actors:
		if other != id:
			taken.append(actors[other]["spot"])
	for s: Vector3 in ThreeTerraceCitadel.SPOTS.get(activity, ThreeTerraceCitadel.SPOTS["Rest"]):
		if not taken.has(s):
			return s
	var p: Vector3 = ThreeTerraceCitadel.SPOTS["Talk"][0]
	return p + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-0.6, 0.6))


func _process(delta: float) -> void:
	marks.begin()
	assembler.begin()
	var s: GameSession = GameState.session
	if s != null:
		for id: String in actors.keys():
			if s.hero(id) == null:
				actors.erase(id)
		for h: HeroData in s.heroes:
			if h.activity == "Tower":
				actors.erase(h.hero_id)
				continue
			if not actors.has(h.hero_id):
				actors[h.hero_id] = _actor(_spot_for(h.hero_id, h.activity))
			_step(h, actors[h.hero_id], delta)
			_draw(h, actors[h.hero_id], delta)
	assembler.finish()
	marks.finish()


func _step(h: HeroData, a: Dictionary, delta: float) -> void:
	a["t"] = float(a["t"]) + delta
	if h.hero_id == lifted:
		return
	if float(a["hold"]) > 0.0:
		a["hold"] = float(a["hold"]) - delta
		return
	if a["goal"] != h.activity:
		a["goal"] = h.activity
		a["spot"] = _spot_for(h.hero_id, h.activity)
		if a.get("snap", false):
			a["pos"] = a["spot"]
			a["path"] = []
			a["snap"] = false
		else:
			a["path"] = ThreeTerraceCitadel.path(a["pos"], a["spot"])
	var path: Array = a["path"]
	if path.is_empty():
		_pose(h, a)
		return
	var pos: Vector3 = a["pos"]
	var next: Vector3 = path[0]
	var flat: Vector2 = Vector2(next.x - pos.x, next.z - pos.z)
	var step: float = WALK * delta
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
	a["pos"] = pos
	_set_state(a, "walk")


func _set_state(a: Dictionary, s: String) -> void:
	if a["state"] != s:
		a["state"] = s
		a["t"] = 0.0


func _pose(h: HeroData, a: Dictionary) -> void:
	match h.activity:
		"Train", "Duel":
			a["face"] = Vector2(0.4, -1.0) if h.activity == "Train" else Vector2(1.0 if (a["spot"] as Vector3).x < 1.5 else -1.0, 0.1)
			var swing: String = h.weapon_row()["anim"]
			if float(a["t"]) > (1.5 if a["state"] == swing else 0.4):
				a["state"] = swing
				a["t"] = 0.0
		"Craft":
			a["face"] = Vector2(1, 0.2)
			if a["state"] != "weapon_swing" or float(a["t"]) > 0.9:
				a["state"] = "weapon_swing"
				a["t"] = 0.0
		"Cook", "Petition", "Mourn":
			a["face"] = Vector2(0.4, -1.0)
			_set_state(a, "idle")
		_:
			if a["state"] != "idle":
				a["face"] = Vector2(1.0 if hash(h.hero_id) % 2 == 0 else -1.0, 0.6)
			_set_state(a, "idle")


func _draw(h: HeroData, a: Dictionary, delta: float) -> void:
	var pos: Vector3 = a["pos"]
	var state: String = a["state"]
	var flash: float = 0.0
	var fade: float = 0.0
	if h.hero_id == lifted:
		pos = lifted_at + Vector3(0, 0.55, 0)
		state = "hit"
		marks.disc(lifted_at, 0.7, Color("38bdf8"), 3)
	elif h.hero_id == selected:
		marks.disc(pos, 0.62, Color("38bdf8"), 3)
	if arrivals.has(h.hero_id):
		var t: float = float(arrivals[h.hero_id]) + delta
		arrivals[h.hero_id] = t
		flash = clampf(1.0 - t / 1.3, 0.0, 1.0)
		fade = clampf(1.0 - t / 0.8, 0.0, 1.0)
		if t > 2.0:
			arrivals.erase(h.hero_id)
	marks.shadow(Vector3(pos.x, ThreeTerraceCitadel.height_at(pos.x, pos.z) if h.hero_id != lifted else lifted_at.y, pos.z), 0.42)
	assembler.add(ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, h.engraving_awake, h.weapon_broken()),
		Palettes.hero_row(h.visual), pos, state, a["t"], a["face"], flash, fade)


func position_of(id: String) -> Vector3:
	return actors[id]["pos"] if actors.has(id) else Vector3.ZERO


## The hero under a screen point, or "". Generous, because thumbs are.
func pick(camera: Camera3D, screen: Vector2, reach: float) -> String:
	var best: String = ""
	var top: float = reach
	for id: String in actors:
		var mid: Vector2 = camera.unproject_position((actors[id]["pos"] as Vector3) + Vector3(0, 1.1, 0))
		var d: float = mid.distance_to(screen)
		if d < top:
			top = d
			best = id
	return best
