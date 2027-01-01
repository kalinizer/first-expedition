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
var _line: Control                       # what is written over the shot
var _words: VBoxContainer                # its lines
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
			if shot.has("beats"):
				shot["seconds"] = ceilf(float(shot["beats"]) * 60.0 / float(list["bpm"]) * FPS + 1.0) / FPS
			if shot.has("card"):
				return await card(shot)
			if shot.has("title"):
				return await title(shot)
			if shot.has("trauma"):
				return await depths(shot)
			if shot.has("screen"):
				return await screen(shot)
			if shot.has("base"):
				return await base(shot)
			return await film(shot)
	print("find, shot or same: see film.gd")
	return 2


func _shot_of(what: PackedStringArray) -> Dictionary:
	return {"floor": int(what[1]), "seed": int(what[2]) if what.size() > 2 else 4812, "maps": what.size() < 4 or what[3] != "0", "star": int(what[4]) if what.size() > 4 else 0, "hold_back": float(what[5]) if what.size() > 5 else -1.0}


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
		if gone_in and _words != null:           # the game's own buttons are gone, and the words come down to where they always are
			_words.offset_bottom = move_toward(_words.offset_bottom, -20.0, 160.0 / FPS)
		if gone_in and not gone_out and near.has("hold") and now >= float(moment["at"]) + float(near["hold"]):
			gone_out = true
			_close.leave(float(near.get("out", 0.4)))
		if began < 0 and now >= from and (not cuts_in or gone_in or float(near.get("lead", 1.0)) < float(shot.get("before", 0.0))):
			began = _frames
			first = Engine.get_process_frames()
			Sound.muted = false
			_said_from = _frames
		if shot.has("dist"):                 # how far off the camera stands, from the first second to the last
			_main.camera.goal_distance = lerpf(float(shot["dist"][0]), float(shot["dist"][1]), clampf(float(_frames - began) / total, 0.0, 1.0) if began >= 0 else 0.0)
			_main.camera.distance = _main.camera.goal_distance
		await get_tree().process_frame
		if not is_instance_valid(sim) or GameState.session.raid == null:
			break
	var same_fight: bool = _ticks_seen.size() > 0
	for t: int in _ticks_seen:
		same_fight = same_fight and known["marks"].get(t) == _ticks_seen[t]
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first, "ended": sim.time, "ticks": _ticks_seen.size(), "same": same_fight, "camera": _close.report,
		"moment": {} if moment.is_empty() else {"kind": moment["kind"], "at": moment["at"], "who": moment["name"], "other": moment["other"], "yaw": rad_to_deg(_close._yaw), "lift": _close._lift, "far": _close._far}}))
	return 0


## What is written over the shot: "head" is the name of a part of the game, "say" one dry line below it. On a soft dark edge, so it can
## be read over anything. "side": left, middle (as it is without a head) or right; "high" puts it at the top, where a screen has its buttons below.
func _say(shot: Dictionary) -> void:
	if not shot.has("say") and not shot.has("head"):
		return
	var over: CanvasLayer = CanvasLayer.new()
	over.layer = 90
	add_child(over)
	_line = Control.new()
	_line.theme = UiKit.theme()
	_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.modulate.a = 0.0
	over.add_child(_line)
	var high: bool = shot.has("high")
	var shade: TextureRect = TextureRect.new()
	var fade: GradientTexture2D = GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(0.02, 0.015, 0.03, 0.0), Color(0.02, 0.015, 0.03, 0.88)])
	fade.fill_from = Vector2(0, 1 if high else 0)
	fade.fill_to = Vector2(0, 0 if high else 1)
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if high else Control.PRESET_BOTTOM_WIDE)
	if high:
		shade.offset_bottom = 120.0
	else:
		shade.visible = not shot.has("lift")
		shade.offset_top = -230.0 if shot.has("deep") else -130.0      # deep: over a page full of words
		if shot.has("deep"):
			fade.gradient.add_point(0.5, Color(0.02, 0.015, 0.03, 0.96))
	_line.add_child(shade)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 34.0
	box.offset_right = -34.0
	box.offset_top = 16.0
	box.offset_bottom = -20.0 - float(shot.get("lift", 0.0))      # lift: above what the game itself has down there
	box.alignment = BoxContainer.ALIGNMENT_BEGIN if high else BoxContainer.ALIGNMENT_END
	_line.add_child(box)
	_words = box
	var side: String = str(shot.get("side", "left" if shot.has("head") else "middle"))
	for what: Array in [["head", 38, UiKit.IVORY], ["say", 19 if shot.has("head") else 25, Color("e2c98f") if shot.has("head") else UiKit.IVORY]]:
		if not shot.has(what[0]):
			continue
		var l: Label = UiKit.label(str(shot[what[0]]), what[1], what[2], "title")
		l.horizontal_alignment = {"left": HORIZONTAL_ALIGNMENT_LEFT, "right": HORIZONTAL_ALIGNMENT_RIGHT}.get(side, HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.03, 0.9))
		box.add_child(l)
	_say_until = float(shot["seconds"])


## An account out of a file, as the bot has lived it (tools/teaser/live.gd), or a new one.
func _account(shot: Dictionary) -> GameSession:
	GameState.autosave = false
	if shot.has("save"):
		GameState.session = GameSession.from_dict(bytes_to_var(FileAccess.get_file_as_bytes(str(shot["save"]))))
	else:
		GameState.new_account(int(shot.get("seed", 4812)), "Standard")
	var s: GameSession = GameState.session   # nothing that waits for an answer covers what is to be seen
	s.report = {}
	s.trial = {}
	s.decision = {}
	if shot.has("hour"):                     # of the day they are in
		GameState.session.clock.hours = floorf(GameState.session.clock.hours / 24.0) * 24.0 + float(shot["hour"])
		for i: int in int(shot.get("live", 0)):        # the game's own hours up to then, so that everybody is where they would be
			if i == 0:
				s.clock.hours -= float(shot["live"])
			s.advance_hour()
		s.report = {}
		s.trial = {}
		s.decision = {}
	return GameState.session


## Everybody has just been put somewhere: let them walk off to what they do, at eight times the speed, before the film begins.
func _settle(seconds: float) -> void:
	Engine.time_scale = 8.0
	for i: int in roundi(seconds * FPS / 8.0):
		await get_tree().process_frame
	Engine.time_scale = 1.0


## A real screen of the real client. "do": [[second, what]]: things done meanwhile, as a player would, with main, s (the account),
## g (GameState) and screen (what is open). "first": the same before anything is filmed. "skip": seconds that pass unseen.
func screen(shot: Dictionary) -> int:
	Sound.muted = true
	_main = (load("res://Main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	seed(int(shot.get("seed", 4812)))
	_account(shot)
	(_main.screen as Node).queue_free()
	_main.screen = null
	_main._enter_base()
	Sound.levels["music"] = 0.0
	Sound._apply()
	await _settle(float(shot.get("settle", 4.0)))
	for what: String in shot.get("first", []):
		_do(what)
		await get_tree().process_frame
	if shot["screen"] != "":
		_main.open_screen(shot["screen"])
	_say(shot)
	var skip: int = roundi(float(shot.get("skip", 0.6)) * FPS)
	var todo: Array = (shot.get("do", []) as Array).duplicate()
	var first: int = 0
	for i: int in roundi(float(shot["seconds"]) * FPS) + skip:
		if i == skip:
			first = Engine.get_process_frames()
			Sound.muted = false
			_said_from = _frames
		while not todo.is_empty() and float(todo[0][0]) * FPS <= i - skip:
			_do(todo.pop_front()[1])
		await get_tree().process_frame
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first}))
	return 0


## A promotion as it is played: somebody walks through what they lived, and the light goes where a player would drag it.
## "trauma" and "seed" choose the past, "room" where the film begins, "in" how many seconds into that room.
func depths(shot: Dictionary) -> int:
	Sound.muted = true
	GameState.autosave = false
	var s: GameSession
	for n: int in 60:
		s = GameSession.create(int(shot.get("seed", 4812)) + n, "Standard")
		HomeDimension.begin(s)
		while s.heroes.size() < 6:
			s.heroes.append(MoebiusSummoner.summon(int(shot.get("seed", 4812)) + n, "Standard", "normal", 100 + s.heroes.size(), s.atlas))
		var h: HeroData = s.heroes[0]
		h.trauma = str(shot["trauma"])
		h.level = h.promotion_level()
		h.skill_proficiencies[h.main_skill()] = 100000
		h.growth_ceiling = 6
		s.citadel.stones = 50
		var f: HeroData = s.heroes[1]
		h.remember({"kind": "saw_die", "day": 2, "floor": 7, "who": f.given_name(), "who_id": f.hero_id})
		h.remember({"kind": "wounded", "day": 3, "floor": 9, "foe": "hobgoblin", "boss": false, "foe_name": "a Hobgoblin"})
		s.start_promotion(h.hero_id)
		if not s.trial.is_empty() and s.trial["success"]:
			break
	GameState.session = s
	_main = (load("res://Main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	(_main.screen as Node).queue_free()
	_main.screen = null
	seed(int(shot.get("seed", 4812)))
	_main._enter_base()                      # opens the promotion by itself, since one is under way
	Sound.levels["music"] = 0.0
	Sound._apply()
	for i: int in 3:
		await get_tree().process_frame
	var p: DepthsPlay = null
	for c: Node in (_main.screen as Node).get_children():
		if c is DepthsPlay:
			p = c
	if p == null:
		print("TAKE ", JSON.stringify({"error": "nobody walks"}))
		return 1
	_say(shot)
	var first: int = -1
	var total: int = roundi(float(shot["seconds"]) * FPS)
	for i: int in 90 * FPS:
		if first < 0 and is_instance_valid(p) and (p._room > int(shot["room"]) or p._room == int(shot["room"]) and p._in >= float(shot.get("in", 0.0))):
			first = Engine.get_process_frames()
			Sound.muted = false
			_said_from = _frames
		if first >= 0 and Engine.get_process_frames() - first >= total:
			break
		if is_instance_valid(p) and p.view != null:
			if p._in > float(shot.get("search", 1.6)) and p._room < p._last():
				p._wanted = p._wanted.lerp(p.view.keepsake, 0.035)
			if p._room == p._last() and p._in > 3.0 and not p.trial.has("word"):
				p._speak("look")
		await get_tree().process_frame
	print("TAKE ", JSON.stringify({"first": maxi(first, 0), "frames": total} if first >= 0 else {"error": "never came to that room"}))
	return 0


## For "do": buttons with these words are not drawn, where the caption goes.
func hide_words(words: String) -> void:
	for b: Node in (_main.screen as Node).find_children("*", "Button", true, false):
		if (b as Button).text == words:
			b.modulate.a = 0.0


## For "do": the list of the open screen glides to where these words stand.
func scroll_to(words: String, seconds: float = 0.0) -> void:
	for l: Node in (_main.screen as Node).find_children("*", "Label", true, false):
		if (l as Label).text == words:
			var list: Node = l.get_parent()
			while list != null and not list is ScrollContainer:
				list = list.get_parent()
			if list != null:
				var to: int = int((list as ScrollContainer).scroll_vertical + (l as Label).global_position.y - (list as ScrollContainer).global_position.y)
				if seconds <= 0.0:
					list.scroll_vertical = to
				else:
					create_tween().set_trans(Tween.TRANS_SINE).tween_property(list, "scroll_vertical", to, seconds)
				return


func _do(what: String) -> void:
	var e: Expression = Expression.new()
	if e.parse(what, ["main", "s", "g", "screen"]) != OK:
		push_error("%s: %s" % [what, e.get_error_text()])
		return
	e.execute([_main, GameState.session, GameState, _main.screen], self)
	if e.has_execute_failed():
		push_error("%s: %s" % [what, e.get_error_text()])


## The settlement of an account that has come far, with the camera going slowly from one place to another.
func base(shot: Dictionary) -> int:
	GameState.autosave = false
	Sound.muted = true
	_main = (load("res://Main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().process_frame
	seed(int(shot.get("seed", 4812)))
	var s: GameSession = _account(shot)
	for i: int in int(shot.get("people", 0 if shot.has("save") else 24)):
		s.heroes.append(MoebiusSummoner.summon(4812, "Standard", "normal", 100 + i, s.atlas))
	for id: String in s.citadel.levels.keys() if not shot.has("save") else []:
		s.citadel.levels[id] = int(Tables.table("facilities")["facilities"][id]["max_level"])
	(_main.screen as Node).queue_free()
	_main.screen = null
	_main._enter_base()
	_main.root_control.visible = false
	Sound.levels["music"] = 0.0
	Sound._apply()
	if shot.has("live"):
		await get_tree().process_frame
		_main.crowd.settle()
	await _settle(float(shot.get("settle", 3.0 if shot.has("live") else 24.0)))
	for c: Node in _main.crowd.find_children("*", "MultiMeshInstance3D", true, false):
		if (c as MultiMeshInstance3D).multimesh == _main.crowd._pips:       # the small signs over their heads are for somebody who plays
			c.visible = false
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
		for l: Label3D in _main.crowd._said.values():      # what they say to each other is too long for a film
			l.visible = false
		await get_tree().process_frame
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first}))
	return 0


## One line on black.
func card(shot: Dictionary) -> int:
	get_tree().root.content_scale_factor = get_tree().root.size.y / 420.0
	var dark: ColorRect = ColorRect.new()
	dark.color = Color.BLACK
	dark.theme = UiKit.theme()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(dark)
	var l: Label = UiKit.label(str(shot["card"]), 27, UiKit.IVORY, "title")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.add_child(l)
	await get_tree().process_frame
	l.pivot_offset = l.size * 0.5
	var first: int = Engine.get_process_frames()
	var long: float = float(shot["seconds"])
	for i: int in roundi(long * FPS):
		var at: float = float(i) / FPS
		l.modulate.a = smoothstep(0.1, 0.5, at) * (1.0 - smoothstep(long - 0.45, long - 0.1, at))
		l.scale = Vector2.ONE * (1.0 + 0.025 * at / long)
		await get_tree().process_frame
	print("TAKE ", JSON.stringify({"first": first, "frames": Engine.get_process_frames() - first}))
	return 0


func title(shot: Dictionary) -> int:
	seed(1)
	var card: Control = TitleCard.new()
	card.lasts = float(shot["seconds"])
	card.under = str(shot.get("under", ""))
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
