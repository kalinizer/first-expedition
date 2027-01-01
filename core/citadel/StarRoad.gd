class_name StarRoad extends RefCounted
## The long way up, and what makes it shorter: what a star costs, what somebody can take along into the chamber, the writs for a
## summons of at least so many stars, and the hard climb that pays for all of it. Numbers and words: data/star_road.json.
## GameSession.ways: {oil: lamps, blank: Unlit Stars, writs: {star: how many}, dry: summons since the last three stars, hard: {floor: day of the first hard clear}}

const LINE: String = "line"            # the walls lined with stones: steadier
const OIL: String = "oil"              # one dark room is forgiven, if it comes to that
const BLANK: String = "blank"          # past the most they had in them, by one star


static func table() -> Dictionary:
	return Tables.table("star_road")


static func count(s: GameSession, what: String) -> int:
	return int(s.ways.get(what, 0))


static func writs(s: GameSession, star: int) -> int:
	return int((s.ways.get("writs", {}) as Dictionary).get(star, 0))


# ------------------------------------------------------------------ one more star

static func price(h: HeroData) -> int:
	var p: Array = table()["price"]
	return int(p[clampi(h.star_rank - 1, 0, p.size() - 1)])


static func line_price(h: HeroData) -> int:
	return ceili(price(h) * float(table()["line"]["share"]))


static func cost(h: HeroData, along: PackedStringArray) -> int:
	return price(h) + (line_price(h) if along.has(LINE) else 0)


static func at_limit(h: HeroData) -> bool:
	return h.star_rank < 6 and h.growth_ceiling <= h.star_rank


## "" when they can take all of it with them.
static func problem(s: GameSession, h: HeroData, along: PackedStringArray) -> String:
	for w: String in along:
		if w not in [LINE, OIL, BLANK] or along.count(w) > 1:
			return "There is nothing like that to take along"
	if along.has(OIL) and count(s, "oil") < 1:
		return "There is no lamp oil"
	if along.has(BLANK) and count(s, "blank") < 1:
		return "There is no Unlit Star"
	if along.has(BLANK) and not at_limit(h):
		return "They still have further to go by themselves"
	if s.citadel.stones < cost(h, along):
		return "Needs %d Attribute Stones (have %d)" % [cost(h, along), s.citadel.stones]
	return ""


static func steadier(along: PackedStringArray) -> float:
	return float(table()["line"]["grit"]) if along.has(LINE) else 0.0


## What anybody can see about how this will go, the worst first: [{id, text}]. Never empty.
static func signs(h: HeroData) -> Array[Dictionary]:
	var ids: Array[String] = []
	if at_limit(h):
		ids.append("limit")
	if not h.persistent_injuries.is_empty():
		ids.append("hurt")
	if h.stress >= 35.0:
		ids.append("stress")
	if h.composure < 45.0:
		ids.append("composure")
	if h.sanity < 75.0:
		ids.append("sanity")
	if h.skill_level(h.main_skill()) <= 5:
		ids.append("skill")
	if ids.is_empty():
		ids.append("none")
	var out: Array[Dictionary] = []
	for id: String in ids:
		out.append({"id": id, "text": str(table()["signs"][id])})
	return out


# ------------------------------------------------------------------ who the ring gives

## The banner a writ goes by, and back: "writ_4" is 4, 0 for anything else.
static func writ_star(banner: String) -> int:
	return int(banner.trim_prefix("writ_")) if banner in ["writ_3", "writ_4"] else 0


## The fewest stars the next one through an ordinary banner has.
static func least(s: GameSession) -> int:
	return 3 if until_sure(s) <= 1 else 1


static func until_sure(s: GameSession) -> int:
	return maxi(1, int(table()["streak"]) - count(s, "dry"))


static func came(s: GameSession, h: HeroData) -> void:
	if h.star_rank >= 3 and until_sure(s) <= 1:
		s.say(words("streak"), "good")
	s.ways["dry"] = 0 if h.star_rank >= 3 else count(s, "dry") + 1


static func add_writ(s: GameSession, star: int, n: int) -> void:
	var w: Dictionary = s.ways.get_or_add("writs", {})
	w[star] = maxi(0, int(w.get(star, 0)) + n)


# ------------------------------------------------------------------ the hard climb

## "" when this floor can be climbed the hard way.
static func hard_problem(s: GameSession, floor_num: int, mission: String, two_stairs: bool) -> String:
	if floor_num < int(table()["hard"]["from_floor"]) or SideDoors.is_door(floor_num):
		return "There is no harder way up here"
	if mission != "" or two_stairs:
		return "The hard climb is for one squad that goes to clear the floor"
	return ""


static func is_hard(raid: CombatSimulator) -> bool:
	return raid != null and bool(raid.mind.get("hard", false))


## The same floor, and everybody on it stronger. Called before the fight is set up, and again when a saved one is opened.
static func harden(bp: FloorBlueprint) -> FloorBlueprint:
	bp.might *= float(table()["hard"]["might"])
	return bp


static func times(raid: CombatSimulator, what: String) -> float:
	return float(table()["hard"][what]) if is_hard(raid) else 1.0


## What the first hard clear of this floor still gives: {oil, blank}, {} when that is behind you.
static func first_hard(s: GameSession, floor_num: int) -> Dictionary:
	if (s.ways.get("hard", {}) as Dictionary).has(floor_num):
		return {}
	var t: Dictionary = table()["hard"]
	return {"oil": int(t["oil"]), "blank": int(floor_num >= int(t["blank_from"]) and (table()["oil_floors"] as Array).has(float(floor_num)))}


## A floor of the Tower was cleared. Lines for the report go into r["brought"].
static func after(s: GameSession, r: Dictionary, floor_num: int, first_clear: bool) -> void:
	var lines: Array[String] = []
	var oil: int = 0
	var blank: int = 0
	if first_clear:
		oil += int((table()["oil_floors"] as Array).has(float(floor_num)))
		var star: int = int((table()["writs"] as Dictionary).get(str(floor_num), 0))
		if star > 0:
			add_writ(s, star, 1)
			lines.append(words("writ", {"star": star}))
	if is_hard(s.raid):
		var got: Dictionary = first_hard(s, floor_num)
		oil += int(got.get("oil", 0))
		blank += int(got.get("blank", 0))
		if not got.is_empty():
			(s.ways.get_or_add("hard", {}) as Dictionary)[floor_num] = s.clock.day()
	if oil > 0:
		s.ways["oil"] = count(s, "oil") + oil
		lines.append(words("oil", {"floor": floor_num}))
	if blank > 0:
		s.ways["blank"] = count(s, "blank") + blank
		lines.append(words("blank", {"floor": floor_num}))
	if not lines.is_empty():
		r["brought"] = lines
		for l: String in lines:
			s.say(l, "good")


## An account from before there was any of this gets what its floors would have given.
static func catch_up(s: GameSession) -> void:
	for f: int in range(1, s.floors_cleared + 1):
		if (table()["oil_floors"] as Array).has(float(f)):
			s.ways["oil"] = count(s, "oil") + 1
		var star: int = int((table()["writs"] as Dictionary).get(str(f), 0))
		if star > 0:
			add_writ(s, star, 1)
	if not s.ways.is_empty():
		s.say(words("old"), "good")


static func words(key: String, more: Dictionary = {}) -> String:
	return str(table()["text"][key]).format(more)
