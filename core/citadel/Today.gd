class_name Today extends RefCounted
## What is worth saying of a morning. A dawn writes up to fifteen lines into the log. One about a person and one about the world are
## shown and spoken, the rest stays in the log. Reads only the log, so nothing has to be saved.
## Also how many questions a day may bring while somebody is still finding their way.

const FIRST_DAYS: int = 10                  # so long there is at most one ordinary question a day
const LIGHT: Array[String] = ["clean", "injury"]      # after a fight. Nobody has to rule on a good day while every day is new
const WEIGHT: Dictionary = {"bad": 4, "bond": 3, "feud": 3, "good": 2, "plain": 1}


## {person: note, world: note}, each {} when there was nothing. Of equals the later one, which had the most to go on.
static func pick(s: GameSession, day: int) -> Dictionary:
	var out: Dictionary = {"person": {}, "world": {}}
	for n: Dictionary in s.notes:
		if not of_dawn(n, day):
			continue
		var which: String = "person" if s.hero(str(n.get("about", ""))) != null else "world"
		if out[which].is_empty() or _weight(n) >= _weight(out[which]):
			out[which] = n
	return out


static func of_dawn(n: Dictionary, day: int) -> bool:
	return n.get("dawn", false) and str(n["at"]).begins_with("Day %d " % day)


static func _weight(n: Dictionary) -> int:
	return 0 if n.get("small", false) else int(WEIGHT.get(n["tone"], 1))


## Both lines together, or "". What is small is not read out.
static func words(s: GameSession) -> String:
	var p: Dictionary = pick(s, s.clock.day())
	return " ".join([p["person"], p["world"]].filter(func(n: Dictionary) -> bool: return not n.is_empty() and not n.get("small", false)).map(func(n: Dictionary) -> String: return n["text"]))


## The one thing since yesterday that matters most, for somebody who has just sat down again. Of equals the newest.
static func changed(s: GameSession) -> String:
	var best: Dictionary = {}
	for n: Dictionary in s.notes:
		if int(str(n["at"]).get_slice(" ", 1)) >= s.clock.day() - 1 and not n.get("small", false) and (best.is_empty() or _weight(n) >= _weight(best)):
			best = n
	return str(best.get("text", ""))


# ------------------------------------------------------------------ questions

## Whether an ordinary question may be put this morning. What cannot wait never asks here.
static func may_ask(s: GameSession) -> bool:
	return s.clock.day() > FIRST_DAYS or s.days_since("asked after a fight") > 1


## Whether a light question may follow a fight.
static func may_follow(s: GameSession, id: String) -> bool:
	return not LIGHT.has(id) or s.clock.day() > FIRST_DAYS or id != "clean" and s.days_since("asked at dawn") > 0


static func asked(s: GameSession, when: String) -> void:
	s.told["asked " + when] = {"day": s.clock.day(), "times": int((s.told.get("asked " + when, {}) as Dictionary).get("times", 0)) + 1}
	var dead: String = str((s.decision.get("values", {}) as Dictionary).get("dead_id", ""))
	if dead != "" and IDS_OF_A_DEATH.has(s.decision["id"]):
		s.told["death " + dead] = {"day": s.clock.day(), "times": 1}


## Who is to blame for one death is put to the Master once, whoever brings it.
const IDS_OF_A_DEATH: Array[String] = ["account", "two_accounts", "why_them"]


static func settled(s: GameSession, dead_id: String) -> bool:
	return dead_id != "" and s.told.has("death " + dead_id)
