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
	u.state_time = 0.9
	u.windup = 0.1
	check(view.wound_up(u) > 0.85, "near the end of a wind-up they are all the way into it")
	_frames(20, 0.016)
	var body: LiveFigures.Body = view.people._bodies[u.uid]
	check(body.told_by > 0.9, "the body takes the shape", "%.2f" % body.told_by)
	var up: Vector3 = _bone_at(u.uid, ["hand_r"])
	check(up.distance_to(rest) > 0.3, "and it changes their outline", "the hand went %.2f m" % up.distance_to(rest))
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
