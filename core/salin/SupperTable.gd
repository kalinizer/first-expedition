class_name SupperTable extends RefCounted
## Stage 4: who sits beside whom tonight. The table is round: everybody has a left and a right neighbour.
## Beside one who was there, a word is learned with one mistake; between two who were there, whole. At most one word for each person.
## s.salin["table"] = {day, seats}, from the moment they sit down until the next dawn. day: the evening's, also after midnight.


static func table() -> Dictionary:
	return Tables.table("salin_table")


## The day this supper belongs to. The hours between midnight and dawn are still the evening before.
static func evening(s: GameSession) -> int:
	return (s.clock.hours - DilationClock.DAWN_HOUR) / 24 + 1


## Why nobody can sit down now, or "".
static func problem(s: GameSession) -> String:
	if not Salin.on(s, "table"):
		return table()["no"]["off"]
	if int((s.salin.get("table", {}) as Dictionary).get("day", 0)) == evening(s):
		return table()["no"]["done"]
	return table()["no"]["few"] if tonight(s).is_empty() else ""


static func _comes(s: GameSession, h: HeroData) -> bool:
	return not Masters.away(s, h) and not Strike.out(s, h.hero_id) and not (h.station == "infirmary" and h.worst_wound() >= Wounds.SERIOUS)


## Who comes: people who know a word, but not on every seat, then people who could learn one, then the rest, each in the order they arrived.
static func tonight(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	if not Salin.on(s, "table"):
		return out
	var tell: Array[String] = []
	var others: Array[String] = []
	for h: HeroData in s.heroes:
		if _comes(s, h):
			(others if (Salin.book(s)["carriers"].get(h.hero_id, {}) as Dictionary).is_empty() else tell).append(h.hero_id)
	var first: int = int(table()["tellers"])
	out.append_array(tell.slice(0, first))
	out.append_array(others)
	out = out.slice(0, int(table()["seats"]))
	out.append_array(tell.slice(first, first + int(table()["seats"]) - out.size()))
	if out.size() < int(table()["least"]):
		out.clear()
	return out


## Is there a word at the table that somebody else there does not know, or has wrong?
static func worth_it(s: GameSession) -> bool:
	var here: Array[String] = tonight(s)
	var book: Dictionary = Salin.book(s)
	for moment: String in book.get("moments", {}):
		var have: Array = here.filter(func(id: String) -> bool: return not SalinCore.of(book, id, moment).is_empty())
		if not have.is_empty() and here.any(func(id: String) -> bool: return not _knows(book, id, moment)):
			return true
	return false


static func _knows(book: Dictionary, id: String, moment: String) -> bool:
	var c: Dictionary = SalinCore.of(book, id, moment)
	return not c.is_empty() and SalinCore.right(book, c["version"])


static func _was_there(book: Dictionary, id: String, moment: String) -> bool:
	return _knows(book, id, moment) and SalinCore.of(book, id, moment)["how"] != "heard"


## How much one believes the other, 0 to 1.
static func trust(s: GameSession, a: String, b: String) -> float:
	var by_tie: Dictionary = table()["trust"]
	var hours: float = float(s.bonds.closeness.get(SocialBondManager._key(a, b), 0.0))
	return minf(1.0, float(by_tie.get(s.bonds.between(a, b).get("type", "none"), by_tie["none"])) + minf(float(table()["together"]["most"]), hours / float(table()["together"]["hours"])))


static func left_of(seats: Array[String], id: String) -> String:
	return seats[posmod(seats.find(id) - 1, seats.size())]


static func right_of(seats: Array[String], id: String) -> String:
	return seats[(seats.find(id) + 1) % seats.size()]


## What this seating would teach: [{person, moment, word, version, right, from}]. Nothing is changed by asking.
static func result(s: GameSession, seats: Array[String]) -> Array[Dictionary]:
	return _work(s, seats, Salin.book(s).duplicate(true))


## book: gets the new versions, but nobody is given one yet, so that everybody learns from what was known before supper.
static func _work(s: GameSession, seats: Array[String], book: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Salin.on(s, "table") or seats.size() < int(table()["least"]):
		return out
	for i: int in seats.size():
		var best: Dictionary = {}
		var best_trust: float = -1.0
		for moment: String in _oldest_first(book):
			var l: Dictionary = _lesson(s, seats, i, moment, book)
			if not l.is_empty() and _believed(s, l) > best_trust:
				best = l
				best_trust = _believed(s, l)
		if not best.is_empty():
			out.append(best)
	return out


static func _oldest_first(book: Dictionary) -> Array:
	var all: Array = (book["moments"] as Dictionary).keys()
	all.sort_custom(func(a: String, b: String) -> bool:
		var day_a: int = int(book["moments"][a]["day"])
		var day_b: int = int(book["moments"][b]["day"])
		return a < b if day_a == day_b else day_a < day_b)
	return all


static func _believed(s: GameSession, lesson: Dictionary) -> float:
	var most: float = 0.0
	for id: String in lesson["from"]:
		most = maxf(most, trust(s, lesson["person"], id))
	return most


## What the person on seat i would learn of one word, or {}.
static func _lesson(s: GameSession, seats: Array[String], i: int, moment: String, book: Dictionary) -> Dictionary:
	var me: String = seats[i]
	if _knows(book, me, moment):
		return {}
	var beside: Array = [left_of(seats, me), right_of(seats, me)].filter(func(id: String) -> bool:
		return not s.bonds.feuding(me, id) and not SalinCore.of(book, id, moment).is_empty())
	if beside.is_empty():
		return {}
	# The same teller whichever side they sit on
	beside.sort_custom(func(a: String, b: String) -> bool:
		var by_a: float = trust(s, me, a)
		var by_b: float = trust(s, me, b)
		return a < b if by_a == by_b else by_a > by_b)
	var there: Array = beside.filter(func(id: String) -> bool: return _was_there(book, id, moment))
	var from: Array = there if not there.is_empty() else beside.slice(0, 1)
	var version: String = SalinCore.of(book, from[0], moment)["version"]
	if from.size() < 2 and not SalinCore.mistakes(book["moments"][moment]).is_empty():
		var roll: DeterministicStream = DeterministicStream.derive(s.root, "SALIN", DeterministicStream.hash_text("table %d %d %s %s" % [evening(s), i, me, moment]))
		version = SalinCore.misheard(book, version, roll.range_i(0, 1 << 30))
	var mine: Dictionary = SalinCore.of(book, me, moment)
	if not mine.is_empty() and book["versions"][mine["version"]]["change"] == book["versions"][version]["change"]:
		return {}                             # the same mistake again: nothing learned
	return {"person": me, "moment": moment, "word": book["moments"][moment]["word"], "version": version, "right": SalinCore.right(book, version), "from": from}


## They sit down, once an evening, and what was said is in the book.
static func seat(s: GameSession, seats: Array[String]) -> Dictionary:
	var why: String = problem(s)
	if why != "":
		return GameSession.no(why)
	var came: Array[String] = tonight(s)
	var asked: Array[String] = seats.duplicate()
	came.sort()
	asked.sort()
	if came != asked:
		return GameSession.no(table()["no"]["who"])
	var book: Dictionary = Salin.book(s)
	for l: Dictionary in _work(s, seats, book):
		SalinCore.give(book, l["person"], l["version"], "heard", l["from"][0], _believed(s, l), s.clock.day())
		var by: Array = ((s.salin.get_or_add("heard_from", {}) as Dictionary).get_or_add(l["person"], {}) as Dictionary).get_or_add(l["moment"], [])
		for id: String in l["from"]:     # so that a second eyewitness on another night puts it right
			if _was_there(book, id, l["moment"]) and not by.has(id):
				by.append(id)
	s.salin["table"] = {"day": evening(s), "seats": Array(seats, TYPE_NIL, "", null)}
	return GameSession.OK


## One sentence about somebody at the table, for the line under it.
static func says(s: GameSession, seats: Array[String], id: String) -> String:
	var t: Dictionary = table()["says"]
	var book: Dictionary = Salin.book(s).duplicate(true)
	var name_of: Callable = func(who: String) -> String: return s.hero(who).given_name()
	var words: Dictionary = {"name": name_of.call(id), "left": name_of.call(left_of(seats, id)), "right": name_of.call(right_of(seats, id))}
	var end: String = "none"
	for l: Dictionary in _work(s, seats, book):
		if l["person"] == id:
			end = "whole" if l["right"] else "wrong"
			words["word"] = l["word"]
			words["from"] = name_of.call(l["from"][0])
			if not l["right"]:
				words["what"] = table()["mistakes"][book["versions"][l["version"]]["change"]["kind"]]
	var out: String = (str(t["sits"]) + str(t[end])).format(words)
	for other: String in [left_of(seats, id), right_of(seats, id)]:
		if s.bonds.feuding(id, other):
			out += " " + str(t["feud"]).format({"name": words["name"], "other": name_of.call(other)})
	return out


static func dawn(s: GameSession) -> void:
	if int((s.salin.get("table", {}) as Dictionary).get("day", evening(s))) < evening(s):
		s.salin.erase("table")
