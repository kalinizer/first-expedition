class_name Unlit extends RefCounted
## A house where nobody is called any more. It is a way to play and not a mistake: after a week without a call somebody comes on foot
## who has heard of it, and then one every few days while there is a bed. They were broken off from nothing and trust the house sooner;
## there are fewer of them than calls would bring. Words and numbers: "unlit" in data/why.json.
##   GameSession.told["call"]  {day: of the last call}; told["walked in"] {day, times}


static func table() -> Dictionary:
	return WhyUs.table()["unlit"]


static func called(s: GameSession) -> void:
	s.told["call"] = {"day": s.clock.day(), "times": 1}


## Days since the last call. An account from before this was kept counts from the day it is first asked.
static func days(s: GameSession) -> int:
	return s.clock.day() - int(s.told["call"]["day"]) if s.told.has("call") else 0


static func shown(s: GameSession) -> String:
	return str(table()["shown"]).format({"n": days(s)}) if days(s) >= int(table()["from"]) else ""


static func dawn(s: GameSession) -> void:
	if not s.told.has("call"):
		called(s)
	if s.alone:                          # nobody decided anything: a day the player was away does not count
		s.told["call"]["day"] = int(s.told["call"]["day"]) + 1
		return
	var n: int = days(s)
	var from: int = int(table()["from"])
	if s.heroes.is_empty() or n < from or (n - from) % int(table()["every"]) != 0:
		return
	if n == from:
		s.say(str(table()["quiet"]), "good")
	for h: HeroData in s.heroes:
		h.add_loyalty(float(table()["trust"]))
	if s.beds_left() <= 0:
		s.say(str(table()["full"]), "plain")
		return
	var h: HeroData = s.walk_in()
	if h == null:
		return
	h.add_loyalty(float(table()["comes"]))
	h.feats["walked_in"] = s.clock.day()
	s.say(str(table()["walks"]).format({"name": h.given_name()}), "good")
