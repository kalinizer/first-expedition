class_name Reading extends RefCounted
## What people expect the Master to do, and what they do about it before the Master has decided. Everybody keeps their own count of what
## they saw: called back or not, waited for or not, the hurt left at home or not, a word kept or not, the Pad. Whoever was at home has
## it from others and counts it for less, and a newcomer is told what the house thinks. When somebody is sure, they act on it (see parts,
## which the fight and the screens both read through Bearing). When it then comes the other way, that weighs more than being right, so
## nobody is judged for ever. Nothing here is chance. Words and numbers in data/reading.json.
##   HeroData.reads     habit -> [good, bad, day, times they saw it themselves]
##   HeroData.feats.hid the day since when they hide a small wound
##   GameSession.offer  {} or {who, for, until}: you said that nobody hurt goes up


static func table() -> Dictionary:
	return Tables.table("reading")


static func rules() -> Dictionary:
	return table()["rules"]


static func words(key: String) -> String:
	return str(table()["text"][key])


# ------------------------------------------------------------------ what they think

## "good", "bad" or "" while they are not sure.
static func expects(h: HeroData, habit: String) -> String:
	var n: Array = h.reads.get(habit, [])
	if n.is_empty() or float(n[0]) + float(n[1]) < float(rules()["least"]):
		return ""
	var good: float = (float(n[0]) + 0.5) / (float(n[0]) + float(n[1]) + 1.0)
	var how: String = "good" if good >= float(rules()["sure"]) else "bad" if good <= 1.0 - float(rules()["sure"]) else ""
	return how if how != "" and not _row(habit, how).is_empty() else ""


static func _row(habit: String, how: String) -> Dictionary:
	return (table()["habits"][habit] as Dictionary).get(how, {})


## Everything they are sure of, the surest first: [{habit, how, n}]
static func sure(h: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for habit: String in table()["habits"]:
		var how: String = expects(h, habit)
		if how != "" and not (habit == "pad" and h.star_rank > 2):         # nobody puts a three-star on it
			out.append({"habit": habit, "how": how, "n": absf(float(h.reads[habit][0]) - float(h.reads[habit][1]))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["n"] > b["n"] if a["n"] != b["n"] else a["habit"] < b["habit"])
	return out


static func _friend(s: GameSession, h: HeroData, squad: Array) -> HeroData:
	for id: String in s.bonds.bonded_partners(h.hero_id):
		if s.hero(id) != null and squad.has(id):
			return s.hero(id)
	return null


## For Bearing: what it does to them up there.
static func parts(s: GameSession, h: HeroData, squad: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in sure(h).slice(0, int(rules()["most"])):
		var row: Dictionary = _row(e["habit"], e["how"])
		var part: Dictionary = (row.get("part", {}) as Dictionary).duplicate()
		var friend: HeroData = _friend(s, h, squad) if row.has("with") else null
		if friend != null:
			part["guard"] = friend.hero_id
		part["text"] = str(row["with" if friend != null else "does"]).format({"effects": Bearing.words(part), "friend": friend.given_name() if friend != null else ""})
		out.append(part)
	return out


static func line(h: HeroData, e: Dictionary) -> String:
	return words("line").format({"who": h.given_name(), "thinks": _row(e["habit"], e["how"])["thinks"]})


## The one thing to know before the door: {} or {text, how}. What somebody fears comes before what somebody trusts.
static func at_the_door(s: GameSession, squad: Array) -> Dictionary:
	var best: Dictionary = {}
	var most: float = 0.0
	for id: String in squad:
		var h: HeroData = s.hero(id)
		for e: Dictionary in sure(h) if h != null else [] as Array[Dictionary]:
			var worth: float = float(e["n"]) + (100.0 if e["how"] == "bad" else 0.0)
			if worth > most and e["habit"] != "pad":
				most = worth
				best = {"text": line(h, e), "how": e["how"]}
	return best


## For their page: [{text, why, how}]
static func about(h: HeroData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in sure(h):
		var n: int = int(h.reads[e["habit"]][3])
		var row: Dictionary = _row(e["habit"], e["how"])
		out.append({"how": e["how"], "text": str(row["thinks"]).left(1).to_upper() + str(row["thinks"]).substr(1),
			"why": words("heard") if n == 0 else words("seen").format({"proof": row["proof"], "times": words("once") if n == 1 else words("often").format({"n": n})})})
	return out


# ------------------------------------------------------------------ what they saw

## One thing the Master did, as this person counts it. Returns "" or what is said when it was not what they thought.
static func count(s: GameSession, h: HeroData, habit: String, good: bool, weight: float) -> String:
	var n: Array = h.reads.get_or_add(habit, [0.0, 0.0, 0, 0])
	var thought: String = expects(h, habit)
	var surprised: bool = thought != "" and (thought == "good") != good
	var mine: int = 0 if good else 1
	if surprised and weight >= 1.0:
		n[1 - mine] = float(n[1 - mine]) * float(rules()["turn"])
		weight *= float(rules()["surprise"])
	elif weight >= 1.0:
		n[1 - mine] = float(n[1 - mine]) * float(rules()["wears"])
	n[mine] = minf(float(n[mine]) + weight, float(rules()["deepest"]))      # a long story does not make anybody deaf to the next page
	n[2] = s.clock.day()
	n[3] = int(n[3]) + int(weight >= 1.0)
	if not surprised or weight < 1.0:
		return ""
	h.add_loyalty(float(rules()["loyalty"][mine]))
	h.add_stress(float(rules()["stress"][mine]))
	return str((table()["habits"][habit] as Dictionary).get("wrong_good" if good else "wrong_bad", "")).format({"who": h.given_name()})


## Something everybody hears of. there: who saw it with their own eyes.
static func seen(s: GameSession, habit: String, good: bool, there: Array, r: Dictionary = {}) -> void:
	for h: HeroData in s.heroes:
		var said: String = count(s, h, habit, good, 1.0 if there.has(h.hero_id) else float(rules()["home"]))
		if said == "":
			continue
		if r.is_empty():
			s.say(said, "good" if good else "bad")
		else:
			(r.get_or_add("read", []) as Array).append({"text": said, "good": good})


## Somebody new is told what the house thinks.
static func arrive(s: GameSession, h: HeroData) -> void:
	for habit: String in table()["habits"]:
		var sum: Array = [0.0, 0.0]
		var all: int = 0
		for o: HeroData in s.heroes:
			if o != h and o.reads.has(habit):
				sum[0] += float(o.reads[habit][0])
				sum[1] += float(o.reads[habit][1])
				all += 1
		if all > 0:
			var most: float = maxf(0.001, float(sum[0]) + float(sum[1])) / all
			var by: float = minf(float(rules()["told"]), float(rules()["told_most"]) / most) / all
			h.reads[habit] = [float(sum[0]) * by, float(sum[1]) * by, s.clock.day(), 0]


## After a fight, while the raid is still there.
static func after(s: GameSession, r: Dictionary) -> void:
	var there: Array = r["survivors"]
	var called: bool = s.raid.ctl.evac_called
	var shut: bool = (r["timeline"] as Array).any(func(e: Dictionary) -> bool: return e["kind"] == "death" and str(e["killer"]) == "the closing portal")
	var fell: int = (r["timeline"] as Array).filter(func(e: Dictionary) -> bool: return e["kind"] == "death" and str(e["killer"]) != "the closing portal").size()
	var lost: bool = fell > 0 and r["outcome"] != "clear" or fell > 1      # one death in a fight that was won: nobody would have turned back
	if called or lost:
		seen(s, "back", called, there, r)
	if called:
		seen(s, "wait", not shut, there, r)
	var went_hurt: bool = s.raid_start.keys().any(func(id: String) -> bool: return not ((s.raid_start[id] as Dictionary).get("wounds", []) as Array).is_empty())
	var well: int = 0
	var hurt: int = 0
	for h: HeroData in s.heroes:
		if not s.raid_start.has(h.hero_id):
			hurt += int(not h.persistent_injuries.is_empty())
			well += int(h.persistent_injuries.is_empty() and h.fatigue < 70.0 and h.stress < 70.0)
	if went_hurt and well > 0:
		seen(s, "hurt", false, there, r)
		if not s.offer.is_empty():
			var who: HeroData = s.hero(str(s.offer["who"]))
			s.offer = {}
			seen(s, "word", false, there, r)
			s.say(words("broke_hurt").format({"who": who.given_name() if who != null else "Somebody"}), "bad")
	elif not went_hurt and hurt > 0:
		seen(s, "hurt", true, there, r)


## After their wounds are known: who would rather not say. Only small ones, and it can be seen.
static func wounds(s: GameSession, r: Dictionary) -> void:
	for id: String in r["injured"]:
		var h: HeroData = s.hero(id)
		if h == null or h.persistent_injuries.size() != 1 or h.wound_grade(r["injured"][id]) > Wounds.LIGHT:
			continue
		match expects(h, "hurt"):
			"bad":
				if str(s.decision.get("subject", "")) != id:
					h.feats["hid"] = s.clock.day()
					if h.station == "infirmary":
						h.station = "barracks"
					s.say(words("hides").format({"who": h.given_name()}))
			"good":
				s.say(words("tells").format({"who": h.given_name()}))
				s._mend(h, 10.0, true)


static func hides(h: HeroData) -> bool:
	return h.feats.has("hid") and not h.persistent_injuries.is_empty()


## The Master saw it. That is the end of the hiding, and of some of the reason for it.
static func noticed(s: GameSession, h: HeroData) -> void:
	if not hides(h):
		return
	h.feats.erase("hid")
	count(s, h, "hurt", true, 1.0)
	s.say(words("noticed").format({"who": h.given_name()}), "good")


# ------------------------------------------------------------------ mornings

static func dawn(s: GameSession) -> void:
	for h: HeroData in s.heroes:
		for habit: String in h.reads:
			h.reads[habit][0] = float(h.reads[habit][0]) * float(rules()["fade"])
			h.reads[habit][1] = float(h.reads[habit][1]) * float(rules()["fade"])
		if h.feats.has("hid") and (h.persistent_injuries.is_empty() or s.clock.day() - int(h.feats["hid"]) >= 1 and not (s.raid != null and s.raid_squad.has(h.hero_id))):
			h.feats.erase("hid")
			if not h.persistent_injuries.is_empty():
				var by: HeroData = _friend(s, h, s.heroes.map(func(o: HeroData) -> String: return o.hero_id))
				s.say(words("found").format({"who": h.given_name(), "friend": by.given_name() if by != null else "Somebody"}))
				s._to_cot(h)
	if not s.offer.is_empty() and s.clock.day() >= int(s.offer["until"]):
		var who: HeroData = s.hero(str(s.offer["who"]))
		var both: Array = [s.offer["who"], s.offer["for"]]
		s.offer = {}
		seen(s, "hurt", true, both)
		seen(s, "word", true, both)
		s.say(words("kept_hurt").format({"who": who.given_name() if who != null else "Somebody"}), "good")


## Somebody who expects the hurt to be sent up offers to go instead, before anybody has been asked.
static func asks(s: GameSession) -> Dictionary:
	if not s.offer.is_empty() or s.days_since("read_offer") < int(rules()["offer_gap"]):
		return {}
	for h: HeroData in s.heroes:
		if expects(h, "hurt") != "bad" or not h.persistent_injuries.is_empty() or h.loyalty < 30.0 or h.fatigue > 60.0 or Enough.stopped(h):
			continue
		var hurt: Array = s.heroes.filter(func(o: HeroData) -> bool: return o != h and not o.persistent_injuries.is_empty())
		if hurt.is_empty():
			return {}
		var mine: HeroData = _friend(s, h, hurt.map(func(o: HeroData) -> String: return o.hero_id))
		var out: Dictionary = CourtyardEvents._event(h, mine if mine != null else hurt[0])
		out["id"] = "read_offer"
		return out
	return {}


static func answered(s: GameSession, e: Dictionary, subject: HeroData, friend: HeroData) -> void:
	if not e.has("read") or subject == null or friend == null:
		return
	match str(e["read"]):
		"nobody":
			s.offer = {"who": subject.hero_id, "for": friend.hero_id, "until": s.clock.day() + int(rules()["promise"])}
		"you":
			count(s, friend, "hurt", true, 1.0)
		"silent":
			count(s, subject, "hurt", false, 1.0)
			count(s, friend, "hurt", false, 1.0)


## For the wall, when somebody died while nobody was called back: what they had thought of you.
static func for_the_wall(s: GameSession, h: HeroData) -> String:
	if s.raid == null or s.raid.ctl.evac_called:
		return ""
	var thought: String = expects(h, "back")
	return words("wall_" + thought) if thought != "" else ""
