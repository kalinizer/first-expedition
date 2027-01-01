class_name Marking extends RefCounted
## What the living do about it: the next floor entered without a word, a piece of the killer brought to the grave, and a
## place at home that goes by a dead one's name. Words and numbers: data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")


## A squad is leaving. Whoever was with somebody who did not come back says nothing on the way in, once.
static func hush(s: GameSession, people: Array) -> void:
	var quiet: bool = false
	for f: Dictionary in s.memorial.fallen:
		var was: Array = f.get("squad", [])
		if f.get("silence_kept", false) or was.is_empty():
			continue
		if people.any(func(h: HeroData) -> bool: return was.has(h.hero_id)):
			f["silence_kept"] = true
			quiet = true
	if not quiet or s.raid == null:
		return
	s.raid.mind["hushed"] = float(table()["silence"]["seconds"])
	s.say(str(table()["silence"]["line"]), "grief", true)


## The fight is over: who was in it with each of the dead, and who paid back whoever killed them.
static func after(s: GameSession, r: Dictionary) -> void:
	var slew: Dictionary = s.raid.record.get("slew", {})
	var t: Dictionary = table()["piece"]
	for d: Dictionary in r["dead"]:
		var f: Dictionary = s.memorial.of(d["id"])
		if f.is_empty():
			continue
		f["squad"] = (r["survivors"] as Array).duplicate()
		var killer: int = -1
		for e: Dictionary in r["timeline"]:
			if e["kind"] == "death" and e.get("hero", "") == d["id"]:
				killer = int(e.get("by", -1))
		var who: HeroData = s.hero(str(slew.get(str(killer), ""))) if killer >= 0 else null
		if who == null:
			continue                    # it got away, or nobody who ended it came home
		var what: String = str(DeterministicStream.derive(s.root, "LOSS", DeterministicStream.hash_text("piece " + str(d["id"]))).pick(t["things"]))
		f["piece"] = {"by": who.hero_id, "name": who.given_name(), "what": what}
		s.say(str(t["line"]).format({"who": who.given_name(), "dead": str(f["name"]).get_slice(" ", 0), "what": what}), "grief", true)


static func piece_line(f: Dictionary) -> String:
	var p: Dictionary = f.get("piece", {})
	return "" if p.is_empty() else str(table()["piece"]["page"]).format({"who": p["name"], "what": p["what"]})


static func places() -> Array:
	return table()["places"]


static func place_name(id: String) -> String:
	for p: Dictionary in places():
		if p["id"] == id:
			return p["name"]
	return ""


## "" when the place can be named after this one.
static func name_problem(s: GameSession, dead: String, place: String) -> String:
	var f: Dictionary = s.memorial.of(dead)
	if f.is_empty():
		return "There is nobody to name it after"
	if place_name(place) == "":
		return "There is no such place"
	if f.has("place"):
		return "One place already goes by that name"
	for o: Dictionary in s.memorial.fallen:
		if str(o.get("place", "")) == place:
			return "It is %s's %s already" % [str(o["name"]).get_slice(" ", 0), place_name(place)]
	return ""


static func name_place(s: GameSession, dead: String, place: String) -> Dictionary:
	var why: String = name_problem(s, dead, place)
	if why != "":
		return s.no(why)
	var f: Dictionary = s.memorial.of(dead)
	f["place"] = place
	s.say(str(table()["named"]).format({"sign": sign_of(f)}), "bond")
	return GameSession.OK


## "Nio's yard", as it stands on the sign.
static func sign_of(f: Dictionary) -> String:
	return "%s's %s" % [str(f["name"]).get_slice(" ", 0), place_name(f["place"])]


static func place_line(f: Dictionary) -> String:
	return "" if not f.has("place") else str(table()["place_page"]).format({"sign": sign_of(f)})
