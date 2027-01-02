extends SceneTree
## Runs the real client in a window and drives it with real input events, for screenshots and for the
## play-through check. Needs a display (or xvfb-run).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tests/Drive.gd -- <plan.txt> <out_dir>
## Plan lines:
##   title
##   new <seed> <difficulty>      load                    wait <seconds>      shot <name>
##   tap <x> <y>                  drag <x> <y> <x> <y> [seconds]              press <button text>
##   hero <n> | drop <n> <station>   pan <dx> <dy>        zoom <factor>       do <expression on session `s` / GameState `g`>
##   fingers <x1> <y1> <x2> <y2> <dx> <dy> <spread>
##   lose <n>                     a death with witnesses
##   fight | manage               the bot plays the raid on screen, or runs the base for a day
##   listen | keep <name>         writes down everything that is heard in between, as a wav (works with --audio-driver Dummy too)
##   until <expression>           dump                    size <w> <h>

var _out: String
var _page: Node
var _main: Node
var _last_touch: Vector2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_out = a[1]
	DirAccess.make_dir_recursive_absolute(_out)
	var gs: Node = root.get_node("GameState")
	gs.slot = "user://drive_%d.sav" % OS.get_process_id()
	Input.emulate_touch_from_mouse = true      # lists only follow a finger where Godot believes there is a touchscreen
	_main = load("res://Main.tscn").instantiate()
	root.add_child(_main)
	await _frames(3)
	for line: String in FileAccess.get_file_as_string(a[0]).split("\n"):
		var t: String = line.strip_edges()
		if t == "" or t.begins_with("#"):
			continue
		print("> ", t)
		await _step(t, gs)
	load("res://core/save/IronmanSerializer.gd").erase(gs.slot)
	quit()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _step(t: String, gs: Node) -> void:
	var w: PackedStringArray = t.split(" ", false)
	match w[0]:
		"new":
			gs.new_account(root.get_node("SeedManager").seed_from_text(w[1]), w[2])
			_main.screen.started.emit()
			await _frames(3)
		"title":                     # close the client and open it again, as after a restart
			_main.queue_free()
			gs.session = null
			await _frames(2)
			_main = load("res://Main.tscn").instantiate()
			root.add_child(_main)
			await _frames(4)
		"load":
			await _press("Continue")
		"wait":
			await create_timer(float(w[1])).timeout
		"shot":
			await _frames(2)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(_out.path_join(w[1] + ".png"))
		"listen":
			var rec: AudioEffectRecord = AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, rec)
			rec.set_recording_active(true)
		"keep":
			var rec: AudioEffectRecord = AudioServer.get_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
			var heard: AudioStreamWAV = rec.get_recording()
			rec.set_recording_active(false)
			if heard != null:
				heard.save_to_wav(_out.path_join(w[1] + ".wav"))
			AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
		"size":
			root.size = Vector2i(int(w[1]), int(w[2]))
			await _frames(4)
		"tap":
			await _touch_tap(_p(w, 1))
		"drag":
			await _touch_drag(_p(w, 1), _p(w, 3), float(w[5]) if w.size() > 5 else 0.5)
		"carry":         # carry <x> <y> <x> <y>: held first, then drawn across, and the finger stays down until "release"
			_touch(_p(w, 1), true)
			await create_timer(0.7).timeout
			for i: int in 13:
				var d: InputEventScreenDrag = InputEventScreenDrag.new()
				d.position = _p(w, 1).lerp(_p(w, 3), i / 12.0)
				Input.parse_input_event(d)
				await process_frame
			_last_touch = _p(w, 3)
		"press":
			await _press(t.substr(6))
		"arrow":         # arrow <x> <z> <x> <z> [seconds]: a real drag between two field positions, in metres
			await _touch_drag(_field(w, 1), _field(w, 3), float(w[5]) if w.size() > 5 else 0.6, 0.35)
		"arrowhold":     # the same, but the finger stays down until "release"
			await _touch_drag(_field(w, 1), _field(w, 3), 0.5, -1.0)
			_last_touch = _field(w, 3)
		"release":
			_touch(_last_touch, false)
			await _frames(2)
		"field":         # field <x> <z>: tap that spot on the field
			await _touch_tap(_field(w, 1))
		"pinch":         # pinch <from_px> <to_px>: two real fingers around the middle of the screen
			await _pinch(float(w[1]), float(w[2]))
		"hero":
			await _touch_tap(_hero_px(int(w[1]), gs))
			await create_timer(0.4).timeout
		"drop":
			var pad: Vector3 = load("res://render/citadel/ThreeTerraceCitadel.gd").PADS[w[2]]["at"]
			var from: Vector2 = _hero_px(int(w[1]), gs)
			_touch(from, true)
			await create_timer(1.6).timeout        # held, and the camera has stepped back to show every ward
			var to: Vector2 = _px(pad)
			for i: int in 21:
				var d: InputEventScreenDrag = InputEventScreenDrag.new()
				d.position = from.lerp(to, i / 20.0)
				Input.parse_input_event(d)
				await process_frame
			if w.size() > 3:                       # drop <n> <station> <shot>: a picture while they are in the air
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_out.path_join(w[3] + ".png"))
			_touch(to, false)
			await _frames(3)
		"carry":                     # carry <key> <dx> <dy> [shot]: in the laying out of the base, a building so many metres from where it is
			var plan: Dictionary = _main.screen._plan()
			var it: Dictionary = plan["cells"].get(w[1], plan["plots"].get(w[1], {}))
			var high: float = plan["heights"][it["ward"]]
			if w[2] == "onto":                 # carry <key> onto <other> [shot]
				var on: Vector2 = plan["cells"].get(w[3], plan["plots"].get(w[3], {}))["at"] - it["at"]
				w[2] = str(on.x)
				w[3] = str(on.y)
			_main.camera.goal_focus = Vector3(it["at"].x + float(w[2]) / 2.0, high, it["at"].y + float(w[3]) / 2.0)
			await create_timer(0.9).timeout
			var a: Vector2 = _px(Vector3(it["at"].x, high, it["at"].y))
			var b: Vector2 = _px(Vector3(it["at"].x + float(w[2]), high, it["at"].y + float(w[3])))
			_touch(a, true)
			for i: int in 21:
				var d: InputEventScreenDrag = InputEventScreenDrag.new()
				d.position = a.lerp(b, i / 20.0)
				Input.parse_input_event(d)
				await process_frame
			if w.size() > 4:
				await _frames(2)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(_out.path_join(w[4] + ".png"))
			_touch(b, false)
			await _frames(3)
		"draw":                      # draw <ward> <x y> <x y> ...: a finger over the ground, in metres
			var high: float = _main.screen._plan["heights"][int(w[1])]
			_touch(_px(Vector3(float(w[2]), high, float(w[3]))), true)
			for j: int in range(4, w.size() - 1, 2):
				for i: int in 12:
					var d: InputEventScreenDrag = InputEventScreenDrag.new()
					d.position = _px(Vector3(float(w[j - 2]), high, float(w[j - 1]))).lerp(_px(Vector3(float(w[j]), high, float(w[j + 1]))), (i + 1) / 12.0)
					Input.parse_input_event(d)
					await process_frame
			_touch(_px(Vector3(float(w[-2]), high, float(w[-1]))), false)
			await _frames(3)
		"lantern":                   # lantern <n>: tap the lantern of the n-th of the dead
			await _touch_tap(_px(_main.citadel.lantern_at(int(w[1])) + Vector3(0, 0.8, 0)))
			await create_timer(0.5).timeout
		"ward":                      # ward <0 to 2>: tap that ring on the map
			var ring: Vector3 = load("res://ui/parts/WardMap.gd").ring(int(w[1]))
			await _touch_tap((_main.hud._map.global_position + Vector2(ring.x, ring.y)) * root.content_scale_factor)
			await create_timer(1.2).timeout
		"fingers":                   # two fingers at x1 y1 x2 y2, both moved by dx dy, spread by a factor
			var a: Vector2 = _p(w, 1)
			var b: Vector2 = _p(w, 3)
			var mid: Vector2 = (a + b) / 2.0
			var shift: Vector2 = _p(w, 5)
			_touch(a, true, 0)
			_touch(b, true, 1)
			for i: int in 11:
				var k: float = i / 10.0
				for f: int in 2:
					var d: InputEventScreenDrag = InputEventScreenDrag.new()
					d.index = f
					d.position = mid + shift * k + ([a, b][f] - mid) * lerpf(1.0, float(w[7]), k)
					Input.parse_input_event(d)
				await process_frame
			_touch(a, false, 0)
			_touch(b, false, 1)
			await _frames(2)
		"pan":
			_main.gestures.panned.emit(Vector2(float(w[1]), float(w[2])))
		"landmark":                     # the camera stands at the tall thing of this floor, for a second
			var on: Dictionary = load("res://core/tower/Places.gd").landmark(gs.session.raid.bp)
			print("LANDMARK ", on)
			for i: int in 60:
				_main.camera.goal_focus = Vector3(on["at"].x, 0, on["at"].y + float(w[1]))
				_main.camera.snap()
				await process_frame
		"wall":                         # wall <n>: the n-th of the squad stands badly hurt with a wall at the left hand, and the camera over them
			var sim: Variant = gs.session.raid
			var wall: int = load("res://core/tower/Country.gd").WALL
			var u: Variant = sim.units[int(w[1])]
			var best: Vector2 = Vector2.INF
			for x: int in int(sim.bp.land.size().x):
				for y: int in int(sim.bp.land.size().y):
					var c: Vector2 = Vector2(x + 0.5, y + 0.5)
					if sim.bp.land.at(c) == wall and sim.bp.land.walkable(Vector2i(x, y + 1)) and sim.bp.land.walkable(Vector2i(x, y + 2)) and c.distance_to(u.pos) < best.distance_to(u.pos):
						best = c
			u.hp = u.max_hp * 0.2
			for i: int in 70:
				u.pos = best + Vector2(0.0, 0.86)
				u.state = "idle"
				u.target = -1
				u.facing = Vector2(1, 0.25).normalized()
				_main.camera.goal_focus = Vector3(u.pos.x, 0.8, u.pos.y)
				_main.camera.snap()
				await process_frame
			print("STATE ", u.state, " ", u.windup, " ", u.active(), " ", u.ratio())
			print("WALL ", best, " STANDS ", u.pos)
		"shoulder":                     # shoulder <a> <b>: nobody is left to fight, and a stands beside b, who is badly hurt
			var raid: Variant = gs.session.raid
			var one: Variant = raid.units[int(w[1])]
			var two: Variant = raid.units[int(w[2])]
			two.hp = two.max_hp * 0.2
			var here: Vector2 = two.pos
			for i: int in 150:
				for foe: Variant in raid.in_it(1):
					foe.gone = true
					foe.leavings += 1
				two.pos = here
				one.pos = here + Vector2(-1.2, 0.0)
				for who: Variant in [one, two]:
					who.state = "idle"
					who.target = -1
					who.facing = Vector2(0.5, 1.0).normalized()
				_main.camera.goal_focus = Vector3(two.pos.x - 0.4, 0.8, two.pos.y)
				_main.camera.snap()
				await process_frame
			print("OVER ", raid.in_it(1).size(), " ", raid.outcome)
		"scene":                        # scene <key>: that moment happens now, and the camera goes there
			var s: Variant = gs.session
			var scenes: Variant = load("res://core/ai/Scenes.gd")
			var who: Array = []
			for h: Variant in s.heroes.slice(0, (scenes.row(w[1])["who"] as Array).size()):
				h.activity = "Lounge"
				who.append(h.hero_id)
			scenes._play(s, w[1], who, load("res://core/rng/DeterministicStream.gd").new(7))
			_main.crowd._look_around(s)
			_main.crowd.settle()
			await _frames(3)
			await _at_place(scenes.row(w[1])["at"], 60)
		"place":                        # place <gate|well|graves|lamp>: the camera looks at it
			await _at_place(w[1], 60)
		"met":                          # met <kind>: what the squad comes upon, a few steps before them
			var met: Variant = load("res://core/combat/Surprise.gd")
			var r: Variant = gs.session.raid
			r.tour.erase("surprise")
			met.put(r, w[1], load("res://core/rng/DeterministicStream.gd").new(3))
			var q: Dictionary = met.of(r)
			print("MET ", q)
			for foe: Variant in r.in_it(1):
				foe.gone = true
			for u: Variant in r.in_it(0):
				u.pos = r.bp.land.beside((q["at"] as Vector2) + Vector2(-3, 1), q["at"])
			r.quiet = 5.0
			for i: int in 90:
				_main.camera.goal_focus = Vector3(q["at"].x, 0.5, q["at"].y)
				_main.camera.snap()
				await process_frame
		"walker":                       # walker <seconds>: whoever has the lamp tonight, until they are there
			var upto: int = Time.get_ticks_msec() + 40000
			while _main.crowd._lamp_with == "" and Time.get_ticks_msec() < upto:
				await process_frame
			print("WALKER ", _main.crowd._lamp_with)
			var to: int = Time.get_ticks_msec() + roundi(float(w[1]) * 1000.0)
			while _main.crowd._lamp_with != "" and Time.get_ticks_msec() < to:
				_main.camera.goal_focus = _main.crowd.position_of(_main.crowd._lamp_with)
				_main.camera.snap()
				await process_frame
		"zoom":
			_main.camera.zoom_by(float(w[1]))
		"do":
			_eval(t.substr(3), gs)
		"until":
			var limit: int = Time.get_ticks_msec() + 240000
			while not _eval(t.substr(6), gs) and Time.get_ticks_msec() < limit:
				await process_frame
			if Time.get_ticks_msec() >= limit:
				printerr("TIMEOUT waiting for ", t)
		"boss":                         # boss wed hunts: the boss of the floor that is opened next is this one
			load("res://core/tower/BossWays.gd").set("asked", w[1])
			load("res://core/tower/BossWays.gd").set("asks", w[2] if w.size() > 2 else "")
		"twist":                        # the next floor has this one
			load("res://core/tower/Twists.gd").set("asked", "" if w[1] == "none" else w[1])
			load("res://core/tower/Twists.gd").set("resting", w[1] == "none")
			if w.size() > 2:         # twist bell 6: and up they go
				if w[1] == "none":       # everybody goes
					load("res://tests/cases/TestCase.gd").new().call("calm", gs.session)
					gs.session.bonds.ties.clear()
				print("  ", gs.start_expedition(int(w[2]), load("res://tests/cases/TestCase.gd").call("ids", gs.session), gs.session.heroes[0].hero_id))
				_main.call("_leave_base")
				_main.call("_through_the_door")
		"lost":                         # an expedition gone through out of sight, until somebody falls with a friend by: lost 7
			for i: int in 6:
				var squad: Array = load("res://tests/cases/TestCase.gd").call("ids", gs.session)
				print("  ", gs.session.start_expedition(int(w[1]), squad, squad[0]))
				while gs.session.raid != null and gs.session.raid.outcome == "" and gs.session.raid.ticks < 9000:
					gs.session.raid.tick()
				gs.session.finish_expedition()
				if not load("res://core/combat/Rewatch.gd").call("last_fall", gs.session).is_empty() or gs.session.heroes.is_empty():
					break
		"keepcard":                     # the picture to keep: keepcard won|dead <file>, of the last report
			var cards: GDScript = load("res://ui/KeepCard.gd")
			var rep: Dictionary = gs.session.report
			var made: Control = cards.of_the_won(gs.session, rep) if w[1] == "won" else cards.of_the_dead(gs.session, rep["dead"][0])
			print("  ", await cards.take(_main, made, w[2], [_out]))
		"closepage":
			_page.queue_free()
			_page = null
		"page":                         # a page by its script: page res://ui/overlays/FloorMap.gd 4
			if _page != null:
				_page.queue_free()
			_page = CanvasLayer.new()        # over the HUD, as a page is when the game opens it
			_page.layer = 90
			root.add_child(_page)
			_page.add_child(load(w[1]).make(int(w[2])))
			await _frames(3)
		"push":                         # the same through Main, as in the game: push res://ui/overlays/LostPage.gd
			_main._push(load(w[1]).new())
			await _frames(3)
		"beside":                       # puts the squad so many metres before what is wrong with this floor: beside at 6
			load("res://tests/TwistTrialRun.gd").call("beside", gs.session.raid, w[1], float(w[2]))
		"fight":                        # the bot plays the raid that is on screen, in real time
			var bot: Object = load("res://tests/Bot.gd").new(gs.session, true)
			while gs.session.raid != null and gs.session.raid.outcome == "":
				bot._command(gs.session.raid)
				await create_timer(0.3).timeout
			await create_timer(2.6).timeout
		"manage":                       # the bot sees to posts and summons
			load("res://tests/Bot.gd").new(gs.session, true).manage()
			gs.commit()
		"lose":                         # lose <n>: that person dies, seen by up to three others
			var s = gs.session
			var h = s.heroes[int(t.get_slice(" ", 1))]
			var saw: Array = s.heroes.filter(func(o) -> bool: return o != h).slice(0, 3).map(func(o) -> String: return o.hero_id)
			s.memorial.record_death(h, "Ashfall", 1, "a goblin", s.clock.day(), {"last_words": "Is everyone out?", "how": "A goblin, 40 seconds in."})
			load("res://core/ai/Witness.gd").death(s, h.hero_id, h.given_name(), "Goblin Raider", 1, "Is everyone out?", saw)
			s.heroes.erase(h)
			gs.commit()
		"dump":
			for b: Button in _buttons(root):
				print("   [%s] %s%s" % [b.text, b.get_global_rect(), " (off)" if b.disabled else ""])
		_:
			printerr("Unknown step: ", t)


func _eval(code: String, gs: Node) -> Variant:
	var e: Expression = Expression.new()
	if e.parse(code, ["s", "g", "m"]) != OK:
		printerr("Bad expression: ", code, " ", e.get_error_text())
		return null
	var r: Variant = e.execute([gs.session, gs, _main], self)
	if e.has_execute_failed():
		printerr("Failed: ", code, " ", e.get_error_text())
	return r


## For plans: rules("core/citadel/Village.gd").dawn(s)
func rules(path: String) -> Variant:
	return load("res://" + path)


## Plan coordinates are window pixels; events are sent the same way a touchscreen would send them.
func _p(w: PackedStringArray, i: int) -> Vector2:
	return Vector2(float(w[i]), float(w[i + 1]))


func _px(world: Vector3) -> Vector2:
	return _main.camera.unproject_position(world) * root.content_scale_factor


func _field(w: PackedStringArray, i: int) -> Vector2:
	return _px(Vector3(float(w[i]), 0.0, float(w[i + 1])))


func _pinch(from: float, to: float) -> void:
	var mid: Vector2 = Vector2(root.size) / 2.0
	for f: int in 2:
		_touch(mid + Vector2(from if f == 0 else -from, 0), true, f)
	for i: int in 12:
		var r: float = lerpf(from, to, (i + 1) / 12.0)
		for f: int in 2:
			var d: InputEventScreenDrag = InputEventScreenDrag.new()
			d.index = f
			d.position = mid + Vector2(r if f == 0 else -r, 0)
			Input.parse_input_event(d)
		await process_frame
	for f: int in 2:
		_touch(mid, false, f)
	await _frames(2)


func _hero_px(n: int, gs: Node) -> Vector2:
	return _px(_main.crowd.position_of(gs.session.heroes[n].hero_id) + Vector3(0, 1.1, 0))


func _touch(at: Vector2, down: bool, index: int = 0) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	Input.parse_input_event(e)


func _touch_tap(at: Vector2) -> void:
	_touch(at, true)
	await create_timer(0.05).timeout
	_touch(at, false)
	await _frames(2)


func _touch_drag(from: Vector2, to: Vector2, seconds: float, hold: float = 0.0) -> void:
	_touch(from, true)
	if hold > 0.0:
		await create_timer(hold).timeout
	var spent: float = 0.0
	var last: Vector2 = from
	while true:
		var k: float = clampf(spent / seconds, 0.0, 1.0)
		var d: InputEventScreenDrag = InputEventScreenDrag.new()
		d.position = from.lerp(to, k)
		d.relative = d.position - last
		last = d.position
		Input.parse_input_event(d)
		await process_frame
		spent += root.get_process_delta_time()
		if k >= 1.0:
			break
	if hold < 0.0:
		return                      # leave the finger down, for a picture mid-gesture
	_touch(to, false)
	await _frames(2)


func _buttons(n: Node) -> Array[Button]:
	var out: Array[Button] = []
	for c: Node in n.get_children():
		if c is Button and (c as Button).is_visible_in_tree():
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _press(text: String) -> void:
	for b: Button in _buttons(root):
		var words: String = b.text
		for l: Node in b.find_children("*", "Label", true, false):
			words += " " + (l as Label).text
		if words.to_lower().contains(text.to_lower()) and not b.disabled:
			var over: Node = b.get_parent()
			while over != null:                     # a finger would scroll there first
				if over is ScrollContainer:
					(over as ScrollContainer).ensure_control_visible(b)
					await _frames(3)
				over = over.get_parent()
			await _touch_tap(b.get_global_rect().get_center() * root.content_scale_factor)
			return
	printerr("No button: ", text)


func _at_place(what: String, frames: int) -> void:
	var view: Variant = load("res://render/citadel/HouseholdView.gd")
	var at: Vector3 = view.PLACES.get(what, Vector3.INF)
	if what == "fire":
		at = load("res://render/citadel/HomeLife.gd")._seats()[0][0]
	for f: Dictionary in view.FOLK:
		if str(f["piece"]).ends_with("_" + what):
			at = f["at"]
	print("PLACE ", what, " ", at)
	for i: int in frames:
		_main.camera.goal_focus = at
		_main.camera.snap()
		await process_frame
