extends TestCase
## Prompt 4's integration run: dawn, five pulls, labour, Floors 1 to 3, the boss, home with an injury and
## a death, a weapon enshrined, one Promotion trial and one Synthesis.
##
## Nothing in the run is faked. What is chosen is the seed: accounts are tried in order until one goes
## through all of that by itself, and the number tried is printed.

var slot_: String = "user://suite_e2e_%d.sav" % OS.get_process_id()
const LAST_SEED: int = 160


func title() -> String:
	return "End to end: one whole account"


func run() -> void:
	var g: Node = suite.root.get_node("GameState")
	var old: String = g.slot
	g.slot = slot_
	g.paused = true
	g.autosave = false
	var found: int = -1
	var tried: int = 0
	var why: Dictionary = {}
	for i: int in range(1, LAST_SEED + 1):
		tried += 1
		var story: Dictionary = _play(g, i)
		if story["missing"] == "":
			found = i
			break
		why[story["missing"]] = int(why.get(story["missing"], 0)) + 1
	check(found > 0, "a natural account that contains everything exists (seed %d, after trying %d)" % [found, tried], str(why))
	if found > 0:
		g.autosave = true
		var story: Dictionary = _play(g, found)
		for line: String in story["log"]:
			print("        ", line)
		check(story["missing"] == "", "played again with every step saved to disk, it still does")
		var s: GameSession = g.session
		check(s.floors_cleared == 3, "Floors 1, 2 and 3 are cleared and the Chieftain is dead")
		check(int(story["deaths"]) >= 1 and s.memorial.fallen.size() >= int(story["deaths"]), "at least one death on the way, and the name is in the Archive")
		check(int(story["injuries"]) >= 1, "at least one lasting injury")
		check(s.memorial.relics.size() >= 1, "at least one weapon enshrined")
		check(int(story["trials"]) == 1, "one Promotion trial")
		check(s.memorial.fallen.any(func(f: Dictionary) -> bool: return str(f["cause"]).begins_with("Synthesised")), "one Synthesis")
		check(_nothing_null(s), "no empty references anywhere: every tie, relic and post points at something that exists")
		g.commit()
		var there: PackedByteArray = _stable(s)
		check(g.load_account() and _stable(g.session) == there, "the final account reloads from disk exactly")
		g.autosave = false
		_play(g, found)
		check(_stable(g.session) == there, "and the whole playthrough, repeated, ends in the same bytes")
	g.session = null
	g.autosave = true
	g.paused = false
	IronmanSerializer.erase(slot_)
	g.slot = old
	finished = true


## Everything except the wall clock, which is the only thing allowed to differ between two runs.
static func _stable(s: GameSession) -> PackedByteArray:
	var d: Dictionary = s.to_dict()
	d["clock"] = s.clock.hours
	return var_to_bytes(d)


func _play(g: Node, seed_value: int) -> Dictionary:
	var out: Dictionary = {"missing": "", "log": [], "deaths": 0, "injuries": 0, "trials": 0}
	var diary: Array = out["log"]
	g.new_account(seed_value, "Standard")
	var s: GameSession = g.session
	var bot: TestBot = TestBot.new(s)
	for i: int in 5:
		g.summon("normal")
	diary.append("Day %d: %s arrive" % [s.clock.day(), ", ".join(s.heroes.map(func(h: HeroData) -> String: return h.given_name()))])
	_labour(g, s)
	_dawn(g, s)
	var guard: int = 0
	while s.floors_cleared < 3 and guard < 14:
		guard += 1
		var ready: bool = s.floors_cleared < 2 or bot.average_level() >= 7.0
		var r: Dictionary = _climb(g, s, bot, s.floors_cleared + 1 if ready else s.floors_cleared)
		if r.is_empty():
			_dawn(g, s)
			continue
		out["deaths"] += (r["dead"] as Array).size()
		out["injuries"] += (r["injured"] as Dictionary).size()
		diary.append("Day %d: Floor %d, %s in %d s, %d dead, %d injured, %d weapons home" % [s.clock.day(), r["floor"], r["outcome"], roundi(r["seconds"]), r["dead"].size(), r["injured"].size(), r["relics"].size()])
		_decide(g, s)
		while s.beds_left() > 1 and s.citadel.gold >= 1500:
			g.summon("normal")
		_labour(g, s)
		_dawn(g, s)
	out["missing"] = "Floor 3" if s.floors_cleared < 3 else "a death" if int(out["deaths"]) == 0 else "an injury" if int(out["injuries"]) == 0 else "a relic" if s.memorial.relics.is_empty() else ""
	if out["missing"] != "":
		return out
	var candidate: HeroData = null
	for day: int in 12:
		for h: HeroData in s.heroes:
			if PromotionEngine.problem(h, s.citadel.stones) == "" and Ties.refusal(s, h) == "" and StarRoad.problem(s, h, PackedStringArray()) == "" and candidate == null:
				candidate = h
		if candidate != null:
			break
		_labour(g, s)
		_dawn(g, s)
	if candidate == null or s.heroes.size() < 3:
		out["missing"] = "someone ready for the Chamber" if candidate == null else "enough people left"
		return out
	var t: Dictionary = g.start_promotion(candidate.hero_id)["trial"]
	g.conclude_promotion()
	out["trials"] = 1
	diary.append("Day %d: %s enters the Promotion Chamber and %s" % [s.clock.day(), candidate.given_name(), "comes out with %d stars" % candidate.star_rank if t["success"] else "does not come out"])
	var host: HeroData = s.heroes[0]
	var fodder: HeroData = s.heroes[1]
	g.commit_synthesis(host.hero_id, fodder.hero_id)
	diary.append("Day %d: %s is used up for %s" % [s.clock.day(), fodder.given_name(), host.given_name()])
	_dawn(g, s)
	diary.append("Day %d: %d people left, panic %d" % [s.clock.day(), s.heroes.size(), roundi(s.citadel.lobby_panic)])
	return out


## Dawn may bring a choice of its own, and nothing moves until it is answered.
func _dawn(g: Node, s: GameSession) -> void:
	g.wait_until_dawn()
	_decide(g, s)


func _labour(g: Node, s: GameSession) -> void:
	for h: HeroData in s.heroes:
		h.station = "barracks" if h.station != "infirmary" or h.persistent_injuries.is_empty() else h.station
	for i: int in s.heroes.size():
		var h: HeroData = s.heroes[i]
		if not h.persistent_injuries.is_empty():
			g.assign_hero_to_station(h.hero_id, "infirmary")
		elif s.citadel.rations < s.heroes.size() * 3.0 and i == s.heroes.size() - 1:
			g.assign_hero_to_station(h.hero_id, "mess")
		else:
			g.assign_hero_to_station(h.hero_id, "yard")


func _climb(g: Node, s: GameSession, bot: TestBot, floor_num: int) -> Dictionary:
	for t: Dictionary in s.bonds.ties:
		if t["type"] == "sworn_enemies" and not t["settled"]:
			g.duel(t["a"], t["b"])
			break
	var squad: Array[String] = bot.squad()
	if squad.is_empty() or not g.start_expedition(floor_num, squad, squad[0])["ok"]:
		return {}
	var sim: CombatSimulator = s.raid
	var guard: int = 0
	while sim.outcome == "" and guard < 24000:
		g.advance_raid(CombatSimulator.DT)
		guard += 1
		if guard % 6 == 0 and sim.outcome == "":
			bot._command(sim)
	return g.finish_expedition()["report"]


func _decide(g: Node, s: GameSession) -> void:
	for c: Dictionary in s.decision_choices():
		if s.decision.is_empty():
			return
		if s.choice_problem(c) == "":
			g.resolve_decision(c["id"])


func _nothing_null(s: GameSession) -> bool:
	var ok: bool = true
	for h: HeroData in s.heroes:
		ok = ok and s.worlds.has(h.home_dimension_id) and not h.weapon.is_empty() and h.station != ""
	for t: Dictionary in s.bonds.ties:
		ok = ok and s.hero(t["a"]) != null and s.hero(t["b"]) != null
	for id: String in s.mourning:
		ok = ok and s.hero(id) != null
	for r: Dictionary in s.memorial.relics:
		ok = ok and r["owner"] != "" and r["name"] != ""
	return ok and s.trial.is_empty() and s.raid == null
