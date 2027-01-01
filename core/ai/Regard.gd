class_name Regard extends RefCounted
## What the people at home make of the Master: the picture they draw, what is said upwards in the evening, orders with and without a
## reason, one sentence a week on the wall, one apology, rules the Master broke, a gift, silence, and time away. Nobody is ever told
## a number. Words: data/regard.json.
##
## GameSession.hearth["you"], all of it optional:
##   bare      orders in a row without a reason     told: day of the last reason       silent: nobody asks any more
##   picture   {day, by, name, shape, dead, alive, says}
##   evening   {day, lines: [{who, text}]}
##   wrote     {day, text, kind}                    sorry: day, once and for all
##   broke     [{day, rule, text}]                  gifts: [{day, by, thing}]           month: the last one looked at
##   silence   {n, day, who}                        gone: the longest time away, in hours
##   guess     {a, b, x, y}                         how long the next absence is, says who
##   lead      {id, name, until}                    somebody may lead a floor alone

static func table() -> Dictionary:
	return Tables.table("regard")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func you(s: GameSession) -> Dictionary:
	return s.hearth.get("you", {})


static func _mine(s: GameSession) -> Dictionary:
	return s.hearth.get_or_add("you", {})


static func _rng(s: GameSession, n: int) -> DeterministicStream:
	return DeterministicStream.derive(s.root, "REGARD", s.clock.hours * 16 + n)


static func _pick(rng: DeterministicStream, ways: Array, fill: Dictionary) -> String:
	return str(rng.pick(ways)).format(fill)


static func _mean(s: GameSession, what: String) -> float:
	var sum: float = 0.0
	for h: HeroData in s.heroes:
		sum += float(h.get(what))
	return sum / maxf(1.0, s.heroes.size())


static func _died_since(s: GameSession, days: int) -> bool:
	return s.memorial.fallen.any(func(f: Dictionary) -> bool: return s.clock.day() - int(f["day"]) < days)


# ------------------------------------------------------------------ the hours

static func hour(s: GameSession) -> void:
	if s.heroes.is_empty():
		return
	_silence(s)
	_lead_due(s)
	match s.clock.hour_of_day():
		DilationClock.DAWN_HOUR:
			if int(you(s).get("bare", 0)) > 0 and s.clock.day() % 4 == 0:
				_mine(s)["bare"] = int(you(s)["bare"]) - 1       # it wears off when nobody is sent anywhere
		18:
			_month(s)
		20:
			wall_talk(s)
			_draw(s)
		21:
			_evening(s)


## What is said about the Master where people sit together, added to Hearth.spoken.
static func spoken(s: GameSession) -> Array:
	var t: int = s.clock.hour_of_day()
	var day: int = s.clock.day()
	var evening: Dictionary = you(s).get("evening", {})
	if int(evening.get("day", 0)) == day and t >= 20 and t <= 21:
		return evening["lines"] if t == 21 else evening.get("wall", [])
	return []


static func _evening(s: GameSession) -> void:
	var here: Array[HeroData] = Hearth.idle(s)
	if here.is_empty():
		return
	var rng: DeterministicStream = _rng(s, 1)
	here.sort_custom(func(a: HeroData, b: HeroData) -> bool: return a.loyalty < b.loyalty if a.loyalty != b.loyalty else a.hero_id < b.hero_id)
	var ways: Dictionary = table()["evening"]
	var lines: Array = []
	var used: Array[HeroData] = []
	var add: Callable = func(h: HeroData, kind: String) -> void:
		var near: Array[String] = s.bonds.bonded_partners(h.hero_id).filter(func(id: String) -> bool: return s.hero(id) != null)
		var can: Array = (ways[kind] as Array).filter(func(w: String) -> bool: return not near.is_empty() or not w.contains("{b}"))
		lines.append({"who": h.hero_id, "text": _pick(rng, can, {"a": h.given_name(), "b": s.hero(near[0]).given_name() if not near.is_empty() else ""})})
		used.append(h)
	if here[0].loyalty < 30.0:
		add.call(here[0], "curse")
	var best: HeroData = here[-1]
	for h: HeroData in here:
		best = h if h.has_trait("Devout") and best.loyalty < 75.0 else best
	if not used.has(best) and (best.has_trait("Devout") or best.loyalty >= 75.0):
		add.call(best, "pray")
	for h: HeroData in here:
		if not used.has(h) and h.loyalty >= 35.0 and h.loyalty < 75.0:
			add.call(h, "night")
			break
	var evening: Dictionary = _mine(s).get_or_add("evening", {})
	evening["day"] = s.clock.day()
	evening["lines"] = lines


# ------------------------------------------------------------------ the picture

## How they see whoever calls them, out of what was done. Nobody has seen a face.
static func shape(s: GameSession) -> String:
	var hard: bool = Deeds.all(s).any(func(d: Dictionary) -> bool: return d["kind"] in ["synthesis", "example", "word_broken"] and s.clock.day() - int(d["day"]) < 15)
	if _mean(s, "loyalty") < 32.0 or hard and _mean(s, "loyalty") < 60.0:
		return "teeth"
	if int((you(s).get("silence", {}) as Dictionary).get("n", 0)) >= 2 or s.clock.day() - int(you(s).get("long_day", -99)) < 7:
		return "chair"
	if int(you(s).get("bare", 0)) >= int(rule("bare")):
		return "eye"
	return "lantern" if s.clock.day() >= 10 and not _died_since(s, 10) and _mean(s, "loyalty") >= 55.0 else "hand"


static func _draw(s: GameSession) -> void:
	var old: Dictionary = you(s).get("picture", {})
	var now: String = shape(s)
	if s.clock.day() < 3 or not old.is_empty() and (s.clock.day() - int(old["day"]) < int(rule("redraw")) or now == old["shape"] and int(old["dead"]) == s.memorial.fallen.size()):
		return
	var here: Array[HeroData] = Hearth.idle(s)
	if here.is_empty():
		return
	var rng: DeterministicStream = _rng(s, 2)
	var by: HeroData = rng.pick(here)
	_mine(s)["picture"] = {"day": s.clock.day(), "by": by.hero_id, "name": by.given_name(), "shape": now, "dead": s.memorial.fallen.size(), "alive": s.heroes.size(),
		"says": _pick(rng, table()["drawn"][now], {"a": by.given_name()})}
	s.say(str(table()["first_drawn" if old.is_empty() else "redrawn"]))


# ------------------------------------------------------------------ orders and why

static func _true(s: GameSession, why: String) -> bool:
	match why:
		"tired":
			return _mean(s, "fatigue") >= 45.0
		"buried":
			return _died_since(s, 3)
		"cold":
			var over: Dictionary = SkyOver.over(s)
			return float(over["rain"]) > 0.6 or float(over["snow"]) > 0.5
		"floor":
			return s.floors_cleared < TowerGenerator.top_floor() and _mean(s, "level") < float(SideDoors.asks(s.floors_cleared + 1))
		"lost":
			return not s.memorial.fallen.is_empty() and not _died_since(s, 3)
		"hungry":
			return s.heroes.any(func(h: HeroData) -> bool: return h.hunger >= GameSession.HUNGRY)
		"calm":
			return s.everyone != "" and s.raid == null and s.citadel.rations > s.heroes.size() * 2.0
	return false


## Reasons that are true now: [{id, order, label}]. What is not true is not offered.
static func reasons(s: GameSession) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in table()["reasons"]:
		var r: Dictionary = table()["reasons"][id]
		if _true(s, id) and not out.any(func(o: Dictionary) -> bool: return o["order"] == r["order"]):
			out.append({"id": id, "order": r["order"], "label": r["label"]})
	return out


static func reason_problem(s: GameSession, what: String, why: String) -> String:
	if why == "":
		return ""
	var r: Dictionary = table()["reasons"].get(why, {})
	if r.is_empty() or r["order"] != what:
		return "That is no reason for it"
	return "" if _true(s, why) else "That is not so, and they know it"


## After an order to everybody that was carried out.
static func ordered(s: GameSession, what: String, why: String) -> void:
	_against_rules(s, what)
	if s.heroes.is_empty() or what == "work" and why == "":          # letting people go back to their own things needs no reason
		return
	var y: Dictionary = _mine(s)
	var rng: DeterministicStream = _rng(s, 3)
	var ways: Dictionary = table()["order"]
	var fill: Dictionary = {"a": (rng.pick(s.heroes) as HeroData).given_name()}
	if why != "":
		if y.get("silent", false):
			s.say(_pick(rng, ways["again"], fill), "good")
		y.erase("silent")
		y["bare"] = maxi(0, int(y.get("bare", 0)) - 2)
		y["told"] = s.clock.day()
		return
	if int(y.get("bare_day", 0)) == s.clock.day():
		return                                 # one day, one count, however often somebody presses
	y["bare_day"] = s.clock.day()
	var n: int = int(y.get("bare", 0)) + 1
	y["bare"] = mini(n, int(rule("bare")) + 2)
	if n == 1:
		s.say(_pick(rng, ways["first"], fill))
	elif n == 3:
		s.say(_pick(rng, ways["more"], fill))
	elif n >= int(rule("bare")) and not y.get("silent", false):
		y["silent"] = true
		s.say(_pick(rng, ways["silent"], fill), "bad")


## How much readier or less ready they are to say no to the day's work.
static func patience(s: GameSession) -> float:
	var y: Dictionary = you(s)
	if y.has("told") and s.clock.day() - int(y["told"]) <= int(rule("told_days")):
		return rule("told")
	return rule("silent") if y.get("silent", false) else 1.0


# ------------------------------------------------------------------ the wall

static func wall_problem(s: GameSession, text: String) -> String:
	if s.heroes.is_empty():
		return "There is nobody to read it"
	if text.strip_edges().length() < 2:
		return "Write something first"
	var last: Dictionary = you(s).get("wrote", {})
	var left: int = int(last.get("day", -99)) + int(rule("wall_days")) - s.clock.day()
	return "" if left <= 0 else "One sentence a week. Again in %d %s" % [left, "day" if left == 1 else "days"]


static func _sign(text: String) -> String:
	var low: String = text.to_lower()
	for kind: String in ["sorry", "thanks", "promise", "question"]:
		if (table()["signs"][kind] as Array).any(func(w: String) -> bool: return low.contains(w)):
			return kind
	return "loud" if text.length() > 6 and text == text.to_upper() and text != low else "plain"


static func write(s: GameSession, typed: String) -> Dictionary:
	var text: String = ""
	for c: String in typed.strip_edges().left(100):
		text += c if c.unicode_at(0) >= 32 else " "
	if wall_problem(s, text) != "":
		return s.no(wall_problem(s, text))
	_mine(s)["wrote"] = {"day": s.clock.day(), "text": text, "kind": _sign(text)}
	Household.post(s, "", text, "you")
	(Household.wall(s)[-1] as Dictionary)["name"] = "You"
	return {"ok": true, "reason": ""}


## The evenings after it: one of them says something about it, each evening somebody else.
static func wall_talk(s: GameSession) -> void:
	var w: Dictionary = you(s).get("wrote", {})
	var evening: Dictionary = _mine(s).get_or_add("evening", {})
	evening["day"] = s.clock.day()
	evening["lines"] = []
	evening["wall"] = []
	var here: Array[HeroData] = Hearth.idle(s)
	var since: int = s.clock.day() - int(w.get("day", -99))
	if here.size() < 2 or since > int(rule("talk_days")):
		return
	var rng: DeterministicStream = _rng(s, 4)
	var two: Array = rng.shuffled(here)
	var ways: Array = table()["wall"][w["kind"]]
	# in order, so that three evenings are not three times the same
	evening["wall"] = [{"who": two[0].hero_id, "text": str(ways[since % ways.size()]).format({"a": two[0].given_name(), "b": two[1].given_name(), "text": w["text"]})}]


# ------------------------------------------------------------------ once

static func sorry_problem(s: GameSession) -> String:
	return "You have said it. It cannot be said twice" if you(s).has("sorry") else "There is nobody to hear it" if s.heroes.is_empty() else s.busy()


## What was done before decides what it is worth. 0 to rules.sorry_most.
static func sorry_worth(s: GameSession) -> float:
	var n: float = 4.0
	for d: Dictionary in Deeds.all(s):
		n += float({"word_kept": 3, "wish_kept": 2, "word_broken": -4, "synthesis": -2, "example": -5}.get(d["kind"], 0))
	n += 2.0 * (you(s).get("gifts", []) as Array).size() - 1.0 * (you(s).get("broke", []) as Array).size() - float((you(s).get("silence", {}) as Dictionary).get("n", 0))
	n += 2.0 if patience(s) < 1.0 else 0.0
	return clampf(n, 0.0, rule("sorry_most"))


static func say_sorry(s: GameSession) -> Dictionary:
	if sorry_problem(s) != "":
		return s.no(sorry_problem(s))
	var worth: float = sorry_worth(s)
	_mine(s)["sorry"] = s.clock.day()
	for h: HeroData in s.heroes:
		h.add_loyalty(worth)
		h.add_stress(-worth * 0.5)
	var who: HeroData = s.heroes.reduce(func(a: HeroData, b: HeroData) -> HeroData: return b if b.loyalty < a.loyalty else a)
	s.say(str(table()["sorry"]["said"]))
	s.say(str(table()["sorry"]["much" if worth >= 9.0 else "some" if worth >= 3.0 else "little"]).format({"a": who.given_name()}), "good" if worth >= 3.0 else "plain")
	return {"ok": true, "reason": "", "worth": worth}


# ------------------------------------------------------------------ rules and promises

## The Master did what a rule of the house forbids. Once a day for each rule.
static func broke(s: GameSession, id: String, text: String = "") -> void:
	var list: Array = _mine(s).get_or_add("broke", [])
	if s.heroes.is_empty() or list.any(func(b: Dictionary) -> bool: return b["rule"] == id and int(b["day"]) == s.clock.day()):
		return
	list.append({"day": s.clock.day(), "rule": id, "text": text if text != "" else str(table()["broke"][id])})
	while list.size() > 12:
		list.pop_front()
	for h: HeroData in s.heroes:
		h.add_loyalty(-1.0)
	s.say(str(table()["broke"]["say"]).format({"a": (_rng(s, 5).pick(s.heroes) as HeroData).given_name()}), "bad")


static func _against_rules(s: GameSession, what: String) -> void:
	if what == "train" and House.stands(s.citadel, "easy_hand") and _mean(s, "fatigue") >= 55.0:
		broke(s, "easy_hand")
	if what == "rest" and House.stands(s.citadel, "hard_hand"):
		broke(s, "hard_hand")
	if what == "eat" and House.stands(s.citadel, "strict_rationing"):
		broke(s, "strict_rationing")


static func went_out(s: GameSession) -> void:
	if House.stands(s.citadel, "night_watch") and LobbyLife.night(s.clock.hour_of_day()):
		broke(s, "night_watch")


static func gave(s: GameSession) -> void:
	if House.stands(s.citadel, "even_shares"):
		broke(s, "even_shares")


## A rule of the house is taken down again within a few days.
static func withdrew(s: GameSession, id: String, since: int) -> void:
	var n: int = s.clock.day() - since
	if n < int(rule("broke_days")):
		broke(s, "withdrawn", str(table()["broke"]["withdrawn"]).format({"n": "1 day" if n == 1 else "%d days" % n, "rule": str(House.row(id)["name"]).to_lower()}))


## Everything the Master has promised and not done yet.
static func promises(s: GameSession) -> Array[String]:
	var out: Array[String] = []
	if Strike.on(s):
		out.append(Strike.line(s))
	if (s.citadel.revolt as Dictionary).has("word") and Revolt.line(s) != "":
		out.append(Revolt.line(s))
	if FairyWish.line(s) != "":
		out.append(FairyWish.line(s))
	var lead: Dictionary = you(s).get("lead", {})
	if not lead.is_empty():
		var left: int = maxi(1, int(lead["until"]) - s.clock.day())
		out.append("%s. %d %s left." % [str(table()["lead"]["label"]).format({"name": lead["name"]}), left, "day" if left == 1 else "days"])
	return out


static func kept(s: GameSession) -> Array[int]:
	var out: Array[int] = [0, 0]
	for d: Dictionary in Deeds.all(s):
		out[0] += int(d["kind"] == "word_kept")
		out[1] += int(d["kind"] == "word_broken")
	return out


# ------------------------------------------------------------------ a good month

static func _month(s: GameSession) -> void:
	var month: int = s.clock.day() / int(rule("month"))
	if month < 1 or s.clock.day() % int(rule("month")) != 0 or int(you(s).get("month", 0)) >= month:
		return
	_mine(s)["month"] = month
	if _died_since(s, int(rule("month"))) or _mean(s, "loyalty") < rule("gift_loyalty"):
		return
	var rng: DeterministicStream = _rng(s, 6)
	var had: Array = (you(s).get("gifts", []) as Array).map(func(g: Dictionary) -> String: return g["thing"])
	var fresh: Array = (table()["gifts"] as Array).filter(func(t: String) -> bool: return not had.has(t))
	if fresh.is_empty():
		return
	var by: HeroData = rng.pick(s.heroes)
	var thing: String = rng.pick(fresh)
	(_mine(s).get_or_add("gifts", []) as Array).append({"day": s.clock.day(), "by": by.given_name(), "thing": thing})
	s.say(str(table()["gift"]["say"]).format({"a": by.given_name(), "thing": thing}), "good")


# ------------------------------------------------------------------ no answer

const WAITS: Array[String] = ["dawn", "refusal", "injury", "clean", "wipe"]


## A question that is left lying for a day is answered by that. What the Tower or the whole house hangs on waits for as long as it takes.
static func _silence(s: GameSession) -> void:
	if s.decision.is_empty() or s.raid != null or not s.decision.has("asked") or s.clock.hours - int(s.decision["asked"]) < int(rule("unanswered")):
		return
	if not (Tables.table("events")["events"] as Array).any(func(e: Dictionary) -> bool: return e["id"] == s.decision["id"] and WAITS.has(e["when"]) and not e.has("step")):
		return
	var h: HeroData = s.hero(str(s.decision.get("subject", "")))
	if h != null:
		h.add_loyalty(-4.0)
		h.add_stress(4.0)
	for o: HeroData in s.heroes:
		if o != h:
			o.add_loyalty(-0.5)
	s.say(str(table()["unanswered"]["say" if h != null else "none"]).format({"a": h.given_name() if h != null else ""}), "bad")
	s.decision = {}
	var was: Dictionary = _mine(s).get("silence", {})
	_mine(s)["silence"] = {"n": int(was.get("n", 0)) + 1, "day": s.clock.day()}


static func answered(s: GameSession) -> void:
	var n: int = int((you(s).get("silence", {}) as Dictionary).get("n", 0))
	if n > 0:
		_mine(s)["silence"]["n"] = n - 1


# ------------------------------------------------------------------ away

## Whoever is still up says how long it will be this time.
static func leaves(s: GameSession) -> void:
	var here: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.persistent_injuries.is_empty())
	if here.size() < 2:
		return
	var rng: DeterministicStream = _rng(s, 7)
	var two: Array = rng.shuffled(here)
	var usual: float = float(you(s).get("usual", 8.0))
	_mine(s)["guess"] = {"a": two[0].hero_id, "b": two[1].hero_id, "x": maxi(1, roundi(usual * rng.range_f(0.4, 1.0))), "y": maxi(2, roundi(usual * rng.range_f(1.1, 2.6)) + 1)}


static func _long(hours: float) -> String:
	if hours >= 48.0:
		return "%d days" % roundi(hours / 24.0)
	return "%d hours" % roundi(hours) if roundi(hours) != 1 else "an hour"


## real: hours on the Master's own clock. Nobody holds it against anybody.
static func comes_back(s: GameSession, real: float) -> void:
	if real < rule("away_least") or s.heroes.is_empty():
		return
	if you(s).get("guess", {}).is_empty():
		leaves(s)
	var y: Dictionary = _mine(s)
	var text: Dictionary = table()["away"]
	y["usual"] = lerpf(float(y.get("usual", 8.0)), clampf(real, 1.0, 48.0), 0.4)
	var g: Dictionary = y.get("guess", {})
	y.erase("guess")
	if real >= rule("away_long"):
		y["long_day"] = s.clock.day()
		var glad: HeroData = s.heroes.reduce(func(a: HeroData, b: HeroData) -> HeroData: return b if b.loyalty > a.loyalty else a)
		s.say(str(text["long"]).format({"n": _long(real)}))
		glad.add_loyalty(3.0)
		glad.add_stress(-5.0)
		s.say(str(text["glad"]).format({"a": glad.given_name()}), "good")
		return
	var a: HeroData = s.hero(str(g.get("a", "")))
	var b: HeroData = s.hero(str(g.get("b", "")))
	if a == null or b == null:
		return
	var first: bool = absf(real - float(g["x"])) <= absf(real - float(g["y"]))
	var won: HeroData = a if first else b
	var lost: HeroData = b if first else a
	Hearth._owe(s, lost.hero_id, won.hero_id, _rng(s, 8), false)
	s.say(str(text["won"]).format({"n": _long(real), "a": won.given_name(), "b": lost.given_name(), "x": _long(float(g["x" if first else "y"])), "y": _long(float(g["y" if first else "x"]))}))


## Nothing that was due runs out while nobody was there to do anything about it.
static func wait_for_you(s: GameSession, hours: int) -> void:
	s.hearth["waited"] = int(s.hearth.get("waited", 0)) + hours
	if s.decision.has("asked"):
		s.decision["asked"] = int(s.decision["asked"]) + hours
	if Strike.on(s) and int(s.strike["until"]) == 0:
		s.strike["due"] = int(s.strike["due"]) + hours
	if you(s).has("lead"):
		_mine(s)["lead"]["until"] = int(you(s)["lead"]["until"]) + ceili(hours / 24.0)


# ------------------------------------------------------------------ somebody else leads

## Somebody who has been up often enough asks to lead once without a word from above.
static func wants_lead(s: GameSession, people: Array) -> Dictionary:
	if s.floors_cleared < 2 or you(s).has("lead"):
		return {}
	for h: HeroData in people:
		if h.expeditions >= 4 and h.loyalty >= rule("lead_loyalty") and h.composure >= 50.0 and h.persistent_injuries.is_empty() and not h.feats.has("led") and not h.has_trait("Timid"):
			return CourtyardEvents._event(h)
	return {}


static func answers_lead(s: GameSession, e: Dictionary, h: HeroData) -> void:
	if e.has("lead") and h != null:
		_mine(s)["lead"] = {"id": h.hero_id, "name": h.given_name(), "until": s.clock.day() + int(rule("lead_days"))}


static func _lead_due(s: GameSession) -> void:
	var l: Dictionary = you(s).get("lead", {})
	if l.is_empty():
		return
	if s.hero(l["id"]) == null:
		_mine(s).erase("lead")
	elif s.clock.day() > int(l["until"]) and s.raid == null:
		_mine(s).erase("lead")
		s.hero(l["id"]).add_loyalty(-7.0)
		Deeds.note(s, "word_broken", [l["id"]])
		s.say(str(table()["lead"]["broken"]).format({"name": l["name"]}), "bad")


## After an expedition: whoever had the command to the end has led.
static func after(s: GameSession, r: Dictionary) -> void:
	var c: Dictionary = s.raid.mind.get("command", {})
	if c.is_empty():
		return
	var h: HeroData = s.hero(c["id"])
	r["led"] = {"id": c["id"], "name": c["name"], "did": c["did"], "back": c["back"]}
	if h == null or c["back"]:
		return
	h.feats["led"] = s.clock.day()
	h.add_loyalty(4.0)
	var l: Dictionary = you(s).get("lead", {})
	if l.get("id", "") == h.hero_id:
		_mine(s).erase("lead")
		h.add_loyalty(6.0)
		Deeds.note(s, "word_kept", [h.hero_id])
		s.say(str(table()["lead"]["kept"]).format({"name": h.given_name()}), "good")
