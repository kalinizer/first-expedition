class_name Strike extends RefCounted
## People who refuse together: data/strikes.json. The morning "mutiny" is where it starts. Paying, listening and threatening are
## over the same day. Giving your word is not: GameSession.strike holds {want, leader, who, since, due, until} until you have kept
## it, or broken it. until is 0 while they work and trust you, and the hour a strike ends once they have stopped.


static func table() -> Dictionary:
	return Tables.table("strikes")


static func want(id: String) -> Dictionary:
	return table()["wants"].get(id, {})


## The one thing that is most wrong for these people now.
static func grievance(s: GameSession, angry: Array) -> String:
	if s.overcrowded():
		return "beds"
	if angry.any(func(h: HeroData) -> bool: return h.overtime):
		return "shifts"
	if s.citadel.rations < s.heroes.size() * float(table()["food_have"]):
		return "food"
	if s.memorial.fallen.any(func(f: Dictionary) -> bool: return s.clock.day() - int(f["day"]) <= int(table()["grief_days"])):
		return "tower"
	return "rest"


static func on(s: GameSession) -> bool:
	return not s.strike.is_empty()


## Has this person stopped working, with the others?
static func out(s: GameSession, id: String) -> bool:
	return on(s) and int(s.strike["until"]) > s.clock.hours and (s.strike["who"] as Array).has(id)


static func why(s: GameSession) -> String:
	return _say(s, "why")


## You give your word to whoever is sitting in the courtyard.
static func promise(s: GameSession, leader: HeroData, id: String) -> void:
	var angry: Array = s.heroes.filter(func(h: HeroData) -> bool: return h == leader or h.loyalty < CourtyardEvents.ANGRY)
	if leader == null or angry.is_empty():
		return
	if want(id).is_empty():
		id = grievance(s, angry)
	s.strike = {"want": id, "leader": leader.hero_id, "name": leader.given_name(), "who": angry.map(func(h: HeroData) -> String: return h.hero_id),
		"since": s.clock.hours, "due": s.clock.hours + int(table()["days"]) * 24, "until": 0}
	s.say(_say(s, "promised"))
	_look(s)


## Every hour, after everybody has lived it.
static func hour(s: GameSession) -> void:
	if not on(s):
		return
	s.strike["who"] = (s.strike["who"] as Array).filter(func(id: String) -> bool: return s.hero(id) != null)
	if (s.strike["who"] as Array).is_empty():
		s.strike = {}
		return
	_look(s)
	if not on(s):
		return
	if int(s.strike["until"]) == 0:
		if s.clock.hours >= int(s.strike["due"]):
			break_word(s)
	elif s.clock.hours >= int(s.strike["until"]):
		s.say(_say(s, "over"))
		s.strike = {}


## Would sending anybody into the Tower now break your word?
static func warns(s: GameSession) -> bool:
	return on(s) and s.strike["want"] == "tower" and int(s.strike["until"]) == 0


static func going_in(s: GameSession) -> void:
	if warns(s):
		break_word(s)


static func break_word(s: GameSession) -> void:
	var t: Dictionary = table()
	s.strike["until"] = s.clock.hours + int(t["out"])
	for h: HeroData in _people(s):
		h.add_loyalty(float(t["broken"]["loyalty"]))
		h.no_until = int(s.strike["until"])
		h.no_why = why(s)
		if h.activity != "Rest" and not (s.raid != null and s.raid_squad.has(h.hero_id)):
			LobbyLife.begin(s, h, "Rest", "refuses")
	_remember(s, "broke_word")
	Reading.seen(s, "word", false, s.strike["who"])
	s.citadel.lobby_panic = clampf(s.citadel.lobby_panic + float(t["broken"]["panic"]), 0.0, 100.0)
	s.say(_say(s, "broken" if (s.strike["who"] as Array).size() > 1 else "alone"), "bad")


static func met(s: GameSession) -> bool:
	var t: Dictionary = table()
	match str(s.strike["want"]):
		"beds":
			return not s.overcrowded()
		"shifts":
			return s.clock.hour_of_day() == DilationClock.DAWN_HOUR and s.clock.hours > int(s.strike["since"]) and not s.heroes.any(func(h: HeroData) -> bool: return h.overtime)
		"food":
			return s.citadel.rations >= s.heroes.size() * float(t["food_want"])
		"tower":
			return s.raid == null and s.clock.hours - int(s.strike["since"]) >= int(t["tower_hours"])
		"rest":
			return s.everyone == "rest" and s.clock.hour_of_day() == 20      # called off again before the evening is not a day
	return true


static func _look(s: GameSession) -> void:
	if not met(s):
		return
	var kept: bool = int(s.strike["until"]) == 0
	for h: HeroData in _people(s):
		h.no_until = mini(h.no_until, s.clock.hours)
		if kept:
			h.add_loyalty(float(table()["kept"]["loyalty"]))
			h.add_stress(float(table()["kept"]["stress"]))
	if kept:
		_remember(s, "kept_word")
		Reading.seen(s, "word", true, s.strike["who"])
	s.say(_say(s, "kept" if kept else "met"), "good")
	s.strike = {}


static func _people(s: GameSession) -> Array:
	return s.heroes.filter(func(h: HeroData) -> bool: return (s.strike["who"] as Array).has(h.hero_id))


static func _remember(s: GameSession, kind: String) -> void:
	Deeds.note(s, "word_kept" if kind == "kept_word" else "word_broken", [])
	var h: HeroData = s.hero(s.strike["leader"])
	if h != null:
		h.remember({"kind": kind, "day": s.clock.day(), "what": want(s.strike["want"])["about"], "who_id": "strike"})


static func _say(s: GameSession, what: String) -> String:
	var w: Dictionary = want(s.strike["want"])
	return str(table()["text"][what]).format({"name": s.strike["name"], "demand": w["demand"], "about": w["about"],
		"n": (s.strike["who"] as Array).size() - 1, "day": int(s.strike["due"]) / 24 + 1})


## What you promised and how long is left, for the screen. "" when there is nothing.
static func line(s: GameSession) -> String:
	if not on(s):
		return ""
	var left: int = (int(s.strike["until"]) if int(s.strike["until"]) > 0 else int(s.strike["due"])) - s.clock.hours
	return ("%s. %d hours left to keep your word to %s." if int(s.strike["until"]) == 0 else "%s, or they stay away. They have stopped for %d more hours, with %s.") % [
		want(s.strike["want"])["demand"], left, s.strike["name"]]
