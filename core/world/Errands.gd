class_name Errands extends RefCounted
## What people ask of the Master because of what happened. An errand is never drawn from a list of tasks: it comes out of a situation in the
## history of this world as this account knows it, for example something that is said and cannot be proved, or somebody who was there and is
## still alive. Doing it changes what is known, how the sides stand and what waits in the Tower, and that makes the next situations.
## A row of lore.errands: {id, event, floor, goal, side, person, name, who, day, until, seconds, mission, state: asked|open|done, ok}


static func table() -> Dictionary:
	return Tables.table("errands")


static func row(id: String) -> Dictionary:
	for t: Dictionary in table()["errands"]:
		if t["id"] == id:
			return t
	return {}


static func open(s: GameSession) -> Array:
	return (s.lore.get("errands", []) as Array).filter(func(q: Dictionary) -> bool: return q["state"] == "open")


static func on(s: GameSession, floor_num: int) -> Dictionary:
	for q: Dictionary in open(s):
		if int(q["floor"]) == floor_num:
			return q
	return {}


static func values(s: GameSession, q: Dictionary) -> Dictionary:
	var e: Dictionary = Lore.event(s, int(q["event"]))
	var h: HeroData = s.hero(str(q["who"]))
	var v: Dictionary = {"A": Lore.side_name(s, e["by"]), "B": Lore.side_name(s, _harmed(s, e)), "G": Lore.side_name(s, str(q["side"])), "n": q["name"], "town": e["town"], "gist": e["gist"],
		"claim": e["claim"] if e["claim"] != "" else e["truth"], "proof": e["proof"], "truth": e["truth"], "floor": q["floor"], "seconds": q["seconds"], "who": h.given_name() if h != null else "Somebody",
		"land": s.world_of(h).land if h != null else "there", "mission": str(TowerGenerator.mission_row(str(q["mission"])).get("name", ""))}
	return v


## A line of text about it, with a capital where a side begins it.
static func say(s: GameSession, q: Dictionary, text: String) -> String:
	return Annals._line(text, values(s, q))


static func task(s: GameSession, q: Dictionary) -> String:
	var left: int = int(q["until"]) - s.clock.day()
	return "%s %s" % [say(s, q, str(table()["goals"][q["goal"]])), str(table()["text"]["left" if left > 0 else "last_day"]).format({"days": left})]


## Whom an event was done to: the other side, or whoever would speak for the dead.
static func _harmed(s: GameSession, e: Dictionary) -> String:
	if e["to"] != "" and e["to"] != e["by"]:
		return e["to"]
	var a: Dictionary = Lore.annals(s)
	var others: Array = (a["sides"] as Dictionary).keys().filter(func(x: String) -> bool: return x != e["by"] and x != a["liar"])
	return others[int(e["n"]) % others.size()]


# ------------------------------------------------------------------ situations

## Every errand this account's state allows, bound to what it is about.
static func fits(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var a: Dictionary = Lore.annals(s)
	var where: Dictionary = {}               # event -> its floors that have been won
	for f: int in a["floors"]:
		if f <= s.floors_cleared and a["floors"][f]["role"] != "boss":
			(where.get_or_add(a["floors"][f]["event"], []) as Array).append(f)
	var spots: Array = range(1, s.floors_cleared + 1).filter(func(f: int) -> bool: return _somebody_could_be(f))
	for e: Dictionary in a["events"]:
		var n: int = e["n"]
		if not Lore.told(s, n):
			continue
		var at: Array = where.get(n, [])
		var near: int = at[0] if not at.is_empty() else 0
		var harmed: String = _harmed(s, e)
		if e["hidden"] and not Lore.proven(s, n) and not Lore.lost(s, n):
			if near > 0:
				out.append(_new("paper", n, near, harmed))
				out.append(_new("race", n, near, harmed))
				for h: HeroData in s.heroes:
					if s.world_of(h).land == _land_of(s, e["town"]):
						out.append(_new("tie", n, near, harmed, "", h.hero_id))
						break
			for p: String in [e["q"], e["p"]]:
				if p != "" and _about(s, p) and not spots.is_empty():
					out.append(_new("witness", n, spots[(n * 7 + s.floors_cleared) % spots.size()], harmed if a["people"][p]["side"] != harmed else str(a["people"][p]["side"]), p))
					break
		if Lore.proven(s, n) and e["hidden"]:
			if _about(s, e["p"]) and not spots.is_empty() and Lore.standing(s, harmed) >= 0:
				out.append(_new("hunt", n, spots[(n * 5 + s.floors_cleared) % spots.size()], harmed, e["p"]))
			if not Lore.is_public(s, n) and true:
				out.append(_new("between", n, 0, harmed))
		if Lore.proven(s, n) and near > 0 and not Lore.list(s, "relics").has(n):
			out.append(_new("thing", n, near, harmed, e["p"]))
		if e["act"] in ["harm", "siege", "famine", "mutiny", "march"] and near > 0:
			out.append(_new("graves", n, near, harmed))
		if e["hidden"]:
			for f: int in range(1, s.floors_cleared + 1):
				for m: String in s.missions_open(f):
					if Lore.standing(s, harmed) >= 0:
						out.append(_new("road", n, f, harmed, "", "", m))
	for l: Dictionary in Lore.list(s, "loose"):
		if not spots.is_empty():
			var q: Dictionary = _new("loose", int(a["events"][-1]["n"]), spots[-1], a["liar"])
			q["name"] = l["name"]
			out.append(q)
	var busy: Dictionary = Moves.plan(s)       # somebody else is at it: one story at a time on one floor
	return out.filter(func(q: Dictionary) -> bool: return (busy.is_empty() or int(q["floor"]) != int(busy["floor"]) and int(q["event"]) != int(busy["event"])) and (q["floor"] == 0 or on(s, q["floor"]).is_empty() and (row(q["id"])["goal"] not in ["kill", "spare"] or Keepers.on(s, q["floor"]).is_empty())))


static func _land_of(s: GameSession, town: String) -> String:
	for d: DimensionData in s.world["towns"]:
		if d.world_name == town:
			return d.land
	return ""


## Still alive, and still out there.
static func _about(s: GameSession, p: String) -> bool:
	return bool(Lore.annals(s)["people"][p]["alive"]) and not Lore.list(s, "dead").has(p) \
		and not (Lore.annals(s)["floors"] as Dictionary).values().any(func(f: Dictionary) -> bool: return f["role"] == "boss" and f["person"] == p)


static func _kinds(floor_num: int) -> Array:
	return Keepers._kinds(floor_num).filter(func(k: String) -> bool: return not bool(MonsterFactory.row(k).get("drowned", false)))


static func _somebody_could_be(floor_num: int) -> bool:
	return not _kinds(floor_num).is_empty() and str(Tables.table("floors_1_20")["floors"][str(floor_num)]["mode"]) == "Annihilation"


static func _new(id: String, n: int, floor_num: int, side: String, person: String = "", who: String = "", mission: String = "") -> Dictionary:
	return {"id": id, "event": n, "floor": floor_num, "goal": row(id)["goal"], "side": side, "person": person, "name": "", "who": who, "mission": mission, "seconds": 0, "state": "asked"}


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	if not s.lived:
		return
	Lore.cool(s)
	for q: Dictionary in open(s):
		if s.clock.day() > int(q["until"]):
			_over(s, q, false)
	Moves.dawn(s)


## A question for the morning: what came of the last one first, then something new. {} when nobody wants anything.
static func asks(s: GameSession) -> Dictionary:
	if not s.lived or s.heroes.is_empty():
		return {}
	for q: Dictionary in s.lore.get("errands", []):
		if q["state"] == "won":
			return _question(s, q, "errand_end")
	var rules: Dictionary = table()["rules"]
	if s.floors_cleared < int(rules["from_floor"]) or open(s).size() >= int(rules["most"]) or s.clock.day() - int(s.lore.get("last", -99)) < int(rules["gap"]):
		return {}
	var able: Array[Dictionary] = fits(s)
	if able.is_empty():
		return {}
	var n: int = int(s.lore.get("n", 0))
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "ERRAND", n)
	var used: Array = Lore.list(s, "used")
	var best: Dictionary = {}
	var most: float = -INF
	for q: Dictionary in able:
		var worth: float = rng.randf01() * 3.0
		worth -= 4.0 * float(used.slice(-6).has(q["id"])) + 2.0 * used.count(q["id"])                       # not the same thing again
		worth -= 3.0 * float(used.has("%s:%d" % [q["id"], q["event"]]))
		worth += 1.5 * float(q["who"] != "") + 0.4 * absi(Lore.standing(s, q["side"])) + 1.0 * float(q["id"] in ["witness", "between", "loose", "hunt", "paper"]) - 1.5 * float(q["id"] in ["thing", "road"])
		worth += 0.12 * float(q["floor"])                                                                    # what is near the top matters now
		if worth > most:
			most = worth
			best = q
	if most < -7.0:                       # only more of the same is left: nobody asks
		return {}
	s.lore["n"] = n + 1
	s.lore["last"] = s.clock.day()
	used.append(best["id"])
	used.append("%s:%d" % [best["id"], best["event"]])
	_fill(s, best, rng)
	Lore.list(s, "errands").append(best)
	return _question(s, best, "errand_end" if best["goal"] == "" else "errand")


static func _fill(s: GameSession, q: Dictionary, rng: DeterministicStream) -> void:
	if q["who"] == "":
		var fit: Array = s.heroes.filter(func(h: HeroData) -> bool: return not (s.raid != null and s.raid_squad.has(h.hero_id)))
		fit.sort_custom(func(x: HeroData, y: HeroData) -> bool: return x.loyalty > y.loyalty)
		q["who"] = (rng.pick(fit.slice(0, 4)) as HeroData).hero_id if not fit.is_empty() else s.heroes[0].hero_id
	if q["person"] != "":
		q["name"] = Lore.annals(s)["people"][q["person"]]["name"]
	if q["goal"] == "fast":
		q["seconds"] = int(float(Tables.table("floors_1_20")["floors"][str(q["floor"])]["time_limit"]) * 0.5)
	q["text"] = rng.range_i(0, (row(q["id"])["ask"] as Array).size() - 1)
	q["day"] = s.clock.day()
	q["until"] = s.clock.day() + int(row(q["id"])["days"])
	if q["goal"] == "":
		q["state"] = "won"


static func _question(s: GameSession, q: Dictionary, event: String) -> Dictionary:
	var h: HeroData = s.hero(q["who"])
	if h == null:
		q["who"] = s.heroes[0].hero_id
		h = s.heroes[0]
	var v: Dictionary = values(s, q)
	var t: Dictionary = row(q["id"])
	v["errand"] = Lore.list(s, "errands").find(q)
	v["title"] = say(s, q, str(t["title"]))
	if event == "errand":
		v["words"] = say(s, q, str(t["ask"][int(q["text"])]))
		v["task"] = task(s, q)
	else:
		v["words"] = say(s, q, str(t["ask"][int(q["text"])] if q["goal"] == "" else t["win"][0]))
		for i: int in 3:
			v["say%d" % i] = say(s, q, str(table()["ends"][t["end"]][i]["label"]))
			v["hint%d" % i] = say(s, q, str(table()["ends"][t["end"]][i]["hint"]))
	var out: Dictionary = CourtyardEvents._event(h, null, v)
	out["id"] = event
	return out


static func answered(s: GameSession, e: Dictionary, d: Dictionary) -> void:
	if not e.has("errand") or not s.lived:
		return
	var q: Dictionary = Lore.list(s, "errands")[int(d["values"]["errand"])]
	if d["id"] == "errand":
		q["state"] = "open" if int(e["errand"]) == 0 else "refused"
		s.say(say(s, q, str(table()["text"]["taken" if q["state"] == "open" else "refused"])))
		if q["state"] == "refused":
			Lore.please(s, q["side"], -1 if Lore.standing(s, q["side"]) > 0 else 0)
		return
	var end: Dictionary = table()["ends"][row(q["id"])["end"]][int(e["errand"])]
	var ev: Dictionary = Lore.event(s, q["event"])
	q["state"] = "done"
	q["chose"] = int(e["errand"])
	Lore.note(s, say(s, q, str(end["after"])), "bond")
	Lore.please(s, ev["by"], int(end.get("A", 0)))
	Lore.please(s, _harmed(s, ev), int(end.get("B", 0)))
	Lore.please(s, q["side"], int(end.get("G", 0)))
	if q["person"] != "":
		Lore.please(s, Lore.annals(s)["people"][q["person"]]["side"], int(end.get("P", 0)))
	if end.get("publish", false):
		Lore.publish(s, q["event"])
	if end.get("bury", false):
		Lore.book(s, "public")[str(q["event"])] = -1          # nobody will ever ask for it again
	if end.get("relic", false):
		Lore.relic(s, q["event"])
	if q["person"] != "" and row(q["id"])["end"] == "person" and int(e["errand"]) == 2:
		Lore.list(s, "dead").append(q["person"])
	s.citadel.gold += int(end.get("gold", 0))
	s.citadel.gems += int(end.get("gems", 0))
	s.renown += int(end.get("renown", 0))
	for h: HeroData in s.heroes:
		h.add_loyalty(float(end.get("all", 0.0)) + (float(end.get("who", 0.0)) if h.hero_id == q["who"] else 0.0))
		h.add_stress(float(end.get("stress", 0.0)))


# ------------------------------------------------------------------ out in the Tower

## Whoever an errand is about stands on its floor, in the same way as a keeper and instead of one.
static func wait_for(s: GameSession, mission: String) -> void:
	var q: Dictionary = on(s, s.raid.bp.floor_number)
	if q.is_empty() or mission != "" or q["goal"] not in ["kill", "spare"] or not s.raid.hunter.is_empty() or not s.raid.grudge.is_empty() or not s.raid.guest.is_empty():
		return
	var kinds: Array = _kinds(s.raid.bp.floor_number)
	s.raid.keeper = {"uid": -1, "kind": kinds[int(q["event"]) % kinds.size()], "name": q["name"], "killer": "", "errand": q["goal"]}


static func after(s: GameSession, r: Dictionary) -> void:
	var q: Dictionary = on(s, int(r["floor"]))
	if q.is_empty() or r["outcome"] != "clear" or str(q["mission"]) != s.raid.bp.mission:
		return
	var m: CombatUnit = s.raid.unit(int(s.raid.keeper.get("uid", -1))) if s.raid.keeper.get("errand", "") != "" else null
	match str(q["goal"]):
		"clear":
			_over(s, q, true, r)
		"with":
			if (r["survivors"] as Array).has(q["who"]):
				_over(s, q, true, r)
			elif s.hero(q["who"]) == null or (r["dead"] as Array).any(func(d: Dictionary) -> bool: return d["id"] == q["who"]):
				_over(s, q, false, r)
		"fast":
			if float(r["seconds"]) <= float(q["seconds"]):
				_over(s, q, true, r)
		"whole":
			if (r["dead"] as Array).is_empty():
				_over(s, q, true, r)
		"mission":
			_over(s, q, true, r)
		"kill":
			if m != null and m.dead:
				if q["person"] != "":
					Lore.list(s, "dead").append(q["person"])
				s.lore["loose"] = Lore.list(s, "loose").filter(func(l: Dictionary) -> bool: return l["name"] != q["name"])
				_over(s, q, true, r)
			elif m != null and q["id"] == "loose":
				Lore.ran(s, q["name"], m.kind)
		"spare":
			if m != null and m.dead:
				Lore.list(s, "dead").append(q["person"])
				_over(s, q, false, r)
			elif m != null and m.gone:
				_over(s, q, true, r)


static func _over(s: GameSession, q: Dictionary, ok: bool, r: Dictionary = {}) -> void:
	var t: Dictionary = row(q["id"])
	var e: Dictionary = Lore.event(s, q["event"])
	q["ok"] = ok
	var line: String = say(s, q, str((t["win"] if ok else t["lose"])[0 if ok or t["lose"].size() == 1 or Lore.list(s, "dead").has(q["person"]) else 1]))
	if not ok:
		q["state"] = "lost"
		Lore.note(s, line, "bad")
		Lore._found(r, "lost", line)
		Lore.please(s, q["side"], -1 if Lore.standing(s, q["side"]) > 0 else 0)      # it costs goodwill, and never makes an enemy
		if t["about"] in ["proof", "tie"] and not Lore.proven(s, q["event"]):
			Lore.book(s, "lost")[str(q["event"])] = s.clock.day()
		return
	var rules: Dictionary = table()["rules"]
	var gold: int = int(rules["gold"]) + int(rules["gold_floor"]) * int(q["floor"])
	s.citadel.gold += gold
	s.citadel.gems += int(rules["gems"])
	Lore.list(s, "log").append({"day": s.clock.day(), "text": line})
	Lore._found(r, "errand", line if t["end"] == "" else say(s, q, "%s. It is done." % t["title"]))
	if t["about"] in ["proof", "tie", "witness", "mission"]:
		Lore.prove(s, q["event"])
	Lore.please(s, q["side"], int(rules["stand"]) if t["end"] == "" and q["id"] != "loose" else 0)
	if t["about"] == "crime":
		Lore.please(s, e["by"], -2)
	q["state"] = "won" if t["end"] != "" else "done"
	s.say(line, "good")
