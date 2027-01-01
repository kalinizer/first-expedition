class_name Visits extends RefCounted
## Grief one can see: a friend stops at the empty bed or at the lantern, and somebody sits down beside them. It follows from who
## is mourning whom and from the hour, and changes nothing. Words and numbers under "visit" in data/home_life.json.

const FRIENDS: Array[String] = Mannerisms.CLOSE


static func rules() -> Dictionary:
	return Tables.table("home_life")["visit"]


static func _about(s: GameSession, h: HeroData) -> Dictionary:
	var g: Dictionary = s.grief_for.get(h.hero_id, {})
	if int(s.mourning.get(h.hero_id, 0)) <= 0 or not FRIENDS.has(str(g.get("kind", ""))):
		return {}
	return s.memorial.of(str(g["id"]))


static func _can(s: GameSession, h: HeroData) -> bool:
	return h.activity != "Tower" and not Masters.away(s, h) and not (s.trial.get("inside", false) and s.trial.get("hero_id", "") == h.hero_id) \
		and h.worst_wound() < Wounds.GRAVE and h.hero_id != str(s.decision.get("subject", ""))


## Who has stopped now: {who: hero id, dead: the memorial row, row: its place in the list, bed: whether the bed still stands out,
## sitter: hero id or ""}. Never more than a couple at once.
static func now(s: GameSession) -> Array[Dictionary]:
	var r: Dictionary = rules()
	var out: Array[Dictionary] = []
	var month: Dictionary = Mourning.at_the_lantern(s)
	if not month.is_empty() and _can(s, s.hero(month["who"])):       # a month on, and nobody sits down beside them
		out.append({"who": month["who"], "dead": month["dead"], "row": s.memorial.fallen.find(month["dead"]), "sitter": "", "bed": false})
		return out
	if not (r["hours"] as Array).has(float(s.clock.hour_of_day())):
		return out
	var busy: Dictionary = {}
	for h: HeroData in s.heroes:
		if out.size() >= int(r["most"]) or posmod(s.clock.hours + h.summon_index * 5, int(r["every"])) >= int(r["lasts"]):
			continue
		var f: Dictionary = _about(s, h)
		if f.is_empty() or not _can(s, h):
			continue
		busy[h.hero_id] = true
		out.append({"who": h.hero_id, "dead": f, "row": s.memorial.fallen.find(f), "sitter": "",
			"bed": int(f.get("bed", 0)) > 0 and s.clock.day() - int(f["day"]) < int(Tables.table("farewell")["empty_bed_days"])})
	var block: int = s.clock.hours / int(r["every"])
	for v: Dictionary in out:
		var best: String = ""
		var top: int = -1
		var friends: Array[String] = s.bonds.bonded_partners(v["who"])
		for o: HeroData in s.heroes:
			if busy.has(o.hero_id) or not _can(s, o) or s.bonds.feuding(v["who"], o.hero_id):
				continue
			var worth: int = (1000000 if friends.has(o.hero_id) else 0) + posmod(DeterministicStream.hash_text("%s %s %d" % [v["who"], o.hero_id, block]), 1000)
			if worth > top:
				best = o.hero_id
				top = worth
		v["sitter"] = best
		busy[best] = true
	return out


## What the page of this person says they are doing, or {}: {do, why}.
static func page(s: GameSession, h: HeroData) -> Dictionary:
	var r: Dictionary = rules()
	for v: Dictionary in now(s):
		var dead: String = str(v["dead"]["name"]).get_slice(" ", 0)
		if v["who"] == h.hero_id:
			return {"do": str(r["bed" if v["bed"] else "grave"]).format({"dead": dead}), "why": str(r["why"]).format({"dead": dead})}
		if v["sitter"] == h.hero_id:
			return {"do": str(r["sit"]).format({"who": s.hero(v["who"]).given_name()}), "why": str(r["sit_why"])}
	return {}
