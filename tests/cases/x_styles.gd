extends TestCase
## What a way of fighting does besides hurting: core/combat/Styles.gd, data/styles.json.

var sim: CombatSimulator


func title() -> String:
	return "Ways of fighting: a throw throws, a sweep fells, two blades catch one, and nobody's luck is moved by it"


func run() -> void:
	_words()
	_push()
	_trip()
	_cross()
	_third()
	_sides()
	_kick()
	_looks()
	_rest()
	_thrown()
	_worth()
	finished = true


func _fight(n: int = 91) -> void:
	sim = raid(n).raid
	for i: int in 40:
		if not sim.living(1).is_empty():
			break
		sim.tick()
	sim.events.clear()
	for u: CombatUnit in sim.units:
		u.special_cd.clear()
		u.stagger = 0.0


func _pair(kind: String) -> Array[CombatUnit]:
	_fight()
	var h: CombatUnit = sim.living(0)[0]
	var m: CombatUnit = sim.living(1)[0]
	h.hero.weapon["kind"] = kind
	h.style = "melee"
	h.scavenged = ""
	m.style = "melee"
	m.boss = false
	m.elite = ""
	h.pos = sim.bp.size * 0.5
	m.pos = h.pos + Vector2(1.2, 0)
	h.facing = Vector2.RIGHT
	return [h, m]


func _has(t: String) -> bool:
	return sim.events.any(func(e: Dictionary) -> bool: return e["t"] == t)


func _until(chance: Callable) -> bool:
	for i: int in 3000:
		sim.body_seed = i
		if chance.call():
			return true
	return false


func _words() -> void:
	var known: Array = []
	for w: String in ["quick", "slow"]:
		known.append_array(Strings.table()[w]["blows"])
	var all: String = JSON.stringify(Strings.table())
	for b: String in Styles.table()["blows"]:
		check(all.contains('"%s"' % b), "%s is a blow somebody strikes" % b)


func _push() -> void:
	var p: Array[CombatUnit] = _pair("fists")
	p[0].blow = "throw"
	var was: Vector2 = p[1].pos
	var luck: int = sim.rng.state
	Styles.landed(sim, p[0], p[1])
	check(p[1].pos.distance_to(was) > 0.5 and p[1].pos.x > was.x and _has("pushed"), "whoever is thrown lands further off", str(p[1].pos - was))
	same(sim.rng.state, luck, "without using anybody's luck")
	was = p[1].pos
	Styles.landed(sim, p[0], p[1])
	same(p[1].pos, was, "but is not juggled")
	p[1].special_cd.clear()
	p[1].boss = true
	Styles.landed(sim, p[0], p[1])
	same(p[1].pos, was, "and nobody throws a boss")
	p[1].boss = false
	p[1].pos = Vector2(sim.bp.size.x - 0.9, p[0].pos.y)
	Styles.push(sim, p[0], p[1], 5.0)
	check(p[1].pos.x <= sim.bp.size.x - 0.7, "nor anybody off the edge of the world")


func _trip() -> void:
	var p: Array[CombatUnit] = _pair("spear")
	p[0].blow = "pole_sweep"
	p[1].windup = 0.5
	check(_until(func() -> bool: Styles.landed(sim, p[0], p[1]); return p[1].stagger > 0.0), "a sweep can take the feet away")
	check(p[1].windup < 0.0 and _has("tripped"), "and with them the blow that was coming")


func _cross() -> void:
	var p: Array[CombatUnit] = _pair("twin")
	var hp: float = p[0].hp
	check(_until(func() -> bool: return Styles.catches(sim, p[0], p[1], false)), "two blades can catch one")
	check(p[0].hp == hp and float(p[1].special_cd["open"]) > 0.0, "nothing of it is left, and whoever swung stands open")
	check(not _until(func() -> bool: return Styles.catches(sim, p[0], p[1], false)), "not twice in a row")
	p[0].special_cd.clear()
	check(not _until(func() -> bool: return Styles.catches(sim, p[0], p[1], true)), "and never the hammer of a lord")
	p[0].facing = Vector2.LEFT
	check(not _until(func() -> bool: return Styles.catches(sim, p[0], p[1], false)), "nor what comes from behind")
	p = _pair("sword")
	check(not _until(func() -> bool: return Styles.catches(sim, p[0], p[1], false)), "and it takes two blades")


func _third() -> void:
	var p: Array[CombatUnit] = _pair("sword")
	check(not _until(func() -> bool: return Styles.sees_third(sim, p[0], p[1], false)) or p[0].hero.skill_level(p[0].hero.main_skill()) >= 8, "somebody new to it does not count blows")
	p[0].hero.skill_proficiencies[p[0].hero.main_skill()] = 9999999
	check(p[0].hero.skill_level(p[0].hero.main_skill()) >= 8, "the test made a master", str(p[0].hero.skill_level(p[0].hero.main_skill())))
	sim.mind.erase("counted")
	var when: Array = []
	for i: int in 60:
		sim.body_seed = i
		if Styles.sees_third(sim, p[0], p[1], false):
			when.append(i % 3)
	check(when.size() > 5 and when.all(func(n: int) -> bool: return n == 2), "a master is gone on the third, and only on the third", str(when))


func _sides() -> void:
	_fight()
	var us: Array[CombatUnit] = sim.living(0)
	var by: CombatUnit = sim.living(1)[0]
	by.style = "melee"
	for u: CombatUnit in us:
		u.pos = Vector2(2, 2)
		u.panic = 0.0
		u.winded = false
	us[0].pos = sim.bp.size * 0.5
	us[1].pos = us[0].pos + Vector2(0, 1.2)
	us[0].facing = Vector2.LEFT
	by.pos = us[0].pos + Vector2(1.2, 0)
	us[0].hero.weapon["kind"] = "spear"
	us[1].hero.weapon["kind"] = "spear"
	check(Styles.covered(sim, us[0], by) < 1.0, "who fights as they do looks after the side they do not see")
	us[1].hero.weapon["kind"] = "axe"
	same(Styles.covered(sim, us[0], by), 1.0, "who fights otherwise does not know where it is")
	for i: int in range(2, us.size()):
		us[i].gone = true
	while sim.in_it(1).size() < 3:
		sim._spawn("goblin", by.pos + Vector2(1, sim.in_it(1).size()))
	check(Styles.covered(sim, us[0], by) < 1.0 and _has("backs"), "the last two turn so that nobody is behind them")


func _kick() -> void:
	var p: Array[CombatUnit] = _pair("sword")
	var was: Vector2 = p[1].pos
	check(_until(func() -> bool: p[0].special_cd.erase("stuck"); Mishaps.sticks(sim, p[0], p[1]); return _has("kicked")), "a blade caught in a shield can be kicked free")
	check(p[1].pos.x > was.x and float(p[0].special_cd["stuck"]) < 0.2, "and the shield goes back a step")


## It goes by what they carry and how they strike. What they wear is never asked.
func _looks() -> void:
	check(not FileAccess.get_file_as_string("res://core/combat/Styles.gd").contains(".visual"), "no rule here looks at clothes")


## The same fights with it and without: it shows, and it does not decide.
func _worth() -> void:
	var won: Array = [0, 0]
	var left: Array = [0.0, 0.0]
	var seen: Dictionary = {}
	for way: int in 2:
		Styles.on = way == 1
		for n: int in 10:
			var s: CombatSimulator = raid(300 + n).raid
			for i: int in 20 * 240:
				s.tick()
				for e: Dictionary in s.events:
					if str(e["t"]) in ["pushed", "tripped", "crossed", "backs", "kicked"]:
						seen[e["t"]] = int(seen.get(e["t"], 0)) + 1
				s.events.clear()
				if s.outcome != "":
					break
			won[way] += int(s.outcome != "wipe")
			for u: CombatUnit in s.units:
				if u.team == 0:
					left[way] += maxf(0.0, u.ratio()) if not u.dead else 0.0
	Styles.on = true
	print("  with styles: ", seen, " came home ", won, " health left ", left)
	check(not seen.is_empty(), "it is seen in ordinary fights")
	check(absi(won[1] - won[0]) <= 3, "and does not turn the game over", str(won))


func _rest() -> void:
	var p: Array[CombatUnit] = _pair("dagger")
	Styles.surprised(sim)
	check(Styles.worth(sim, p[0], p[1]) > 1.3 and is_equal_approx(Styles.worth(sim, p[0], p[1]), 1.0), "out of an ambush the first cut comes with the drawing, and only the first")
	p = _pair("staff")
	p[1].special_cd["felled"] = 1.0
	p[0].hero.personality_traits.assign(["Patient"])
	check(is_equal_approx(Styles.worth(sim, p[0], p[1]), 1.0), "most do not use it that somebody lies there")
	p = _pair("spear")
	p[1].special_cd["felled"] = 1.0
	p[0].hero.personality_traits.assign(["Vengeful"])
	var other: CombatUnit = sim.living(0)[1]
	other.hero.weapon["kind"] = "spear"
	other.pos = p[0].pos + Vector2(1, 0)
	var was: float = other.hero.composure
	check(Styles.worth(sim, p[0], p[1]) > 1.0 and other.hero.composure < was, "somebody does, and one of the same school has seen it")
	p = _pair("sword")
	sim.grudge = {"uid": p[1].uid}
	p[0].tempo = 1.3
	check(_until(func() -> bool: return Styles.steps_back(sim, p[0], p[1])), "one who has met us before knows the longest blow")
	sim.grudge = {}
	check(not _until(func() -> bool: return Styles.steps_back(sim, p[0], p[1])), "and nobody else does")
	p = _pair("spear")
	sim._refresh(p[0])
	var power: float = p[0].power
	p[0].hero.equipped_weapon_durability = 0.0
	sim._refresh(p[0])
	var shaft: float = p[0].power
	var far: float = p[0].reach
	p[0].hero.weapon["kind"] = "sword"
	sim._refresh(p[0])
	check(p[0].power < shaft and p[0].reach < far and shaft < power, "a broken spear is a staff: more than bare hands, less than a spear", "%.1f %.1f %.1f" % [p[0].power, shaft, power])
	p = _pair("sword")
	p[1].elite = "brute"
	for i: int in 3:
		var a: CombatUnit = sim.living(0)[i]
		a.target = p[1].uid
		a.pos = p[1].pos + Vector2(1.2, 0.3 * i)
		a.stagger = 0.0
		a.panic = 0.0
		a.winded = false
		a.hero.artisan_aptitudes["tactics"] = 60
		a.special_cd.clear()
	var beat: Array = range(6).map(func(_i: int) -> bool: return Styles.worth(sim, p[0], p[1]) > 1.0)
	same(beat, [false, false, true, false, false, true], "counted aloud, every third one falls with all the weight")
	sim.mind.erase("breaths")
	for i: int in range(2, sim.living(0).size()):
		sim.living(0)[-1].dead = true
	for a: CombatUnit in sim.living(0):
		a.hero.weapon["kind"] = "sword"
		a.pos = p[1].pos + Vector2(4, 0)
	for m: CombatUnit in sim.living(1):
		if m != p[1]:
			m.gone = true
	Styles.salute(sim)
	check(sim.mind.has("saluted") and p[1].cooldown >= 1.0 and sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "salutes"), "the last two of a school salute, and he lets them", str([sim.living(0).size(), sim.living(1).size()]))


func _thrown() -> void:
	var p: Array[CombatUnit] = _pair("twin")
	var h: CombatUnit = p[0]
	var m: CombatUnit = p[1]
	m.pos = h.pos + Vector2(4.0, 0)
	h.cooldown = 0.0
	var hp: float = m.hp
	check(_until(func() -> bool:
		h.special_cd.erase("threw_one")
		return Styles.throws(sim, h, m, 4.0)), "now and then the second blade goes ahead")
	check(m.hp < hp and h.special_cd.has("one_blade") and _has("blade_thrown"), "it hits, and there is one blade left")
	check(not Styles.throws(sim, h, m, 4.0), "and it is thrown once")
	check(Styles.worth(sim, h, m) < 1.0 and not ArenaView._layers(h).any(func(l: String) -> bool: return l.begins_with("off_")), "one hand is worth less, and it is seen to be empty")
	var b: Array = sim.mind["blades"][str(h.uid)]
	h.pos = Vector2(b[0], b[1]) + Vector2(3, 0)
	sim.quiet = 0.0
	sim.time = 5.0
	Styles.fetches(sim)
	check(h.special_cd.has("one_blade"), "from further off it stays where it is")
	h.pos = Vector2(b[0], b[1])
	h.windup = -1.0
	Styles.fetches(sim)
	check(not h.special_cd.has("one_blade") and (sim.mind["blades"] as Dictionary).is_empty(), "whoever comes past picks it up")
