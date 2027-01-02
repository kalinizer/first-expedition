extends TestCase
## Fights one can read: where an enemy looks, how each kind winds up, and the rest of what can be seen without numbers.

var sim: CombatSimulator
var view: ArenaView
var eye: MasterCamera
var session: GameSession


func title() -> String:
	return "Fights one can read"


func run() -> void:
	session = raid(91)
	sim = session.raid
	sim.tick()
	eye = MasterCamera.new()
	suite.root.add_child(eye)
	view = ArenaView.new()
	suite.root.add_child(view)
	view.set_process(false)
	view.open(sim, eye, TacticalSwipeOverlay.new())
	view._process(0.016)
	view._process(0.016)
	_gaze()
	_outlines()
	_pieces()
	await _reading()
	_off_screen()
	_answers()
	_ties()
	_rings()
	_speeds()
	_start()
	await _quiet()
	view.overlay.free()
	view.free()
	eye.free()
	finished = true


func _frames(n: int, frame: float = 0.03) -> void:
	for i: int in n:
		view._process(frame)


func _bone_at(uid: int, names: Array) -> Vector3:
	var b: LiveFigures.Body = view.people._bodies[uid]
	var bone: int = -1
	for name: String in names:
		bone = b.bones.find_bone(name) if bone < 0 else bone
	return b.node.transform * view.people._between(b) * b.bones.get_bone_global_pose(bone).origin - b.node.position


func _gaze() -> void:
	var u: CombatUnit = sim.living(1)[0]
	var ours: Array[CombatUnit] = sim.living(0)
	var was: int = u.target
	u.set_state("idle", true)
	u.windup = -1.0
	var seen: Array[float] = []
	for t: CombatUnit in [ours[0], ours[1]]:
		ours[0].pos = u.pos + Vector2(3, 0)
		ours[1].pos = u.pos + Vector2(-3, 0.5)
		u.target = t.uid
		var opts: Dictionary = {}
		view._shown.erase(t.uid)
		view._looks_at(u, opts)
		seen.append(float(opts.get("eyes", INF)))
	check(absf(angle_difference(seen[0], seen[1])) > 2.5, "an enemy looks at whom they are going for", str(seen))
	u.target = -1
	var none: Dictionary = {}
	view._looks_at(u, none)
	check(not none.has("eyes"), "and at nobody when they go for nobody")
	u.target = was


## Every kind has a shape, and no two that share a body share one.
func _outlines() -> void:
	var table: Dictionary = Tables.table("windups")
	var kinds: Dictionary = Tables.table("floors_1_20")["monsters"]
	var missing: Array = kinds.keys().filter(func(k: String) -> bool: return not table["shapes"].has(table["kinds"].get(k, "")))
	same(missing, [], "every kind of enemy has its own wind-up")
	var seen: Dictionary = {}
	var twice: Array[String] = []
	for k: String in kinds:
		var layers: Array = kinds[k].get("layers", [])
		var body: String = str(layers[0]).trim_suffix("_slim") if not layers.is_empty() else k
		body = "goblin" if body.begins_with("body_goblin") else "hob" if body.begins_with("body_hob") else "person" if body in ["body_mail", "body_plate", "body_leather", "body_robe", "body_coat", "body_rags", "body_apron", "body_vest"] else body
		var key: String = body + " " + str(table["kinds"][k])
		if seen.has(key):
			twice.append("%s and %s" % [seen[key], k])
		seen[key] = k
	same(twice, [] as Array[String], "no two with the same body wind up the same way")
	sim._spawn("hobgoblin", sim.living(0)[0].pos + Vector2(2, 0))
	var u: CombatUnit = sim.units.back()
	u.target = sim.living(0)[0].uid
	u.set_state("idle", true)
	_frames(40)
	var rest: Vector3 = _bone_at(u.uid, ["hand_r"])
	same(view.wound_up(u), 0.0, "nothing of it while they stand")
	u.set_state("weapon_swing", true)
	u.state_time = 2.4
	u.windup = 0.3
	check(view.wound_up(u) > 0.85, "near the end of a wind-up they are all the way into it")
	_frames(20, 0.016)
	var body: LiveFigures.Body = view.people._bodies[u.uid]
	check(body.told_by > 0.9, "the body takes the shape", "%.2f" % body.told_by)
	var up: Vector3 = _bone_at(u.uid, ["hand_r"])
	check(up.distance_to(rest) > 0.3, "and it changes their outline", "the hand went %.2f m" % up.distance_to(rest))
	u.windup = 0.02
	_frames(12, 0.016)
	check(body.told_by < 0.15, "and the arm is down again when the blow lands", "%.2f" % body.told_by)
	u.windup = -1.0
	u.set_state("idle", true)
	_frames(30)
	check(body.told_by < 0.05, "and lets it go")
	u.dead = true
	u.gone = true


func _pieces() -> void:
	same([FightLettering.pieces(1.0, 5), FightLettering.pieces(0.8, 5), FightLettering.pieces(0.79, 5), FightLettering.pieces(0.01, 5), FightLettering.pieces(0.0, 5)],
		[5, 4, 4, 1, 0], "health is counted in thick pieces, and whoever lives has one")


func _reading() -> void:
	var shaman: Dictionary = MonsterFactory.row("shaman")
	sim._spawn("shaman", sim.living(0)[0].pos + Vector2(3, 0))
	var u: CombatUnit = sim.units.back()
	var lines: Array[String] = EnemyReading.words(u)
	check(lines.has("Mends its own.") and lines.has("Hides behind the others.") and lines.has("Its hits frighten.") and shaman.has("heals"),
		"what is read of them is what their row says", str(lines))
	check(lines.size() <= 5 and lines.back() == "Not hurt.", "a few lines, and how they are")
	u.hp = u.max_hp * 0.2
	check(EnemyReading.words(u).back() == "Badly hurt.", "how they are now")
	var was: GameSession = GameState.session
	GameState.session = session
	var hud: CombatHUD = CombatHUD.new()
	suite.root.add_child(hud)
	hud.open(sim, view)
	var before: bool = GameState.paused
	GameState.paused = false
	hud.read_enemy(u)
	check(GameState.paused and hud.reading != null, "time stands still while it is read")
	hud.close_reading()
	check(not GameState.paused and hud.reading == null, "and goes on when the finger lifts")
	GameState.paused = true
	hud.read_enemy(u)
	hud.close_reading()
	check(GameState.paused, "a fight that was paused stays paused")
	GameState.paused = before
	view._process(0.02)
	var at: Vector2 = view.camera.unproject_position(ArenaView.to3(u.pos, 1.0))
	var far: Vector2 = Vector2(-5000, -5000)
	check(view.foe_at(far, 40.0) == null, "nothing under a finger that is on nobody")
	sim.living(0).all(func(a: CombatUnit) -> bool:
		a.pos = u.pos + Vector2(20, 20)
		a.last_pos = a.pos
		return true)
	same(view.foe_at(at, 40.0), u, "a finger on an enemy finds them")
	hud.queue_free()
	await suite.process_frame
	GameState.session = was


func _off_screen() -> void:
	var screen: Vector2 = Vector2(640, 360)
	same(TacticalSwipeOverlay.edge_arrow(Vector2(300, 180), screen), [], "no arrow for somebody in sight")
	var left: Array = TacticalSwipeOverlay.edge_arrow(Vector2(-200, 180), screen)
	check(not left.is_empty() and (left[0] as Vector2).x < 40.0 and (left[1] as Vector2).x < -0.9, "one at the left edge for somebody off to the left", str(left))
	var below: Array = TacticalSwipeOverlay.edge_arrow(Vector2(320, 900), screen)
	check((below[0] as Vector2).y < 260.0, "and above the faces for somebody below")
	var u: CombatUnit = sim.living(0)[0]
	view._harmed.erase(u.uid)
	check(not view.under_attack(u), "nobody is under attack who has not been struck at")
	view._react({"t": "block", "uid": u.uid, "by": sim.living(1)[0].uid, "part": "body", "from": Vector2.LEFT})
	check(view.under_attack(u), "a blow at them, even a stopped one, says so")
	view._age += 3.0
	check(not view.under_attack(u), "for a moment only")


func _turned(uid: int) -> Quaternion:
	var b: LiveFigures.Body = view.people._bodies[uid]
	return b.bones.get_bone_global_pose(b.motion.neck).basis.get_rotation_quaternion()


func _answers() -> void:
	var u: CombatUnit = sim.living(0)[0]
	view._hang.clear()
	view._frozen.clear()
	u.set_state("idle", true)
	view._answers.clear()
	view._react({"t": "arrow", "from": Vector2.ZERO, "to": Vector2.ONE, "ok": true, "who": [u.uid]})
	same(view._answers[u.uid][0], 1, "whoever goes where they are sent nods")
	view._react({"t": "refuse", "uid": u.uid, "tag": "x"})
	same(view._answers[u.uid][0], -1, "whoever will not shakes their head")
	for yes: bool in [true, false]:
		view._answers.clear()
		_frames(50)
		var rest: Quaternion = _turned(u.uid)
		view.answer(u.uid, yes)
		var most: float = 0.0
		for i: int in 28:
			view._process(0.03)
			most = maxf(most, rest.angle_to(_turned(u.uid)))
		check(most > 0.25, "the head really %s" % ("nods" if yes else "shakes"), "%.2f radians" % most)
	_frames(5)
	check(not view._answers.has(u.uid), "and is still again")


func _ties() -> void:
	var u: CombatUnit = sim.living(0)[0]
	var p: CombatUnit = sim.living(0)[1]
	view.snaps.clear()
	p.hp = p.max_hp * 0.4
	u.pos = p.pos + Vector2(1, 0)
	u.panic = 0.0
	u.stagger = 0.0
	view._react({"t": "heal", "uid": p.uid, "from": u.uid})
	view._watch_ties()
	same(view.snaps.size(), 0, "nothing of the tie while it holds")
	u.pos = p.pos + Vector2(30, 0)
	view._watch_ties()
	same(view.snaps.size(), 1, "out of reach, it is seen to break")
	view._watch_ties()
	same(view.snaps.size(), 1, "once")
	p.hp = p.max_hp
	view._react({"t": "heal", "uid": p.uid, "from": u.uid})
	view._watch_ties()
	same(view.snaps.size(), 1, "and not for somebody who no longer needs it")
	_frames(50)
	same(view.snaps.size(), 0, "gone again after a moment")


func _rings() -> void:
	var seen: Array = [ArenaView.FOOT_OURS, ArenaView.FOOT_LEADER, ArenaView.FOOT_FOE, ArenaView.FOOT_LEFT]
	same(seen.size(), 4, "four rings underfoot")
	check(seen.all(func(x: float) -> bool: return seen.count(x) == 1), "each its own pattern")


func _speeds() -> void:
	var was: Array = [GameState.fight_speed, GameState.slow_when_falling, GameState.session]
	GameState.fight_speed = 1.0
	var seen: Array = []
	for i: int in 4:
		seen.append(GameState.fight_speed)
		GameState.next_fight_speed()
	same(seen, [1.0, 2.0, 0.5, 1.0], "three speeds, round and round")
	# The same fight at double speed is the same fight, in half the time
	var marks: Array = []
	for speed: float in [1.0, 2.0]:
		var s: GameSession = raid(92)
		GameState.session = s
		GameState.fight_speed = speed
		GameState.slow_when_falling = false
		GameState.standing = 0.0
		GameState._bank = 0.0
		var frames: int = 0
		var saves: bool = GameState.autosave
		GameState.autosave = false
		while s.raid.ticks < 100 and frames < 1000:
			GameState.advance_raid(CombatSimulator.DT)
			frames += 1
		GameState.autosave = saves
		marks.append([frames, Rewatch.mark(s.raid), s.raid.rng.state])
	check(absi(int(marks[0][0]) - 2 * int(marks[1][0])) <= 2, "twice as fast takes half as long", str(marks))
	same([marks[1][1], marks[1][2]], [marks[0][1], marks[0][2]], "and comes out the same")
	var u: CombatUnit = sim.living(0)[0]
	var foe: CombatUnit = sim.living(1)[0]
	var hp: float = u.hp
	u.pos = foe.pos + Vector2(1, 0)
	u.hp = u.max_hp * 0.1
	check(GameState.somebody_falling(sim), "somebody low with a blade near is about to fall")
	GameState.slow_when_falling = true
	GameState.fight_speed = 2.0
	GameState._slow_left = GameState.LINGERS
	same(GameState.fight_rate(), 0.5, "then it goes slowly by itself")
	GameState.slow_when_falling = false
	same(GameState.fight_rate(), 2.0, "unless that is turned off")
	u.hp = hp
	GameState._slow_left = 0.0
	GameState.fight_speed = was[0]
	GameState.slow_when_falling = was[1]
	GameState.session = was[2]


func _start() -> void:
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_start_%d.cfg" % OS.get_process_id()
	var s: GameSession = raid(93)
	var was: GameSession = GameState.session
	GameState.session = s
	var other: ArenaView = ArenaView.new()
	suite.root.add_child(other)
	other.set_process(false)
	other.open(s.raid, eye, view.overlay)
	other.before_the_start(true)
	same(other.plan_word, "Loose", "the plan is a word")
	check(other.looking > 0.0 and GameState.standing > ArenaView.PLAN_FOR, "the first time on a kind of floor the field is looked over, and nobody moves")
	GameState.advance_raid(0.1)
	same(s.raid.ticks, 0, "the fight has not begun")
	other.stop_looking()
	check(other.looking == 0.0 and GameState.standing <= ArenaView.PLAN_FOR, "a touch ends the look")
	other.before_the_start(true)
	same(other.looking, 0.0, "and it is not shown twice for the same kind of floor")
	GameState.standing = 0.0
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	other.free()
	GameState.session = was


func _quiet() -> void:
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_numbers_%d.cfg" % OS.get_process_id()
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await suite.process_frame
	var row: Array[Node] = settings.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).text == "Numbers and bars")
	same(row.size(), 1, "Settings offers the numbers")
	same(ArenaView.numbers, true, "on to begin with")
	(row[0].get_parent().get_child(1) as Button).pressed.emit()
	same(ArenaView.numbers, false, "off with one press")
	var before: int = view.overlay._numbers.size()
	view._react({"t": "hurt", "uid": sim.living(0)[0].uid, "by": sim.living(1)[0].uid, "amount": 5, "part": "body", "from": Vector2.LEFT, "heavy": false})
	same(view.overlay._numbers.size(), before, "then no figure goes up")
	ArenaView.numbers = true
	SettingsOverlay.load_client()
	same(ArenaView.numbers, false, "and the choice is kept")
	ArenaView.numbers = true
	settings.queue_free()
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	await suite.process_frame
