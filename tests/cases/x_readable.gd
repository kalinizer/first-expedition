extends TestCase
## Fights one can read: where an enemy looks, how each kind winds up, and the rest of what can be seen without numbers.

var sim: CombatSimulator
var view: ArenaView
var eye: MasterCamera


func title() -> String:
	return "Fights one can read"


func run() -> void:
	sim = raid(91).raid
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
