class_name WhyUs extends RefCounted
## Nobody here knows why they were called. Everybody believes something, and what is found in the Tower shows one belief after another
## to be wrong, until the ten finds of the first ten floors say what the light is. Then there is one question left. Words: data/why.json.
## What somebody believes is worked out from who they are and is never saved. Kept is only the one who was left behind at the handcart:
##   GameSession.lid   {id, name: the first person ever called, kid, read: pages found, had: [{floor, day, text}]}. {} in accounts from before.

const LAST: String = "last"                # the page that ten finds make, see Trace


static func table() -> Dictionary:
	return Tables.table("why")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


# ------------------------------------------------------------------ what they believe

## Whether the Master has been told, by the finds or by somebody who remembered.
static func out(s: GameSession) -> bool:
	return Trace.whole(s).has(LAST) or s.heroes.any(func(h: HeroData) -> bool: return h.feats.has("truth_heard") or Truth.knows(h))


static func informed(h: HeroData) -> bool:
	return Truth.knows(h) or h.feats.has("truth_heard") or h.is_anomaly


static func _speaks_for(h: HeroData, id: String) -> float:
	var row: Dictionary = table()["theories"][id]
	var sum: float = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id + id), "WHY").randf01() * rule("luck")
	for t: String in row["likes"]:
		sum += float(h.has_trait(t)) + float(h.trauma == t)
	if row.has("stars"):                     # whoever has carried a sword for a living thinks of one
		sum += rule("star") if h.star_rank >= int(row["stars"]) else -rule("star")
	return sum


## Every belief, the likeliest first.
static func _order(h: HeroData) -> Array:
	var all: Array = (table()["theories"] as Dictionary).keys()
	var of: Dictionary = {}
	for id: String in all:
		of[id] = _speaks_for(h, id)
	all.sort_custom(func(a: String, b: String) -> bool: return of[a] > of[b])
	return all


static func _ended(found: Dictionary, id: String) -> bool:
	return found.has(str(int(table()["theories"][id].get("ends", 0))))


static func theory(s: GameSession, h: HeroData) -> String:
	for id: String in _order(h):
		if not _ended(s.traces, id):
			return id
	return "none"


## The same, or "" for whoever knows better.
static func believes(s: GameSession, h: HeroData) -> String:
	return "" if informed(h) else theory(s, h)


## What the light has to do with calling ("call"), the Pad ("pad") and the Chamber ("gate"). "" while the Master does not know.
static func of_the_light(s: GameSession, what: String) -> String:
	return str(table()["light"][what]) if out(s) else ""


## How the end, the lie and the light belong together, for whoever knows all three.
static func fit(s: GameSession) -> String:
	return str(table()["light"]["fit"]).format({"world": s.world["name"], "end": s.world["end"]}) if s.one_world and Saga.known(s) and out(s) else ""


## What they believed until the find of these days: {was, floor}, or {}.
static func fell(s: GameSession, h: HeroData) -> Dictionary:
	for f: String in s.traces:
		if s.clock.day() - int(s.traces[f]["day"]) > int(rule("fresh")) or h.arrived_day > int(s.traces[f]["day"]):
			continue
		var before: Dictionary = s.traces.duplicate()
		before.erase(f)
		for id: String in _order(h):
			if not _ended(before, id):
				if _ended(s.traces, id):
					return {"was": id, "floor": f}
				break
	return {}


## For their page.
static func page(s: GameSession, h: HeroData) -> String:
	if Truth.knows(h):
		return str(table()["knows"])
	if h.feats.has("truth_heard"):
		return str(table()["heard"])
	return "" if h.is_anomaly else str(table()["theories"][theory(s, h)]["page"])


## The first thing somebody says in the light.
static func first_words(h: HeroData) -> String:
	return str(_came(h)[0])


## What they were holding when the light took them. It is never worth anything, and nobody throws it away.
static func in_hand(h: HeroData) -> String:
	return str(_came(h)[1])


static func _came(h: HeroData) -> Array:
	return DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "WHY", 1).pick(table()["first_words"])


## Whether these two come to speak of it today.
static func talked(s: GameSession, a: HeroData) -> bool:
	return not informed(a) and DeterministicStream.derive(s.root, "WHY", DeterministicStream.hash_text("%s %d" % [a.hero_id, s.clock.day()])).chance(rule("talk"))


# ------------------------------------------------------------------ the one question

## What is asked at the moment, or "" when it has been answered.
static func question(s: GameSession) -> String:
	var q: Dictionary = table()["questions"]
	if LastDoor.chosen(s) != "":
		return ""
	if out(s):
		return str(q["back"])
	if s.floors_cleared == 0:
		return str(q["start"])
	for f: int in range(1, mini(s.floors_cleared, int(Trace.table()[LAST]["floors"][1])) + 1):
		if not s.traces.has(str(f)):
			return str(q["missed"]).format({"floor": f})
	return str(q["lid"]).format({"name": s.lid["name"]}) if s.lid.has("name") and s.floors_cleared < 4 else str(q["light"])


# ------------------------------------------------------------------ the lid of the handcart

static func begin(s: GameSession) -> void:
	s.lid = {"read": 0, "had": []}


## The first person ever called is the one they are waiting for.
static func arrive(s: GameSession, h: HeroData) -> void:
	if not s.lid.has("read") or s.lid.has("id"):
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "WHY", 2)
	var kid: String = h.given_name()
	for i: int in 20:
		kid = MultiverseGenerator.person_name(s.world_of(h), rng).get_slice(" ", 0)
		if kid != h.given_name():
			break
	s.lid.merge({"id": h.hero_id, "name": h.given_name(), "kid": kid})


## What a find says in this account.
static func text_of(s: GameSession, key: String) -> String:
	return str(table()["lid"]["first"]).format(s.lid) if key == "1" and s.lid.has("name") else str(Trace.page(key)["text"])


## Whoever it concerns now: themselves, or whoever has known this place longest.
static func _keeper(s: GameSession) -> HeroData:
	var h: HeroData = s.hero(str(s.lid.get("id", "")))
	if h != null:
		return h
	for o: HeroData in s.heroes:
		if h == null or o.arrived_day < h.arrived_day:
			h = o
	return h


## After a floor has been won. Nobody can walk past these. Who never saw the lid may still come on the writing later.
static func after(s: GameSession, r: Dictionary) -> void:
	if not s.lid.has("name") or s.heroes.is_empty():
		return
	var t: Dictionary = table()["lid"]
	var floor_num: int = int(r["floor"])
	if (s.lid["had"] as Array).is_empty() and not _opens(s, floor_num):
		return
	var text: String = ""
	if (s.lid["had"] as Array).is_empty():
		text = _first_page(s)                 # the report shows the find itself. This is what became of it
	elif r["first_clear"] and int(s.lid["read"]) < (t["pages"] as Array).size() and s.floors_cleared >= int(t["pages"][int(s.lid["read"])]["floor"]):
		text = str(t["pages"][int(s.lid["read"])]["text"]).format(s.lid)
		s.lid["read"] = int(s.lid["read"]) + 1
	if text == "":
		return
	var first: bool = (s.lid["had"] as Array).is_empty()
	s.lid["had"].append({"floor": floor_num, "day": s.clock.day(), "text": text})
	var line: String = _taken(s, first)
	s.say(line, "bond")
	r["lid"] = {"title": t["title"], "text": "" if first and r.has("trace") else text, "after": line}
	if first:
		_catch_up(s, floor_num)


## Whether the trail is open: the lid was read, or a later floor turned the writing up.
static func _opens(s: GameSession, floor_num: int) -> bool:
	if s.traces.has("1") or bool(s.lid.get("caught", false)):
		return true
	if floor_num <= 1:
		return false
	if DeterministicStream.derive(s.root, "LID", floor_num).chance(rule("catch")):
		s.lid["caught"] = true
		return true
	return false


## The first page: the lid itself if it was found, else the latest writing whose floor is already behind them.
static func _first_page(s: GameSession) -> String:
	if s.traces.has("1"):
		return text_of(s, "1")
	var text: String = ""
	for p: Dictionary in table()["lid"]["pages"]:
		if int(p["floor"]) <= s.floors_cleared:
			text = str(p["text"]).format(s.lid)
		else:
			break
	return text


## Pages whose floors were already cleared when the trail opened late. They go on the map, not into this report.
static func _catch_up(s: GameSession, _floor_num: int) -> void:
	var t: Dictionary = table()["lid"]
	while int(s.lid["read"]) < (t["pages"] as Array).size() and s.floors_cleared >= int(t["pages"][int(s.lid["read"])]["floor"]):
		var p: Dictionary = t["pages"][int(s.lid["read"])]
		var text: String = str(p["text"]).format(s.lid)
		if not (s.lid["had"] as Array).any(func(h: Dictionary) -> bool: return str(h["text"]) == text):
			s.lid["had"].append({"floor": int(p["floor"]), "day": s.clock.day(), "text": text})
		s.lid["read"] = int(s.lid["read"]) + 1



static func _taken(s: GameSession, first: bool) -> String:
	var t: Dictionary = table()["lid"]
	var who: HeroData = _keeper(s)
	if who.hero_id == s.lid["id"]:
		who.add_stress(4.0)
		who.add_loyalty(2.0)
		return str(t["here"] if first else t["here_again"][int(s.lid["read"]) % (t["here_again"] as Array).size()]).format(s.lid)
	return str(t["gone" if s.memorial.of(s.lid["id"]).is_empty() else "dead"]).format(s.lid.merged({"who": who.given_name()}))


## The pages of one floor. The lid itself is the find of Floor 1, and is not repeated here.
static func pages(s: GameSession, floor_num: int) -> Array:
	var had: Array = s.lid.get("had", [])
	var from: int = 1 if not had.is_empty() and s.traces.has("1") and str(had[0]["text"]) == text_of(s, "1") else 0
	return had.slice(from).filter(func(p: Dictionary) -> bool: return int(p["floor"]) == floor_num)


## The line the ending has for whoever wrote, or "" when there is nothing to say.
static func at_the_door(s: GameSession, went_home: bool) -> String:
	var t: Dictionary = table()["lid"]
	if int(s.lid.get("read", 0)) < (t["pages"] as Array).size() or not went_home or _keeper(s) == null:
		return ""
	var here: bool = s.hero(s.lid["id"]) == null and s.memorial.of(s.lid["id"]).is_empty() and (s.ending["went"] as Array).has(s.lid["name"])
	return str(t["door" if here else "door_late"]).format(s.lid.merged({"who": _keeper(s).given_name()}))


# ------------------------------------------------------------------ once it is known

## The answer comes home with the tenth find. Whoever read it knows, and the Master decides who else does.
static func asks(s: GameSession) -> Dictionary:
	if not Trace.whole(s).has(LAST) or s.told.has("same light") or s.heroes.is_empty():
		return {}
	s.told["same light"] = {"day": s.clock.day(), "times": 1}
	if s.heroes.any(func(h: HeroData) -> bool: return h.feats.has("truth_heard")):
		return {}                              # somebody had worked it out, and everybody has heard
	var by: HeroData = null
	for h: HeroData in s.heroes:
		if not h.is_anomaly and (by == null or _last_find(h) > _last_find(by)):
			by = h
	if by == null:
		return {}
	by.feats["truth_day"] = s.clock.day()
	var e: Dictionary = CourtyardEvents._event(by, null, {"told": Revolt.words("told"), "keeps": "They will." if Truth.keeps(by) else "They do not trust you enough. They will not."})
	e["id"] = "same_light"
	return e


static func _last_find(h: HeroData) -> int:
	var at: int = -1
	for m: Dictionary in h.memories:
		if m["kind"] == "trace":
			at = maxi(at, int(m["day"]) * 100 + int(m["floor"]))
	return at


## What this call broke off. "" while the Master does not know that it breaks anything off.
static func left(s: GameSession, h: HeroData) -> String:
	if not out(s):
		return ""
	return str(table()["left_line"]).format({"left": DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "WHY", 3).pick(table()["left"])})
