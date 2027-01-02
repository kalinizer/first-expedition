extends TestCase
## Attachment and loss: what people carry, from the Tower to the courtyard and back.


func title() -> String:
	return "Depth: aiming, patrols, grief, memories, feuds, work, company, duels, classes, evacuation"


func run() -> void:
	_aim()
	_patrols()
	_grief()
	_memories()
	_feuds()
	_work()
	_company()
	_duels()
	_classes()
	_evacuation()
	_antidote()
	_saves()
	_fortnight()
	finished = true


## A squad of five nobody has any history with, whatever the seed rolled.
static func blank(seed_value: int) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	s.bonds.ties.clear()
	for h: HeroData in s.heroes:
		h.personality_traits.assign(["Cautious"])
		h.composure = 50.0
		h.sanity = 80.0
		h.fatigue = 0.0
	return s


static func go(s: GameSession, floor_num: int = 1) -> CombatSimulator:
	s.start_expedition(floor_num, ids(s), s.heroes[0].hero_id)
	return s.raid


## A finished fight that went as told, without playing it.
static func won(s: GameSession, floor_num: int = 1) -> Dictionary:
	var sim: CombatSimulator = go(s, floor_num)
	sim.outcome = "clear"
	return s.finish_expedition()["report"]


static func run_out(s: GameSession) -> void:
	var guard: int = 0
	while s.raid.outcome == "" and guard < 30000:
		s.raid.tick()
		guard += 1
	s.finish_expedition()


func _aim() -> void:
	var s: GameSession = blank(11)
	var sim: CombatSimulator = go(s)
	same(sim.begin_aim(), "", "an arrow can be begun with full energy")
	check(sim.ctl.slowmo, "and time slows")
	for i: int in 600:
		if not sim.ctl.slowmo:
			break
		sim.tick()
	check(not sim.ctl.slowmo and sim.ctl.ce >= 25.0 and sim.ctl.ce < 25.5, "slow-mo stops at the price of the arrow", str(sim.ctl.ce))
	sim.ctl.ce = sim.ctl.reserve + 25.0
	sim.ctl.stop_slowmo()
	for start: float in [31.0, 40.0, 55.0]:
		sim.ctl.ce = start
		sim.begin_aim()
		for i: int in 600:
			sim.tick()
			if not sim.ctl.slowmo:
				break
		sim.ctl.stop_slowmo()
		check(sim.issue_tactical_arrow(sim.living(0)[0].pos, Vector2(3, 3))["ok"], "aimed from %d energy, it can still be sent" % int(start))
	sim.ctl.ce = 27.0
	check(sim.begin_aim() == "" and not sim.ctl.slowmo and sim.ctl.ce == 27.0, "too little to spare: aim at full speed, pay nothing for it")
	sim.ctl.ce = 24.0
	check(sim.begin_aim() != "", "no arrow, no aim, and it says why", sim.begin_aim())
	sim.ctl.tactics_level = 5
	sim.ctl.ce = 100.0
	sim.begin_aim()
	for i: int in 900:
		sim.tick()
		if not sim.ctl.slowmo:
			break
	near(sim.ctl.ce, 19.0, "the best Tactical Post lowers the floor to 19", 0.5)
	sim.unit(0).hero.is_anomaly = true
	sim.ctl.ce = 0.0
	sim.ctl.relay_cd = 0.0
	check(sim.begin_aim() == "" and sim.issue_tactical_arrow(sim.unit(0).pos, Vector2(3, 3))["ok"], "the Anomaly's relay can be aimed with nothing")
	sim.ctl.ce = 30.0
	sim.ctl.start_slowmo()
	for i: int in 600:
		sim.tick()
		if not sim.ctl.slowmo:
			break
	check(not sim.ctl.slowmo and sim.ctl.ce == 0.0, "the shop's slow-mo still spends to the last drop")


func _patrols() -> void:
	var s: GameSession = blank(21)
	won(s)
	s.clock.hours = 24 * 3 + 7
	var seen: Array = []
	var gold: Array = []
	var renown: Array = []
	var xp: Array = []
	for i: int in 4:
		for h: HeroData in s.heroes:
			h.stress = 10.0
		s.decision = {}
		seen.append(s.patrol_percent())
		var was: int = s.renown
		var r: Dictionary = won(s)
		gold.append(r["gains"]["gold"])
		xp.append(r["rows"][0]["xp"])
		renown.append(s.renown - was)
	same(seen, [100, 50, 25, 25], "each patrol of one day says what it will pay")
	check(gold[1] == roundi(gold[0] * 0.5) and gold[2] == roundi(gold[0] * 0.25) and gold[3] == gold[2], "gold follows", str(gold))
	check(xp[1] < xp[0] and xp[2] < xp[1] and xp[3] == xp[2], "so does experience", str(xp))
	same(renown, [15, 0, 0, 0], "renown for the first only")
	var copy: GameSession = GameSession.from_dict(s.to_dict())
	same(copy.patrol_percent(), 25, "and it is saved")
	s.clock.hours += 24
	same(s.patrol_percent(), 100, "a new day pays in full")
	var old: Dictionary = s.to_dict()
	old.erase("patrol_day")
	old.erase("patrols_today")
	same(GameSession.from_dict(old).patrol_percent(), 100, "a save from before has patrolled nothing")


## Loses one person the way a fight would, to the given squad-mate's eyes or not.
static func lose(s: GameSession, dead: HeroData) -> void:
	Grief.spread(s, dead)
	s._remove(dead)
	s.bonds.forget(dead.hero_id)


func _grief() -> void:
	var s: GameSession = blank(31)
	s.summon("normal")
	var dead: HeroData = s.heroes[5]
	var shaken: HeroData = s.heroes[0]
	var angry: HeroData = s.heroes[1]
	var steady: HeroData = s.heroes[2]
	var stranger: HeroData = s.heroes[3]
	angry.personality_traits.assign(["Reckless"])
	steady.personality_traits.assign(["Stoic"])
	stranger.home_dimension_id = -5
	for h: HeroData in [shaken, angry, steady]:
		s.bonds.bind(h, dead, "bonded", "Friends", "")
	var name: String = dead.given_name()
	lose(s, dead)
	same(s.reasons(shaken.hero_id), ["Grieving %s: slower to obey, more afraid" % name] as Array[String], "most take it in fear and slow obedience")
	same(s.reasons(angry.hero_id), ["Grieving %s: slower to obey, steadier, hits harder, goes for the worst enemy" % name] as Array[String], "the Reckless turn angry")
	same(s.reasons(steady.hero_id), ["Grieving %s: steadier" % name] as Array[String], "the Stoic hold steady")
	same(s.reasons(stranger.hero_id), [] as Array[String], "a stranger fights as before")
	var fresh: float = Bearing.sway(s, shaken, [], 0)["fear"]
	s.mourning[shaken.hero_id] = 12
	var later: float = Bearing.sway(s, shaken, [], 0)["fear"]
	check(later > 0.0 and later < fresh, "it fades with the mourning", "%s then %s" % [fresh, later])
	var sim: CombatSimulator = go(s)
	var a: CombatUnit = sim.unit(1)
	var power: float = a.power
	a.sway = {}
	sim._refresh(a)
	near(power / a.power, 1.0 + 0.15 * Bearing.grief(s, angry)["strength"], "anger is real power in the fight", 0.001)
	check((sim.unit(0).sway["why"] as Array)[0] == s.reasons(shaken.hero_id)[0], "the fight carries the same words as the screen")
	check(Psyche.judge_order(sim.unit(0).hero, 10.0, 65.0, false, false, 0.0) == "" and
		Psyche.judge_order(sim.unit(0).hero, 10.0, 65.0, false, false, -16.0) == Psyche.DISTRUSTS, "an order they would have taken is refused")
	for h: HeroData in s.heroes:
		h.station = "barracks"
	s.raid = null
	for i: int in 80:
		s.advance_hour()
	check(s.reasons(shaken.hero_id).filter(func(t: String) -> bool: return t.begins_with("Grieving")).is_empty() and not s.grief_for.has(shaken.hero_id), "days later it is over")


func _memories() -> void:
	var s: GameSession = blank(41)
	var h: HeroData = s.heroes[0]
	var friend: HeroData = s.heroes[1]
	for i: int in 12:
		h.remember({"kind": "gift", "day": i, "what": "thing %d" % i, "who_id": str(i)})
	h.remember({"kind": "saved", "day": 2, "floor": 1, "who": friend.given_name(), "who_id": friend.hero_id})
	check(h.memories.size() == 8 and h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "saved"), "eight are kept, the weighty ones first")
	h.memories.clear()
	h.remember({"kind": "saved", "day": 2, "floor": 1, "who": friend.given_name(), "who_id": friend.hero_id})
	same(s.memory_lines(h.hero_id), ["Day 2: Saved by %s on Floor 1." % friend.given_name()] as Array[String], "the dossier reads it with its day")
	h.remember({"kind": "wounded", "day": 3, "floor": 3, "foe": "chieftain", "foe_name": "the Chieftain", "boss": true})
	s.floors_cleared = 2
	var sim: CombatSimulator = go(s, 3)
	var u: CombatUnit = sim.unit(0)
	var mate: CombatUnit = sim.unit(1)
	sim.units.assign(sim.units.filter(func(x: CombatUnit) -> bool: return x.hero != null))     # an empty room
	var mine: float = _fear(sim, u, Vector2(3, 3), mate, Vector2(20, 11))
	var beside: float = _fear(sim, u, Vector2(3, 3), mate, Vector2(4, 3))
	near(mine - beside, 8.0, "calmer beside whoever saved them", 0.01)
	check((u.sway["guard"] as Array).has(friend.hero_id), "and steps in for them")
	var boss: CombatUnit = sim._spawn("chieftain", Vector2(20, 6))
	near(_fear(sim, u, Vector2(3, 3), mate, Vector2(20, 11)) - mine - 6.0, 13.0, "afraid of what hurt them badly, over and above any boss", 0.01)
	boss.dead = true
	sim.outcome = "clear"
	sim._spawn("chieftain", Vector2(20, 6)).dead = true
	s.finish_expedition()
	check(bool(h.memories[1].get("faced", false)) and not s.reasons(h.hero_id).any(func(t: String) -> bool: return t.contains("Chieftain")),
		"until they win against it", str(s.reasons(h.hero_id)))

	# What a real fight writes down
	var r: GameSession = blank(42)
	var sim2: CombatSimulator = go(r)
	var saver: CombatUnit = sim2.unit(0)
	var hurt: CombatUnit = sim2.unit(1)
	var doomed: CombatUnit = sim2.unit(2)
	hurt.hp = hurt.max_hp * 0.2
	var m: CombatUnit = sim2._spawn("goblin", hurt.pos + Vector2(1, 0))
	m.target = hurt.uid
	sim2._kill_monster(m, saver)
	same(hurt.saved_by, saver.hero.hero_id, "killing what was about to finish them is remembered")
	var lost: String = doomed.hero.given_name()
	sim2._kill_hero(doomed, "a Goblin")
	saver.hero.kills = maxi(1, saver.hero.kills)
	sim2.outcome = "clear"
	r.finish_expedition()
	var lines: String = " ".join(r.memory_lines(hurt.hero.hero_id))
	check(lines.contains("Saved by " + saver.hero.given_name()) and lines.contains("Watched %s die" % lost), "saved, and who they watched die", lines)
	check(" ".join(r.memory_lines(saver.hero.hero_id)).contains("First kill"), "a first kill")
	r.citadel.rations = 50.0
	check(r.hold_funeral("honours")["ok"], "a funeral is held")
	var mourner: String = ""
	for o: HeroData in r.heroes:
		if o.memories.any(func(mm: Dictionary) -> bool: return mm["kind"] == "funeral"):
			mourner = o.hero_id
	check(mourner != "", "those who mourned remember it")
	var o: HeroData = r.hero(mourner)
	var with_it: float = Bearing.grief(r, o).get("strength", 0.0)
	o.memories.assign(o.memories.filter(func(mm: Dictionary) -> bool: return mm["kind"] != "funeral"))
	near(with_it, float(Bearing.grief(r, o).get("strength", 0.0)) * 0.75, "and it weighs less for it", 0.001)
	o.taste = "Martial"
	r.citadel.gold = 5000
	r.decision = {}
	r.give_gift(mourner, "whetstone")
	check(" ".join(r.memory_lines(mourner)).contains("River Whetstone"), "a loved gift is kept")


static func _fear(sim: CombatSimulator, u: CombatUnit, at: Vector2, mate: CombatUnit, there: Vector2) -> float:
	u.pos = at
	mate.pos = there
	u.special_cd["nerve"] = 1.0
	u.hero.stress = 50.0
	u.hero.composure = 20.0
	sim._tick_mind(u, 0.05, 0.0)
	return u.fear


func _feuds() -> void:
	var s: GameSession = blank(51)
	var a: HeroData = s.heroes[1]
	var b: HeroData = s.heroes[2]
	s.bonds.bind(a, b, "sworn_enemies", "Old Colours", "")
	var asked: bool = false
	for i: int in 24 * 8:
		for h: HeroData in s.heroes:
			h.stress = 40.0
		s.citadel.rations = 100.0
		s.citadel.gold = 10000
		s.advance_hour()
		asked = asked or s.decision.get("id", "") == "night_duel"
		s.decision = {}
	check(s.bonds.feuding(a.hero_id, b.hero_id), "eight days of looking away settle nothing")
	check(asked, "and it is brought to the Master as a night duel")
	s.decision = {}
	s.heroes[0].loyalty = 90.0
	for h: HeroData in s.heroes:
		h.stress = 10.0
		h.loyalty = 90.0
	var both: Array[String] = ids(s)
	check(s.reasons(a.hero_id, both).any(func(t: String) -> bool: return t.begins_with("In one squad with " + b.given_name())), "picking them together says what it costs")
	check(not s.reasons(a.hero_id, [a.hero_id] as Array[String]).any(func(t: String) -> bool: return t.contains(b.given_name())), "apart it costs nothing")
	var sim: CombatSimulator = go(s)
	var ua: CombatUnit = sim.unit(1)
	var ub: CombatUnit = sim.unit(2)
	check(CombatSimulator._estranged(ua, ub) and float(ua.sway["fear"]) >= 8.0, "forced into one line they are on edge")
	ub.hp = ub.max_hp * 0.2
	ub.pos = ua.pos + Vector2(2, 0)
	check(not sim._ally_in_need(ua, ua.pos + Vector2(9, 0), false), "and do not step in for each other")
	sim.outcome = "clear"
	s.finish_expedition()
	check(s.bonds.feuding(a.hero_id, b.hero_id), "an easy day mends nothing")
	for n: int in 2:
		for h: HeroData in s.heroes:
			h.stress = 10.0
			h.loyalty = 90.0
		s.decision = {}
		sim = go(s)
		sim.unit(1).lowest = 0.3
		sim.unit(1).beside = {b.hero_id: 8.0}
		sim.outcome = "clear"
		s.finish_expedition()
		check(s.bonds.feuding(a.hero_id, b.hero_id) == (n == 0), "%d hard fight side by side: %s" % [n + 1, "still enemies" if n == 0 else "peace"])
	same(s.bonds.between(a.hero_id, b.hero_id)["title"], "Made Peace", "and the tie says so")


func _work() -> void:
	var s: GameSession = blank(61)
	s.citadel.levels["smithy"] = 3
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	for h: HeroData in [a, b]:
		h.station = "smithy"
		h.activity = "Craft"
	for i: int in 50:
		s._side_by_side()
	near(float(s.bonds.closeness[SocialBondManager._key(a.hero_id, b.hero_id)]), 20.0, "a pair at one post grows close, slowly", 0.001)
	for i: int in 60:
		s._side_by_side()
	check(s.bonds.bonded_partners(a.hero_id).has(b.hero_id), "and in the end makes friends")
	var c: HeroData = s.heroes[2]
	var d: HeroData = s.heroes[3]
	s.bonds.bind(c, d, "sworn_enemies", "Old Colours", "")
	for h: HeroData in [c, d]:
		h.station = "yard"
		h.activity = "Train"
		h.stress = 10.0
	var before: float = Bearing.sway(s, c, [c.hero_id, d.hero_id], 0)["fear"]
	for i: int in 40:
		s._side_by_side()
	check(float(Bearing.sway(s, c, [c.hero_id, d.hero_id], 0)["fear"]) > before and c.stress > 10.0, "for enemies the same hours make it worse")


func _company() -> void:
	var s: GameSession = blank(71)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	var alone: HeroData = s.heroes[2]
	s.bonds.bind(a, b, "bonded", "Friends", "")
	s.clock.hours = 19
	for h: HeroData in [a, b, alone]:
		h.sanity = 50.0
		h.activity = "Rest"
	s._company()
	near(a.sanity, 50.45, "rest and supper beside a friend give a little back", 0.001)
	near(alone.sanity, 50.0, "alone, nothing comes back")
	for i: int in 24:
		s.advance_hour()
		s.decision = {}
	check(a.sanity > 50.45 and a.sanity < 53.0, "never quickly: under three points in a day", str(a.sanity))
	var before: float = alone.sanity
	Grief.hold(s, "honours")
	near(alone.sanity, before + 3.0, "a funeral gives back to all who stand at it", 0.001)


func _duels() -> void:
	var s: GameSession = blank(81)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	var fit: Dictionary = s._duel_form(a)
	a.add_injury("deep_gash")
	a.fatigue = 90.0
	a.composure = 20.0
	var worn: Dictionary = s._duel_form(a)
	for k: String in ["composure", "fatigue", "wounds"]:
		check(float(worn[k]) < float(fit[k]), "%s counts in a duel" % k)
	b.strength = a.strength
	b.dexterity = a.dexterity
	b.stamina = a.stamina
	b.level = a.level
	b.skill_proficiencies = a.skill_proficiencies.duplicate()
	b.fatigue = 0.0
	b.composure = 50.0
	same(s._decided(b, a, s._duel_form(b), worn), "%s was too tired to keep it up." % a.given_name(), "the log names what told most")
	s.bonds.bind(a, b, "sworn_enemies", "x", "x")
	var r: Dictionary = s.duel(a.hero_id, b.hero_id)
	check(r["ok"] and r["decided"] != "" and s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains(r["decided"])), "and it is in the log", str(r))


func _classes() -> void:
	var s: GameSession = blank(91)
	var h: HeroData = s.heroes[0]
	h.hero_class = "Knight"
	h.weapon["kind"] = "sword"
	check(not h.class_bonus()["dormant"], "a Knight with a sword is a Knight")
	var sim: CombatSimulator = go(s)
	var u: CombatUnit = sim.unit(0)
	check(CombatSimulator._knightly(u), "and draws blows")
	h.weapon["kind"] = "bow"
	check(h.class_bonus()["dormant"] and str(h.class_bonus()["why"]).contains("a sword") and not CombatSimulator._knightly(u),
		"with a bow the bonus sleeps, and says why", str(h.class_bonus()))
	h.hero_class = "Warrior"
	same(h.class_bonus(), {}, "a class with no rule of its own says nothing")


func _evacuation() -> void:
	var s: GameSession = blank(101)
	var sim: CombatSimulator = go(s)
	for m: CombatUnit in sim.living(1):
		m.stagger = 9999.0
		m.pos = Vector2(sim.bp.size.x - 1.0, 1.0)
	var i: int = 0
	for u: CombatUnit in sim.living(0):
		u.pos = Vector2(8.0 + i * 0.5, 4.0 + i)
		i += 1
	var runner: CombatUnit = sim.unit(3)
	var far: CombatUnit = sim.unit(4)
	far.pos = Vector2(23, 6)
	for u: CombatUnit in [runner, far]:
		u.panic = 2.0
		u.flees = true
	s.emergency_evacuate()
	var was: float = runner.pos.distance_to(sim.ctl.portal)
	var list: Array[Dictionary] = s.still_outside()
	check(list.size() == 5 and list[0]["id"] == far.hero.hero_id and not list[0]["will_make_it"], "who is still outside, the furthest first", str(list))
	for t: int in 20:
		sim.tick()
	check(runner.pos.distance_to(sim.ctl.portal) < was - 1.5, "a panicked runner runs for the portal")
	var names: Array = [runner.hero.hero_id, far.hero.hero_id]
	run_out(s)
	check(s.hero(names[0]) != null and s.hero(names[1]) == null, "they get out; somebody too far is still lost")
	check(" ".join(s.memory_lines(names[0])).contains("behind"), "and is remembered as left behind")


func _antidote() -> void:
	var s: GameSession = blank(111)
	var sim: CombatSimulator = go(s)
	var sold: Callable = func() -> bool: return s.combat_shop().any(func(i: Dictionary) -> bool: return i["id"] == "antidote_craft")
	check(not sold.call(), "no antidote is offered where nothing is poisoned")
	check(Tables.table("shop")["items"].has("antidote_craft"), "the id stays for old saves")
	sim.bp.hazards.append({"kind": "poison", "pos": Vector2(20, 2), "radius": 1.0})
	check(sold.call(), "it is offered where something is")


func _saves() -> void:
	for f: String in ["base", "raid"]:
		var r: Dictionary = IronmanSerializer.read("res://tests/fixtures/save_0_1_%s.sav" % f)
		var s: GameSession = GameSession.from_dict(r["data"])
		check(s.patrols_today == 0 and s.grief_for.is_empty() and s.heroes.all(func(h: HeroData) -> bool: return h.memories.is_empty()), "0.1 %s save loads with the new fields empty" % f)
		if s.raid != null:
			run_out(s)
		for i: int in 48:
			s.advance_hour()
		check(bytes(GameSession.from_dict(s.to_dict())) == bytes(s), "and goes on and saves")

	var make: Callable = func() -> GameSession:
		var s: GameSession = blank(121)
		s.summon("normal")
		var dead: HeroData = s.heroes[5]
		s.bonds.bind(s.heroes[1], dead, "bonded", "Friends", "")
		s.bonds.bind(s.heroes[2], s.heroes[3], "sworn_enemies", "Old Colours", "")
		s.bonds.bind(s.heroes[0], s.heroes[4], "bonded", "Friends", "")
		s.heroes[1].personality_traits.assign(["Reckless"])
		lose(s, dead)
		s.heroes[4].remember({"kind": "saved", "day": 1, "floor": 1, "who": "x", "who_id": s.heroes[0].hero_id})
		s.heroes[4].remember({"kind": "wounded", "day": 1, "floor": 1, "foe": "goblin", "foe_name": "a Goblin", "boss": false})
		s.heroes[0].loyalty = 90.0
		go(s)
		return s
	var whole: GameSession = make.call()
	var again: GameSession = make.call()
	for i: int in 200:
		whole.raid.tick()
		again.raid.tick()
	check(bytes(whole) == bytes(again), "the same seed and orders give the same fight")
	var back: GameSession = GameSession.from_dict(bytes_to_var(bytes(again)))
	check(bytes(back) == bytes(again), "saved in the middle of it, it reads back byte for byte")
	run_out(whole)
	run_out(back)
	for i: int in 72:
		whole.advance_hour()
		back.advance_hour()
	check(bytes(whole) == bytes(back), "and ends the same, days later")


## Posts and company must make friends of some people, not of everyone.
## How many have nobody is counted over all of them: in one fortnight of many everybody may find somebody.
func _fortnight() -> void:
	var alone: int = 0
	for seed_value: int in [1, 2, 3]:
		var s: GameSession = GameSession.create(seed_value, "Standard")
		var bot: TestBot = TestBot.new(s)
		for d: int in 14:
			bot.manage()
			bot.go(mini(s.floors_cleared + 1, 3) if d % 2 == 0 else 1)
			bot.manage()
			s.wait_until_dawn()
		var pairs: int = 0
		for t: Dictionary in s.bonds.ties:
			pairs += int(t["type"] == "bonded")
		var tied: int = s.heroes.filter(func(h: HeroData) -> bool: return not s.bonds.bonded_partners(h.hero_id).is_empty()).size()
		alone += s.heroes.size() - tied
		check(pairs <= s.heroes.size() - 1, "seed %d after 14 days: %d friendships, %d of %d people in one" % [seed_value, pairs, tied, s.heroes.size()])
	check(alone >= 3, "and over the three of them %d people have nobody" % alone)
