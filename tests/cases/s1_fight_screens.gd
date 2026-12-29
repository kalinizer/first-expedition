extends TestCase
## The fight's own screens: the war table, the shop tray, the boss bar, the cards, and which sound plays when.


func title() -> String:
	return "Stage 1: tactics table, combat shop, boss parts, name plates and sound triggers"


func run() -> void:
	Sound.muted = true
	UiKit.motion = false            # layouts are measured at rest
	_sounds_exist()
	_volumes_outlive_the_account()
	await _table()
	await _expedition_and_mock()
	await _fight_screens()
	_plates()
	_mix()
	Sound.muted = false
	finished = true


func _g() -> Node:
	return suite.root.get_node("GameState")


func _ready_account(root: int, n: int = 5) -> GameSession:
	var s: GameSession = account(root, n)
	for id: String in ["tactics"]:
		s.citadel.levels[id] = 1
	s.citadel.gems = 500
	for h: HeroData in s.heroes:
		h.loyalty = 80.0
	return s


# ------------------------------------------------------------------ sound

## Every name handed to Sound.play or Sound.loop anywhere has a file, so a typo cannot pass as silence.
func _sounds_exist() -> void:
	var call_of: RegEx = RegEx.create_from_string("Sound\\.play\\(\"([a-z0-9_%]+)\"")
	var missing: Array[String] = []
	var used: int = 0
	for dir: String in ["res://ui", "res://render", "res://ui/overlays", "res://ui/combat", "res://ui/tactics", "res://render/arena", "res://render/citadel", "res://ui/hud", "res://ui/dossier"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.get_extension() != "gd":
				continue
			for m: RegExMatch in call_of.search_all(FileAccess.get_file_as_string(dir.path_join(f))):
				used += 1
				var n: String = m.get_string(1)
				if n.contains("%"):
					for i: int in range(1, 4 if n.begins_with("muffled") else 5):
						if not ResourceLoader.exists("res://assets/audio/%s.wav" % (n % i)):
							missing.append(n % i)
				elif not ResourceLoader.exists("res://assets/audio/%s.wav" % n):
					missing.append(n)
	for n: String in Soundscape.FIGHT_SOUNDS.values() + ["victory", "defeat", "portal"]:
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % n):
			missing.append(n)
	check(missing.is_empty() and used > 15, "all %d places that play a sound name one that exists" % used, ", ".join(missing))
	var bytes: int = 0
	for l: String in Sound.LOOPS:
		var o: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % l)
		check(o != null and o.get_length() > 2.0, "loop %s loads, %.1f s" % [l, o.get_length() if o != null else 0.0])
		bytes += FileAccess.get_file_as_bytes("res://assets/audio/%s.ogg" % l).size()
	check(bytes < 4000000, "all music and ambience together stay under 4 MB (%.1f)" % (bytes / 1000000.0))


func _volumes_outlive_the_account() -> void:
	var old: String = Sound.settings_path
	var was: Dictionary = Sound.levels.duplicate()
	Sound.settings_path = "user://suite_settings_%d.cfg" % OS.get_process_id()
	Sound.set_level("music", 0.35)
	Sound.set_mute(true)
	Sound.levels["music"] = 1.0
	Sound.mute = false
	Sound.load_settings()
	check(is_equal_approx(Sound.levels["music"], 0.35) and Sound.mute, "volume and mute come back from their own file, not from the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sound.settings_path))
	Sound.settings_path = old
	Sound.levels = was
	Sound.mute = false
	Sound._apply()


func _mix() -> void:
	var s: GameSession = _ready_account(431)
	s.clock.hours = 12
	for h: HeroData in s.heroes:
		h.activity = "Rest"
	var smithy: Vector3 = ThreeTerraceCitadel.PADS["smithy"]["at"]
	var far: Dictionary = Soundscape.base_mix(s, smithy + Vector3(0, 35, 30), false)
	check(not far.has("anvil_far"), "no anvil while nobody is forging")
	s.heroes[0].activity = "Craft"
	far = Soundscape.base_mix(s, smithy + Vector3(0, 35, 30), false)
	var near: Dictionary = Soundscape.base_mix(s, smithy + Vector3(0, 11, 9), false)
	check(far.has("anvil_far") and float(near["anvil_far"]) > float(far["anvil_far"]) + 8.0, "the anvil rings when someone forges, and grows as the camera comes near")
	check(far.has("chimes"), "the Memorial's chimes hang over the courtyard")
	var fight: GameSession = raid(432, 3)
	check(Soundscape.tower_mix(fight.raid, false).has("boss") and not Soundscape.tower_mix(fight.raid, false).has("heartbeat_slow"), "a boss has his own music")
	fight.raid.ctl.start_slowmo()
	var slow: Dictionary = Soundscape.tower_mix(fight.raid, false)
	check(slow.has("heartbeat_slow") and float(slow["boss"]) < -15.0, "in slow-mo the music sinks and the heart is left")


# ------------------------------------------------------------------ the war table

func _drag(m: TacticsMap, pts: Array[Vector2]) -> void:
	m.begin(pts[0])
	for i: int in range(1, pts.size()):
		for k: int in range(1, 9):
			m.follow(pts[i - 1].lerp(pts[i], k / 8.0))
	m.finish(pts[-1])


func _table() -> void:
	var g: Node = _g()
	g.autosave = false
	var s: GameSession = _ready_account(441)
	s.floors_cleared = 1
	g.session = s
	var ids: Array[String] = []
	for h: HeroData in s.heroes:
		ids.append(h.hero_id)
	var port: SubViewport = SubViewport.new()
	port.size = Vector2i(800, 360)
	suite.root.add_child(port)
	var o: TacticsOverlay = TacticsOverlay.make(2, ids, ids[0], {})
	port.add_child(o)
	for i: int in 4:
		await suite.process_frame
	var m: TacticsMap = o.map
	same(m.seats.size(), 5, "everyone in the squad stands on the table")
	check(o.current_plan().is_empty(), "nothing drawn is no plan at all")
	var from: Vector2 = m.to_screen(m.seats[ids[0]])
	var goal: Vector2 = Vector2(18, 4)
	_drag(m, [from, m.to_screen(Vector2(10, 9)), m.to_screen(goal)])
	var p: Dictionary = o.current_plan()
	same((p["groups"] as Array).size(), 1, "one drag from a person draws one path")
	var path: Array = p["groups"][0]["path"]
	check(path.size() <= TacticsMap.MAX_POINTS and (path[-1] as Vector2).distance_to(goal) < 0.7, "it ends where the finger lifted, in %d corners" % path.size())
	# Circle one person
	var c: Vector2 = m.to_screen(m.seats[ids[1]])
	var ring: Array[Vector2] = []
	for i: int in 13:
		ring.append(c + Vector2.from_angle(TAU * i / 12.0) * 15.0)
	m._doing = TacticsMap.Doing.LASSO           # a ring this tight starts on the token, so say what is meant
	m._trace = PackedVector2Array(ring)
	m.finish(ring[-1])
	var alone: int = m.group_of(ids[1])
	check((m.groups[alone]["heroes"] as Array).has(ids[1]) and m.groups.size() == 2, "circling someone splits them off")
	var total: int = 0
	for q: Dictionary in m.groups:
		total += (q["heroes"] as Array).size()
	same(total, 5, "and nobody is lost or in two groups")
	m.picked = alone
	m.toggle_ambush()
	check(not m.groups[alone]["ambush"], "no ambush without a place to wait")
	(m.groups[alone]["path"] as Array).assign([Vector2(12, 11)])
	var tail: Vector2 = m.to_screen(Vector2(12, 11))
	m.begin(tail)
	m.finish(tail)
	check(m.groups[alone]["ambush"], "tapping the end of a line turns it into an ambush point")
	o._aggro[ids[1]] = "ranged"
	o._formation = "wedge"
	var full: Dictionary = o.current_plan()
	var again: TacticsOverlay = TacticsOverlay.make(2, ids, ids[0], full)
	port.add_child(again)
	await suite.process_frame
	same(var_to_str(again.current_plan()["aggro"]), var_to_str(full["aggro"]), "a plan opened again keeps its targets")
	same((again.current_plan()["groups"] as Array).size(), 2, "and its paths")
	var fewer: Array[String] = ids.duplicate()
	fewer.erase(ids[1])
	var cut: Dictionary = TacticsOverlay.fit(full, fewer)
	check(not (cut["aggro"] as Dictionary).has(ids[1]) and (cut["groups"] as Array).size() == 1, "someone who stays behind drops out of the plan")
	var r: Dictionary = g.start_expedition(2, ids, ids[0], full)
	check(r["ok"], "the session accepts what the table produces", str(r["reason"]))
	port.queue_free()
	g.session = null
	g.autosave = true
	await suite.process_frame


func _expedition_and_mock() -> void:
	var g: Node = _g()
	g.autosave = false
	var s: GameSession = _ready_account(451)
	s.floors_cleared = 1
	g.session = s
	var port: SubViewport = SubViewport.new()
	port.size = Vector2i(800, 360)
	suite.root.add_child(port)
	var e: ExpeditionOverlay = ExpeditionOverlay.new()
	port.add_child(e)
	for i: int in 3:
		await suite.process_frame
	e._open_tactics()
	await suite.process_frame
	var gone: Array[bool] = [false]
	e.departed.connect(func() -> void: gone[0] = true)
	var before: String = var_to_str(s.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict()))
	(e.get_child(e.get_child_count() - 1) as TacticsOverlay)._go_mock("monsters")
	check(gone[0] and s.raid != null and s.raid.mock and s.raid.mock_side == "monsters", "a mock battle starts from the table, on the side that was chosen")
	var guard: int = 0
	while s.raid.outcome == "" and guard < 20000:
		s.raid.tick()
		guard += 1
	s.raid.outcome = s.raid.outcome if s.raid.outcome != "" else "clear"
	same(var_to_str(s.heroes.map(func(h: HeroData) -> Dictionary: return h.to_dict())), before, "and the real people are untouched by it")
	g.finish_expedition()
	var m: MockResultOverlay = MockResultOverlay.make(s.report)
	port.add_child(m)
	await suite.process_frame
	check(m.find_children("*", "Button", true, false).size() >= 2, "it has its own result screen")
	port.queue_free()
	g.session = null
	g.autosave = true
	await suite.process_frame


# ------------------------------------------------------------------ in the fight

func _fight_screens() -> void:
	var g: Node = _g()
	g.autosave = false
	var s: GameSession = raid(461, 3)
	s.citadel.gems = 500
	g.session = s
	for at: Vector2i in [Vector2i(800, 360), Vector2i(1280, 720)] as Array[Vector2i]:
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var hud: CombatHUD = CombatHUD.new()
		port.add_child(hud)
		var view: ArenaView = ArenaView.new()
		hud.open(s.raid, view)
		for i: int in 3:
			await suite.process_frame
		var spots: Array[Rect2] = hud.covered()
		var overlap: bool = false
		for i: int in spots.size():
			for j: int in range(i + 1, spots.size()):
				overlap = overlap or (spots[i].grow(-1.0).intersects(spots[j].grow(-1.0)) and spots[i].has_area() and spots[j].has_area())
		check(not overlap, "%dx%d: no two parts of the fight HUD cover each other" % [at.x, at.y], str(spots))
		hud._open_shop()
		for i: int in 3:
			await suite.process_frame
		check(s.raid.ctl.slowmo, "%dx%d: time slows while the shop is open" % [at.x, at.y])
		var tray: Rect2 = hud._tray.get_global_rect()
		check(tray.position.x >= 0 and tray.end.x <= at.x and tray.end.y <= at.y and tray.size.y < at.y * 0.5, "%dx%d: the tray fits and leaves the fight in view" % [at.x, at.y], str(tray))
		var small: int = 0
		for b: Node in hud._tray.find_children("*", "Button", true, false):
			small += int((b as Button).size.y < 47.9)
		same(small, 0, "%dx%d: and its buttons can be hit" % [at.x, at.y])
		hud.close_shop()
		check(not s.raid.ctl.slowmo, "%dx%d: closing it lets time go on" % [at.x, at.y])
		view.free()
		port.queue_free()
		await suite.process_frame
	var parts: Array[Dictionary] = BossBar.parts(s.raid)
	check(not parts.is_empty() and parts.all(func(p: Dictionary) -> bool: return float(p["share"]) > 0.99 and not p["broken"]), "the boss bar shows %d parts, whole at the start" % parts.size())
	var u: CombatUnit = s.raid.living(0)[0]
	check(not CombatHUD.alarm(s.raid), "no alarm at the start")
	u.hp = u.max_hp * 0.1
	check(CombatHUD.alarm(s.raid), "the edge pulses when somebody is under 15% health")
	u.tag = CombatSimulator.ROUTED
	same(SquadCard.word(u), "Near death", "close to death is what the card says first")
	u.hp = u.max_hp
	u.tag = ""
	u.hero.stress = 95.0
	same(SquadCard.word(u), "About to break", "a card warns before somebody breaks")
	same(SquadCard.face_now(u), "afraid", "and it shows on the face")
	u.dead = true
	same([SquadCard.word(u), SquadCard.near_death(u)], ["", false], "and it warns about nobody who is dead")
	u.dead = false
	u.hero.stress = 0.0
	same(SquadCard.pips(100.0), 5, "a sound weapon has five pips")
	same(SquadCard.pips(1.0), 1, "a nearly broken one has one")
	same(SquadCard.pips(0.0), 0, "and a broken one none")
	g.session = null
	g.autosave = true


## The placing rule behind names and tags, without a camera: fifty crowded labels, no two on top of each other.
func _plates() -> void:
	var taken: Array[Rect2] = [Rect2(0, 260, 460, 90)]
	var placed: Array[Rect2] = []
	for i: int in 50:
		var r: Rect2 = Rect2(300 + (i * 37) % 160, 120 + (i * 53) % 160, 60, 15)
		var found: Array = TacticalSwipeOverlay.settle(r, [Vector2.ZERO, Vector2(0, 60), Vector2(0, -20)], taken, Vector2(800, 360))
		if found[0]:
			placed.append(found[1])
			taken.append(found[1])
	var bad: int = 0
	for i: int in taken.size():
		for j: int in range(i + 1, taken.size()):
			bad += int(taken[i].intersects(taken[j]))
	check(bad == 0 and placed.size() > 8, "name plates never cover each other or the HUD (%d of 50 found room)" % placed.size())
