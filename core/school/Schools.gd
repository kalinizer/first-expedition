class_name Schools extends RefCounted
## Ways of fighting that have a name and outlive people. Somebody who has been up often enough makes a technique of their own
## (Forms). The day they have shown it to somebody else it is a school: it has a name, a founder, and how that founder fought
## (Habits) is what is copied there. A pupil may learn it their own way, and if they teach that, theirs parts from the old one.
## When nobody is left who knows any of its techniques, it is over. Rules and words: data/forms.json.
##   GameSession.evolve["schools"]  id -> {name, weapon, forms, founder, founder_id, day, from, ways, taught, over}
##   HeroData.forming               what somebody is being shown: {form, from, from_id, hours}

const KIND: String = "form"              # of a line in the report


static func rule(key: String) -> float:
	return Forms.rule(key)


static func all(s: GameSession) -> Dictionary:
	return Folk.book(s)["schools"]


static func _say(key: String, words: Dictionary) -> String:
	return str(Forms.table()["text"][key]).format(words)


## The school a technique is taught in, "" for none.
static func of(s: GameSession, form: String) -> String:
	for id: String in s.evolve.get("schools", {}):
		if (s.evolve["schools"][id]["forms"] as Array).any(func(f: String) -> bool: return Forms.same(f, form)):
			return id
	return ""


## Everybody alive who knows something of it.
static func people(s: GameSession, id: String) -> Array[HeroData]:
	var forms: Array = s.evolve["schools"][id]["forms"]
	return s.heroes.filter(func(h: HeroData) -> bool: return h.fused_skills.any(func(f: String) -> bool: return forms.any(func(x: String) -> bool: return Forms.same(x, f))))


# ------------------------------------------------------------------ finding one

## After a fight they came home from. Returns what is worth telling, like Habits.learn.
static func learn(s: GameSession, h: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var has: int = Forms.of(h).size()
	if not Habits.on() or has >= int(rule("most")) or h.expeditions < int(rule("expeditions")) or not h.forming.is_empty() \
			or h.skill_level(h.main_skill()) < int(rule("skill" if has == 0 else "second_skill")):
		return out
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "FORM", h.summon_index * 4096 + mini(h.expeditions, 2047))
	if not rng.chance(rule("chance")):
		return out
	var id: String = Forms.make(h, rng)
	if h.fused_skills.any(func(f: String) -> bool: return Forms.is_one(f) and Forms.part(f, 1) == Forms.part(id, 1) and Forms.part(f, 2) == Forms.part(id, 2)):
		return out                       # one answer to one thing
	h.fused_skills.append(id)
	out.append({"id": h.hero_id, "kind": KIND, "way": "", "sort": "", "day": s.clock.day(),
		"line": _say("found", {"who": h.given_name(), "form": Forms.called(id), "what": Forms.text(id)})})
	return out


# ------------------------------------------------------------------ passing it on

## An hour with whoever teaches them, see Masters. What is half learned waits for the next one who knows it.
static func lesson(s: GameSession, m: HeroData, p: HeroData) -> void:
	var knows: Array[String] = shows(m, p)
	if not Habits.on() or knows.is_empty():
		return
	if p.forming.is_empty() or not knows.has(p.forming["form"]):
		knows.sort_custom(func(a: String, b: String) -> bool: return _knowing(s, a) < _knowing(s, b) or _knowing(s, a) == _knowing(s, b) and a < b)       # what fewest have
		p.forming = {"form": knows[0], "from": m.given_name(), "from_id": m.hero_id, "hours": 0}
		s.say(_say("began", {"who": m.given_name(), "pupil": p.given_name(), "form": Forms.called(knows[0])}), "bond")
	p.forming["hours"] = int(p.forming["hours"]) + 1
	if int(p.forming["hours"]) >= int(rule("hours")):
		_learned(s, m, p, p.forming["form"])


## What m has that p could learn, in the hands of p.
static func shows(m: HeroData, p: HeroData) -> Array[String]:
	var out: Array[String] = []
	var has: Array[String] = Forms.of(p)
	if m == p or has.size() >= int(rule("most")) or p.skill_level(p.main_skill()) < int(rule("pupil_skill")):
		return out
	for f: String in Forms.of(m):
		var id: String = Forms.in_hands(f, str(p.weapon["kind"]))
		if id != "" and not has.any(func(x: String) -> bool: return Forms.part(x, 2) == Forms.part(id, 2)):
			out.append(id)
	return out


## Those of a school practise together of a morning, with whoever they get on with: one pair a day for each kind of hands.
static func practice(s: GameSession) -> void:
	var busy: Dictionary = {}
	for going: bool in [true, false]:    # first those who are in the middle of it
		for p: HeroData in s.heroes:
			var hand: String = Forms.hands(str(p.weapon["kind"]))
			if busy.has(hand) or p.forming.is_empty() == going or not Masters._fit(s, p):
				continue
			var best: HeroData = null
			var most: float = -INF
			for m: HeroData in s.heroes:
				if Forms.of(m).is_empty() or not Masters._fit(s, m):
					continue
				var can: Array[String] = shows(m, p)
				if can.is_empty() or going and not can.has(p.forming["form"]) or Masters.refusal(s, m, p) != "":
					continue
				var close: float = float(s.bonds.closeness.get(SocialBondManager._key(m.hero_id, p.hero_id), 0.0))
				if close > most:
					most = close
					best = m
			if best != null:
				busy[hand] = true
				lesson(s, best, p)


static func _knowing(s: GameSession, form: String) -> int:
	return s.heroes.filter(func(h: HeroData) -> bool: return h.fused_skills.any(func(f: String) -> bool: return Forms.same(f, form))).size()


static func _learned(s: GameSession, m: HeroData, p: HeroData, form: String) -> void:
	p.forming = {}
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "FORM", p.summon_index * 4096 + 2048 + (all(s).size() * 8 + p.fused_skills.size()) % 2048)
	var odds: float = rule("changes")
	for t: String in Forms.table()["changers"]:
		odds += 0.2 if p.has_trait(t) else 0.0
	for t: String in Forms.table()["keepers"]:
		odds -= 0.15 if p.has_trait(t) else 0.0
	var school: String = _home(s, m, form, rng)
	var words: Dictionary = {"who": m.given_name(), "pupil": p.given_name(), "form": Forms.called(form), "school": all(s)[school]["name"]}
	var own: String = Forms.varied(form, p, rng) if rng.chance(odds) else form
	p.fused_skills.append(own)
	p.handed[own] = {"from": m.given_name(), "from_id": m.hero_id, "school": school, "told": Origins.retold(s, m, form, school, rng)}
	EventBus.skill_fused.emit(p, Forms.called(own))
	all(s)[school]["taught"] = int(all(s)[school]["taught"]) + 1
	if int(all(s)[school]["taught"]) == 1:
		s.say(_say("founded", words), "good")
		Deeds.note(s, "school", [m.hero_id], {"what": str(words["school"]), "saw": [p.hero_id]})
	if own != form:
		s.say(_say("changed", words.merged({"new": Forms.called(own), "what": Forms.text(own)})), "good")
	elif int(all(s)[school]["taught"]) > 1:
		s.say(_say("learned", words), "bond")


## The school it is taught in from now on: the one it belongs to, the teacher's own if there is room in it, or a new one.
static func _home(s: GameSession, m: HeroData, form: String, rng: DeterministicStream) -> String:
	var id: String = of(s, form)
	if id != "":
		return id
	var parent: String = ""
	form = m.fused_skills.filter(func(f: String) -> bool: return Forms.same(f, form))[0] if not m.fused_skills.has(form) and m.fused_skills.any(func(f: String) -> bool: return Forms.same(f, form)) else form
	if m.handed.has(form):               # they were shown something else, and made this of it
		parent = str(m.handed[form].get("school", ""))
		parent = parent if all(s).has(parent) else ""
	else:
		for x: String in all(s):
			var r: Dictionary = all(s)[x]
			if r["founder_id"] == m.hero_id and Forms.hands(r["weapon"]) == Forms.hands(str(m.weapon["kind"])) and int(r["over"]) == 0 and (r["forms"] as Array).size() < int(rule("school_forms")):
				r["forms"].append(form)
				return x
	var n: int = all(s).size() + 1
	while all(s).has("S%d" % n):
		n += 1
	id = "S%d" % n
	all(s)[id] = {"name": _name(s, m, rng), "weapon": str(m.weapon["kind"]), "forms": [form], "founder": m.given_name(), "founder_id": m.hero_id, "day": s.clock.day(),
		"from": parent, "ways": _style(m), "taught": 0, "over": 0}
	Origins.give(s, all(s)[id], m)
	if parent != "":
		s.say(_say("branched", {"pupil": m.given_name(), "school": all(s)[id]["name"], "parent": all(s)[parent]["name"]}), "good")
	return id


## What is copied there: the few things the founder does most.
static func _style(m: HeroData) -> Dictionary:
	var rows: Array = []
	for sort: String in m.habits.get("ways", {}):
		for way: String in m.habits["ways"][sort]:
			if absf(float(m.habits["ways"][sort][way])) >= rule("holds"):
				rows.append([sort, way, float(m.habits["ways"][sort][way])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[2]) > absf(b[2]) or absf(a[2]) == absf(b[2]) and str(a[0]) + str(a[1]) < str(b[0]) + str(b[1]))
	var out: Dictionary = {}
	for r: Array in rows.slice(0, int(rule("style"))):
		(out.get_or_add(r[0], {}) as Dictionary)[r[1]] = r[2]
	return out


static func _name(s: GameSession, m: HeroData, rng: DeterministicStream) -> String:
	var t: Dictionary = Forms.table()
	var way: String = ""
	var most: float = 0.0
	var style: Dictionary = _style(m)
	for sort: String in style:
		for w: String in style[sort]:
			if (t["ways"] as Dictionary).has(w) and absf(float(style[sort][w])) > absf(most):
				most = style[sort][w]
				way = w
	var word: String = t["ways"][way][0 if most > 0.0 or way == "" else 1]
	var out: String = ""
	var names: Array = t["plain_names" if way == "" else "names"]
	var from: int = rng.range_i(0, 3)
	for i: int in 8:                     # no two of the same name, as long as there is another
		out = str(names[(from + i) % names.size()]).format({"way": word, "arm": t["arms"][m.weapon["kind"]][(from + i) / names.size() % 2], "founder": m.given_name(), "place": s.base_name if s.base_name != "" else HomeDimension.place(s)})
		if not all(s).values().any(func(r: Dictionary) -> bool: return r["name"] == out):
			return out
	return "%s %d" % [out, all(s).size() + 1]


# ------------------------------------------------------------------ every day

## Whoever belongs to one comes a little closer to how its founder fought, and one nobody belongs to any more is over.
static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:         # whoever showed them is gone, or they have taken up something else
		if not h.forming.is_empty() and (_knowing(s, h.forming["form"]) == 0 or Forms.part(h.forming["form"], 1) != str(h.weapon["kind"])):
			h.forming = {}
	if not Habits.on():
		return
	practice(s)
	if (s.evolve.get("schools", {}) as Dictionary).is_empty():
		return
	for id: String in all(s):
		var r: Dictionary = all(s)[id]
		var here: Array[HeroData] = people(s, id)
		if int(r["over"]) > 0:
			r["over"] = 0 if not here.is_empty() else r["over"]      # one of them has come back
			continue
		if here.is_empty():
			r["over"] = s.clock.day()
			s.say(_say("lost", {"form": Forms.called(r["forms"][0]), "school": r["name"], "days": maxi(1, s.clock.day() - int(r["day"]))}), "bad")
			Origins.went(s, id)
			continue
		for h: HeroData in here:
			if h.hero_id != r["founder_id"] and not Masters.away(s, h):
				_drift(s, h, r)


static func _drift(s: GameSession, h: HeroData, r: Dictionary) -> void:
	for sort: String in r["ways"]:
		for way: String in r["ways"][sort]:
			var goal: float = float(r["ways"][sort][way]) * rule("share")
			if Habits.fits(h, way) and Custom._open(h, sort, way, goal):
				Custom._nudge(s, h, sort, way, goal, rule("drift"), {"school": r["name"]})
				return                   # one thing a day


# ------------------------------------------------------------------ to be read

## For the Archive, those that still are first: [{name, line, forms: [{name, text}], over}].
static func pages(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in s.evolve.get("schools", {}):
		var r: Dictionary = s.evolve["schools"][id]
		var who: Array = people(s, id).map(func(h: HeroData) -> String: return h.given_name())
		var line: String = "%s began it on Day %d%s." % [r["founder"], int(r["day"]), ", out of %s" % s.evolve["schools"][r["from"]]["name"] if r["from"] != "" else ""]
		line += " Over since Day %d." % int(r["over"]) if int(r["over"]) > 0 else " Known by %s." % Drill.listed(who) if not who.is_empty() else ""
		var ways: Array[String] = []
		for sort: String in r["ways"]:
			for way: String in r["ways"][sort]:
				ways.append("against %s %s" % [Habits.sort_text(sort), "one " + Habits.way_text(way, float(r["ways"][sort][way]))])
		out.append({"name": r["name"], "line": line, "weapon": r["weapon"], "over": int(r["over"]), "tale": str((r.get("tale", {}) as Dictionary).get("line", "")), "style": "How it is done there: %s." % "; ".join(ways) if not ways.is_empty() else "",
			"forms": (r["forms"] as Array).map(func(f: String) -> Dictionary: return {"name": Forms.called(f), "text": Forms.text(f)})})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["over"] > 0) < int(b["over"] > 0) or (a["over"] > 0) == (b["over"] > 0) and a["name"] < b["name"])
	return out


## For the dossier: where a technique comes from.
static func whence(s: GameSession, h: HeroData, form: String) -> String:
	var school: String = of(s, form)
	var from: String = str(Origins.table()["text"]["found"]) if (h.handed.get(form, {}) as Dictionary).get("found", false) else str(Forms.table()["text"]["from"]) % h.handed[form]["from"] if h.handed.has(form) else str(Forms.table()["text"]["own"])
	var tale: String = Origins.told(s, h, form)
	return from + (" %s." % s.evolve["schools"][school]["name"] if school != "" else "") + (" " + tale if tale != "" else "")


static func learning(h: HeroData) -> String:
	return "" if h.forming.is_empty() else _say("learning", {"who": h.given_name(), "form": Forms.called(h.forming["form"]), "from": h.forming["from"]}) % [int(h.forming["hours"]), int(rule("hours"))]


# ------------------------------------------------------------------ safe to load

static func sound(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in Habits._dict(d):
		var r: Dictionary = Habits._dict(d[id])
		if not (id is String and r.get("name") is String and r.get("founder") is String and r.get("founder_id") is String and r.get("from") is String and r.get("forms") is Array \
				and r.get("weapon") is String and (Forms.table()["arms"] as Dictionary).has(r["weapon"]) and ["day", "taught", "over"].all(func(k: String) -> bool: return Habits._number(r.get(k)))):
			continue
		var forms: Array = (r["forms"] as Array).filter(func(f: Variant) -> bool: return f is String and Forms.sound(f))
		if forms.is_empty():
			continue
		var ways: Dictionary = {}
		for sort: Variant in Habits._dict(r.get("ways")):
			for way: Variant in Habits._dict(r["ways"][sort]):
				if sort is String and way is String and Habits._key("%s/%s" % [sort, way]) and Habits._number(r["ways"][sort][way]):
					(ways.get_or_add(sort, {}) as Dictionary)[way] = Ways.clamped(way, float(r["ways"][sort][way]))
		out[id] = {"name": r["name"], "weapon": r["weapon"], "forms": forms, "founder": r["founder"], "founder_id": r["founder_id"], "day": int(r["day"]),
			"from": r["from"], "ways": ways, "taught": int(r["taught"]), "over": int(r["over"])}
		var tale: Dictionary = Origins.sound_tale(r.get("tale"))
		if not tale.is_empty():
			out[id]["tale"] = tale
	for id: String in out:
		if out[id]["from"] != "" and not out.has(out[id]["from"]):
			out[id]["from"] = ""
	return out


static func forming(d: Variant) -> Dictionary:
	var r: Dictionary = Habits._dict(d)
	return {"form": r["form"], "from": r["from"], "from_id": r["from_id"], "hours": clampi(int(r["hours"]), 0, 100)} \
		if r.get("form") is String and Forms.sound(r["form"]) and r.get("from") is String and r.get("from_id") is String and Habits._number(r.get("hours")) else {}
