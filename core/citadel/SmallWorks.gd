class_name SmallWorks extends RefCounted
## Something small that somebody makes because they want to, and that is finished the same day while you look on: a roof, a bed of flowers,
## a scarf, a house for birds, a bench. Nobody is ordered to and it earns nothing but a little calm. What is finished stays in the yard.
## If whoever began it is gone, somebody else finishes it, and that is said. Words and numbers: data/again.json, "works".
##   GameSession.hearth["work"]   {kind, id, by, begun: name, done: hours, need, day, at: which place}
##   GameSession.hearth["works"]  [{kind, by, day, at}]      "work_day": the day the last was finished

const PLACES: int = 7


static func table() -> Dictionary:
	return Tables.table("again")["works"]


static func now(s: GameSession) -> Dictionary:
	return s.hearth.get("work", {})


static func finished(s: GameSession) -> Array:
	return s.hearth.get("works", [])


static func _can(s: GameSession, h: HeroData) -> bool:
	return Hearth.at_leisure(s, h) and h.fatigue < 70.0 and h.stress < 80.0


static func hour(s: GameSession) -> void:
	var t: int = s.clock.hour_of_day()
	if t < int(table()["from"]) or t >= int(table()["to"]) or s.heroes.is_empty():
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "WORKS", s.clock.hours)
	var w: Dictionary = now(s)
	if w.is_empty():
		if t <= 10 and s.clock.day() >= 3 and s.clock.day() - int(s.hearth.get("work_day", 0)) > int(table()["rest"]) and rng.chance(float(table()["chance"]) / 3.0 * 1.5):
			_begin(s, rng)
		return
	var h: HeroData = s.hero(w["id"])
	if h == null:                               # gone, one way or the other
		for o: HeroData in rng.shuffled(s.heroes):
			if _can(s, o):
				w["id"] = o.hero_id
				w["by"] = o.given_name()
				s.say("%s has picked up what %s had begun." % [o.given_name(), w["begun"]])
				break
		return
	if not _can(s, h):
		return
	w["done"] = float(w["done"]) + 1.0 + clampf(int(h.artisan_aptitudes.get(table()["kinds"][w["kind"]]["talent"], 0)) / 200.0, 0.0, 0.5)
	if float(w["done"]) >= float(w["need"]):
		_finish(s, w, h)


static func _begin(s: GameSession, rng: DeterministicStream) -> void:
	var can: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.station == "barracks" and _can(s, h))
	if can.is_empty():
		return
	var h: HeroData = rng.pick(can)
	var had: Array = finished(s).slice(-3).map(func(f: Dictionary) -> String: return f["kind"])
	var kind: String = rng.pick((table()["kinds"] as Dictionary).keys().filter(func(k: String) -> bool: return not had.has(k)))
	var taken: Array = finished(s).map(func(f: Dictionary) -> int: return int(f["at"]))
	var at: int = range(PLACES).filter(func(i: int) -> bool: return not taken.has(i))[0]
	s.hearth["work"] = {"kind": kind, "id": h.hero_id, "by": h.given_name(), "begun": h.given_name(), "done": 0.0, "need": float(table()["kinds"][kind]["hours"]), "day": s.clock.day(), "at": at}
	s.say(str(table()["kinds"][kind]["begun"]).format({"a": h.given_name()}))


static func _finish(s: GameSession, w: Dictionary, h: HeroData) -> void:
	var all: Array = s.hearth.get_or_add("works", [])
	all.append({"kind": w["kind"], "by": w["by"], "day": s.clock.day(), "at": w["at"]})
	while all.size() > int(table()["keep"]):
		all.pop_front()
	s.hearth["work_day"] = s.clock.day()
	s.hearth.erase("work")
	h.add_stress(-8.0)
	h.add_sanity(3.0)
	s.say(str(table()["kinds"][w["kind"]]["done"]).format({"a": w["by"]}), "good")


## 0 to 1, the unfinished hour counted in while they are at it.
static func share(s: GameSession) -> float:
	var w: Dictionary = now(s)
	if w.is_empty():
		return 0.0
	var h: HeroData = s.hero(w["id"])
	var at_it: bool = h != null and _can(s, h) and s.clock.hour_of_day() >= int(table()["from"]) - 1 and s.clock.hour_of_day() < int(table()["to"]) - 1
	return clampf((float(w["done"]) + (fposmod(s.clock.smooth_hour(), 1.0) if at_it else 0.0)) / float(w["need"]), 0.0, 1.0)


static func add_seen(s: GameSession, put_in: Callable) -> void:
	var w: Dictionary = now(s)
	var t: int = s.clock.hour_of_day()
	if w.is_empty() or t < int(table()["from"]) or t >= int(table()["to"]) or s.hero(w["id"]) == null or not _can(s, s.hero(w["id"])):
		return
	put_in.call(w["id"], {"at": "work", "n": 0, "do": table()["kinds"][w["kind"]]["do"], "why": "Nobody asked them to.", "with": "", "what": "work", "kind": w["kind"]})
