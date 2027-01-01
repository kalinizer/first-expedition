class_name KnownMasters extends RefCounted
## Three of the 24 Masters are people you know. Whoever you send away goes to one of them, and is met again.
## Who they are follows from the seed; only how you stand with them is kept: GameSession.known, name -> {regard -3..3, met day}.
## Words and numbers in data/known.json.

const KNOWN: int = 3
const FROM_FLOOR: int = 1                # nobody writes to a lobby that has not cleared anything
const AWAY: int = 6                      # days before somebody you sent away is seen again
static var _of_root: Dictionary = {}     # the last account asked about, so that a morning does not draw 24 people ten times


static func table() -> Dictionary:
	return Tables.table("known")


## The three, as rows of RivalMasters.roster() with habit and first beside.
static func three(root: int) -> Array[Dictionary]:
	if _of_root.get("root") == root and _of_root.has("three"):
		return _of_root["three"]
	var rng: DeterministicStream = DeterministicStream.derive(root, "RIVALS", 4000)
	var all: Array[Dictionary] = RivalMasters.roster(root)
	var kinds: Array = rng.shuffled((Tables.table("rivals")["doctrines"] as Dictionary).keys())
	var out: Array[Dictionary] = []
	for kind: String in kinds.slice(0, KNOWN):
		var row: Dictionary = (rng.pick(all.filter(func(r: Dictionary) -> bool: return r["doctrine"] == kind)) as Dictionary).duplicate()
		row.merge(rng.pick(table()["people"][kind]))
		out.append(row)
	_of_root = {"root": root, "three": out}
	return out


## The one of that name, {} for one of the other 21.
static func who(root: int, called: String) -> Dictionary:
	for r: Dictionary in three(root):
		if r["name"] == called:
			return r
	return {}


static func regard(s: GameSession, called: String) -> int:
	return int((s.known.get(called, {}) as Dictionary).get("regard", 0))


static func change(s: GameSession, called: String, by: int) -> void:
	if by == 0 or who(s.root, called).is_empty():
		return
	var most: int = int(table()["regard"]["most"])
	var row: Dictionary = s.known.get(called, {})
	row["regard"] = clampi(regard(s, called) + by, -most, most)
	s.known[called] = row


## How they stand with you, in words.
static func manner(s: GameSession, called: String) -> String:
	return (table()["regard"]["words"] as Array)[regard(s, called) + int(table()["regard"]["most"])]


## Gems for a contract. Whoever likes you pays more.
static func gems(s: GameSession, called: String) -> int:
	return roundi(TraineeDispatch.GEMS * (1.0 + float(table()["regard"]["gems"]) * regard(s, called)))


## Everybody they have of yours.
static func has_of_yours(s: GameSession, called: String) -> Array[String]:
	var out: Array[String] = []
	for g: Dictionary in s.sent_away:
		if g["rival"] == called:
			out.append(str(g["name"]).get_slice(" ", 0))
	return out


static func gone(s: GameSession, id: String) -> Dictionary:
	for g: Dictionary in s.sent_away:
		if g["id"] == id:
			return g
	return {}


# ------------------------------------------------------------------ mornings

## master_first, met_again and their_champion of data/events.json. people is already shuffled.
static func find(id: String, s: GameSession, people: Array) -> Dictionary:
	if s.floors_cleared < FROM_FLOOR:
		return {}
	if id == "master_first":
		if not s.shows_from(RivalMasters.BOARD_FROM):      # no letters from Masters whose board is not there yet
			return {}
		for m: Dictionary in three(s.root):
			if not (s.known.get(m["name"], {}) as Dictionary).has("met"):
				return CourtyardEvents._event(null, null, {"rival": m["name"], "habit": m["habit"], "letter": str(m["first"]).format({"fairy": Tables.word("fairy")})})
		return {}
	for g: Dictionary in s.sent_away:
		var champion: bool = g["doctrine"] == "Synthesis Grinder"
		if g.has("met") or not g.has("hero") or champion != (id == "their_champion") or s.clock.day() - int(g["day"]) < AWAY or s.left.get("id", "") == g["id"]:
			continue
		var h: HeroData = _knew(s, g, people)
		var v: Dictionary = {"who": str(g["name"]).get_slice(" ", 0), "gone_id": g["id"], "rival": g["rival"], "price": price(s, g)}
		if not champion:
			v["scene"] = str(table()["meets"][g["doctrine"]]).format(v)
		return CourtyardEvents._event(h, null, v)
	return {}


## Whoever was closest to them, or else somebody who was here at the time, or else anybody.
static func _knew(s: GameSession, g: Dictionary, people: Array) -> HeroData:
	if s.hero(str(g.get("friend", ""))) != null:
		return s.hero(g["friend"])
	for h: HeroData in people:
		if h.arrived_day <= int(g["day"]):
			return h
	return people[0]


## What they want for giving somebody back.
static func price(s: GameSession, g: Dictionary) -> int:
	var h: HeroData = HeroData.from_dict(g["hero"])
	return roundi(CourtyardEvents.price_of(h) * float(table()["regard"]["back"]) * (1.0 - float(table()["regard"]["price"]) * regard(s, g["rival"])) / 10.0) * 10


## What an answer does beyond the numbers of data/events.json.
static func answered(s: GameSession, e: Dictionary, id: String, values: Dictionary) -> void:
	var called: String = str(values.get("rival", ""))
	if id == "master_first":
		var row: Dictionary = s.known.get(called, {})
		row["met"] = s.clock.day()
		s.known[called] = row
	if e.has("regard"):
		change(s, called, int(e["regard"]))
	var g: Dictionary = gone(s, str(values.get("gone_id", "")))
	if g.is_empty():
		return
	if id == "met_again" or id == "their_champion":
		g["met"] = s.clock.day()
	if e.has("home"):
		s.citadel.gold = maxi(0, s.citadel.gold - int(values["price"]))
		Reputation.note(s, "taken")
		come_home(s, g)


## Back on the roster as who they were, a little further on, and with whoever they were close to.
static func come_home(s: GameSession, g: Dictionary) -> HeroData:
	var h: HeroData = HeroData.from_dict(g["hero"])
	s.sent_away.erase(g)
	RivalLife.left_them(s, h, g["rival"])
	for i: int in (s.clock.day() - int(g["day"])) / 4:
		h.gain_xp(h.xp_to_next())
	h.station = "barracks"
	h.add_feat("came_back")              # nobody is sent away twice
	h.stress = 45.0
	h.fatigue = 40.0
	h.loyalty = clampf(h.loyalty - 10.0, 25.0, 60.0)          # you did send them away
	h.remember({"kind": "came_back", "day": s.clock.day(), "who": g["rival"], "who_id": g["rival"]})
	s.heroes.append(h)
	s.say(str(table()["back"]).format({"who": h.given_name(), "rival": g["rival"]}), "good")
	var dead: Dictionary = s.memorial.of(str(g.get("friend", "")))
	var o: HeroData = s.hero(str(g.get("friend", "")))
	if o != null:
		s.bonds.bind(h, o, "bonded", "Came Back", str(table()["asked_here"]).format({"who": h.given_name(), "friend": o.given_name()}))
		o.add_stress(-20.0)
		o.add_loyalty(10.0)
		s.mourning.erase(o.hero_id)
		s.grief_for.erase(o.hero_id)
	elif not dead.is_empty():
		h.add_stress(20.0)
		s.say(str(table()["asked_dead"]).format({"who": h.given_name(), "friend": str(dead["name"]).get_slice(" ", 0)}), "bad")
	return h
