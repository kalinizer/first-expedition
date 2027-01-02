class_name Needs extends RefCounted
## What cannot wait, soonest first: whoever needs the Master, and whatever runs out. By how long there is, and not by how red it is.
## list: [{id, hours, text, tone}], id "" for the whole house. Reads only, nothing is saved.

const NIGHT: float = 24.0


static func list(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dawn: float = NIGHT - float(s.clock.hours % 24)
	if not s.decision.is_empty():
		_add(out, str(s.decision.get("subject", "")), 0.0, "Something waits for your answer.", "bad")
	if not s.taken.is_empty():
		_add(out, "", maxf(1.0, (int(s.taken["until"]) - s.clock.day()) * NIGHT), "%s is still alive up there, on floor %d." % [s.taken["name"], int(s.taken["floor"])], "bad")
	if Strike.on(s) or not s.strike.is_empty() and int(s.strike.get("due", 0)) > s.clock.hours:
		_add(out, "", maxf(1.0, float(int(s.strike["until"] if Strike.on(s) else s.strike["due"]) - s.clock.hours)), "They have put down their work." if Strike.on(s) else "You have given your word, and they are counting the days.", "bad")
	var food: float = s.citadel.rations / maxf(0.5, s.heroes.size() * 0.5 * House.times(s.citadel, "ration") * 1.3)      # a plate every eighteen hours or so
	if food < 3.0 and not s.heroes.is_empty():
		_add(out, "", food * NIGHT, "The larder is empty." if s.citadel.rations < 1.0 else "There is food for %s." % ("today" if food < 1.0 else "%d more %s" % [int(food), "day" if int(food) == 1 else "days"]), "bad")
	for h: HeroData in s.heroes:
		if h.hunger >= 85.0:
			_add(out, h.hero_id, 0.0, "has not eaten for a long time", "bad")
		if h.stress >= 80.0:
			_add(out, h.hero_id, 6.0, "is close to breaking", "bad")
		if h.loyalty < 20.0:
			_add(out, h.hero_id, dawn, "may be gone at first light", "bad")
		for w: Dictionary in s.wounds_of(h):
			if int(w["grade"]) >= Wounds.SERIOUS and not w["treated"] and h.station != "infirmary":
				_add(out, h.hero_id, 2.0, "%s, and nobody has looked at it" % str(w["name"]), "bad")
			elif float(w["hours_left"]) <= NIGHT:
				_add(out, h.hero_id, float(w["hours_left"]), "%s has healed by tomorrow" % str(w["name"]), "good")
		if h.fatigue >= 90.0 and h.station != "barracks":
			_add(out, h.hero_id, 8.0, "can hardly stand", "bad")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["hours"] < b["hours"] if not is_equal_approx(a["hours"], b["hours"]) else [a["tone"], a["id"], a["text"]] < [b["tone"], b["id"], b["text"]])
	return out


static func _add(out: Array[Dictionary], id: String, hours: float, text: String, tone: String) -> void:
	out.append({"id": id, "hours": hours, "text": text, "tone": tone})


static func when(hours: float) -> String:
	return "now" if hours < 1.0 else "%d h" % roundi(hours) if hours < NIGHT else "%d %s" % [roundi(hours / NIGHT), "day" if roundi(hours / NIGHT) == 1 else "days"]


# ------------------------------------------------------------------ who is meant

## "the cook", "the one with the scar", "red hair": everybody on whom every word fits. Nothing asked: everybody.
static func meant(s: GameSession, asked: String) -> Array[HeroData]:
	var table: Dictionary = Tables.table("search")
	var words: Array = Array(Search._words(asked)).filter(func(w: String) -> bool: return not (table["skip"] as Array).has(w) and not (table["person_skip"] as Array).has(w))
	var out: Array[HeroData] = []
	for h: HeroData in s.heroes:
		var hay: PackedStringArray = _said_of(s, h, table)
		if words.all(func(w: String) -> bool: return Array(hay).any(func(x: String) -> bool: return x == w or w.length() >= 3 and x.begins_with(w))):
			out.append(h)
	# Whoever does it here comes before whoever once did it at home
	var works: Callable = func(h: HeroData) -> bool: return words.any(func(w: String) -> bool: return Array(Search._words(str((table["station"] as Dictionary).get(h.station, "")))).has(w))
	return _first(out, works)


static func _first(all: Array[HeroData], what: Callable) -> Array[HeroData]:
	var out: Array[HeroData] = all.filter(what)
	out.append_array(all.filter(func(h: HeroData) -> bool: return not what.call(h)))
	return out


static func _said_of(s: GameSession, h: HeroData, table: Dictionary) -> PackedStringArray:
	var all: Array = [h.hero_name, h.nick, h.profession, h.hero_class, str(h.weapon.get("name", "")), str(h.weapon.get("kind", "")), Casting.land(s, h), str((table["station"] as Dictionary).get(h.station, h.station))]
	if h.trait_known:
		all.append_array(h.personality_traits)
	all.append_array(h.lasting_marks)
	for w: Dictionary in s.wounds_of(h):
		all.append_array([w["name"], "hurt"])
	for k: String in h.visual:
		if h.visual[k] is String and not str(h.visual[k]).begins_with("#"):
			all.append(str(h.visual[k]).replace("_", " "))
	return Search._words(" ".join(all).replace("-", " "))
