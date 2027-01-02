class_name TestBot extends RefCounted
## Plays the game through the same methods the buttons use. Good enough to finish, not clever.

var s: GameSession
var commands: bool = true          # false: never touches the fight, to measure what orders are worth
var evacuates: bool = true
var camps: bool = true             # lights a fire once they are worn enough for what it risks
var parleys: bool = true           # answers a band that waits, when one of the ways is likely enough
static var ways_back: bool = true  # chooses how they get home by the number on the button and by who is still well
static var echoes: bool = true               # brings another hand and another order against an echo
var rooms: bool = true             # sends people into a side room when it looks better than even
var vows: bool = true              # gives the order to hold back when somebody has sworn that nobody is killed who gives up
var forges: bool = true
var purse: int = 1700              # Gold it wants to see before it summons someone it does not need


func _init(session: GameSession, use_commands: bool = true) -> void:
	s = session
	commands = use_commands


func fight() -> Dictionary:
	var sim: CombatSimulator = s.raid
	var guard: int = 0
	while sim.outcome == "" and guard < 24000:
		sim.tick()
		guard += 1
		if commands and guard % 6 == 0:
			_command(sim)
	return s.finish_expedition()


func _command(sim: CombatSimulator) -> void:
	var people: Array[CombatUnit] = sim.living(0)
	if people.is_empty() or sim.ctl.evac_called:
		return
	var panicked: int = 0
	var worst: float = 1.0
	var middle: Vector2 = Vector2.ZERO
	for u: CombatUnit in people:
		panicked += int(u.panic > 0.0)
		worst = minf(worst, u.ratio())
		middle += u.pos / people.size()
	var foes: Array[CombatUnit] = sim.living(1)
	var threat: float = 0.0
	for m: CombatUnit in foes:
		threat += m.ratio() * float(MonsterFactory.row(m.kind)["threat"])
	var strength: float = 0.0
	for u: CombatUnit in people:
		strength += u.ratio()
	if evacuates and sim.ctl.can_retreat() and strength < 1.5 and threat > strength * 1.6:
		s.emergency_evacuate()
		return
	for t: Dictionary in sim.telegraphs:
		if float(t["left"]) > float(t["total"]) - 0.35 or float(t["left"]) < 0.5:
			continue
		for u: CombatUnit in people:
			if sim._inside(t, u.pos) and u.dodge_left <= 0.0 and u.panic <= 0.0 and sim.ctl.ce >= 25.0:
				var away: Vector2 = (u.pos - (t["at"] as Vector2)).normalized() if t["shape"] == "circle" else (t["dir"] as Vector2).orthogonal()
				s.issue_tactical_arrow(u.pos, u.pos + (away if away != Vector2.ZERO else Vector2.LEFT) * 4.2)
				return
	if ways_back and WayBack.open(sim):
		var pick: int = 1 if WayBack.chance(sim, 1) < WayBack.chance(sim, 0) else 0
		s.choose_way_back(pick if WayBack.chance(sim, pick) <= roundi(100.0 * strength / 5.0) else 2)
		return
	if echoes and Echo.on(sim) and sim.the_boss() != null and Echo.presses(sim, sim.the_boss()) > 1.0 and sim.ctl.ce >= 60.0:
		s.shift_formation("line" if str(sim.plan.get("formation", "loose")) != "line" else "loose")
	if BossWays.has(sim, "first") and sim.boss_way["state"] == BossWays.DONE and not sim.boss_way["met"] and sim.ctl.can_retreat():
		s.emergency_evacuate()
		return
	if BossWays.duel_open(sim):
		s.answer_duel("yes" if sim.unit(int(sim.boss_way["one"])).ratio() > 0.7 else "no")
		return
	if parleys and Parley.open(sim):
		var way: String = ""
		for w: String in Parley.WAYS:
			if (w != "pay" or s.citadel.gold >= Parley.price(sim) + 500) and Parley.chance(sim, w) >= 50 and (way == "" or Parley.chance(sim, w) > Parley.chance(sim, way)):
				way = w
		if way != "":
			s.answer_band(way)
			return
	if camps and s.citadel.rations > 45.0 and sim.time > 60.0 and Cache.problem(sim) == "":
		s.leave_here(Cache.SUPPLIES)
	if camps and Camp.problem(sim) == "" and strength / people.size() < 0.75 - 0.4 * Camp.risk(sim):
		s.make_camp()
	if vows and not Mercy.on(sim) and Mercy.problem(sim) == "" and people.any(func(u: CombatUnit) -> bool: return Vows.lets_be(sim, u)) and foes.any(func(m: CombatUnit) -> bool: return m.special_cd.has("leaving")):
		s.hold_back(true)
	if panicked >= 2 and sim.ctl.ce >= 40.0:
		s.rally_flare(middle)


func manage() -> void:
	if not s.trial.is_empty():
		s.conclude_promotion()
	if not s.decision.is_empty():
		for c: Dictionary in s.decision_choices():
			if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
				break
	while s.beds_left() > 0 and s.citadel.gold >= purse or (s.heroes.size() < 5 and s.can_summon("normal") == ""):
		if not s.summon("normal")["ok"]:
			break
	if s.beds_left() > 0 and s.citadel.gems >= 500:
		s.summon("advanced")
	if s.levy_available():
		s.emergency_levy()
	for t: Dictionary in s.bonds.ties:
		if t["type"] == "sworn_enemies" and not t["settled"]:
			s.duel(t["a"], t["b"])
	var cooks: int = 0
	var smiths: int = 0
	for h: HeroData in s.heroes:
		if not h.persistent_injuries.is_empty():
			s.assign_hero_to_station(h.hero_id, "infirmary")
		elif cooks < 1 and s.citadel.rations < s.heroes.size() * 4:
			s.assign_hero_to_station(h.hero_id, "mess")
			cooks += 1
		elif smiths < 1 and _worn():
			s.assign_hero_to_station(h.hero_id, "smithy")
			smiths += 1
		elif not s.assign_hero_to_station(h.hero_id, "yard")["ok"]:
			s.assign_hero_to_station(h.hero_id, "barracks")
	_forge()
	_wards()
	if rooms and not TestRooms.open(s).is_empty():
		var who: Array[String] = suited()
		if who.size() == TestRooms.roles(s).size() and TestRooms.chance(s, who.map(func(id: String) -> HeroData: return s.hero(id)), true) >= 55:
			s.enter_test_room(who)


## Wins the wards back when there is money left over for it, with the three who fight worst.
func _wards() -> void:
	var ward: int = Wards.next(s.citadel)
	if ward > 0 and Wards.problem(s, ward) == "" and s.citadel.gold > int(Wards.row(ward)["gold"]) + 1000:
		s.restore_ward(ward)
	if Wards.site(s.citadel) == 0:
		return
	var crew: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty() and h.station in ["yard", "barracks"])
	crew.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level < b.level)
	for h: HeroData in crew.slice(0, GameSession.DIG_SLOTS):
		s.assign_hero_to_station(h.hero_id, "dig")


## One new weapon a visit, for whoever carries the plainest one, with a middling strike.
func _forge() -> void:
	if not forges:
		return
	if s.heroes.size() < 5 or s.citadel.gold < 1500 or s.citadel.scrap < 2:
		return
	var who: HeroData = null
	for h: HeroData in s.heroes:
		if who == null or float(h.weapon["quality"]) < float(who.weapon["quality"]):
			who = h
	if s.best_smith() == null:
		var hand: HeroData = null
		for h: HeroData in s.heroes:
			if h.persistent_injuries.is_empty() and (hand == null or int(h.artisan_aptitudes["blacksmithing"]) > int(hand.artisan_aptitudes["blacksmithing"])):
				hand = h
		if hand == null or not s.assign_hero_to_station(hand.hero_id, "smithy")["ok"]:
			return
	if s.forge_weapon(who.weapon["kind"], 0.6)["ok"]:
		var i: int = s.citadel.armory.size() - 1
		if float(s.citadel.armory[i]["quality"]) > float(who.weapon["quality"]):
			s.equip(who.hero_id, i)


func _worn() -> bool:
	for h: HeroData in s.heroes:
		if h.equipped_weapon_durability < 60.0:
			return true
	return false


func squad() -> Array[String]:
	var people: Array[HeroData] = s.heroes.duplicate()
	people.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.level * 3 + a.star_rank * 12 - a.stress * 0.3 - a.persistent_injuries.size() * 20 > b.level * 3 + b.star_rank * 12 - b.stress * 0.3 - b.persistent_injuries.size() * 20)
	var out: Array[String] = []
	for h: HeroData in people:
		if out.size() < 5:
			var next: Array[String] = out.duplicate()
			next.append(h.hero_id)
			if s.squad_objections(next, "").is_empty():
				out = next
	return out


## Reads the signs of an echo: somebody else instead of the hand it knows, when there is anybody left to go.
func _against(floor_num: int, q: Array[String]) -> Array[String]:
	var known: String = str(Echo.at(s, floor_num)["was"]["who_id"]) if echoes and not Echo.at(s, floor_num).is_empty() else ""
	if q.has(known):
		for h: HeroData in s.heroes:
			var other: Array[String] = q.duplicate()
			other[q.find(known)] = h.hero_id
			if not q.has(h.hero_id) and h.level >= s.hero(known).level - 3 and s.squad_objections(other, "").is_empty():
				return other
	return q


## Who does what in the side room: for every role the one with the most in favour of it, as far as anybody knows.
func suited() -> Array[String]:
	var out: Array[String] = []
	for i: int in TestRooms.roles(s).size():
		var best: String = ""
		var most: int = -999
		for h: HeroData in s.heroes:
			if out.has(h.hero_id) or TestRooms.objection(s, h.hero_id) != "":
				continue
			var n: int = 0
			for p: Dictionary in TestRooms.parts(s, h, i):
				n += 0 if bool(p["hidden"]) else int(p["n"])
			for id: String in out:
				for p: Dictionary in TestRooms.ties(s, [s.hero(id), h]):
					n += int(p["n"])
			if n > most:
				most = n
				best = h.hero_id
		if best != "":
			out.append(best)
	return out


var hard: bool = false                 # takes the hard climb where there is one, see StarRoad


func go(floor_num: int) -> Dictionary:
	var q: Array[String] = _against(floor_num, squad())
	if q.is_empty():
		return {}
	var r: Dictionary = s.start_expedition(floor_num, q, q[0], {}, [] as Array[String], "", false, hard and StarRoad.hard_problem(s, floor_num, "", false) == "")
	return fight()["report"] if r["ok"] else {}


func average_level() -> float:
	var total: float = 0.0
	var q: Array[String] = squad()
	for id: String in q:
		total += s.hero(id).level
	return total / maxi(1, q.size())
