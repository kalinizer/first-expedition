class_name Keepsake extends RefCounted
## What of the dead goes on being there: the thing a friend wears from then on, the work they left half done, and the letter
## they never gave to anybody. Kept on the row of the memorial; only the wearing is kept on the friend too. Chance from its own
## stream, by the id of the dead, so no other draw moves. Words and numbers: data/loss.json.


static func table() -> Dictionary:
	return Tables.table("loss")


static func _rng(s: GameSession, key: String) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "LOSS", DeterministicStream.hash_text(key))


## The closest of those still here, or null. Only friends and family.
static func closest(s: GameSession, f: Dictionary) -> HeroData:
	for m: Dictionary in f.get("mourners", []):
		var o: HeroData = s.hero(str(m["id"]))
		if o != null and Mannerisms.CLOSE.has(str(m.get("kind", ""))):
			return o
	return null


## Somebody has just been buried: what they leave lying about.
static func buried(s: GameSession, h: HeroData) -> void:
	var f: Dictionary = s.memorial.of(h.hero_id)
	var rng: DeterministicStream = _rng(s, "left " + h.hero_id)
	var work: Dictionary = table()["work"]
	var at: String = h.station if (work["things"] as Dictionary).has(h.station) else "barracks"
	f["work"] = {"at": at, "thing": str(rng.pick(work["things"][at])), "by": "", "by_name": ""}
	var letter: Dictionary = table()["letter"]
	if rng.chance(float(letter["chance"])):
		var to: HeroData = closest(s, f)
		var lines: Array = (letter["past"] as Dictionary).get(h.trauma, letter["any"])
		f["letter"] = {"to": to.given_name() if to != null else "", "day": s.clock.day() + int(letter["found_after"]), "found": false,
			"text": "%s %s %s" % [str(rng.pick(letter["open"])).format({"to": to.given_name() if to != null else str(letter["nobody"])}), str(rng.pick(lines)), str(rng.pick(letter["close"]))]}


## The letter, once somebody has come across it.
static func letter_of(f: Dictionary) -> String:
	var l: Dictionary = f.get("letter", {})
	return str(l["text"]) if l.get("found", false) else ""


## What one of them wears of the dead, as the page says it, or "".
static func wears_line(h: HeroData) -> String:
	return "" if h.wears.is_empty() else str(table()["wear"]["page"]).format({"dead": h.wears["name"], "thing": h.wears["thing"]})


static func work_line(f: Dictionary) -> String:
	var w: Dictionary = f.get("work", {})
	if w.is_empty():
		return ""
	var t: Dictionary = table()["work"]
	return str(t["done" if w["by"] != "" else "standing"]).format({"thing": w["thing"], "who": w["by_name"], "Thing": str(w["thing"]).left(1).to_upper() + str(w["thing"]).substr(1)})


## What still stands unfinished, newest first, no more than there is room to show.
static func standing(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
		var w: Dictionary = s.memorial.fallen[i].get("work", {})
		if not w.is_empty() and w["by"] == "" and out.size() < int(table()["work"]["shown"]):
			out.append({"dead": s.memorial.fallen[i]["id"], "at": w["at"], "thing": w["thing"]})
	return out


static func dawn(s: GameSession) -> void:
	for f: Dictionary in s.memorial.fallen:
		if not f.has("work") and not f.has("letter"):
			continue                       # from before any of this was written down
		var after: int = s.clock.day() - int(f["day"])
		var name_of: String = str(f["name"]).get_slice(" ", 0)
		var wear: Dictionary = table()["wear"]
		if after == int(wear["after_days"]):
			var o: HeroData = closest(s, f)
			if o != null:
				o.wears = {"id": f["id"], "name": name_of, "thing": str(_rng(s, "wear " + str(f["id"])).pick(wear["things"])), "visual": (f["visual"] as Dictionary).duplicate()}
				s.say(str(wear["line"]).format({"who": o.given_name(), "dead": name_of, "thing": o.wears["thing"]}), "plain", true)
		var l: Dictionary = f.get("letter", {})
		if not l.is_empty() and not l["found"] and s.clock.day() >= int(l["day"]):
			l["found"] = true
			s.say(str(table()["letter"]["found"]).format({"dead": name_of}), "grief", true)
		_finish(s, f, name_of, after)


## Somebody who works where it lies may take it up, in the first days. After that it stays as it is.
static func _finish(s: GameSession, f: Dictionary, name_of: String, after: int) -> void:
	var w: Dictionary = f.get("work", {})
	var t: Dictionary = table()["work"]
	if w.is_empty() or w["by"] != "" or after < 1 or after > int(t["days"]):
		return
	var there: Array[HeroData] = s.heroes.filter(func(o: HeroData) -> bool: return o.station == w["at"] and not s.raid_squad.has(o.hero_id))
	if there.is_empty():
		return
	var rng: DeterministicStream = _rng(s, "work %s %d" % [f["id"], after])
	if not rng.chance(float(t["chance"])):
		return
	var friend: HeroData = closest(s, f)
	var by: HeroData = friend if friend != null and there.has(friend) else rng.pick(there)
	w["by"] = by.hero_id
	w["by_name"] = by.given_name()
	by.add_composure(float(t["composure"]))
	s.say(str(t["line"]).format({"who": by.given_name(), "dead": name_of, "thing": w["thing"]}), "plain", true)
