class_name Repute extends RefCounted
## What newcomers have already heard about the Master. Nothing is kept for it: it is read out of what happened (the fallen and
## how they died, who was let go, what is kept in the memorial), so it can be neither wrong nor out of date, and old saves have one.
## Rules and words: data/repute.json.


static func rules() -> Dictionary:
	return Tables.table("repute")


## How much of each kind there is, over the days anybody remembers.
static func counts(s: GameSession) -> Dictionary:
	var since: int = s.clock.day() - int(rules()["days"])
	var out: Dictionary = {"feeds": 0, "hangs": 0, "spends": 0, "brings": 0, "spares": 0, "keeps": s.memorial.relics.size()}
	for f: Dictionary in s.memorial.fallen:
		if int(f["day"]) <= since:
			continue
		var cause: String = str(f["cause"])
		if cause == Revolt.words("cause"):
			out["hangs"] += 1
		elif cause.begins_with("Synthesised into") or cause == str(AltarDescent.rules()["cause"]):
			out["feeds"] += 1
		elif int(f.get("floor", 0)) > 0:
			out["spends"] += 1
	for f: Variant in s.spared:
		out["spares"] += int(s.spared[f])
	if out["spends"] == 0 and s.floors_cleared >= 3 and s.clock.day() > int(rules()["days"]):
		out["brings"] = 1
	return out


## What is said, the loudest first: [{kind, n, loud, name, why, help}]. Two at most: nobody tells a long story about a stranger.
static func said(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if s.clock.day() < int(rules()["day"]):
		return out
	var n: Dictionary = counts(s)
	for kind: String in rules()["kinds"]:
		var row: Dictionary = rules()["kinds"][kind]
		if int(n[kind]) < int(row["from"]):
			continue
		var why: String = str(row["why"])
		var days: int = int(rules()["days"])
		out.append({"kind": kind, "n": n[kind], "loud": minf(float(rules()["loud"]), 1.0 + 0.5 * (float(n[kind]) / float(row["from"]) - 1.0)), "name": row["name"], "help": row["help"],
			"why": why % [n[kind], days] if why.count("%d") == 2 else why % (days if kind == "brings" else n[kind])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["loud"] > b["loud"] or a["loud"] == b["loud"] and a["kind"] < b["kind"])
	return out.slice(0, 2)


## What somebody makes of it on the day they arrive: {loyalty, stress, composure, line}. {} when there is nothing to have heard.
static func heard(s: GameSession, h: HeroData) -> Dictionary:
	var out: Dictionary = {"loyalty": 0.0, "stress": 0.0, "composure": 0.0, "line": ""}
	var most: float = 0.0
	for r: Dictionary in said(s):
		var row: Dictionary = rules()["kinds"][r["kind"]]
		var means: float = float(r["loud"])
		for t: String in row["traits"]:
			if h.has_trait(t):
				means *= float(row["traits"][t])
		for k: String in ["loyalty", "stress", "composure"]:
			out[k] += float(row.get(k, 0.0)) * means
		if absf(means) > most:
			most = absf(means)
			out["line"] = str(rules()["text"]["heard"]) % [h.given_name(), row["said"]]
	if out["line"] == "":
		return {}
	for k: String in ["loyalty", "stress", "composure"]:
		out[k] = clampf(out[k], -float(rules()["most"][k]), float(rules()["most"][k]))
	return out


static func arrive(s: GameSession, h: HeroData) -> void:
	var r: Dictionary = heard(s, h)
	if r.is_empty():
		return
	h.add_loyalty(r["loyalty"])
	h.add_stress(r["stress"])
	h.add_composure(r["composure"])
	s.say(r["line"], "good" if float(r["loyalty"]) > 0.0 else "bad")
