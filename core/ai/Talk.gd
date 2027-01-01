class_name Talk extends RefCounted
## Two people who speak to each other about something that has happened, or is so. The words are in data/talk.json. Nothing here changes
## the game: note() writes down what is not kept anywhere else, and between() reads. Which exchange it is follows from the seed and the hour.

const KEEP: int = 40                     # things written down at once


static func table() -> Dictionary:
	return Tables.table("talk")


static func _days(kind: String) -> int:
	return int((table()["days"] as Dictionary).get(kind, 0))


# ------------------------------------------------------------------ what has happened

static func note(s: GameSession, kind: String, a: String, b: String = "", words: Dictionary = {}) -> void:
	s.recent.append({"kind": kind, "day": s.clock.day(), "a": a, "b": b, "words": words})
	while s.recent.size() > KEEP:
		s.recent.pop_front()


## Everybody who came home, and whoever would not go where you pointed.
static func after_fight(s: GameSession, r: Dictionary) -> void:
	if (r["survivors"] as Array).is_empty():
		return
	var words: Dictionary = {"floor": str(int(r["floor"])), "squad": (r["survivors"] as Array).duplicate(),
		"how": "won" if r["outcome"] == "clear" and (r["dead"] as Array).is_empty() else "lost" if r["outcome"] == "evacuated" and (r["dead"] as Array).is_empty() else "death"}
	note(s, "fight", "", "", words)
	for e: Dictionary in r["timeline"]:
		if e["kind"] == "refusal" and s.hero(e["hero"]) != null:
			note(s, "refusal", e["hero"])
			return


## The Master has answered: the two it was about may come back to it.
static func answered(s: GameSession, choice: String) -> void:
	if s.decision["subject"] != "":
		note(s, "answer", s.decision["subject"], s.decision["friend"], (s.decision["values"] as Dictionary).merged({"of": "%s:%s" % [s.decision["id"], choice]}, true))


# ------------------------------------------------------------------ what these two could talk about

static func _topic(about: String, words: Dictionary = {}, dead: Dictionary = {}, m: Dictionary = {}) -> Dictionary:
	return {"about": about, "words": words, "dead": dead, "memory": m}


## Everything a could begin about with b.
static func topics(s: GameSession, a: HeroData, b: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var day: int = s.clock.day()
	for f: Dictionary in s.memorial.fallen:
		if a.arrived_day > int(f["day"]) or b.arrived_day > int(f["day"]) or MemorialArchive.went_into(f, a) or MemorialArchive.went_into(f, b):
			continue                         # they never met, or it is not a thing to say to that face
		var about: String = "death" if int(f["floor"]) > 0 else "pad" if MemorialArchive.way(f) in ["pad", "example"] \
			else "altar" if MemorialArchive.way(f) == "altar" else "bed" if MemorialArchive.way(f) == "home" else "chamber"
		var ago: int = day - int(f["day"])
		if ago > _days(about):
			about = "old_death"
		if ago <= _days(about):
			out.append(_topic(about, {"dead": str(f["name"]).get_slice(" ", 0), "floor": str(int(f["floor"]))}, f))
	if s.bonds.feuding(a.hero_id, b.hero_id):
		out.append(_topic("feud"))
		return out
	for n: Dictionary in s.recent:
		if day - int(n["day"]) > _days(n["kind"]):
			continue
		var w: Dictionary = n["words"]
		var one: bool = n["a"] == a.hero_id
		match n["kind"]:
			"fight":
				var was: Array = [(w["squad"] as Array).has(a.hero_id), (w["squad"] as Array).has(b.hero_id)]
				if was[0] and was[1] and w["how"] != "death":
					out.append(_topic(w["how"], w))
				elif not was[0] and was[1] and w["how"] == "won":
					out.append(_topic("told", w))
			"gift", "gift_plain":
				if one:
					out.append(_topic(n["kind"], {"what": str(w["what"]).to_lower()}))
			"breakdown", "refusal":
				if n["a"] == b.hero_id:
					out.append(_topic(n["kind"], w))
			"answer":
				if one and n["b"] in ["", b.hero_id]:
					out.append(_topic("answer:" + str(w["of"]), w).merged({"as": "subject"}))
				elif n["a"] == b.hero_id and n["b"] == a.hero_id:
					out.append(_topic("answer:" + str(w["of"]), w).merged({"as": "friend"}))
			_:
				if one and n["b"] == b.hero_id:
					out.append(_topic(n["kind"], w))
	for m: Dictionary in a.memories:
		if m["kind"] in ["saved", "first_kill", "promoted", "trace", "surpassed", "taught_by", "lost_pupil"]:
			var kind: String = "lost_teacher" if m["kind"] == "taught_by" else m["kind"]
			if day - int(m["day"]) <= _days(kind) and (not kind in ["saved", "surpassed"] or m["who_id"] == b.hero_id):
				out.append(_topic(kind, Casting.words(s, null, null, {}, m).merged({"star": str(int(m.get("star", 0)))}), {}, m))
	if WhyUs.talked(s, a) and not WhyUs.informed(b):
		out.append(_topic("why"))
		if not WhyUs.fell(s, a).is_empty():
			out.append(_topic("why_fell:" + str(WhyUs.fell(s, a)["was"]), {"floor": WhyUs.fell(s, a)["floor"]}))
	out.append_array(_so_now(s, a, b))
	return out


## What is simply so.
static func _so_now(s: GameSession, a: HeroData, b: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var home: Dictionary = {"world": Casting.land(s, a)}
	var tie: String = str(s.bonds.between(a.hero_id, b.hero_id).get("type", ""))
	var same: bool = Casting.land(s, a) == Casting.land(s, b)
	var new_here: bool = a.arrived_day > 0 and s.clock.day() - a.arrived_day <= _days("newcomer")
	for t: Array in [
			["lesson", b.lessons.get("id", "") == a.hero_id, {"what": Masters.table()["skills"].get(b.lessons.get("what", ""), "")}],
			["friends", tie == "bonded"], ["rivals", tie == "rivals"],
			["wound", not b.persistent_injuries.is_empty()],
			["hungry", s.citadel.rations < s.heroes.size() * 1.5, home],
			["meal_bad", a.fed < 0.2 and b.fed < 0.2 and s.citadel.rations > 0.5],
			["meal_good", a.fed >= 0.6 and b.fed >= 0.6 and s.citadel.rations > 0.5],
			["crowded", s.overcrowded()],
			["newcomer", new_here and (b.arrived_day <= 0 or s.clock.day() - b.arrived_day > _days("newcomer"))],
			["home", same, home], ["lands", not same, home],
			["land_gone", Casting.land_gone(s, a), home],
			["inherited", b.inherited() and b.weapon.has("owner"), {"owner": str(b.weapon.get("owner", "")).get_slice(" ", 0), "weapon": b.weapon["name"]}],
			["mark", b.engraving_awake],
			["kept", b.kept.has("saying"), {"saying": b.kept.get("saying", ""), "who": b.kept.get("from", "")}],
			["post", a.station == b.station and a.station != "barracks"],
			["tired", b.fatigue >= 70.0], ["uneasy", b.stress >= 65.0]]:
		if t[1]:
			out.append(_topic(t[0], t[2] if t.size() > 2 else {}))
	for g: Dictionary in s.sent_away:
		if s.clock.day() - int(g["day"]) <= _days("sent") and a.arrived_day <= int(g["day"]) and b.arrived_day <= int(g["day"]):
			out.append(_topic("sent", {"who": str(g["name"]).get_slice(" ", 0), "rival": g["rival"]}))
	return out


# ------------------------------------------------------------------ the words

static func in_mourning(s: GameSession, h: HeroData) -> bool:
	return int(s.mourning.get(h.hero_id, 0)) > 0


## All the exchanges a could begin with b now: [{row, topic}].
static func open_to(s: GameSession, a: HeroData, b: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var loss: bool = CourtyardEvents.fresh_loss(s)
	var heavy: bool = loss or in_mourning(s, a) or in_mourning(s, b)
	for t: Dictionary in topics(s, a, b):
		if heavy and not (table()["fresh"] as Array).has(t["about"]):
			continue
		for row: Dictionary in table()["exchanges"]:
			if row["about"] == t["about"] and not (heavy and row.has("light")) and str(t.get("as", "subject")) == str(row.get("as", "subject")) \
					and Casting.fits(s, a, row.get("a", {}), b, t["dead"], t["memory"]) and Casting.fits(s, b, row.get("b", {}), a, t["dead"], t["memory"]):
				out.append({"row": row, "topic": t})
	return out


## What these two say to each other this hour: {id, lines: [{who, text}]}, or {} for nothing. said are the ids that have been
## heard lately. The subject is drawn first, so that one with many exchanges does not drown the others.
static func between(s: GameSession, one: HeroData, two: HeroData, said: Array = []) -> Dictionary:
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "TALK", DeterministicStream.hash_text("%s %s %d" % [one.hero_id, two.hero_id, s.clock.hours]))
	for pair: Array in [[one, two], [two, one]] if rng.chance(0.5) else [[two, one], [one, two]]:
		var by: Dictionary = {}
		for o: Dictionary in open_to(s, pair[0], pair[1]):
			if not said.has(o["row"]["id"]):
				by.get_or_add(o["topic"]["about"], []).append(o)
		if by.is_empty():
			continue
		var chosen: Dictionary = rng.pick(by[rng.pick(by.keys())])
		return {"id": chosen["row"]["id"], "lines": said_by(chosen["row"], chosen["topic"], pair[0], pair[1])}
	return {}


static func said_by(row: Dictionary, t: Dictionary, a: HeroData, b: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Array in row["lines"]:
		var h: HeroData = a if l[0] == "a" else b
		out.append({"who": h.hero_id, "text": _way(l[1], h).format(t["words"])})
	return out


## In their own way: by a trait of theirs, by what happened to them before the light, or by the trait theirs is most like.
static func _way(line: Variant, h: HeroData) -> String:
	if line is String:
		return line
	for k: String in h.personality_traits + ([h.trauma] as Array[String]) + _likes(h):
		if (line as Dictionary).has(k):
			return line[k]
	return line[""]


static func _likes(h: HeroData) -> Array[String]:
	var out: Array[String] = []
	for t: String in h.personality_traits:
		out.append(str(Traits.row(t).get("like", "-")))
	return out


## Seconds a line stays up.
static func seconds(text: String) -> float:
	return float(table()["pace"]["line"]) + float(table()["pace"]["letter"]) * text.length()
