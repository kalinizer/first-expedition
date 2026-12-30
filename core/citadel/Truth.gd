class_name Truth extends RefCounted
## Somebody who has remembered everything puts it together: what the Tower is. It steadies them and it ends their promotions, because the
## chamber works by showing people what they do not know. The Master is told at once and decides who else hears it. Numbers in data/revolt.json.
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
				"keeps": "They will." if keeps(h) else "They do not trust you enough. They will not."})
			out["id"] = "truth"
			return out
	return {}


static func keeps(h: HeroData) -> bool:
	return h.loyalty >= float(rules()["keeps"])


static func answered(s: GameSession, e: Dictionary, h: HeroData) -> void:
	if h == null:
		return
	match str(e.get("truth", "")):
		"keep":
			if keeps(h):
				h.feats["truth_kept"] = s.clock.day()
			else:
				tell(s, h)
		"open":
			heard(s, h, 0.5)
		"forget":
			h.origin_memory = minf(h.origin_memory, float(rules()["forget"]))
			h.feats.erase("truth_day")
			h.add_composure(-float(rules()["composure"]))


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


static func promotion_problem(h: HeroData) -> String:
	return Revolt.words("chamber") if knows(h) else ""
