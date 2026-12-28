class_name Witness extends RefCounted
## Deaths and rescues as the living tell them. Every holder keeps their own version. Versions pass on at supper and
## at funerals and change a little each time, and what a person believes changes how they take an order.
## After Talk of the Town (Ryan 2015), much smaller. A story, in GameSession.stories:
## {id, kind "death"|"rescue", day, floor, about_id, about, by, words, versions: {hero id: version}}
## A version: {saw, from, many 1|3|9, stance, blame ""|"master"|a given name, words}

const SPREAD_DAYS: int = 12
const FORGET_DAYS: int = 30        # after this only friends and those who hold the story still see the face


static func _temper(h: HeroData) -> String:
	for t: String in ["Timid", "Proud", "Stoic", "Protective", "Reckless", "Cautious", "Loyal"]:
		if h.has_trait(t):
			return t
	return ""


## What one person makes of it at first, from who they are and whether they were there.
static func first_version(s: GameSession, story: Dictionary, h: HeroData, saw: bool, near: String) -> Dictionary:
	var pick: DeterministicStream = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id + str(story["id"])), "STORY", 0)
	var friend: bool = s.bonds.bonded_partners(h.hero_id).has(story["about_id"])
	var v: Dictionary = {"saw": saw, "from": "", "many": 1, "stance": str(pick.pick(["", "standing", "alone", "first"])), "blame": "",
		"words": str(story["words"]) if friend or (saw and pick.chance(0.4)) else "", "voice": _temper(h)}     # only a friend is sure to have caught it
	match _temper(h):
		"Timid":
			v["many"] = 3
		"Proud", "Stoic":
			v["stance"] = "standing"
		"Protective":
			v["stance"] = "alone"
			v["blame"] = near if friend else ""
		"Reckless":
			v["stance"] = "first"
		"Cautious":
			v["blame"] = "master" if h.loyalty < 60.0 else ""
		"Loyal":
			v["stance"] = "shielding"
	if h.loyalty < 40.0 or (friend and h.loyalty < 55.0):
		v["blame"] = "master"
	return v


## The next teller's copy: exactly one thing moves.
static func retold(v: Dictionary, listener: HeroData, teller: String, rng: DeterministicStream) -> Dictionary:
	var out: Dictionary = v.duplicate()
	out["saw"] = false
	out["from"] = teller
	out["voice"] = _temper(listener)
	match rng.range_i(0, 3):
		0:
			out["many"] = 3 if int(v["many"]) == 1 else 9
		1:
			out["words"] = "" if rng.chance(0.4) or str(v["words"]) == "" else str(rng.pick(Nature.table()["story"]["words_changed"]))
		2:
			out["stance"] = str(rng.pick(["standing", "alone", "running", "shielding", "first"].filter(func(x: String) -> bool: return x != v["stance"])))
		_:
			if listener.has_trait("Loyal") or listener.loyalty >= 70.0:
				out["blame"] = ""
			elif listener.loyalty < 55.0:
				out["blame"] = "master"
			else:
				out["many"] = 3 if int(v["many"]) == 1 else int(v["many"])
	return out


static func _story(s: GameSession, kind: String, about_id: String, about: String, by: String, floor_num: int, words: String) -> Dictionary:
	var story: Dictionary = {"id": "%s_%s_%d" % [kind, about_id, s.clock.day()], "kind": kind, "day": s.clock.day(), "floor": floor_num,
		"about_id": about_id, "about": about, "by": by, "words": words, "versions": {}}
	for old: Dictionary in s.stories:
		if old["id"] == story["id"]:
			s.stories.erase(old)
			break
	s.stories.append(story)
	return story


## A death. saw lists who was in the fight and lived; everybody else hears it from one of them.
static func death(s: GameSession, about_id: String, about: String, by: String, floor_num: int, words: String, saw: Array) -> Dictionary:
	var story: Dictionary = _story(s, "death", about_id, about, by, floor_num, words)
	story["knew"] = s.heroes.map(func(h: HeroData) -> String: return h.hero_id).filter(func(id: String) -> bool: return id != about_id)
	var near: String = ""
	for id: String in saw:
		var h: HeroData = s.hero(id)
		if h != null:
			story["versions"][id] = first_version(s, story, h, true, near)
			near = h.given_name()
	if saw.is_empty():           # nobody came back to say: the two closest at home have it from the fairy
		var home: Array = story["knew"].filter(func(id: String) -> bool: return s.hero(id) != null and not s.raid_squad.has(id))
		home.sort_custom(func(a: String, b: String) -> bool:
			return s.bonds.bonded_partners(about_id).has(a) and not s.bonds.bonded_partners(about_id).has(b))
		for id: String in home.slice(0, 2):
			var v: Dictionary = first_version(s, story, s.hero(id), false, "")
			v["from"] = Tables.word("fairy")
			v["words"] = ""
			story["versions"][id] = v
	for id: String in s.bonds.bonded_partners(about_id):
		var f: HeroData = s.hero(id)
		if f == null or story["versions"].has(id) or saw.is_empty():
			continue
		var teller: HeroData = s.hero(saw[0])
		if teller != null:
			story["versions"][id] = retold(story["versions"][teller.hero_id], f, teller.given_name(), s._next_stream("STORY"))
	return story


static func rescue(s: GameSession, saved: HeroData, saver: HeroData, floor_num: int) -> void:
	var story: Dictionary = _story(s, "rescue", saved.hero_id, saved.given_name(), saver.given_name(), floor_num, "")
	for h: HeroData in [saved, saver]:
		story["versions"][h.hero_id] = {"saw": true, "from": "", "many": 1, "stance": "", "blame": "", "words": ""}


## One telling each, at most, from everyone at home who holds a fresh story: friends first.
static func supper(s: GameSession) -> void:
	for story: Dictionary in s.stories:
		if s.clock.day() - int(story["day"]) > SPREAD_DAYS:
			continue
		var told: Array[String] = []
		for id: String in (story["versions"] as Dictionary).keys():
			var teller: HeroData = s.hero(id)
			if teller == null or told.has(id) or (s.raid != null and s.raid_squad.has(id)):
				continue
			var listeners: Array = s.bonds.bonded_partners(id).filter(func(o: String) -> bool: return s.hero(o) != null and not story["versions"].has(o))
			if listeners.is_empty():
				listeners = s.heroes.filter(func(o: HeroData) -> bool: return not story["versions"].has(o.hero_id)).map(func(o: HeroData) -> String: return o.hero_id)
			if listeners.is_empty():
				break
			var rng: DeterministicStream = s._next_stream("STORY")
			var who: String = rng.pick(listeners)
			story["versions"][who] = retold(story["versions"][id], s.hero(who), teller.given_name(), rng)
			told.append(who)


## At a funeral everybody hears it, and whoever still has some faith in you stops holding it against you.
static func funeral(s: GameSession, about_id: String) -> void:
	for story: Dictionary in s.stories:
		if story["kind"] != "death" or story["about_id"] != about_id or (story["versions"] as Dictionary).is_empty():
			continue
		var first: String = (story["versions"] as Dictionary).keys()[0]
		var teller: HeroData = s.hero(first)
		for h: HeroData in s.heroes:
			if not story["versions"].has(h.hero_id) and teller != null:
				story["versions"][h.hero_id] = retold(story["versions"][first], h, teller.given_name(), s._next_stream("STORY"))
			if story["versions"].has(h.hero_id) and h.loyalty >= 45.0:
				story["versions"][h.hero_id]["blame"] = ""


static func text(story: Dictionary, v: Dictionary) -> String:
	var t: Dictionary = Nature.table()["story"]
	var values: Dictionary = {"dead": story["about"], "by": story["by"], "floor": int(story["floor"]), "from": v["from"], "words": v["words"]}
	var by: String = str(story["by"])
	values["By"] = by.left(1).to_upper() + by.substr(1) if by.begins_with("the ") else Tables.a_or_an(by).left(1).to_upper() + Tables.a_or_an(by).substr(1)
	values["aby"] = by if by.begins_with("the ") else Tables.a_or_an(by)
	if story["kind"] == "rescue":
		return str(t["rescue_saw" if v["saw"] else "rescue_told"]).format(values)
	var say: Dictionary = t["voices"].get(str(v.get("voice", "")), t)    # a version from an older save has no voice
	var parts: Dictionary = {
		"open": str(say["saw" if v["saw"] else "told"]),
		"foe": str(say["portal"] if by == "the closing portal" else say["foe"][str(int(v["many"]))]),
		"stance": "" if v["stance"] == "" else str(say["stance"][v["stance"]]),
		"blame": "",
		"words": "" if v["words"] == "" else str(say["words"])}
	if v["blame"] == "master":
		parts["blame"] = str(say["blame_master"])
	elif v["blame"] != "" and v["blame"] != story["about"]:
		parts["blame"] = str(say["blame_one"]).replace("{name}", str(v["blame"]))
	var out: Array[String] = []
	for key: String in say.get("order", ["open", "foe", "stance", "blame", "words"]):
		if parts[key] != "":
			out.append(parts[key])
	return " ".join(out).format(values)


## The few holders whose accounts are furthest apart, so a page does not print the same thing three times.
static func differing(s: GameSession, story: Dictionary, most: int) -> Array[String]:
	var versions: Dictionary = story.get("versions", {})
	var left: Array = versions.keys().filter(func(id: String) -> bool: return s.hero(id) != null)
	var out: Array[String] = []
	while out.size() < most and not left.is_empty():
		var best: String = left[0]
		var best_score: int = -1
		for id: String in left:
			var v: Dictionary = versions[id]
			var score: int = 100                  # nobody chosen yet: an eyewitness goes first
			for other: String in out:
				var o: Dictionary = versions[other]
				var apart: int = 3 if str(v.get("voice", "")) != str(o.get("voice", "")) else 0
				for key: String in ["saw", "many", "stance", "blame"]:
					apart += 1 if v[key] != o[key] else 0
				score = mini(score, apart)
			if out.is_empty() and v["saw"]:
				score += 1
			if score > best_score:
				best = id
				best_score = score
		out.append(best)
		left.erase(best)
	return out


static func of(s: GameSession, about_id: String) -> Dictionary:
	for story: Dictionary in s.stories:
		if story["kind"] == "death" and story["about_id"] == about_id:
			return story
	return {}


## The dead this person thinks you sent knowingly.
static func blames_master(s: GameSession, hero_id: String) -> Array[String]:
	var out: Array[String] = []
	for story: Dictionary in s.stories:
		if story["kind"] == "death" and (story["versions"] as Dictionary).get(hero_id, {}).get("blame", "") == "master":
			out.append(str(story["about"]))
	return out


## What they believe, as parts for Bearing.
static func parts(s: GameSession, h: HeroData, squad: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sent: Array[String] = blames_master(s, h.hero_id)
	if not sent.is_empty():
		out.append({"obey": -minf(8.0, 4.0 * sent.size()), "text": "Believes you sent %s to die: slower to obey" % sent[-1]})
	for story: Dictionary in s.stories:
		var blame: String = str((story["versions"] as Dictionary).get(h.hero_id, {}).get("blame", ""))
		for id: String in squad:
			var o: HeroData = s.hero(id)
			if o != null and o != h and blame == o.given_name():
				out.append({"fear": 3.0, "text": "Thinks %s could have saved %s: uneasy beside them" % [blame, story["about"]]})
				return out
	return out


## 0 to 1: how much of a dead person is still held by the living. Drives the pencil portrait.
static func held(s: GameSession, about_id: String) -> float:
	var story: Dictionary = of(s, about_id)
	if story.is_empty():
		return 1.0                       # died before anybody kept count: leave the drawing as it was
	var faded: bool = s.clock.day() - int(story["day"]) > FORGET_DAYS
	var living: int = 0
	for id: String in story.get("knew", []):
		if s.hero(id) != null and (not faded or story["versions"].has(id) or s.bonds.bonded_partners(about_id).has(id)):
			living += 1
	return clampf(living / float(clampi((story.get("knew", []) as Array).size(), 1, 4)), 0.0, 1.0)
