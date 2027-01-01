class_name Village extends RefCounted
## The people round the base: data/village.json. Whoever stops going up founds a house, and others move in with them, more of them the
## better the Master is spoken of. A house is a name and a number. Nobody in it is looked after, posted or fed by the Master.
## Now and then somebody of a house asks to come in. From then on they are a person like any other, and theirs to lose.
## GameSession.village: house -> {name, founder, who, world, folk, day, mourns}. village_last: the day somebody last asked.


static func table() -> Dictionary:
	return Tables.table("village")


static func words(key: String) -> String:
	return str(table()["text"][key])


static func folk(s: GameSession) -> int:
	var out: int = 0
	for id: String in s.village:
		out += int(s.village[id]["folk"])
	return out


## The houses somebody lives in, the oldest first.
static func lived_in(s: GameSession) -> Array:
	return s.village.keys().filter(func(id: String) -> bool: return int(s.village[id]["folk"]) > 0 or s.hero(id) != null)


static func found(s: GameSession, h: HeroData, aloud: bool = true) -> void:
	if s.village.has(h.hero_id) or s.village.size() >= int(table()["houses"]):
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "VILLAGE", h.summon_index)
	var name: String = Before.family_name(h.hero_name)
	var many: int = rng.range_i(int(table()["from"][0]), int(table()["from"][1]))
	s.village[h.hero_id] = {"name": name if name != "" else h.given_name(), "founder": h.hero_id, "who": h.given_name(), "world": h.home_dimension_id, "folk": many, "day": s.clock.day(), "mourns": 0}
	if aloud:
		s.say(words("founded_one" if many == 1 else "founded").format({"who": h.given_name(), "count": many}), "good")


## What is told of the Master, for people who only hear of them: under 0 is bad.
static func standing(s: GameSession) -> float:
	var out: float = 0.0
	for t: Dictionary in Reputation.tales(s):
		out += float(Reputation.table()["tales"][t["id"]]["trust"]) * float(t["size"])
	return out


static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		if Enough.stopped(h) and not Enough.last_time(h):
			found(s, h, false)                      # those who stopped before there was a village
	if s.village.is_empty():
		return
	var t: Dictionary = table()
	var told: float = standing(s)
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "VILLAGE", 100000 + s.clock.day())
	for id: String in s.village:
		var house: Dictionary = s.village[id]
		var most: int = int(t["most"] if s.hero(id) != null else t["alone"])
		var roll: float = rng.randf01()                # drawn for every house, so that one does not change the luck of the next
		var many: int = rng.range_i(1, 2)
		if int(house["folk"]) == 0 and s.hero(id) == null:
			continue
		if told < float(t["bad"]):
			if roll < -told / float(t["told"]) and int(house["folk"]) > 0:
				house["folk"] = maxi(0, int(house["folk"]) - many)
				if int(house["folk"]) == 0 and s.hero(id) == null:
					s.say(words("empty").format(house), "bad")
		elif int(house["folk"]) < most and roll < float(t["grow"]) + told / float(t["told"]):
			house["folk"] = mini(most, int(house["folk"]) + many)
	Household.put(s, "sacks", folk(s) * float(t["food"]))
	s.citadel.gold += roundi(folk(s) * float(t["gold"]))


## Somebody who lived here is gone: up the Tower, on the Pad, out of the gate. Called for everybody.
static func gone(s: GameSession, h: HeroData) -> void:
	if s.village.has(h.hero_id):
		var house: Dictionary = s.village[h.hero_id]
		var left: int = int(house["folk"]) / 3
		house["folk"] = int(house["folk"]) - left
		s.say(words("founder_gone" if left > 0 else "founder_gone_none").format({"name": house["name"], "left": left}), "bad")
	var from: String = str(h.feats.get("of_house", ""))
	if s.village.has(from):
		s.village[from]["mourns"] = s.clock.day() + int(table()["mourn"])
		s.say(words("lost").format(s.village[from]), "bad")


## A morning on which somebody of a house stands at the gate, or {}.
static func asks(s: GameSession) -> Dictionary:
	var day: int = s.clock.day()
	if s.beds_left() < 1 or day - s.village_last < int(table()["step"]):
		return {}
	var fit: Array = s.village.keys().filter(func(id: String) -> bool:
		return int(s.village[id]["folk"]) >= int(table()["enough"]) and day >= int(s.village[id]["mourns"]))
	if fit.is_empty():
		return {}
	var id: String = DeterministicStream.derive(s.root, "VILLAGE", 200000 + day).pick(fit)
	var house: Dictionary = s.village[id]
	s.village_last = day
	var out: Dictionary = CourtyardEvents._event(null, null, {"name": house["name"], "count": house["folk"], "house": id,
		"about": words("with" if s.hero(id) != null else "without").format(house)})
	out["id"] = "village"
	return out


static func answered(s: GameSession, e: Dictionary, asked: Dictionary) -> void:
	if not e.has("village"):
		return
	var id: String = str(asked["values"].get("house", ""))
	if not s.village.has(id):
		return
	var house: Dictionary = s.village[id]
	if e["village"] != "in":
		s.say(words("stay").format(house), "plain")
		return
	house["folk"] = maxi(0, int(house["folk"]) - 1)
	s.come_in(id)


## Makes somebody out of the number: one name with the house, and what they have seen from down there.
static func settle(s: GameSession, h: HeroData, id: String) -> void:
	var house: Dictionary = s.village[id]
	var called: String = "%s %s" % [h.given_name(), house["name"]]
	var key: String = "%s@%d" % [called, h.home_dimension_id]
	if not s.taken_names.has(key):
		h.hero_name = called
		s.taken_names[key] = true
	h.feats["of_house"] = id
	h.remember({"kind": "of_house", "day": s.clock.day(), "what": str(house["name"])})
	if s.hero(id) != null:
		h.add_loyalty(float(table()["loyalty"]))
	s.say(words("in").format({"who": h.given_name(), "name": house["name"]}), "good")


## They and whoever founded the house know each other from its kitchen.
static func tie(s: GameSession, h: HeroData, id: String) -> void:
	if s.hero(id) != null and s.bonds.between(id, h.hero_id).is_empty():
		s.bonds.bind(s.hero(id), h, "bonded", words("tie"), words("tie_text").format({"a": s.hero(id).given_name(), "b": h.given_name()}))


## One line for a page: {title, text}.
static func line(s: GameSession, id: String) -> Dictionary:
	var house: Dictionary = s.village[id]
	return {"title": words(["line_none", "line_one"][int(house["folk"])] if int(house["folk"]) < 2 else "line").format({"name": house["name"], "count": house["folk"]}), "text": words("with" if s.hero(id) != null else "without").format(house)}
