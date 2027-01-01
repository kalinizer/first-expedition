class_name Revolt extends RefCounted
## People who have had enough of the Master, together. One of them speaks, some follow, some stand with the Master. It is always
## announced: some evenings of talk, then a demand, then a strike, and only then does anybody leave. Numbers and words in data/revolt.json.
## CitadelState.revolt: {} or {phase "talk"|"strike", leader, name, with: [ids], day}, and beside it any of over, cowed, word {id, name, until, with}.


static func table() -> Dictionary:
	return Tables.table("revolt")


static func words(key: String) -> String:
	return str(table()["text"][key])


static func phase(s: GameSession) -> String:
	return str(s.citadel.revolt.get("phase", ""))


static func leader(s: GameSession) -> HeroData:
	return s.hero(str(s.citadel.revolt.get("leader", ""))) if phase(s) != "" else null


static func with_them(s: GameSession, h: HeroData) -> bool:
	return phase(s) != "" and (s.citadel.revolt["with"] as Array).has(h.hero_id)


## Why somebody on strike does nothing, or "".
static func refuses(s: GameSession, h: HeroData) -> String:
	return words("will_not").format({"name": s.citadel.revolt["name"]}) if phase(s) == "strike" and with_them(s, h) else ""


static func cowed(s: GameSession) -> bool:
	return s.clock.day() < int(s.citadel.revolt.get("cowed", 0))


## Mornings that would tell the same story a second time, or that nobody dares.
static func quiets(s: GameSession, event: String) -> bool:
	return (event == "mutiny" or event == "desertion") and (phase(s) != "" or cowed(s))


## What it is about: the name of the morning on which they say so.
static func about(s: GameSession) -> String:
	var dead: int = 0
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) <= int(table()["week"]):
			if MemorialArchive.way(f) in ["pad", "example"]:
				return "revolt_pad"
			dead += 1
	return "revolt_dead" if dead >= int(table()["deaths"]) else "revolt_pay"


static func _least(s: GameSession) -> int:
	return maxi(int(table()["least"]), ceili(s.heroes.size() * float(table()["share"])))


## The one the others listen to: whoever has been through most and still speaks calmly.
static func _voice(people: Array) -> HeroData:
	var out: HeroData = null
	for h: HeroData in people:
		if out == null or _weight(h) > _weight(out) or (_weight(h) == _weight(out) and h.hero_id < out.hero_id):
			out = h
	return out


static func _weight(h: HeroData) -> float:
	return h.level * 2.0 + h.star_rank * 4.0 + h.composure * 0.2 + h.expeditions + (6.0 if h.faction_polarity == "Rebel" else 0.0) + (4.0 if h.has_trait("Proud") else 0.0)


## Called every dawn. Returns the morning to put to the Master, or {}.
static func dawn(s: GameSession) -> Dictionary:
	var r: Dictionary = s.citadel.revolt
	var day: int = s.clock.day()
	if r.has("cowed") and day >= int(r["cowed"]):
		r.erase("cowed")
		s.say(words("cowed"), "bad")
	_word_kept(s)
	if phase(s) == "":
		if not cowed(s) and not r.has("word") and day - int(r.get("over", -99)) >= int(table()["rest"]):
			_begin(s)
		return {}
	r["with"] = _still(s)
	if (r["with"] as Array).size() < int(table()["least"]) or not (r["with"] as Array).has(r["leader"]):
		s.say(words("back" if phase(s) == "strike" else "fades").format(r), "good")
		_over(s)
		return {}
	if phase(s) == "talk" and day - int(r["day"]) >= int(table()["talk"]):
		return _demand(s)
	if phase(s) == "strike":
		_sit_down(s)
		if day - int(r["day"]) >= int(table()["strike"]):
			_walk(s)
	return {}


static func _begin(s: GameSession) -> void:
	if Strike.on(s):                 # one quarrel at a time: they still wait for what the Master promised them
		return
	var angry: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.loyalty < float(table()["angry"]))
	if angry.size() < _least(s):
		return
	var h: HeroData = _voice(angry)
	s.citadel.revolt.merge({"phase": "talk", "leader": h.hero_id, "name": h.given_name(), "day": s.clock.day(),
		"with": angry.map(func(o: HeroData) -> String: return o.hero_id)}, true)
	Deeds.note(s, "revolt", [h.hero_id])
	s.say(words("begins").format({"name": h.given_name(), "count": angry.size() - 1, "days": int(table()["talk"]), "about": words(about(s))}), "bad")
	var second: HeroData = Officers.holder(s, "second")
	if second != null and not angry.has(second):
		s.say(words("names").format({"second": second.given_name(), "names": ", ".join(angry.map(func(o: HeroData) -> String: return o.given_name()))}))


## Whoever trusts the Master again has stopped coming, and whoever no longer does has joined.
static func _still(s: GameSession) -> Array:
	var out: Array = []
	for h: HeroData in s.heroes:
		if h.loyalty < float(table()["leave"] if with_them(s, h) else table()["angry"]):
			out.append(h.hero_id)
	return out


static func ours(s: GameSession) -> Array:
	return s.heroes.filter(func(h: HeroData) -> bool: return h.loyalty >= float(table()["ours"]) and not with_them(s, h))


static func _demand(s: GameSession) -> Dictionary:
	var h: HeroData = leader(s)
	var out: Dictionary = CourtyardEvents._event(h, null, {"count": (s.citadel.revolt["with"] as Array).size(), "ours": ours(s).size(), "strike": int(table()["strike"]),
		"talk": "More stand with you than with them. It will hold." if _listens(s) else "More sit with them than stand with you. It will not be enough."})
	out["id"] = about(s)
	return out


## Whether sitting down with them settles it: the ones who trust the Master speak for them.
static func _listens(s: GameSession) -> bool:
	return ours(s).size() >= (s.citadel.revolt["with"] as Array).size()


## What an answer does beyond the numbers of data/events.json.
static func answered(s: GameSession, e: Dictionary, id: String, subject: HeroData) -> void:
	if e.has("example") and subject != null:
		example(s, subject)
	match str(e.get("revolt", "")) if phase(s) != "" else "":
		"yes":
			Reputation.note(s, "granted")
			for h: String in s.citadel.revolt["with"]:
				s.hero(h).add_loyalty(float(table()["granted"]))
			if (table()["promise"] as Dictionary).has(id):
				s.citadel.revolt["word"] = {"id": id, "name": s.citadel.revolt["name"], "until": s.clock.day() + int(table()["promise"][id]), "with": (s.citadel.revolt["with"] as Array).duplicate()}
			_over(s)
		"talk":
			if _listens(s):
				Reputation.note(s, "granted")
				for h: String in s.citadel.revolt["with"]:
					s.hero(h).add_loyalty(float(table()["heard"]))
				s.say(words("back").format(s.citadel.revolt), "good")
				_over(s)
			else:
				_strike(s)
		"no":
			_strike(s)


static func _strike(s: GameSession) -> void:
	Reputation.note(s, "refused")
	var r: Dictionary = s.citadel.revolt
	r.merge({"phase": "strike", "day": s.clock.day()}, true)
	_sit_down(s)
	s.say(words("strike").format({"count": (r["with"] as Array).size(), "name": r["name"], "days": int(table()["strike"])}), "bad")
	var by: HeroData = _voice(ours(s))
	if by != null:
		s.say(words("stands").format({"who": by.given_name()}), "good")


## Whoever joins in stops working. The hurt stay on their cots.
static func _sit_down(s: GameSession) -> void:
	for id: String in s.citadel.revolt["with"]:
		if s.hero(id).station != "infirmary":
			s.hero(id).station = "barracks"


static func _walk(s: GameSession) -> void:
	var r: Dictionary = s.citadel.revolt
	var going: Array = (r["with"] as Array).map(func(id: String) -> HeroData: return s.hero(id))
	var first: HeroData = leader(s)
	going.erase(first)
	going.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty < b.loyalty if a.loyalty != b.loyalty else a.hero_id < b.hero_id)
	going = [first] + going.slice(0, int(table()["walk"]))
	s.say(words("walks").format({"names": ", ".join(going.map(func(h: HeroData) -> String: return h.given_name())), "name": r["name"]}), "bad")
	_over(s)
	for h: HeroData in going:
		for id: String in s.bonds.bonded_partners(h.hero_id):
			if s.hero(id) != null and not going.has(s.hero(id)):
				Grief.mourn(s, s.hero(id), h, "squad", "gone")
	for h: HeroData in going:
		s._remove(h)
		s.bonds.forget(h.hero_id)


static func _over(s: GameSession) -> void:
	for k: String in ["phase", "leader", "name", "with", "day"]:
		s.citadel.revolt.erase(k)
	s.citadel.revolt["over"] = s.clock.day()


## Somebody is gone, however it happened.
static func left(s: GameSession, h: HeroData) -> void:
	if phase(s) == "":
		return
	(s.citadel.revolt["with"] as Array).erase(h.hero_id)
	if s.citadel.revolt["leader"] == h.hero_id:
		s.say(words("gone").format({"name": h.given_name()}), "bad")
		_over(s)


# ------------------------------------------------------------------ the Master's word

static func _word_kept(s: GameSession) -> void:
	var w: Dictionary = s.citadel.revolt.get("word", {})
	if not w.is_empty() and s.clock.day() >= int(w["until"]):
		_settle(s, w, float(table()["kept"]), "kept", "good")


## id is what was promised not to happen: revolt_dead, nobody through the door; revolt_pad, nobody on the Pad.
static func broke(s: GameSession, id: String) -> void:
	var w: Dictionary = s.citadel.revolt.get("word", {})
	if not w.is_empty() and w["id"] == id:
		_settle(s, w, float(table()["broken"]), "broken", "bad")


static func _settle(s: GameSession, w: Dictionary, loyalty: float, text: String, tone: String) -> void:
	for id: String in w["with"]:
		if s.hero(id) != null:
			s.hero(id).add_loyalty(loyalty)
	Reputation.note(s, "kept" if text == "kept" else "broke")
	Reading.seen(s, "word", text == "kept", w["with"])
	s.say(words(text).format(w), tone)
	s.citadel.revolt.erase("word")


static func gave_word(s: GameSession, id: String) -> bool:
	return str((s.citadel.revolt.get("word", {}) as Dictionary).get("id", "")) == id


## What the base can be told about it today, or "".
static func line(s: GameSession) -> String:
	var r: Dictionary = s.citadel.revolt
	if phase(s) == "talk":
		return "%s talks at night, %d listen. They come to you %s." % [r["name"], (r["with"] as Array).size() - 1, _when(int(r["day"]) + int(table()["talk"]) - s.clock.day())]
	if phase(s) == "strike":
		return "%d sit in the yard with %s. They leave %s." % [(r["with"] as Array).size(), r["name"], _when(int(r["day"]) + int(table()["strike"]) - s.clock.day())]
	if r.has("word"):
		return "You gave your word: %s for %s." % ["nobody goes through the door" if r["word"]["id"] == "revolt_dead" else "nobody goes on the Pad", _days(int(r["word"]["until"]) - s.clock.day())]
	return ""


static func _days(n: int) -> String:
	return "1 day" if n == 1 else "%d days" % maxi(n, 0)


static func _when(n: int) -> String:
	return "today" if n <= 0 else "tomorrow" if n == 1 else "in %d days" % n


# ------------------------------------------------------------------ an example

static func example_problem(s: GameSession, h: HeroData) -> String:
	if House.bars(s.citadel, "synthesis"):
		return words("barred")
	return words("levy") if h != null and h.feats.has("levied") else ""


## Nobody gains anything from it but quiet: no strength for anybody, or it would be a reward for being hard.
static func example(s: GameSession, h: HeroData) -> void:
	var e: Dictionary = table()["example"]
	var friends: Array[String] = s.bonds.bonded_partners(h.hero_id)
	broke(s, "revolt_pad")
	FairyWish.broke(s, "pad")
	s.say(words("example").format({"name": h.given_name()}), "bad")
	s._strip(h)
	s.memorial.record_death(h, s.world_of(h).world_name, s.clock.day(), words("cause"), 0, {"way": "example", "how": words("how"), "last_words": Grief.last_words(h)}.merged(Grief.remembered(s, h)))
	s.citadel.lobby_panic = clampf(s.citadel.lobby_panic + float(e["panic"]) * s._panic_scale(), 0.0, 100.0)
	for o: HeroData in s.heroes:
		if o == h:
			continue
		o.add_loyalty(float(e["loyalty"]) + (float(e["close"]) if friends.has(o.hero_id) else 0.0))
		o.add_stress(float(e["stress"]))
		o.add_sanity(float(e["sanity"]))
		if friends.has(o.hero_id):
			Grief.mourn(s, o, h, "friend")
	if phase(s) != "":
		_over(s)
	Deeds.note(s, "example", [h.hero_id])
	s._remove(h)
	s.bonds.forget(h.hero_id)
	s.citadel.revolt["cowed"] = s.clock.day() + int(table()["cowed"])
