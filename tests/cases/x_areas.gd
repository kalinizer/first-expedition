extends TestCase
## What opens a building, and where it may stand.


func title() -> String:
	return "Areas: opening conditions"


func run() -> void:
	_locks()
	_stays()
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
