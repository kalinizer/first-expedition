class_name Annals extends RefCounted
## What really happened to a world, from the seed alone, and never saved. A few sides want different things and act on it; each act
## needs facts that earlier acts made true, so every event knows what caused it and what it changed. The words are in data/history.json.
## Everything else reads from here: the floors, who holds them, the elites, the bosses, the keepers, the errands and the long story.
## What the player has found out of it is in Lore.gd. {sides: {id: {..}}, people: {id: {..}}, events: [{..}], made, src, use}

const SAME: Array[String] = ["hide", "buy", "break", "rise", "tend", "burn", "mutiny", "betray", "reopen", "silence"]     # goes on where its cause was
const AGAIN: Array[String] = ["march", "siege", "heir", "warn"]                                                      # can happen twice

static var _made: Dictionary = {}          # root -> annals
static var _marks: Dictionary = {}


static func table() -> Dictionary:
	return Tables.table("history")


static func words(key: String) -> String:
	return str(table()["text"][key])


static func of(root: int, w: Dictionary = {}) -> Dictionary:
	if not _made.has(root):
		if _made.size() > 30:
			_made.clear()
		_made[root] = make(root, w if not w.is_empty() else OneWorld.generate(root))
	return _made[root]


## The first of several tries that holds together. The last one is taken as it is, and x_annals checks that it never comes to that.
static func make(root: int, w: Dictionary) -> Dictionary:
	var a: Dictionary = {}
	for i: int in int(table()["rules"]["tries"]):
		a = _live(w, DeterministicStream.derive(root, "ANNALS", i))
		a["tries"] = i + 1
		if faults(a).is_empty():
			break
	_floors(a, root, w)
	return a


# ------------------------------------------------------------------ how it went

static func _live(w: Dictionary, rng: DeterministicStream) -> Dictionary:
	var t: Dictionary = table()
	var a: Dictionary = {"sides": {}, "people": {}, "events": [], "end": w["end"]}
	a["deed"] = rng.range_i(0, 2)
	a["use"] = rng.pick(t["uses"].keys())
	a["src"] = str(t["sources"][w["end"]][a["deed"]]).format({"capital": w["capital"]})
	a["made"] = t["uses"][a["use"]]["made"]
	var towns: Array = rng.shuffled(w["towns"]).slice(0, 9)
	var kinds: Array = ["crown", "risen"] + rng.shuffled(["temple", "guild", "watch", "scholars", "healers", "carriers", "growers", "diggers"]).slice(0, rng.range_i(2, 3))
	for k: String in kinds:
		_side(a, w, k, towns, rng)
	var facts: Dictionary = {}
	var used: Dictionary = {}
	var goal: int = rng.range_i(int(t["rules"]["least"]), int(t["rules"]["most"]))
	while (a["events"] as Array).size() < goal:
		var able: Array[Dictionary] = _able(a, facts, used)
		if able.is_empty():
			break
		_happens(a, w, _weighed(able, rng), facts, used, towns, rng)
	_the_end(a, w, facts, towns, rng)
	var years: int = 0
	for i: int in range((a["events"] as Array).size() - 1, -1, -1):
		a["events"][i]["year"] = years
		if i < a["events"].size() - 1:
			years += rng.range_i(0, 3)
	for e: Dictionary in a["events"]:        # only now is it known how long it took
		e["truth"] = str(e["truth"]).replace("{years}", str(maxi(2, years)))
	return a


static func _side(a: Dictionary, w: Dictionary, kind: String, towns: Array, rng: DeterministicStream) -> String:
	var row: Dictionary = table()["kinds"][kind]
	var id: String = "s%d" % (a["sides"] as Dictionary).size()
	var home: DimensionData = rng.pick(towns)
	a["sides"][id] = {"id": id, "kind": kind, "name": str(rng.pick(row["names"])).format({"crown": w["crown"], "risen": w["risen"], "town": home.world_name}),
		"seat": home.world_name, "want": rng.pick(row["wants"]), "way": rng.pick(table()["ways"]), "power": 3, "lead": "", "people": []}
	a["sides"][id]["lead"] = _person(a, w, id, towns, rng, str(rng.pick(table()["roles"][kind])))
	return id


static func _person(a: Dictionary, w: Dictionary, side: String, towns: Array, rng: DeterministicStream, role: String = "") -> String:
	var id: String = "p%d" % (a["people"] as Dictionary).size()
	var from: DimensionData = rng.pick(towns)
	var name: String = Saga._person(w, from, rng)
	for i: int in 20:
		if not (a["people"] as Dictionary).values().any(func(p: Dictionary) -> bool: return p["name"] == name):
			break
		name = Saga._person(w, from, rng)
	a["people"][id] = {"id": id, "name": name, "side": side, "town": from.world_name, "role": role, "alive": true, "deeds": []}
	a["sides"][side]["people"].append(id)
	return id


static func _fact(f: String, s: String, t: String) -> String:
	return ":".join(PackedStringArray(Array(f.split(":")).map(func(x: String) -> String: return s if x == "S" else t if x == "T" else x)))


## Everything somebody could do next, and how much they would want to.
static func _able(a: Dictionary, facts: Dictionary, used: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for act: Dictionary in table()["acts"]:
		if int(used.get(act["id"], 0)) >= (2 if AGAIN.has(act["id"]) else 1):
			continue
		for s: String in a["sides"]:
			var side: Dictionary = a["sides"][s]
			if int(side["power"]) <= 0 or not (act["kinds"] as Array).is_empty() and not (act["kinds"] as Array).has(side["kind"]) and not (side["kind"] == "split" and (act["kinds"] as Array).has("risen")):
				continue
			for t: String in ((a["sides"] as Dictionary).keys() if act["other"] else [""]):
				if t == s or (act["needs"] as Array).any(func(f: String) -> bool: return not facts.has(_fact(f, s, t))) \
						or (act["not"] as Array).any(func(f: String) -> bool: return facts.has(_fact(f, s, t))):
					continue
				var want: bool = (act["wants"] as Array).has(side["want"])
				var way: bool = (act["ways"] as Array).has(side["way"])
				var worth: float = float(act["w"]) * (2.0 if want else 1.0) * (1.8 if way else 1.0)
				if not want and not way and not ((act["wants"] as Array).is_empty() and (act["ways"] as Array).is_empty()):
					worth *= 0.3                 # it is not like them
				out.append({"act": act, "s": s, "t": t, "worth": worth, "why": "want" if want else "way" if way else ""})
	return out


static func _weighed(able: Array[Dictionary], rng: DeterministicStream) -> Dictionary:
	var at: float = rng.randf01() * able.reduce(func(n: float, o: Dictionary) -> float: return n + float(o["worth"]), 0.0)
	for o: Dictionary in able:
		at -= float(o["worth"])
		if at <= 0.0:
			return o
	return able[-1]


static func _alive(a: Dictionary, side: String) -> Array:
	return (a["sides"][side]["people"] as Array).filter(func(p: String) -> bool: return a["people"][p]["alive"])


static func _somebody(a: Dictionary, w: Dictionary, side: String, towns: Array, rng: DeterministicStream, lead: float) -> String:
	var row: Dictionary = a["sides"][side]
	if row["lead"] != "" and rng.chance(lead):
		return row["lead"]
	var others: Array = _alive(a, side).filter(func(p: String) -> bool: return p != row["lead"])
	return rng.pick(others) if not others.is_empty() and rng.chance(0.65) else _person(a, w, side, towns, rng)


static func _happens(a: Dictionary, w: Dictionary, o: Dictionary, facts: Dictionary, used: Dictionary, towns: Array, rng: DeterministicStream) -> void:
	var act: Dictionary = o["act"]
	var n: int = (a["events"] as Array).size()
	var causes: Array = []
	for f: String in act["needs"]:
		if not causes.has(facts[_fact(f, o["s"], o["t"])]):
			causes.append(facts[_fact(f, o["s"], o["t"])])
	var p: String = _somebody(a, w, o["s"], towns, rng, 0.0 if act["id"] == "heir" else 0.45)
	var q: String = _somebody(a, w, o["t"], towns, rng, 0.6) if o["t"] != "" else ""
	var town: String = (rng.pick(towns) as DimensionData).world_name
	if SAME.has(act["id"]) and not causes.is_empty():
		town = a["events"][causes[0]]["town"]
	elif act["id"] == "siege":
		town = a["sides"][o["t"]]["seat"]
	used[act["id"]] = int(used.get(act["id"], 0)) + 1
	var born: String = ""
	if act["id"] == "break":
		born = _side(a, w, "split", towns, rng)
		var old: String = a["sides"][born]["lead"]
		(a["sides"][o["s"]]["people"] as Array).erase(p)
		if a["sides"][o["s"]]["lead"] == p:
			a["sides"][o["s"]]["lead"] = _person(a, w, o["s"], towns, rng, a["people"][p]["role"])
		a["people"].erase(old)               # whoever led them out leads them
		a["sides"][born].merge({"lead": p, "people": [p]}, true)
		a["people"][p].merge({"side": born, "role": rng.pick(table()["roles"]["split"])}, true)
		facts["knows:" + born] = n
		facts["feud:%s:%s" % [born, o["s"]]] = n
	_write(a, w, act, n, o["s"], o["t"], p, q, town, causes, rng, a["sides"][born]["name"] if born != "" else "")
	a["events"][n]["why"] = o["why"]
	for f: String in act["takes"]:
		facts.erase(_fact(f, o["s"], o["t"]))
	for f: String in act["gives"]:
		facts[_fact(f, o["s"], o["t"])] = n
	for who: String in act["power"]:
		var side: Dictionary = a["sides"][o["s"] if who == "S" else o["t"]]
		side["power"] = maxi(1, int(side["power"]) + int(act["power"][who]))      # beaten, and still there
	if act["dies"] == "q":
		a["people"][q]["alive"] = false
		if a["sides"][o["t"]]["lead"] == q:
			a["sides"][o["t"]]["lead"] = ""
			facts["dead:" + str(o["t"])] = n
	if act["id"] == "heir":
		a["sides"][o["s"]]["lead"] = p
		a["people"][p]["role"] = rng.pick(table()["roles"][a["sides"][o["s"]]["kind"]])
		a["sides"][o["s"]]["way"] = rng.pick(table()["ways"])


static func _write(a: Dictionary, w: Dictionary, act: Dictionary, n: int, s: String, t: String, p: String, q: String, town: String, causes: Array, rng: DeterministicStream, born: String = "") -> void:
	var v: Dictionary = {"S": a["sides"][s]["name"], "T": a["sides"][t]["name"] if t != "" else "", "p": a["people"][p]["name"], "q": a["people"][q]["name"] if q != "" else "",
		"town": town, "src": a["src"], "use": table()["uses"][a["use"]]["text"], "made": a["made"], "made_cap": Saga._cap(a["made"]), "N": born, "many": rng.pick(table()["rules"]["many"]), "blame": Saga._blamed(w)}
	var knows: Array = [s]
	if t != "" and (not act["hidden"] or act["id"] in ["buy", "swear"]):
		knows.append(t)
	var e: Dictionary = {"id": "e%d" % n, "n": n, "act": act["id"], "by": s, "to": t, "p": p, "q": q, "town": town, "causes": causes, "hidden": act["hidden"], "knows": knows,
		"twist": act["twist"], "props": act["props"], "v": v, "truth": _line(rng.pick(act["truth"]), v), "claim": _line(str(act["claim"]), v),
		"proof": _line(str(act["proof"]), v), "left": _line(str(act["left"]), v), "gist": str(table()["gist"][act["id"]]).format(v)}
	a["events"].append(e)
	a["people"][p]["deeds"].append(n)
	if q != "":
		a["people"][q]["deeds"].append(n)


const VERBS: Dictionary = {"has": "have", "is": "are", "wants": "want", "asks": "ask", "says": "say", "pays": "pay", "needs": "need", "knows": "know", "holds": "hold", "was": "were", "speaks": "speak"}
const MANY: Array[String] = ["Barefoot", "People", "Unsigned", "Washed", "Forty", "Men", "ferrymen", "Walked-Out"]


## "The ferrymen of Ugus have", "the House of Scales has".
static func plural(name: String) -> bool:
	var word: String = name.get_slice(" of ", 0).get_slice(" at ", 0).get_slice(" ", name.get_slice(" of ", 0).get_slice(" at ", 0).get_slice_count(" ") - 1)
	return MANY.has(word) or word.ends_with("s")


## A sentence can begin with "the temple at ...", and some sides are many.
static func _line(text: String, v: Dictionary) -> String:
	for k: String in ["S", "T", "A", "B", "G", "side"]:
		if v.has(k) and plural(str(v[k])):
			for verb: String in VERBS:
				text = text.replace("{%s} %s " % [k, verb], "{%s} %s " % [k, VERBS[verb]])
	var out: String = text.format(v)
	for stop: String in [". the ", "? the ", ": the "]:
		if stop != ": the ":
			out = out.replace(stop, stop.left(2) + "The ")
	return Saga._cap(out)


## "The Salt Guild says: there was a fever." The claim keeps its capital, it is a sentence of its own.
static func _cap_side(side: String, claim: String) -> String:
	if claim.contains(side) and claim.contains(" say"):      # it already says who says so
		return claim
	return "%s %s" % [_line(words("told_by") + " ", {"side": side}).strip_edges(), claim]


## Somebody still had it, and it had gone wrong before. Then somebody wrote down who was to have done it.
static func _the_end(a: Dictionary, w: Dictionary, facts: Dictionary, towns: Array, rng: DeterministicStream) -> void:
	var t: Dictionary = table()
	var who: String = ""
	var best: float = -1.0
	for s: String in a["sides"]:
		var worth: float = 4.0 * float(facts.has("holds:" + s)) + 3.0 * float(facts.has("used:" + s)) + float(facts.has("harm:" + s)) + 0.1 * float(a["sides"][s]["power"])
		if worth > best:
			best = worth
			who = s
	var causes: Array = []
	for f: String in ["holds:" + who, "used:" + who, "harm:" + who, "hid:" + who, "warned:" + who, "silenced:" + who, "reopened", "loose", "fighting", "burned"]:
		if facts.has(f) and not causes.has(facts[f]):
			causes.append(facts[f])
	var n: int = a["events"].size()
	var harmed: String = (a["events"] as Array).filter(func(e: Dictionary) -> bool: return e["act"] in ["harm", "find"])[-1]["town"]
	var deed: String = str(Saga.table()["deeds"][w["end"]][a["deed"]])
	_write(a, w, {"id": "end", "truth": [deed.replace("{who}", "{S}").replace("{capital}", w["capital"]) + ". " + str(rng.pick(t["begun"])).format({"first": a["events"][0]["town"], "where": harmed})], "claim": t["last"]["claim"], "proof": t["last"]["proof"],
		"left": t["last"]["left"], "hidden": true, "twist": "made", "props": "burnt"}, n, who, "", _somebody(a, w, who, towns, rng, 0.8), "", w["capital"], causes, rng)
	var liar: String = ""
	for f: String in ["bought:", "pact:%s:" % who]:
		for s: String in a["sides"]:
			if liar == "" and s != who and facts.has(f + s):
				liar = s
				causes = [n, facts[f + s]]
	for s: String in rng.shuffled((a["sides"] as Dictionary).keys()):
		if liar == "" and s != who and facts.has("knows:" + s):
			liar = s
			causes = [n, facts["knows:" + s]]
	if liar == "":
		liar = (a["sides"] as Dictionary).keys().filter(func(s: String) -> bool: return s != who)[0]
		causes = [n]
	_write(a, w, {"id": "cover", "truth": t["cover"]["truth"], "claim": t["cover"]["claim"], "proof": t["cover"]["proof"], "left": t["cover"]["left"], "hidden": true, "twist": "behind", "props": "store"},
		n + 1, liar, who, _somebody(a, w, liar, towns, rng, 0.5), "", (rng.pick(towns) as DimensionData).world_name, causes, rng)
	a["who"] = who
	a["liar"] = liar
	a["facts"] = facts.keys()


# ------------------------------------------------------------------ whether it holds together

## Everything an event rests on, all the way down.
static func roots(a: Dictionary, n: int) -> Array:
	var out: Array = []
	var open: Array = [n]
	while not open.is_empty():
		for c: int in a["events"][open.pop_back()]["causes"]:
			if not out.has(c):
				out.append(c)
				open.append(c)
	return out


## Why a world is thrown away before anybody sees it. [] when it is sound.
static func faults(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var acts: Dictionary = {}
	var busy: Dictionary = {}
	var gone: Dictionary = {}
	for e: Dictionary in a["events"]:
		acts[e["act"]] = true
		busy[e["by"]] = true
		if e["to"] != "":
			busy[e["to"]] = true
		if int(e["n"]) > 0 and (e["causes"] as Array).is_empty():
			out.append("%s has no cause" % e["id"])
		if (e["causes"] as Array).any(func(c: int) -> bool: return c >= int(e["n"])):
			out.append("%s comes before its cause" % e["id"])
		for p: String in [e["p"], e["q"]]:
			if gone.has(p):
				out.append("%s acts after death" % p)
		if e["act"] in ["silence", "betray"]:
			gone[e["q"]] = true
		for k: String in ["truth", "proof", "left", "claim"]:
			if str(e[k]).contains("{"):
				out.append("%s says %s" % [e["id"], e[k]])
	if acts.size() < 9:
		out.append("only %d kinds of event" % acts.size())
	if not acts.has("harm") or not acts.has("use"):
		out.append("nothing went wrong")
	if busy.size() < 3:
		out.append("only %d sides" % busy.size())
	if hidden(a).size() < 5:
		out.append("nothing to find out")
	if roots(a, (a["events"] as Array).size() - 2).size() < 4:
		out.append("it ended out of nowhere")
	if (a["people"] as Dictionary).values().filter(func(p: Dictionary) -> bool: return p["alive"] and not (p["deeds"] as Array).is_empty()).size() < 5:
		out.append("nobody is left")
	return out


static func hidden(a: Dictionary) -> Array:
	return (a["events"] as Array).filter(func(e: Dictionary) -> bool: return e["hidden"])


## What a side says about an event, and whether it lies, is mistaken or tells the truth.
static func says(a: Dictionary, side: String, e: Dictionary) -> Dictionary:
	if not e["hidden"]:
		return {"text": e["truth"], "how": "true"}
	return {"text": e["claim"], "how": "lie" if (e["knows"] as Array).has(side) else "mistake"}


## What a world has in common with another, apart from its names: who did what to whom for which reason.
static func shape(a: Dictionary) -> String:
	return "%s/%s/%s" % [a["use"], a["deed"], ",".join((a["events"] as Array).map(func(e: Dictionary) -> String:
		return "%s.%s.%s" % [e["act"], a["sides"][e["by"]]["kind"], a["sides"][e["to"]]["kind"] if e["to"] != "" else ""]))]


# ------------------------------------------------------------------ where it can be met

## floor -> {event, holder, role: "proof" | "left" | "boss", person}. Every ten floors on their own, so that a floor somebody knows
## stays what it is however tall the Tower gets. The higher, the later: the end is at the top.
static func _floors(a: Dictionary, root: int, _w: Dictionary) -> void:
	var out: Dictionary = {}
	var guard: Dictionary = {}
	var met: Dictionary = {}
	var all: Array = a["events"]
	var kept: Dictionary = Keepers.plan(root, _w)
	for ten: int in ceili(TowerGenerator.top_floor() / 10.0):
		var rng: DeterministicStream = DeterministicStream.derive(root, "ANNALS", 1000 + ten)
		var part: Array = all.slice(all.size() * ten / 3, all.size() * (ten + 1) / 3) if ten < 3 else rng.shuffled(all).slice(0, 5)
		var plain: Array = []
		for f: int in range(ten * 10 + 1, ten * 10 + 11):
			if boss_kind(f) == "":
				plain.append(f)
			else:
				out[f] = _boss(a, part, met, rng)
		var first: Array = rng.shuffled(plain).slice(0, part.size())
		first.sort()
		for i: int in first.size():
			out[first[i]] = {"event": part[i]["n"], "holder": part[i]["by"], "role": "proof", "person": part[i]["p"]}
		for f: int in plain:
			if not out.has(f):
				var near: Array = part.filter(func(e: Dictionary) -> bool: return e["to"] != "")
				var e: Dictionary = rng.pick(near if not near.is_empty() else part)
				out[f] = {"event": e["n"], "holder": e["to"] if e["to"] != "" else e["by"], "role": "left", "person": e["q"] if e["q"] != "" and a["people"][e["q"]]["alive"] else e["p"]}
		var secret: Array = part.filter(func(e: Dictionary) -> bool: return e["hidden"])
		if secret.is_empty():
			secret = hidden(a)
		secret = rng.shuffled(secret)
		var i: int = 0
		for f: int in kept:
			if (f - 1) / 10 == ten:
				guard[f] = secret[i % secret.size()]["n"]
				i += 1
	a["floors"] = out
	a["guards"] = guard


static func _boss(a: Dictionary, part: Array, met: Dictionary, rng: DeterministicStream) -> Dictionary:
	var fit: Array = []
	for e: Dictionary in part:
		for p: String in [e["p"], e["q"], a["sides"][e["by"]]["lead"]]:
			if p != "" and not met.has(p) and not fit.has(p) and a["people"].has(p):
				fit.append(p)
	if fit.is_empty():
		fit = (a["people"] as Dictionary).keys().filter(func(p: String) -> bool: return not met.has(p) and not a["people"][p]["deeds"].is_empty())
	if fit.is_empty():
		fit = [a["events"][-1]["p"]]
	fit = rng.shuffled(fit)
	fit.sort_custom(func(x: String, y: String) -> bool: return a["people"][x]["role"] != "" and a["people"][y]["role"] == "")
	var who: Dictionary = a["people"][fit[0]]
	met[fit[0]] = true
	return {"event": who["deeds"][0] if not (who["deeds"] as Array).is_empty() else part[0]["n"], "holder": who["side"], "role": "boss", "person": fit[0]}


## Whoever waits on a floor whose goal is one of them, or "".
static func boss_kind(floor_num: int) -> String:
	var row: Dictionary = (Tables.table("floors_1_20")["floors"] as Dictionary).get(str(floor_num), {})
	return str(row["waves"][0].get("any", [row["waves"][0].get("spawn", [])])[0][0][0]) if row.get("mode", "") == "Boss" else ""


## The elites a side or its work brings out: side_<kind> and made_<use>.
static func marks() -> Dictionary:
	if _marks.is_empty():
		for k: String in table()["kinds"]:
			_marks["side_" + k] = table()["kinds"][k]["mark"]
		for u: String in table()["uses"]:
			_marks["made_" + u] = table()["uses"][u]["mark"]
	return _marks
