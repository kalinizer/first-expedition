extends TestCase
## Which drawing of a blow is shown, and which way the dead go down.


func title() -> String:
	return "A blow is chosen by the body that strikes it"


func run() -> void:
	_blows()
	_falls()
	_shown()
	_known()
	_tempers()
	await _heavy()
	finished = true


func _blows() -> void:
	var all: Dictionary = {"weapon_swing": 1, "back_cut": 1, "low_cut": 1, "attack": 1, "pole_sweep": 1, "pole_high": 1, "chop": 1}
	var at: Dictionary = {"weapon_swing": Vector3(-1, 1.4, 0), "back_cut": Vector3(1, 1.3, 0), "low_cut": Vector3(-1, 0.8, 0)}
	var coils: Callable = func(clip: String) -> Vector3: return at.get(clip, Vector3.ZERO)
	same(Blows.choose("weapon_swing", all, "body", Vector3(0.9, 1.2, 0.1), "weapon_swing", coils), "back_cut", "an arm that ended on the left comes back from the left")
	same(Blows.choose("weapon_swing", all, "body", Vector3(-0.9, 1.3, 0.1), "back_cut", coils), "weapon_swing", "and the other way round")
	same(Blows.choose("weapon_swing", all, "leg_l", Vector3(-0.7, 1.1, 0.1), "", coils), "low_cut", "a blow at the leg goes low")
	check(Blows.choose("weapon_swing", all, "head", Vector3(-1, 0.8, 0), "", coils) != "low_cut", "and never at the head")
	same(Blows.choose("weapon_swing", {"weapon_swing": 1}, "leg_l", Vector3.ZERO, "weapon_swing", coils), "weapon_swing", "a body with one drawing shows that")
	same(Blows.choose("shoot", all, "head", Vector3.ZERO, "", coils), "shoot", "an archer has nothing to choose")
	same(Blows.choose("attack", all, "head", Vector3.ZERO, "", coils), "pole_high", "a spear goes high for a head")
	var wrong: Array = []
	for act: String in Blows.ALSO:
		for clip: String in Blows.ALSO[act]:
			if not (Blows.SUITS.has(clip) and LiveFigures.REACHES.has(clip) and LiveFigures.STRIKES.has(clip)):
				wrong.append(clip)
	check(wrong.is_empty(), "every drawing is known wherever it has to be", str(wrong))


func _falls() -> void:
	var all: Dictionary = {"death": 1, "death_front": 1, "death_side_l": 1, "death_side_r": 1, "death_knees": 1}
	same(Blows.fall(all, 0.2, false)[0], "death_front", "struck from behind, on the face")
	same(Blows.fall(all, 3.0, false)[0], "death", "from the front, on the back")
	same(Blows.fall(all, 1.5, false)[0], "death_side_l", "from their right, to the left")
	same(Blows.fall(all, -1.5, true)[0], "death_side_r", "and the other way round")
	same(Blows.fall(all, 0.2, true)[0], "death_knees", "some only sink down")
	same(Blows.fall({"death": 1}, 0.2, true)[0], "death", "a body with one drawing falls on its back")


## Whatever somebody's weapon does, the body that holds it has a drawing for it.
func _known() -> void:
	var wrong: Array = []
	for k: String in Tables.table("floors_1_20")["monsters"]:
		var row: Dictionary = Tables.table("floors_1_20")["monsters"][k]
		var layers: Array[String] = ["body_leather", "head_beard"]
		if not (row.get("layers", []) as Array).is_empty():
			layers.assign(row["layers"])
		if str(row.get("anim", "")) != "" and LiveFigures.act_of(LiveFigures.kind_of(layers), row["anim"], layers) == "idle":
			wrong.append([k, row["anim"]])
	check(wrong.is_empty(), "nobody stands idle while they strike", str(wrong))


## The blade, not the nose, ends up at whoever is struck, whichever drawing it is.
func _shown() -> void:
	var wrong: Array = []
	var people: LiveFigures = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(people)
	var layers: Array[String] = ["body_leather", "head_beard", "main_sword"]
	var seen: Dictionary = {}
	for part: String in ["body", "leg_l", "body", "head", "arm_r", "leg_r"]:
		people.begin()
		people.add("one", layers, 0, Vector3.ZERO, "ready", 0.0, Vector2(0, 1), 0.016)
		people.begin_blow("one", "weapon_swing", layers, part)
		var b: LiveFigures.Body = people._bodies["one"]
		seen[b.blow[1]] = true
		var p: Vector3 = people.reach("one", "weapon_swing", layers)
		if p.z < 1.0 or absf(atan2(p.x, p.z)) > 0.5:
			wrong.append([b.blow[1], p])
		for i: int in 30:
			people.add("one", layers, 0, Vector3.ZERO, "weapon_swing", i * 0.02, Vector2(0, 1), 0.016)
		if b.act != b.blow[1]:
			wrong.append([b.act, b.blow[1]])
		people.finish(0.016)
	check(wrong.is_empty(), "what was chosen is shown, and lands in front", str(wrong))
	check(seen.size() >= 2, "more than one drawing in six blows: %s" % [seen.keys()])
	people.free()


## When a blow lands they all look much the same; who they are shows in what they do with it afterwards.
func _tempers() -> void:
	for state: String in ["weapon_swing", "chop"]:
		var lands: Array[Vector3] = []
		var after: Array[Vector3] = []
		var worse: float = 0.0
		for temper: String in Carriage.STANDS:
			var theirs: Array = _struck(state, Carriage.STANDS[temper])
			var plain: Array = _struck(state, (Carriage.STANDS[temper] as Dictionary).merged({"carry": 0.0, "falls": 0.0, "hangs": 0.0, "home": 0.0}, true))
			lands.append(theirs[0])
			after.append(theirs[1])
			worse = maxf(worse, float(theirs[2]) - float(plain[2]))
		var near_by: float = _spread(lands)
		var far: float = _spread(after)
		check(near_by < 0.05, "%s: everybody's weapon is at the same place when it lands (%.2f m apart at most)" % [state, near_by])
		check(far > 0.25, "and not a fifth of a second later (%.2f m)" % far)
		check(worse < 0.5, "and no chest turns more suddenly for it (%.1f degrees)" % worse)


## One blow from guard and back: where the weapon is when it lands, and a fifth of a second later, and how suddenly the chest turned at most.
func _struck(state: String, stand: Dictionary) -> Array:
	var figures: LiveFigures = LiveFigures.new()
	suite.root.add_child(figures)
	var layers: Array[String] = ["body_leather", "head_beard", "main_sword"]
	var turns: Array = []
	var out: Array = [Vector3.ZERO, Vector3.ZERO, 0.0]
	var lands: int = 42 + roundi(ArenaView.LANDS * 60.0)
	for i: int in 110:
		var t: float = i / 60.0 - 0.7
		figures.begin()
		figures.add(1, layers, 0, Vector3.ZERO, state if t >= 0.0 and t < ArenaView.SWUNG else "ready", fposmod(t, 10.0), Vector2.DOWN, 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0, {"stand": stand})
		figures.finish(1.0 / 60.0)
		var b: LiveFigures.Body = figures._bodies[1]
		if i == lands or i == lands + 12:
			out[0 if i == lands else 1] = figures._between(b) * b.bones.get_bone_global_pose(b.hand) * (b.tip * 0.85)
		turns.append(b.bones.get_bone_global_pose(b.motion.chest).basis.get_rotation_quaternion())
		if i > 30:
			out[2] = maxf(out[2], rad_to_deg(Motion._turn_of(turns[-1] * (turns[-2] as Quaternion).inverse()).distance_to(Motion._turn_of(turns[-2] * (turns[-3] as Quaternion).inverse()))))
	figures.free()
	return out


func _spread(points: Array[Vector3]) -> float:
	var most: float = 0.0
	for a: Vector3 in points:
		for b: Vector3 in points:
			most = maxf(most, a.distance_to(b))
	return most


## A heavy blow is announced for a second and a half. The weapon comes down when it hurts, not at the beginning of that.
## Everything here goes through the picture itself, and the blow through the rules.
func _heavy() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var s: GameSession = TheftTrialRun.begun(6, 11, false, [] as Array[String])
	tree.root.get_node("GameState").session = s
	sim = s.raid
	eye = MasterCamera.new()
	tree.root.add_child(eye)
	_look()
	await tree.process_frame
	for kind: String in ["hobgoblin", "overlord", "frosttusk"]:
		var r: Dictionary = _play(_monster(kind), 1.0 / 60.0)
		check(float(r["early"]) < ArenaView.LANDS * 0.8, "%s holds the weapon up while the ground is marked (%.2f s in)" % [kind, r["early"]])
		check(absf(float(r["lands"]) - ArenaView.LANDS) < 0.03, "and it comes down when it hurts (%.2f s in)" % r["lands"])
		check(float(r["last"]) > ArenaView.LANDS + 0.2 and not view._heavy.has(r["uid"]), "and goes through")
	var late: Dictionary = _play(_monster("hobgoblin"), 0.25)
	check(absf(float(late["lands"]) - ArenaView.LANDS) < 0.03, "four pictures a second still show it land (%.2f s in)" % late["lands"])
	sim.ctl.slowmo = true
	var slow: Dictionary = _play(_monster("hobgoblin"), 1.0 / 60.0, 6.5)
	sim.ctl.slowmo = false
	check(float(slow["back"]) < 0.002 and absf(float(slow["lands"]) - ArenaView.LANDS) < 0.03, "in slow motion it never jumps back (%.3f s) and lands in time (%.2f s in)" % [slow["back"], slow["lands"]])
	var still: Dictionary = _play(_monster("hobgoblin"), 1.0 / 60.0, 3.0, 0.5)
	check(float(still["back"]) < 0.002 and float(still["paused"]) < 0.06 and absf(float(still["lands"]) - ArenaView.LANDS) < 0.03, "while the fight is paused it waits (%.3f s on)" % still["paused"])
	for left: float in [0.8, 0.07]:
		var off: Dictionary = _play(_monster("hobgoblin"), 1.0 / 60.0, 2.2, -1.0, left)
		check(float(off["lands"]) < 0.0 and not view._heavy.has(off["uid"]), "knocked out of it with %.2f s to go, it does not land" % left)
	var u: CombatUnit = _monster("hobgoblin")
	_announce(u, {"blow": true})
	sim._tick_telegraphs(0.7)
	u.set_state("idle")
	view.free()
	_look()
	check(view._heavy.has(u.uid) and view._heavy_time(u, false, 0.0) > 0.0, "a fight that is loaded goes on with the weapon up")
	sim.telegraphs.clear()
	view._heavy.clear()
	_announce(u, {})
	view._on_tick(sim)
	check(not view._heavy.has(u.uid), "what is thrown or spat is not shown as a blow")
	check(not view.people.begin_blow(99999, "weapon_swing", [] as Array[String], "body"), "a blow of somebody who is not in the picture yet is asked for again")
	view.free()
	eye.free()


var sim: CombatSimulator
var view: ArenaView
var eye: MasterCamera


func _look() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	view = ArenaView.new()
	tree.root.add_child(view)
	view.set_process(false)
	view.open(sim, eye, TacticalSwipeOverlay.new())


func _monster(kind: String) -> CombatUnit:
	sim._spawn(kind, sim.in_it(0)[0].pos + Vector2(1.6, 0))
	view._process(0.01)
	return sim.units.back()


func _announce(u: CombatUnit, more: Dictionary) -> void:
	sim.telegraphs.clear()
	sim.events.clear()
	u.set_state("weapon_swing", true)
	sim._telegraph({"uid": u.uid, "shape": "circle", "at": Vector2(1, 1), "radius": 0.1, "left": 1.5, "total": 1.5, "power": 0.0}.merged(more), [] as Array[CombatUnit])


## One heavy blow, drawn with so many seconds between two pictures. pause_at, cut_at: with so much of the warning left the fight is paused
## for a second, or they are knocked out of it.
func _play(u: CombatUnit, frame: float, seconds: float = 2.2, pause_at: float = -1.0, cut_at: float = -1.0) -> Dictionary:
	_announce(u, {"blow": true})
	view._on_tick(sim)
	var out: Dictionary = {"uid": u.uid, "early": 0.0, "lands": -1.0, "last": 0.0, "back": 0.0, "paused": 0.0}
	var bank: float = 0.0
	var was: float = 0.0
	var waits: float = 1.0
	for i: int in int(seconds / frame):
		var left: float = float(sim.telegraphs[0]["left"]) if not sim.telegraphs.is_empty() else -1.0
		var paused: bool = left > 0.0 and left <= pause_at and waits > 0.0
		var hit: bool = false
		if paused:
			waits -= frame
		else:
			bank += frame
			while bank >= CombatSimulator.DT:
				bank -= CombatSimulator.DT
				var dt: float = CombatSimulator.DT * (InterferenceController.SLOWMO_SCALE if sim.ctl.slowmo else 1.0)
				sim.events.clear()
				if cut_at > 0.0 and not sim.telegraphs.is_empty() and float(sim.telegraphs[0]["left"]) <= cut_at:
					u.stagger = 0.5
				u.state_time += dt
				if u.state == "weapon_swing" and u.state_time > 0.45:
					u.set_state("idle")
				sim._tick_telegraphs(dt)
				hit = hit or sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "impact")
				view._on_tick(sim)
		view._process(frame)
		var b: LiveFigures.Body = view.people._bodies[u.uid]
		var now: float = b.time if view._heavy.has(u.uid) else -1.0
		if hit:
			out["lands"] = now
		if not sim.telegraphs.is_empty():
			out["back"] = maxf(out["back"], was - now)
			if paused:
				out["paused"] = float(out["paused"]) + maxf(0.0, now - was)
			if float(sim.telegraphs[0]["left"]) > 0.25:
				out["early"] = maxf(out["early"], now)
		out["last"] = maxf(out["last"], now)
		was = now
	u.stagger = 0.0
	u.dead = true
	u.gone = true
	return out
