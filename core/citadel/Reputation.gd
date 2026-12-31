class_name Reputation extends RefCounted
## What people on the road say about the Master, and what it does to somebody who arrives having heard it. Only from what really happened:
## the dead and those sent away are read off the save, the rest is written down as it happens (GameSession.deeds: deed -> days). What has
## stopped is slowly forgotten. Words and numbers in data/reputation.json.
## GameSession.called: {} or {id, day}: the name they last had for you out there.

const KEEP: int = 40                     # days written down for one deed


static func table() -> Dictionary:
	return Tables.table("reputation")


static func words(key: String) -> String:
	return str(table()["text"][key])


static func note(s: GameSession, deed: String) -> void:
	var days: Array = s.deeds.get(deed, [])
	days.append(s.clock.day())
	while days.size() > KEEP:
		days.pop_front()
	s.deeds[deed] = days
	if deed in ["kept", "broke"]:
		Deeds.note(s, "word_kept" if deed == "kept" else "word_broken", [])


## An answer that counts as a deed.
static func answered(s: GameSession, event: String, choice: String) -> void:
	var deed: String = str((table()["answers"] as Dictionary).get("%s:%s" % [event, choice], ""))
	if deed != "":
		note(s, deed)


## The days on which it happened.
static func days(s: GameSession, deed: String) -> Array:
	match deed:
		"dead":
			return _graves(s, func(f: Dictionary) -> bool: return int(f["floor"]) != 0)
		"pad":
			return _graves(s, func(f: Dictionary) -> bool: return str(f["cause"]).begins_with("Synthesised"))
		"example":
			return _graves(s, func(f: Dictionary) -> bool: return f["cause"] == Revolt.words("cause"))
		"sent":
			return s.sent_away.map(func(g: Dictionary) -> int: return int(g["day"]))
		"rest":
			return s.heroes.filter(Enough.stopped).map(func(h: HeroData) -> int: return int(h.feats["stopped"]))
	return s.deeds.get(deed, [])


static func _graves(s: GameSession, which: Callable) -> Array:
	return s.memorial.fallen.filter(which).map(func(f: Dictionary) -> int: return int(f["day"]))


## 0 when nobody talks about it, 1 when everybody does.
static func size(s: GameSession, deed: String) -> float:
	var row: Dictionary = table()["tales"][deed]
	var sum: float = 0.0
	for d: int in days(s, deed):
		sum += pow(0.5, maxf(0.0, s.clock.day() - d) / float(table()["half"]))
	return clampf(sum / float(row["full"]), 0.0, 1.0) if sum >= float(row["from"]) * 0.75 else 0.0


## What is told of you, the loudest first: {id, size, count}.
static func tales(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in table()["tales"]:
		var big: float = size(s, id)
		if big > 0.0:
			out.append({"id": id, "size": big, "count": days(s, id).size()})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _loud(a) > _loud(b) if _loud(a) != _loud(b) else a["id"] < b["id"])
	return out


static func _loud(t: Dictionary) -> float:
	var row: Dictionary = table()["tales"][t["id"]]
	return float(t["size"]) * float(row.get("loud", absf(float(row["trust"])) + absf(float(row["fear"]))))


static func title_of(id: String) -> String:
	return str(table()["tales"][id]["name"])


static func _sure(t: Dictionary) -> String:
	return str((table()["sure"] as Array)[clampi(int(float(t["size"]) * 3.0), 0, 2)])


static func _tale(t: Dictionary) -> String:
	var told: String = str(table()["tales"][t["id"]]["tale"])
	return told.replace("{count} times", "once").format(t) if int(t["count"]) == 1 else told.format(t)


## One tale as a sentence: "People say two go in at your place and one comes out. 3 went that way."
static func line(t: Dictionary) -> String:
	return words("line").format({"sure": _sure(t), "tale": _tale(t)})


## What they call you, as a sentence.
static func called(s: GameSession) -> String:
	var all: Array[Dictionary] = tales(s)
	return words("nobody") if all.is_empty() else words("called").format({"name": title_of(all[0]["id"])})


# ------------------------------------------------------------------ somebody arrives

## Which of it somebody has heard: the loudest, and one of the others.
static func heard(s: GameSession, h: HeroData) -> Array[Dictionary]:
	var all: Array[Dictionary] = tales(s)
	if all.size() <= 2:
		return all
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "REPUTE", h.summon_index)
	return [all[0], all[rng.range_i(1, all.size() - 1)]]


## Called once for each newcomer. They come in trusting or fearing you for a reason, and they say which.
static func arrive(s: GameSession, h: HeroData) -> void:
	var known: Array[Dictionary] = heard(s, h)
	if known.is_empty():
		return
	var trust: float = 0.0
	var fear: float = 0.0
	for t: Dictionary in known:
		trust += float(table()["tales"][t["id"]]["trust"]) * float(t["size"])
		fear += float(table()["tales"][t["id"]]["fear"]) * float(t["size"])
	trust = clampf(trust, float(table()["trust"][0]), float(table()["trust"][1]))
	fear = clampf(fear, float(table()["fear"][0]), float(table()["fear"][1]))
	h.add_loyalty(trust)
	h.add_stress(fear)
	var said: Array = table()["tales"][known[0]["id"]]["said"]
	var says: String = str(said[posmod(h.summon_index, said.size())])
	h.remember({"kind": "told_of", "day": s.clock.day(), "what": " and ".join(known.map(func(t: Dictionary) -> String: return title_of(t["id"]))),
		"said": says, "trust": trust, "fear": fear})
	s.say(words("arrives").format({"who": h.given_name(), "said": says}), "plain")


static func _memory(h: HeroData) -> Dictionary:
	for m: Dictionary in h.memories:
		if m["kind"] == "told_of":
			return m
	return {}


## What they said when they came in, or "".
static func said(h: HeroData) -> String:
	return str(_memory(h).get("said", ""))


## How they came in, and because of what, in words. "" for somebody who had heard nothing.
static func manner(h: HeroData) -> String:
	var m: Dictionary = _memory(h)
	if m.is_empty():
		return ""
	var good: float = float(m["trust"]) - float(m["fear"])
	var at: int = 0 if good < -16.0 else 1 if good < -4.0 else 2 if good < 4.0 else 3 if good < 11.0 else 4
	return "%s. %s" % [words_of(at), words("why").format({"names": m["what"]})]


static func words_of(at: int) -> String:
	return str((table()["text"]["manner"] as Array)[at])


# ------------------------------------------------------------------ every dawn

## The Master hears of it when they have a new name out there.
static func dawn(s: GameSession) -> void:
	var all: Array[Dictionary] = tales(s)
	if all.is_empty() or s.called.get("id", "") == all[0]["id"] or s.clock.day() - int(s.called.get("day", -99)) < 5:
		return
	var old: String = str(s.called.get("id", ""))
	s.called = {"id": all[0]["id"], "day": s.clock.day()}
	var v: Dictionary = {"name": title_of(all[0]["id"]), "sure": _sure(all[0]), "tale": _tale(all[0]), "old": title_of(old) if old != "" else ""}
	s.say(words("now" if old == "" else "again").format(v), "bad" if float(table()["tales"][all[0]["id"]]["trust"]) < 0.0 else "good")
