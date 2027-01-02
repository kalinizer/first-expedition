class_name Hearth extends RefCounted
## A home that lives: who sits at the fire in the evening and what they do there, who ends up under which roof when it rains, who
## shovels the snow, who keeps watch, who gets the bath after a bad floor, who is up before the light and who has to be fetched, and
## the feast after every tenth floor. It hangs on top of what LobbyLife decided: whoever works, hurts or mourns is left alone.
## Words and numbers in data/hearth.json. What they gain by it is small: a little company, a little less weight.
##
## GameSession.hearth, all of it optional:
##   night    {kind "dice"|"music"|"song"|"bath", day, who: [ids], lines: [{who, text}], floor}   what the fire is for this evening
##   owes     {"debtor>lender": turns}              names {id: given name}, for when one of them is gone
##   music    {id, name, thing, hours, tune: [id, name]}      left {thing, tune, day}: the instrument without its owner
##   song     {deed, floor, by, lines: [text]}
##   roofs    [[a, b]]  a pair keeps its roof. When one is gone the other stands there alone
##   rain     {hour, who: {id: roof}}     snow {day, id, what, with}     sorry [{id, day, kind, floor, with}]
##   watch    {day, who: [a, b], lines}   stood {id: day of their last watch}
##   bath     {floor, day, who: [ids]}    feast {floor, day, names, reader}     feasted: the day of the last one
##   dawn     {day, early: [ids], late: [[sleeper, fetcher]]}

const LEISURE: Array[String] = ["Talk", "Own", "Stroll", "Brood", "Lounge", "Rest", "Help", "Petition"]


static func table() -> Dictionary:
	return Tables.table("hearth")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func _rng(s: GameSession, n: int) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "HEARTH", s.clock.hours * 16 + n)


static func _name(s: GameSession, id: String) -> String:
	return Deeds.name_of(s, id)


## Somebody at home with nothing better to do.
static func at_leisure(s: GameSession, h: HeroData) -> bool:
	return h != null and LEISURE.has(h.activity) and Visits._can(s, h) and not Supper.at_table(s, h) and int(s.mourning.get(h.hero_id, 0)) <= 0


static func idle(s: GameSession) -> Array[HeroData]:
	var out: Array[HeroData] = []
	for h: HeroData in s.heroes:
		if at_leisure(s, h):
			out.append(h)
	return out


# ------------------------------------------------------------------ the hours

static func hour(s: GameSession) -> void:
	if s.heroes.is_empty():
		return
	_rain(s)
	Lasting.hour(s)
	match s.clock.hour_of_day():
		5:
			_dawn(s)
		7:
			_snow(s)
		18:
			_feast(s)
		20:
			_evening(s)
		21:
			_evening_ends(s)
		22:
			_watch(s)
	if s.clock.hour_of_day() == DilationClock.DAWN_HOUR:
		_who_is_gone(s)


## What people are seen to do now: id -> {at, n: which place there, do, why, with}. at: "fire", "play", "roof", "snow", "watch", "bath", "bed", "fetch".
static func seen(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	var t: int = s.clock.hour_of_day()
	var day: int = s.clock.day()
	var words: Dictionary = table()["do"]
	var put: Callable = func(id: String, at: String, n: int, what: String, fill: Dictionary = {}, with: String = "") -> void:
		var h: HeroData = s.hero(id)
		if h == null or out.has(id) or not Visits._can(s, h):
			return
		out[id] = {"at": at, "n": n, "do": str(words[what][0]).format(fill), "why": str(words[what][1]).format(fill), "with": with, "what": what}
	var night: Dictionary = s.hearth.get("night", {})
	if t >= int(rule("from")) and t <= int(rule("to")) and int(night.get("day", 0)) == day:
		var n: int = 0
		for id: String in night["who"]:
			if s.hero(id) == null or not LEISURE.has(s.hero(id).activity):
				continue
			var what: String = "listen"
			if night["kind"] == "dice" and n < int(night["players"]):
				what = "dice"
			elif night["kind"] == "song" and n == 0:
				what = "sing"
			elif night["kind"] == "music" and n == 0:
				what = "play_well" if skill(s) >= rule("good") else "play"
			put.call(id, "play" if what.begins_with("play") else "fire", n, what, {"thing": (s.hearth.get("music", {}) as Dictionary).get("thing", ""), "floor": night.get("floor", 0)})
			n += 1
	var bath: Dictionary = s.hearth.get("bath", {})
	if not bath.is_empty() and int(bath["day"]) == day and t >= 20 and t - 20 < (bath["who"] as Array).size():
		out.erase(bath["who"][t - 20])
		put.call(bath["who"][t - 20], "bath", 0, "bath", {"floor": bath["floor"]})
	var rain: Dictionary = s.hearth.get("rain", {})
	if int(rain.get("hour", -1)) == s.clock.hours:
		for id: String in rain["who"]:
			var n: int = int(rain["who"][id])
			var two: Array = s.hearth["roofs"][n]
			var other: String = two[1] if two[0] == id else two[0]
			put.call(id, "roof", n * 2 + int(two[1] == id), "roof" if (rain["who"] as Dictionary).has(other) else "roof_alone" if s.hero(other) == null else "roof", {"b": _name(s, other)}, other)
	var snow: Dictionary = s.hearth.get("snow", {})
	if int(snow.get("day", 0)) == day and t >= 7 and t <= 8 and snow["id"] != "":
		put.call(snow["id"], "snow", 0, "snow", {"what": _sorry_words(s, snow)})
	var watch: Dictionary = s.hearth.get("watch", {})
	if LobbyLife.night(t) and not watch.is_empty() and s.clock.hours - int(watch["from"]) < 8:
		for i: int in 2:
			put.call(watch["who"][i], "watch", i, "watch", {"b": _name(s, watch["who"][1 - i])}, watch["who"][1 - i])
	var dawn: Dictionary = s.hearth.get("dawn", {})
	if int(dawn.get("day", 0)) == day:
		if t == 5:
			for i: int in (dawn["early"] as Array).size():
				put.call(dawn["early"][i], "fire", i, "early")
		if t == 7:
			for two: Array in dawn["late"]:
				if s.hero(two[0]) != null and s.hero(two[1]) != null and not out.has(two[0]) and not out.has(two[1]):
					put.call(two[0], "bed", 0, "late", {"b": _name(s, two[1])}, two[1])
					put.call(two[1], "fetch", 0, "fetch", {"b": _name(s, two[0])}, two[0])
	var more: Callable = func(id: String, row: Dictionary) -> void:
		if s.hero(id) != null and not out.has(id) and Visits._can(s, s.hero(id)):
			out[id] = row
	Household.add_seen(s, more)
	Week.add_seen(s, more)
	SmallWorks.add_seen(s, more)
	Scenes.add_seen(s, more)
	Lasting.add_seen(s, more)
	return out


## For their page, or {}.
static func page(s: GameSession, h: HeroData) -> Dictionary:
	return seen(s).get(h.hero_id, {})


## What is said where somebody is: lines one after the other, {who, text}. The base shows one every few seconds.
static func spoken(s: GameSession, here: Dictionary) -> Array:
	var night: Dictionary = s.hearth.get("night", {})
	var t: int = s.clock.hour_of_day()
	var scene: Array = Scenes.spoken(s)            # said one after the other, with nothing in between
	if not scene.is_empty() and here.has(scene[0]["who"]) and here[scene[0]["who"]]["what"] == "scene":
		return scene
	if LobbyLife.night(t):
		return (s.hearth.get("watch", {}) as Dictionary).get("lines", [])
	var out: Array = Regard.spoken(s).duplicate()
	if t >= int(rule("from")) and t <= int(rule("to")) and int(night.get("day", 0)) == s.clock.day():
		out.append_array(night["lines"])
	if t == 18 and int((s.hearth.get("feast", {}) as Dictionary).get("day", 0)) == s.clock.day():
		out.append_array(s.hearth["feast"]["lines"])
	for id: String in here:
		var kind: String = here[id]["what"]
		if kind == "stall":
			out.append({"who": id, "text": Week.says(s, id)})
		if kind == "odd":
			out.append({"who": id, "text": Household.odd_says(id, here[id]["kind"], s.clock.hours)})
		var from: Dictionary = {"roof": table()["roof"]["over"], "roof_alone": table()["roof"]["alone"], "bath": table()["bath"]["over"], "late": table()["late"]["over"],
			"fetch": table()["late"]["fetch"], "early": table()["early"]["over"]}
		if from.has(kind):
			out.append({"who": id, "text": from[kind][posmod(DeterministicStream.hash_text(id) + s.clock.hours, (from[kind] as Array).size())]})
	return out


# ------------------------------------------------------------------ the evening

static func _evening(s: GameSession) -> void:
	s.hearth.erase("night")
	var rng: DeterministicStream = _rng(s, 1)
	_bath_ready(s, rng)
	var wet: Dictionary = SkyOver.over(s)
	if float(wet["rain"]) > rule("rain") or float(wet["snow"]) > 0.6:
		return
	var here: Array[HeroData] = idle(s)
	if here.size() < 2:
		return
	_finds_music(s, here, rng)
	var who: Array = rng.shuffled(here).slice(0, int(rule("most"))).map(func(h: HeroData) -> String: return h.hero_id)
	var night: Dictionary = {"kind": "dice", "day": s.clock.day(), "who": who, "lines": [], "players": 0, "floor": 0}
	var roll: float = rng.randf01()
	var song: Dictionary = _song(s, here, rng) if roll < 0.33 else {}
	var player: HeroData = s.hero(str((s.hearth.get("music", {}) as Dictionary).get("id", "")))
	if not song.is_empty():
		night["kind"] = "song"
		night["floor"] = song["floor"]
		_first(who, song["by"])
		for line: String in song["lines"]:
			(night["lines"] as Array).append({"who": song["by"], "text": line})
	elif roll < 0.66 and player != null and at_leisure(s, player):
		night["kind"] = "music"
		_first(who, player.hero_id)
		_practise(s, player, night, rng)
	else:
		_dice(s, night, rng)
	while who.size() > int(rule("most")):
		who.pop_back()
	s.hearth["night"] = night


static func _first(who: Array, id: String) -> void:
	who.erase(id)
	who.push_front(id)


## Company is what it was for.
static func _evening_ends(s: GameSession) -> void:
	var night: Dictionary = s.hearth.get("night", {})
	if int(night.get("day", 0)) != s.clock.day():
		return
	var there: Array = (night["who"] as Array).filter(func(id: String) -> bool: return s.hero(id) != null)
	for i: int in there.size():
		var h: HeroData = s.hero(there[i])
		h.add_stress(1.0 if night["kind"] == "music" and i > 0 and skill(s) < 0.2 else -2.0)
		if i > 0 and not s.bonds.feuding(there[0], there[i]):
			s.bonds.spend_time(s.hero(there[0]), h, 1.0)


# --- dice, and who owes whom

static func _dice(s: GameSession, night: Dictionary, rng: DeterministicStream) -> void:
	var who: Array = night["who"]
	night["players"] = mini(int(rule("players")), who.size())
	var best: int = 0
	var worst: int = 0
	var top: float = -1.0
	var least: float = INF
	for i: int in int(night["players"]):
		var h: HeroData = s.hero(who[i])
		var luck: float = rng.randf01() * 100.0 + h.composure * 0.2 + (6.0 if h.has_trait("Patient") else -6.0 if h.has_trait("Reckless") else 0.0)
		if luck > top:
			top = luck
			best = i
		if luck < least:
			least = luck
			worst = i
	var over: Array = rng.shuffled(table()["dice"]["over"])
	for i: int in int(night["players"]):
		(night["lines"] as Array).append({"who": who[i], "text": over[i % over.size()]})
	_owe(s, who[worst], who[best], rng)


static func owed(s: GameSession, debtor: String, lender: String) -> int:
	return int((s.hearth.get("owes", {}) as Dictionary).get(debtor + ">" + lender, 0))


static func _owe(s: GameSession, debtor: String, lender: String, rng: DeterministicStream, at_dice: bool = true) -> void:
	if debtor == lender:
		return
	var d: Dictionary = table()["dice"]
	var owes: Dictionary = s.hearth.get_or_add("owes", {})
	var names: Dictionary = s.hearth.get_or_add("names", {})
	names[debtor] = _name(s, debtor)
	names[lender] = _name(s, lender)
	var words: Dictionary = {"a": names[lender], "b": names[debtor]}
	if owed(s, lender, debtor) > 0:             # what they were owed themselves goes first
		owes[lender + ">" + debtor] = owed(s, lender, debtor) - 1
		if owed(s, lender, debtor) == 0:
			owes.erase(lender + ">" + debtor)
			if at_dice:
				s.say(str(rng.pick(d["even"])).format(words), "plain", true)
			return
	else:
		owes[debtor + ">" + lender] = owed(s, debtor, lender) + 1
		if owed(s, debtor, lender) >= int(rule("settle")):
			s.say(str(rng.pick(d["settled"])).format({"a": names[debtor], "b": names[lender], "n": owed(s, debtor, lender)}), "plain", true)
			owes.erase(debtor + ">" + lender)
			return
	if at_dice:
		s.say(str(rng.pick(d["won"])).format(words), "plain", true)


## At dawn: a debt whose other side is dead is settled the only way there is. An instrument waits by the fire.
static func _who_is_gone(s: GameSession) -> void:
	var owes: Dictionary = s.hearth.get("owes", {})
	for key: String in owes.keys():
		var a: String = key.get_slice(">", 0)
		var b: String = key.get_slice(">", 1)
		if s.hero(a) != null and s.hero(b) != null:
			continue
		if s.hero(a) != null or s.hero(b) != null:
			s.say(str(table()["dice"]["debtor_left" if s.hero(a) != null else "lender_left"][0]).format({"a": s.hearth["names"][a], "b": s.hearth["names"][b], "n": owes[key]}))
		owes.erase(key)
	for id: String in (s.hearth.get("names", {}) as Dictionary).keys():
		if s.hero(id) == null:
			s.hearth["names"].erase(id)
	var m: Dictionary = s.hearth.get("music", {})
	if not m.is_empty() and s.hero(m["id"]) == null:
		s.hearth["left"] = {"thing": m["thing"], "tune": [m["id"], m["full"]], "name": m["name"], "day": s.clock.day()}
		s.hearth.erase("music")
	var sorry: Array = s.hearth.get("sorry", [])
	s.hearth["sorry"] = sorry.filter(func(e: Dictionary) -> bool: return s.hero(e["id"]) != null and s.clock.day() - int(e["day"]) <= int(rule("sorry_days")))


# --- an instrument, and weeks

## 0 to 1: how well the one who plays plays.
static func skill(s: GameSession) -> float:
	return clampf(float((s.hearth.get("music", {}) as Dictionary).get("hours", 0)) / rule("learn"), 0.0, 1.0)


static func _finds_music(s: GameSession, here: Array[HeroData], rng: DeterministicStream) -> void:
	if s.hearth.has("music") or s.clock.day() < int(rule("learn_from")):
		return
	var m: Dictionary = table()["music"]
	if s.hearth.has("left"):                     # whoever missed them most, and not at once
		var was: Dictionary = s.hearth["left"]
		if s.clock.day() - int(was["day"]) < 4:
			return
		var next: HeroData = here[0]
		for h: HeroData in here:
			if h.last_lost == was["name"] or s.memorial.of(was["tune"][0]).get("mourners", []).any(func(o: Dictionary) -> bool: return str(o["id"]) == h.hero_id):
				next = h
				break
		s.hearth["music"] = {"id": next.hero_id, "name": next.given_name(), "full": next.hero_name, "thing": was["thing"], "hours": 2, "tune": was["tune"]}
		s.hearth.erase("left")
		s.say(str(rng.pick(m["takes"])).format({"a": next.given_name(), "thing": was["thing"], "dead": was["name"]}))
		return
	if not rng.chance(0.25):
		return
	var h: HeroData = rng.pick(here)
	s.hearth["music"] = {"id": h.hero_id, "name": h.given_name(), "full": h.hero_name, "thing": rng.pick(m["things"]), "hours": 0, "tune": [h.hero_id, h.hero_name]}
	s.say(str(rng.pick(m["starts"])).format({"a": h.given_name(), "thing": s.hearth["music"]["thing"]}))


static func _practise(s: GameSession, h: HeroData, night: Dictionary, rng: DeterministicStream) -> void:
	var m: Dictionary = s.hearth["music"]
	var was: float = skill(s)
	m["hours"] = int(m["hours"]) + 2
	var words: Dictionary = table()["music"]
	var heard: Array = words["bad" if was < 0.34 else "fair" if was < rule("good") else "good"]
	for id: String in (night["who"] as Array).slice(1, 3):
		(night["lines"] as Array).append({"who": id, "text": rng.pick(heard)})
	if was < rule("good") and skill(s) >= rule("good"):
		var other: bool = m["tune"][0] != h.hero_id
		s.say(str(words["better"][int(other)]).format({"a": h.given_name(), "who": str(m["tune"][1]).get_slice(" ", 0)}), "good")


## The notes of this evening: their tune, as well as they can play it. Wrong notes get fewer, and so do the pauses.
static func melody(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m: Dictionary = s.hearth.get("music", {})
	if m.is_empty():
		return out
	var rng: DeterministicStream = _rng(s, 2)
	var wrong: float = 0.62 * (1.0 - skill(s))
	var late: float = 0.0
	for n: Dictionary in Tune.of(m["tune"][0], m["tune"][1]):
		if rng.chance(wrong):
			n["n"] = clampi(int(n["n"]) + rng.range_i(0, 1) * 2 - 1, 1, Tune.HIGH)
			late += 0.28
		n["at"] = float(n["at"]) * (1.25 + 0.6 * (1.0 - skill(s))) + late
		out.append(n)
	return out


# --- songs about your own floors

## The newest thing worth a song that has none yet, or the one they know. {} when there is nothing.
static func _song(s: GameSession, here: Array[HeroData], rng: DeterministicStream) -> Dictionary:
	var known: Dictionary = s.hearth.get("song", {})
	var best: Dictionary = {}
	var words: Dictionary = table()["song"]
	for d: Dictionary in Deeds.all(s):
		if not words.has(d["kind"]) or int(d["floor"]) <= 0 or (d["who"] as Array).is_empty() or s.clock.day() - int(d["day"]) > int(rule("song_days")) or int(d["id"]) <= int(known.get("deed", 0)):
			continue
		if d["kind"] == "boss" and str(d["by"]) == "" or d["kind"] == "rescue" and (d["to"] as Array).is_empty():
			continue
		if best.is_empty() or int(Deeds.row(d["kind"])["weight"]) >= int(Deeds.row(best["kind"])["weight"]):
			best = d
	if best.is_empty():
		if known.is_empty():
			return {}
		if s.hero(known["by"]) == null or not at_leisure(s, s.hero(known["by"])):        # somebody else knows it by now
			known["by"] = (rng.pick(here) as HeroData).hero_id
		return known
	var singer: HeroData = rng.pick(here)
	for h: HeroData in here:
		if h.has_trait("Storyteller"):
			singer = h
	var fill: Dictionary = Deeds.words(best).merged({"floor": int(best["floor"])})
	var made: Dictionary = {"deed": int(best["id"]), "floor": int(best["floor"]), "by": singer.hero_id, "lines": (words[best["kind"]] as Array).map(func(l: String) -> String:
		var line: String = l.format(fill)
		return line.left(1).to_upper() + line.substr(1))}
	s.hearth["song"] = made
	s.say(str(rng.pick(words["new"])).format({"a": singer.given_name(), "floor": made["floor"]}), "plain", true)
	return made


# ------------------------------------------------------------------ rain and snow

static func _rain(s: GameSession) -> void:
	var t: int = s.clock.hour_of_day()
	if t < 7 or t > 21 or float(SkyOver.over(s)["rain"]) <= rule("rain"):
		s.hearth.erase("rain")
		return
	var roofs: Array = s.hearth.get_or_add("roofs", [])
	var who: Dictionary = {}
	var loose: Array[HeroData] = []
	for h: HeroData in idle(s):
		var at: int = -1
		for i: int in roofs.size():
			if (roofs[i] as Array).has(h.hero_id):
				at = i
		if at >= 0:
			who[h.hero_id] = at
		else:
			loose.append(h)
	while loose.size() >= 2 and roofs.size() < int(rule("roofs")):
		var a: HeroData = loose.pop_front()
		var b: HeroData = loose[0]
		for o: HeroData in loose:                # a friend if there is one. Nobody shares a roof with somebody they cannot stand
			if s.bonds.bonded_partners(a.hero_id).has(o.hero_id) or s.bonds.feuding(a.hero_id, b.hero_id):
				b = o
		if s.bonds.feuding(a.hero_id, b.hero_id):
			continue
		loose.erase(b)
		who[a.hero_id] = roofs.size()
		who[b.hero_id] = roofs.size()
		roofs.append([a.hero_id, b.hero_id])
		s.say(str(table()["roof"]["first"][0]).format({"a": a.given_name(), "b": b.given_name()}), "plain", true)
	for i: int in range(roofs.size() - 1, -1, -1):          # both gone: the roof is anybody's again
		if s.hero(roofs[i][0]) == null and s.hero(roofs[i][1]) == null:
			roofs.remove_at(i)
			for id: String in who:
				who[id] = int(who[id]) - int(int(who[id]) > i)
	s.hearth["rain"] = {"hour": s.clock.hours, "who": who}
	for two: Array in roofs:
		if who.has(two[0]) and who.has(two[1]):
			s.bonds.spend_time(s.hero(two[0]), s.hero(two[1]), 0.5)


## Somebody has something on their conscience. kind: "ran", "fought" or "refused".
static func sorry(s: GameSession, id: String, kind: String, floor_num: int = 0, with: String = "") -> void:
	var all: Array = s.hearth.get_or_add("sorry", [])
	if not all.any(func(e: Dictionary) -> bool: return e["id"] == id and e["kind"] == kind):
		all.append({"id": id, "day": s.clock.day(), "kind": kind, "floor": floor_num, "with": with})


static func _sorry_words(s: GameSession, e: Dictionary) -> String:
	return str(table()["snow"].get(e.get("kind", ""), "")).format({"floor": e.get("floor", 0), "b": _name(s, str(e.get("with", "")))})


static func _snow(s: GameSession) -> void:
	s.hearth.erase("snow")
	if float(SkyOver.over(s)["snowed"]) < rule("snowed"):
		return
	var rng: DeterministicStream = _rng(s, 3)
	for e: Dictionary in (s.hearth.get("sorry", []) as Array).duplicate():
		var h: HeroData = s.hero(e["id"])
		if h == null or not Visits._can(s, h) or h.fatigue > 85.0:
			continue
		s.hearth["sorry"].erase(e)               # once is enough, and it helps
		s.hearth["snow"] = e.merged({"day": s.clock.day()}, true)
		h.add_stress(-6.0)
		s.say(str(rng.pick(table()["snow"]["say"])).format({"a": h.given_name(), "what": _sorry_words(s, e)}))
		return
	s.hearth["snow"] = {"day": s.clock.day(), "id": ""}
	if s.days_since("snow nobody") >= 7:
		s._note_event({"id": "snow nobody", "subject": ""})
		s.say(str(table()["snow"]["nobody"][0]), "plain", true)


# ------------------------------------------------------------------ nights and mornings

static func _watch(s: GameSession) -> void:
	s.hearth.erase("watch")
	var stood: Dictionary = s.hearth.get_or_add("stood", {})
	for id: String in stood.keys():
		if s.hero(id) == null:
			stood.erase(id)
	var can: Array = s.heroes.filter(func(h: HeroData) -> bool: return Visits._can(s, h) and h.activity == "Rest" and h.fatigue < rule("watch_fatigue") and h.worst_wound() < Wounds.SERIOUS)
	can.sort_custom(func(a: HeroData, b: HeroData) -> bool:
		var x: int = int(stood.get(a.hero_id, 0))
		var y: int = int(stood.get(b.hero_id, 0))
		return x < y if x != y else a.hero_id < b.hero_id)
	if can.size() < 3:                          # somebody has to sleep, too
		return
	var a: HeroData = can[0]
	var b: HeroData = null
	for o: HeroData in can.slice(1):
		if not s.bonds.feuding(a.hero_id, o.hero_id):
			b = o
			break
	if b == null:
		return
	var rng: DeterministicStream = _rng(s, 4)
	var talk: Array = rng.pick(table()["watch"]["talk"])
	var dead: String = ""
	for f: Dictionary in s.memorial.fallen:
		if s.clock.day() - int(f["day"]) < 12 and a.arrived_day <= int(f["day"]) and b.arrived_day <= int(f["day"]):
			dead = str(f["name"]).get_slice(" ", 0)
	if dead != "" and rng.chance(0.5):
		talk = rng.pick(table()["watch"]["dead"])
	var lines: Array = []
	for i: int in talk.size():
		lines.append({"who": [a.hero_id, b.hero_id][i % 2], "text": str(talk[i]).format({"dead": dead})})
	stood[a.hero_id] = s.clock.day()
	stood[b.hero_id] = s.clock.day()
	s.hearth["watch"] = {"from": s.clock.hours, "who": [a.hero_id, b.hero_id], "lines": lines}
	s.bonds.spend_time(a, b, 2.0)


## Early and late are how somebody is made, for good.
static func rises(s: GameSession, h: HeroData) -> int:
	if h.has_trait("Heavy Sleeper") or h.has_trait("Night Owl"):
		return 1
	if h.has_trait("Tireless"):
		return -1
	var roll: float = DeterministicStream.derive(s.root, "HEARTH", DeterministicStream.hash_text("rises " + h.hero_id)).randf01()
	return -1 if roll < rule("early") else 1 if roll > 1.0 - rule("late") else 0


static func _dawn(s: GameSession) -> void:
	var early: Array = []
	var late: Array = []
	var watch: Array = (s.hearth.get("watch", {}) as Dictionary).get("who", [])
	var up: Array[HeroData] = []
	for h: HeroData in s.heroes:
		if Visits._can(s, h) and not watch.has(h.hero_id):
			if rises(s, h) < 0 and early.size() < 3:
				early.append(h.hero_id)
			elif rises(s, h) == 0:
				up.append(h)
	for h: HeroData in s.heroes:
		if late.size() >= 2 or up.is_empty() or rises(s, h) <= 0 or not Visits._can(s, h) or watch.has(h.hero_id):
			continue
		var by: HeroData = up[posmod(s.clock.day() + h.summon_index, up.size())]
		for o: HeroData in up:
			if s.bonds.bonded_partners(h.hero_id).has(o.hero_id):
				by = o
		up.erase(by)
		late.append([h.hero_id, by.hero_id])
	s.hearth["dawn"] = {"day": s.clock.day(), "early": early, "late": late}


# ------------------------------------------------------------------ what a floor leaves behind

## While the raid is still there, before the dead are off the list.
static func after(s: GameSession, r: Dictionary) -> void:
	var here: Array = r["survivors"]
	var floor_num: int = int(r["floor"])
	var low: Array = []
	for u: CombatUnit in s.raid.units:
		if u.hero != null and here.has(u.hero.hero_id):
			low.append([u.lowest, u.hero.hero_id])
	if not (r["dead"] as Array).is_empty():
		for e: Dictionary in r["timeline"]:
			if e["kind"] == "panic" and here.has(e["hero"]):
				sorry(s, e["hero"], "ran", floor_num)
	low.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	if not low.is_empty() and (not (r["dead"] as Array).is_empty() or float(low[0][0]) < rule("bath_low")):
		s.hearth["bath"] = {"floor": floor_num, "day": s.clock.day() + int(s.clock.hour_of_day() >= 20), "who": low.slice(0, 2).map(func(e: Array) -> String: return e[1])}
	if r["outcome"] == "clear" and floor_num > 0 and floor_num % 10 == 0 and floor_num > int(s.hearth.get("feast_floor", 0)):
		s.hearth["feast_floor"] = floor_num
		s.hearth["feast"] = {"floor": floor_num, "day": s.clock.day() + int(s.clock.hour_of_day() >= 18), "lines": []}


static func _bath_ready(s: GameSession, rng: DeterministicStream) -> void:
	var b: Dictionary = s.hearth.get("bath", {})
	if b.is_empty() or int(b["day"]) != s.clock.day():
		return
	b["who"] = (b["who"] as Array).filter(func(id: String) -> bool: return s.hero(id) != null and Visits._can(s, s.hero(id)))
	if (b["who"] as Array).is_empty():
		s.hearth.erase("bath")
		return
	for id: String in b["who"]:
		var h: HeroData = s.hero(id)
		h.add_stress(-10.0)
		h.fatigue = maxf(0.0, h.fatigue - 15.0)
	s.say(str(rng.pick(table()["bath"]["say"])).format({"a": _name(s, b["who"][0]), "floor": b["floor"]}), "good")


## The names first, all since the last feast, and then the food.
static func _feast(s: GameSession) -> void:
	var f: Dictionary = s.hearth.get("feast", {})
	if f.is_empty() or int(f["day"]) > s.clock.day():
		return
	if int(f["day"]) < s.clock.day() and not (f["lines"] as Array).is_empty():
		s.hearth.erase("feast")
		return
	var there: Array = s.heroes.filter(func(h: HeroData) -> bool: return Supper.comes(s, h))
	if there.is_empty() or s.citadel.rations <= 0.5:
		f["day"] = s.clock.day() + 1
		return
	f["day"] = s.clock.day()
	var reader: HeroData = there[0]
	for h: HeroData in there:
		if h.arrived_day < reader.arrived_day:
			reader = h
	var t: Dictionary = table()["feast"]
	var names: Array = s.memorial.fallen.filter(func(g: Dictionary) -> bool: return int(g["day"]) >= int(s.hearth.get("feasted", 0))).map(
		func(g: Dictionary) -> String: return str(g["name"]))
	for n: String in names:
		(f["lines"] as Array).append({"who": reader.hero_id, "text": str(t["over"]).format({"dead": n})})
	(f["lines"] as Array).append({"who": reader.hero_id, "text": str(t["none_over" if names.is_empty() else "ends"])})
	s.say(str(t["none" if names.is_empty() else "say"]).format({"floor": f["floor"], "a": reader.given_name()}), "good")
	if not names.is_empty():
		s.say(str(t["names"]).format({"names": ", ".join(names)}))
	for h: HeroData in there:
		h.add_stress(-12.0)
		h.add_loyalty(2.0)
		h.fed = maxf(h.fed, 0.8)
	s.hearth["feasted"] = s.clock.day()
