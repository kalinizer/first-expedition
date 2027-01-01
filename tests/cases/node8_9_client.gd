extends TestCase

const STATES: Array[String] = ["idle", "walk", "attack", "block", "hit", "death", "weapon_swing"]
const SIZES: Array[Vector2i] = [Vector2i(800, 360), Vector2i(1280, 720)]


func title() -> String:
	return "Nodes 8 and 9: sprites, shader and screens (no GPU here, so nothing about looks or speed)"


func run() -> void:
	# A sound still playing when the process quits is reported as a leak, and there is nothing to hear here
	Sound.muted = true
	UiKit.motion = false            # layouts are measured at rest
	_sheets()
	_shader()
	_settings()
	_sources()
	for at: Vector2i in SIZES:
		await _screens(at)
	await _buttons_do_things()
	await _whole_client()
	Sound.muted = false
	finished = true


func _painted(img: Image, r: Rect2i) -> bool:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if img.get_pixel(x, y).r8 > 0:
				return true
	return false


func _sheets() -> void:
	for name: String in ["sprites", "boss"]:
		var meta: Dictionary = ModularSpriteAssembler.sheet_meta(name)
		var img: Image = (load("res://assets/%s.png" % name) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		check(STATES.all(func(s: String) -> bool: return meta["states"].has(s)), "%s: all seven animation states exist" % name)
		var per_view: int = int(meta["frames_per_view"])
		var page: Rect2i = Rect2i(Vector2i.ZERO, img.get_size())
		var full: bool = img.get_size() == Vector2i(int(meta["atlas"][0]), int(meta["atlas"][1])) and (meta["rects"] as Array).size() == (meta["variants"] as Dictionary).size() * per_view * 12
		var indexed: bool = true
		for v: String in meta["variants"]:
			for f: int in per_view * 2:
				var where: Dictionary = ModularSpriteAssembler.frame_rect(meta, v, f)
				var r: Rect2i = where["region"]
				var cell: Rect2i = Rect2i(0, 0, int(meta["cell"]), int(meta["cell"]))
				full = full and page.encloses(r) and cell.encloses(Rect2i(where["at"], r.size))
				# A one byte sheet has no alpha. Hair that hangs behind the shoulders has nothing to draw from the back.
				full = full and (img.get_region(r).get_used_rect().size == r.size if not meta.has("ppm") else r.size.x > 4 or v.begins_with("hair_") or v.begins_with("mark_"))
				# A scar is two pixels wide, so marks are checked by what is painted. From behind, or face down, there is nothing to see.
				if v.begins_with("mark_") and f < per_view and not (f >= int(meta["states"]["death"][0]) and f < int(meta["states"]["death"][0]) + int(meta["states"]["death"][1])):
					full = full and _painted(img, r)
		for p: int in 4000:
			var c: Color = img.get_pixel((p * 7919) % img.get_width(), (p * 104729) % img.get_height())
			indexed = indexed and (c.r8 <= 48 if meta.has("ppm") else c.a8 == 0 or (c.a8 == 255 and c.r8 % 16 == 8))
		check(full, "%s: every part has a drawn picture for every frame, seen from the front and from behind" % name)
		check(indexed, "%s: pixels hold clean palette numbers, so no import setting has blurred or compressed them" % name)


func _shader() -> void:
	var code: String = FileAccess.get_file_as_string("res://render/shaders/billboard_palette.gdshader")
	check(code.contains("uniform float backward_tilt_rad = 0.0;"), "sprites stand upright by default (tilt 0)")
	var atlas: String = ""
	var lut: String = ""
	for line: String in code.split("\n"):
		if line.contains("uniform sampler2D sprite_atlas"):
			atlas = line
		if line.contains("uniform sampler2D palette_lut"):
			lut = line
	check(atlas.contains("filter_nearest") and not atlas.contains("source_color"), "the atlas is read as numbers with Nearest filtering, not as colour")
	check(lut.contains("source_color") and lut.contains("filter_nearest"), "and only the palette is colour")
	same(Palettes.texture().get_width(), 16, "a palette is 16 colours wide")


func _settings() -> void:
	same(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "the project filters 2D textures with Nearest")
	same(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "mobile", "and uses the Mobile renderer")
	var order: Array[String] = []
	for p: Dictionary in ProjectSettings.get_property_list():
		if str(p["name"]).begins_with("autoload/"):
			order.append(str(p["name"]).trim_prefix("autoload/"))
	same(order, ["SeedManager", "EventBus", "GameState"] as Array[String], "autoloads start in the order the document gives")
	check(MasterCamera.PITCH >= 35.0 and MasterCamera.PITCH <= 42.0, "the camera looks down at 35 to 42 degrees")          # 45 to 55 in the document; lowered by the owner on 2 January 2027
	for t: String in ["sprites", "boss", "tiles", "icons"]:
		var cfg: ConfigFile = ConfigFile.new()
		cfg.load("res://assets/%s.png.import" % t)
		check(not cfg.get_value("params", "mipmaps/generate", true) and int(cfg.get_value("params", "compress/mode", 0)) == 0, "%s.png is imported without mipmaps or lossy compression" % t)


## Screens may read the session but must change it only through GameState, which is what saves.
func _sources() -> void:
	var verbs: String = "summon|emergency_levy|dismiss|assign_hero_to_station|upgrade_facility|forge_weapon|equip|repair|treat|commit_synthesis|start_promotion|conclude_promotion|speak_in_chamber|face_room|duel|start_expedition|finish_expedition|resolve_decision|enshrine_from_armory|wait_until_dawn|advance_hour|rally_flare|issue_tactical_arrow|emergency_evacuate"
	var around: RegEx = RegEx.create_from_string("(session|\\bs|sim|raid)\\.(%s)\\(" % verbs)
	var writes: RegEx = RegEx.create_from_string("(session|\\bs)\\.(root|difficulty|heroes|cursors|floors_cleared|renown|mourning|raid|raid_squad|report|decision|trial|notes|collapsed|(citadel|clock|memorial|bonds)\\.\\w+) *(\\+=|-=|= )")
	var guilty: Array[String] = []
	for path: String in _scripts("res://ui") + _scripts("res://render") + ["res://Main.gd"]:
		var n: int = 0
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			n += 1
			if around.search(line) != null or (writes.search(line) != null and not line.contains("==")):
				guilty.append("%s:%d %s" % [path, n, line.strip_edges()])
	check(guilty.is_empty(), "no screen changes the game except through GameState", "\n       ".join(guilty))


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() == "gd":
			out.append(dir.path_join(f))
	return out


# ------------------------------------------------------------------ screens at real sizes

func _game() -> Node:
	return suite.root.get_node("GameState")


## A busy account: eight people, a relic, injuries, a rack, a feud. Everything a screen might have to fit.
func _busy() -> GameSession:
	var s: GameSession = account(81, 8)
	# The widest name this world generator can realistically produce
	for i: int in range(1, 1500):
		var other: String = MoebiusSummoner.summon(81, "Standard", "normal", i, s.atlas).hero_name
		if other.length() > s.heroes[0].hero_name.length():
			s.heroes[0].hero_name = other
	s.citadel.gold = 9000
	s.citadel.gems = 500
	s.citadel.scrap = 9
	s.citadel.stones = 5
	s.heroes[0].add_injury("maimed_arm")
	s.heroes[0].add_injury("fractured_rib")
	s.heroes[1].trait_known = true
	s.assign_hero_to_station(s.heroes[2].hero_id, "smithy")
	s.forge_weapon("sword", 1.0)
	s.forge_weapon(s.heroes[3].weapon["kind"], 1.0)
	s.memorial.record_death(s.heroes[7], "Somewhere", 2, "Killed by Goblin, Floor 1", 1)
	var w: Dictionary = s.memorial.recover(s.heroes[7], "Somewhere")
	s.memorial.recovered.clear()
	s.citadel.armory.append(w)
	s.memorial.enshrine(w.duplicate())
	s.say("A line in the log.", "bad")
	return s


func _screens(at: Vector2i) -> void:
	var g: Node = _game()
	g.autosave = false
	var where: String = "%dx%d" % [at.x, at.y]
	var done: GameSession = raid(82)
	done.raid.timeline.append({"at": 1.0, "kind": "refusal", "hero": done.heroes[0].hero_id, "name": "X", "tag": Psyche.PANICKED})
	while done.raid.outcome == "":
		done.raid.tick()
	done.finish_expedition()
	var fight: GameSession = raid(83, 3)
	var trial: GameSession = _busy()
	var h: HeroData = trial.heroes[1]
	h.level = h.level_cap()
	h.skill_proficiencies[h.main_skill()] = 300
	trial.start_promotion(h.hero_id)
	var list: Array[Array] = [
		["title", null, func() -> Control: return TitleScreen.new()],
		["base HUD", _busy(), func() -> Control: return (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()],
		["dossier", _busy(), func() -> Control: return (load("res://ui/dossier/HeroDossierPanel.tscn") as PackedScene).instantiate()],
		["summon", _busy(), func() -> Control: return SummonOverlay.new()],
		["build", _busy(), func() -> Control: return BuildOverlay.new()],
		["forge", _busy(), func() -> Control: return ForgeOverlay.new()],
		["synthesis", _busy(), func() -> Control: return _synthesis_picked()],
		["promotion list", _busy(), func() -> Control: return PromotionOverlay.new()],
		["promotion blackout", trial, func() -> Control: return PromotionOverlay.new()],
		["archive", _busy(), func() -> Control: return ArchiveOverlay.new()],
		["expedition", _busy(), func() -> Control: return ExpeditionOverlay.new()],
		["debrief", done, func() -> Control: return DebriefOverlay.make(done.report)],
		["decision", done, func() -> Control: return DecisionOverlay.new()],
		["combat HUD", fight, func() -> Control: return CombatHUD.new()],
	]
	for row: Array in list:
		g.session = row[1]
		g.paused = true
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var host: Control = Control.new()
		port.add_child(host)
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var screen: Control = (row[2] as Callable).call()
		host.add_child(screen)
		if screen is HeroDossierPanel:
			(screen as HeroDossierPanel).show_hero(g.session.heroes[0].hero_id)
			(screen as HeroDossierPanel)._slide = 0.0
		if screen is CombatHUD:
			(screen as CombatHUD).open(g.session.raid, ArenaView.new())
		for i: int in 6:
			await suite.process_frame
		_measure("%s at %s" % [row[0], where], host, at)
		if screen is CombatHUD:
			(screen as CombatHUD).view.free()
		port.queue_free()
		await suite.process_frame
	g.session = null
	g.paused = false
	g.autosave = true


func _synthesis_picked() -> Control:
	var o: SynthesisOverlay = SynthesisOverlay.new()
	o.host_id = _game().session.heroes[0].hero_id
	o.fodder_id = _game().session.heroes[1].hero_id
	return o


static func buttons(n: Node) -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	for c: Node in n.get_children():
		if c is BaseButton and (c as BaseButton).is_visible_in_tree():
			out.append(c)
		out.append_array(buttons(c))
	return out


func _measure(what: String, host: Control, at: Vector2i) -> void:
	var small: Array[String] = []
	var off: Array[String] = []
	var all: Array[BaseButton] = buttons(host)
	for b: BaseButton in all:
		var r: Rect2 = b.get_global_rect()
		var text: String = (b as Button).text if b is Button else str(b.name)
		if r.size.x < 47.99 or r.size.y < 47.99:
			small.append("%s %s" % [text, r.size])
		# Scrolling down to a button is fine. Needing to scroll sideways, or being off the screen, is not.
		var scrolls: bool = false
		var p: Node = b.get_parent()
		while p != host:
			scrolls = scrolls or p is ScrollContainer
			p = p.get_parent()
		if r.position.x < -0.5 or r.end.x > at.x + 0.5 or (not scrolls and (r.position.y < -0.5 or r.end.y > at.y + 0.5)):
			off.append("%s %s" % [text, r])
	check(small.is_empty(), "%s: %d buttons, all at least 48 x 48 dp" % [what, all.size()], ", ".join(small.slice(0, 5)))
	check(off.is_empty(), "%s: none of them runs off the screen" % what, ", ".join(off.slice(0, 5)))


# ------------------------------------------------------------------ pressing them

func _press(root: Node, text: String) -> bool:
	for b: BaseButton in buttons(root):
		var words: String = (b as Button).text if b is Button else ""
		for l: Node in b.find_children("*", "Label", true, false):
			words += " " + (l as Label).text
		if words.contains(text) and not b.disabled:
			b.pressed.emit()
			return true
	return false


func _buttons_do_things() -> void:
	var g: Node = _game()
	var old: String = g.slot
	g.slot = "user://suite_ui_%d.sav" % OS.get_process_id()
	g.paused = true
	g.new_account(90, "Standard")
	var s: GameSession = g.session
	var host: Control = Control.new()
	suite.root.add_child(host)
	host.size = Vector2(1000, 450)

	var plaza: SummonOverlay = SummonOverlay.new()
	host.add_child(plaza)
	for i: int in 5:
		_press(plaza, "Summon")
	same(s.heroes.size(), 5, "pressing Summon five times brings five people")
	same((IronmanSerializer.read(g.slot)["data"]["heroes"] as Array).size(), 5, "and they are saved")
	plaza.queue_free()

	var hud: MasterCommandHUD = (load("res://ui/hud/MasterCommandHUD.tscn") as PackedScene).instantiate()
	host.add_child(hud)
	var asked: Array[String] = []
	hud.open_requested.connect(func(w: String) -> void: asked.append(w))
	for t: String in ["Tower Expedition", "The living", "Wait until dawn"]:
		_press(hud, t)
	same(asked, ["expedition", "people", "dawn"] as Array[String], "every button of the base screen opens its screen")
	var places: Array[String] = []
	hud.place_requested.connect(func(id: String) -> void: places.append(id))
	var cleared: int = s.floors_cleared
	s.floors_cleared = 3
	hud.refresh()
	for id: String in hud.pins._pins:                       # they stand nowhere without a camera; x_screens looks at where they stand
		(hud.pins._pins[id]["button"] as Button).pressed.emit()
	s.floors_cleared = cleared
	check(["plaza", "barracks", "yard", "memorial", "mess", "smithy", "synthesis", "promotion", "dig"].all(func(id: String) -> bool: return places.has(id)), "and every place that has been shown has a pin that leads to it", str(places))
	hud.queue_free()

	calm(s)
	var trip: ExpeditionOverlay = ExpeditionOverlay.new()
	host.add_child(trip)
	check(_press(trip, "Open the door") and s.raid != null and s.raid_squad.size() == 5, "Open the door sends five people up")
	await suite.process_frame
	while s.raid.outcome == "":
		s.raid.tick()
	g.finish_expedition()
	var brief: DebriefOverlay = DebriefOverlay.make(s.report)
	host.add_child(brief)
	check(_press(brief, "Go home") and s.report.is_empty(), "Go home closes the debrief for good")
	if not s.decision.is_empty():
		var ask: DecisionOverlay = DecisionOverlay.new()
		host.add_child(ask)
		for c: Dictionary in s.decision_choices():
			if not s.decision.is_empty():
				_press(ask, (c["label"] as String).format(s.decision["values"]))
		check(s.decision.is_empty(), "pressing a choice makes the decision")
	await suite.process_frame

	if s.heroes.size() >= 2:
		var pad: SynthesisOverlay = SynthesisOverlay.new()
		pad.host_id = s.heroes[0].hero_id
		pad.fodder_id = s.heroes[1].hero_id
		host.add_child(pad)
		var n: int = s.heroes.size()
		var hold: HoldButton = pad.find_children("*", "HoldButton", true, false)[0]
		_press(pad, "Hold to use up")
		await suite.process_frame
		hold.button_down.emit()
		hold._process(hold.seconds * 0.8)
		hold.button_up.emit()
		hold._process(1.0)
		same([s.heroes.size(), hold.share], [n, 0.0], "a press on the Synthesis Pad does nothing, and neither does letting go too early")
		hold.button_down.emit()
		hold._process(hold.seconds * 1.1)
		same(s.heroes.size(), n - 1, "holding it to the end does it, once")
	host.queue_free()
	await suite.process_frame
	g.session = null
	g.paused = false
	IronmanSerializer.erase(g.slot)
	g.slot = old


## The real main scene, from the title to a fight and back, with no display.
func _whole_client() -> void:
	var g: Node = _game()
	var old: String = g.slot
	g.slot = "user://suite_main_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	for i: int in 3:
		await suite.process_frame
	check(_press(main, "Begin") and g.session != null, "the title screen registers an account")
	for i: int in 3:
		await suite.process_frame
	for i: int in 5:
		g.summon("normal")
	calm(g.session)
	await suite.process_frame
	check(_press(main, "Tower Expedition"), "the base opens")
	await suite.process_frame
	check(_press(main, "Open the door") and g.session.raid != null, "the squad leaves")
	for i: int in 5:
		await suite.process_frame
	while g.session.raid.outcome == "":
		g.advance_raid(CombatSimulator.DT)
	var limit: int = Time.get_ticks_msec() + 8000
	while g.session.raid != null and Time.get_ticks_msec() < limit:
		await suite.process_frame
	for i: int in 3:
		await suite.process_frame
	check(g.session.raid == null and _press(main, "Go home"), "and comes home to a debrief")
	for i: int in 3:
		await suite.process_frame
	main.queue_free()
	await suite.process_frame
	g.session = null
	IronmanSerializer.erase(g.slot)
	g.slot = old
