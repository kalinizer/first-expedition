extends TestCase
## A parry can be seen: the shield goes to the blow before it lands, and the weapon does not go through but comes back.

const F: float = 1.0 / 60.0

var sim: CombatSimulator
var view: ArenaView
var eye: MasterCamera
var hero: CombatUnit
var foe: CombatUnit
var home: Vector2


func title() -> String:
	return "A parry is a movement"


func run() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var s: GameSession = TheftTrialRun.begun(6, 11, false, [] as Array[String])
	tree.root.get_node("GameState").session = s
	sim = s.raid
	home = sim.living(0)[0].pos
	eye = MasterCamera.new()
	tree.root.add_child(eye)
	_look()
	await tree.process_frame
	var open: Dictionary = _play(false)
	var parry: Dictionary = _play(true)
	check(not bool(open["met"]) and bool(parry["met"]), "with a shield that can, the heavy blow is parried, without it is not")
	check(float(parry["gap"]) < 0.20, "the shield is at the weapon when it lands (%.0f cm)" % (parry["gap"] * 100.0))
	check(float(parry["front"]) > 0.2, "in front of whoever holds it (%.0f cm)" % (parry["front"] * 100.0))
	check(float(parry["clear"]) > 0.15 and float(open["clear"]) < 0.15, "and the blade never gets to the body (%.0f cm from the spine, without a parry %.0f)" % [parry["clear"] * 100.0, open["clear"] * 100.0])
	check(float(parry["up"]) > 0.15, "and went there by itself (%.0f cm)" % (parry["up"] * 100.0))
	check(float(parry["back"]) > 0.25, "and is thrown back (%.0f cm)" % (parry["back"] * 100.0))
	check(float(parry["jerk"]) <= FightReportRun.SUDDEN, "no joint jumps (%.1f degrees a frame a frame, without a parry %.1f)" % [parry["jerk"], open["jerk"]])
	check(float(parry["hit"]) < 10.0, "but for the arm that is struck, and that once (%.1f)" % parry["hit"])
	check(bool(parry["forgets"]), "and afterwards the arm is its own again")
	var slow: Dictionary = _play(true, true)
	check(bool(slow["met"]) and float(slow["gap"]) < 0.30 and float(slow["back"]) > 0.25, "in slow motion the same (%.0f cm, back %.0f)" % [slow["gap"] * 100.0, slow["back"] * 100.0])
	for kind: String in ["raider", "frosttusk"]:
		var other: Dictionary = _play(true, false, kind)
		check(bool(other["met"]) and float(other["gap"]) < (0.25 if kind == "raider" else 0.40) and float(other["front"]) > 0.15 and float(other["jerk"]) <= FightReportRun.SUDDEN, "a %s as well (%.0f cm from the shield, %.0f in front, %.1f)" % [kind, other["gap"] * 100.0, other["front"] * 100.0, other["jerk"]])
	_waits()
	_rests()
	_off()
	_goes_on()
	_two()
	view.free()
	eye.free()
	finished = true


func _look() -> void:
	view = ArenaView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	view.set_process(false)
	view.open(sim, eye, TacticalSwipeOverlay.new())


func _set_up(meets: bool, kind: String = "hobgoblin") -> void:
	sim.telegraphs.clear()
	sim.events.clear()
	for u: CombatUnit in sim.units:
		if u.team == 1:
			u.dead = true
			u.gone = true
	var up: Array[CombatUnit] = sim.living(0)
	hero = up[0]
	for u: CombatUnit in up:
		u.block = 0.0
		u.dodge = 0.0
		u.wind = 100.0
		u.winded = false
		u.panic = 0.0
		u.stagger = 0.0
		u.pos = home + Vector2(-3.0, 2.0 + float(u.uid) * 0.3)
		u.last_pos = u.pos
		u.set_state("idle")
	hero.hero.weapon["kind"] = "sword"
	hero.hero.weapon["durability"] = 100.0
	hero.hero.visual["off"] = hero.hero.off_hand("off_kite")
	sim._refresh(hero)
	hero.dodge = 0.0
	hero.max_hp = 1e6
	hero.hp = 1e6
	hero.block = 1.0 if meets else 0.0
	hero.pos = home
	hero.last_pos = home
	hero.facing = Vector2.RIGHT
	sim._spawn(kind, home + Vector2(1.6, 0.0))
	foe = sim.units.back()
	foe.facing = Vector2.LEFT
	foe.last_pos = foe.pos
	foe.max_hp = 1e6
	foe.hp = 1e6
	for i: int in 60:
		view._since_tick = 0.0
		view._process(F)
	foe.set_state("weapon_swing", true)
	sim._telegraph({"uid": foe.uid, "shape": "circle", "at": hero.pos, "radius": 1.8, "left": 1.5, "total": 1.5, "power": 2.1, "blow": true}, [hero] as Array[CombatUnit])
	hero.dodge_left = 0.0
	hero.pos = home
	view._on_tick(sim)


func _play(meets: bool, slow: bool = false, kind: String = "hobgoblin") -> Dictionary:
	_set_up(meets, kind)
	sim.ctl.slowmo = slow
	var out: Dictionary = {"met": false, "gap": INF, "clear": INF, "front": INF, "up": 0.0, "back": 0.0, "jerk": 0.0, "hit": 0.0, "forgets": false}
	var pace: float = InterferenceController.SLOWMO_SCALE if slow else 1.0
	var bank: float = 0.0
	var since: float = -1.0
	var rest: Vector3 = Vector3.ZERO
	var far: float = 0.0
	var chest: Vector3 = Vector3.ZERO
	var past: Dictionary = {}
	while since < 1.6:
		bank += F
		if bank >= CombatSimulator.DT:
			bank -= CombatSimulator.DT
			sim.events.clear()
			sim._tick_telegraphs(CombatSimulator.DT * pace)
			hero.state_time += CombatSimulator.DT * pace
			foe.state_time += CombatSimulator.DT * pace
			foe.stagger = maxf(0.0, foe.stagger - CombatSimulator.DT * pace)
			if foe.stagger > 0.0:
				foe.set_state("hit")           # as _think has it
			elif since > 0.3:
				foe.set_state("idle")
			for e: Dictionary in sim.events:
				out["met"] = out["met"] or str(e.get("kind", "")) == "parry"
			if sim.telegraphs.is_empty() and since < 0.0:
				since = 0.0
			view._on_tick(sim)
		view._process(F)
		var hand: Vector3 = _at(hero, "hand_l")
		if not sim.telegraphs.is_empty() and float(sim.telegraphs[0]["left"]) > Guard.READY + 0.05:
			rest = hand
		for u: CombatUnit in [hero, foe]:
			var j: float = _jerk(past, u)
			if since == 0.0 and bool(out["met"]) and u == foe:
				out["hit"] = j                  # steel on a shield
			else:
				out["jerk"] = maxf(out["jerk"], j)
		pass
		if since < 0.0:
			continue
		if since == 0.0:
			chest = _at(hero, "spine_03")
		var left: float = _steel().distance_to(chest)          # from where it was: they go into it themselves
		if since == 0.0:
			out["up"] = hand.distance_to(rest)
			far = left
		if since <= 0.3:
			var body: PackedVector3Array = Geometry3D.get_closest_points_between_segments(_steel(0.0), _steel(1.0), _at(hero, "spine_01"), _at(hero, "head"))
			out["clear"] = minf(out["clear"], body[0].distance_to(body[1]))
			out["front"] = minf(out["front"], (hand - _at(hero, "spine_03")).dot(Vector3.RIGHT))
		if since <= 0.05:
			out["gap"] = minf(out["gap"], _blade_from(hand))
		since += F * pace
		if since < 0.9:
			out["back"] = maxf(out["back"], left - far)
	out["forgets"] = _body(hero).shield == null
	sim.ctl.slowmo = false
	return out


## While the fight is paused the shield stays up and waits.
func _waits() -> void:
	_set_up(true)
	while float(sim.telegraphs[0]["left"]) > 0.15:
		sim.events.clear()
		sim._tick_telegraphs(CombatSimulator.DT)
		view._on_tick(sim)
		for i: int in 3:
			view._process(F)
	for i: int in 30:
		view._process(F)
	var was: Vector3 = _at(hero, "hand_l")
	var most: float = 0.0
	for i: int in 60:
		view._process(F)
		most = maxf(most, _at(hero, "hand_l").distance_to(was))
	check(most < 0.04 and _body(hero).shield != null and _body(hero).shield.how > 0.9, "while the fight is paused the shield waits where it is (%.1f cm)" % (most * 100.0))


## And when it is paused just after they met, everybody comes to rest.
func _rests() -> void:
	_set_up(true)
	while not sim.telegraphs.is_empty():
		sim.events.clear()
		sim._tick_telegraphs(CombatSimulator.DT)
		view._on_tick(sim)
		for i: int in 3:
			view._process(F)
	for i: int in 45:
		view._process(F)
	var was: Vector3 = _steel()
	var most: float = 0.0
	for i: int in 30:
		view._process(F)
		most = maxf(most, _steel().distance_to(was))
	check(most < 0.10, "paused after it, the weapon comes to rest (%.0f cm)" % (most * 100.0))


## Called off: nobody stands there with a shield in the air.
func _off() -> void:
	sim.telegraphs.clear()
	for i: int in 60:
		view._since_tick = 0.0
		view._process(F)
	check(_body(hero).shield == null, "a blow that is called off lets the shield down again")


## A swing that was blocked before must not make the next heavy blow, which lands, run backwards.
func _goes_on() -> void:
	_set_up(false)
	view._stopped[foe.uid] = true
	sim.telegraphs.clear()
	sim.events.clear()
	sim._telegraph({"uid": foe.uid, "shape": "circle", "at": hero.pos, "radius": 1.8, "left": 0.3, "total": 0.3, "power": 2.1, "blow": true}, [hero] as Array[CombatUnit])
	hero.dodge_left = 0.0
	view._on_tick(sim)
	var back: bool = false
	for i: int in 16:
		for j: int in 3:
			view._process(F)
		back = back or view._heavy.has(foe.uid) and float(view._heavy[foe.uid][2]) > 0.0 and view._heavy_time(foe, true, 0.0) < ArenaView.LANDS
		sim.events.clear()
		sim._tick_telegraphs(CombatSimulator.DT)
		view._on_tick(sim)
	check(not back, "a blow that lands goes through, whatever became of the one before")


## Two of them, one shortly after the other: both blades stop.
func _two() -> void:
	_set_up(true)
	sim._spawn("hobgoblin", home + Vector2(1.2, 1.1))
	var second: CombatUnit = sim.units.back()
	second.facing = (home - second.pos).normalized()
	second.last_pos = second.pos
	second.max_hp = 1e6
	second.hp = 1e6
	second.target = hero.uid
	second.set_state("weapon_swing", true)
	sim.telegraphs.clear()
	sim.events.clear()
	for who: Array in [[foe, 1.2], [second, 1.5]]:
		sim._telegraph({"uid": (who[0] as CombatUnit).uid, "shape": "circle", "at": hero.pos, "radius": 1.8, "left": who[1], "total": who[1], "power": 2.1, "blow": true}, [hero] as Array[CombatUnit])
	hero.dodge_left = 0.0
	view._on_tick(sim)
	var parried: int = 0
	var gap: float = INF
	while not sim.telegraphs.is_empty():
		for i: int in 3:
			view._process(F)
		sim.events.clear()
		sim._tick_telegraphs(CombatSimulator.DT)
		for e: Dictionary in sim.events:
			parried += int(str(e.get("kind", "")) == "parry")
		view._on_tick(sim)
	var first: CombatUnit = foe
	foe = second
	for i: int in 4:
		view._process(F)
		gap = minf(gap, _blade_from(_at(hero, "hand_l")))
	foe = first
	check(parried == 2 and gap < 0.35, "the second of two is stopped by the shield too (%d parried, %.0f cm)" % [parried, gap * 100.0])


func _body(u: CombatUnit) -> LiveFigures.Body:
	return view.people._bodies[u.uid]


func _at(u: CombatUnit, bone: String) -> Vector3:
	var b: LiveFigures.Body = _body(u)
	return _upright(b) * b.bones.get_bone_global_pose(b.bones.find_bone(bone)).origin


## Bodies are drawn leaning to the camera and stretched. Distances are only true without that.
func _upright(b: LiveFigures.Body) -> Transform3D:
	var hop: Vector3 = Vector3(0, b.hop * b.size, 0)
	return Transform3D(Basis(Vector3.UP, b.yaw).scaled(Vector3.ONE * b.size), b.node.position - view.people._lean * hop + hop) * view.people._between(b)


func _steel(along: float = 0.85) -> Vector3:
	var b: LiveFigures.Body = _body(foe)
	if b.hand < 0:                                # a beast strikes with its head
		return _at(foe, "head")
	return _upright(b) * b.bones.get_bone_global_pose(b.hand) * (b.tip * along)


func _blade_from(p: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, _steel(0.0), _steel(1.0)))


func _jerk(past: Dictionary, u: CombatUnit) -> float:
	var b: LiveFigures.Body = _body(u)
	var turns: Array[Quaternion] = []
	var speeds: PackedVector3Array = []
	for r: Array in b.turn_of:
		turns.append(b.bones.get_bone_pose_rotation(r[1]))
	var most: float = 0.0
	if past.has(u.uid):
		for i: int in turns.size():
			speeds.append(Motion._turn_of(turns[i] * (past[u.uid][0][i] as Quaternion).inverse()))
			if not (past[u.uid][1] as PackedVector3Array).is_empty():
				most = maxf(most, rad_to_deg(speeds[i].distance_to(past[u.uid][1][i])))
	past[u.uid] = [turns, speeds]
	return most
