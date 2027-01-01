extends TestCase
## Blows with weight: how heavy they are, what they move, who stands still for them, and what stays behind. Only the picture.

var sim: CombatSimulator
var view: ArenaView
var eye: MasterCamera


func title() -> String:
	return "Blows with weight"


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
	_measure()
	_freeze()
	_small_things()
	_steps()
	_walls()
	_arrows()
	_arms()
	_helmets()
	_hands()
	_iron()
	_hurt_ones()
	view.overlay.free()
	view.free()
	eye.free()
	finished = true


## A blow from one to the other, as the rules tell of it.
func _hurt(u: CombatUnit, by: CombatUnit, share: float, heavy: bool = false) -> void:
	sim.events.clear()
	view._react({"t": "hurt", "uid": u.uid, "by": by.uid, "amount": roundi(u.max_hp * share), "part": "body", "from": (by.pos - u.pos).normalized(), "heavy": heavy})


func _pair() -> Array[CombatUnit]:
	var u: CombatUnit = sim.living(0)[0]
	var foe: CombatUnit = sim.living(1)[0]
	foe.style = "melee"
	return [u, foe]


func _measure() -> void:
	check(Weight.of(5.0, 100.0, false, false) < Weight.of(20.0, 100.0, false, false), "the more of them a blow takes, the heavier")
	check(Weight.of(5.0, 100.0, true, false) > Weight.of(5.0, 100.0, false, false), "one that goes home is heavier")
	check(Weight.of(1.0, 100.0, false, true) >= Weight.HEAVY_BLOW, "one from far up is always heavy")
	check(Weight.freeze(0.0) < Weight.freeze(0.5) and Weight.freeze(0.5) < Weight.freeze(1.0), "the freeze grows with the weight")


func _freeze() -> void:
	var two: Array[CombatUnit] = _pair()
	var u: CombatUnit = two[0]
	var foe: CombatUnit = two[1]
	view._hang.clear()
	_hurt(u, foe, 0.02)
	var light: float = view._hang[u.uid]
	view._hang.clear()
	_hurt(u, foe, 0.5, true)
	var hard: float = view._hang[u.uid]
	check(hard > light * 2.0, "a heavy blow holds them longer than a light one", "%.3f and %.3f" % [light, hard])
	var held: Array = view._hang.keys()
	held.sort()
	var meant: Array = [u.uid, foe.uid]
	meant.sort()
	same(held, meant, "and nobody but the two who met")
	for why: String in ["crit", "part", "parry"]:
		view._react({"t": "hitstop", "time": float(CombatRules.rules("hitstop")[why])})
	same(view._hang.size(), 2, "no freeze of the whole field")
	# The body that is held keeps its pose while time goes on, and moves again after
	var b: LiveFigures.Body = view.people._bodies[u.uid]
	var before: float = b.time
	var pose: Array[Quaternion] = []
	for i: int in b.bones.get_bone_count():
		pose.append(b.bones.get_bone_pose_rotation(i))
	view._hang[u.uid] = 0.1
	view._frozen[u.uid] = 0.1
	view._process(0.03)
	var same_pose: bool = range(b.bones.get_bone_count()).all(func(i: int) -> bool: return b.bones.get_bone_pose_rotation(i).is_equal_approx(pose[i]))
	check(same_pose and b.time == before, "a held body does not move")
	for i: int in 12:
		view._process(0.03)
	check(b.time != before, "and goes on once the blow is out of it")


func _small_things() -> void:
	var two: Array[CombatUnit] = _pair()
	var u: CombatUnit = two[0]
	view._hops.clear()
	_hurt(u, two[1], 0.02)
	same(view._hops.size(), 0, "a light blow moves nothing around it")
	view.sparks.debris(ArenaView.to3(u.pos, 0.02), [Color.WHITE] as Array[Color], 6, 0.0, 1.0, 0.0)
	for i: int in 25:              # landed, and none of them gone yet: they live 0.9 s at least
		view.sparks.draw(0.03, [] as Array[Dictionary])
	_hurt(u, two[1], 0.5, true)
	same(view._hops.size(), 1, "a heavy one does")
	view._hops[0]["t"] = 0.14
	check(view._hop(u.pos) > 0.05, "what lies there leaves the ground", "%.3f" % view._hop(u.pos))
	same(view._hop(u.pos + Vector2(9, 0)), 0.0, "what lies far off does not")
	check(view.people.blast(ArenaView.to3(u.pos + Vector2(0.4, 0)), 2.5, 1.0) >= 0, "cloth is asked")
	check(view.sparks.stir(ArenaView.to3(u.pos), 2.5, 1.0) > 0, "splinters that had come to rest are thrown up again")


func _steps() -> void:
	var big: CombatUnit = sim.living(1)[0]
	var radius: float = big.radius
	big.radius = 1.1
	eye.focus = Vector3(big.pos.x, 0, big.pos.y)
	eye.shake = 0.0
	var felt: int = view.steps_felt
	view._on_step(big.uid, Vector3.ZERO)
	check(eye.shake > 0.2 and view.steps_felt == felt + 1, "a big foot that comes down shakes the ground")
	big.radius = 0.4
	eye.shake = 0.0
	view._on_step(big.uid, Vector3.ZERO)
	check(eye.shake == 0.0 and view.steps_felt == felt + 1, "a small one does not")
	big.radius = radius


func _walls() -> void:
	var u: CombatUnit = sim.living(0)[0]
	var was: Vector2 = u.pos
	var walls: Array = sim.bp.walls.duplicate()
	sim.bp.walls.assign([{"x": was.x + 0.9, "gap_from": -20.0, "gap_to": -10.0}])
	var made: int = view.weight.marks_made
	check(view.weight.thrown(sim, was, Vector2.RIGHT, u.radius, 0.8), "thrown at a wall leaves a mark")
	same(view.weight.marks_made, made + 1, "one")
	check(not view.weight.thrown(sim, was, Vector2.LEFT, u.radius, 0.8), "thrown away from it does not")
	var two: Array[CombatUnit] = _pair()
	two[1].pos = was + Vector2(-1, 0)
	_hurt(u, two[1], 0.5, true)
	same(view.weight.marks_made, made + 2, "the blow that throws them there does it")
	view.weight.stuck.clear()
	view.weight.plant(sim, was, Vector2.RIGHT, 3.0)
	var at: Vector3 = (view.weight.stuck[0]["at"] as Transform3D).origin
	check(at.y > 0.6 and at.x < was.x + 0.9, "an arrow meant further stays in the wall", str(at))
	sim.bp.walls.assign(walls)


func _arrows() -> void:
	var u: CombatUnit = sim.living(0)[0]
	var foe: CombatUnit = sim.living(1)[0]
	view.weight.stuck.clear()
	view.weight._flying.clear()
	var shot: Dictionary = {"from": foe.uid, "to": u.uid, "at": u.pos + Vector2(2, 0), "start": foe.pos, "kind": "arrow", "speed": 14.0, "pierce": 0}
	sim.shots.assign([shot])
	view.weight.watch(sim)
	u.dead = true
	sim.shots.clear()
	view.weight.watch(sim)
	u.dead = false
	same(view.weight.stuck.size(), 1, "an arrow whose target is gone comes down in the ground")
	check((view.weight.stuck[0]["at"] as Transform3D).basis.z.y > 0.3, "point first")
	foe.style = "ranged"
	view.weight.stuck.clear()
	view._react({"t": "dodge", "uid": u.uid, "by": foe.uid})
	same(view.weight.stuck.size(), 1, "one that misses stays behind them")
	var shields: Array = sim.living(0).filter(func(a: CombatUnit) -> bool: return view.people.shield_at(a.uid) != null)
	var holder: CombatUnit = shields[0] if not shields.is_empty() else u
	view.weight.stuck.clear()
	view._react({"t": "block", "uid": holder.uid, "by": foe.uid, "part": "body", "from": Vector2.RIGHT})
	if shields.is_empty():
		same(view.weight.stuck.size(), 1, "stopped without a shield, it goes into the ground")
	else:
		same((view.weight.in_shield[holder.uid] as Array).size(), 1, "stopped on a shield, it stays there")
		same(view.weight.stuck.size(), 0, "and not in the ground")
	view.weight.draw(view.people)
	foe.style = "melee"


func _hand_height(uid: int) -> float:
	var b: LiveFigures.Body = view.people._bodies[uid]
	return (b.node.transform * view.people._between(b) * b.bones.get_bone_global_pose(b.hand).origin).y - b.node.position.y


func _mean_hand(uid: int, frames: int) -> float:
	var sum: float = 0.0
	for i: int in frames:
		view._process(0.03)
		sum += _hand_height(uid)
	return sum / frames


func _arms() -> void:
	var u: CombatUnit = sim.living(0)[0]
	view._hang.clear()
	view._frozen.clear()
	u.set_state("idle", true)
	u.wind = 100.0
	u.hero.fatigue = 0.0
	_mean_hand(u.uid, 60)
	var fresh: float = _mean_hand(u.uid, 60)
	u.wind = 0.0
	_mean_hand(u.uid, 60)
	var tired: float = _mean_hand(u.uid, 60)
	check(tired < fresh - 0.04, "tired arms hang lower", "%.2f m and %.2f m" % [fresh, tired])
	u.wind = 100.0


func _helmets() -> void:
	var foe: CombatUnit = sim.living(1)[0]
	same(Weight.hat_of(["body_mail", "head_helm", "main_spear"] as Array[String]), "head_helm", "a helmet is known")
	same(Weight.bare(["body_mail", "head_helm", "main_spear"] as Array[String]), ["body_mail", "head_crop", "main_spear"] as Array[String], "and what is under it")
	view._hats[foe.uid] = "head_helm"
	view.weight.helmets.clear()
	view._lose_hat(foe, Vector2.RIGHT)
	view._lose_hat(foe, Vector2.RIGHT)
	same(view.weight.helmets.size(), 1, "it comes off once")
	same(view._headed(foe.uid, ["head_helm"] as Array[String]), ["head_crop"] as Array[String], "and they are drawn without it after")
	var h: Dictionary = view.weight.helmets[0]
	var from: Vector3 = h["p"]
	for i: int in 200:
		Weight.roll(h, 0.02)
	var to: Vector3 = h["p"]
	check(Vector2(to.x - from.x, to.z - from.z).length() > 0.4 and to.y < from.y and (h["v"] as Vector3).length() < 0.01, "it falls, rolls off and comes to rest", "%s to %s" % [from, to])
	check(float(h["turn"]) > TAU, "turning as it goes")
	view.weight.kick(to + Vector3(0.3, 0, 0), 2.0, 1.0)
	check((h["v"] as Vector3).length() > 0.5, "a heavy blow near by sets it going again")
	view.weight.draw(view.people, 0.02)


func _hands() -> void:
	var u: CombatUnit = sim.living(0)[0]
	var was: float = u.lowest
	u.lowest = 1.0
	same(view._shakes(u), 0.0, "no shaking after an easy time")
	u.lowest = 0.2
	var foes: Array[CombatUnit] = sim.living(1)
	var at: Array = foes.map(func(f: CombatUnit) -> Vector2: return f.pos)
	for f: CombatUnit in foes:
		f.pos = u.pos + Vector2(3, 0)
	same(view._shakes(u), 0.0, "nor while somebody is still at them")
	for f: CombatUnit in foes:
		f.pos = u.pos + Vector2(40, 0)
	same(view._shakes(u), 1.0, "after a hard one, with nobody near, the hands shake")
	for i: int in foes.size():
		foes[i].pos = at[i]
	var b: LiveFigures.Body = view.people._bodies[u.uid]
	var hand: int = b.hand
	var still: Array[float] = []
	var shaken: Array[float] = []
	for list: Array in [[still, 1.0], [shaken, 0.2]]:
		u.lowest = list[1]
		for f: CombatUnit in foes:
			f.pos = u.pos + Vector2(40, 0)
		for i: int in 40:
			view._process(0.016)
		var before: Quaternion = b.bones.get_bone_pose_rotation(hand)
		for i: int in 20:
			view._process(0.016)
			var now: Quaternion = b.bones.get_bone_pose_rotation(hand)
			(list[0] as Array[float]).append(before.angle_to(now))
			before = now
	var sum: Callable = func(t: float, v: float) -> float: return t + v
	check(shaken.reduce(sum, 0.0) > still.reduce(sum, 0.0) + 0.3, "and it shows in the hand", "%.2f and %.2f radians in twenty pictures" % [still.reduce(sum, 0.0), shaken.reduce(sum, 0.0)])
	for i: int in foes.size():
		foes[i].pos = at[i]
	u.lowest = was


func _iron() -> void:
	var mail: Array[String] = ["body_mail", "head_helm", "main_spear"]
	check(Weight.on_iron(mail, "body", 5.0, 12.0), "mail that takes a fair part of a blow is iron")
	check(Weight.on_iron(mail, "head", 5.0, 12.0), "a helmet too")
	check(not Weight.on_iron(mail, "leg_r", 5.0, 12.0), "not where they wear none of it")
	check(not Weight.on_iron(mail, "body", 2.0, 40.0), "nor when the blow went through it all the same")
	check(not Weight.on_iron(["body_rags", "head_goblin"] as Array[String], "body", 5.0, 12.0), "a hide is not iron")
	sim._spawn("rimeguard", sim.living(0)[0].pos + Vector2(2, 0))
	var guard: CombatUnit = sim.units.back()
	view._process(0.02)
	var was: int = view.irons
	view._react({"t": "hit", "uid": guard.uid, "by": sim.living(0)[0].uid, "amount": 8, "crit": false, "part": "body", "from": Vector2.LEFT})
	same(view.irons, was + 1, "a blow on an armoured one rings")
	var goblin: CombatUnit = sim.living(1)[0]
	view._react({"t": "hit", "uid": goblin.uid, "by": sim.living(0)[0].uid, "amount": 8, "crit": false, "part": "body", "from": Vector2.LEFT})
	same(view.irons, was + 1, "one on flesh does not")


func _spine_lean(uid: int, frames: int) -> float:
	var b: LiveFigures.Body = view.people._bodies[uid]
	var sum: float = 0.0
	var head: int = b.bones.find_bone("Head")
	if head < 0:
		head = b.bones.find_bone("head")
	for i: int in frames:
		view._process(0.03)
		sum += (b.node.transform * view.people._between(b) * b.bones.get_bone_global_pose(head).origin).y - b.node.position.y
	return sum / frames


func _hurt_ones() -> void:
	var u: CombatUnit = sim.living(1)[0]
	view._hang.clear()
	view._frozen.clear()
	u.set_state("idle", true)
	u.hp = u.max_hp
	var whole: Dictionary = {}
	view._wounded(u, whole)
	check(not whole.has("hunch") and float(whole["tired"]) == 0.0, "a whole enemy stands as ever")
	_spine_lean(u.uid, 50)
	var upright: float = _spine_lean(u.uid, 60)
	u.hp = u.max_hp * 0.4
	var half: Dictionary = {}
	view._wounded(u, half)
	u.hp = u.max_hp * 0.15
	var nearly: Dictionary = {}
	view._wounded(u, nearly)
	check(float(half["hunch"]) > 0.0 and float(nearly["hunch"]) > float(half["hunch"]), "the worse they are, the further over they are")
	check((half["harm"] as Dictionary).size() == 1 and (nearly["harm"] as Dictionary).size() == 3, "a leg first, then an arm and the head")
	_spine_lean(u.uid, 50)
	var bent: float = _spine_lean(u.uid, 60)
	check(bent < upright - 0.05, "and it can be seen: the head is lower", "%.2f m and %.2f m" % [upright, bent])
	u.hp = u.max_hp
