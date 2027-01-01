class_name Week extends RefCounted
## The shape of seven days: carts come on one, everybody sits at one table on another, and on the last nobody works after noon unless they
## are asked to. It is counted from the day, so nothing is saved but the gift of a market day. Words and numbers: data/week.json.
##   GameSession.hearth["week"]  {gift: {day, a, b, thing}, supper: day}

const LENGTH: int = 7


static func table() -> Dictionary:
	return Tables.table("week")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func on_day(day: int) -> String:
	return str(table()["days"][posmod(day - 1, LENGTH)]) if bool(table()["on"]) and day >= int(table()["from_day"]) else ""


static func today(s: GameSession) -> String:
	return on_day(s.clock.day())


static func name_of(kind: String) -> String:
	return str(table()["names"][kind])


## The next day of the week that is something: {kind, in: days}. Today counts as 0.
static func next(day: int) -> Dictionary:
	for i: int in LENGTH:
		if on_day(day + i) != "":
			return {"kind": on_day(day + i), "in": i}
	return {}


## "Market day. Carts ..." or "", and when nothing is on today what comes next.
static func line(s: GameSession) -> String:
	var n: Dictionary = next(s.clock.day())
	if n.is_empty():
		return ""
	if int(n["in"]) == 0:
		return "%s. %s." % [name_of(n["kind"]), table()["short"][n["kind"]]]
	return "%s %s." % [name_of(n["kind"]), "tomorrow" if int(n["in"]) == 1 else "in %d days" % int(n["in"])]


static func _rng(s: GameSession, n: int) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "WEEK", s.clock.hours * 8 + n)


static func _mine(s: GameSession) -> Dictionary:
	return s.hearth.get_or_add("week", {})


# ------------------------------------------------------------------ the hours

static func morning(s: GameSession) -> void:
	if today(s) != "" and s.heroes.size() >= int(rule("people")):
		s.say(line(s), "plain", true)


static func hour(s: GameSession) -> void:
	if s.heroes.size() < int(rule("people")):
		return
	var t: int = s.clock.hour_of_day()
	match today(s):
		"market":
			if t == int(rule("from")) + 2:
				_gift(s)
		"supper":
			if t == 19:
				_supper(s)
		"rest":
			if t == int(rule("noon")):
				var rng: DeterministicStream = _rng(s, 0)
				s.say(str(rng.pick(table()["rest"]["say"])).format({"a": (rng.pick(s.heroes) as HeroData).given_name()}))


## Somebody at the carts buys a small thing for somebody they like.
static func _gift(s: GameSession) -> void:
	var rng: DeterministicStream = _rng(s, 1)
	for h: HeroData in rng.shuffled(Hearth.idle(s)):
		var near: Array = s.bonds.bonded_partners(h.hero_id).filter(func(id: String) -> bool: return s.hero(id) != null)
		if near.is_empty():
			continue
		var b: HeroData = s.hero(str(rng.pick(near)))
		var thing: String = rng.pick(table()["market"]["things"])
		_mine(s)["gift"] = {"day": s.clock.day(), "a": h.hero_id, "b": b.hero_id, "thing": thing}
		s.bonds.spend_time(h, b, 4.0)
		b.add_stress(-3.0)
		s.say(str(rng.pick(table()["market"]["gift"])).format({"a": h.given_name(), "b": b.given_name(), "thing": thing}), "good")
		return


static func _supper(s: GameSession) -> void:
	var there: Array = s.heroes.filter(func(h: HeroData) -> bool: return Supper.comes(s, h))
	if there.size() < int(rule("people")) or int((s.hearth.get("feast", {}) as Dictionary).get("day", 0)) == s.clock.day():
		return                                    # after a tenth floor there is a feast already
	var cost: float = there.size() * rule("shared")
	if s.citadel.rations - cost < rule("least"):
		s.say(str(table()["supper"]["poor"]), "bad")
		return
	s.citadel.rations -= cost
	var rng: DeterministicStream = _rng(s, 2)
	for h: HeroData in there:
		h.add_stress(-rule("ease"))
	var two: Array = rng.shuffled(there)
	_mine(s)["supper"] = s.clock.day()
	s.say(str(rng.pick(table()["supper"]["say"])).format({"a": (two[0] as HeroData).given_name(), "b": (two[1] as HeroData).given_name()}), "good")


## Whether the long supper of this evening is being eaten.
static func long_table(s: GameSession) -> bool:
	return int((s.hearth.get("week", {}) as Dictionary).get("supper", 0)) == s.clock.day() and s.clock.hour_of_day() in [19, 20, 21]


static func carts_here(s: GameSession) -> bool:
	return today(s) == "market" and s.clock.hour_of_day() >= int(rule("from")) and s.clock.hour_of_day() < int(rule("to"))


## How much more comes to the market today.
static func carts(s: GameSession) -> float:
	return rule("carts") if today(s) == "market" else 1.0


## Whether the afternoon is theirs.
static func at_rest(s: GameSession) -> bool:
	return today(s) == "rest" and s.clock.hour_of_day() >= int(rule("noon")) and s.clock.hour_of_day() < int(rule("evening"))


## What the hour does to what somebody would do. The sick are looked after and supper is cooked on any day.
static func bend(s: GameSession, h: HeroData, ctx: Dictionary, scores: Dictionary) -> void:
	if not at_rest(s) or h.overtime or str(ctx.get("order", "")) == "train":
		return
	for act: String in scores:
		if float(scores[act]) <= 0.0:
			continue
		if LobbyLife.WORK.has(act) and act != "Cook":
			scores[act] = maxf(0.01, float(scores[act]) - rule("less"))
		elif act in ["Talk", "Stroll", "Own"]:
			scores[act] = float(scores[act]) + rule("more")


## Who stands at the carts, for Hearth.seen.
static func add_seen(s: GameSession, put_in: Callable) -> void:
	if not carts_here(s):
		return
	var n: int = 0
	var words: Array = table()["market"]["do"]
	for h: HeroData in _rng(s, 3).shuffled(Hearth.idle(s)):
		if n >= int(rule("at_stalls")):
			return
		put_in.call(h.hero_id, {"at": "stall", "n": n, "do": words[0], "why": words[1], "with": "", "what": "stall"})
		n += 1


static func says(s: GameSession, id: String) -> String:
	var over: Array = table()["market"]["over"]
	return over[posmod(DeterministicStream.hash_text(id) + s.clock.hours, over.size())]
