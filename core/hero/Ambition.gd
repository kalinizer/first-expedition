class_name Ambition extends RefCounted
## What somebody wants out of all this. It is not the wooden bird on the sill (Nature.goal) but what they go up for. It comes from who they
## are and what they have been through, so it changes when enough has happened that speaks for something else, and they say why. Whoever
## gets there is glad for a few days, and then wants something new. Words and numbers: data/ambitions.json.
##   GameSession.ambitions   hero id -> {id, day, n: how far, had: [ids], rest: day until which they want nothing}


static func data() -> Dictionary:
	return Tables.table("ambitions")


static func of(s: GameSession, h: HeroData) -> String:
	return str((s.ambitions.get(h.hero_id, {}) as Dictionary).get("id", ""))


## How much speaks for it.
static func drive(h: HeroData, id: String) -> float:
	var row: Dictionary = data()["list"][id]
	var out: float = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id + id), "NATURE", 6).randf01() * float(data()["rules"]["luck"])
	for t: String in row["traits"]:
		out += float(h.has_trait(t))
	for m: Dictionary in h.memories:
		out += float((row["lived"] as Dictionary).get(m["kind"], 0.0))
	return out


static func _best(h: HeroData, had: Array) -> String:
	var best: String = ""
	for id: String in data()["list"]:
		if not had.has(id) and (best == "" or drive(h, id) > drive(h, best)):
			best = id
	return best if best != "" else "home"


static func dawn(s: GameSession) -> void:
	for id: String in s.ambitions.keys():
		if s.hero(id) == null:
			s.ambitions.erase(id)
	for h: HeroData in s.heroes:
		var row: Dictionary = s.ambitions.get(h.hero_id, {})
		if row.is_empty():
			s.ambitions[h.hero_id] = {"id": _best(h, []), "day": s.clock.day(), "n": 0, "had": [], "rest": 0}
		elif row["id"] == "":
			if s.clock.day() >= int(row["rest"]):
				row["id"] = _best(h, row["had"])
				row["day"] = s.clock.day()
				row["n"] = 0
		elif not _there(s, h, row):
			_other(s, h, row)


## What does not happen in a fight.
static func _there(s: GameSession, h: HeroData, row: Dictionary) -> bool:
	var got: bool = false
	match row["id"]:
		"quiet":
			got = Enough.stopped(h)
		"teach":
			got = s.heroes.any(func(o: HeroData) -> bool: return o != h and o.memories.any(func(m: Dictionary) -> bool:
				return m["kind"] == "taught_by" and m.get("who_id", "") == h.hero_id and int(m["day"]) >= int(row["day"])))
		"known":
			got = h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "promoted" and int(m["day"]) >= int(row["day"]))
	if got:
		_reached(s, h, row)
	return got


static func _reached(s: GameSession, h: HeroData, row: Dictionary) -> void:
	s.say(str(data()["list"][row["id"]]["done"]).format({"who": h.given_name()}), "good")
	h.add_loyalty(float(data()["rules"]["loyalty"]))
	h.add_composure(float(data()["rules"]["composure"]))
	(row["had"] as Array).append(row["id"])
	if (row["had"] as Array).size() >= (data()["list"] as Dictionary).size():
		row["had"] = [row["id"]]
	row["id"] = ""
	row["n"] = 0
	row["rest"] = s.clock.day() + int(data()["rules"]["after"])


static func _other(s: GameSession, h: HeroData, row: Dictionary) -> void:
	if s.clock.day() - int(row["day"]) < int(data()["rules"]["least"]):
		return
	var best: String = _best(h, row["had"])
	if best == row["id"] or drive(h, best) < drive(h, row["id"]) + float(data()["rules"]["steady"]):
		return
	var words: Dictionary = {"who": h.given_name(), "old": data()["list"][row["id"]]["what"], "new": data()["list"][best]["what"]}
	var why: String = ""
	for i: int in range(h.memories.size() - 1, -1, -1):
		var m: Dictionary = h.memories[i]
		if (data()["list"][best]["lived"] as Dictionary).has(m["kind"]) and (data()["text"]["because"] as Dictionary).has(m["kind"]):
			var text: String = str(data()["text"]["because"][m["kind"]])
			if not text.contains("{x}") or str(m.get("who", "")) != "":
				why = text.format({"x": m.get("who", "")})
				break
	words["why"] = why
	s.say(str(data()["text"]["changed" if why != "" else "changed_plain"]).format(words), "plain")
	row["id"] = best
	row["day"] = s.clock.day()
	row["n"] = 0


## After a fight, while the raid still stands.
static func after(s: GameSession, r: Dictionary) -> void:
	var won: bool = s.raid.outcome == "clear"
	var all_home: bool = (r["survivors"] as Array).size() >= 3 and s.raid.units.all(func(u: CombatUnit) -> bool: return u.hero == null or u.team != 0 or not u.dead)
	var hardest: CombatUnit = null
	var chief: bool = false
	for u: CombatUnit in s.raid.units:
		if u.team == 0 and u.hero != null and (hardest == null or u.damage_dealt > hardest.damage_dealt):
			hardest = u
		chief = chief or u.team == 1 and u.boss and u.dead
	for u: CombatUnit in s.raid.units:
		var h: HeroData = s.hero(u.hero.hero_id) if u.hero != null and u.team == 0 and not u.dead else null
		var row: Dictionary = s.ambitions.get(h.hero_id, {}) if h != null else {}
		if row.is_empty() or row["id"] == "":
			continue
		var by: bool = false
		match row["id"]:
			"lead":
				by = won and u.leader and all_home
			"strong":
				by = won and u == hardest and (r["survivors"] as Array).size() >= 3
			"home":
				by = all_home
			"answer":
				by = chief
			"truth":
				by = bool(r.get("first_clear", false))
		if by:
			row["n"] = int(row["n"]) + 1
			if int(row["n"]) >= int(data()["list"][row["id"]]["need"]):
				_reached(s, h, row)


## For Bearing: only where what they want has to do with what is about to happen.
static func parts(s: GameSession, h: HeroData, squad: Array, floor_num: int, leader_id: String) -> Array[Dictionary]:
	var id: String = of(s, h)
	if id == "" or squad.is_empty() or floor_num < 1:
		return []
	var fits: bool = true
	match id:
		"lead":
			fits = leader_id == h.hero_id
		"home":
			fits = squad.size() > 1
		"answer":
			fits = floor_num < 31 and str((Tables.table("floors_1_20")["floors"] as Dictionary).get(str(floor_num), {}).get("mode", "")) == "Boss"
		"truth":
			fits = floor_num > s.floors_cleared
	var row: Dictionary = data()["list"][id]
	if not fits or (row["part"] as Dictionary).is_empty():
		return []
	var part: Dictionary = (row["part"] as Dictionary).duplicate()
	part["text"] = str(row["why"]).format({"effects": Bearing.words(part)})
	return [part]


## For their page, or "" while they want nothing.
static func line(s: GameSession, h: HeroData) -> String:
	var id: String = of(s, h)
	if id == "":
		return ""
	var row: Dictionary = data()["list"][id]
	return str(data()["text"]["line"]).format({"what": row["what"], "count": str(row["count"]).format({"n": int(s.ambitions[h.hero_id]["n"])})})
