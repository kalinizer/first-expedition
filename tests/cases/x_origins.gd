extends TestCase
## Where a technique comes from, how that grows in the telling, and schools nobody knows any more put together from what is left.


func title() -> String:
	return "A technique carries where it came from, and a lost school can be put together again"


func run() -> void:
	_tables()
	_told()
	_puzzles()
	_found()
	_ours()
	_saved()
	finished = true


func _account(seed_value: int = 23) -> GameSession:
	var s: GameSession = account(seed_value)
	calm(s)
	for h: HeroData in s.heroes:
		h.personality_traits.clear()
		h.fused_skills.clear()
		h.weapon["kind"] = "sword"
		h.skill_proficiencies["basic_swordsmanship"] = 600
		h.expeditions = 9
		h.fatigue = 0.0
	return s


func _tables() -> void:
	var t: Dictionary = Origins.table()
	var bad: Array[String] = []
	for id: String in t["traces"]:
		for x: String in t["traces"][id]["fits"]:
			if not (Forms.table()[t["traces"][id]["part"]] as Dictionary).has(x):
				bad.append(id + "/" + x)
	for c: String in t["creeds"]:
		if not (Deeds.table()["kinds"] as Dictionary).has(c) or not Habits._key("%s/%s" % [t["creeds"][c]["way"][0], t["creeds"][c]["way"][1]]):
			bad.append(c)
	for part: String in ["when", "then"]:
		for x: String in Forms.table()[part]:
			if Origins._fitting(part, x).size() < 2:
				bad.append("only one trace for " + x)
	check(bad.is_empty(), "every trace and every story belongs to something there is", str(bad))


func _told() -> void:
	var s: GameSession = _account()
	var m: HeroData = s.heroes[0]
	Folk.book(s)
	Deeds.note(s, "boss", [m.hero_id], {"by": "the Hobgoblin Chieftain", "floor": 5, "saw": ids(s)})
	var form: String = "form:sword:block:bleed:slow:3"
	m.fused_skills.append(form)
	Schools._learned(s, m, s.heroes[1], form)
	var id: String = Schools.all(s).keys()[0]
	var tale: Dictionary = Schools.all(s)[id].get("tale", {})
	check(tale.get("creed", "") == "boss" and str(tale.get("line", "")).contains("Hobgoblin Chieftain") and not (str(tale["line"]) + str(tale["big"])).contains("{"), "a school is told by what its founder went through", str(tale))
	check(Schools.all(s)[id]["ways"].get("boss", {}).has("care"), "and that is copied there too", str(Schools.all(s)[id]["ways"]))
	var p: HeroData = s.heroes[1]
	same(int(p.handed[p.fused_skills[0]]["told"]), 0, "from the founder they hear it as it was")
	var rng: DeterministicStream = DeterministicStream.derive(3, "FORM", 1)
	var grown: int = 0
	for i: int in 200:
		grown += Origins.retold(s, p, p.fused_skills[0], id, rng)
	check(grown > 30 and grown < 95, "from a pupil it is sometimes a little more", "%d of 200" % grown)
	p.handed[p.fused_skills[0]]["told"] = 3
	var theirs: String = p.fused_skills[0]
	check(Origins.told(s, p, theirs) != "" and Origins.told(s, p, theirs) != Origins.told(s, m, form), "and in the end it is another story")
	check(Schools.whence(s, p, theirs).contains(Origins.told(s, p, theirs)), "which is on their page as they tell it")
	same(Schools.sound(Schools.all(s))[id].get("tale", {}), tale, "it goes into a save")
	same(Schools.sound({id: Schools.all(s)[id].merged({"tale": {"creed": 4}}, true)})[id].get("tale", {}), {}, "and nonsense out of one is dropped")


## Whatever turns up: all its traces together leave one answer, and no trace speaks against that.
func _puzzles() -> void:
	var n: int = 0
	var bad: Array[String] = []
	var sizes: Dictionary = {}
	for w: String in Forms.table()["arms"]:
		for i: int in 40:
			var s: GameSession = GameSession.new()
			var rng: DeterministicStream = DeterministicStream.derive(i, "LOST", hash(w) % 1000)
			var id: String = Origins._open(s, {"name": "x", "founder": "y", "weapon": w, "form": Origins._any(w, rng), "school": ""}, rng)
			var row: Dictionary = Origins.lost(s)[id]
			for k: int in 2:
				var part: String = ["when", "then"][k]
				var left: Array = row[part].filter(func(x: String) -> bool:
					return (row["traces"] as Array).all(func(t: String) -> bool: return Origins.table()["traces"][t]["part"] != part or (Origins.table()["traces"][t]["fits"] as Array).has(x)))
				if left != [Forms.part(row["form"], 2 + k)] or (row[part] as Array).size() < 3:
					bad.append("%s %s: %s of %s by %s" % [row["form"], part, left, row[part], row["traces"]])
			n += 1
			sizes[row["traces"].size()] = int(sizes.get(row["traces"].size(), 0)) + 1
	check(bad.is_empty(), "%d lost schools: what is left of each fits one technique and no other" % n, str(bad.slice(0, 3)))
	check(sizes.keys().min() >= 2 and sizes.keys().max() <= 8, "and it takes a handful of traces", str(sizes))


func _found() -> void:
	var s: GameSession = _account()
	Folk.book(s)
	var told: int = 0
	var left: int = 1
	for i: int in 60:
		var r: Dictionary = {"outcome": "clear", "floor": 6, "survivors": ids(s)}
		Origins.after(s, r)
		told += int(r.has("lost_trace"))
		if not Origins.lost(s).is_empty():
			left = Origins.lost(s).values()[0]["traces"].size()
	check(told >= 3 and left == 0 and Origins.lost(s).size() == 1, "traces turn up on floors that are won, one school at a time", "%d, %d left" % [told, left])
	var low: Dictionary = {"outcome": "clear", "floor": 2, "survivors": ids(s)}
	Origins.after(s, low)
	check(not low.has("lost_trace"), "and not on the first floors")
	var id: String = Origins.lost(s).keys()[0]
	var row: Dictionary = Origins.lost(s)[id]
	var h: HeroData = s.heroes[0]
	var when: String = Forms.part(row["form"], 2)
	var then: String = Forms.part(row["form"], 3)
	var other: String = row["then"].filter(func(x: String) -> bool: return x != then)[0]
	var r: Dictionary = s.try_school(id, h.hero_id, when, other)
	check(r["ok"] and not r["right"] and h.fatigue > 0.0 and h.fused_skills.is_empty(), "the wrong way costs them a hard day")
	check(not s.try_school(id, h.hero_id, when, other)["ok"], "and is not tried twice")
	check(not s.try_school(id, h.hero_id, "nonsense", then)["ok"], "nor is what nobody suggested")
	r = s.try_school(id, h.hero_id, when, then)
	check(r["right"] and Forms.of(h).size() == 1 and Origins.lost(s).is_empty(), "the right way: they have it", str(r))
	var school: String = Schools.of(s, h.fused_skills[0])
	check(school != "" and Schools.all(s)[school]["name"] == row["name"] and not Deeds.all(s).filter(func(d: Dictionary) -> bool: return d["kind"] == "revived").is_empty(), "the school is there again, and it is talked about")
	check(not Schools.shows(h, s.heroes[1]).is_empty() and not Schools.whence(s, h, h.fused_skills[0]).contains("%"), "and can be taught", Schools.whence(s, h, h.fused_skills[0]))


func _ours() -> void:
	var s: GameSession = _account()
	Folk.book(s)
	var m: HeroData = s.heroes[0]
	var form: String = "form:sword:block:push:slow:3"
	m.fused_skills.append(form)
	Schools._learned(s, m, s.heroes[1], form)
	for h: HeroData in s.heroes:
		h.fused_skills.clear()
		h.fatigue = 100.0
		h.arrived_day = 0
	s.clock.hours += 48
	Schools.dawn(s)
	same(Origins.lost(s).size(), 1, "one of our own that is over can be put together too")
	var id: String = Origins.lost(s).keys()[0]
	var before: int = Origins.lost(s)[id]["traces"].size()
	check(s.ask_school(id, s.heroes[2].hero_id)["ok"] and Origins.lost(s)[id]["traces"].size() == before - 1 and not s.ask_school(id, s.heroes[2].hero_id)["ok"], "somebody who was here then remembers one thing")
	s.heroes[3].arrived_day = s.clock.day() + 1
	check(not s.ask_school(id, s.heroes[3].hero_id)["ok"], "somebody who came later does not")
	s.heroes[1].fused_skills.append(form)
	Schools.dawn(s)
	Origins.dawn(s)
	check(Origins.lost(s).is_empty(), "when somebody knows it again it is not lost")


func _saved() -> void:
	var s: GameSession = _account()
	for i: int in 20:
		Origins.after(s, {"outcome": "clear", "floor": 6, "survivors": ids(s)})
	var t: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(var_to_bytes(t.mesh) == var_to_bytes(s.mesh) and not Origins.lost(s).is_empty(), "what was found is still there after loading")
	var a: Dictionary = {"outcome": "clear", "floor": 6, "survivors": ids(s)}
	var b: Dictionary = a.duplicate(true)
	for i: int in 10:
		Origins.after(s, a)
		Origins.after(t, b)
	same(a, b, "and what turns up next is the same")
