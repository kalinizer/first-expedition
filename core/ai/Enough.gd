class_name Enough extends RefCounted
## People who have been up too often. The job wears everybody down, whoever they are; some ask to stop, and some have to be told.
## Whoever stops brings somebody else up to it first, and stays: they teach, hold the portal, and newcomers are steadier for having listened to them.
## Kept in feats: stopped (the day), last_time (they go up once more), sent_on (their wear when you sent them on).


static func table() -> Dictionary:
	return Tables.table("veterans")


## Not counting the expedition they are on, so that the doors page and the fight say the same.
static func wear(h: HeroData) -> int:
	var t: Dictionary = table()
	var wounds: int = 0
	for id: String in h.wound_count:
		wounds += int(h.wound_count[id])
	return h.expeditions - int(h.activity == "Tower") - floori(int(h.feats.get("patrols", 0)) * (1.0 - float(t["patrol"]))) + wounds * int(t["wound"]) + h.lasting_marks.size() * int(t["scar"])


## How much faster somebody learns because people who have been up there have the time to show them. 0 for whoever is nearly as good.
static func taught(s: GameSession, h: HeroData) -> float:
	var t: Dictionary = table()["teach"]
	var teachers: Array[HeroData] = s.heroes.filter(func(o: HeroData) -> bool: return o != h and stopped(o))
	var best: int = 0
	for o: HeroData in teachers:
		best = maxi(best, o.level)
	return float(t["each"]) * mini(teachers.size(), int(t["most"])) if h.level < best * float(t["under"]) else 0.0


static func worn(h: HeroData) -> bool:
	return wear(h) >= int(table()["worn"])


static func stopped(h: HeroData) -> bool:
	return h.feats.has("stopped")


static func last_time(h: HeroData) -> bool:
	return h.feats.has("last_time")


static func cannot_stop(h: HeroData) -> bool:
	return (table()["cannot_stop"] as Array).any(func(t: String) -> bool: return h.has_trait(t))


## Whether it is time to talk about it: not twice for the same reason.
static func due(h: HeroData) -> bool:
	return worn(h) and not stopped(h) and not last_time(h) and (not h.feats.has("sent_on") or wear(h) >= int(h.feats["sent_on"]) + int(table()["again"]))


static func parts(s: GameSession, h: HeroData) -> Array[Dictionary]:
	var t: Dictionary = table()
	var out: Array[Dictionary] = []
	if worn(h):
		var p: Dictionary = {"power": -minf(float(t["most"]), (wear(h) - int(t["worn"]) + 1) * float(t["less"]))}
		p["text"] = str(t["text"]["worn"]).format({"wear": wear(h), "effects": Bearing.words(p)})
		out.append(p)
	if last_time(h):
		var p: Dictionary = {"fear": float(t["last"]["fear"]), "power": float(t["last"]["power"])}
		p["text"] = str(t["text"]["last"]).format({"effects": Bearing.words(p)})
		out.append(p)
	elif h.arrived_day > 0 and s.clock.day() - h.arrived_day < int(t["told"]["days"]):
		for o: HeroData in s.heroes:
			if o != h and stopped(o) and not last_time(o):
				var p: Dictionary = {"fear": float(t["told"]["fear"])}
				p["text"] = str(t["text"]["told"]).format({"who": o.given_name(), "effects": Bearing.words(p)})
				out.append(p)
				break                            # one is enough to listen to
	return out


## The answer to a morning. e is the effects of the choice.
static func answered(s: GameSession, e: Dictionary, h: HeroData) -> void:
	if h == null:
		return
	if e.has("stop"):
		_stop(s, h, str(table()["text"]["stopped"]))
	elif e.has("last_time"):
		h.feats["last_time"] = 1
	elif e.has("sent_on"):
		h.feats["sent_on"] = wear(h)


## Who takes their place: their pupil, else a friend, else whoever is nearest to being ready for it. null when nobody has anything to learn from them.
static func heir(s: GameSession, h: HeroData) -> HeroData:
	var best: HeroData = null
	var most: float = -1.0
	var friends: Array[String] = s.bonds.bonded_partners(h.hero_id)
	for o: HeroData in s.heroes:
		if o == h or stopped(o) or o.level >= h.level or s.bonds.feuding(o.hero_id, h.hero_id):
			continue
		var fit: float = float(o.level) + (200.0 if str(o.lessons.get("id", "")) == h.hero_id else 0.0) + (100.0 if friends.has(o.hero_id) else 0.0)
		if fit > most:
			best = o
			most = fit
	return best


## They do not leave before somebody can do it: that one makes up half of what lies between them, as far as their stars allow.
static func _pass_on(s: GameSession, h: HeroData) -> void:
	var o: HeroData = heir(s, h)
	if o == null:
		return
	var from: int = o.level
	var goal: int = from + ceili((h.level - from) * float(table()["heir"]))
	while o.level < goal and not o.at_level_cap():
		o.gain_xp(o.xp_to_next())
	o.remember({"kind": "heir", "day": s.clock.day(), "who": h.given_name(), "who_id": h.hero_id})
	s.say(str(table()["text"]["heir"]).format({"who": h.given_name(), "heir": o.given_name(), "from": from, "to": o.level}), "bond")


static func _stop(s: GameSession, h: HeroData, text: String) -> void:
	h.feats.erase("last_time")
	h.feats["stopped"] = s.clock.day()
	Deeds.note(s, "retired", [h.hero_id])
	h.add_loyalty(float(table()["stop"]["loyalty"]))
	h.add_stress(float(table()["stop"]["stress"]))
	s.say(text.format({"who": h.given_name()}), "good")
	_pass_on(s, h)
	Village.found(s, h)


## Everybody who came home from their last one.
static func came_home(s: GameSession, survivors: Array) -> void:
	for id: String in survivors:
		var h: HeroData = s.hero(id)
		if h != null and last_time(h):
			h.remember({"kind": "last_time", "day": s.clock.day(), "what": str(h.expeditions)})
			_stop(s, h, str(table()["text"]["home"]))


## What the wall says about it. asked: you had sent them on when they were worn.
static func for_the_wall(h: HeroData) -> Dictionary:
	return {"asked": h.feats.has("sent_on"), "last_time": last_time(h)}


## Why somebody who has stopped would not go once more, "" when they would.
static func back_problem(h: HeroData) -> String:
	if not stopped(h) or last_time(h):
		return "They have not stopped"
	return "" if h.loyalty >= float(table()["back"]["needs"]) else "They do not trust you enough for that"


static func ask_back(s: GameSession, h: HeroData) -> void:
	h.feats["last_time"] = 1
	h.add_loyalty(float(table()["back"]["loyalty"]))
	h.add_stress(float(table()["back"]["stress"]))
	h.remember({"kind": "asked_back", "day": s.clock.day()})
	s.say(str(table()["text"]["back"]).format({"who": h.given_name()}))
