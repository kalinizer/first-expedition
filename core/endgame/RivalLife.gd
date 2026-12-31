class_name RivalLife extends RefCounted
## What becomes of the other Masters through you. Who they are and how they climb by themselves follows from the seed (RivalMasters); only what
## has really happened between you and them is kept: GameSession.rivals: {more: {name: renown}, news: [{day, name, doctrine, text, gained}], stung: {name: day}}.
## It is always told, and it is only ever their own place on the board: nobody comes to undo what you do. Numbers and words: data/rivals.json, "life".

const KEEP: int = 20                     # lines of news


static func table() -> Dictionary:
	return Tables.table("rivals")["life"]


static func more(s: GameSession, called: String) -> int:
	return int((s.rivals.get("more", {}) as Dictionary).get(called, 0))


static func _row(s: GameSession, called: String) -> Dictionary:
	for r: Dictionary in RivalMasters.roster(s.root):
		if r["name"] == called:
			return r
	return {}


## days: how many of their own ordinary days it is worth to them, so that it weighs the same for the first and the last.
static func _note(s: GameSession, called: String, days: float, text: String) -> void:
	var r: Dictionary = _row(s, called)
	if r.is_empty():
		return
	var by: int = maxi(roundi(float(r["rate"]) * days), -RivalMasters.renown_on(r, s.clock.day()) - more(s, called))
	(s.rivals.get_or_add("more", {}) as Dictionary)[called] = more(s, called) + by
	var list: Array = s.rivals.get_or_add("news", [])
	list.append({"day": s.clock.day(), "name": called, "doctrine": r["doctrine"], "text": text, "gained": by})
	if list.size() > KEEP:
		list.pop_front()


## Their squad met yours in a rift.
static func rift(s: GameSession, called: String, won: bool, dead: int) -> void:
	var t: Dictionary = table()["rift"]
	_note(s, called, -float(t["lost"]) - float(t["each"]) * dead if won else float(t["won"]),
		str(t["text_dead" if dead > 0 else "text_lost"] if won else t["text_won"]).format({"n": dead}))


## Somebody of yours went to them. A star is worth more there than here.
static func joined(s: GameSession, h: HeroData, called: String) -> void:
	_note(s, called, float(table()["joined"]["star"]) * h.star_rank, str(table()["joined"]["text"]).format({"who": h.given_name()}))


## And came home again.
static func left_them(s: GameSession, h: HeroData, called: String) -> void:
	_note(s, called, -float(table()["left"]["star"]) * h.star_rank, str(table()["left"]["text"]).format({"who": h.given_name()}))


## You went past somebody on the board. They sleep on it: see dawn().
static func passed(s: GameSession, called: String) -> void:
	var r: Dictionary = _row(s, called)
	var t: Dictionary = table()["passed"]
	var stung: Dictionary = s.rivals.get_or_add("stung", {})
	if r.is_empty() or s.clock.day() - int(stung.get(called, -999)) < int(t["again"]):
		return
	stung[called] = s.clock.day()


## The morning after, what they do about it is what somebody like them does.
static func dawn(s: GameSession) -> void:
	for called: String in s.rivals.get("stung", {}):
		if int(s.rivals["stung"][called]) == s.clock.day() - 1:
			var how: Dictionary = table()["passed"][_row(s, called)["doctrine"]]
			_note(s, called, float(how["days"]), str(how["text"]))


## With what they did by themselves, newest first.
static func news(s: GameSession, days: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var from: int = s.clock.day() - days + 1
	var own: Array = s.rivals.get("news", [])
	for i: int in range(own.size() - 1, -1, -1):
		if int(own[i]["day"]) >= from:
			out.append((own[i] as Dictionary).merged({"yours": true}))
	out.append_array(RivalMasters.news(s.root, from, s.clock.day()))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["day"] > b["day"] if a["day"] != b["day"] else int(a.get("yours", false)) > int(b.get("yours", false)) if a.get("yours", false) != b.get("yours", false) \
			else a["name"] < b["name"] if a["name"] != b["name"] else a["text"] < b["text"])
	return out
