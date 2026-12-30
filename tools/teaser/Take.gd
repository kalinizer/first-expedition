extends Node
## The work behind film.gd: finds moments, films a shot, or proves that the camera changes nothing.

const Stage: GDScript = preload("res://tools/teaser/Stage.gd")
const TitleCard: GDScript = preload("res://tools/teaser/TitleCard.gd")
const FPS: int = 60
const RUN_UP: float = 0.6                # seconds that are filmed and cut away, so that everybody is in the middle of a movement

var _main: Node
var _stage: RefCounted
var _close: CloseUp
var _frames: int = 0                     # since the fight was opened: the only clock there is here
var _ticks_seen: Dictionary = {}         # tick -> how things stood
var _heard: Dictionary = {}              # sound -> the frame it was last begun in
var _hush: float = 0.0                   # milliseconds smaller sounds still step back
var _hush_to: int = 0
var _line: Label                         # what is written over the shot
var _said_from: int = -1
var _say_until: float = 0.0


func _ready() -> void:
	process_priority = 50                  # after MasterCamera and the arena, before the close camera
	process_mode = Node.PROCESS_MODE_ALWAYS


func run(what: PackedStringArray) -> int:
	match what[0] if not what.is_empty() else "":
		"find":
			return find(_shot_of(what))
		"same":
			return await same(_shot_of(what))
		"shot":
			var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(what[1]))
			var shot: Dictionary = (list["shots"] as Array)[int(what[2])]
			if shot.has("title"):
				return await title(shot)
			if shot.has("base"):
				return await base(shot)
			return await film(shot)
	print("find, shot or same: see film.gd")
	return 2


func _shot_of(what: PackedStringArray) -> Dictionary:
	return {"floor": int(what[1]), "seed": int(what[2]) if what.size() > 2 else 4812, "maps": what.size() < 4 or what[3] != "0", "star": int(what[4]) if what.size() > 4 else 0}


# ------------------------------------------------------------------ finding

func find(shot: Dictionary) -> int:
	var seen: Dictionary = Stage.new(shot).scout()
	if seen.has("error"):
		print(seen["error"])
		return 1
	print("Floor %d, seed %d: %s after %.1f seconds" % [shot["floor"], shot["seed"], seen["outcome"], int(seen["ticks"]) * CombatSimulator.DT])
	var nth: Dictionary = {}
	for m: Dictionary in seen["moments"]:
		nth[m["kind"]] = int(nth.get(m["kind"], -1)) + 1
		print("  %6.2f  %-9s %2d  %s, %s" % [m["at"], m["kind"], nth[m["kind"]], m["name"], m["other"]])
	return 0


## The moment a shot asks for: a kind and which of them, counted from 0. {} when there is none.
static func _pick(moments: Array, wanted: Dictionary) -> Dictionary:
	var left: int = int(wanted.get("nth", 0))
	for m: Dictionary in moments:
		if m["kind"] == wanted["on"]:
			if left == 0:
				return m
			left -= 1
	return {}


# ------------------------------------------------------------------ the fight on the screen

## The real client, straight in the fight: no base, no door.
func _raise(shot: Dictionary) -> String:
	GameState.autosave = false
	GameState.paused = true
	Sound.muted = true
	_main = (load("res://Main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	seed(int(shot.get("seed", 4812)))
	_stage = Stage.new(shot)
	var why: String = _stage.open()
	if why != "":
		return why
	(_main.screen as Node).queue_free()
	_main.screen = null
	_main._leave_base()
	_main._enter_tower()
	_main.arena.people.patient = false         # clothes made on another thread arrive when they please
	Sound.levels["music"] = 0.0                # one piece of music goes under the whole film when it is joined
	Sound._apply()
	GameState.raid_ticked.connect(func(sim: CombatSimulator) -> void:
		_stage.orders(sim)
		_ticks_seen[sim.ticks] = Rewatch.mark(sim))
	_close = CloseUp.watch(_main.arena, [_main.combat_hud, _main.swipe] as Array[CanvasItem])
	await get_tree().process_frame
	return ""


## Runs the fight up to a time without drawing it.
func _forward(to: float) -> void:
	var sim: CombatSimulator = GameState.session.raid
	while sim.outcome == "" and sim.time < to:
		GameState.advance_raid(CombatSimulator.DT)
		var a: ArenaView = _main.arena
		a.fx._live.clear()                       # or everything since the start would still be in the air
		a.sparks._live.clear()
		a._later.clear()
		a._hold = 0.0
		a.camera.shake = 0.0
		_main.swipe._numbers.clear()
		_main.swipe._banners.clear()
	if sim.tour.size() > 0:
		_main.arena.place.unseen.follow(sim, 0.0)
	_main.arena._aim_camera(0.0)
	_main.camera.snap()


func film(shot: Dictionary) -> int:
	var known: Dictionary = Stage.new(shot).scout()
	if known.has("error"):
		print("TAKE ", JSON.stringify({"error": known["error"]}))
		return 1
	var near: Dictionary = shot.get("close", {})
	var moment: Dictionary = _pick(known["moments"], near) if not near.is_empty() else {}
	if not near.is_empty() and moment.is_empty():
		print("TAKE ", JSON.stringify({"error": "no such moment: %s" % JSON.stringify(near)}))
		return 1
	var why: String = await _raise(shot)
	if why != "":
		print("TAKE ", JSON.stringify({"error": why}))
		return 1
	# "from" is a time in the fight, or, with a close-up, how long before the moment ("before")
	var from: float = float(moment["at"]) - float(shot["before"]) if shot.has("before") else float(shot["from"])
	var hud: bool = bool(shot.get("hud", true))
	for c: CanvasItem in [_main.combat_hud, _main.swipe]:
		c.visible = hud
	_main.combat_hud._teaching = false         # the line for somebody who plays for the first time
	_main.combat_hud._hint.visible = false
	_forward(maxf(0.0, from - RUN_UP))
	var cuts_in: bool = float(near.get("in", 0.5)) <= 0.0
	var gone_in: bool = false
	var gone_out: bool = false
	var began: int = -1
	var first: int = 0
	var sim: CombatSimulator = GameState.session.raid
	GameState.paused = false
	_say(shot)
	var total: int = roundi(float(shot["seconds"]) * FPS)
	while _frames - began < total or began < 0:
		var now: float = sim.time + _main.arena._since_tick
		if not moment.is_empty() and not gone_in and now >= float(moment["at"]) - float(near.get("lead", 1.0)):
			gone_in = true
			_close.go(moment, near)
		if gone_in and not gone_out and near.has("hold") and now >= float(moment["at"]) + float(near["hold"]):
			gone_out = true
			_close.leave(float(near.get("out", 0.4)))
		if began < 0 and now >= from and (not cuts_in or gone_in or float(near.get("lead", 1.0)) < float(shot.get("before", 0.0))):
			began = _frames
			first = Engine.get_process_frames()
			Sound.muted = false
			_said_from = _frames
		await get_tree().process_frame
		if not is_instance_valid(sim) or GameState.session.raid == null:
			break
	var same_fight: bool = _ticks_seen.size() > 0
	for t: int in _ticks_seen:
		same_fight = same_fight and known["marks"].get(t) == _ticks_seen[t]
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first, "ended": sim.time, "ticks": _ticks_seen.size(), "same": same_fight, "camera": _close.report,
		"moment": {} if moment.is_empty() else {"kind": moment["kind"], "at": moment["at"], "who": moment["name"], "other": moment["other"], "yaw": rad_to_deg(_close._yaw), "lift": _close._lift, "far": _close._far}}))
	return 0


## One dry line at the foot of the picture.
func _say(shot: Dictionary) -> void:
	if not shot.has("say"):
		return
	var over: CanvasLayer = CanvasLayer.new()
	over.layer = 90
	add_child(over)
	_line = UiKit.label(str(shot["say"]), 25, UiKit.IVORY, "title")
	_line.theme = UiKit.theme()
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line.offset_bottom = -34.0
	_line.add_theme_constant_override("outline_size", 7)
	_line.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.9))
	_line.modulate.a = 0.0
	over.add_child(_line)
	_say_until = float(shot["seconds"])


## The settlement of an account that has come far, with the camera going slowly from one place to another.
func base(shot: Dictionary) -> int:
	GameState.autosave = false
	Sound.muted = true
	_main = (load("res://Main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	seed(int(shot.get("seed", 4812)))
	GameState.new_account(int(shot.get("seed", 4812)), "Standard")
	var s: GameSession = GameState.session
	for i: int in int(shot.get("people", 24)):
		s.heroes.append(MoebiusSummoner.summon(4812, "Standard", "normal", 100 + i, s.atlas))
	for id: String in s.citadel.levels.keys():
		s.citadel.levels[id] = int(Tables.table("facilities")["facilities"][id]["max_level"])
	s.clock.hours = int(shot["hour"])
	for h: HeroData in s.heroes:
		h.star_rank = 2 + h.summon_index % 3
	(_main.screen as Node).queue_free()
	_main.screen = null
	_main._enter_base()
	_main.root_control.visible = false
	Sound.levels["music"] = 0.0
	Sound._apply()
	_say(shot)
	var there: Vector3 = ThreeTerraceCitadel.PADS[shot["at"]]["at"]           # where it stands in this layout
	var a: Array = shot["from_at"]
	var b: Array = shot["to_at"]
	var total: int = roundi(float(shot["seconds"]) * FPS)
	var first: int = 0
	for i: int in total + 90:
		if i == 90:
			first = Engine.get_process_frames()
			Sound.muted = false
			_said_from = _frames
		var k: float = clampf((i - 90.0) / total, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5
		_main.camera.goal_focus = there + Vector3(lerpf(a[0], b[0], k), lerpf(a[1], b[1], k), lerpf(a[2], b[2], k))
		_main.camera.goal_distance = lerpf(a[3], b[3], k)
		_main.camera.snap()
		await get_tree().process_frame
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first}))
	return 0


func title(shot: Dictionary) -> int:
	seed(1)
	var card: Control = TitleCard.new()
	card.lasts = float(shot["seconds"])
	get_tree().root.content_scale_factor = get_tree().root.size.y / 420.0       # as Main does it
	get_tree().root.add_child(card)
	await get_tree().process_frame
	var first: int = Engine.get_process_frames()
	for i: int in roundi(float(shot["seconds"]) * FPS):
		await get_tree().process_frame
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first}))
	return 0


# ------------------------------------------------------------------ the same film every time

## Shaking and the pauses between sounds go by the clock on the wall in the client. In a film they go by its frames.
func _process(_delta: float) -> void:
	_frames += 1
	if _line != null and _said_from >= 0:
		var t: float = float(_frames - _said_from) / FPS
		_line.modulate.a = smoothstep(0.15, 0.5, t) * (1.0 - smoothstep(_say_until - 0.35, _say_until - 0.1, t))
	if _main == null or _main.arena == null:
		return
	var c: MasterCamera = _main.camera
	var ms: float = _frames * 1000.0 / FPS
	var a: float = deg_to_rad(MasterCamera.PITCH)
	c.position = c.focus + Vector3(0, sin(a), cos(a)) * c.distance + Vector3(sin(ms * 0.071), cos(ms * 0.053), 0) * c.shake * c.shake * 0.35
	var now: int = Time.get_ticks_msec()
	for id: String in Sound._last.keys():
		if not _heard.has(id) or _heard[id][1] != Sound._last[id]:
			_heard[id] = [_frames, 0]
		if (_frames - int(_heard[id][0])) * 1000.0 / FPS >= float(Sound.GAPS.get(id, 40)):
			Sound._last.erase(id)
			_heard.erase(id)
		else:
			Sound._last[id] = now
			_heard[id][1] = now
	if Sound._until != _hush_to:
		_hush = float(Sound._until - now)
	_hush -= 1000.0 / FPS
	Sound._until = now + roundi(_hush) if _hush > 0.0 else 0
	_hush_to = Sound._until


# ------------------------------------------------------------------ proof

## The fight without a picture, and once more in the client with the close camera going in at every single moment of it.
func same(shot: Dictionary) -> int:
	var bare: Dictionary = Stage.new(shot).scout()
	if bare.has("error"):
		print(bare["error"])
		return 1
	await _raise(shot)
	var sim: CombatSimulator = GameState.session.raid
	var todo: Array = bare["moments"]
	var went: int = 0
	GameState.paused = false
	while sim.outcome == "" and is_instance_valid(sim) and sim.ticks < Stage.LONGEST:
		while not todo.is_empty() and float(todo[0]["at"]) - 1.0 <= sim.time:
			_close.go(todo.pop_front(), {"in": 0.2, "slow": went % 3 == 0})
			went += 1
		if _close.busy() and float(_close.moment["at"]) + 0.6 < sim.time:
			_close.leave(0.3)
		await get_tree().process_frame
	var other: int = 0
	for t: int in bare["marks"]:
		other += int(_ticks_seen.get(t) != bare["marks"][t])
	var fine: bool = other == 0 and _ticks_seen.size() == int(bare["ticks"]) and sim.outcome == bare["outcome"]
	print("Floor %d, seed %d: bare %s in %d ticks, filmed %s in %d ticks, %d close-ups, %d ticks differ. %s. Camera: %s" % [shot["floor"], shot["seed"], bare["outcome"], bare["ticks"],
		sim.outcome, _ticks_seen.size(), went, other, "The same fight" if fine else "NOT THE SAME", JSON.stringify(_close.report)])
	Engine.time_scale = 1.0
	return 0 if fine else 1
