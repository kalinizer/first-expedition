class_name DayPlans extends RefCounted
## What people do with the first hours of a day. Every plan has a reason that really happened: a rescue, somebody who
## ran, a friend on a cot, a death. Chosen at dawn, kept by those who are home and alive. The map shows it.
## A plan, in GameSession.plans: {kind, act, ids, about, with, over: {hero id: words}, line, left, what}
## A deed, in GameSession.deeds: {kind "thank"|"apart"|"wait", day, floor, who, to, name}. An "apart" stays until it is made good.


static func table() -> Dictionary:
	return Tables.table("life")


static func of(s: GameSession, id: String) -> Dictionary:
	for p: Dictionary in s.plans:
		if (p["ids"] as Array).has(id):
			return p
	return {}


# ------------------------------------------------------------------ dawn

static func dawn(s: GameSession) -> void:
	s.plans.clear()
	var day: int = s.clock.day()
	s.deeds.assign(s.deeds.filter(func(d: Dictionary) -> bool:
		return day - int(d["day"]) <= (int(table()["apart_days"]) if d["kind"] == "apart" else 1) and s.hero(d["who"]) != null and (d["kind"] == "wait" or s.hero(d["to"]) != null)))
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "PLAN", day)
	_turns(s, day)
	for d: Dictionary in s.deeds:
		if d["kind"] == "wait":
			_add(s, "wait", [d["who"]], {"dead": d["name"]}, d["to"])
		elif d["kind"] == "thank" or not d.get("shown", false) or rng.chance(0.25):
			_add(s, d["kind"], [d["who"], d["to"]] if d["kind"] == "thank" else [d["who"]], {"b": s.hero(d["to"]).given_name(), "floor": d["floor"]}, d["to"])
			d["shown"] = true
	var people: Array = rng.shuffled(s.heroes.filter(func(h: HeroData) -> bool: return can_come(s, h)))
	for h: HeroData in people:
		if int(s.mourning.get(h.hero_id, 0)) > 0 and s.grief_for.has(h.hero_id) and not s.memorial.of(s.grief_for[h.hero_id]["id"]).is_empty() and rng.chance(0.35):
			_add(s, "grave", [h.hero_id], {"dead": s.grief_for[h.hero_id]["name"]}, s.grief_for[h.hero_id]["id"])
			break
	for h: HeroData in people:
		for id: String in s.bonds.bonded_partners(h.hero_id):
			if s.hero(id) != null and s.hero(id).worst_wound() >= Wounds.SERIOUS and h.worst_wound() == 0 and rng.chance(0.5):
				_add(s, "visit", [h.hero_id, id])
	if rng.chance(0.55):
		_lesson(s, people)
	if rng.chance(0.4):
		for h: HeroData in people:
			for id: String in s.bonds.bonded_partners(h.hero_id):
				if s.hero(id) != null and can_come(s, s.hero(id)) and _add(s, "practise", [h.hero_id, id]):
					break
			if not of(s, h.hero_id).is_empty() and of(s, h.hero_id)["kind"] == "practise":
				break
	if not s.plans.is_empty():
		s.say(s.plans[0]["line"], "bond")


static func can_come(s: GameSession, h: HeroData) -> bool:
	return h.hunger < 92.0 and h.fatigue < 88.0 and h.worst_wound() < Wounds.SERIOUS and not (s.raid != null and s.raid_squad.has(h.hero_id))


## False when one of them has something else on.
static func _add(s: GameSession, kind: String, ids: Array, words: Dictionary = {}, about: String = "", what: String = "") -> bool:
	if ids.any(func(id: String) -> bool: return not of(s, id).is_empty()):
		return false
	var row: Dictionary = table()["plans"][kind]
	var w: Dictionary = {"a": s.hero(ids[0]).given_name()}
	if ids.size() > 1:
		w["b"] = s.hero(ids[1]).given_name()
	w.merge(words, true)
	var times: int = int((s.told.get("plan " + kind, {}) as Dictionary).get("times", 0))
	s.told["plan " + kind] = {"day": s.clock.day(), "times": times + 1}
	var over: Dictionary = {ids[0]: str(row["over"]).format(w)}
	if row.has("over_b"):
		over[ids[1]] = str(row["over_b"]).format(w)
	s.plans.append({"kind": kind, "act": row["act"], "ids": ids, "about": about, "over": over, "what": what,
		"line": str(row["log"][times % (row["log"] as Array).size()]).format(w), "left": int(table()["hours"])})
	for id: String in ids:
		s.hero(id).activity = row["act"]
	return true


# ------------------------------------------------------------------ the hours themselves

static func at_work(s: GameSession, h: HeroData) -> Dictionary:
	var p: Dictionary = of(s, h.hero_id)
	if p.is_empty() or int(p["left"]) <= 0 or s.clock.hour_of_day() < int(table()["from"]) or s.clock.hour_of_day() > int(table()["to"]):
		return {}
	for id: String in p["ids"]:
		var o: HeroData = s.hero(id)
		if o == null or o.hunger >= 97.0 or (s.raid != null and s.raid_squad.has(id)) or (o.worst_wound() >= Wounds.SERIOUS and p["kind"] in ["practise", "teach"]):
			return {}
	return p


static func hour(s: GameSession) -> void:
	for p: Dictionary in s.plans:
		var a: HeroData = s.hero(p["ids"][0])
		if a == null or at_work(s, a).is_empty():
			continue
		p["left"] = int(p["left"]) - 1
		var b: HeroData = s.hero(p["ids"][1]) if (p["ids"] as Array).size() > 1 else null
		match p["kind"]:
			"practise":
				for h: HeroData in [a, b]:
					SkillFusionGraph.practise(h, h.main_skill(), 12)
					h.gain_xp(6)
			"teach":
				SkillFusionGraph.practise(b, p["what"], 24)
				if int(p["left"]) == 0:
					var had: Dictionary = b.lessons.get(a.hero_id, {})
					b.lessons[a.hero_id] = {"name": a.given_name(), "times": int(had.get("times", 0)) + 1}
			"thank":
				a.add_stress(-3.0)
				b.add_loyalty(1.0)
			"visit":
				b.add_stress(-3.0)
				s._mend(b, 2.0, false)
			"grave", "turn":
				for id: String in p["ids"]:
					s.hero(id).add_stress(-3.0)
					s.hero(id).add_sanity(1.0)
		if b != null and p["kind"] != "turn":
			s.bonds.spend_time(a, b, 3.0)


# ------------------------------------------------------------------ teaching, and what is left of a teacher

static func _lesson(s: GameSession, people: Array) -> void:
	var best: Array = []
	var top: float = 0.0
	for t: HeroData in people:
		for p: HeroData in people:
			if t == p or t.main_skill() != p.main_skill() or s.bonds.feuding(t.hero_id, p.hero_id) or not of(s, t.hero_id).is_empty() or not of(s, p.hero_id).is_empty():
				continue
			var ahead: float = float(t.skill_proficiencies.get(t.main_skill(), 0)) - float(p.skill_proficiencies.get(t.main_skill(), 0)) * 1.25
			var score: float = ahead + 200.0 * int(p.lessons.has(t.hero_id)) + 60.0 * int(s.bonds.bonded_partners(t.hero_id).has(p.hero_id))
			if ahead > 20.0 and score > top:
				top = score
				best = [t, p]
	if not best.is_empty():
		var t: HeroData = best[0]
		_add(s, "teach", [t.hero_id, best[1].hero_id], {"saying": saying(s, t), "what": table()["skills"][t.main_skill()]}, "", t.main_skill())


## What they say while teaching: one nobody else in this account has said, or the one a dead teacher left them.
static func saying(s: GameSession, h: HeroData) -> String:
	if not h.kept.has("saying"):
		var used: Array = s.heroes.map(func(o: HeroData) -> String: return str(o.kept.get("saying", "")))
		used.append_array(s.memorial.fallen.map(func(f: Dictionary) -> String: return str(f.get("saying", ""))))
		var all: Array = table()["sayings"]
		var open: Array = all.filter(func(t: String) -> bool: return not used.has(t))
		h.kept["saying"] = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "PLAN", 1).pick(open if not open.is_empty() else all)
	return h.kept["saying"]


## Called once for every death, while the dead person is still on the roster.
static func died(s: GameSession, dead: HeroData) -> void:
	var row: Dictionary = s.memorial.of(dead.hero_id)
	row["saying"] = str(dead.kept.get("saying", ""))
	row["thought_of"] = s.bonds.bonded_partners(dead.hero_id)       # the ties are gone soon, and the day comes round
	var p: Dictionary = of(s, dead.hero_id)
	if not p.is_empty() and int(p["left"]) > 0 and (table()["unkept"] as Dictionary).has(p["kind"]):
		for id: String in p["ids"]:
			var o: HeroData = s.hero(id)
			if o != null and o != dead:
				row["plan"] = str(table()["unkept"][p["kind"]]).format({"dead": dead.given_name(), "b": o.given_name()})
				s.deeds.push_front({"kind": "wait", "day": s.clock.day(), "floor": 0, "who": id, "to": dead.hero_id, "name": dead.given_name()})
		p["left"] = 0
	if row["saying"] == "":
		return
	for o: HeroData in s.heroes:
		if o != dead and int((o.lessons.get(dead.hero_id, {}) as Dictionary).get("times", 0)) >= int(table()["pupil_after"]) and not o.kept.has("from"):
			o.kept = {"saying": row["saying"], "from": dead.given_name(), "from_id": dead.hero_id}
			s.say(str(table()["kept"]).format({"who": o.given_name(), "saying": row["saying"], "dead": dead.given_name()}), "bond")


# ------------------------------------------------------------------ the day that comes round

## Who still keeps the day: everybody who was close, the second time only friends and whoever carries something of theirs,
## and after that only the ones who carry it.
static func keepers(s: GameSession, f: Dictionary, times: int) -> Array:
	return s.heroes.filter(func(h: HeroData) -> bool:
		var carries: bool = str(h.kept.get("from_id", "")) == f["id"] or str(h.taken_goal.get("from_id", "")) == f["id"]
		var friend: bool = (f.get("thought_of", []) as Array).has(h.hero_id)
		return carries or (times < 3 and friend) or (times < 2 and h.memories.any(func(m: Dictionary) -> bool: return str(m.get("who_id", "")) == f["id"]))
		).map(func(h: HeroData) -> String: return h.hero_id)


static func _turns(s: GameSession, day: int) -> void:
	for f: Dictionary in s.memorial.fallen:
		var since: int = day - int(f["day"])
		if since <= 0 or since % int(table()["turn"]) != 0 or not f.has("thought_of"):
			continue
		var times: int = since / int(table()["turn"])
		var ways: Array = table()["turns"]
		var n: String = ways[mini(times, ways.size()) - 1]
		var name_of: String = str(f["name"]).get_slice(" ", 0)
		var who: Array = keepers(s, f, times).filter(func(id: String) -> bool: return of(s, id).is_empty()).slice(0, 5)
		if who.is_empty():
			if keepers(s, f, times).is_empty() and not f.get("let_go", false):
				f["let_go"] = true                  # said once, and never again
				s.say(str(table()["nobody"]).format({"dead": name_of, "n_low": n.to_lower()}))
			continue
		var names: Array = who.map(func(id: String) -> String: return s.hero(id).given_name())
		_add(s, "turn", who, {"dead": name_of, "n": n, "n_low": n.to_lower(), "names": names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]}, f["id"])


# ------------------------------------------------------------------ what a fight leaves for the morning

static func after_fight(s: GameSession, r: Dictionary) -> void:
	var floor_num: int = int(r["floor"])
	var home: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null and not u.dead)
	var ran: Array = s.raid.timeline.filter(func(e: Dictionary) -> bool: return e["kind"] == "panic").map(func(e: Dictionary) -> String: return e["hero"])
	for d: Dictionary in s.deeds.duplicate():                # up there together again, and this time they stood
		if d["kind"] == "apart" and r["outcome"] == "clear" and (r["survivors"] as Array).has(d["who"]) and (r["survivors"] as Array).has(d["to"]) and not ran.has(d["to"]):
			s.deeds.erase(d)
			s.bonds.spend_time(s.hero(d["who"]), s.hero(d["to"]), 8.0)
			s.say(str(table()["forgiven"]).format({"a": s.hero(d["who"]).given_name(), "b": s.hero(d["to"]).given_name(), "floor": d["floor"]}), "bond")
	for u: CombatUnit in home:
		if u.saved_by != "" and s.hero(u.saved_by) != null:
			_deed(s, "thank", floor_num, u.hero.hero_id, u.saved_by)
		if ran.has(u.hero.hero_id):
			var hurt: Array = home.filter(func(o: CombatUnit) -> bool:
				return o.lowest < Appraisal.EDGE and not ran.has(o.hero.hero_id) and not s.bonds.bonded_partners(o.hero.hero_id).has(u.hero.hero_id))
			hurt.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool: return a.lowest < b.lowest)
			if not hurt.is_empty():
				_deed(s, "apart", floor_num, hurt[0].hero.hero_id, u.hero.hero_id)


static func _deed(s: GameSession, kind: String, floor_num: int, who: String, to: String) -> void:
	if who == to or s.deeds.any(func(d: Dictionary) -> bool: return d["kind"] == kind and d["who"] == who):
		return
	s.deeds.append({"kind": kind, "day": s.clock.day(), "floor": floor_num, "who": who, "to": to, "name": s.hero(to).given_name()})


## For Bearing: uneasy beside somebody who ran.
static func parts(s: GameSession, h: HeroData, squad: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in s.deeds:
		if d["kind"] == "apart" and d["who"] == h.hero_id and squad.has(d["to"]):
			out.append({"fear": float(table()["apart_fear"]), "text": str(table()["apart_why"]).format({"floor": d["floor"], "b": d["name"]})})
	return out


static func lines(s: GameSession, h: HeroData) -> Array[String]:
	var out: Array[String] = []
	if not of(s, h.hero_id).is_empty():
		out.append("This morning: %s" % of(s, h.hero_id)["line"])
	if h.kept.has("from"):
		out.append(str(table()["kept_line"]).format({"saying": h.kept["saying"], "dead": h.kept["from"]}))
	return out
