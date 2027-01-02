extends TestCase
## Enemies who are somebody: the young one and those in front of it, the cook, what they took from the dead, the sneeze, the one that waves.

var s: GameSession
var sim: CombatSimulator


func title() -> String:
	return "Theirs: young, cook, worn, sneeze, rain, waves"


func run() -> void:
	_young()
	_cook()
	_worn()
	_waves()
	_small()
	_even()
	_more()
	finished = true


## Ours at (10, 5), theirs beside each other before them.
func _band(kinds: Array, seed_no: int = 31) -> Array[CombatUnit]:
	s = raid(seed_no)
	sim = s.raid
	for m: CombatUnit in sim.in_it(1):
		m.gone = true
	var out: Array[CombatUnit] = []
	var at: Vector2 = sim.in_it(0)[0].pos
	for i: int in kinds.size():
		var m: CombatUnit = sim._spawn(kinds[i], at + Vector2(1.2, 0.5 * i))
		m.band = 90
		out.append(m)
	sim.mind.erase("theirs")
	sim.mind.erase("lost")
	sim.mind.erase("waved")
	sim.events.clear()
	return out


func _until(what: Callable) -> int:
	for i: int in 400:
		sim.body_seed = i
		if what.call():
			return i
	return -1


const PLAIN: Dictionary = {"ambush": false, "goal": false}


func _first(band: Array[CombatUnit], what: String) -> CombatUnit:
	for i: int in 400:
		sim.body_seed = i
		sim.mind.erase("theirs")
		for m: CombatUnit in band:
			m.stagger = 0.0
		Theirs.arrived(sim, PLAIN, band)
		for m: CombatUnit in band:
			if Theirs.role(sim, m) == what:
				return m
	return null


func _young() -> void:
	var b: Array[CombatUnit] = _band(["goblin", "goblin", "goblin", "goblin"])
	var hp: float = b[3].max_hp
	var m: CombatUnit = _first(b, "young")
	check(m == b[3] and m.max_hp < hp, "now and then one of a band is half a child, and weaker")
	check(sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout"), "somebody says so")
	var u: CombatUnit = sim.in_it(0)[0]
	u.reach = 3.0
	var other: CombatUnit = null
	var times: int = 0
	for i: int in 200:
		sim.body_seed = 5000 + i
		var got: CombatUnit = Theirs.before(sim, u, m)
		if got != m:
			other = got
			times += 1
	check(other != null and times > 40 and times < 130, "another steps in front of it, not every time", str(times))
	check(Theirs.before(sim, u, b[0]) == b[0], "and for nobody else")
	m.dead = true
	Theirs.fell(sim, m)
	check(Theirs.power(sim, b[0]) > 1.0, "when it dies, the others hit harder")
	b = _band(["goblin", "goblin", "goblin"])
	m = _first(b, "young")
	b[0].dead = true
	b[1].dead = true
	Theirs.fell(sim, b[1])
	check(m.special_cd.has("leaving"), "and when nobody is left in front of it, it runs")


func _cook() -> void:
	var b: Array[CombatUnit] = _band(["goblin", "goblin", "goblin"])
	var m: CombatUnit = _first(b, "cook")
	check(m != null, "some bands have brought their cook")
	if m == null:
		return
	var at: CombatUnit = sim.in_it(0)[0]
	m.pos = at.pos + Vector2(3.5, 0)
	for x: CombatUnit in sim.in_it(0):
		x.dodge = 0.0
	m.stagger = 0.0
	m.cooldown = 0.0
	sim.events.clear()
	var threw: bool = Theirs.mind(sim, m, sim.in_it(0))
	check(threw and sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "pan"), "the cook throws what is at hand")
	m.cooldown = 0.0
	check(not Theirs.mind(sim, m, sim.in_it(0)), "and has to look for the next thing first")


func _worn() -> void:
	var b: Array[CombatUnit] = _band(["goblin", "goblin", "goblin"])
	sim.mind["lost"] = {"id": "gone_1", "dead": "Mara", "thing": "scarf"}
	var armor: float = b[0].armor
	Theirs.arrived(sim, PLAIN, b)
	check(Theirs.role(sim, b[0]) == "worn" and b[0].armor > armor, "one of them wears what was hers, and it holds")
	check(sim.events.any(func(e: Dictionary) -> bool: return str(e.get("text", "")).contains("Mara's scarf")), "somebody knows it again", str(sim.events))
	var r: Dictionary = {"survivors": [s.heroes[1].hero_id]}
	sim.outcome = "clear"
	Theirs.bring_home(s, r)
	check(not r.has("worn"), "left on them, it stays there")
	b[0].dead = true
	var was: float = s.heroes[0].composure
	Theirs.bring_home(s, r)
	check(r.has("worn") and not str(r["worn"]["text"]).contains("{") and s.heroes[0].composure >= was, "taken back, it comes home", str(r.get("worn", "")))
	check((s.hearth["brought_back"] as Array).has("gone_1"), "once for each of the dead")
	s.raid.mind.erase("lost")
	s.memorial.fallen.append(s.memorial.fallen[0].duplicate() if not s.memorial.fallen.is_empty() else {"id": "x1", "name": "Ren Moll", "floor": 2, "day": s.clock.day(), "way": ""})
	var some: int = 0
	for i: int in 60:
		s.cursors["RAID"] = 100 + i
		s.raid.mind.erase("lost")
		Theirs.lay(s, "")
		some += int(s.raid.mind.has("lost"))
	check(some > 5 and some < 35, "in some fights after a death, not in each", str(some))


func _waves() -> void:
	var b: Array[CombatUnit] = _band(["goblin"])
	var m: CombatUnit = _first(b, "waves")
	check(m != null, "there is one who waves")
	if m == null:
		return
	sim.in_it(0)[0].pos = m.pos + Vector2(-3.0, 0)
	check(Theirs.mind(sim, m, sim.in_it(0)) and m.special_cd.has("leaving"), "it waves, and it is gone")
	sim.outcome = "clear"
	var r: Dictionary = {"survivors": [s.heroes[1].hero_id]}
	Theirs.bring_home(s, r)
	same(int(s.hearth["waved"]), 1, "the house remembers on which floor")
	b = _band(["goblin"])
	sim.mind["waved"] = 1
	sim.bp.floor_number = 4
	Theirs.arrived(sim, PLAIN, b)
	same(Theirs.role(sim, b[0]), "again", "three floors further up it is the same one")
	sim.in_it(0)[0].pos = b[0].pos + Vector2(-3.0, 0)
	Theirs.mind(sim, b[0], sim.in_it(0))
	sim.outcome = "clear"
	var gold: int = s.citadel.gold
	Theirs.bring_home(s, r)
	check(s.citadel.gold > gold and r.has("worn"), "and it leaves something behind")


func _small() -> void:
	_band(["goblin"])
	check(_until(func() -> bool: return Theirs.sneezes(sim)) >= 0, "an ambush sometimes gives itself away")
	var b: Array[CombatUnit] = _band(["slinger"])
	var dry: float = Theirs.power(sim, b[0])
	for w: String in Wild.table()["weather"]:
		if bool((Wild.table()["weather"][w] as Dictionary).get("wet", false)):
			sim.bp.weather = w
	check(Theirs.power(sim, b[0]) < dry, "a wet string does not throw as far")
	var kept: CombatSimulator = sim
	kept.mind["theirs"] = {str(b[0].uid): "cook"}
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(Theirs.role(back.raid, back.raid.unit(b[0].uid)), "cook", "who is who is saved with the fight")


## With and without, on the same seeds: a little spice, and no other difficulty.
func _even() -> void:
	var left: Dictionary = {true: 0.0, false: 0.0}
	var home: Dictionary = {true: 0, false: 0}
	for how: bool in [true, false]:
		Theirs.on = how
		for n: int in 8:
			var a: GameSession = raid(600 + n, 2)
			for i: int in 9000:
				if a.raid.outcome != "":
					break
				a.raid.tick()
			home[how] += int(a.raid.outcome == "clear")
			for u: CombatUnit in a.raid.units:
				if u.team == 0:
					left[how] += maxf(0.0, u.ratio()) if not u.dead else 0.0
	Theirs.on = true
	print("    with %d won, %.1f left; without %d won, %.1f left" % [home[true], left[true], home[false], left[false]])
	check(absi(home[true] - home[false]) <= 2, "it makes no other floor of it")


func _more() -> void:
	# the one nobody believes
	var band: Array[CombatUnit] = []
	var seen: bool = false
	for i: int in 200:
		band = _band(["goblin", "goblin", "goblin"], 31)
		sim.body_seed = 5000 + i
		for a: CombatUnit in sim.in_it(0):
			a.hero.trauma = ""
		sim.events.clear()
		Theirs.arrived(sim, {}, band)
		if sim.events.any(func(e: Dictionary) -> bool: return e["t"] == "points"):
			seen = true
			break
	check(seen and band[0].stagger <= 0.0 and band[1].stagger > 1.0 and band[2].stagger > 1.0, "one of them points at us and the others do not listen")
	# the same fear
	seen = false
	for i: int in 200:
		band = _band(["goblin", "goblin", "goblin"], 31)
		sim.body_seed = 6000 + i
		sim.in_it(0)[0].hero.trauma = "Deserter"
		Theirs.arrived(sim, {}, band)
		if Theirs.role(sim, band[2]) == "fears":
			seen = true
			break
	check(seen, "one of them is afraid of what one of ours is afraid of")
	var ours: CombatUnit = sim.in_it(0)[0]
	band[2].pos = ours.pos + Vector2(2, 0)
	check(Theirs.mind(sim, band[2], sim.in_it(0)) and ours.stagger > 0.0 and band[2].stagger > 0.0, "they see it in each other, and neither strikes first")
	check(not Theirs.mind(sim, band[2], sim.in_it(0)), "once")
	band[0].dead = true
	Theirs.fell(sim, band[0])
	check(band[2].special_cd.has("leaving"), "and that one is the first to run")
	# strokes beside the door
	s = raid(77)
	s.hearth["doors"] = {str(s.raid.bp.floor_number): 4}
	Theirs.lay(s, "")
	s.raid.time = 3.0
	s.raid.events.clear()
	Theirs.tick(s.raid)
	check(s.raid.events.any(func(e: Dictionary) -> bool: return e["t"] == "callout" and str(e["text"]).contains("4")), "somebody finds the strokes by the door and counts them")
	s.raid.events.clear()
	Theirs.tick(s.raid)
	check(s.raid.events.is_empty(), "and says so once")
	# two friends and one sentence
	var sim2: CombatSimulator = s.raid
	var a: CombatUnit = sim2.in_it(0)[0]
	var b: CombatUnit = sim2.in_it(0)[1]
	s.bonds.bind(a.hero, b.hero, "bonded", "t", "t")
	b.pos = a.pos + Vector2(1, 0)
	var said: Array = []
	for i: int in 400:
		sim2.time = 8.0 + i
		sim2.events.clear()
		Halves.tick(sim2)
		for e: Dictionary in sim2.events:
			said.append([e["uid"], e["text"]])
		if said.size() >= 2:
			break
	check(said.size() == 2 and said[0][0] != said[1][0] and said[1][1].contains("..."), "one begins a sentence and a friend ends it", str(said))
