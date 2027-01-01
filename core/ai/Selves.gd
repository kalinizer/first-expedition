class_name Selves extends RefCounted
## The small things that make somebody one person, and what follows between two of them. Words and numbers: data/selves.json.
## What can be read off the seed is read off it; only what happened is kept, in HeroData.selves.


static func table() -> Dictionary:
	return Tables.table("selves")


static func _of(s: GameSession, what: String, n: int) -> int:
	return posmod(DeterministicStream.hash_text("%s %d" % [what, s.root]), n)


static func _rng(s: GameSession, what: String) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "SELVES", DeterministicStream.hash_text(what))


static func _say(s: GameSession, pool: Array, what: String, words: Dictionary, tone: String = "bond") -> void:
	s.say(str(pool[_of(s, what, pool.size())]).format(words), tone, true)


static func arrive(s: GameSession, h: HeroData) -> void:
	_hand(s, h)


static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		_hand(s, h)                        # people of older accounts too
	_haircut(s)
	_grating(s)
	_asking(s)
	_teaching(s)
	_sickness(s)


## What they cannot help doing and can be heard: one of the noise kinds, or {}.
static func noise(s: GameSession, h: HeroData) -> Dictionary:
	var r: Dictionary = table()["noise"]
	if _of(s, "noisy " + h.hero_id, int(r["one_in"])) != 0:
		return {}
	var kinds: Array = r["kinds"]
	return kinds[_of(s, "noise " + h.hero_id, kinds.size())]


## Whether the noise of the one gets under the skin of the other. Not everybody minds, and it does not go both ways.
static func bothers(s: GameSession, noisy: HeroData, ear: HeroData) -> bool:
	return noisy != ear and not noise(s, noisy).is_empty() and _of(s, "ear %s %s" % [noisy.hero_id, ear.hero_id], int(table()["noise"]["bothers"])) == 0


static func _grating(s: GameSession) -> void:
	var r: Dictionary = table()["noise"]
	if s.clock.day() % int(r["every"]) != 0:
		return
	var pairs: Array = []
	for a: HeroData in s.heroes:
		for b: HeroData in s.heroes:
			if bothers(s, a, b):
				pairs.append([a, b])
	if pairs.is_empty():
		return
	var p: Array = pairs[(s.clock.day() / int(r["every"])) % pairs.size()]
	var kind: Dictionary = noise(s, p[0])
	var says: Array = kind["says"]
	s.say(str(says[(s.clock.day() / int(r["every"])) % says.size()]).format({"who": p[0].given_name(), "whom": p[1].given_name()}), "grief", true)
	p[0].add_stress(float(r["stress"]))
	p[1].add_stress(float(r["stress"]))
	s.bonds.cool(p[0].hero_id, p[1].hero_id, float(r["grate"]))


## How somebody leaves a job: "tidy", "drop", or "" for like anybody.
static func finishes(s: GameSession, h: HeroData) -> String:
	return ["tidy", "drop", ""][_of(s, "finish " + h.hero_id, 3)]


## About one in nine. Written into their looks, which is all a picture reads.
static func left(s: GameSession, h: HeroData) -> bool:
	return _of(s, "left " + h.hero_id, int(table()["left_in"])) == 0


static func _hand(s: GameSession, h: HeroData) -> void:
	if not h.visual.is_empty() and left(s, h):
		h.visual["left"] = true


## Who at home takes the blade to the others: whoever has the knack for it, or else one who has taken it on.
static func cutter(s: GameSession) -> HeroData:
	var best: HeroData = null
	var top: int = -1
	for h: HeroData in s.heroes:
		var worth: int = (1000000 if Quirks.knack(s, h)["id"] == "hair" else 0) + _of(s, "cuts " + h.hero_id, 1000)
		if worth > top:
			best = h
			top = worth
	return best


static func _haircut(s: GameSession) -> void:
	var r: Dictionary = table()["haircut"]
	var who: HeroData = cutter(s)
	if who == null or s.clock.day() % int(r["every"]) != 0:
		return
	var head: HeroData = null                    # whoever has gone longest without
	for h: HeroData in s.heroes:
		# Somebody whose clothes and hair the Master has chosen keeps them
		if h != who and not h.visual.is_empty() and not h.visual.has("wardrobe") and Dna.pick(Dna.of(h.visual), "hair") != "bald" \
				and (head == null or int(h.selves.get("cut_day", h.arrived_day)) < int(head.selves.get("cut_day", head.arrived_day))):
			head = h
	if head == null:
		return
	var d: PackedByteArray = Dna.of(head.visual)
	var styles: Array = (r["woman" if Dna.much(d, "man") < 0.5 else "man"] as Array).filter(func(c: String) -> bool: return c != Dna.pick(d, "hair"))
	Dna.put_pick(d, "hair", str(_rng(s, "cut %s %d" % [head.hero_id, s.clock.day()]).pick(styles)))
	head.visual["dna"] = Dna.text(d)
	head.selves["cut_day"] = s.clock.day()
	head.selves["cut_by"] = who.given_name()
	head.add_stress(float(r["stress"]))
	_say(s, r["said"], "cut said %d" % s.clock.day(), {"who": who.given_name(), "whom": head.given_name()})
	if _of(s, "funny %d" % s.clock.day(), 3) == 0:
		_laugh(s, s.heroes.filter(func(h: HeroData) -> bool: return h != head and h != who), "hair", {"whom": head.given_name()})


# ------------------------------------------------------------------ three lines after every trip

## Whoever came home writes. What is in it comes from what happened and how they stand.
static func after(s: GameSession, r: Dictionary) -> void:
	_bring(s, r)
	_torn(s, r)
	var t: Dictionary = table()["diary"]
	var how: String = "death" if not (r["dead"] as Array).is_empty() else "won" if r["outcome"] == "clear" else "lost"
	for id: String in r["survivors"]:
		var h: HeroData = s.hero(id)
		if h == null:
			continue
		var rng: DeterministicStream = _rng(s, "diary %s %d %d" % [id, s.clock.hours, int(r["floor"])])
		var mates: Array = (r["survivors"] as Array).filter(func(o: String) -> bool: return o != id and s.hero(o) != null)
		var second: String = str(rng.pick(t["dead"])).format({"dead": str(r["dead"][0]["name"]).get_slice(" ", 0)}) if how == "death" \
			else str(rng.pick(t["mate"])).format({"mate": s.hero(rng.pick(mates)).given_name()}) if not mates.is_empty() else str(rng.pick(t["alone"]))
		var mood: String = "guarded" if h.selves.get("found", false) else "tired" if h.fatigue >= 70.0 else "warm" if h.loyalty >= 65.0 else "cold" if h.loyalty < 35.0 else "plain"
		var book: Array = h.selves.get("diary", [])
		book.append({"day": s.clock.day(), "lines": [str(rng.pick(t["first"][how])).format({"floor": int(r["floor"])}), second, str(rng.pick(t[mood]))]})
		while book.size() > int(t["keep"]):
			book.pop_front()
		h.selves["diary"] = book
		h.selves["unread"] = true


## You may read it. They may find out, and once is enough.
static func read_diary(s: GameSession, id: String) -> Dictionary:
	var h: HeroData = s.hero(id)
	var t: Dictionary = table()["diary"]
	if h == null or (h.selves.get("diary", []) as Array).is_empty():
		return s.no(str(t["none"]))
	if h.selves.get("unread", false):
		h.selves["unread"] = false
		if not h.selves.get("found", false) and _rng(s, "found %s %d" % [id, s.clock.hours]).range_i(1, int(t["found_one_in"])) == 1:
			h.selves["found"] = true
			h.add_loyalty(float(t["loyalty"]))
			h.favorability = clampf(h.favorability + float(t["fond"]), 0.0, 100.0)
			_say(s, t["found"], "found " + id, {"who": h.given_name()}, "grief")
	return GameSession.OK


# ------------------------------------------------------------------ a word from somewhere else

## Two friends from different worlds, now and then. Each is given one word and keeps it.
static func _teaching(s: GameSession) -> void:
	var t: Dictionary = table()["word"]
	if s.clock.day() % int(t["every"]) != 0:
		return
	for a: HeroData in s.heroes:
		if a.selves.has("word"):
			continue
		for id: String in s.bonds.bonded_partners(a.hero_id):
			var b: HeroData = s.hero(id)
			if b == null or b.selves.has("word") or b.home_dimension_id == a.home_dimension_id:
				continue
			var w: Dictionary = t["list"][_of(s, "word %s %s" % [a.hero_id, b.hero_id], (t["list"] as Array).size())]
			a.selves["word"] = {"word": w["word"], "means": w["means"], "with": b.hero_id, "other": b.given_name()}
			b.selves["word"] = {"word": w["word"], "means": w["means"], "with": a.hero_id, "other": a.given_name()}
			_say(s, t["taught"], "taught " + a.hero_id, {"who": a.given_name(), "whom": b.given_name(), "word": w["word"], "means": w["means"]})
			return


## A squad is leaving: the pairs in it who share a word.
static func ready(s: GameSession, people: Array) -> void:
	if s.raid == null:
		return
	var out: Array = []
	for h: HeroData in people:
		var w: Dictionary = h.selves.get("word", {})
		if not w.is_empty() and people.any(func(o: HeroData) -> bool: return o.hero_id == w["with"]):
			out.append({"to": h.hero_id, "from": w["with"], "word": w["word"]})
	if not out.is_empty():
		s.raid.mind["words"] = out


## In the fight: the first time one of such a pair is hurt, the other calls the word to them. Once for each of the two.
static func shout(sim: CombatSimulator) -> void:
	if not sim.mind.has("words"):
		return
	for w: Dictionary in sim.mind["words"]:
		if w.get("said", false):
			continue
		var hurt: Array = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == w["to"] and u.ratio() < float(table()["word"]["low"]))
		var by: Array = sim.in_it(0).filter(func(u: CombatUnit) -> bool: return u.hero != null and u.hero.hero_id == w["from"])
		if not hurt.is_empty() and not by.is_empty():
			w["said"] = true
			sim._callout(by[0], "word", {"word": w["word"], "friend": (hurt[0] as CombatUnit).label})


# ------------------------------------------------------------------ one thing from every floor

static func collector(s: GameSession) -> HeroData:
	var best: HeroData = null
	var top: int = -1
	for h: HeroData in s.heroes:
		var worth: int = (1000000 if h.selves.has("things") else 0) + _of(s, "keeps " + h.hero_id, 1000)
		if worth > top:
			best = h
			top = worth
	return best


static func _bring(s: GameSession, r: Dictionary) -> void:
	for d: Dictionary in r["dead"]:             # what they gathered stays on the sill
		for u: CombatUnit in s.raid.units if s.raid != null else []:
			if u.hero != null and u.hero.hero_id == d["id"] and u.hero.selves.has("things") and not s.memorial.of(d["id"]).is_empty():
				s.memorial.of(d["id"])["things"] = u.hero.selves["things"]
	var who: HeroData = collector(s)
	if who == null or not r.get("first_clear", false):
		return
	var t: Dictionary = table()["things"]
	var thing: String = str(t["list"][posmod(_of(s, "thing", 97) + int(r["floor"]), (t["list"] as Array).size())])
	var row: Array = who.selves.get("things", [])
	row.append({"floor": int(r["floor"]), "thing": thing})
	who.selves["things"] = row
	_say(s, t["said"], "found %d" % int(r["floor"]), {"who": who.given_name(), "thing": thing, "floor": int(r["floor"])})


## Everything on the sill, the dead's with it.
static func on_the_sill(s: GameSession) -> int:
	var n: int = 0
	for h: HeroData in s.heroes:
		n += (h.selves.get("things", []) as Array).size()
	for f: Dictionary in s.memorial.fallen:
		n += (f.get("things", []) as Array).size()
	return n


# ------------------------------------------------------------------ patches, and laughing

## Whoever came down badly used has a tear to mend, with whatever cloth there is. One who nearly did not come down may laugh at it.
static func _torn(s: GameSession, r: Dictionary) -> void:
	if s.raid == null:
		return
	var t: Dictionary = table()["patch"]
	var close: Array = []
	for u: CombatUnit in s.raid.units:
		var h: HeroData = null if u.hero == null else s.hero(u.hero.hero_id)
		if h == null or not (r["survivors"] as Array).has(h.hero_id):
			continue
		if u.ratio() < float(t["under"]) and int(h.selves.get("patches", 0)) < int(t["most"]):
			h.selves["patches"] = int(h.selves.get("patches", 0)) + 1
			_say(s, t["said"], "patch %s %d" % [h.hero_id, s.clock.hours], {"who": h.given_name()})
		if u.ratio() < float(table()["laugh"]["near"]) and (r["dead"] as Array).is_empty():
			close.append(h)
	_laugh(s, close, "escape", {})


## Seldom: not again for some days, whoever it was.
static func _laugh(s: GameSession, of: Array, why: String, words: Dictionary) -> void:
	var t: Dictionary = table()["laugh"]
	if of.is_empty() or s.heroes.any(func(h: HeroData) -> bool: return h.selves.has("laughed") and s.clock.hours - int(h.selves["laughed"]) < int(t["apart"]) * 24):
		return
	var who: HeroData = of[_of(s, "laughs %d" % s.clock.hours, of.size())]
	who.selves["laughed"] = s.clock.hours
	who.add_stress(-6.0)
	_say(s, t[why], "ha %d" % s.clock.hours, words.merged({"who": who.given_name()}))


# ------------------------------------------------------------------ a death at home

static func sick(h: HeroData) -> Dictionary:
	return h.selves.get("ill", {})


static func _kind_of_illness(id: String) -> Dictionary:
	for k: Dictionary in table()["ill"]["kinds"]:
		if k["id"] == id:
			return k
	return {}


## Seldom. The old first, and now and then somebody who is not. One at a time, and a long while between.
static func _sickness(s: GameSession) -> void:
	var t: Dictionary = table()["ill"]
	var day: int = s.clock.day()
	for h: HeroData in s.heroes.duplicate():
		if not sick(h).is_empty():
			if day >= int(sick(h)["until"]):
				_die_at_home(s, h)
			return
	if day < int(t["from_day"]) or s.heroes.size() < 4 \
			or s.memorial.fallen.any(func(f: Dictionary) -> bool: return f.get("way", "") == "home" and day - int(f["day"]) < int(t["apart"])):
		return
	for h: HeroData in s.heroes:
		var old: bool = Dna.elder(h.visual) or h.age() >= 55
		if h.activity == "Tower" or Masters.away(s, h) or s.trial.get("hero_id", "") == h.hero_id:
			continue
		if _rng(s, "ill %s %d" % [h.hero_id, day]).range_i(1, int(t["elder_one_in" if old else "other_one_in"])) != 1:
			continue
		var kind: String = "age" if old else str(t["kinds"][_of(s, "which ill " + h.hero_id, 2)]["id"])
		h.selves["ill"] = {"kind": kind, "until": day + int(t["days"])}
		h.station = "barracks"
		s.say(str(_kind_of_illness(kind)["said"]).format({"who": h.given_name()}), "grief")
		return


## What the page says while there is time.
static func illness_lines(s: GameSession, h: HeroData) -> Array[String]:
	if sick(h).is_empty():
		return []
	var t: Dictionary = table()["ill"]
	var out: Array[String] = [str(_kind_of_illness(sick(h)["kind"])["page"]).format({"who": h.given_name()}), str(t["left"]).format({"n": maxi(1, int(sick(h)["until"]) - s.clock.day())})]
	if sick(h).has("word"):
		out.append(str(sick(h)["word"]))
	return out


## The Master stays a while. Once: what is said then is what is kept.
static func say_goodbye(s: GameSession, id: String) -> Dictionary:
	var h: HeroData = s.hero(id)
	if h == null or sick(h).is_empty() or sick(h).has("word"):
		return s.no("There is nothing more to say")
	var t: Dictionary = table()["ill"]
	var ill: Dictionary = sick(h)
	ill["word"] = str(t["last"][_of(s, "last " + id, (t["last"] as Array).size())])
	h.favorability = clampf(h.favorability + 5.0, 0.0, 100.0)
	s.say(str(t["sat"]).format({"who": h.given_name()}), "bond")
	return GameSession.OK


static func _die_at_home(s: GameSession, h: HeroData) -> void:
	var ill: Dictionary = sick(h)
	var kind: Dictionary = _kind_of_illness(ill["kind"])
	var story: Dictionary = {"way": "home", "how": str(table()["ill"]["gone"]).format({"who": h.given_name()}), "mourners": s._grieve(h, ""),
		"last_words": str(ill.get("word", "")).trim_prefix("\"").trim_suffix("\""), "bed": h.terrace,
		"unfinished": "" if Nature.goal_done(h) else str(Nature.goal(h)["left"]), "things": h.selves.get("things", [])}
	s.memorial.record_death(h, s.world_of(h).world_name, s.clock.day(), str(kind["cause"]), 0, story)
	s.say(story["how"], "grief")
	Nature.inherit(s, h)
	Mornings.buried(s, h)
	s.leave_things(h)
	if s.decision.get("subject", "") == h.hero_id:
		s.decision = {}
	s._remove(h)
	s.bonds.forget(h.hero_id)


# ------------------------------------------------------------------ a question about you

static func question(id: String) -> Dictionary:
	for q: Dictionary in table()["question"]["list"]:
		if q["id"] == id:
			return q
	return {}


## One at a time in the whole house, and nobody asks the same twice.
static func _asking(s: GameSession) -> void:
	var t: Dictionary = table()["question"]
	var day: int = s.clock.day()
	var waiting: bool = false
	for h: HeroData in s.heroes:
		for a: Dictionary in h.selves.get("answers", []):
			if not a.get("recalled", false) and day - int(a["day"]) >= int(t["recall_after"]):
				a["recalled"] = true
				s.say(str(question(a["q"])["answers"][int(a["a"])]["later"]).format({"who": h.given_name()}), "bond", true)
		waiting = waiting or h.selves.has("ask")
	if waiting or day % int(t["every"]) != 0 or s.heroes.is_empty():
		return
	var from: int = _of(s, "asks %d" % day, s.heroes.size())
	for i: int in s.heroes.size():
		var h: HeroData = s.heroes[(from + i) % s.heroes.size()]
		var had: Array = (h.selves.get("answers", []) as Array).map(func(a: Dictionary) -> String: return a["q"])
		var left_to_ask: Array = (t["list"] as Array).filter(func(q: Dictionary) -> bool: return not had.has(q["id"]))
		if left_to_ask.is_empty():
			continue
		h.selves["ask"] = left_to_ask[_of(s, "which %s %d" % [h.hero_id, day], left_to_ask.size())]["id"]
		s.say(str(t["asks"]).format({"who": h.given_name()}), "bond")
		return


static func answer(s: GameSession, id: String, n: int) -> Dictionary:
	var h: HeroData = s.hero(id)
	var q: Dictionary = {} if h == null else question(str(h.selves.get("ask", "")))
	if q.is_empty() or n < 0 or n >= (q["answers"] as Array).size():
		return s.no("They are not asking anything")
	var answers: Array = h.selves.get("answers", [])
	answers.append({"q": q["id"], "a": n, "day": s.clock.day()})
	h.selves["answers"] = answers
	h.selves.erase("ask")
	h.favorability = clampf(h.favorability + float(table()["question"]["fond"]), 0.0, 100.0)
	return GameSession.OK


## What the page of this person says of all this.
static func lines(s: GameSession, h: HeroData) -> Array[String]:
	var out: Array[String] = []
	if left(s, h):
		out.append(str(table()["left_page"]))
	if not noise(s, h).is_empty():
		out.append(str(noise(s, h)["page"]))
	for o: HeroData in s.heroes:
		if bothers(s, o, h):
			out.append(str(table()["noise"]["bother_page"]).format({"who": o.given_name(), "does": table()["noise"]["does"][noise(s, o)["id"]]}))
			break
	if finishes(s, h) != "":
		out.append(str(table()["finish"][finishes(s, h) + "_page"]))
	if h.selves.has("cut_by"):
		out.append(str(table()["haircut"]["page"]).format({"who": h.selves["cut_by"], "day": h.selves["cut_day"]}))
	if h.selves.has("word"):
		out.append(str(table()["word"]["page"]).format(h.selves["word"]))
	var things: Array = h.selves.get("things", [])
	if not things.is_empty():
		out.append(str(table()["things"]["page"]).format({"n": things.size(), "thing": things[-1]["thing"]}))
	if int(h.selves.get("patches", 0)) > 0:
		out.append(str(table()["patch"]["page"][int(h.selves["patches"]) - 1]))
	for a: Dictionary in (h.selves.get("answers", []) as Array).slice(-2):
		out.append(str(table()["question"]["told"]).format({"who": h.given_name(), "answer": question(a["q"])["answers"][int(a["a"])]["say"]}))
	return out
