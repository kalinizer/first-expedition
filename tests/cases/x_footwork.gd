extends TestCase
## Steps to every side, weight from foot to foot, the breath, a free hand that finds a wall, getting up, and a blow that is turned to somebody else.

const F: float = 1.0 / 60.0
const MAN: Array[String] = ["body_leather", "head_short", "main_sword"]

var show: LiveFigures
var at: Vector3


func title() -> String:
	return "What a body does with its weight"


func run() -> void:
	_new()
	_sides()
	_turns_round()
	_stands()
	_touches()
	_gets_up()
	show.free()
	_turned_blow()
	finished = true


func _new() -> void:
	if show != null:
		show.free()
	show = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(show)
	at = Vector3.ZERO


func _frame(act: String, t: float, face: Vector2, goes: Vector3 = Vector3.ZERO, opts: Dictionary = {}, layers: Array[String] = MAN) -> LiveFigures.Body:
	at += goes * F
	show.begin()
	show.add(1, layers, 0, at, act, t, face, F, 0.0, 0.0, 0.0, 1.0, opts)
	show.finish(F)
	return show._bodies[1]


func _bone(b: LiveFigures.Body, called: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, b.yaw), at + Vector3(0, b.hop, 0)) * show._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone(called))


## And where that is seen, which is drawn for a camera that looks down.
func _seen(b: LiveFigures.Body, called: String) -> Vector3:
	return (b.node.transform * show._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone(called))).origin


## They look the same way, and the legs carry them where they go: the feet that stand do not slide.
func _sides() -> void:
	for way: Array in [["forward", Vector3.BACK], ["to the left", Vector3.RIGHT], ["to the right", Vector3.LEFT], ["backwards", Vector3.FORWARD]]:
		_new()
		var slides: float = 0.0
		var n: int = 0
		var was: Dictionary = {}
		var hips: float = 0.0
		var chest: float = 0.0
		for i: int in 150:
			var b: LiveFigures.Body = _frame("walk", i * F, Vector2.DOWN, (way[1] as Vector3) * 1.5)
			if i > 60:
				for j: int in 2:
					var p: Vector3 = _bone(b, ["ball_l", "ball_r"][j]).origin
					if was.has(j) and float(b.motion.foot[j][6]) > 0.95:
						slides += Vector2(p.x - was[j].x, p.z - was[j].z).length() / F
						n += 1
					was[j] = p
				hips = b.work.aside
				chest = absf(angle_difference(0.0, b.yaw))
		check(slides / maxi(1, n) < 0.5, "%s: a foot that stands stays there (%.2f m/s of 1.5)" % [way[0], slides / maxi(1, n)])
		check(chest < 0.05, "and they go on looking where they did")
		same(show._bodies[1].work.back, way[0] == "backwards", "%s: the same steps %s" % [way[0], "the other way round" if way[0] == "backwards" else "as ever"])
		check(absf(hips) > 0.7 if (way[1] as Vector3).x != 0.0 else absf(hips) < 0.1, "the hips turn %d degrees out of the way" % roundi(rad_to_deg(absf(hips))))


## A quarter and half a turn on the spot: the foot on that side goes first.
func _turns_round() -> void:
	for turn: Array in [["left", 90.0, 0], ["right", -90.0, 1], ["left", 175.0, 0], ["right", -175.0, 1]]:
		_new()
		for i: int in 60:
			_frame("ready", i * F, Vector2.DOWN)
		var first: int = -1
		var steps: int = 0
		var up: Array[bool] = [false, false]
		for i: int in 75:
			var b: LiveFigures.Body = _frame("ready", 1.0 + i * F, Vector2(sin(deg_to_rad(turn[1])), cos(deg_to_rad(turn[1]))))
			for j: int in 2:
				var now: bool = float(b.motion.foot[j][11]) < 1.0
				if now and not up[j]:
					steps += 1
					if first < 0:
						first = j
				up[j] = now
		same(first, turn[2], "%d degrees to the %s: that foot goes first" % [absf(turn[1]), turn[0]])
		check(steps >= 2 and steps <= 9, "in %d steps" % steps)
		check(absf(angle_difference(show._bodies[1].yaw, deg_to_rad(turn[1]))) < 0.05, "and they are round")


func _stands() -> void:
	_new()
	var left: float = INF
	var right: float = -INF
	var foot: float = 0.0
	var first: Vector3 = Vector3.INF
	var jerk: float = 0.0
	var was: Array[Vector3] = []
	var chest: PackedFloat32Array = []
	for i: int in 1500:
		var b: LiveFigures.Body = _frame("idle", i * F, Vector2.DOWN)
		var hip: Vector3 = _bone(b, "pelvis").origin
		if i < 120:
			continue
		var p: Vector3 = _bone(b, "foot_l").origin
		first = p if not first.is_finite() else first
		foot = maxf(foot, Vector2(p.x - first.x, p.z - first.z).length())
		left = minf(left, hip.x)
		right = maxf(right, hip.x)
		chest.append(_bone(b, "clavicle_l").basis.get_euler().x)
		was.append(hip)
		if was.size() > 2:
			jerk = maxf(jerk, (was[-1] - 2.0 * was[-2] + was[-3]).length() / F / F)
	check(right - left > 0.035 and right - left < 0.10, "in 25 seconds the hips go from one leg to the other (%.1f cm)" % ((right - left) * 100.0))
	check(foot < 0.03, "while the feet stay (%.1f cm)" % (foot * 100.0))
	check(jerk < 3.0, "slowly (%.2f m/s/s at most)" % jerk)
	var low: float = INF
	var high: float = -INF
	for x: float in chest.slice(0, 300):
		low = minf(low, x)
		high = maxf(high, x)
	check(high - low > 0.008, "the chest never stands still (%.1f degrees)" % rad_to_deg(high - low))
	_new()
	for i: int in 200:
		_frame("idle", i * F, Vector2.DOWN)
	var drift: Quaternion = show._bodies[1].bones.get_bone_pose_rotation(show._bodies[1].bones.find_bone("clavicle_l"))
	for i: int in 600:
		_frame("idle", 3.0 + i * F, Vector2.DOWN)
	check(drift.angle_to(show._bodies[1].bones.get_bone_pose_rotation(show._bodies[1].bones.find_bone("clavicle_l"))) < 0.12, "and nothing adds up")


func _touches() -> void:
	_new()
	var wall: Vector3 = Vector3(0.62, 1.6, 0.05)
	var b: LiveFigures.Body
	for i: int in 60:
		b = _frame("idle", i * F, Vector2.DOWN)
	check(_seen(b, "hand_l").distance_to(wall) > 0.2, "the hand hangs")
	for i: int in 60:
		b = _frame("idle", 1.0 + i * F, Vector2.DOWN, Vector3.ZERO, {"touches": wall})
	check(_seen(b, "hand_l").distance_to(wall) < 0.05, "a wall beside them: the free hand is on it (%.1f cm)" % (_seen(b, "hand_l").distance_to(wall) * 100.0))
	for i: int in 60:
		b = _frame("idle", 2.0 + i * F, Vector2.DOWN, Vector3.ZERO, {"touches": wall + Vector3(1.5, 0, 0)})
	same(b.work.hand, 0.0, "nobody reaches for what is too far away")
	_new()                               # as in a fight, where bodies lean to the eye and walls do not
	show.fit_to_pitch(45.0)
	for i: int in 60:
		b = _frame("idle", i * F, Vector2.DOWN, Vector3.ZERO, {"touches": at + show.fitted(at) * Vector3(0.55, 1.15, 0.05)})
	check(b.work.hand > 0.9, "a wall is in reach too when the picture is taken from above")


func _gets_up() -> void:
	_new()
	var b: LiveFigures.Body
	for i: int in 100:
		b = _frame("death", i * F, Vector2.DOWN, Vector3.ZERO, {"falls": Vector2.DOWN})
	var lies: float = _bone(b, "head").origin.y
	var down: String = b.down
	var most: float = 0.0
	var was: float = lies
	for i: int in 130:
		b = _frame("ready", i * F, Vector2.DOWN)
		if i < 20:
			same(b.down, down, "they get up from how they lie") if i == 10 else null
		most = maxf(most, absf(_bone(b, "head").origin.y - was))
		was = _bone(b, "head").origin.y
	check(lies < 0.6 and was > 1.3, "from the ground (%.2f m) to their feet (%.2f m)" % [lies, was])
	check(most < 0.09, "without a jump (%.1f cm in a frame)" % (most * 100.0))


## The one they meant falls while the arm is coming: it goes on to the next, once, and the save knows of it.
func _turned_blow() -> void:
	var s: GameSession = account(77, 5)
	calm(s)
	for h: HeroData in s.heroes:
		WayTrialRun.ready_for(h, 20, 2)
		h.weapon["kind"] = "sword"
		h.skill_proficiencies[h.main_skill()] = 100000
	s.start_expedition(1, ids(s), s.heroes[0].hero_id)
	var sim: CombatSimulator = s.raid
	for u: CombatUnit in sim.units:
		if u.team == 1:
			u.dead = true
			u.gone = true
	var who: CombatUnit = sim.living(0)[0]
	var foes: Array[CombatUnit] = []
	for to: Vector2 in [Vector2(1.0, 0.0), Vector2(0.6, 0.8)]:
		sim._spawn("goblin", who.pos + to)
		foes.append(sim.units.back())
	who.facing = Vector2.RIGHT
	who.target = foes[0].uid
	sim._swing(who)
	var long: float = who.windup
	foes[0].dead = true
	foes[0].gone = true
	Strings.turns(sim, who)
	same(who.target, foes[1].uid, "the blow goes on to whoever stands beside")
	check(who.windup > long and who.windup < long + 0.2 and who.bent, "it takes a moment longer, and is not begun anew")
	same(who.blow, "back_cut", "as another one, to that side")
	same(who.to_dict()["bent"], true, "and a save knows")
	foes[1].dead = true
	sim._spawn("goblin", who.pos + Vector2(1.0, 0.0))
	Strings.turns(sim, who)
	same(who.target, foes[1].uid, "but only once")
	sim._swing(who)
	check(not who.bent, "the next one is free again")
