class_name Moves extends RefCounted
## What the sides of a world go on doing after the first day, whether or not anybody is looking. One thing at a time. The bigger ones are
## seen coming: they are about a floor, and whoever wins that floor before the day is over has stopped it. The history itself (Annals)
## never changes, what has changed since is only kept here:
## GameSession.lore.moves: {n, last, plan: {} or {id, a, b, event, floor, person, name, until}, held: {floor: {side, day}}, power: {side: n},
## keep: what each side has, see Holdings, pacts: [[side, side]], feuds: [[side, side]], used: [..], leads: {side: name}}. Words and numbers in data/moves.json.


static func table() -> Dictionary:
	return Tables.table("moves")


static func row(id: String) -> Dictionary:
	for m: Dictionary in table()["moves"]:
		if m["id"] == id:
			return m
	return {}


static func book(s: GameSession) -> Dictionary:
	return s.lore.get("moves", {})


static func plan(s: GameSession) -> Dictionary:
	return book(s).get("plan", {}) if s.lived else {}


## Whose floor it is today. Where somebody waits by name, it stays theirs.
static func holder(s: GameSession, floor_num: int) -> String:
	var now: Dictionary = (book(s).get("held", {}) as Dictionary).get(str(floor_num), {})
	return str(now["side"]) if not now.is_empty() else str(Remnants.place(s.root, floor_num).get("holder", ""))


static func power(s: GameSession, side: String) -> int:
	return Holdings.power(s, side)


static func friends(s: GameSession, side: String) -> Array:
	return (book(s).get("pacts", []) as Array).filter(func(p: Array) -> bool: return p.has(side)).map(func(p: Array) -> String: return p[1] if p[0] == side else p[0])


## Whether there is something between them, from before or since.
static func enemies(s: GameSession, x: String, y: String) -> bool:
	if friends(s, x).has(y):
		return false
	var facts: Array = Lore.annals(s)["facts"]
	return ["feud:%s:%s" % [x, y], "feud:%s:%s" % [y, x], "war:%s:%s" % [x, y], "war:%s:%s" % [y, x]].any(func(f: String) -> bool: return facts.has(f)) \
		or (book(s).get("feuds", []) as Array).any(func(p: Array) -> bool: return p.has(x) and p.has(y))


## Whoever has one of them for an enemy has both, but not somebody who is a friend of this one.
static func hostile(s: GameSession, side: String) -> bool:
	return Lore.standing(s, side) <= Lore.FOE or Lore.standing(s, side) < Lore.FRIEND \
		and friends(s, side).any(func(x: String) -> bool: return Lore.standing(s, x) <= Lore.FOE)


# ------------------------------------------------------------------ what could happen

static func _open_floors(s: GameSession) -> Array:
	return range(maxi(1, s.floors_cleared + 1 - int(table()["rules"]["near"])), s.highest_open_floor() + 1).filter(func(f: int) -> bool:
		return not Remnants.place(s.root, f).is_empty() and Remnants.place(s.root, f)["role"] != "boss" and Errands.on(s, f).is_empty())


static func able(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var a: Dictionary = Lore.annals(s)
	var sides: Array = (a["sides"] as Dictionary).keys()
	var floors: Array = _open_floors(s)
	var asked: Array = Errands.open(s).map(func(q: Dictionary) -> int: return int(q["event"]))
	var hidden: Array = Annals.hidden(a)
	var alive: int = hidden.filter(func(e: Dictionary) -> bool: return not Lore.lost(s, e["n"])).size()
	var spare: bool = alive - 1 >= ceili(float(table()["rules"]["keep_provable"]) * hidden.size())       # the whole truth never goes out of reach by itself
	for side: String in sides:
		for f: int in floors:
			var whose: String = holder(s, f)
			if whose != side and not friends(s, side).has(whose):
				_add(s, out, "take", side, whose, f, int(Remnants.place(s.root, f)["event"]), "", 1.6 if enemies(s, side, whose) else 0.5)
			if whose == side and Lore.standing(s, side) <= Lore.FOE:
				_add(s, out, "cut", side, "", f, int(Remnants.place(s.root, f)["event"]))
		for e: Dictionary in hidden:
			var n: int = e["n"]
			if e["by"] == side and spare and Lore.told(s, n) and not Lore.proven(s, n) and not Lore.lost(s, n) and not asked.has(n):
				for f: int in floors:
					if int(Remnants.place(s.root, f)["event"]) == n:
						_add(s, out, "burn", side, "", f, n)
				for p: String in [e["q"], e["p"]]:
					if p != "" and a["people"][p]["side"] != side and Errands._about(s, p) and not floors.is_empty():
						_add(s, out, "silence", side, str(a["people"][p]["side"]), floors[(n * 3 + s.floors_cleared) % floors.size()], n, p)
						break
			if Lore.told(s, n) and not Lore.is_public(s, n) and e["by"] != side and side != a["liar"] and n < (a["events"] as Array).size() - 2 and (e["to"] == side or (e["knows"] as Array).has(side)):
				_add(s, out, "speak", side, e["by"], 0, n, "", 1.5 if Lore.standing(s, side) >= Lore.FRIEND else 0.7)
		if Lore.standing(s, side) >= Lore.FRIEND and Holdings.days_left(s, side) >= 3:       # whoever has little gives nothing away
			_add(s, out, "help", side)
		if power(s, side) <= 2 and Holdings.days_left(s, side) >= 2:
			_add(s, out, "gather", side)
		var lead: String = a["sides"][side]["lead"]
		if lead != "" and Lore.list(s, "dead").has(lead) and not (book(s).get("leads", {}) as Dictionary).has(side):
			_add(s, out, "heir", side)
		for other: String in sides:
			if side < other and enemies(s, side, other):
				_add(s, out, "truce", side, other)
			if side != other and friends(s, side).has(other):
				_add(s, out, "betray", side, other)
	var many: Dictionary = {}                # ten floors to take are not ten times the wish to take one
	for m: Dictionary in out:
		many[m["id"]] = int(many.get(m["id"], 0)) + 1
	for m: Dictionary in out:
		m["worth"] = float(m["worth"]) / pow(many[m["id"]], 0.75)
	return out


static func _add(s: GameSession, out: Array[Dictionary], id: String, side: String, other: String = "", floor_num: int = 0, event: int = 0, person: String = "", more: float = 1.0) -> void:
	var m: Dictionary = row(id)
	var who: Dictionary = Lore.annals(s)["sides"][side]
	var worth: float = float(m["w"]) * more * (0.4 + 0.2 * power(s, side))
	var want: bool = (m["wants"] as Array).has(who["want"])
	var way: bool = (m["ways"] as Array).has(who["way"])
	worth *= (2.0 if want else 1.0) * (1.8 if way else 1.0)
	if not want and not way and not (m["wants"] as Array).is_empty():
		worth *= 0.3
	if id in ["take", "cut", "truce"] and Holdings.days_left(s, side) < 2:      # hunger is in a hurry
		worth *= float(Holdings.table()["hunger"])
	var used: Array = (book(s).get("used", []) as Array).slice(-int(table()["rules"]["again"]))
	worth *= pow(0.25, used.count(id))
	out.append({"id": id, "a": side, "b": other, "floor": floor_num, "event": event, "person": person, "worth": worth})


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	if not s.lived or s.floors_cleared < int(table()["rules"]["from_floor"]):
		return
	var b: Dictionary = s.lore.get_or_add("moves", {"n": 0, "last": s.clock.day() - 1, "plan": {}})
	Holdings.dawn(s)
	var now: Dictionary = b["plan"]
	if not now.is_empty():
		if s.clock.day() > int(now["until"]) and not (s.raid != null and s.raid.bp.floor_number == int(now["floor"])):       # not while your people are on that floor
			b["plan"] = {}
			b["last"] = s.clock.day()
			_comes(s, now, DeterministicStream.derive(s.root, "MOVE", 100000 + int(b["n"])))
		return
	if s.clock.day() - int(b["last"]) < int(table()["rules"]["gap"]):
		return
	var could: Array[Dictionary] = able(s)
	b["last"] = s.clock.day()
	if could.is_empty():
		return
	b["n"] = int(b["n"]) + 1
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "MOVE", int(b["n"]))
	var m: Dictionary = Annals._weighed(could, rng)
	m.erase("worth")
	(b.get_or_add("used", []) as Array).append(m["id"])
	m["name"] = str(Lore.annals(s)["people"][m["person"]]["name"]) if m["person"] != "" else ""
	if not row(m["id"]).has("days"):
		_comes(s, m, rng)
		return
	m["until"] = s.clock.day() + int(row(m["id"])["days"])
	b["plan"] = m
	Lore.note(s, say(s, m, str(rng.pick(row(m["id"])["begin"]))))


static func values(s: GameSession, m: Dictionary) -> Dictionary:
	return {"A": _name(s, m["a"]), "B": _name(s, m["b"]), "n": m.get("name", ""), "floor": m["floor"], "town": Lore.event(s, int(m["event"]))["town"], "lost": m.get("lost", 0)}


static func _name(s: GameSession, side: String) -> String:
	return Lore.side_name(s, side)


static func say(s: GameSession, m: Dictionary, text: String) -> String:
	return Annals._line(text, values(s, m))


static func _comes(s: GameSession, m: Dictionary, rng: DeterministicStream) -> void:
	var b: Dictionary = s.lore["moves"]
	var ok: bool = true
	match str(m["id"]):
		"take":
			ok = rng.chance(clampf(float(power(s, m["a"])) / (power(s, m["a"]) + power(s, m["b"])) + 0.15, 0.3, 0.85))
			Holdings.fought(s, m["a"] if ok else m["b"], m["b"] if ok else m["a"], ok)
			_feud(b, m["a"], m["b"])
			if ok:
				(b.get_or_add("held", {}) as Dictionary)[str(m["floor"])] = {"side": m["a"], "day": s.clock.day()}
		"burn":
			ok = not Lore.proven(s, m["event"]) and rng.chance(0.7)
			if ok:
				Lore.book(s, "lost")[str(m["event"])] = s.clock.day()
		"silence":
			ok = Errands._about(s, m["person"]) and rng.chance(0.65)
			if ok:
				Lore.list(s, "dead").append(m["person"])
				_feud(b, m["a"], m["b"])
		"cut":
			ok = Lore.standing(s, m["a"]) < 0 and rng.chance(0.7)
			if ok:
				m["lost"] = int(minf(10.0, maxf(0.0, s.citadel.rations - 2.0 * s.heroes.size())))      # nobody goes hungry over it
				ok = int(m["lost"]) > 0
				s.citadel.rations -= float(m["lost"])
				Holdings.change(s, m["a"], 0, int(m["lost"]))
		"truce":
			(b.get_or_add("pacts", []) as Array).append([m["a"], m["b"]])
			b["feuds"] = (b.get("feuds", []) as Array).filter(func(p: Array) -> bool: return not (p.has(m["a"]) and p.has(m["b"])))
		"betray":
			_feud(b, m["a"], m["b"])
			Holdings.fought(s, m["a"], m["b"], true)
		"help":
			s.citadel.rations += 8.0
			Holdings.change(s, m["a"], 0, -8)
			s.citadel.scrap += 5
		"gather":
			Holdings.change(s, m["a"], int(Holdings.table()["gathers"]))
		"heir":
			var w: Dictionary = s.world
			m["name"] = Saga._person(w, rng.pick(w["towns"]), rng)
			(b.get_or_add("leads", {}) as Dictionary)[m["a"]] = m["name"]
			if Lore.standing(s, m["a"]) < 0:
				Lore.book(s, "stand")[m["a"]] = 0
	Lore.note(s, say(s, m, str(rng.pick(row(m["id"])["done" if ok else "failed"]))), "bad" if ok and m["id"] in ["burn", "silence", "cut"] else "plain")
	if m["id"] == "speak":                # the others are angry with them for it, and not with you
		Lore.prove(s, m["event"])
		Lore.book(s, "public")[str(m["event"])] = s.clock.day()
		_feud(b, m["a"], m["b"])
	if ok and m["id"] in ["take", "burn"]:
		_home(s, m, 3.0)


static func _feud(b: Dictionary, x: String, y: String) -> void:
	b["pacts"] = (b.get("pacts", []) as Array).filter(func(p: Array) -> bool: return not (p.has(x) and p.has(y)))
	if not (b.get_or_add("feuds", []) as Array).any(func(p: Array) -> bool: return p.has(x) and p.has(y)):
		b["feuds"].append([x, y])


## Somebody here may have been born there.
static func _home(s: GameSession, m: Dictionary, stress: float) -> void:
	var town: String = Lore.event(s, int(m["event"]))["town"]
	var land: String = Errands._land_of(s, town)
	for h: HeroData in s.heroes:
		if land != "" and s.world_of(h).land == land:
			h.add_stress(stress)
			s.say(str(table()["text"]["home"]).format({"who": h.given_name(), "town": town}))
			return


# ------------------------------------------------------------------ out in the Tower

## The Master's people won a floor somebody else had plans for.
static func after(s: GameSession, r: Dictionary) -> void:
	var m: Dictionary = plan(s)
	if m.is_empty() or r["outcome"] != "clear" or int(r["floor"]) != int(m["floor"]) or s.raid.bp.mission != "" or (r["survivors"] as Array).is_empty():
		return
	s.lore["moves"]["plan"] = {}
	s.lore["moves"]["last"] = s.clock.day()
	var line: String = say(s, m, str(row(m["id"])["stopped"][0]))
	Lore._found(r, "errand", line)
	Lore.note(s, line, "good")
	Lore.please(s, m["a"], -1)
	match str(m["id"]):
		"take":
			Lore.please(s, m["b"], 2)
		"burn":
			Lore.prove(s, m["event"], r)
		"silence":
			Lore.please(s, m["b"], 2)
			Lore.prove(s, m["event"], r)


## What a floor's page says about it, or "".
static func line(s: GameSession, floor_num: int, mission: String = "") -> String:
	var m: Dictionary = plan(s)
	if m.is_empty() or mission != "" or int(m["floor"]) != floor_num:
		return ""
	return "%s %s" % [say(s, m, str(row(m["id"])["sign"]).replace("{left}", _left(s, m))), table()["text"]["how"]]


static func _left(s: GameSession, m: Dictionary) -> String:
	var days: int = int(m["until"]) - s.clock.day()
	return str(table()["text"]["left"]).format({"days": days}).replace("1 days", "1 day") if days > 0 else str(table()["text"]["last"])


## How a side is doing, for the World page.
static func about(s: GameSession, side: String) -> String:
	var t: Dictionary = table()["text"]
	var how: String = t["power"][clampi((power(s, side) - 1) / 2, 0, 3)]
	var out: Array[String] = ["They are%s." % how.trim_prefix("is"), Holdings.about(s, side)]
	var theirs: int = range(1, s.highest_open_floor() + 1).filter(func(f: int) -> bool: return holder(s, f) == side).size()
	if theirs > 0:
		out.append(str(t["floors"]).format({"n": theirs}) if theirs > 1 else "One of the floors you know is theirs.")
	for x: String in friends(s, side):
		out.append(str(t["pact"]).format({"B": _name(s, x)}))
	return " ".join(out)
