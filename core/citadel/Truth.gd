class_name Truth extends RefCounted
## Somebody who has remembered everything puts it together: what the Tower is. It steadies them. It does not
## keep them from the chamber: they can be promoted like everybody else. The Master is told at once and decides who else hears it. Numbers in data/revolt.json.
## feats: truth_day, since when they know; truth_kept, they promised to say nothing.


static func rules() -> Dictionary:
	return Revolt.table()["truth"]


static func knows(h: HeroData) -> bool:
	return h.feats.has("truth_day")


## Whoever has done all this before has known since the first day, and has their own story.
static func close_to_it(h: HeroData) -> bool:
	return not knows(h) and not h.is_anomaly and Recollection.open_count(h) >= int(rules()["open"])


## Called every dawn. Returns the morning to put to the Master, or {}.
static func dawn(s: GameSession) -> Dictionary:
	for h: HeroData in s.heroes:
		if h.feats.has("truth_kept") and h.loyalty < float(rules()["trust"]):
			tell(s, h)
			return {}
	if s.floors_cleared < int(rules()["floors"]):
		return {}
	for h: HeroData in s.heroes:
		if close_to_it(h) and DeterministicStream.derive(s.root, "TRUTH", DeterministicStream.hash_text("%s %d" % [h.hero_id, s.clock.day()])).chance(float(rules()["chance"])):
			h.feats["truth_day"] = s.clock.day()
			h.add_composure(float(rules()["composure"]))
			var out: Dictionary = CourtyardEvents._event(h, null, {"world": s.world_of(h).of_world(), "told": Revolt.words("told"), "trust": rules()["trust"],
				"keeps": "They will." if keeps(h) else "They do not trust you enough. They will not."}.merged(first_ones(s, h)))
			out["id"] = "truth"
			return out
	return {}


static func keeps(h: HeroData) -> bool:
	return h.loyalty >= float(rules()["keeps"])


static func answered(s: GameSession, e: Dictionary, h: HeroData, values: Dictionary = {}) -> void:
	if h == null:
		return
	match str(e.get("truth", "")):
		"keep":
			if keeps(h):
				h.feats["truth_kept"] = s.clock.day()
			else:
				tell(s, h)
		"open":
			_first(s, h, s.hero(str(values.get(str(e.get("first", "")) + "_id", ""))))
			heard(s, h, 0.5)
		"forget":
			h.origin_memory = minf(h.origin_memory, float(rules()["forget"]))
			h.feats.erase("truth_day")
			h.add_composure(-float(rules()["composure"]))


## Two people it would make sense to tell before the others: the steadiest, and whoever would take it worst.
static func first_ones(s: GameSession, by: HeroData) -> Dictionary:
	var can: Array = s.heroes.filter(func(h: HeroData) -> bool: return h != by and not knows(h) and not h.feats.has("truth_heard"))
	if can.size() < 3:
		return {}
	can.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.composure > b.composure if a.composure != b.composure else a.hero_id < b.hero_id)
	return {"steady": can[0].given_name(), "steady_id": can[0].hero_id, "frail": can[-1].given_name(), "frail_id": can[-1].hero_id}


## Who hears it alone, before the rest. Somebody steady helps the others with it afterwards, somebody frail is spared the crowd.
static func _first(s: GameSession, by: HeroData, one: HeroData) -> void:
	if one == null or one == by:
		return
	one.feats["truth_heard"] = s.clock.day()
	one.add_stress(float(rules()["heard"]["stress"]) * 0.2)
	one.add_loyalty(4.0)
	one.remember({"kind": "told_first", "day": s.clock.day(), "what": ""})
	if one.composure >= 55.0:
		for o: HeroData in s.heroes:
			if o != one and o != by and not knows(o) and not o.feats.has("truth_heard"):
				o.add_stress(-float(rules()["heard"]["stress"]) * 0.2)
	s.say("%s heard it first, from you, with the door shut." % one.given_name(), "plain")


static func tell(s: GameSession, h: HeroData) -> void:
	h.feats.erase("truth_kept")
	s.say(Revolt.words("tells").format({"name": h.given_name(), "told": Revolt.words("told")}), "bad")
	heard(s, h, 1.0)


## Everybody hears it. Whoever stands with the Master takes it better, and a second time it is no news.
static func heard(s: GameSession, by: HeroData, share: float) -> void:
	for o: HeroData in s.heroes:
		if o == by or knows(o) or o.feats.has("truth_heard"):
			continue
		o.feats["truth_heard"] = s.clock.day()
		o.add_stress(float(rules()["heard"]["stress"]) * share)
		if o.loyalty < float(rules()["ours"]):
			o.add_loyalty(float(rules()["heard"]["loyalty"]) * share)
