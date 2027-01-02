extends TestCase
## Mornings that come back, and people who speak to each other about what has happened.

const TESTED_DAYS: int = 30


func title() -> String:
	return "Mornings and talk: chains, the dead in them, exchanges about what is true"


func run() -> void:
	_every_event()
	_every_way()
	_the_dead()
	_order()
	_saved()
	_older_saves()
	_reads_only()
	_not_too_many()
	_exchanges_are_whole()
	_said_when_true()
	_no_light_word()
	_no_repeats()
	finished = true


static func rows() -> Array:
	return (Tables.table("events")["events"] as Array).filter(func(e: Dictionary) -> bool: return e["when"] == "dawn")


## A settlement with means, ten people, and one buried who was known to all but the last.
static func town(seed_value: int, pulls: int = 8) -> GameSession:
	var s: GameSession = account(seed_value, pulls)
	calm(s)
	for id: String in CitadelState.rows():
		s.citadel.levels[id] = maxi(1, s.citadel.level(id))
	s.citadel.gold = 60000
	s.citadel.scrap = 50
	s.citadel.rations = 400.0
	s.floors_cleared = 3
	s.clock.hours += 24 * TESTED_DAYS
	s.decision = {}
	s.bonds.ties.clear()
	s.bonds.closeness.clear()
	for h: HeroData in s.heroes:
		h.arrived_day = 1
	return s


static func die(s: GameSession, h: HeroData, day: int = -1, floor_num: int = 2) -> void:
	s.memorial.record_death(h, "x", s.clock.day() if day < 0 else day, "Killed by a goblin, Floor %d" % floor_num if floor_num > 0 else "Did not come out of the Promotion Chamber", floor_num,
		{"killer": "goblin", "mourners": s._grieve(h, "")})
	s._remove(h)
	s.bonds.forget(h.hero_id)


## Makes a condition true of somebody, so that every event can be tried whoever the seed brought.
static func become(s: GameSession, h: HeroData, c: Dictionary, with: HeroData, dead: Dictionary, m_who: HeroData) -> void:
	for k: String in c:
		var v: Variant = c[k]
		match k:
			"trait":
				h.personality_traits.assign([v[0]])
			"not_trait":
				h.personality_traits.assign([] as Array[String])
			"trauma":
				h.trauma = v[0]
			"polarity":
				h.faction_polarity = v[0]
			"catastrophe":
				s.world_of(h).catastrophe_type = v[0]
			"voice", "in_memory", "before_dead", "arrived_counted":
				pass
			"station", "station_not":
				h.station = v[0] if k == "station" else "barracks"
			"days_over":
				h.arrived_day = s.clock.day() - int(v)
			"days_under", "after_dead":
				h.arrived_day = s.clock.day() - 1
			"hurt":
				if v:
					h.add_injury("deep_gash", Wounds.LIGHT, "x")
			"grieving":
				s.mourning[h.hero_id] = 40
				s.grief_for[h.hero_id] = {"id": dead.get("id", "x"), "name": "x", "kind": "friend", "weight": 1.0}
			"inherited":
				if v:
					h.weapon["owner"] = "Osk Venn"
					h.weapon["owner_id"] = "somebody"
			"marked":
				h.lasting_marks.assign(["old_scar"])
			"teaches":
				pass                      # the pupil brings it about
			"pupil":
				h.lessons = {"id": with.hero_id, "name": with.given_name(), "what": with.main_skill(), "hours": 3, "day": 1, "art": "", "learned": 0, "given": "", "past": false}
			"home_gone":
				s.collapsed[s.world_of(h).dimension_id] = true
			"mark":
				h.dormant_engraving = str((Tables.table("engravings")["engravings"] as Dictionary).keys()[0]) if h.dormant_engraving == "" else h.dormant_engraving
				h.engraving_awake = v == "awake"
			"apt":
				for t: String in v:
					h.artisan_aptitudes[t] = 90
			"memory":
				h.memories.assign([{"kind": v, "day": s.clock.day() - 1, "who": m_who.given_name(), "who_id": m_who.hero_id, "floor": 2, "what": "a handcart", "foe": "goblin", "foe_name": "a goblin", "star": 2}])
			"fresh_wound", "finder":
				pass
			"worn_out", "cannot_stop":
				h.expeditions = int(Enough.table()["worn"])
				h.personality_traits.assign(["Proud"] if k == "cannot_stop" else ["Cautious"])
			"tie":
				if v != "none":
					s.bonds.bind(h, with, v, "t", "t")
			"tie_not":
				pass
			"same_home":
				if v:
					h.home_dimension_id = with.home_dimension_id
			"stronger":
				h.level = with.level + int(v)
			_:
				var number: String = k.trim_suffix("_over").trim_suffix("_under")
				h.set(number, v)


## The event in front of the Master, {} when it cannot be brought about.
static func cast(e: Dictionary, seed_value: int) -> GameSession:
	var s: GameSession = town(seed_value)
	var c: Dictionary = e["cast"]
	var dead: Dictionary = {}
	if c.has("dead"):
		die(s, s.heroes[6], s.clock.day() - maxi(3, int(c["dead"].get("since", 0))))
		dead = s.memorial.fallen[-1]
		if c["dead"].has("asked"):
			dead["asked"] = true
		if c["dead"].has("said"):
			dead["last_words"] = "Is everyone out?"
	var base: Dictionary = c.get("base", {})
	s.floors_cleared = maxi(s.floors_cleared, int(base.get("floors_over", 0)))
	s.clock.hours += 24 * maxi(0, int(base.get("day_over", 0)) - s.clock.day())
	if base.has("village_over"):
		s.village["somebody"] = {"name": "Somebody", "founder": "somebody", "who": "Somebody", "world": 0, "folk": int(base["village_over"]) + 1, "day": 1, "mourns": 0}
	if base.has("season"):
		if not HomeDimension.planned(s.citadel.dimension) or not Year.turns(s.citadel.dimension):
			for i: int in range(1, 60):
				if HomeDimension.planned(HomeDimension.roll(i)) and Year.turns(HomeDimension.roll(i)):
					s.citadel.dimension = HomeDimension.roll(i)
					break
		for i: int in 200:
			if (base["season"] as Array).has(Year.name_at(s.root, s.clock.hours)):
				break
			s.clock.hours += 24
	if (c.get("base", {}) as Dictionary).has("dead_over"):
		for i: int in int(c["base"]["dead_over"]):
			die(s, s.heroes[-1], 5)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	if base.has("follower"):
		s.hearth["follower"] = {"day": s.clock.day(), "kind": "goblin"}
	if base.has("find"):
		s.hearth["finds"] = {"open": {"id": base["find"], "day": s.clock.day(), "floor": 2, "who": a.hero_id}, "kept": []}
	become(s, a, c["subject"], b, dead, b)
	if c.has("friend"):
		become(s, b, c["friend"], a, dead, b)
	return s


## Answers a morning and checks that nothing in it was left open.
func _look(s: GameSession, where: String) -> bool:
	var d: Dictionary = s.decision
	var words: Array = [d["title"], d["text"]]
	for c: Dictionary in s.decision_choices():
		words.append_array([c["label"], c["hint"]])
	for w: String in words:
		if w.contains("{") or w.contains("}") or w == "":
			check(false, "%s has no gap in its text" % where, w)
			return false
	return true


func _put(s: GameSession, found: Dictionary) -> void:
	s.decision = {}
	s.set("decision", found.duplicate(true))
	var e: Dictionary = Chains.row(found["id"])
	s.decision["title"] = str(e["title"]).format(found["values"])
	s.decision["text"] = str(e["text"]).format(found["values"])


func _every_event() -> void:
	var all: Array = Tables.table("events")["events"]
	check(all.size() >= 100, "there are %d events" % all.size())
	var roots: Array = rows().filter(func(e: Dictionary) -> bool: return Chains.leads_on(e) and not e.has("step"))
	check(roots.size() >= 20, "%d of them begin something" % roots.size())
	var bad: Array[String] = []
	var answers: int = 0
	for e: Dictionary in rows():
		if not e.has("cast"):
			continue
		for i: int in (e["choices"] as Array).size():
			var s: GameSession = cast(e, 2201)
			var found: Dictionary = CourtyardEvents._find(e["id"], s, DeterministicStream.new(1))
			if found.is_empty():
				bad.append("%s never happens" % e["id"])
				break
			found["id"] = e["id"]
			_put(s, found)
			var c: Dictionary = s.decision_choices()[i]
			if not _look(s, e["id"]) or s.choice_problem(c) != "" or not s.resolve_decision(c["id"])["ok"]:
				bad.append("%s %s" % [e["id"], c["id"]])
				continue
			answers += 1
			if s.threads.is_empty() == c.has("next"):
				bad.append("%s %s: what comes of it" % [e["id"], c["id"]])
			if s.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("{")):
				bad.append("%s %s: the log" % [e["id"], c["id"]])
	for e: Dictionary in all:
		if not (e["choices"] as Array).any(func(c: Dictionary) -> bool: return not (c.has("gold") or c.has("gold_each") or c.has("rations") or c.has("scrap"))):
			bad.append("%s has nothing for an empty chest" % e["id"])
	check(bad.is_empty() and answers > 100, "each new one can happen, and each answer can be given (%d)" % answers, str(bad))


## Makes the first ways of a thread untrue and this one true, and lets it come due.
func _bring(s: GameSession, w: Dictionary) -> void:
	var t: Dictionary = s.threads[-1]
	var a: HeroData = s.hero(t["subject"])
	var b: HeroData = s.hero(t["friend"])
	for x: Array in [["subject", a, b], ["friend", b, a]]:
		if w.get(x[0]) is Dictionary and x[1] != null:
			become(s, x[1], w[x[0]], x[2], {}, x[1])
		elif w.get(x[0], "") == "dead":
			die(s, x[1])
		elif w.get(x[0], "") == "gone":
			s.send_away(x[1], "Somebody", "P2W Tyrant")
	if w.get("lost", false):
		die(s, s.heroes[-1])
	if w.get("stand_in", {}) is Dictionary and (w.get("stand_in", {}) as Dictionary).has("trait"):
		for h: HeroData in s.heroes:
			if h != a:
				h.personality_traits.assign([w["stand_in"]["trait"][0]])


func _every_way() -> void:
	var bad: Array[String] = []
	var ends: int = 0
	var queue: Array = []                    # [event id, how to get there: a list of [event, choice, way]]
	for e: Dictionary in rows():
		if e.has("cast") and Chains.leads_on(e):
			queue.append([e, []])
	while not queue.is_empty():
		var x: Array = queue.pop_front()
		var e: Dictionary = x[0]
		for c: Dictionary in e["choices"]:
			if not c.has("next"):
				ends += int(not (x[1] as Array).is_empty())
				continue
			for w: Dictionary in c["next"]["ways"]:
				var path: Array = (x[1] as Array) + [[e["id"], c["id"], w]]
				if _walk(path, bad):
					queue.append([Chains.row(w["id"]), path])
	check(bad.is_empty() and ends > 100, "every way of every chain is reached, to all its %d ends" % ends, "\n       ".join(bad))


## Plays a chain from its first morning. True when it got where the path leads, and every answer there can be given.
func _walk(path: Array, bad: Array[String]) -> bool:
	var where: String = "%s %s > %s" % [path[-1][0], path[-1][1], path[-1][2]["id"]]
	for seed_value: int in range(2300, 2340):    # odds need another account now and then
		var s: GameSession = cast(Chains.row(path[0][0]), seed_value)
		var found: Dictionary = CourtyardEvents._find(path[0][0], s, DeterministicStream.new(1))
		found["id"] = path[0][0]
		var there: bool = true
		for step: Array in path:
			_put(s, found)
			if not s.resolve_decision(step[1])["ok"] or s.threads.is_empty():
				bad.append(where + ": cannot be answered")
				return false
			_bring(s, step[2])
			s.clock.hours += 24 * (int(s.threads[-1]["due"]) - s.clock.day())
			if step[2].get("subject", "") is String and step[2].get("subject", "") != "dead" and step[2].get("friend", "") is String and step[2].get("friend", "") != "dead" and not step[2].get("lost", false):
				if not Chains.due(s, s.clock.day() - 1).is_empty():
					bad.append(where + ": comes before its day")
			for f: Dictionary in s.memorial.fallen:      # light ones wait for the mourning to be over, which is tried elsewhere
				if Chains.row(step[2]["id"]).has("light"):
					f["day"] = mini(int(f["day"]), s.clock.day() - 10)
			found = Chains.due(s, s.clock.day())
			if found.get("id", "") != step[2]["id"]:
				there = false
				break
			if step != path[-1]:
				Chains.tidy(s, found)
		if not there:
			continue
		var choices: Array = Chains.row(found["id"])["choices"]
		for i: int in choices.size():
			var t: GameSession = GameSession.from_dict(s.to_dict())
			t.citadel.gold = 60000
			t.citadel.rations = 200.0
			t.citadel.scrap = 50
			Chains.tidy(t, found)
			if not t.threads.is_empty():
				bad.append(where + ": still open once it has come back")
			_put(t, found)
			if not _look(t, where) or not t.resolve_decision(choices[i]["id"])["ok"] or t.notes.any(func(n: Dictionary) -> bool: return str(n["text"]).contains("{")):
				bad.append("%s, %s" % [where, choices[i]["id"]])
		return true
	bad.append(where + ": never reached")
	return false


## Whoever dies or leaves in the middle of anything, at any step: no event speaks of them as if they were here.
func _the_dead() -> void:
	var bad: Array[String] = []
	var sad: int = 0
	var silent: int = 0
	for e: Dictionary in rows():
		if not e.has("cast"):
			continue
		for c: Dictionary in e["choices"]:
			if not c.has("next"):
				continue
			for who: String in ["subject", "friend"]:
				for how: String in ["dead", "gone"]:
					var s: GameSession = cast(e, 2202)
					var found: Dictionary = CourtyardEvents._find(e["id"], s, DeterministicStream.new(1))
					found["id"] = e["id"]
					_put(s, found)
					s.resolve_decision(c["id"])
					var id: String = s.threads[0][who]
					if id == "":
						continue
					if how == "dead":
						die(s, s.hero(id))
					else:
						s.send_away(s.hero(id), "Somebody", "P2W Tyrant")
					s.clock.hours += 24 * 40
					var back: Dictionary = Chains.due(s, s.clock.day())
					if back.is_empty():
						silent += 1
						Chains.tidy(s, {})
						if not s.threads.is_empty():
							bad.append("%s %s: waits for somebody %s" % [e["id"], c["id"], how])
						continue
					sad += 1
					var says: bool = (c["next"]["ways"] as Array).any(func(w: Dictionary) -> bool: return w["id"] == back["id"] and w.get(who, "") is String and w.get(who, "") == how)
					if not says or back["subject"] == id or back["friend"] == id:
						bad.append("%s %s: %s is %s and %s takes no notice" % [e["id"], c["id"], who, how, back["id"]])
	check(bad.is_empty() and sad > 15 and silent > 15, "the dead and the departed are noticed at every step (%d other mornings, %d that do not come)" % [sad, silent], str(bad))


func _loan(seed_value: int) -> GameSession:
	var s: GameSession = cast(Chains.row("loan"), seed_value)
	var found: Dictionary = CourtyardEvents._find("loan", s, DeterministicStream.new(1))
	found["id"] = "loan"
	_put(s, found)
	return s


func _order() -> void:
	var s: GameSession = _loan(2203)
	var who: String = s.decision["subject"]
	s.resolve_decision("give")
	check(not Chains.can_begin(s, Chains.row("loan")), "the same story does not begin twice at once")
	check(Chains.can_begin(s, Chains.row("box")) and Chains.can_begin(s, Chains.row("scar_story")), "another can")
	for i: int in Chains.MOST:
		s.threads.append(s.threads[0].merged({"chain": "x%d" % i, "due": 9999}, true))
	check(not Chains.can_begin(s, Chains.row("box")) and Chains.can_begin(s, Chains.row("scar_story")), "but not with %d open, while single mornings go on" % Chains.MOST)
	s.threads.resize(1)
	var due: int = s.threads[0]["due"]
	check(Chains.due(s, due - 1).is_empty(), "it does not come before its day")
	var back: Dictionary = Chains.due(s, due)
	check(back.get("subject", "") == who and back.get("chain", "") == "loan", "and then it is about the same person")
	s.clock.hours += 24 * 30
	same(Chains.due(s, s.clock.day()).get("id", ""), back.get("id", "x"), "waiting for a better morning does not change what it is")
	var light: GameSession = cast(Chains.row("dice"), 2204)
	var found: Dictionary = CourtyardEvents._find("dice", light, DeterministicStream.new(1))
	found["id"] = "dice"
	_put(light, found)
	light.resolve_decision("back")
	var keep: Array = [light.threads[0]["subject"], light.threads[0]["friend"]]
	light.clock.hours += 24 * 12
	check(not Chains.due(light, light.clock.day()).is_empty(), "the game behind the smithy comes back")
	die(light, light.heroes.filter(func(h: HeroData) -> bool: return not keep.has(h.hero_id))[0])
	var step: String = "stray_ham"
	light.threads.assign([light.threads[0].merged({"chain": "stray", "event": "stray", "choice": "stay"}, true)])
	for day: int in 40:                      # whichever of the two it is, the light one is not told now
		light.threads[0]["since"] = day
		if Chains.due(light, light.clock.day()).get("id", "") == step:
			step = "told"
	check(step != "told", "nothing light is brought up beside a fresh death")
	var word: GameSession = _loan(2205)
	word.decision["id"] = "box_back"
	var who_kept: String = word.decision["subject"]
	word.resolve_decision("leave")
	var lines: Array[String] = word.memory_lines(who_kept)
	check(lines.any(func(l: String) -> bool: return l.contains("You kept your word about the box")), "a word kept is remembered", str(lines))


## Two weeks from the middle of a chain, once straight on and once through a save every morning.
func _saved() -> void:
	var s: GameSession = _loan(2206)
	s.note_level()                       # cast() sets the floors by hand, and a save works out the beds they add
	s.resolve_decision("give")
	var t: GameSession = GameSession.from_dict(bytes_to_var(bytes(s)))
	check(t.threads == s.threads and t.recent == s.recent, "a save keeps what is still to come back")
	var told: Array = [[], []]
	for day: int in 16:
		t = GameSession.from_dict(bytes_to_var(bytes(t)))
		for i: int in 2:
			var x: GameSession = [s, t][i]
			x.wait_until_dawn()
			if not x.decision.is_empty():
				told[i].append(x.decision["id"])
				for c: Dictionary in x.decision_choices():
					if x.choice_problem(c) == "" and x.resolve_decision(c["id"])["ok"]:
						break
	check(told[0] == told[1] and (told[0] as Array).any(func(id: String) -> bool: return id.begins_with("loan_")), "and goes on the same", str(told))
	check(bytes(s) == bytes(t), "to the last number")


func _older_saves() -> void:
	var s: GameSession = town(2207)
	var d: Dictionary = s.to_dict()
	d.erase("threads")
	d.erase("recent")
	var t: GameSession = GameSession.from_dict(d)
	check(t.threads.is_empty() and t.recent.is_empty(), "a save from before has nothing to come back")
	t.wait_until_dawn()
	check(t.clock.day() > s.clock.day(), "and wakes up all the same")
	s.threads.append({"chain": "x", "event": "no such morning", "choice": "x", "since": 1, "due": 2, "subject": s.heroes[0].hero_id, "friend": "", "values": {}})
	Chains.tidy(s, Chains.due(s, s.clock.day()))
	check(s.threads.is_empty(), "a story this version does not know is let go")


func _reads_only() -> void:
	var s: GameSession = _loan(2208)
	s.resolve_decision("give")
	s.clock.hours += 24 * 11
	var before: PackedByteArray = bytes(s)
	for i: int in 20:
		CourtyardEvents.roll(s, s.clock.day() + i)
	for a: HeroData in s.heroes:
		for b: HeroData in s.heroes:
			if a != b:
				Talk.between(s, a, b)
	check(bytes(s) == before, "looking for a morning or a conversation changes nothing")


## Measured on the build before the chains with the same kind of account: 0.35 a day.
func _not_too_many() -> void:
	var mornings: int = 0
	var days: int = 0
	var kinds: Dictionary = {}
	var again: Array[String] = []
	var ends: int = 0
	for seed_value: int in range(2211, 2227):      # eight accounts are too few: 29 to 40 kinds by luck alone
		var s: GameSession = account(seed_value, 7)
		var last: Dictionary = {}
		for day: int in 50:
			s.citadel.rations = 100.0
			s.citadel.gold = 20000
			for h: HeroData in s.heroes:
				h.loyalty = maxf(h.loyalty, 45.0)
			s.wait_until_dawn()
			days += 1
			if s.decision.is_empty():
				continue
			mornings += 1
			var id: String = s.decision["id"]
			kinds[id] = true
			ends += int(id.begins_with("past_") and id.ends_with("_three"))
			if not s.decision.has("chain") and last.has(id) and s.clock.day() - int(last[id]) < int(CourtyardEvents.REST[id]):
				again.append(id)
			last[id] = s.clock.day()
			for c: Dictionary in s.decision_choices():
				if s.choice_problem(c) == "" and s.resolve_decision(c["id"])["ok"]:
					break
	var rate: float = float(mornings) / days
	check(rate > 0.2 and rate < 0.45, "a morning in three asks something, as before (%.2f a day)" % rate)
	check(kinds.size() >= 45 and again.is_empty(), "and seldom the same thing: %d kinds in %d mornings" % [kinds.size(), mornings], str(again))
	check(ends >= 16, "in fifty days somebody in most settlements comes to the end of their own story (%d in 16)" % ends)


# ------------------------------------------------------------------ talk

func _exchanges_are_whole() -> void:
	var t: Dictionary = Talk.table()
	var bad: Array[String] = []
	var ids: Dictionary = {}
	for r: Dictionary in t["exchanges"]:
		ids[r["id"]] = true
		if (r["lines"] as Array).size() < 2 or (r["lines"] as Array).size() > 4:
			bad.append("%s has %d lines" % [r["id"], r["lines"].size()])
		if not (r["lines"] as Array).any(func(l: Array) -> bool: return l[0] == "a") or not (r["lines"] as Array).any(func(l: Array) -> bool: return l[0] == "b"):
			bad.append("%s is said by one person" % r["id"])
		for l: Array in r["lines"]:
			if l[1] is Dictionary:
				for k: String in l[1]:
					if k != "" and Traits.row(k).is_empty() and not (Tables.table("heroes")["traumas"] as Dictionary).has(k):
						bad.append("%s: nobody is %s" % [r["id"], k])
				if not (l[1] as Dictionary).has(""):
					bad.append("%s has nothing for everybody else" % r["id"])
		if str(r["about"]).begins_with("answer:"):
			var of: PackedStringArray = str(r["about"]).split(":")
			if not (Chains.row(of[1]).get("choices", []) as Array).any(func(c: Dictionary) -> bool: return c["id"] == of[2]):
				bad.append("%s is about no answer there is" % r["id"])
	check(ids.size() == (t["exchanges"] as Array).size() and ids.size() >= 60 and bad.is_empty(), "%d exchanges of two to four lines" % ids.size(), str(bad))


## Two people, and what each subject needs to be true.
func _scene(about: String, row: Dictionary) -> Array:
	var s: GameSession = town(2221, 5)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	for h: HeroData in s.heroes:
		h.memories.clear()
		h.fed = 0.4
	var gone: HeroData = s.heroes[4]
	var day: int = s.clock.day()
	var dead: Dictionary = {}
	if (row.get("b", {}) as Dictionary).get("in_memory", false):
		return []
	var mem: Dictionary = {"kind": about, "day": day, "who": b.given_name(), "who_id": b.hero_id, "floor": 2, "what": "a handcart", "star": 2, "foe": "goblin", "foe_name": "a goblin"}
	match about:
		"death", "old_death", "chamber":
			die(s, gone, day - (10 if about == "old_death" else 0), 0 if about == "chamber" else 2)
			dead = s.memorial.fallen[-1]
			for h: HeroData in [a, b]:
				if (row.get("a" if h == a else "b", {}) as Dictionary).get("saw_dead", false):
					h.memories.append({"kind": "saw_die", "day": day, "who": gone.given_name(), "who_id": gone.hero_id, "floor": 2})
		"bed":
			s.memorial.record_death(gone, "x", day, "at home", 0, {"way": "home"})
			s._remove(gone)
		"altar":
			s.memorial.record_death(gone, "x", day, AltarDescent.rules()["cause"], 0)
			s._remove(gone)
		"pad":
			s.memorial.record_death(gone, "x", day, "Synthesised into " + s.heroes[3].hero_name, 0)
			s._remove(gone)
		"won", "lost", "told":
			var squad: Array = [b.hero_id] if about == "told" else [a.hero_id, b.hero_id]
			Talk.after_fight(s, {"survivors": squad, "dead": [], "floor": 2, "outcome": "evacuated" if about == "lost" else "clear", "timeline": []})
		"refusal":
			Talk.note(s, "refusal", b.hero_id)
		"breakdown":
			Talk.note(s, "breakdown", b.hero_id)
		"gift", "gift_plain":
			Talk.note(s, about, a.hero_id, "", {"what": "Good Boots"})
		"duel", "spar":
			Talk.note(s, about, a.hero_id, b.hero_id)
		"saved", "first_kill", "promoted", "trace", "surpassed":
			a.memories.append(mem)
		"lost_teacher", "lost_pupil":
			a.memories.append(mem.merged({"kind": "taught_by" if about == "lost_teacher" else about, "who": "Osk", "who_id": "x"}, true))
		"feud":
			s.bonds.bind(a, b, "sworn_enemies", "t", "t")
		"friends":
			s.bonds.bind(a, b, "bonded", "t", "t")
		"rivals":
			s.bonds.bind(a, b, "rivals", "t", "t")
		"lesson":
			become(s, b, {"pupil": true}, a, {}, a)
		"wound":
			b.add_injury("deep_gash", Wounds.LIGHT, "x")
		"hungry":
			s.citadel.rations = 2.0
		"meal_bad", "meal_good":
			for h: HeroData in [a, b]:
				h.fed = 0.1 if about == "meal_bad" else 0.8
		"crowded":
			s.citadel.levels["barracks"] = 0
			while not s.overcrowded() and s.heroes.size() < 60:
				s.heroes.append(HeroData.from_dict(s.heroes[2].to_dict()))
		"newcomer":
			a.arrived_day = day
			if (row.get("b", {}) as Dictionary).has("buried_somebody"):
				die(s, gone, day - 10)
				s.mourning.clear()
		"home":
			a.home_dimension_id = b.home_dimension_id
		"land_gone":
			s.collapsed[s.world_of(a).dimension_id] = true
		"kept":
			b.kept = {"from": "Osk", "from_id": "x", "saying": "Slow is still going.", "art": "", "learned": 0.0, "state": "", "drilled": true, "idle": 0}
		"sent":
			s.send_away(gone, "Somebody", "P2W Tyrant")
		"post":
			a.station = (row.get("a", {}) as Dictionary).get("station", ["yard"])[0]
			b.station = a.station
	if about.begins_with("why_fell:"):
		s.traces[str(int(WhyUs.table()["theories"][about.get_slice(":", 1)]["ends"]))] = {"day": day, "who": "x"}
	if about.begins_with("answer:"):
		var of: PackedStringArray = about.split(":")
		var e: Dictionary = Chains.row(of[1])
		var pair: Array = [b, a] if row.get("as", "") == "friend" else [a, b]
		s.decision = CourtyardEvents._event(pair[0], pair[1] if str(e["text"]).contains("{friend}") else null, {"price": 900, "world": s.world_of(pair[0]).world_name})
		s.decision["id"] = of[1]
		Talk.answered(s, of[2])
		s.decision = {}
	become(s, a, row.get("a", {}), b, dead, b)
	become(s, b, row.get("b", {}), a, dead, a)
	for h: HeroData in [a, b] if about.begins_with("why") else []:      # what somebody believes follows from who they are as well
		var think: String = about.get_slice(":", 1) if about.contains(":") and h == a else str((row.get("a" if h == a else "b", {}) as Dictionary).get("theory", [""])[0])
		var found: Dictionary = s.traces
		s.traces = {}
		h.personality_traits.clear()
		h.trauma = ""
		h.star_rank = 3 if think == "needed" else 1
		for i: int in 4000:
			if (think == "" or WhyUs.theory(s, h) == think) and (h == b or WhyUs.talked(s, a)):
				break
			h.hero_id = "%s%d" % ["a" if h == a else "b", i]
		s.traces = found
	for h: HeroData in [a, b]:              # how somebody talks follows from who they are, so look for somebody who talks like that
		var want: Array = (row.get("a" if h == a else "b", {}) as Dictionary).get("voice", [])
		if (row.get("a" if h == a else "b", {}) as Dictionary).has("saw_dead") and not row["a" if h == a else "b"]["saw_dead"]:
			h.memories.assign(h.memories.filter(func(m: Dictionary) -> bool: return m["kind"] != "saw_die"))
		if not want.is_empty() and not want.has(Nature.voice(h)):
			return []
	return [s, a, b]


func _said_when_true() -> void:
	var bad: Array[String] = []
	var tried: int = 0
	var plain: GameSession = town(2221, 5)
	for h: HeroData in plain.heroes:
		h.memories.clear()
		h.fed = 0.4
		h.station = "barracks"
		h.weapon.erase("owner")
		h.engraving_awake = false
		h.stress = 0.0
		h.fatigue = 0.0
	plain.recent.clear()
	var open: Dictionary = {}
	for a: HeroData in plain.heroes:
		for b: HeroData in plain.heroes:
			if a != b:
				for o: Dictionary in Talk.open_to(plain, a, b):
					open[o["row"]["about"]] = true
	for about: String in open:
		if not about in ["home", "lands", "why"]:            # where they are from, and why they are here
			bad.append("%s, and nothing has happened" % about)
	for r: Dictionary in Talk.table()["exchanges"]:
		var x: Array = _scene(r["about"], r)
		if x.is_empty():
			continue
		var s: GameSession = x[0]
		var hits: Array = Talk.open_to(s, x[1], x[2]).filter(func(o: Dictionary) -> bool: return o["row"]["id"] == r["id"])
		if hits.is_empty():
			bad.append("%s is never said" % r["id"])
			continue
		tried += 1
		for t: String in Traits.table()["traits"]:         # everybody's way of saying it
			for h: HeroData in [x[1], x[2]]:
				h.personality_traits.assign([t])
			for l: Dictionary in Talk.said_by(r, hits[0]["topic"], x[1], x[2]):
				if str(l["text"]).contains("{") or str(l["text"]).strip_edges() == "" or str(l["text"]).length() > 90:
					bad.append("%s: %s" % [r["id"], l["text"]])
	check(bad.is_empty() and tried >= 95, "each is said when it is true, by every sort of person, without a gap (%d tried)" % tried, "\n       ".join(bad))


func _no_light_word() -> void:
	var s: GameSession = town(2222)
	for h: HeroData in s.heroes:
		h.fed = 0.8
		h.station = "smithy"
	Talk.after_fight(s, {"survivors": s.heroes.map(func(h: HeroData) -> String: return h.hero_id), "dead": [], "floor": 2, "outcome": "clear", "timeline": []})
	var light: Callable = func() -> int:
		var n: int = 0
		for a: HeroData in s.heroes:
			for b: HeroData in s.heroes:
				if a != b:
					n += Talk.open_to(s, a, b).filter(func(o: Dictionary) -> bool: return o["row"].has("light") or not (Talk.table()["fresh"] as Array).has(o["row"]["about"])).size()
		return n
	check(light.call() > 0, "on a good day people talk about small things")
	die(s, s.heroes[0])
	same(light.call(), 0, "and not one light word is said while a death is fresh")
	var of_them: int = 0
	for a: HeroData in s.heroes:
		for b: HeroData in s.heroes:
			if a != b:
				of_them += Talk.open_to(s, a, b).filter(func(o: Dictionary) -> bool: return o["row"]["about"] == "death").size()
	check(of_them > 0, "they speak about the dead")
	var late: HeroData = s.heroes[0]
	late.arrived_day = s.clock.day() + 1
	check(Talk.topics(s, late, s.heroes[1]).all(func(t: Dictionary) -> bool: return t["about"] != "death"), "but not with somebody who never met them")
	s.clock.hours += 24 * 5
	s.mourning.clear()
	s.mourning[s.heroes[1].hero_id] = 30
	check(Talk.open_to(s, s.heroes[1], s.heroes[2]).all(func(o: Dictionary) -> bool: return not o["row"].has("light")), "nor lightly to somebody who still mourns")


func _no_repeats() -> void:
	var s: GameSession = town(2223)
	var all: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	Talk.after_fight(s, {"survivors": all, "dead": [], "floor": 2, "outcome": "clear", "timeline": [{"kind": "refusal", "hero": all[1]}]})
	Talk.note(s, "gift", all[0], "", {"what": "Good Boots"})
	Talk.note(s, "duel", all[2], all[5])
	s.bonds.bind(s.heroes[0], s.heroes[4], "bonded", "t", "t")
	s.bonds.bind(s.heroes[1], s.heroes[5], "rivals", "t", "t")
	s.heroes[3].remember({"kind": "promoted", "day": s.clock.day(), "star": 2})
	for h: HeroData in s.heroes:
		h.station = "yard" if s.heroes.find(h) % 2 == 0 else "mess"
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	same(Talk.between(s, a, b), Talk.between(s, a, b), "the same hour gives the same words")
	var said: Array = []
	var firsts: Dictionary = {}
	for i: int in 300:
		var x: Dictionary = Talk.between(s, s.heroes[i % 8], s.heroes[(i + 1 + i / 8 % 7) % 8], said)
		s.clock.hours += 0 if x.is_empty() else 1
		if x.is_empty():
			continue
		said.append(x["id"])
		firsts[x["lines"][0]["text"]] = true
	check(said.size() >= 20 and firsts.size() == said.size(), "nothing is said twice while it is remembered (%d different)" % said.size())
