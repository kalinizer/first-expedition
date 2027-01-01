extends TestCase
## A blow lands somewhere, and what somebody brings home is where they were hurt.


func title() -> String:
	return "Where a blow lands"


func run() -> void:
	_places()
	_fights()
	_wounds()
	_gives()
	_worst_only()
	finished = true


func _unit(raid: CombatSimulator, team: int) -> CombatUnit:
	for u: CombatUnit in raid.units:
		if u.team == team:
			return u
	return null


func _spread(raid: CombatSimulator, by: CombatUnit, t: CombatUnit, n: int = 4000) -> Dictionary:
	var out: Dictionary = {}
	var was: int = raid.ticks
	for i: int in n:
		raid.ticks = i
		var part: String = Anatomy.struck(raid, by, t)
		out[part] = float(out.get(part, 0.0)) + 1.0 / n
	raid.ticks = was
	return out


func _places() -> void:
	var tab: Dictionary = Anatomy.table()
	var wrong: Array[String] = []
	for w: String in Tables.table("heroes")["weapons"]:
		if not (tab["aims"] as Dictionary).has(w):
			wrong.append(w)
	for k: String in Tables.table("floors_1_20")["monsters"]:
		if not (tab["aims"] as Dictionary).has(Wounds.harm_of(k)):
			wrong.append(k)
	for k: String in Tables.table("floors_1_20")["scavenged"]:
		if not (tab["aims"] as Dictionary).has(Tables.table("floors_1_20")["scavenged"][k]["kind"]):
			wrong.append(k)
	check(wrong.is_empty(), "every weapon and every monster strikes somewhere", str(wrong))
	var raid: CombatSimulator = TestCase.raid(311, 2).raid
	var h: CombatUnit = _unit(raid, 0)
	var m: CombatUnit = _unit(raid, 1)
	if m == null:
		raid._spawn_due_waves()
		m = _unit(raid, 1)
	h.pos = Vector2(5.0, 5.0)
	h.facing = Vector2.RIGHT             # the picture is seen from the south, so their right hand is towards us
	m.pos = Vector2(5.0, 6.0)
	m.facing = Vector2.UP
	var right: Dictionary = _spread(raid, m, h)
	m.pos = Vector2(5.0, 4.0)
	var left: Dictionary = _spread(raid, m, h)
	check(right["arm_r"] > right["arm_l"] * 1.8 and left["arm_l"] > left["arm_r"] * 1.8, "a blow from one side mostly finds that side", "%s %s" % [right, left])
	m.pos = Vector2(4.0, 5.0)
	var back: Dictionary = _spread(raid, m, h)
	check(back["body"] > left["body"], "from behind it is the back", str(back))
	m.kind = "driftworm"
	same(_spread(raid, h, m, 300).keys(), ["body"], "a worm is all body")
	var bites: Dictionary = {}
	m.kind = "warg"
	bites = _spread(raid, m, h)
	check(float(bites["leg_r"]) + float(bites["leg_l"]) > float(bites.get("head", 0.0)) * 5.0, "a warg goes for the legs", str(bites))


func _fights() -> void:
	var lost: Array[String] = []
	var sums: bool = true
	var hurt: int = 0
	var stopped: int = 0
	for seed_value: int in [41, 42, 43]:
		var raid: CombatSimulator = TestCase.raid(seed_value, 3).raid
		var half: CombatSimulator = null
		var seen_hit: Dictionary = {}
		while raid.outcome == "" and raid.ticks < 6000:
			raid.tick()
			for e: Dictionary in raid.events:
				if e["t"] == "block":
					stopped += 1
					if raid.unit(int(e["uid"])).parts.has("arm_l") and not seen_hit.has(e["uid"]):
						lost.append("a stopped blow hurt the arm")
				if e["t"] == "hurt" and e["part"] == "arm_l" and not raid.events.any(func(o: Dictionary) -> bool: return o["t"] == "block" and o["uid"] == e["uid"]):
					seen_hit[e["uid"]] = true
				if e["t"] in ["hit", "hurt", "block"]:
					hurt += 1
					if not (Anatomy.table()["order"] as Array).has(e.get("part", "")) or absf((e["from"] as Vector2).length() - 1.0) > 0.01 or not e.has("by"):
						lost.append(str(e))
		for u: CombatUnit in raid.units:
			for p: String in u.parts:
				sums = sums and float(u.parts[p]) > 0.0
		half = raid
		var d: Dictionary = half.to_dict()
		check(d["body_seed"] == raid.body_seed and (d["units"] as Array).any(func(u: Dictionary) -> bool: return not (u["parts"] as Dictionary).is_empty()), "seed %d: what each part took is saved with the fight" % seed_value)
	check(hurt > 50 and lost.is_empty(), "every blow says where, from where and by whom", "%d %s" % [hurt, lost.slice(0, 3)])
	check(sums, "and adds up")
	check(stopped > 0, "%d blows were stopped, and hurt no arm" % stopped)


func _wounds() -> void:
	var s: GameSession = account(312)
	var met: Array[Dictionary] = [{"kind": "blow", "by": "Goblin"}]
	var wrong: Array[String] = []
	for kind: String in ["goblin", "raider", "slinger", "warg"]:
		for part: String in ["head", "body", "arm_r", "arm_l", "leg_r", "leg_l"]:
			for i: int in 20:
				var id: String = Wounds.roll(s.heroes[1], 0.1, met, DeterministicStream.derive(5, "RAID", i), kind, part)["id"]
				if Wounds.row(id)["part"] != part.get_slice("_", 0) or part == "arm_l" and id in ["maimed_arm", "broken_arm"] or part == "arm_r" and id == "crippled_off_arm":
					wrong.append("%s %s %s" % [kind, part, id])
	check(wrong.is_empty(), "a wound is where they were hurt", str(wrong.slice(0, 5)))
	var a: DeterministicStream = DeterministicStream.derive(5, "RAID", 1)
	var b: DeterministicStream = DeterministicStream.derive(5, "RAID", 1)
	Wounds.roll(s.heroes[1], 0.1, met, a)
	Wounds.roll(s.heroes[1], 0.1, met, b, "warg", "leg_l")
	same(a.state, b.state, "and it takes the same luck as before")
	same(Anatomy.worst({}), "", "no blows, no place")
	same(Anatomy.worst({"leg_l": 0.2, "head": 0.1}), "leg_l", "the part that took the most")
	check(Wounds.roll(s.heroes[1], 0.1, met, a, "", "").has("id"), "a fight saved by an older build still leaves a wound")


func _gives() -> void:
	var raid: CombatSimulator = TestCase.raid(313, 2).raid
	raid._spawn_due_waves()
	var h: CombatUnit = _unit(raid, 0)
	var m: CombatUnit = _unit(raid, 1)
	var was: Array[float] = [h.power, h.speed, h.dodge]
	var luck: int = raid.rng.state
	raid.events.clear()
	h.parts = {"arm_r": 0.1, "body": 0.9}
	Anatomy.gives(raid, h, "arm_r", m)
	Anatomy.gives(raid, h, "body", m)
	check(h.gave.is_empty() and raid.events.is_empty(), "a scratch changes nothing, and a body has nothing to hang")
	h.parts = {"arm_r": 0.5, "arm_l": 0.5, "head": 0.5, "leg_r": 0.5, "leg_l": 0.5}
	Anatomy.gives(raid, h, "arm_r", m)
	Anatomy.gives(raid, h, "arm_r", m)
	check(h.power < was[0] and h.power > was[0] * 0.8 and raid.events.size() == 1, "an arm that took too much hangs, once")
	check(raid.events[0]["by"] == m.uid and raid.events[0]["says"] != "", "it says so, and who did it")
	Anatomy.gives(raid, h, "head", m)
	Anatomy.gives(raid, h, "arm_l", m)
	Anatomy.gives(raid, h, "leg_r", m)
	same(h.gave.keys(), ["arm_r", "head"], "no more than two parts, and one that keeps blows off")
	same(raid.rng.state, luck, "none of it takes any luck")
	var back: CombatUnit = CombatUnit.from_dict(h.to_dict(), {h.hero.hero_id: h.hero})
	same(back.gave, h.gave, "a saved fight remembers it")
	var low: float = h.power
	raid._refresh(h)
	near(h.power, low, "picking up another weapon does not mend an arm", 0.001)
	Anatomy.bound(raid, h)
	near(h.power, was[0], "a bound arm holds again", 0.001)
	near(h.dodge, was[2], "and the head is clear", 0.001)
	Anatomy.gives(raid, h, "arm_r", m)
	check(h.gave.is_empty(), "and it does not give a second time")
	# Bound once, and then the leg goes: it can be bound as well, but only the first time gives health back
	h.bound = SquadMind.BIND_TIME
	Anatomy.gives(raid, h, "leg_r", m)
	check(h.gave.has("leg_r") and h.speed < was[1], "another part can still give")
	h.hp = h.max_hp * 0.4
	var foes: Array[CombatUnit] = [m]
	m.pos = h.pos + Vector2(6, 0)
	var steps: int = 0
	while SquadMind._bind(raid, h, foes, 0.1) and steps < 100:
		steps += 1
	check(steps > 20 and steps < 30 and h.gave.is_empty(), "and that is bound too, in the same time (%d steps)" % steps)
	near(h.speed, was[1], "the leg carries again", 0.001)
	near(h.hp, h.max_hp * 0.4, "without more health", 0.001)
	m.boss = true
	m.parts = {"arm_r": 0.9}
	Anatomy.gives(raid, m, "arm_r", h)
	check(m.gave.is_empty(), "a boss has parts of his own")
	var old: Dictionary = h.to_dict()
	old.erase("gave")
	old.erase("bound_up")
	check(CombatUnit.from_dict(old, {h.hero.hero_id: h.hero}).gave.is_empty(), "a fight saved by an older build goes on")
	var d: Dictionary = raid.to_dict()
	check(raid.gives and CombatSimulator.from_dict(d.duplicate(true), raid.bp, {h.hero.hero_id: h.hero}, raid.bonds, raid.difficulty).gives, "a fight keeps its rules when it is saved")
	d.erase("gives")
	check(not CombatSimulator.from_dict(d, raid.bp, {h.hero.hero_id: h.hero}, raid.bonds, raid.difficulty).gives, "and one begun in an older build ends by its own")
	var n: int = 0
	for seed_value: int in [41, 42, 43]:
		var r: CombatSimulator = TestCase.raid(seed_value, 3).raid
		while r.outcome == "" and r.ticks < 6000:
			r.tick()
			for e: Dictionary in r.events:
				n += int(e["t"] == "gives")
	check(n > 0, "it happens in real fights: %d times in three" % n)


func _worst_only() -> void:
	var h: HeroData = account(314).heroes[0]
	var clean: float = h.effect("power")
	h.add_injury("maimed_arm", Wounds.GRAVE)
	var one: float = h.effect("power")
	h.add_injury("broken_arm", Wounds.GRAVE)
	near(h.effect("power"), one, "two wounds on one arm cost what the worse one costs", 0.0001)
	h.add_injury("crippled_off_arm", Wounds.GRAVE)
	check(h.effect("power") < one and one < clean, "the other arm is another matter")
