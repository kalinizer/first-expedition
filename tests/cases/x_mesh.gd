extends TestCase
## The Chronicle Mesh: one record of what happened, and what each of them holds of it. See core/mesh/Deeds.gd and Minds.gd.


func title() -> String:
	return "What happened, and what each of them holds to be true"


func run() -> void:
	_table()
	_two_dead()
	_who_saw()
	_ways_to_go()
	_talk()
	_bounded()
	_saved()
	finished = true


func _account(seed_value: int, people: int) -> GameSession:
	var s: GameSession = account(seed_value, people)
	calm(s)
	s.floors_cleared = 3
	s.citadel.rations = 500
	s.mesh = {}
	return s


func _table() -> void:
	var bad: Array[String] = []
	var some: Dictionary = {"who": ["a"], "to": ["b"], "by": "it", "what": "a thing", "names": {"a": "Ann", "b": "Bo"}, "floor": 3, "facts": {}, "story": ""}
	for kind: String in Deeds.table()["kinds"]:
		var row: Dictionary = Deeds.row(kind)
		var deed: Dictionary = some.merged({"kind": kind})
		if Deeds.line(deed).contains("{"):
			bad.append("%s: %s" % [kind, Deeds.line(deed)])
		var ids_seen: Array = []
		for t: Dictionary in row["takes"]:
			if str(t["say"]).format(Deeds.words(deed)).contains("{") or ids_seen.has(t["id"]):
				bad.append("%s: %s" % [kind, t["id"]])
			ids_seen.append(t["id"])
		if not ["death", "rescue"].has(kind) and ((row["takes"] as Array).is_empty() or (row["takes"][-1] as Dictionary).has("if") or (row["takes"][-1] as Dictionary).has("part")):
			bad.append("%s: somebody may have nothing to say" % kind)
	check(bad.is_empty(), "every kind has a line and a way to see it for everybody", ", ".join(bad))


func _kill(s: GameSession, who: Array, spread: bool = false) -> Dictionary:
	var squad: Array[String] = ids(s).slice(0, 5)
	s.start_expedition(3, squad, squad[1])
	var ours: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null)
	for u: CombatUnit in ours:
		if spread:
			u.pos = Vector2(40.0 * ours.find(u), 0)
	for i: int in who:
		s.raid._kill_hero(ours[i], "goblin")
	s.raid.outcome = "evacuated"
	for u: CombatUnit in s.raid.in_it(0):
		u.gone = true
	return s.finish_expedition()["report"]


func _two_dead() -> void:
	var mourned: Array[String] = []
	var carried: Array[String] = []
	for n: int in 10:
		var s: GameSession = _account(20 + n, 7)
		s.bonds.ties.clear()
		s.bonds.bind(s.heroes[0], s.heroes[2], "bonded", "Friends", "They are friends.")
		var r: Dictionary = _kill(s, [0, 2])
		var fell: Array = (r["dead"] as Array).map(func(d: Dictionary) -> String: return d["id"])
		if fell.size() != 2:
			continue
		for id: String in fell:
			for m: Dictionary in s.memorial.of(id)["mourners"]:
				if fell.has(m["id"]):
					mourned.append("%d: %s" % [n, m["name"]])
		if s.notes.any(func(m: Dictionary) -> bool: return fell.any(func(id: String) -> bool: return str(m.get("text", "")).begins_with(Deeds.name_of(s, id) + " has taken"))):
			carried.append(str(n))
		var deaths: Array = Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "death")
		check(deaths.size() == 2 and deaths.all(func(d: Dictionary) -> bool: return int(d["of"]) > 0 and Deeds.of(s, int(d["of"]))["kind"] == "lost"), "seed %d: two deaths, both part of the same lost fight" % (20 + n))
	check(mourned.is_empty(), "nobody who fell mourns somebody who fell beside them", ", ".join(mourned))
	check(carried.is_empty(), "and nobody dead takes up what another dead person left", ", ".join(carried))


func _who_saw() -> void:
	var s: GameSession = _account(31, 7)
	_kill(s, [0], true)
	var deed: Dictionary = Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "death")[0]
	check((deed["saw"] as Array).is_empty(), "on open land, forty metres apart, nobody saw it", str(deed["saw"]))
	var squad: Array = Minds.holders(s, deed).filter(func(h: HeroData) -> bool: return h.expeditions > 0)
	check(squad.size() >= 4 and squad.all(func(h: HeroData) -> bool: return not Minds.of(s, deed, h.hero_id)["saw"] and Minds.says(s, deed, h.hero_id) != ""), "the others in the fight know of it, and none says they were there")
	check(not s.heroes.any(func(h: HeroData) -> bool: return h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "saw_die")), "and nobody remembers watching")
	s = _account(32, 7)
	var near: Dictionary = _kill(s, [0])
	deed = Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "death")[0]
	var row: Dictionary = (near["timeline"] as Array).filter(func(e: Dictionary) -> bool: return e["kind"] == "death")[0]
	check(not (deed["saw"] as Array).is_empty() and (deed["saw"] as Array).all(func(id: String) -> bool: return (row["near"] as Array).has(id)), "side by side, those beside them did")
	check(Minds.sound(s) == "", "it all holds together", Minds.sound(s))


## However somebody goes, it is written down once, and what they had does not vanish without a word.
func _ways_to_go() -> void:
	var s: GameSession = _account(41, 8)
	var h: HeroData = s.heroes[0]
	var arms: int = s.citadel.armory.size()
	s._out_of_the_dark({"hero_id": h.hero_id, "depths": {}}, h)
	check(_only(s, "chamber", h.hero_id) and s.hero(h.hero_id) == null and s.citadel.armory.size() == arms + 1, "the chamber: written down, and their weapon is on the rack")
	h = s.heroes[0]
	AltarDescent._lose(s, h, "The rope came up empty.")
	check(_only(s, "altar", h.hero_id) and s.citadel.armory.size() == arms + 2, "the altar: the same")
	h = s.heroes[0]
	Revolt.example(s, h)
	check(_only(s, "example", h.hero_id), "an example")
	h = s.heroes[0]
	s.decision = {}
	same(s.dismiss(h.hero_id)["ok"], true, "somebody is sent out of the gate")
	check(_only(s, "gate", h.hero_id), "and that is written down too")
	h = s.heroes[0]
	s.send_away(h, "Somebody", "P2W Tyrant")
	check(_only(s, "sent_away", h.hero_id), "sent to another Master")
	for o: HeroData in s.heroes:
		check(Deeds.all(s).all(func(d: Dictionary) -> bool: return Minds.says(s, d, o.hero_id) != "" and not Minds.says(s, d, o.hero_id).contains("{")), "%s has something to say about each of them" % o.given_name())
	check(Minds.sound(s) == "", "and it holds together", Minds.sound(s))


func _only(s: GameSession, kind: String, id: String) -> bool:
	return Deeds.all(s).filter(func(d: Dictionary) -> bool: return (d["who"] as Array).has(id) and d["kind"] == kind).size() == 1


## What only two people know goes round by way of friends and whoever works beside them, and changes on the way.
func _talk() -> void:
	var grew: int = 0
	var chains: int = 0
	var bad: Array[String] = []
	for n: int in 12:
		var s: GameSession = _account(60 + n, 8)
		s.bonds.ties.clear()
		for i: int in 5:
			s.bonds.bind(s.heroes[i], s.heroes[i + 1], "bonded", "Friends", "They are friends.")
		s.bonds.bind(s.heroes[0], s.heroes[7], "sworn_enemies", "Enemies", "They are not on speaking terms.")
		for i: int in s.heroes.size():
			s.heroes[i].station = ""
		s.heroes[7].station = "yard"
		s.heroes[0].station = "yard"
		var id: int = Deeds.note(s, "refused", [s.heroes[0].hero_id], {"floor": 3, "saw": [s.heroes[0].hero_id], "facts": {"cost": 0, "spared": 0}})
		var deed: Dictionary = Deeds.of(s, id)
		same(Minds.holders(s, deed).size(), 1, "seed %d: only who was there knows" % n)
		for evening: int in 5:
			var before: int = Minds.holders(s, deed).size()
			Minds.supper(s)
			if Minds.holders(s, deed).size() > before * 2:
				bad.append("%d: faster than people can tell it" % n)
		for i: int in range(1, 6):
			var m: Dictionary = Minds.of(s, deed, s.heroes[i].hero_id)
			if m.is_empty():
				bad.append("%d: %d never heard" % [n, i])
				continue
			if m["saw"] or m["from"] != s.heroes[i - 1].hero_id:
				bad.append("%d: %d has it from nowhere" % [n, i])
			if float(m["sure"]) >= float(Minds.of(s, deed, s.heroes[i - 1].hero_id)["sure"]):
				bad.append("%d: surer than the teller" % n)
			grew += int(int(m["grown"]) > 0)
			chains += 1
		if not Minds.of(s, deed, s.heroes[7].hero_id).is_empty() or not Minds.of(s, deed, s.heroes[6].hero_id).is_empty():
			bad.append("%d: an enemy, or somebody nobody talks to, knows" % n)
		if Minds.sound(s) != "":
			bad.append(Minds.sound(s))
	check(bad.is_empty(), "it goes from friend to friend, one a night, each less sure, and not to an enemy", ", ".join(bad.slice(0, 5)))
	check(grew > 0 and grew < chains, "some of it gets bigger on the way", "%d of %d" % [grew, chains])
	var t: GameSession = _account(80, 4)
	var one: int = Deeds.note(t, "lost", [t.heroes[0].hero_id], {"floor": 2, "saw": [t.heroes[0].hero_id], "facts": {"short": 0}})
	var who: String = t.heroes[1].hero_id
	var was: Dictionary = Minds.of(t, Deeds.of(t, one), who).duplicate(true)
	check(Minds.revise(t, Deeds.of(t, one), who, "sent_weak", "Told so at supper") and Minds.of(t, Deeds.of(t, one), who)["old"][0]["take"] == was["take"], "whoever changes their mind still knows what they thought before, and why")
	same(Minds.fair(Deeds.of(t, one), Minds.of(t, Deeds.of(t, one), who)), "false", "and the record says whether it holds")


func _bounded() -> void:
	var s: GameSession = _account(90, 10)
	var grave: int = Deeds.note(s, "example", [s.heroes[0].hero_id])
	var began: int = Time.get_ticks_msec()
	for i: int in 2000:
		s.clock.hours += 6
		Deeds.note(s, "won", ids(s).slice(0, 4), {"floor": 1 + i % 10, "saw": ids(s).slice(0, 4), "facts": {"unhurt": 1.0}})
		if i % 4 == 0:
			Minds.supper(s)
			Minds.dawn(s)
	var took: int = Time.get_ticks_msec() - began
	check(Deeds.all(s).size() <= int(Deeds.rules()["cap"]) and not Deeds.of(s, grave).is_empty(), "two thousand small things later the list has its length, and what weighed most is still in it")
	check(ids(s).all(func(id: String) -> bool: return (s.mesh["minds"].get(id, {}) as Dictionary).size() <= int(Deeds.rules()["minds"])), "and nobody has more in their head than fits")
	check(Minds.sound(s) == "", "it holds together", Minds.sound(s))
	var bytes: int = var_to_bytes(s.mesh).size()
	check(bytes < 400000, "it stays small in a save", "%d bytes" % bytes)
	print("       2000 deeds, 500 evenings: %d ms, %d bytes" % [took, bytes])


func _saved() -> void:
	var s: GameSession = _account(95, 7)
	_kill(s, [0])
	for i: int in 30:
		s.decision = {}
		s.advance_hour()
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	same(var_to_bytes(back.mesh), var_to_bytes(s.mesh), "a save keeps it")
	var old: Dictionary = s.to_dict()
	old.erase("mesh")
	back = GameSession.from_dict(old)
	check(back.mesh.is_empty(), "an account from before has an empty record")
	for i: int in 30:
		back.decision = {}
		back.advance_hour()
	Deeds.note(back, "gate", [back.heroes[0].hero_id])
	check(Deeds.all(back).size() >= 1 and Minds.sound(back) == "", "and goes on from there")
