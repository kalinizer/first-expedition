extends TestCase
## Small moments at home: who may be in one, what follows, and what is said when somebody is not there for the rest of it.

const THINGS: Array[String] = ["boards", "bird", "stool", "bench", "broom", "pot", "pot_big", "crate", "ladder", "barrel", "bucket", "bread", "candle", "cards", "boots", "book", "paper", "bundle", "door"]


func title() -> String:
	return "Small moments at home"


func run() -> void:
	_written()
	_things_stand()
	_casting()
	_plays()
	_follows()
	_breaks_off()
	_same_again()
	_months()
	_leaves()
	finished = true


func _written() -> void:
	var all: Dictionary = Scenes.table()["scenes"]
	check(all.size() >= 120, "there is enough of it", str(all.size()))
	var wrong: Array = []
	var traits: Dictionary = Traits.table()["traits"]
	for k: String in all:
		var r: Dictionary = all[k]
		var many: int = (r["who"] as Array).size()
		if not HouseholdView.PLACES_BY.has(r["at"]) and r["at"] != "fire":
			wrong.append([k, "place", r["at"]])
		if many > 4 or (r["do"] as Array).size() != 2 or (r.has("thing") and not THINGS.has(r["thing"])) or (r.has("stays") and not r.has("thing")):
			wrong.append([k, "shape"])
		if r.has("then") and (not all.has(r["then"][0]) or not all[r["then"][0]].has("step") or (all[r["then"][0]]["who"] as Array).size() > many):
			wrong.append([k, "then"])
		if r.has("step") and not all.values().any(func(o: Dictionary) -> bool: return o.has("then") and o["then"][0] == k):
			wrong.append([k, "nobody leads to it"])
		for l: Array in r["says"]:
			if int(l[0]) >= many:
				wrong.append([k, l])
		for w: String in r["who"]:
			for part: String in w.split(" ", false):
				if part.contains("p:"):
					for t: String in part.get_slice("p:", 1).split("|"):
						if not (Peoples.table()["peoples"] as Dictionary).has(t):
							wrong.append([k, t])
				if part.contains("t:"):
					for t: String in part.get_slice("t:", 1).split("|"):
						if not traits.has(t.replace("_", " ")):
							wrong.append([k, t])
		var text: String = JSON.stringify(r["says"]) + str(r.get("log", "")) + JSON.stringify(r["do"])
		if Scenes.filled(Scenes._counted(text, {}), ["A", "B", "C", "D"].slice(0, many), "E", 3).contains("{"):
			wrong.append([k, "names somebody who is not there"])
		if text.contains("{d}") and not ["dead", "fresh"].any(func(w: String) -> bool: return (r.get("when", []) as Array).has(w)):
			wrong.append([k, "remembers nobody"])
		if text.contains("—"):
			wrong.append([k, "dash"])
	check(wrong.is_empty(), "every scene can be played as it is written", str(wrong))


func _things_stand() -> void:
	for thing: String in THINGS:
		var k: CitadelKit = CitadelKit.new()
		HomeLife._lay(k, thing, Vector3.ZERO)
		var n: MeshInstance3D = k.node()
		check(n.mesh != null and n.mesh.get_surface_count() > 0, "a %s can be put there" % thing)
		n.free()
	for p: String in Peoples.table()["peoples"]:
		for w: String in ["gate", "lamp", "water", "shrine"]:
			if Pieces.parts("ho_%s_%s" % [p, w]).is_empty():
				check(false, "%s have no %s" % [p, w])


func _casting() -> void:
	var s: GameSession = account(9301, 5)
	var rng: DeterministicStream = DeterministicStream.derive(1, "SCENE", 1)
	var free: Array[HeroData] = s.heroes.duplicate()
	var r: Dictionary = {"who": ["t:Storyteller", "", ""]}
	for h: HeroData in s.heroes:
		h.personality_traits = ["Cautious"]
	same(Scenes.cast(s, r, free, rng), [], "nobody tells a story who is no teller")
	s.bonds.ties.clear()
	s.heroes[3].personality_traits = ["Storyteller"]
	var who: Array = Scenes.cast(s, r, free, rng)
	same(who[0] if who.size() == 3 else "", s.heroes[3].hero_id, "and the one who is does")
	check(who.size() == 3 and who[1] != who[2] and who[1] != who[0], "three different people")
	same(Scenes.cast(s, {"who": ["", ""], "pair": "friend"}, free, rng), [], "friends are needed for what friends do")
	s.bonds.bind(s.heroes[1], s.heroes[2], "bonded", "x", "x")
	who = Scenes.cast(s, {"who": ["", ""], "pair": "friend"}, free, rng)
	check(who.has(s.heroes[1].hero_id) and who.has(s.heroes[2].hero_id), "and then it is those two")
	s.bonds.bind(s.heroes[0], s.heroes[4], "sworn_enemies", "x", "x")
	for i: int in 30:
		who = Scenes.cast(s, {"who": ["", ""], "warm": 1}, free, rng)
		if who.has(s.heroes[0].hero_id) and who.has(s.heroes[4].hero_id):
			check(false, "enemies do each other no kindness in passing")


func _plays() -> void:
	var s: GameSession = account(9302, 4)
	var rng: DeterministicStream = DeterministicStream.derive(1, "SCENE", 2)
	s.clock.hours = 24 * 5 + 11
	for h: HeroData in s.heroes:
		h.activity = "Lounge"
		h.stress = 20.0
	var two: Array = [s.heroes[0].hero_id, s.heroes[1].hero_id]
	Scenes._play(s, "chair", two, rng)
	var seen: Dictionary = Hearth.seen(s)
	check(seen.has(two[0]) and seen[two[0]]["what"] == "scene" and seen[two[0]]["do"] == "Mending a chair", "one sees what they do", str(seen))
	var lines: Array = Hearth.spoken(s, seen)
	same(lines.size(), 4, "and hears it, and nothing else in between")
	check(s.heroes[0].stress < 20.0 and s.heroes[2].stress == 20.0, "it does those some good who were there")
	check(str(s.notes[-1]["text"]).contains(s.heroes[0].given_name()) and s.notes[-1].get("small", false), "a small line in the log")
	same(Scenes.things(s).size(), 1, "the chair stands there")
	s.clock.hours += 1
	check(Scenes.now(s).is_empty() and Hearth.seen(s).get(two[0], {}).get("what", "") != "scene", "an hour later it is over")
	same(Scenes.things(s).size(), 1, "and the chair still stands there")
	s.clock.hours += 24 * 9
	same(Scenes.things(s).size(), 0, "but not for ever")
	var book: Array = Scenes.book(s)
	check(book.size() == 1 and book[0]["lines"][0]["says"].size() == 4 and not JSON.stringify(book[0]["lines"][0]["says"]).contains("{a}"), "it can be read again", str(book))


func _follows() -> void:
	var s: GameSession = account(9303, 4)
	var rng: DeterministicStream = DeterministicStream.derive(1, "SCENE", 3)
	s.clock.hours = 24 * 5 + 20
	var two: Array = [s.heroes[0].hero_id, s.heroes[1].hero_id]
	Scenes._play(s, "apart1", two, rng)
	var due: Array = s.hearth["scenes"]["due"]
	same(due.size(), 1, "something is going to follow")
	var sore: float = float(s.bonds.sore.values()[0]) if not s.bonds.sore.is_empty() else 0.0
	check(sore > 0.0, "and it has left something between them")
	var back: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	same((back.hearth["scenes"]["due"] as Array).size(), 1, "a saved house remembers it")
	for i: int in 24 * 14:
		if (s.hearth["scenes"]["had"] as Dictionary).has("apart2"):
			break
		s.clock.hours += 1
		for h: HeroData in s.heroes:
			h.activity = "Lounge"
		Scenes.hour(s)
	check((s.hearth["scenes"]["had"] as Dictionary).has("apart2"), "and days later it comes", str(s.hearth["scenes"]))
	same((s.hearth["scenes"]["book"] as Array).filter(func(b: Array) -> bool: return b[2] == "apart2")[0][3], [s.heroes[0].given_name(), s.heroes[1].given_name()], "to the same two")


func _breaks_off() -> void:
	var s: GameSession = account(9304, 4)
	var rng: DeterministicStream = DeterministicStream.derive(1, "SCENE", 4)
	s.clock.hours = 24 * 5 + 20
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	Scenes._play(s, "apart1", [a.hero_id, b.hero_id], rng)
	s.memorial.fallen.append({"id": a.hero_id, "name": a.hero_name, "day": 6, "floor": 2})
	s.heroes.erase(a)
	s.clock.hours = 24 * 6 + 18
	var before: int = s.notes.size()
	Scenes.hour(s)
	var said: Array = s.notes.slice(before).map(func(n: Dictionary) -> String: return n["text"])
	check(said.any(func(t: String) -> bool: return t.contains("next time") and t.contains(a.given_name()) and t.contains(b.given_name())), "what will not be finished is said", str(said))
	check((s.hearth["scenes"]["due"] as Array).is_empty(), "once")


func _same_again() -> void:
	var a: GameSession = account(9305, 5)
	var b: GameSession = account(9305, 5)
	for i: int in 24 * 10:
		a.advance_hour()
		b.advance_hour()
		for s: GameSession in [a, b]:
			s.decision = {}
	same(a.hearth.get("scenes", {}), b.hearth.get("scenes", {}), "the same house has the same days")


func _months() -> void:
	var s: GameSession = account(9306, 8)
	for i: int in 24 * 60:
		s.advance_hour()
		s.decision = {}
		s.citadel.rations = 60.0
	var book: Array = s.hearth["scenes"]["book"]
	var kinds: Dictionary = {}
	var days: Dictionary = {}
	for b: Array in book:
		kinds[b[2]] = int(kinds.get(b[2], 0)) + 1
		days[b[0]] = int(days.get(b[0], 0)) + 1
	print("    60 days: %d scenes, %d kinds, on %d days, at most %d a day; book %d bytes" % [book.size(), kinds.size(), days.size(), days.values().max(), JSON.stringify(book).length()])
	check(book.size() > 60 and days.values().max() <= int(Scenes.rule("a_day")) + 2, "something happens on most days, and never too much")
	check(kinds.size() > 40, "and seldom the same", str(kinds))


## Armour that changes hands for a floor, a seam that says something, and ways to count.
func _leaves() -> void:
	var s: GameSession = account(9307, 4)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	var rng: DeterministicStream = DeterministicStream.derive(1, "SCENE", 7)
	s.clock.hours = 24 * 5 + 15
	b.trait_known = false
	Scenes._play(s, "mender", [a.hero_id, b.hero_id], rng)
	check(b.trait_known, "whoever mends a coat finds out what its owner is silent about")
	var kinds: Array = (Tables.table("heroes")["armours"] as Dictionary).keys()
	a.armour = {"kind": kinds[0], "tier": 1}
	b.armour = {"kind": kinds[1], "tier": 2}
	Scenes._swaps(s, a, b, true)
	check(a.armour["kind"] == kinds[1] and b.armour["kind"] == kinds[0] and int(a.armour["tier"]) == 2, "two friends wear each other's armour")
	s = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	a = s.hero(a.hero_id)
	b = s.hero(b.hero_id)
	Scenes._swaps(s, a, b, false)
	check(a.armour["kind"] == kinds[0] and b.armour["kind"] == kinds[1] and not a.armour.has("of") and (s.hearth["swapped"] as Dictionary).is_empty(), "and then their own again", str([a.armour, b.armour]))
	Scenes._swaps(s, a, b, true)
	b.armour = {"kind": kinds[2], "tier": 1}
	Scenes._swaps(s, a, b, false)
	check(b.armour["kind"] == kinds[2], "nobody gives back what they no longer have")
	s.clock.hours += 2
	var who: Array = [s.heroes[0].hero_id, s.heroes[1].hero_id, s.heroes[2].hero_id]
	for h: HeroData in s.heroes:
		h.activity = "Lounge"
	Scenes._play(s, "counts", who, rng)
	var said: String = JSON.stringify(Scenes.book(s))
	check(said.contains(str(Peoples.table()["peoples"][Peoples.raised(s.root, s.one_world, s.hero(who[1]))]["counts"])) and not said.contains("{c"), "each counts the way it is done where they were raised", said.right(700))
