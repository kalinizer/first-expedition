class_name Mornings extends RefCounted
## What somebody gets up early for, because of something that really happened: a rescue, one that could not be paid back, somebody
## who was not there when it counted, a death so many days ago, a friend who lies there hurt. Decided at dawn, done in the first hours by those who are home and
## well. Nothing here asks the Master for anything. Words and numbers in data/mornings.json. Lessons come first, see Masters.gd.
## GameSession.mornings: {plans: [plan], owed: [debt], quiet: day}
## A plan: {kind, ids, act, why: {id: text}, over: {id: text}, line, left, with: who lies there, for "sit"}
## A debt: {kind "thank"|"unsaid"|"apart", day, floor, who, to, name, shown}. An "apart" stays until they have won a floor together.


static func table() -> Dictionary:
	return Tables.table("mornings")


static func rules() -> Dictionary:
	return table()["rules"]


static func plans(s: GameSession) -> Array:
	return s.mornings.get_or_add("plans", [])


static func owed(s: GameSession) -> Array:
	return s.mornings.get_or_add("owed", [])


static func of(s: GameSession, id: String) -> Dictionary:
	for p: Dictionary in s.mornings.get("plans", []):
		if (p["ids"] as Array).has(id):
			return p
	return {}


# ------------------------------------------------------------------ what a fight leaves behind

## While the raid is still there. The dead are off the roster by now, so their names come from the fight.
static func after(s: GameSession, r: Dictionary) -> void:
	var here: Array = r["survivors"]
	var name_of: Dictionary = {}
	for u: CombatUnit in s.raid.units:
		if u.hero != null:
			name_of[u.hero.hero_id] = u.hero.given_name()
	var ran: Array = (r["timeline"] as Array).filter(func(e: Dictionary) -> bool: return e["kind"] == "panic").map(func(e: Dictionary) -> String: return e["hero"])
	if r["outcome"] == "clear":
		for d: Dictionary in owed(s).duplicate():
			if d["kind"] == "apart" and here.has(d["who"]) and here.has(d["to"]) and not ran.has(d["to"]):
				owed(s).erase(d)
				s.bonds.spend_time(s.hero(d["who"]), s.hero(d["to"]), 8.0)
				s.say(_say(str(table()["text"]["forgiven"]), {"a": s.hero(d["who"]).given_name(), "b": d["name"], "floor": d["floor"]}), "bond")
	for u: CombatUnit in s.raid.units:
		if u.hero == null or not here.has(u.hero.hero_id):
			continue
		var id: String = u.hero.hero_id
		if name_of.has(u.saved_by):
			var gone: bool = not here.has(u.saved_by) and s.hero(u.saved_by) == null
			if gone or here.has(u.saved_by):
				_owe(s, "unsaid" if gone else "thank", id, u.saved_by, name_of[u.saved_by], int(r["floor"]))
			if gone and not s.memorial.of(u.saved_by).is_empty():
				s.memorial.of(u.saved_by)["owed"] = str(table()["kinds"]["unsaid"]["wall"]).format({"a": u.hero.given_name()})
		if u.lowest < Appraisal.EDGE and not ran.has(id):
			for other: String in ran:
				if here.has(other):
					apart(s, id, other, int(r["floor"]))


## Somebody will not forget where the other one was. Friends have it out instead, and enemies need no reason.
static func apart(s: GameSession, who: String, from: String, floor_num: int) -> void:
	if s.hero(who) != null and s.hero(from) != null and s.bonds.between(who, from).is_empty():
		_owe(s, "apart", who, from, s.hero(from).given_name(), floor_num)


static func _owe(s: GameSession, kind: String, who: String, to: String, name_of: String, floor_num: int) -> void:
	if who == to or owed(s).any(func(d: Dictionary) -> bool: return d["kind"] == kind and d["who"] == who and d["to"] == to):
		return
	owed(s).append({"kind": kind, "day": s.clock.day(), "floor": floor_num, "who": who, "to": to, "name": name_of, "shown": false})


## Called while the dead person is still on the roster: the ties are gone soon, and the day comes round.
static func buried(s: GameSession, h: HeroData) -> void:
	s.memorial.of(h.hero_id)["close"] = s.bonds.bonded_partners(h.hero_id)


# ------------------------------------------------------------------ dawn

static func dawn(s: GameSession) -> void:
	if s.mornings.is_empty() and s.memorial.fallen.is_empty() and not s.told.has("built") and Deeds.all(s).is_empty() and s.heroes.all(func(h: HeroData) -> bool: return h.worst_wound() < Wounds.SERIOUS):
		return
	plans(s).clear()
	var day: int = s.clock.day()
	s.mornings["owed"] = owed(s).filter(func(d: Dictionary) -> bool:
		return s.hero(d["who"]) != null and (d["kind"] == "unsaid" or s.hero(d["to"]) != null) and day - int(d["day"]) <= int(rules()["apart_days" if d["kind"] == "apart" else "fresh"]))
	for kind: String in ["unsaid", "turn", "thank", "apart"]:
		if kind == "turn":
			_turn(s, day)
			continue
		for d: Dictionary in owed(s).duplicate():             # one of each kind in a morning, or it is a parade
			if d["kind"] != kind or d["shown"] or kind == "thank" and day - int((s.told.get("thanked " + d["to"], {}) as Dictionary).get("day", -99)) < int(rules()["again"]):
				continue
			if _plan(s, kind, [d["who"], d["to"]] if kind == "thank" else [d["who"]], {"b": d["name"], "dead": d["name"], "floor": d["floor"]}):
				d["shown"] = true
				if kind == "thank":
					s.told["thanked " + d["to"]] = {"day": day, "times": 1}
				if kind != "apart":
					owed(s).erase(d)
				break
	_sit(s, day)
	_of_yesterday(s, day)
	if not plans(s).is_empty():
		s.say(plans(s)[0]["line"])


## Somebody lies there badly hurt. A friend goes, or whoever they once pulled out. Nobody sends them, and nobody goes to everybody.
static func _sit(s: GameSession, day: int) -> void:
	var n: int = 0
	for b: HeroData in s.heroes:
		if n >= int(rules()["sits"]) or b.worst_wound() < Wounds.SERIOUS or s.raid != null and s.raid_squad.has(b.hero_id) \
				or day - int((s.told.get("sat " + b.hero_id, {}) as Dictionary).get("day", -99)) < int(rules()["sit_again"]):
			continue
		var friends: Array[String] = s.bonds.bonded_partners(b.hero_id)
		for a: HeroData in s.heroes:
			var saved: bool = a.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "saved" and str(m.get("who_id", "")) == b.hero_id)
			if a == b or not saved and not friends.has(a.hero_id):
				continue
			if _plan(s, "sit", [a.hero_id], {"b": b.given_name(), "because": table()["kinds"]["sit"]["saved" if saved else "friend"]}):
				plans(s)[-1]["with"] = b.hero_id
				if b.station != "infirmary":
					plans(s)[-1]["act"] = "Talk"                     # no cot to sit beside
				s.told["sat " + b.hero_id] = {"day": day, "times": 1}
				n += 1
				break


## What was new yesterday: something two of them found out, a floor that went wrong, a building. Each of them is gone into once.
static func _of_yesterday(s: GameSession, day: int) -> void:
	var asked: bool = false
	for d: Dictionary in Deeds.all(s):
		if day - int(d["day"]) > 1 or int(d["id"]) <= int(s.mornings.get("seen", 0)):
			continue
		if d["kind"] == "found" and (d["who"] as Array).size() == 2 and s.hero(d["who"][0]) != null and s.hero(d["who"][1]) != null:
			_plan(s, "practise", d["who"], {"b": s.hero(d["who"][1]).given_name(), "what": d["what"]})
		elif not asked and (d["kind"] == "lost" or d["kind"] == "won" and int((d["facts"] as Dictionary).get("dead", 0)) > 0):
			for id: String in d["who"]:
				var to: HeroData = _wiser(s, s.hero(id))
				if to != null and _plan(s, "advice", [id, to.hero_id], {"b": to.given_name(), "floor": int(d["floor"])}):
					asked = true
					break
		s.mornings["seen"] = int(d["id"])
	var built: Dictionary = s.told.get("built", {})
	if not built.is_empty() and day - int(built["day"]) == 1:
		var first: HeroData = null
		for h: HeroData in s.heroes:         # whoever remembers the place without it
			if able(s, h) and of(s, h.hero_id).is_empty() and (first == null or h.arrived_day < first.arrived_day):
				first = h
		if first != null:
			_plan(s, "look", [first.hero_id], {"what": built["what"]})


## Whom they would ask: their teacher, or else a friend who has been up more often.
static func _wiser(s: GameSession, h: HeroData) -> HeroData:
	if h == null:
		return null
	var teacher: HeroData = s.hero(str(h.lessons.get("id", "")))
	if teacher != null:
		return teacher
	for id: String in s.bonds.bonded_partners(h.hero_id):
		if s.hero(id) != null and s.hero(id).expeditions >= h.expeditions + int(rules()["wiser"]):
			return s.hero(id)
	return null


## Every so many days since a death: first whoever was close or saw it, later only whoever was close or carries something of theirs.
static func keepers(s: GameSession, f: Dictionary, times: int) -> Array:
	return s.heroes.filter(func(h: HeroData) -> bool:
		return str(h.kept.get("from_id", "")) == f["id"] or str(h.taken_goal.get("from_id", "")) == f["id"] or (f.get("close", []) as Array).has(h.hero_id) \
			or times < 2 and h.memories.any(func(m: Dictionary) -> bool: return m["kind"] == "saw_die" and str(m.get("who_id", "")) == f["id"])
		).map(func(h: HeroData) -> String: return h.hero_id)


static func _turn(s: GameSession, day: int) -> void:
	var best: Dictionary = {}
	var most: Array = []
	var nobody: Dictionary = {}
	for f: Dictionary in s.memorial.fallen:
		var since: int = day - int(f["day"])
		if since <= 0 or since % int(rules()["turn"]) != 0 or since / int(rules()["turn"]) > int(rules()["turns"]) or not f.has("close"):
			continue
		var who: Array = keepers(s, f, since / int(rules()["turn"]))
		if who.is_empty():
			nobody = f
		who = who.filter(func(id: String) -> bool: return able(s, s.hero(id)) and of(s, id).is_empty()).slice(0, 4)
		if who.size() > most.size():
			most = who
			best = f
	if not best.is_empty():
		var names: Array = most.map(func(id: String) -> String: return s.hero(id).given_name())
		_plan(s, "turn", most, {"dead": str(best["name"]).get_slice(" ", 0), "days": day - int(best["day"]),
			"names": names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]})
	elif not nobody.is_empty() and not nobody.get("let_go", false) and day - int(s.mornings.get("quiet", -99)) >= int(rules()["quiet"]):
		nobody["let_go"] = true                                  # said once for anybody, and never again
		s.mornings["quiet"] = day
		s.say(str(table()["text"]["nobody"]).format({"dead": str(nobody["name"]).get_slice(" ", 0), "days": day - int(nobody["day"])}))


static func able(s: GameSession, h: HeroData) -> bool:
	return h != null and h.hunger < 90.0 and h.fatigue < 85.0 and not h.overtime and h.worst_wound() < Wounds.SERIOUS and not (s.raid != null and s.raid_squad.has(h.hero_id))


## False when one of them has something else on, or cannot.
static func _plan(s: GameSession, kind: String, who: Array, v: Dictionary) -> bool:
	if who.any(func(id: String) -> bool: return not able(s, s.hero(id)) or not of(s, id).is_empty()):
		return false
	var row: Dictionary = table()["kinds"][kind]
	v["a"] = s.hero(who[0]).given_name()
	var p: Dictionary = {"kind": kind, "ids": who, "act": row["act"], "why": {}, "over": {}, "left": int(rules()["hours"])}
	for i: int in who.size():
		var second: bool = i == 1 and row.has("why_b")
		p["why"][who[i]] = _say(str(row["why_b" if second else "why"]), v)
		if i == 0 or second:
			p["over"][who[i]] = _say(str(row["over_b" if second else "over"]), v)
	var n: int = int((s.told.get("morning " + kind, {}) as Dictionary).get("times", 0))
	s.told["morning " + kind] = {"day": s.clock.day(), "times": n + 1}
	p["line"] = _say(str(row["log"][n % (row["log"] as Array).size()]), v)
	plans(s).append(p)
	return true


static func _say(text: String, v: Dictionary) -> String:
	return SideDoors.words(text, int(v.get("floor", 0))).format(v)


# ------------------------------------------------------------------ the hours themselves

## {hero id: what they do this hour}, for those who are at it. taught: who has a lesson, which comes first.
static func now(s: GameSession, taught: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var at: int = s.clock.hour_of_day()
	if at < int(rules()["from"]) or at > int(rules()["to"]):
		return out
	for p: Dictionary in s.mornings.get("plans", []):
		if int(p["left"]) > 0 and (p["ids"] as Array).all(func(id: String) -> bool: return able(s, s.hero(id)) and not taught.has(id)):
			for id: String in p["ids"]:
				out[id] = p["act"]
	return out


## After everybody has done their hour. busy is what now() said at the start of it.
static func hour(s: GameSession, busy: Dictionary) -> void:
	for p: Dictionary in s.mornings.get("plans", []):
		if not busy.has(p["ids"][0]) or s.hero(p["ids"][0]) == null:
			continue
		p["left"] = int(p["left"]) - 1
		var a: HeroData = s.hero(p["ids"][0])
		match str(p["kind"]):
			"unsaid", "turn":
				for id: String in p["ids"]:
					if s.hero(id) != null:
						s.hero(id).add_stress(-2.0)
						s.hero(id).add_sanity(0.5)
			"sit":
				var b: HeroData = s.hero(str(p["with"]))
				if b != null and not b.persistent_injuries.is_empty():
					b.add_stress(-2.0)
					s.bonds.spend_time(a, b, 3.0)
					s._mend(b, float(rules()["mends"]), false)
			"look":
				a.add_loyalty(0.5)
			"thank", "advice", "practise":
				a.add_stress(-2.0)
				if s.hero(p["ids"][1]) != null:
					s.hero(p["ids"][1]).add_stress(-2.0)
					s.bonds.spend_time(a, s.hero(p["ids"][1]), 3.0)


static func why(s: GameSession, id: String) -> String:
	return str((of(s, id).get("why", {}) as Dictionary).get(id, ""))


## Over their head, for the base. Reads only.
static func over(s: GameSession, h: HeroData) -> String:
	var p: Dictionary = of(s, h.hero_id)
	if p.is_empty() or h.activity != p["act"] or int(p["left"]) >= int(rules()["hours"]) or s.clock.hour_of_day() > int(rules()["to"]) or str(h.doing.get("why", "")) != "plan":
		return Place.over(s, h)
	return str((p["over"] as Dictionary).get(h.hero_id, ""))


## For Bearing: somebody they have not forgiven is in the squad.
static func parts(s: GameSession, h: HeroData, squad: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in s.mornings.get("owed", []):
		if d["kind"] == "apart" and d["who"] == h.hero_id and squad.has(d["to"]):
			var part: Dictionary = {"fear": float(rules()["apart_fear"])}
			part["text"] = _say(str(table()["text"]["apart_why"]), {"floor": d["floor"], "b": d["name"], "effects": Bearing.words(part)})
			out.append(part)
	return out
