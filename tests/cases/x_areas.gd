extends TestCase
## What opens a building, and where it may stand.


func title() -> String:
	return "Areas: opening conditions"


func run() -> void:
	_locks()
	_stays()
	_ground()
	_walking()
	finished = true


func _locks() -> void:
	var s: GameSession = GameSession.create(8801, "Standard")
	s.citadel.gold = 60000
	for id: String in ["workshop", "altar", "gifts", "arena", "tactics", "quarters"]:
		check(s.build_lock(id).begins_with("Opens once "), "%s starts locked, and says why" % id, s.build_lock(id))
		var r: Dictionary = s.upgrade_facility(id)
		check(not r["ok"] and r["reason"] == s.build_lock(id), "%s cannot be built while locked" % id)
	same(s.citadel.gold, 60000, "and a refusal costs nothing")
	for id: String in ["barracks", "plaza", "yard", "mess", "smithy", "memorial", "synthesis", "promotion"]:
		check(s.build_lock(id) == "", "%s is never locked" % id)

	for i: int in 5:
		s.summon("normal")
	check(s.build_lock("workshop") == "", "five people open the workshop")
	for h: HeroData in s.heroes:
		h.star_rank = 1
	s.opened.erase("arena")
	check(s.build_lock("arena") != "", "no three stars, no arena")
	s.heroes[0].star_rank = 3
	check(s.build_lock("arena") == "", "a first three stars opens the arena")
	check(s.build_lock("quarters") != "", "three stars alone do not open the quarters")

	s.ruins["bloodline_altar"] = {"state": "open", "labour": 48.0, "uses": 0, "rested_until": 0}
	check(s.build_lock("altar") == "", "a find under the terraces opens the altar")
	check(s.build_lock("gifts") != "" and s.build_lock("tactics") != "", "nobody has died yet")
	var lost: HeroData = s.heroes[1]
	s.memorial.record_death(lost, "Somewhere", s.clock.day(), "Killed", 1)
	s.heroes.erase(lost)
	check(s.build_lock("gifts") == "", "a first death opens the gifting pavilion")
	check(s.build_lock("tactics") != "", "the post also wants Floor 1 behind you")
	s.floors_cleared = 1
	check(s.build_lock("tactics") == "", "with both, the post opens")

	var t: GameSession = GameSession.create(8802, "Standard")
	t.floors_cleared = 3
	check(CitadelState.rows().keys().all(func(id: String) -> bool: return t.build_lock(id) == ""), "after Floor 3 nothing is locked, as before")


## A condition that was met stays met, and what stands is never taken away.
func _stays() -> void:
	var s: GameSession = account(8803, 5)
	s.note_openings()
	check(s.opened.has("workshop"), "the opening is remembered")
	while s.heroes.size() > 2:
		s.heroes.pop_back()
	check(s.build_lock("workshop") == "", "and stays when people are lost")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	check(back.build_lock("workshop") == "" and back.opened == s.opened, "after a reload too")

	var built: GameSession = GameSession.create(8804, "Standard")
	built.citadel.levels["tactics"] = 2
	built.citadel.gold = 60000
	check(built.build_lock("tactics") == "" and built.upgrade_facility("tactics")["ok"], "what already stands can still be raised")
	var old: Dictionary = built.to_dict()
	old.erase("opened")
	var from_old: GameSession = GameSession.from_dict(old)
	check(from_old.citadel.level("tactics") == 3 and from_old.opened.is_empty(), "a save from before this loads with what it had")


## Two buildings on a ward can trade ground, and it matters in one way.
func _ground() -> void:
	var s: GameSession = account(8810, 5)
	s.floors_cleared = 3
	s.citadel.gold = 100000
	same(s.citadel.spots_for("workshop"), ["altar", "workshop"] as Array[String], "two pieces of ground, the stair side first")
	var near: int = s.build_cost("workshop", "altar")
	var far: int = s.build_cost("workshop", "workshop")
	check(near < far and far == s.build_cost("workshop"), "the stair side is cheaper, the far side is the old price", "%d %d" % [near, far])
	check(not s.upgrade_facility("workshop", "arena")["ok"], "not on another ward's ground")
	var gold: int = s.citadel.gold
	check(s.upgrade_facility("workshop", "altar")["ok"] and gold - s.citadel.gold == near, "built by the stairs at that price")
	check(s.citadel.spot_of("workshop") == "altar" and s.citadel.spot_of("altar") == "workshop", "and the altar has the other")
	same(s.citadel.spots_for("altar"), ["workshop"] as Array[String], "which is the only ground left to it")
	check(not s.upgrade_facility("altar", "altar")["ok"], "the taken ground is refused")
	var back: GameSession = GameSession.from_dict(s.to_dict())
	check(back.citadel.spot_of("workshop") == "altar" and bytes(back) == bytes(s), "the choice is saved")

	var last: GameSession = account(8812, 5)
	last.floors_cleared = 3
	last.citadel.gold = 100000
	last.upgrade_facility("quarters", "quarters")
	var list: int = last.citadel.upgrade_cost("arena")
	check(last.ground_for("arena") == "arena" and last.build_cost("arena") < (list if not last.old_plans().has("arena") else roundi(list * 0.7)), "the ground left over counts too")
	last.upgrade_facility("arena")
	check(last.citadel.side_of("arena") == "stairs", "and is remembered as chosen")

	var h: HeroData = s.heroes[0]
	calm(s)
	check(s.upgrade_facility("altar", "workshop")["ok"], "the altar goes on the far side")
	var twin: GameSession = GameSession.from_dict(s.to_dict())
	twin.citadel.plots.erase("altar")
	for g: GameSession in [s, twin]:
		g.assign_hero_to_station(h.hero_id, "altar")
		g.hero(h.hero_id).stress = 50.0
		g.advance_hour()
	check(s.hero(h.hero_id).stress < twin.hero(h.hero_id).stress, "working out there is calmer", "%f %f" % [s.hero(h.hero_id).stress, twin.hero(h.hero_id).stress])

	var old: GameSession = GameSession.create(8811, "Standard")
	old.citadel.levels["arena"] = 1
	var d: Dictionary = old.to_dict()
	(d["citadel"] as Dictionary).erase("plots")
	var loaded: GameSession = GameSession.from_dict(d)
	check(loaded.citadel.spot_of("arena") == "arena" and loaded.citadel.side_of("arena") == "", "an older save keeps its layout and gains no effect")
	same(loaded.build_cost("arena"), old.citadel.upgrade_cost("arena") if not loaded.old_plans().has("arena") else loaded.build_cost("arena"), "and its prices")
	same(loaded.citadel.spots_for("quarters"), ["quarters"] as Array[String], "the neighbour takes what is left")


## With every pair traded, everyone can still get everywhere and nobody stands off the island.
func _walking() -> void:
	ThreeTerraceCitadel.apply_plots({"altar": "workshop", "workshop": "altar", "arena": "quarters", "quarters": "arena", "gifts": "tactics", "tactics": "gifts"})
	check(ThreeTerraceCitadel.PADS["workshop"]["at"] == ThreeTerraceCitadel.GROUND["altar"], "the workshop's pad follows it")
	var lost: Array[String] = []
	for table: Dictionary in [CitadelCrowd.SPOTS, CitadelCrowd.KEEP_SPOTS]:
		for wish: String in table:
			if wish != "Dig":
				for spot: Array in CitadelCrowd.moved(table, wish):
					var p: Vector3 = spot[0]
					if not ThreeTerraceCitadel.on_ward(p, ThreeTerraceCitadel.terrace_of(p)):
						lost.append("%s %s" % [wish, p])
	check(lost.is_empty(), "every seat and station is still on a ward", ", ".join(lost.slice(0, 4)))
	var walks: TestCase = (load("res://tests/cases/x_lobby.gd") as GDScript).new()
	walks.suite = suite
	walks._ways()
	ThreeTerraceCitadel.apply_plots({})
	check(ThreeTerraceCitadel.PADS["workshop"]["at"] == ThreeTerraceCitadel.GROUND["workshop"], "and goes home again")
