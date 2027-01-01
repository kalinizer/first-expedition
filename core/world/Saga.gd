class_name Saga extends RefCounted
## What really happened to an account's world, and what its people still want from it. Everything is put together from the seed: one
## long story about who brought the end on and who lied about it, and a short one for every land. Words in data/saga.json.
## The plan is rebuilt from the seed and never saved. Who of yours it is about is cast when a step begins, from whoever is here.
## GameSession.saga: {last: day, main: {at, open, chose}, l0: {...}, l1: ...}. open: {goal, who, other, day, have, need, floor}.
## A step is done by playing on. Only the end of a story asks the Master anything.

const MAIN: String = "main"


static func table() -> Dictionary:
	return Tables.table("saga")


static func words(key: String) -> String:
	return str(table()["text"][key])


# ------------------------------------------------------------------ the plan, from the seed alone

static func _person(w: Dictionary, town: DimensionData, rng: DeterministicStream) -> String:
	var out: String = ""
	for i: int in 40:
		out = "%s%s" % [rng.pick(town.speech["a"]), rng.pick(town.speech["b"])]
		if OneWorld.clean(out) and out != w["name"]:
			break
	return out


## What everybody says it was, so that it can stand after "it was".
static func _blamed(w: Dictionary) -> String:
	var b: String = w["blame"]
	return "nobody's fault" if b.begins_with("nobody") else "their own fault" if b.begins_with("themselves") else b.get_slice(",", 0) if not b.contains("queen") else b


## {truth: {names and sentences}, shape, stories: {main|l<n>: {id, land, steps: [{goal, text}], v}}}
static func plan(root: int, w: Dictionary, a: Dictionary = {}) -> Dictionary:
	var t: Dictionary = table()
	var rng: DeterministicStream = DeterministicStream.derive(root, "SAGA", 0)
	var towns: Array = rng.shuffled(w["towns"])
	var v: Dictionary = {"world": w["name"], "capital": w["capital"], "crown": w["crown"], "risen": w["risen"], "blame": _blamed(w), "end": str(w["end"])}
	v["town"] = (towns[0] as DimensionData).world_name
	v["town2"] = (towns[1] as DimensionData).world_name
	v["land"] = (towns[0] as DimensionData).land
	v["name"] = _person(w, towns[0], rng)
	v["name2"] = _person(w, towns[1], rng)
	v["job"] = str(rng.pick((towns[0] as DimensionData).jobs)).to_lower()
	v["thing"] = str(rng.pick(t["things"])).format(v)
	var kind: String = rng.pick(t["who"].keys())
	v["who"] = str(rng.pick(t["who"][kind])).format(v)
	v["liar"] = str(rng.pick((t["who"] as Dictionary).keys().filter(func(k: String) -> bool: return k != kind).map(func(k: String) -> String: return rng.pick(t["who"][k])))).format(v)
	v["did"] = str(rng.pick(t["deeds"][w["end"]])).format(v)
	v["why"] = str(rng.pick(t["why"])).format(v)
	v["cost"] = str(rng.pick(t["cost"])).format(v)
	if not a.is_empty():                   # its history knows who it was, and the long story is the way to hear of it
		var last: Dictionary = a["events"][-2]
		v["who"] = a["sides"][a["who"]]["name"]
		v["liar"] = a["sides"][a["liar"]]["name"]
		v["did"] = str(t["deeds"][w["end"]][a["deed"]]).format(v)
		v["why"] = str(last["truth"]).get_slice(". ", 1).trim_suffix(".") + "."
		for n: int in Annals.roots(a, last["n"]):
			if a["events"][n]["act"] in ["harm", "silence", "hide", "warn"]:
				v["cost"] = a["events"][n]["truth"]
	v["truth"] = "%s. %s %s" % [_cap(v["did"]), v["why"], v["cost"]]
	var shape: Dictionary = rng.pick(t["shapes"])
	var out: Dictionary = {"truth": v, "shape": shape["id"], "stories": {MAIN: _story(shape, v, rng, "")}}
	var short: Array = rng.shuffled(t["short"])
	for i: int in (w["lands"] as Array).size():
		var land: Dictionary = w["lands"][i]
		var own: DeterministicStream = DeterministicStream.derive(root, "SAGA", 1 + i)
		var two: Array = own.shuffled(land["towns"])
		var x: Dictionary = v.duplicate()
		x["land"] = "the " + str(land["name"])
		x["town"] = (two[0] as DimensionData).world_name
		x["town2"] = (two[1] as DimensionData).world_name
		x["name"] = _person(w, two[0], own)
		x["name2"] = _person(w, two[1], own)
		x["job"] = str(own.pick((two[0] as DimensionData).jobs)).to_lower()
		x["small"] = own.pick(t["small"])
		x["small_cap"] = _cap(x["small"])
		out["stories"]["l%d" % i] = _story(short[i % short.size()], x, own, x["land"])
	return out


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _story(row: Dictionary, v: Dictionary, rng: DeterministicStream, land: String) -> Dictionary:
	var steps: Array = []
	for st: Dictionary in row["steps"]:
		steps.append({"goal": rng.pick(st["goals"]), "text": rng.pick(st["text"]), "found": rng.pick(st["found"])})
	return {"id": row["id"], "title": str(row["title"]).format(v), "land": land, "steps": steps, "v": v, "end": str(row["end"]), "ends": row["ends"]}


static func of(s: GameSession) -> Dictionary:
	if s.saga_plan.is_empty() and s.one_world:
		s.saga_plan = plan(s.root, s.world, Annals.of(s.root, s.world) if s.lived else {})
		s.saga_plan["keepers"] = Keepers.plan(s.root, s.world)
	return s.saga_plan


# ------------------------------------------------------------------ what is going on now

static func state(s: GameSession, id: String) -> Dictionary:
	return s.saga.get(id, {})


static func open(s: GameSession, id: String) -> Dictionary:
	return state(s, id).get("open", {})


static func finished(s: GameSession, id: String) -> bool:
	return state(s, id).has("chose")


## Every story with a step to do, the long one first.
static func running(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	for id: String in of(s).get("stories", {}):
		if not open(s, id).is_empty():
			out.append(id)
	return out


static func _values(s: GameSession, id: String, o: Dictionary) -> Dictionary:
	var v: Dictionary = (of(s)["stories"][id]["v"] as Dictionary).duplicate()
	v["left_plain"] = s.heroes.size()
	v["subject"] = _called(s, str(o.get("who", "")))
	v["friend"] = _called(s, str(o.get("other", "")))
	v["need"] = o.get("need", 0)
	v["left"] = maxi(0, int(o.get("need", 0)) - int(o.get("have", 0)))
	v["floor"] = o.get("floor", 0)
	return v


static func _called(s: GameSession, id: String) -> String:
	var h: HeroData = s.hero(id)
	return h.given_name() if h != null else "somebody"


## What has to be done for a story, in one line. "" when nothing.
static func task(s: GameSession, id: String) -> String:
	var o: Dictionary = open(s, id)
	return "" if o.is_empty() or bool(o.get("asked", false)) else str(table()["goals"][o["goal"]]["task"]).format(_values(s, id, o))


## What has been found out so far, step by step.
static func told(s: GameSession, id: String) -> Array:
	return state(s, id).get("told", [])


static func any_told(s: GameSession) -> bool:
	return of(s).get("stories", {}).keys().any(func(id: String) -> bool: return not told(s, id).is_empty())


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	if not s.one_world or s.heroes.is_empty():
		return
	for id: String in running(s):
		_recast(s, id)
		var o: Dictionary = open(s, id)
		if o["goal"] == "wait":
			o["have"] = s.clock.day() - int(o["day"])
		elif o["goal"] == "trust":
			o["have"] = int(s.hero(o["who"]).loyalty)
		elif o["goal"] == "level":
			o["have"] = s.hero(o["who"]).level
		if not bool(o.get("asked", false)) and int(o["have"]) >= int(o["need"]):
			_found(s, id)
			return                         # one thing a morning
	if s.clock.day() - int(s.saga.get("last", -99)) < int(table()["rules"]["gap"]):
		return
	var land: String = ""
	if not running(s).any(func(id: String) -> bool: return id != MAIN) and s.floors_cleared >= int(table()["rules"]["land_floors"]):
		for id: String in of(s)["stories"]:
			if land == "" and id != MAIN and not finished(s, id) and s.heroes.any(func(h: HeroData) -> bool: return _from(s, id, h)):
				land = id
	var main: bool = open(s, MAIN).is_empty() and not finished(s, MAIN) and s.floors_cleared >= int(table()["rules"]["main_floors"][int(state(s, MAIN).get("at", 0))])
	# They take turns, so that the long one never talks over the lands
	if land != "" and (not main or s.saga.get("turn", "") == MAIN):
		_begin(s, land)
	elif main:
		_begin(s, MAIN)


## Whether somebody comes from the land a story is about. The long one is about everybody.
static func _from(s: GameSession, id: String, h: HeroData) -> bool:
	return id == MAIN or s.world_of(h).land == str(of(s)["stories"][id]["land"])


## Whoever carries it, and the one beside them. Those who carried it before first, then their own people, then those who trust you most.
static func _cast(s: GameSession, id: String, was: String) -> Array[String]:
	var all: Array[HeroData] = []
	all.assign(s.heroes)
	var worth: Callable = func(h: HeroData) -> float:
		return (1000.0 if h.hero_id == was else 0.0) + (300.0 if _from(s, id, h) else 0.0) + h.loyalty - h.summon_index * 0.001
	all.sort_custom(func(a: HeroData, b: HeroData) -> bool: return worth.call(a) > worth.call(b))
	var out: Array[String] = [all[0].hero_id, ""]
	var near: float = -INF
	for h: HeroData in all.slice(1):
		var close: float = float(s.bonds.closeness.get(SocialBondManager._key(all[0].hero_id, h.hero_id), 0.0))
		if close > near:
			near = close
			out[1] = h.hero_id
	return out


static func _begin(s: GameSession, id: String) -> void:
	var st: Dictionary = state(s, id)
	if st.is_empty():
		st = {"at": 0, "told": []}
		s.saga[id] = st
	var step: Dictionary = of(s)["stories"][id]["steps"][int(st["at"])]
	var cast: Array[String] = _cast(s, id, str(st.get("who", "")))
	var h: HeroData = s.hero(cast[0])
	var goal: String = step["goal"]
	if goal == "pair" and cast[1] == "":
		goal = "climb"
	var row: Dictionary = table()["goals"][goal]
	var need: int = int(row["need"])
	if goal == "trust":
		need = clampi(int(h.loyalty) + 8, 45, 80)
	elif goal == "level":
		need = mini(h.level + 2, h.level_cap())
	st["who"] = cast[0]
	st["open"] = {"goal": goal, "who": cast[0], "other": cast[1], "day": s.clock.day(), "have": 0, "need": need, "floor": maxi(1, mini(s.floors_cleared, TowerGenerator.top_floor()))}
	s.saga["last"] = s.clock.day()
	s.saga["turn"] = MAIN if id == MAIN else "land"
	var line: String = str(step["text"]).format(_values(s, id, st["open"]))
	(st["told"] as Array).append({"day": s.clock.day(), "text": line})
	s.say("%s %s" % [line, task(s, id)], "bond")


## The dead cannot finish it. Whoever was closest of their own takes it over, and says so.
static func _recast(s: GameSession, id: String) -> void:
	var o: Dictionary = open(s, id)
	if s.hero(o["who"]) != null and (o["goal"] != "pair" or s.hero(o["other"]) != null):
		return
	var gone: String = str(o["who"]) if s.hero(o["who"]) == null else str(o["other"])
	var cast: Array[String] = _cast(s, id, str(o["who"]))
	var name: String = str(s.memorial.of(gone).get("name", "")).get_slice(" ", 0)
	o["who"] = cast[0]
	o["other"] = cast[1]
	state(s, id)["who"] = cast[0]
	if o["goal"] == "pair" and cast[1] == "":
		o["goal"] = "climb"
	elif o["goal"] == "trust":
		o["need"] = mini(int(o["need"]), clampi(int(s.hero(cast[0]).loyalty) + 8, 45, 80))
	elif o["goal"] == "level":
		o["need"] = mini(s.hero(cast[0]).level + 2, s.hero(cast[0]).level_cap())
	var line: String = words("taken_dead" if name != "" else "taken").format({"who": s.hero(cast[0]).given_name(), "dead": name, "title": of(s)["stories"][id]["title"]})
	(state(s, id)["told"] as Array).append({"day": s.clock.day(), "text": line})
	s.say(line, "bond")


# ------------------------------------------------------------------ out in the Tower

static func after(s: GameSession, r: Dictionary) -> void:
	if not s.one_world or r["outcome"] != "clear":
		return
	var back: Array = r["survivors"]
	for id: String in running(s):
		var o: Dictionary = open(s, id)
		match str(o["goal"]):
			"climb":
				if back.has(o["who"]) and (int(r["floor"]) >= int(o["floor"]) or SideDoors.is_door(int(r["floor"]))):
					o["have"] = int(o["have"]) + 1
			"pair":
				if back.has(o["who"]) and back.has(o["other"]):
					o["have"] = int(o["have"]) + 1
			"whole":
				o["have"] = int(o["have"]) + 1 if (r["dead"] as Array).is_empty() else 0
			"door":
				if SideDoors.is_door(int(r["floor"])):
					o["have"] = int(o["have"]) + 1
			"kills":
				o["have"] = int(o["have"]) + (r["rows"] as Array).reduce(func(n: int, row: Dictionary) -> int: return n + int(row["kills"]), 0)


static func _found(s: GameSession, id: String) -> void:
	var st: Dictionary = state(s, id)
	var story: Dictionary = of(s)["stories"][id]
	var o: Dictionary = st["open"]
	var line: String = str(story["steps"][int(st["at"])]["found"]).format(_values(s, id, o))
	(st["told"] as Array).append({"day": s.clock.day(), "text": line})
	s.say(line, "good")
	s.citadel.gems += int(table()["rules"]["gems"])
	st["at"] = int(st["at"]) + 1
	s.saga["last"] = s.clock.day()
	if int(st["at"]) >= (story["steps"] as Array).size():
		o["asked"] = true                  # nothing left to do but to decide
	else:
		st.erase("open")


# ------------------------------------------------------------------ the end of a story

static func asks(s: GameSession) -> Dictionary:
	for id: String in running(s):
		var o: Dictionary = open(s, id)
		if not bool(o.get("asked", false)):
			continue
		var story: Dictionary = of(s)["stories"][id]
		var v: Dictionary = _values(s, id, o)
		v["story"] = id
		v["title"] = story["title"]
		v["words"] = str(story["end"]).format(v)
		for i: int in 3:
			v["say%d" % i] = str(story["ends"][i]["label"]).format(v)
			v["hint%d" % i] = str(story["ends"][i]["hint"]).format(v)
		v["whole"] = id == MAIN and Lore.whole(s)
		var out: Dictionary = CourtyardEvents._event(s.hero(o["who"]), s.hero(o["other"]), v)
		out["id"] = "saga"
		return out
	return {}


static func answered(s: GameSession, e: Dictionary, d: Dictionary) -> void:
	if not e.has("saga"):
		return
	var id: String = str(d["values"]["story"])
	var pick: int = int(e["saga"])
	var st: Dictionary = state(s, id)
	var end: Dictionary = of(s)["stories"][id]["ends"][pick]
	var line: String = str(end["after"]).format(d["values"])
	st["chose"] = pick
	st.erase("open")
	(st["told"] as Array).append({"day": s.clock.day(), "text": line})
	s.say(line, "bond")
	if id == MAIN:
		if s.lived:
			Lore.prove(s, Lore.annals(s)["events"].size() - 2)
			if e.get("whole", false):
				st["whole"] = true
				for ev: Dictionary in Annals.hidden(Lore.annals(s)):
					if Lore.proven(s, ev["n"]):
						Lore.publish(s, ev["n"])
				s.renown += 60
				for h: HeroData in s.heroes:
					h.add_loyalty(6.0)
		Keepers.told(s)
	var share: float = 1.0 if id == MAIN else 0.5
	for h: HeroData in s.heroes:
		var side: String = {"Loyalist": "crown", "Rebel": "risen"}.get(h.faction_polarity, "away")
		h.add_loyalty(share * (float(end.get("all", 0.0)) + float(end.get(side, 0.0)) + (float(end.get("who", 0.0)) if h.hero_id == d["subject"] else 0.0)))
		h.add_stress(share * float(end.get("stress", 0.0)))
		if h.hero_id == d["subject"]:
			h.remember({"kind": "saga", "day": s.clock.day(), "what": of(s)["stories"][id]["title"]})
	s.citadel.gold += int(share * float(end.get("gold", 0.0)))
	s.citadel.stones += int(share * float(end.get("stones", 0.0)))
	s.renown += int(share * float(end.get("renown", 0.0)))
	s.saga["last"] = s.clock.day()


## Whether the World page may say what really happened.
static func known(s: GameSession) -> bool:
	return finished(s, MAIN)
