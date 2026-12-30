class_name Habits extends RefCounted
## What a life does to how somebody fights. Between fights only, with no chance in it: the same life gives the same person.
##
## 1. A fight leaves moments (Lived). Each person reads one thing into each of them: which one follows from their traits,
##    a bent of their own and what they already believe. So two people can take different lessons from the same minute.
## 2. Readings are evidence, for one way and one sort of enemy. It fades. One fight is never enough.
## 3. With enough of it they try something: one way moves one step. Never more than one thing at a time.
## 4. After a few more fights with that sort they judge it against what they were used to: kept, halved or given up.
##    What was given up is left alone for a while.
##
## HeroData.habits = {v, ways: {sort: {way: value}}, sum: {sort/way: [evidence, fights, moments, floor, day]},
##   usual: {sort: how it usually goes}, met: {sort: fights}, trying: {sort: {...}}, off: {sort/way: fights left}, log: [...], with: {id: fights},
##   plans: {plan: value}, style}
## No habits at all is the person everybody was before there were any.


static func rule(key: String) -> Variant:
	return Ways.table()["learn"][key]


static var paused: bool = false            # for tests and trials: as if "on" were false


static func on() -> bool:
	return bool(Ways.table()["on"]) and not paused


## Their book, with every page there is.
static func book(h: HeroData) -> Dictionary:
	if not h.habits.has("v") or not h.habits.has("log") or not h.habits.has("often"):
		var whole: Dictionary = {"v": int(Ways.table()["version"])}
		for k: String in ["ways", "sum", "usual", "met", "trying", "off", "often", "with", "plans"]:
			whole[k] = h.habits.get(k, {})
		whole["log"] = h.habits.get("log", [])
		h.habits = whole
	return h.habits


# ------------------------------------------------------------------ into a fight

## What they bring into this one: {sort: {way: value}}. Their own, what the people beside them add, and nothing out of bounds.
static func for_fight(h: HeroData, known: float) -> Dictionary:
	var out: Dictionary = {}
	if not on():
		return out
	var ways: Dictionary = h.habits.get("ways", {})
	var drill: Dictionary = Ways.table()["squad"]["drill"]
	for sort: String in Ways.SORTS:
		var row: Dictionary = {}
		for way: String in ways.get(sort, {}):
			if fits(h, way):
				row[way] = float(ways[sort][way])
		if known > 0.0:
			for way: String in drill:
				row[way] = Ways.clamped(way, float(row.get(way, 0.0)) + float(drill[way]) * known)
		if not row.is_empty():
			out[sort] = row
	return out


## A way that belongs to a bow is no use to a sword. It comes back with the bow.
static func fits(h: HeroData, way: String) -> bool:
	var melee: bool = style_of(h) == "melee"
	return way != "distance" and way != "flank" or (way == "distance") != melee


static func style_of(h: HeroData) -> String:
	return str(h.weapon_row().get("style", "melee"))


# ------------------------------------------------------------------ out of one

## How it went for them, 0 to 1, as they see it.
static func worth(h: HeroData, sim: CombatSimulator, u: CombatUnit) -> float:
	var t: Dictionary = Ways.table()["judge"]
	var w: Dictionary = (t["all"] as Dictionary).duplicate()
	for x: String in h.personality_traits:
		for k: String in (t["traits"] as Dictionary).get(x, {}):
			w[k] = maxf(0.0, float(w[k]) + float(t["traits"][x][k]))
	var ours: int = 0
	var home: int = 0
	var harm: float = 0.0
	for a: CombatUnit in sim.units:
		if a.team == 0:
			ours += 1
			home += int(not a.dead)
			harm += a.damage_dealt + a.helped
	var part: Dictionary = {
		"won": 1.0 if sim.outcome == "clear" else 0.35 if sim.outcome == "evacuated" else 0.0,
		"self": clampf(u.lowest, 0.0, 1.0),
		"work": clampf((u.damage_dealt + u.helped) / maxf(1.0, harm) * ours * 0.5, 0.0, 1.0),
		"others": float(home) / maxi(1, ours),
	}
	var sum: float = 0.0
	var all: float = 0.0
	for k: String in part:
		sum += float(w[k]) * float(part[k])
		all += float(w[k])
	return sum / maxf(0.01, all)


## How much there was to learn from: an easy fight says little, and so does one that nobody could have won.
static func telling(sim: CombatSimulator) -> float:
	var low: float = 1.0
	for u: CombatUnit in sim.units:
		if u.team == 0:
			low = minf(low, u.lowest)
	var hard: float = clampf((0.9 - low) / 0.5, float(rule("easy")), 1.0)
	return hard * (0.5 if sim.outcome == "wipe" or float(sim.mind.get("edge0", 1.0)) < 0.25 else 1.0)


## One fight, for one person who came home from it. Returns what is worth telling: [{way, sort, kind, line}].
static func learn(h: HeroData, sim: CombatSimulator, u: CombatUnit, day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on():
		return out
	var b: Dictionary = book(h)
	var clear: float = telling(sim)
	var how: float = worth(h, sim, u)
	var floor_num: int = sim.bp.floor_number
	_moments_of_the_end(sim, u)
	for sort: String in _met(sim):
		b["met"][sort] = int(b["met"].get(sort, 0)) + 1
		var usual: float = expected(b, sort, sim)
		var said: Dictionary = {}
		if not b["trying"].has(sort) or fits(h, b["trying"][sort]["way"]):       # with a sword in hand nobody finds out whether to shoot from further off
			_came(b, u, sort)
			said = _judge(h, sort, how - usual, day, floor_num)
			if b["trying"].has(sort):
				(b["trying"][sort] as Dictionary).erase("idle")
		_often(b, u, sort)
		_read(h, u, sort, clear, day, floor_num)
		_usual(b, sort, how, sim)
		if not said.is_empty():
			out.append(said)
	_lapse(h, sim)
	if (b["trying"] as Dictionary).is_empty() and out.is_empty():      # one new thing at a time, or nobody could say what it was that helped
		var new: Dictionary = _try(h, day, floor_num)
		if new.is_empty():
			new = _click(h, day, floor_num)
		if not new.is_empty():
			out.append(new)
	return out


## What nobody had a chance to try for a long time is let go again, or it would stand in the way of everything else.
static func _lapse(h: HeroData, sim: CombatSimulator) -> void:
	var b: Dictionary = h.habits
	var met: Array[String] = _met(sim)
	for sort: String in (b["trying"] as Dictionary).keys():
		var t: Dictionary = b["trying"][sort]
		if met.has(sort) and fits(h, t["way"]):
			continue
		t["idle"] = int(t.get("idle", 0)) + 1
		if int(t["idle"]) < int(rule("lapse")):
			continue
		_put(h, sort, t["way"], float(t["from"]))
		b["trying"].erase(sort)
		b["log"] = (b["log"] as Array).filter(func(r: Dictionary) -> bool: return not (r["sort"] == sort and r["way"] == t["way"] and r["state"] == "trying"))


## Sorts of enemy there were enough of to say something about.
static func _met(sim: CombatSimulator) -> Array[String]:
	var n: Dictionary = {}
	var all: int = 0
	for m: CombatUnit in sim.units:
		if m.team == 1:
			var sort: String = Ways.sort_of(m)
			n[sort] = int(n.get(sort, 0)) + 1
			all += 1
	var out: Array[String] = []
	for sort: String in Ways.SORTS:
		if n.has(sort) and (sort == Ways.BOSS or float(n[sort]) / all >= 0.2):
			out.append(sort)
	return out


## What can only be said once it is over.
static func _moments_of_the_end(sim: CombatSimulator, u: CombatUnit) -> void:
	for sort: String in Ways.SORTS:
		var blows: float = Lived.count(u, "blows", sort)
		if blows > 0.0 and Lived.count(u, "from_behind", sort) < blows * 0.45:
			u.lived.erase("from_behind/" + sort)             # everybody gets round somebody now and then
	if sim.outcome == "clear" and u.lowest < SquadMind.HURT and u.lowest > 0.12 and Lived.total(u, "stepped_out") == 0.0 and not u.lived.has("peril"):
		Lived.note(u, "stood", _most(u))
	if sim.outcome == "evacuated" or sim.time > float(sim.bp.time_limit_sec) * 0.8:
		Lived.note(u, "slow_work", _most(u))


## The sort they had most to do with.
static func _most(u: CombatUnit) -> String:
	var best: String = Ways.SWARM
	for sort: String in Ways.SORTS:
		if Lived.count(u, "blows", sort) > Lived.count(u, "blows", best):
			best = sort
	return best


## How a fight like this one usually goes for them. A worse start is allowed for.
static func expected(b: Dictionary, sort: String, sim: CombatSimulator) -> float:
	var row: Array = b["usual"].get(sort, [])
	if row.is_empty():
		return 0.6
	return clampf(float(row[0]) + clampf(0.06 * (_odds(sim) - float(row[1])), -0.18, 0.18), 0.0, 1.0)


static func _odds(sim: CombatSimulator) -> float:
	return clampf(log(maxf(0.05, float(sim.mind.get("edge0", 1.0)))) / log(2.0), -3.0, 3.0)


static func _usual(b: Dictionary, sort: String, how: float, sim: CombatSimulator) -> void:
	var row: Array = b["usual"].get(sort, [])
	var k: float = float(rule("usual"))
	b["usual"][sort] = [_round(how), _round(_odds(sim))] if row.is_empty() else [_round(lerpf(float(row[0]), how, k)), _round(lerpf(float(row[1]), _odds(sim), k))]


## Did this happen to them, and often enough to say so?
static func _had(u: CombatUnit, moment: String, sort: String) -> bool:
	return Lived.count(u, moment, sort) >= float(Ways.table()["moments"][moment].get("least", 1))


## How often each trouble comes in a fight with that sort, 0 to 1. What a new way is measured against.
static func _often(b: Dictionary, u: CombatUnit, sort: String) -> void:
	var moments: Dictionary = Ways.table()["moments"]
	for m: String in moments:
		if m != "_note" and moments[m].get("trouble", false):
			var key: String = sort + "/" + m
			var had: float = 1.0 if _had(u, m, sort) else 0.0
			if (b["often"] as Dictionary).has(key) or had > 0.0:
				b["often"][key] = _round(lerpf(float(b["often"].get(key, 0.0)), had, float(rule("often"))))
				if float(b["often"][key]) < 0.02:
					b["often"].erase(key)


## Did the trouble that taught them what they are trying come again?
static func _came(b: Dictionary, u: CombatUnit, sort: String) -> void:
	var t: Dictionary = b["trying"].get(sort, {})
	if t.has("trouble") and _had(u, t["trouble"], sort):
		t["came"] = int(t["came"]) + 1


## What they take from every moment, added to what they took from the others.
static func _read(h: HeroData, u: CombatUnit, sort: String, clear: float, day: int, floor_num: int) -> void:
	var b: Dictionary = h.habits
	var sums: Dictionary = b["sum"]
	for key: String in sums.keys():
		if key.begins_with(sort + "/"):
			sums[key][0] = _round(float(sums[key][0]) * float(rule("fade")))
			if absf(float(sums[key][0])) < 0.05:
				sums.erase(key)
	for key: String in (b["off"] as Dictionary).keys():
		if key.begins_with(sort + "/"):
			b["off"][key] = int(b["off"][key]) - 1
			if int(b["off"][key]) <= 0:
				b["off"].erase(key)
	var moments: Dictionary = Ways.table()["moments"]
	var today: Dictionary = {}
	for moment: String in moments:
		if moment == "_note":
			continue
		var n: float = Lived.count(u, moment, sort)
		if n < float(moments[moment].get("least", 1)):
			continue
		var r: Dictionary = reading(h, moment, sort)
		if r.is_empty():
			continue
		var key: String = sort + "/" + str(r["way"])
		var row: Array = sums.get(key, [0.0, 0, {}, floor_num, day])
		row[0] = _round(float(row[0]) + float(r["pull"]) * clear * (1.0 + 0.25 * minf(2.0, n - float(moments[moment].get("least", 1)))))
		row[2][moment] = int(row[2].get(moment, 0)) + (1 if float(r["pull"]) > 0.0 else -1)      # below zero: it spoke for the opposite
		today[key] = true
		sums[key] = row
	for key: String in today:
		sums[key][1] = int(sums[key][1]) + 1
		sums[key][3] = floor_num         # where and when they last saw it
		sums[key][4] = day


## The one thing this person takes from a moment: {way, pull}, {} for nothing.
static func reading(h: HeroData, moment: String, sort: String) -> Dictionary:
	var ways: Dictionary = Ways.table()["moments"][moment]["ways"]
	var best: Dictionary = {}
	var most: float = 0.0
	for way: String in ways:
		if not fits(h, way) or (h.habits.get("off", {}) as Dictionary).has(sort + "/" + way):
			continue
		var pull: float = float(ways[way]) * leaning(h, way, float(ways[way]))
		var held: float = float((h.habits.get("ways", {}) as Dictionary).get(sort, {}).get(way, 0.0))
		if held * pull > 0.0:
			pull *= 1.15                 # people see what they already believe
		pull *= sense(sort, way, pull)
		if absf(pull) > most:
			most = absf(pull)
			best = {"way": way, "pull": pull}
	return best


## How much truth there is in it, as far as breeding could tell (data/schools.json): what never helped anybody is a little harder to
## believe, what did is easier. Who somebody is still weighs more than this.
static func sense(sort: String, way: String, pull: float) -> float:
	var known: Dictionary = Tables.table("schools").get("sense", {}).get(sort, {})
	return clampf(1.0 + float(known.get(way, 0.0)) * signf(pull), 0.5, 1.5)


## How readily somebody of this kind believes that. The last part is only theirs, and as fixed as their name.
static func leaning(h: HeroData, way: String, sign: float) -> float:
	var out: float = 1.0
	var traits: Dictionary = Ways.table()["traits"]
	for x: String in h.personality_traits:
		out *= float((traits.get(x, {}) as Dictionary).get(way if sign > 0.0 else "-" + way, 1.0))
	return out * (0.75 + 0.5 * float(posmod(DeterministicStream.hash_text(h.hero_id + way), 1000)) / 1000.0)


# ------------------------------------------------------------------ trying, and judging

static func _try(h: HeroData, day: int, floor_num: int) -> Dictionary:
	var b: Dictionary = h.habits
	var best: String = ""
	for key: String in b["sum"]:
		var row: Array = b["sum"][key]
		if absf(float(row[0])) >= float(rule("need")) and int(row[1]) >= int(rule("fights")) and fits(h, key.get_slice("/", 1)) \
				and (best == "" or absf(float(row[0])) > absf(float(b["sum"][best][0]))):
			best = key
	if best == "":
		return {}
	var sort: String = best.get_slice("/", 0)
	var way: String = best.get_slice("/", 1)
	var from: float = value(h, sort, way)
	var side: float = signf(float(b["sum"][best][0]))
	var step: float = float(rule("step"))
	if from * side < 0.0:
		step = maxf(step, absf(from) * 0.5)          # what turned out wrong is let go faster than something new is taken up
	var to: float = _round(Ways.clamped(way, from + step * side))
	var why: Dictionary = {}
	for m: String in b["sum"][best][2]:
		var n: int = int(b["sum"][best][2][m]) * int(signf(float(b["sum"][best][0])))
		if n > 0:
			why[m] = n                   # only what speaks for it is a reason
	b["sum"].erase(best)
	if is_equal_approx(from, to):
		return {}                        # as far as it goes already
	return begin(h, sort, way, to, why, day, floor_num)


## Two things somebody found out for themselves turn out to be halves of something: a way of fighting that is known to hang
## together (data/schools.json, bred offline). The next part of it is tried like anything else, and can be given up like anything else.
static func _click(h: HeroData, day: int, floor_num: int) -> Dictionary:
	for school: Dictionary in Tables.table("schools")["schools"]:
		for sort: String in school["ways"]:
			var part: Dictionary = school["ways"][sort]
			var fit: int = 0
			var next: String = ""
			var most: float = 0.0
			for way: String in part:
				var has: float = value(h, sort, way)
				if has * float(part[way]) > 0.0 and absf(has) >= 0.25:
					fit += 1
				elif has * float(part[way]) < 0.0:
					fit -= 1             # they see that part the other way
				elif fits(h, way) and not (h.habits["off"] as Dictionary).has(sort + "/" + way) and absf(float(part[way])) > most:
					most = absf(float(part[way]))
					next = way
			if fit >= 2 and next != "":
				return begin(h, sort, next, _round(signf(float(part[next])) * minf(most, float(rule("step")))), {"clicked": str(school["name"])}, day, floor_num)
	return {}


## Starts something new, on trial. why: {moment: fights}, or {"taught": name}, or {"clicked": name of the way of fighting}.
static func begin(h: HeroData, sort: String, way: String, to: float, why: Dictionary, day: int, floor_num: int) -> Dictionary:
	var b: Dictionary = book(h)
	var from: float = value(h, sort, way)
	_put(h, sort, way, to)
	b["trying"][sort] = {"way": way, "from": from, "n": 0, "sum": 0.0}
	var trouble: String = ""
	for m: String in why:                # the trouble it is meant to cure, if it is meant to cure one
		if (Ways.table()["moments"] as Dictionary).has(m) and Ways.table()["moments"][m].get("trouble", false) and (trouble == "" or int(why[m]) > int(why[trouble])):
			trouble = m
	if trouble != "":
		b["trying"][sort].merge({"trouble": trouble, "was": float(b["often"].get(sort + "/" + trouble, 0.0)), "came": 0})
	var row: Dictionary = {"day": day, "floor": floor_num, "sort": sort, "way": way, "from": from, "to": to, "why": why.duplicate(),
		"before": (b["usual"].get(sort, [0.6]) as Array)[0], "state": "trying"}
	b["log"].append(row)
	while (b["log"] as Array).size() > int(rule("log")):
		b["log"].pop_front()
	return {"id": h.hero_id, "kind": "trying", "way": way, "sort": sort, "line": told(h, row)}


## Another fight with that sort while something is on trial.
static func _judge(h: HeroData, sort: String, better: float, day: int, floor_num: int) -> Dictionary:
	var b: Dictionary = h.habits
	if not b["trying"].has(sort):
		return {}
	var t: Dictionary = b["trying"][sort]
	t["n"] = int(t["n"]) + 1
	t["sum"] = _round(float(t["sum"]) + better)
	if int(t["n"]) < int(rule("try")):
		return {}
	var mean: float = float(t["sum"]) / int(t["n"])
	var way: String = t["way"]
	var rarer: float = float(t["was"]) - float(t["came"]) / int(t["n"]) if t.has("trouble") else 0.0
	mean += rarer * float(rule("cure"))  # one fight is won or lost by a hundred things, but this one thing they can tell
	var state: String = "kept" if mean >= float(rule("keep_over")) else "dropped" if mean < float(rule("drop_under")) else "halved"
	b["trying"].erase(sort)
	if state == "dropped":
		_put(h, sort, way, float(t["from"]))
		b["off"][sort + "/" + way] = int(rule("rest"))
		b["sum"].erase(sort + "/" + way)
	elif state == "halved":
		_put(h, sort, way, _round((float(t["from"]) + value(h, sort, way)) * 0.5))
	for i: int in range((b["log"] as Array).size() - 1, -1, -1):
		var row: Dictionary = b["log"][i]
		if row["sort"] == sort and row["way"] == way and row["state"] == "trying":
			row["state"] = state
			row["better"] = _round(mean)
			row["judged"] = day
			row["now"] = value(h, sort, way)
			if t.has("trouble"):
				row["trouble"] = t["trouble"]
				row["came"] = int(t["came"])
				row["rarer"] = _round(rarer)
			return {"id": h.hero_id, "kind": state, "way": way, "sort": sort, "line": told(h, row)}
	return {}


static func value(h: HeroData, sort: String, way: String) -> float:
	return float((h.habits.get("ways", {}) as Dictionary).get(sort, {}).get(way, 0.0))


static func _put(h: HeroData, sort: String, way: String, to: float) -> void:
	var ways: Dictionary = h.habits.get_or_add("ways", {})
	var row: Dictionary = ways.get_or_add(sort, {})
	if absf(to) < 0.02:
		row.erase(way)
		if row.is_empty():
			ways.erase(sort)
	else:
		row[way] = _round(Ways.clamped(way, to))


static func _round(x: float) -> float:
	return roundf(x * 1000.0) / 1000.0


## How sure of themselves they are against a sort, -1 to 1: how it usually goes, once they have met it a few times.
static func sure(h: HeroData, sort: String) -> float:
	var met: int = int((h.habits.get("met", {}) as Dictionary).get(sort, 0))
	var usual: Array = (h.habits.get("usual", {}) as Dictionary).get(sort, [])
	return 0.0 if usual.is_empty() else clampf((float(usual[0]) - 0.6) * 2.5, -1.0, 1.0) * minf(1.0, met / 6.0)


## What they expect of a floor, from how it has gone with whoever is up there: a part for Bearing.
static func parts(h: HeroData, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on() or h.habits.is_empty() or floor_num <= 0:
		return out
	for sort: String in Ways.sorts_on(floor_num):
		var v: float = sure(h, sort)
		if absf(v) >= 0.5 and (out.is_empty() or absf(v) * float(rule("sure_fear")) > absf(float(out[0]["fear"]))):
			var part: Dictionary = {"fear": -v * float(rule("sure_fear"))}
			part["text"] = ("Knows how to fight %s: %s" if v > 0.0 else "It has rarely gone well against %s: %s") % [sort_text(sort), Bearing.words(part)]
			out = [part]                 # the strongest of them
	return out


# ------------------------------------------------------------------ in words

static func way_text(way: String, v: float) -> String:
	return str(Ways.table()["heroes"][way]["more" if v > 0.0 else "less"])


static func sort_text(sort: String) -> String:
	return str(Ways.table()["sorts"][sort])


## One line of their history, from the row and nothing else.
static func told(h: HeroData, row: Dictionary) -> String:
	var what: String = "Against %s %s %s" % [sort_text(row["sort"]), h.given_name(), way_text(row["way"], float(row["to"]) - float(row["from"]))]
	match str(row["state"]):
		"trying":
			return "%s, %s. %s" % [what, "and more than before" if float(row["from"]) * float(row["to"]) > 0.0 and absf(float(row["to"])) > absf(float(row["from"])) else "for the first time" if is_zero_approx(float(row["from"])) else "unlike before", why_text(row)]
		"kept":
			return "%s, and has kept to it. %s%s" % [what, why_text(row), "" if float(row.get("rarer", 0.0)) <= 0.0 else " It has not happened since." if int(row.get("came", 1)) == 0 else " It happens less often now."]
		"halved":
			return "%s, but less than at first. %s" % [what, why_text(row)]
		"dropped":
			return "%s tried it against %s and gave it up: %s. It went worse than before." % [h.given_name(), sort_text(row["sort"]), way_text(row["way"], float(row["to"]) - float(row["from"]))]
		"custom":
			return "%s. %s" % [what, why_text(row)]
	return what + "."


static func why_text(row: Dictionary) -> String:
	var why: Dictionary = row["why"]
	if why.has("taught"):
		return "Learned from %s." % why["taught"]
	if why.has("house"):
		return "It is how things are done here since %s." % why["house"]
	if why.has("school"):
		return "It is how it is done in %s." % (str(why["school"]).left(1).to_lower() + str(why["school"]).substr(1) if str(why["school"]).begins_with("The ") else why["school"])
	if why.has("clicked"):
		return "It fell into place with what they did already."
	var best: String = ""
	for m: String in why:
		if best == "" or int(why[m]) > int(why[best]):
			best = m
	if best == "":
		return ""
	var n: int = int(why[best])
	var line: String = str(Ways.table()["moments"][best]["why"])
	return "%s%s." % [line.left(1).to_upper() + line.substr(1), "" if n <= 1 else " in %s fights" % ["", "", "two", "three", "four", "five", "six"][n] if n <= 6 else " in %d fights" % n]


## For the dossier: how they fight by now, the strongest first.
static func lines(h: HeroData, most: int = 5) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sort: String in h.habits.get("ways", {}):
		for way: String in h.habits["ways"][sort]:
			var v: float = float(h.habits["ways"][sort][way])
			var last: Dictionary = {}
			for row: Dictionary in h.habits.get("log", []):
				if row["sort"] == sort and row["way"] == way and row["state"] != "dropped":
					last = row
			out.append({"sort": sort, "way": way, "value": v, "fits": fits(h, way), "state": last.get("state", "kept"),
				"text": "Against %s: %s" % [sort_text(sort), way_text(way, v)], "why": why_text(last) if not last.is_empty() else ""})
	out.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return absf(a["value"]) > absf(c["value"]) or absf(a["value"]) == absf(c["value"]) and a["text"] < c["text"])
	return out.slice(0, most)


# ------------------------------------------------------------------ safe to load

## Whatever a file says, brought back inside what the game allows. Anything that is not understood is left out.
static func sound(d: Variant) -> Dictionary:
	if not d is Dictionary or (d as Dictionary).is_empty():
		return {}
	var t: Dictionary = Ways.table()
	var out: Dictionary = {"v": int(t["version"]), "ways": {}, "sum": {}, "usual": {}, "met": {}, "trying": {}, "off": {}, "often": {}, "with": {}, "plans": {}, "log": []}
	var from: Dictionary = d
	for sort: String in Ways.SORTS:
		for way: Variant in _dict(_dict(from.get("ways")).get(sort)):
			if way is String and (t["heroes"] as Dictionary).has(way) and _number(from["ways"][sort][way]):
				(out["ways"] as Dictionary).get_or_add(sort, {})[way] = _round(Ways.clamped(way, float(from["ways"][sort][way])))
		var usual: Variant = _dict(from.get("usual")).get(sort)
		if usual is Array and (usual as Array).size() == 2 and _number(usual[0]) and _number(usual[1]):
			out["usual"][sort] = [clampf(float(usual[0]), 0.0, 1.0), clampf(float(usual[1]), -3.0, 3.0)]
		var met: Variant = _dict(from.get("met")).get(sort)
		if _number(met):
			out["met"][sort] = clampi(int(met), 0, 100000)
		var t0: Dictionary = _dict(_dict(from.get("trying")).get(sort))
		if t0.get("way") is String and (t["heroes"] as Dictionary).has(t0["way"]) and _number(t0.get("from")) and _number(t0.get("n")) and _number(t0.get("sum")):
			out["trying"][sort] = {"way": t0["way"], "from": Ways.clamped(t0["way"], float(t0["from"])), "n": clampi(int(t0["n"]), 0, 20), "sum": clampf(float(t0["sum"]), -20.0, 20.0)}
			if _number(t0.get("idle")):
				out["trying"][sort]["idle"] = clampi(int(t0["idle"]), 0, 100)
			if (t["moments"] as Dictionary).has(t0.get("trouble", "")) and t0["trouble"] != "_note" and _number(t0.get("was")) and _number(t0.get("came")):
				out["trying"][sort].merge({"trouble": t0["trouble"], "was": clampf(float(t0["was"]), 0.0, 1.0), "came": clampi(int(t0["came"]), 0, 20)})
	for key: Variant in _dict(from.get("sum")):
		var row: Variant = from["sum"][key]
		if _key(key) and row is Array and (row as Array).size() == 5 and _number(row[0]) and _number(row[1]) and row[2] is Dictionary and _number(row[3]) and _number(row[4]):
			out["sum"][key] = [clampf(float(row[0]), -20.0, 20.0), clampi(int(row[1]), 0, 1000), _moments(row[2]), int(row[3]), int(row[4])]
	for key: Variant in _dict(from.get("off")):
		if _key(key) and _number(from["off"][key]):
			out["off"][key] = clampi(int(from["off"][key]), 0, 50)
	for key: Variant in _dict(from.get("often")):
		if key is String and Ways.SORTS.has(key.get_slice("/", 0)) and key.get_slice("/", 1) != "_note" and (t["moments"] as Dictionary).has(key.get_slice("/", 1)) and _number(from["often"][key]):
			out["often"][key] = clampf(float(from["often"][key]), 0.0, 1.0)
	for id: Variant in _dict(from.get("with")):
		if id is String and _number(from["with"][id]) and (out["with"] as Dictionary).size() < int(rule("company")):
			out["with"][id] = clampi(int(from["with"][id]), 0, 100000)
	for plan: Variant in _dict(from.get("plans")):
		if (t["squad"]["plans"] as Dictionary).has(plan) and _number(from["plans"][plan]):
			out["plans"][plan] = clampf(float(from["plans"][plan]), -float(t["squad"]["most"]), float(t["squad"]["most"]))
	for row: Variant in from.get("log", []) if from.get("log") is Array else []:
		if row is Dictionary and _log_row(row) and (out["log"] as Array).size() < int(rule("log")):
			out["log"].append((row as Dictionary).duplicate(true))
	for k: String in ["ways", "usual", "met", "trying"]:         # in the order they were in: it breaks ties, and a save comes back byte for byte
		var row: Dictionary = {}
		for sort: Variant in _dict(from.get(k)):
			if (out[k] as Dictionary).has(sort):
				row[sort] = out[k][sort]
		out[k] = row
	return out


static func _log_row(r: Dictionary) -> bool:
	return r.get("sort") is String and r.get("way") is String and r.get("state") is String and Ways.SORTS.has(r["sort"]) and (Ways.table()["heroes"] as Dictionary).has(r.get("way", "")) and _number(r.get("from")) and _number(r.get("to")) \
		and _number(r.get("rarer", 0.0)) and _number(r.get("came", 0)) and _number(r.get("day")) and _number(r.get("floor")) and r.get("why") is Dictionary and ["trying", "kept", "halved", "dropped", "custom"].has(r.get("state", "")) \
		and (r["why"] as Dictionary).keys().all(func(k: Variant) -> bool: return k is String and (["taught", "house", "clicked", "school"].has(k) or (Ways.table()["moments"] as Dictionary).has(k) and _number(r["why"][k])))


static func _moments(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in d:
		if k is String and k != "_note" and (Ways.table()["moments"] as Dictionary).has(k) and _number(d[k]):
			out[k] = clampi(int(d[k]), -1000, 1000)
	return out


static func _key(k: Variant) -> bool:
	return k is String and Ways.SORTS.has(str(k).get_slice("/", 0)) and (Ways.table()["heroes"] as Dictionary).has(str(k).get_slice("/", 1))


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))
