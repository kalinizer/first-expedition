class_name Weekly extends RefCounted
## One floor a week that is the same for everybody, with one try, and no server needed for it: floor, people, weapons and every throw of the
## dice come from the number of the week alone. The five who go are lent, so nobody of the house can be hurt and a young house has the same
## chance as an old one. What differs between two people who play it is what they order. Words: data/again.json, "weekly".
##   GameSession.hearth["weekly"]  {week, floor, outcome "" | "clear" | ..., seconds, stood, done: weeks cleared}

const LONG: int = 604800
const WHO: String = "lent"                # their ids: lent0 to lent4, so that nobody takes them for somebody of the house


static func table() -> Dictionary:
	return Tables.table("again")["weekly"]


## Weeks since the clocks of all devices began. They turn on a Thursday at midnight in Greenwich, which is as good as any.
static func number(unix: float) -> int:
	return int(unix / LONG)


static func root_of(week: int) -> int:
	return DeterministicStream.hash_text("first expedition, week %d" % week)


static func _rng(week: int, n: int) -> DeterministicStream:
	return DeterministicStream.derive(root_of(week), "WEEKLY", n)


static func floor_of(week: int) -> int:
	return int(_rng(week, 0).pick(table()["floors"]))


static func name_of(week: int) -> String:
	return str(_rng(week, 1).pick(table()["names"]))


static func mine(s: GameSession) -> Dictionary:
	return s.hearth.get("weekly", {})


static func problem(s: GameSession, week: int) -> String:
	if s.busy() != "":
		return s.busy()
	if s.floors_cleared < 3:
		return "Clear Floor 3 first. Then you know what you would be ordering"
	if int(mine(s).get("week", -1)) >= week:
		return "You have had this week's try"
	return ""


## The five who are lent: always the same for a week, with somebody who mends among them, about as strong as the floor asks.
static func people(week: int) -> Array[HeroData]:
	var root: int = root_of(week)
	var world: GameSession = GameSession.create(root, "Standard")
	var out: Array[HeroData] = []
	var f: int = floor_of(week)
	for i: int in 5:
		var alone: bool = i == 4 and not out.any(func(o: HeroData) -> bool: return MoebiusSummoner.SUPPORT.has(o.weapon["kind"]))
		var h: HeroData = MoebiusSummoner.summon(root, "Standard", "normal", i + 1, world.atlas, world.taken_names, alone, null, 2 + f / 11)
		while h.level < f + f / 2 + 6 and not h.at_level_cap():
			h.gain_xp(h.xp_to_next())
		h.hero_id = "%s%d" % [WHO, i]
		h.loyalty = 60.0
		h.stress = 15.0
		h.fatigue = 0.0
		h.hunger = 0.0
		out.append(h)
	return out


static func blueprint(week: int) -> FloorBlueprint:
	return TowerGenerator.blueprint(root_of(week), floor_of(week), "Standard", false, "", false, {}, false)


## Nothing of the account goes into it: not its shelf of relics, not what its people have learned, not its tactics room.
static func begin(s: GameSession, week: int) -> void:
	var five: Array[HeroData] = people(week)
	s.mock = {"side": "heroes", "week": week, "people": five.map(func(h: HeroData) -> Dictionary: return h.to_dict())}
	s.raid_squad.assign(five.map(func(h: HeroData) -> String: return h.hero_id))
	s.raid_start = {}
	s.orders.clear()
	s.raid = CombatSimulator.new()
	s.raid.minds = _rng(week, 2)
	s.raid.ctl.tactics_level = 2
	s.raid.setup(blueprint(week), five, five[0].hero_id, SocialBondManager.new(), "Standard", _rng(week, 3), 1.0, {}, "heroes")
	var done: int = int(mine(s).get("done", 0))
	s.hearth["weekly"] = {"week": week, "floor": floor_of(week), "outcome": "", "seconds": 0, "stood": 0, "done": done}


## Takes the result into the report of a practice fight, while the raid is still there.
static func ends(s: GameSession, r: Dictionary) -> void:
	if not s.mock.has("week"):
		return
	var m: Dictionary = mine(s)
	m["outcome"] = s.raid.outcome
	m["seconds"] = roundi(s.raid.time)
	m["stood"] = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 0 and u.hero != null and not u.dead).size()
	m["done"] = int(m["done"]) + int(s.raid.outcome == "clear")
	r["week"] = s.mock["week"]
	r["lent"] = s.mock["people"]
	for u: CombatUnit in s.raid.units:
		if u.hero != null:
			r["rows"].append({"id": u.hero.hero_id, "name": u.hero.given_name(), "xp": 0, "levels": 0, "kills": u.hero.kills, "stress_from": 0.0, "stress_to": 0.0, "injury": "",
				"damage": roundi(u.damage_dealt), "helped": roundi(u.helped), "loyalty": 0.0, "fell": u.dead})


## How it went, in words. m as mine() has it.
static func result(m: Dictionary) -> String:
	return str(table()["left" if str(m["outcome"]) == "" else "clear" if m["outcome"] == "clear" else "lost"]).format({"s": m["seconds"], "n": m["stood"]})


static func opens_in(unix: float) -> String:
	var left: int = ceili((LONG - fposmod(unix, LONG)) / 3600.0)
	return str(table()["next"]).format({"d": "%d days" % roundi(left / 24.0) if left >= 48 else "%d hours" % left})
