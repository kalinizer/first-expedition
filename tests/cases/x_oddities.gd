extends TestCase
## Small things in the Tower that are not right. See Oddities.


func title() -> String:
	return "Oddities: once each, in a quiet moment, and into the house book"


func run() -> void:
	var s: GameSession = raid(71)
	var kinds: Dictionary = {}
	var none: int = 0
	for i: int in 400:
		s.cursors["RAID"] = 500 + i
		s.raid.mind.erase("odd")
		Oddities.lay(s, "")
		if not s.raid.mind.has("odd"):
			none += 1
			continue
		s.raid.mind["odd"]["told"] = true
		var r: Dictionary = {"survivors": [s.heroes[0].hero_id]}
		Oddities.bring_home(s, r)
		check(r.has("odd") and not kinds.has(s.raid.mind["odd"]["id"]), "once each: " + str(s.raid.mind["odd"]["id"]))
		kinds[s.raid.mind["odd"]["id"]] = true
	check(kinds.size() >= 14, "nearly all of them come on a first floor", str(kinds.size()))
	check(not kinds.has("window") and not kinds.has("taller"), "but none that would not be true here")
	check(none > 200, "and most ways up have none", str(none))
	s.hearth.erase("oddities")
	s.raid.mind["odd"] = {"id": "counted", "told": false, "dead": ""}
	s.raid.events.clear()
	var said: Array = []
	for i: int in 9000:
		if s.raid.outcome != "" or not said.is_empty():
			break
		s.raid.tick()
		said.append_array(s.raid.events.filter(func(e: Dictionary) -> bool: return e["t"] == "callout" and str(e["text"]).contains("counted us")))
		s.raid.events.clear()
	check(said.size() == 1 and not str(said[0]["text"]).contains("{"), "somebody says it in a quiet moment of a real fight", str(said))
	check(s.raid.in_it(1).is_empty(), "with nobody of theirs about")
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(bool(back.raid.mind["odd"]["told"]), "a saved fight knows it has been said")
	s.raid.outcome = "clear"
	Oddities.bring_home(s, {"survivors": []})
	check(Oddities.seen(s).is_empty(), "nobody left, nobody tells of it")
	finished = true
