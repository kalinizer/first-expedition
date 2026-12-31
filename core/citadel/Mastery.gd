class_name Mastery extends RefCounted
## What the Master gets better at by doing it. Nobody picks anything: giving orders makes somebody good at giving orders, and whoever stops
## is slowly out of practice. The effects are small, and people take them each in their own way: a proud one obeys a Master who calls
## everything themself less, not more. Numbers and words: data/mastery.json.
##
##   GameSession.mastery  {done: {craft: {n, best, day, today, level}}, log: [{craft, level, day}], table: {floor: day},
##                        calls: {orders, talks} of the fight that is on}


static func data() -> Dictionary:
	return Tables.table("mastery")


static func crafts() -> Dictionary:
	return data()["crafts"]


static func _say(key: String, words: Dictionary = {}) -> String:
	return str(data()["text"][key]).format(words)


static func _row(s: GameSession, craft: String) -> Dictionary:
	return (s.mastery.get("done", {}) as Dictionary).get(craft, {})


static func _level_at(n: float) -> int:
	var out: int = 0
	for at: Variant in data()["rules"]["at"]:
		out += int(n >= float(at))
	return out


static func level(s: GameSession, craft: String) -> int:
	return _level_at(float(_row(s, craft).get("n", 0.0)))


## What it gives now, 0 without any practice.
static func gives(s: GameSession, craft: String) -> float:
	return float(crafts()[craft]["gives"]) * level(s, craft)


## Called where the Master has just done something that worked.
static func did(s: GameSession, craft: String, much: float = 1.0) -> void:
	var done: Dictionary = s.mastery.get_or_add("done", {})
	var row: Dictionary = done.get_or_add(craft, {"n": 0.0, "best": 0.0, "day": s.clock.day(), "today": 0.0, "level": 0})
	if int(row["day"]) != s.clock.day():
		row["today"] = 0.0
	var by: float = minf(much, float(data()["rules"]["a_day"]) - float(row["today"]))
	row["day"] = s.clock.day()
	if by <= 0.0:
		return
	row["today"] = float(row["today"]) + by
	row["n"] = float(row["n"]) + by
	row["best"] = maxf(float(row["best"]), float(row["n"]))
	if _level_at(float(row["n"])) > int(row["level"]):       # level is the best it has been: the news come once
		row["level"] = _level_at(float(row["n"]))
		_news(s, craft, int(row["level"]))


static func _news(s: GameSession, craft: String, now: int) -> void:
	var row: Dictionary = crafts()[craft]
	s.say(str(data()["text"]["level"][now]).format({"craft": str(row["name"]).to_lower(), "does": _does(craft, now)}), "good")
	var log: Array = s.mastery.get_or_add("log", [])
	log.append({"craft": craft, "level": now, "day": s.clock.day()})
	if now < int(data()["rules"]["known"]):
		return
	var said: Dictionary = {}
	for h: HeroData in s.heroes:
		var how: int = _takes(h, craft)
		if how == 0:
			continue
		h.add_loyalty(float(data()["rules"]["loyalty"][0 if how > 0 else 1]))
		if not said.has(how):
			said[how] = true
			s.say(_say("liked" if how > 0 else "minded", {"who": h.given_name(), "word": row["word"]}), "good" if how > 0 else "bad")


## 1 when this person likes a Master who is known for it, -1 when they mind, 0 when they do not care either way.
static func _takes(h: HeroData, craft: String) -> int:
	var like: bool = (crafts()[craft]["like"] as Array).any(func(t: String) -> bool: return h.has_trait(t))
	var mind: bool = (crafts()[craft]["minds"] as Array).any(func(t: String) -> bool: return h.has_trait(t))
	return int(like) - int(mind)


static func dawn(s: GameSession) -> void:
	var r: Dictionary = data()["rules"]
	for craft: String in s.mastery.get("done", {}):
		var row: Dictionary = s.mastery["done"][craft]
		if s.clock.day() - int(row["day"]) > int(r["idle"]):
			row["n"] = maxf(float(row["n"]) * float(r["fade"]), float(row["best"]) * float(r["keep"]))
	var fresh: Dictionary = s.mastery.get("table", {})
	for f: Variant in fresh.keys():
		if s.clock.day() - int(fresh[f]) > int(r["table_days"]):
			fresh.erase(f)


# ------------------------------------------------------------------ where it comes from

## After a fight, real or at the table: how much of it the Master called.
static func fought(s: GameSession) -> void:
	var calls: Dictionary = s.mastery.get("calls", {})
	if int(calls.get("orders", 0)) > 0:
		did(s, "command", minf(2.0, int(calls["orders"]) * 0.5))
	if int(calls.get("talks", 0)) > 0:
		did(s, "talking")
	s.mastery.erase("calls")


## One order in a fight. Counted as it is given and saved with the rest, so that a fight that was loaded counts like any other.
static func called(s: GameSession, order: String) -> void:
	var what: String = "talks" if order == "parley" else "orders" if ["arrow", "shift", "hold", "point", "flare"].has(order) else ""
	if what != "":
		var calls: Dictionary = s.mastery.get_or_add("calls", {})
		calls[what] = int(calls.get(what, 0)) + 1


static func rehearsed(s: GameSession, floor_num: int) -> void:
	did(s, "table", 2.0)
	(s.mastery.get_or_add("table", {}) as Dictionary)[floor_num] = s.clock.day()


# ------------------------------------------------------------------ what it does

## For Bearing: what this person makes of a Master like that.
static func parts(s: GameSession, h: HeroData, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var calls: float = gives(s, "command")
	if calls > 0.0:
		var proud: bool = h.has_trait("Proud") or h.has_trait("Lone Wolf")
		var part: Dictionary = {"obey": -calls * 0.5 if proud else calls}
		part["text"] = _say("part_proud" if proud else "part", {"effects": Bearing.words(part)})
		out.append(part)
	var calm: float = gives(s, "table")
	if calm > 0.0 and floor_num > 0 and (s.mastery.get("table", {}) as Dictionary).has(floor_num) \
			and s.clock.day() - int(s.mastery["table"][floor_num]) <= int(data()["rules"]["table_days"]):
		var part: Dictionary = {"fear": -calm}
		part["text"] = _say("part_table", {"effects": Bearing.words(part)})
		out.append(part)
	return out


static func more_talks(s: GameSession) -> int:
	return floori(gives(s, "talking"))


# ------------------------------------------------------------------ to be read

static func _does(craft: String, lvl: int) -> String:
	var n: float = float(crafts()[craft]["gives"]) * lvl
	var text: String = str(crafts()[craft]["does"])
	if craft == "talking":
		return text.format({"n": floori(n)}) if floori(n) > 0 else "A little more, and you have time for one more talk a day."
	return text.format({"n": roundi(n * 100.0) if text.contains("{n}%") else roundi(n)})


## The best first: [{name, stage, does, level, share, out}], share is how far to the next level.
static func lines(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Array = data()["rules"]["at"]
	for craft: String in s.mastery.get("done", {}):
		var row: Dictionary = _row(s, craft)
		var lvl: int = level(s, craft)
		var from: float = float(at[lvl - 1]) if lvl > 0 else 0.0
		var idle: int = s.clock.day() - int(row["day"])
		out.append({"name": crafts()[craft]["name"], "stage": data()["text"]["stage"][lvl], "does": _does(craft, lvl) if lvl > 0 else "", "level": lvl,
			"n": float(row["n"]), "share": 1.0 if lvl >= at.size() else (float(row["n"]) - from) / (float(at[lvl]) - from),
			"out": _say("fades", {"days": idle}) if idle > int(data()["rules"]["idle"]) else ""})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["n"] > b["n"] if a["n"] != b["n"] else a["name"] < b["name"])
	return out


## When you got there, the latest first.
static func history(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in s.mastery.get("log", []):
		out.push_front(_say("since", {"day": int(e["day"]), "craft": str(crafts()[e["craft"]]["name"]).to_lower(), "stage": data()["text"]["stage"][int(e["level"])]}))
	return out.slice(0, int(data()["rules"]["lines"]))
