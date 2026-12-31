class_name LastWish extends RefCounted
## What somebody asks of a friend with their last breath, and what becomes of it. Only a friend who was there and saw it can be asked, and only
## for something the Master can help with or stand in the way of: finish that floor, see that somebody comes home, or leave the place alone for a
## while. It is written on the friend, with its last day. Kept or broken it stays with them. Nothing else in the game waits for it.
## GameSession.wishes: [{who, dead, name, kind, floor, other, other_name, left, until, raid}]. Numbers and words: data/mechanics.json, "wish".


static func table() -> Dictionary:
	return Tables.table("mechanics")["wish"]


static func of(s: GameSession, id: String) -> Dictionary:
	for w: Dictionary in s.wishes:
		if w["who"] == id:
			return w
	return {}


static func _say(s: GameSession, w: Dictionary, line: String) -> String:
	var h: HeroData = s.hero(w["who"])
	return str(table()["kinds"][w["kind"]][line]).format({"who": h.given_name() if h != null else "", "dead": w["name"], "other": w["other_name"], "floor": int(w["floor"]), "until": int(w["until"]), "left": int(w["left"])})


## For the page of whoever has given their word.
static func line(s: GameSession, id: String) -> String:
	var w: Dictionary = of(s, id)
	return "" if w.is_empty() else _say(s, w, "line")


## Before a squad goes up: what this floor means to a word somebody has given.
static func at_door(s: GameSession, floor_num: int) -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in s.wishes:
		if int(w["floor"]) == floor_num and w["kind"] != "home" and s.hero(w["who"]) != null:
			out.append(_say(s, w, "line"))
	return out


## Somebody is being buried. Their ties are still there.
static func ask(s: GameSession, h: HeroData, r: Dictionary) -> void:
	var t: Dictionary = table()
	if not bool(t["on"]) or s.wishes.size() >= int(t["most"]):
		return
	var friends: Array[String] = s.bonds.bonded_partners(h.hero_id)
	var there: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead and u.saw.has(h.hero_id) and friends.has(u.hero.hero_id) and of(s, u.hero.hero_id).is_empty())
	if there.is_empty():
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "WISH", int(s.cursors.get("RAID", 0)) * 16 + (r["dead"] as Array).size())
	if not rng.chance(float(t["chance"])):
		return
	var who: HeroData = (rng.pick(there) as CombatUnit).hero
	var floor_num: int = int(s.raid.bp.floor_number)
	var others: Array[HeroData] = s.heroes.filter(func(o: HeroData) -> bool: return o != h and o != who and not s.bonds.between(h.hero_id, o.hero_id).is_empty() and not s.raid.units.any(func(u: CombatUnit) -> bool: return u.hero == o and u.dead))
	var kinds: Array = (t["kinds"] as Dictionary).keys().filter(func(k: String) -> bool:
		return not others.is_empty() if k == "home" else not SideDoors.is_door(floor_num) and (k != "floor" or s.raid.outcome != "clear"))
	if kinds.is_empty():
		return
	var kind: String = rng.pick(kinds)
	var other: HeroData = rng.pick(others) if kind == "home" else null
	var w: Dictionary = {"who": who.hero_id, "dead": h.hero_id, "name": h.given_name(), "kind": kind, "floor": floor_num, "other": other.hero_id if other != null else "",
		"other_name": other.given_name() if other != null else "", "left": int(t["kinds"][kind].get("times", 0)), "until": s.clock.day() + int(t["kinds"][kind]["days"]), "raid": int(s.cursors.get("RAID", 0))}
	s.wishes.append(w)
	r.get_or_add("wishes", []).append({"title": str(t["title"]), "text": _say(s, w, "asked")})
	s.say(_say(s, w, "asked"), "grief")


## A squad is home. What it did counts for whoever gave their word before it left.
static func after(s: GameSession, r: Dictionary) -> void:
	var here: Array = r["survivors"]
	for w: Dictionary in s.wishes.duplicate():
		if int(w["raid"]) == int(s.cursors.get("RAID", 0)) or s.hero(w["who"]) == null:
			continue
		var same: bool = int(w["floor"]) == int(r["floor"])
		match w["kind"]:
			"floor":
				if same and r["outcome"] == "clear" and here.has(w["who"]):
					_over(s, w, true, r)
			"leave":
				if same and here.has(w["who"]):
					_over(s, w, false, r)
			"home":
				if here.has(w["other"]):
					w["left"] = int(w["left"]) - 1
					if int(w["left"]) <= 0:
						_over(s, w, true, r)


static func dawn(s: GameSession) -> void:
	for w: Dictionary in s.wishes.duplicate():
		if s.hero(w["who"]) == null:
			if str(s.taken.get("id", "")) != w["who"]:
				s.wishes.erase(w)            # nobody left who gave it
		elif w["other"] != "" and s.hero(w["other"]) == null and str(s.taken.get("id", "")) != w["other"]:
			_over(s, w, false, {})
		elif s.clock.day() >= int(w["until"]) and (s.raid == null or not s.raid_squad.has(w["who"])):
			_over(s, w, w["kind"] == "leave", {})


static func _over(s: GameSession, w: Dictionary, kept: bool, r: Dictionary) -> void:
	var t: Dictionary = table()
	var h: HeroData = s.hero(w["who"])
	var how: Dictionary = t["kept" if kept else "broken"]
	var said: String = _say(s, w, "kept" if kept else "broken")
	h.add_stress(float(how["stress"]))
	h.add_loyalty(float(how["loyalty"]))
	h.remember({"kind": "wish_kept" if kept else "wish_broken", "day": s.clock.day(), "floor": int(w["floor"]), "who": w["name"], "who_id": w["dead"]})
	Deeds.note(s, "wish_kept" if kept else "wish_broken", [w["who"]], {"to": [w["dead"]], "names": {w["dead"]: w["name"]}, "floor": int(w["floor"])})
	s.wishes.erase(w)
	s.say(said, "bond" if kept else "grief")
	if not r.is_empty():
		r.get_or_add("wishes", []).append({"title": str(t["title"]), "text": said})
