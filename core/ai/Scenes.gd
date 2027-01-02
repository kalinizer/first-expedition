class_name Scenes extends RefCounted
## Small moments at home: two or three people, a place, a few lines, and sometimes a second part days later. They are about the people who
## are there, so each says whom it needs, and a story somebody was part of breaks off when they die, and that is said too.
## Written in data/scenes.json. At most a few a day. They cost nobody work, and what they change is small: a little calm, a little company.
##
## GameSession.hearth["scenes"], all of it optional:
##   now    {k: scene, hour, who: [ids], d: who it remembers}       on: the day the last one began, n: how many that day
##   had    {scene: day it was last seen}
##   due    [{k, day, who: [ids], names: [..], gone: what is said if one of them is not there any more}]
##   left   [{thing, at, until: day}]
##   book   [[day, hour, scene, [names], dead, floor]]              what was, to be read again

const NIGHT: Array[String] = ["Rest"]


static func table() -> Dictionary:
	return Tables.table("scenes")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func row(key: String) -> Dictionary:
	return (table()["scenes"] as Dictionary).get(key, {})


static func _all(s: GameSession) -> Dictionary:
	return s.hearth.get("scenes", {})


static func hour(s: GameSession) -> void:
	var t: int = s.clock.hour_of_day()
	if t == 18:
		_broken_off(s)
	if s.clock.day() < int(rule("first_day")) or s.heroes.size() < 2:
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "SCENE", s.clock.hours)
	var go: bool = rng.chance(rule("chance"))
	var of: Dictionary = _all(s)
	var waits: Array = (of.get("due", []) as Array).filter(func(d: Dictionary) -> bool: return int(d["day"]) <= s.clock.day() and _in_time(row(d["k"]), t))
	go = go and (int(of.get("on", 0)) != s.clock.day() or int(of["n"]) < int(rule("a_day")))
	if not go and waits.is_empty():
		return
	var busy: Dictionary = Hearth.seen(s)
	var free: Array[HeroData] = []
	var eating: Array[HeroData] = []               # they stay where they sit, and can be in what happens at a table
	for h: HeroData in s.heroes:
		if busy.has(h.hero_id):
			continue
		if Hearth.at_leisure(s, h):
			free.append(h)
			eating.append(h)
		elif Supper.at_table(s, h) and Visits._can(s, h) and int(s.mourning.get(h.hero_id, 0)) <= 0:
			eating.append(h)
	for d: Dictionary in waits:                    # what has begun goes on before anything new begins
		if (d["who"] as Array).all(func(id: String) -> bool: return (eating if row(d["k"])["at"] == "table" else free).has(s.hero(id))) and _true(s, row(d["k"])):
			(of["due"] as Array).erase(d)
			_play(s, d["k"], d["who"], rng)
			return
	if not go:
		return
	for k: String in rng.shuffled((table()["scenes"] as Dictionary).keys()):
		var r: Dictionary = row(k)
		if r.has("step") or not _in_time(r, t) or not _rested(s, k, r) or not _true(s, r):
			continue
		var who: Array = cast(s, r, eating if r["at"] == "table" else free, rng)
		if not who.is_empty():
			_play(s, k, who, rng)
			return


## Over midnight when it begins later than it ends.
static func _in_time(r: Dictionary, t: int) -> bool:
	var a: int = int(r["from"])
	var b: int = int(r["to"])
	return t >= a and t < b if a < b else t >= a or t < b


static func _rested(s: GameSession, k: String, r: Dictionary) -> bool:
	var of: Dictionary = _all(s)
	if (of.get("due", []) as Array).any(func(d: Dictionary) -> bool: return d["k"] == (r.get("then", [""]) as Array)[0]):
		return false
	var had: Dictionary = of.get("had", {})
	return not had.has(k) or (not r.has("once") and s.clock.day() - int(had[k]) >= int(r.get("again", rule("again"))))


## What the day has to be like.
static func _true(s: GameSession, r: Dictionary) -> bool:
	for w: String in r.get("when", []):
		var sky: Dictionary = SkyOver.over(s)
		var since: int = s.clock.day() - int(s.memorial.fallen[-1]["day"]) if not s.memorial.fallen.is_empty() else 9999
		var ok: bool = true
		match w:
			"rain":
				ok = float(sky["rain"]) > 0.25
			"snow":
				ok = float(sky["snow"]) > 0.4
			"winter":
				ok = float(sky["snow"]) > 0.05
			"clear":
				ok = float(sky["rain"]) < 0.05 and float(sky["snow"]) < 0.05
			"dead":
				ok = since > 2 and since < 9999
			"fresh":
				ok = since <= 2
			"boss":
				ok = s.raid == null and BossWays.is_boss(s.floors_cleared + 1)
			"out":
				ok = s.raid != null
			"home":
				ok = s.raid == null and since > 3
			"quiet":
				ok = s.raid == null and since > 7
		if not ok:
			return false
	return true


## Who it is about, in the order of the letters, or [].
static func cast(s: GameSession, r: Dictionary, free: Array[HeroData], rng: DeterministicStream) -> Array:
	var wants: Array = r["who"]
	if free.size() < wants.size():
		return []
	var pool: Array = rng.shuffled(free)
	var pair: String = str(r.get("pair", ""))
	for a: HeroData in pool:
		if not fits(s, a, str(wants[0]), null):
			continue
		var out: Array = [a]
		for i: int in range(1, wants.size()):
			for h: HeroData in pool:
				if out.has(h) or not fits(s, h, str(wants[i]), a):
					continue
				if i == 1 and (pair == "friend" and not s.bonds.bonded_partners(a.hero_id).has(h.hero_id) or pair == "feud" and not s.bonds.feuding(a.hero_id, h.hero_id)):
					continue
				if i == 1 and pair == "" and r.has("warm") and s.bonds.feuding(a.hero_id, h.hero_id):
					continue                       # two who cannot stand each other do not do each other a kindness in passing
				out.append(h)
				break
			if out.size() <= i:
				break
		if out.size() == wants.size():
			return out.map(func(h: HeroData) -> String: return h.hero_id)
	return []


## One row of conditions, all of which have to hold. "first" is whoever a is.
static func fits(s: GameSession, h: HeroData, wants: String, first: HeroData) -> bool:
	for w: String in wants.split(" ", false):
		var turned: bool = w.begins_with("!")
		var ok: bool = false
		match w.trim_prefix("!"):
			"new":
				ok = h.arrived_day > 0 and s.clock.day() - h.arrived_day <= 3
			"old":
				ok = s.clock.day() - h.arrived_day >= 12
			"been":
				ok = h.expeditions > 0
			"hurt":
				ok = not h.persistent_injuries.is_empty()
			"arm":
				ok = h.persistent_injuries.any(func(i: String) -> bool: return Wounds.part_of(i).begins_with("arm"))
			"tired":
				ok = h.fatigue > 45.0
			"tense":
				ok = h.stress > 35.0
			"night":
				ok = NIGHT.has(h.activity)
			"big":
				ok = h.strength >= _middle(s)
			"small":
				ok = h.strength < _middle(s)
			"feud":
				ok = first != null and s.bonds.feuding(first.hero_id, h.hero_id)
			_:
				w = w.trim_prefix("!")
				assert(w.begins_with("t:") or w.begins_with("p:"), "Unknown condition in scenes.json: " + w)
				if w.begins_with("p:"):
					ok = w.substr(2).split("|").has(Peoples.raised(s.root, s.one_world, h))
				else:
					ok = Array(w.substr(2).replace("_", " ").split("|")).any(func(t: String) -> bool: return h.has_trait(t))
		if ok == turned:
			return false
	return true


static func _middle(s: GameSession) -> float:
	var all: Array = s.heroes.map(func(h: HeroData) -> float: return h.strength)
	all.sort()
	return float(all[all.size() / 2])


static func _play(s: GameSession, k: String, who: Array, rng: DeterministicStream) -> void:
	var of: Dictionary = s.hearth.get_or_add("scenes", {})
	var r: Dictionary = row(k)
	var day: int = s.clock.day()
	var dead: String = ""
	if not s.memorial.fallen.is_empty():
		dead = MemorialArchive.called(s.memorial.fallen[-1 - rng.range_i(0, mini(4, s.memorial.fallen.size()) - 1)] if not (r.get("when", []) as Array).has("fresh") else s.memorial.fallen[-1])
	of["n"] = int(of["n"]) + 1 if int(of.get("on", 0)) == day else 1
	of["on"] = day
	of["now"] = {"k": k, "hour": s.clock.hours, "who": who, "d": dead}
	(of.get_or_add("had", {}) as Dictionary)[k] = day
	var names: Array = who.map(func(id: String) -> String: return s.hero(id).given_name())
	var book: Array = of.get_or_add("book", [])
	book.append([day, s.clock.hour_of_day(), k, names, dead, s.floors_cleared] + ([_counting(s, who)] if k == "counts" else []))
	while book.size() > int(rule("book")):
		book.pop_front()
	if r.has("then"):
		(of.get_or_add("due", []) as Array).append({"k": r["then"][0], "day": day + rng.range_i(int(r["then"][1]), int(r["then"][2])), "who": who, "names": names, "gone": r.get("gone", "")})
	if r.has("stays"):
		var left: Array = of.get_or_add("left", []).filter(func(l: Dictionary) -> bool: return int(l["until"]) >= day and not (l["at"] == r["at"] and l["thing"] == r["thing"]))
		left.append({"thing": r["thing"], "at": r["at"], "until": day + int(r["stays"])})
		of["left"] = left.slice(-int(rule("things")))
	if r.has("leaves"):
		_leaves(s, r["leaves"], who)
	if r.has("does"):
		Customs.after(s, r["does"], who, dead)
		Lasting.after(s, r["does"], who, rng)
	if r.has("log"):
		s.say(filled(r["log"], names, dead, s.floors_cleared), "plain", true)
	for id: String in who:
		s.hero(id).add_stress(float(r["sad"]) if r.has("sad") else 0.0 if r.has("cold") else -rule("calm"))
	if who.size() > 1:
		var a: HeroData = s.hero(who[0])
		var b: HeroData = s.hero(who[1])
		if r.has("settles"):
			s.bonds.settle(a.hero_id, b.hero_id)
		if r.has("warm"):
			s.bonds.spend_time(a, b, float(r["warm"]))
		elif r.has("cold"):
			s.bonds.resent(a, b, float(r["cold"]))


## What it is good or bad for, in small: {rations, scrap, a, b, c: {stress, fatigue, loyalty}, treats: a letter, foresees}.
static func _leaves(s: GameSession, l: Dictionary, who: Array) -> void:
	s.citadel.rations = maxf(0.0, s.citadel.rations + float(l.get("rations", 0.0)))
	s.citadel.scrap = maxi(0, s.citadel.scrap + int(l.get("scrap", 0)))
	for i: int in who.size():
		var h: HeroData = s.hero(who[i])
		var of: Dictionary = l.get("abcd"[i], {})
		h.add_stress(float(of.get("stress", 0.0)))
		h.add_fatigue(float(of.get("fatigue", 0.0)))
		h.add_loyalty(float(of.get("loyalty", 0.0)))
		if of.has("learns"):
			h.gain_xp(int(of["learns"]))
		if l.get("treats", "") == "abcd"[i]:                # a friend has told the healer
			for w: Dictionary in s.wounds_of(h):
				h.injury_care[w["id"]] = true
	if l.has("knows"):                                     # a seam says what its owner does not
		s.hero(who["abcd".find(str(l["knows"]))]).trait_known = true
	if l.has("swaps"):
		_swaps(s, s.hero(who[0]), s.hero(who[1]), l["swaps"])
	if l.get("foresees", false):                            # three opinions, and two of them were right: whoever hides up there is expected
		s.hearth["council"] = s.floors_cleared + 1


## Two friends wear what belongs to the other, and then their own again. What a blow meets goes with it. Without armour it is gloves, and a word.
static func _swaps(s: GameSession, a: HeroData, b: HeroData, over: bool) -> void:
	var of: Dictionary = s.hearth.get_or_add("swapped", {})
	var key: String = a.hero_id + " " + b.hero_id
	if over:
		of[key] = not a.armour.is_empty() and not b.armour.is_empty()
	elif not of.has(key) or not bool(of[key]) or str(a.armour.get("of", "")) != b.hero_id or str(b.armour.get("of", "")) != a.hero_id:
		of.erase(key)
		return                                          # one of them wears something new by now: nothing to give back
	else:
		of.erase(key)
	if over and not bool(of[key]):
		return
	var mine: Dictionary = a.armour
	a.armour = b.armour
	b.armour = mine
	for h: HeroData in [a, b]:
		if over:
			h.armour["of"] = (b if h == a else a).hero_id
		else:
			h.armour.erase("of")
		h.visual["body"] = "body_" + str(Tables.table("heroes")["armours"][h.armour["kind"]]["body"])


## How they count at home, for a scene with {ca} and {cb}: of the one who speaks second, and of the third.
static func _counting(s: GameSession, who: Array) -> Dictionary:
	var out: Dictionary = {}
	for i: int in mini(2, maxi(0, who.size() - 1)):
		var h: HeroData = s.hero(who[i + 1])
		if h != null:
			out["c" + "ab"[i]] = str(Peoples.table()["peoples"][Peoples.raised(s.root, s.one_world, h)].get("counts", "on the fingers"))
	if out.has("cb") and out["ca"] == out["cb"]:
		out["cb"] = "on both hands at once"
	return out


## Somebody was in the middle of something. It is said once, in the evening.
static func _broken_off(s: GameSession) -> void:
	var of: Dictionary = _all(s)
	for d: Dictionary in (of.get("due", []) as Array).duplicate():
		var gone: int = -1
		for i: int in (d["who"] as Array).size():
			if s.hero(d["who"][i]) == null:
				gone = i
				break
		if gone < 0:
			continue
		(of["due"] as Array).erase(d)
		var other: int = 1 if gone == 0 else 0
		if d["gone"] != "" and not s.memorial.of(d["who"][gone]).is_empty() and (not str(d["gone"]).contains("{y}") or other < (d["who"] as Array).size() and s.hero(d["who"][other]) != null):
			s.say(str(d["gone"]).format({"x": d["names"][gone], "y": d["names"][other] if other < (d["names"] as Array).size() else ""}))


static func filled(text: String, names: Array, dead: String, floor_num: int) -> String:
	var v: Dictionary = {"d": dead, "f": floor_num}
	for i: int in mini(names.size(), 3):
		v["abc"[i]] = names[i]
	return text.format(v)


static func _counted(text: String, ways: Dictionary) -> String:
	return text.replace("{ca}", str(ways.get("ca", "from the little finger"))).replace("{cb}", str(ways.get("cb", "from the thumb")))


## What goes on this hour, or {}.
static func now(s: GameSession) -> Dictionary:
	var n: Dictionary = _all(s).get("now", {})
	return n if int(n.get("hour", -1)) == s.clock.hours and not row(n["k"]).is_empty() else {}


static func add_seen(s: GameSession, put_in: Callable) -> void:
	var n: Dictionary = now(s)
	if n.is_empty():
		return
	var r: Dictionary = row(n["k"])
	var names: Array = (n["who"] as Array).map(func(id: String) -> String: return Deeds.name_of(s, id))
	for i: int in names.size():
		put_in.call(n["who"][i], {"at": "scene", "n": i, "do": filled(r["do"][0], names, n["d"], s.floors_cleared), "why": filled(r["do"][1], names, n["d"], s.floors_cleared),
			"with": n["who"][1 - i] if i < 2 and names.size() > 1 else "", "what": "scene", "where": r["at"], "pose": r.get("pose", "") if i == 0 else "", "of": names.size()})


static func spoken(s: GameSession) -> Array:
	var n: Dictionary = now(s)
	if n.is_empty():
		return []
	var names: Array = (n["who"] as Array).map(func(id: String) -> String: return Deeds.name_of(s, id))
	var ways: Dictionary = _counting(s, n["who"]) if n["k"] == "counts" else {}
	return (row(n["k"])["says"] as Array).map(func(l: Array) -> Dictionary: return {"who": n["who"][int(l[0])], "text": filled(_counted(l[1], ways), names, n["d"], s.floors_cleared)})


## What lies about: [{thing, at}], with what this hour is about first.
static func things(s: GameSession) -> Array:
	var out: Array = []
	var n: Dictionary = now(s)
	if not n.is_empty() and row(n["k"]).has("thing"):
		out.append({"thing": row(n["k"])["thing"], "at": row(n["k"])["at"]})
	for l: Dictionary in _all(s).get("left", []):
		if int(l["until"]) >= s.clock.day() and not out.any(func(o: Dictionary) -> bool: return o["at"] == l["at"]):
			out.append(l)
	if Lasting.lamp(s) and not out.any(func(o: Dictionary) -> bool: return o["at"] == "gate"):
		out.append({"thing": "candle", "at": "gate"})
	return out


## The house book, newest day first: [{day, name: what the day is called, lines: [{hour, text, says: [{who, text}]}]}]
static func book(s: GameSession) -> Array:
	var out: Array = []
	var all: Array = (_all(s).get("book", []) as Array).duplicate()
	all.reverse()
	for b: Array in all:
		var r: Dictionary = row(b[2])
		if r.is_empty():
			continue                               # a scene that has been taken out since
		if out.is_empty() or int(out[-1]["day"]) != int(b[0]):
			out.append({"day": int(b[0]), "name": "", "lines": []})
		var says: Array = (r["says"] as Array).map(func(l: Array) -> Dictionary: return {"who": b[3][int(l[0])], "text": filled(_counted(l[1], b[6] if b.size() > 6 else {}), b[3], b[4], int(b[5]))})
		(out[-1]["lines"] as Array).push_front({"hour": int(b[1]), "text": filled(str(r.get("log", r["do"][0])), b[3], b[4], int(b[5])), "says": says})
		if r.has("name"):                             # the first thing of a day gives it its name
			out[-1]["name"] = str(r["name"])
	return out
