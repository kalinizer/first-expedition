class_name Holdings extends RefCounted
## Who a side is made of and what it lives on. A side has people and stores. Its home and the floors it holds feed it every day, the people
## eat, and what is left over is stored or draws more people in. So a side that takes floors grows, one that loses them shrinks, wars cost
## both, and whoever is hungry takes, robs and signs things sooner. How strong a side is (Moves.power) is how many people it has.
## GameSession.lore.moves.keep: {side: {men, store, home, hungry}}, whole numbers, written from the first dawn on. Before that, and in
## older saves, it follows from the strength the side had. Numbers and words in data/moves.json under "keep".


static func table() -> Dictionary:
	return Moves.table()["keep"]


## What a side has, without writing anything down.
static func of(s: GameSession, side: String) -> Dictionary:
	var kept: Dictionary = (Moves.book(s).get("keep", {}) as Dictionary).get(side, {})
	if not kept.is_empty():
		return kept
	var men: int = _strength_before(s, side) * int(table()["men"])
	return {"men": men, "store": men * int(table()["days"]), "home": men - int(table()["floor"]) * mini(floors(s, side), 2), "hungry": 0}


static func _strength_before(s: GameSession, side: String) -> int:
	return clampi(int(Lore.annals(s)["sides"][side]["power"]) + int((Moves.book(s).get("power", {}) as Dictionary).get(side, 0)), 1, 8)


## The same, to be changed.
static func _mine(s: GameSession, side: String) -> Dictionary:
	var all: Dictionary = (s.lore["moves"] as Dictionary).get_or_add("keep", {})
	if not all.has(side):
		all[side] = of(s, side)
	return all[side]


static func floors(s: GameSession, side: String) -> int:
	return range(1, s.highest_open_floor() + 1).filter(func(f: int) -> bool: return Moves.holder(s, f) == side).size()


static func income(s: GameSession, side: String) -> int:
	var home: int = maxi(int(table()["least"]), int(of(s, side)["home"]))
	return (int(home * float(table()["lean"])) if lean(s, side) else home) + int(table()["floor"]) * floors(s, side)


## The days between two harvests. They come round for everybody, and not for all at once, so there is always somebody with something to give.
static func lean(s: GameSession, side: String) -> bool:
	var year: int = int(table()["year"])
	return (s.clock.day() + DeterministicStream.hash_text("%d %s" % [s.root, side]) % year) % year < int(table()["lean_days"])


static func power(s: GameSession, side: String) -> int:
	return clampi(roundi(float(of(s, side)["men"]) / float(table()["men"])), 1, 8)


static func days_left(s: GameSession, side: String) -> int:
	var has: Dictionary = of(s, side)
	return int(has["store"]) / maxi(1, int(has["men"]))


static func hungry(s: GameSession, side: String) -> bool:
	return int(of(s, side)["hungry"]) > 0


static func change(s: GameSession, side: String, men: int, store: int = 0) -> void:
	var has: Dictionary = _mine(s, side)
	has["men"] = clampi(int(has["men"]) + men, int(table()["fewest"]), int(table()["most"]))
	has["store"] = clampi(int(has["store"]) + store, 0, int(has["men"]) * int(table()["full"]))


# ------------------------------------------------------------------ a day

static func dawn(s: GameSession) -> void:
	var sides: Array = (Lore.annals(s)["sides"] as Dictionary).keys()
	for side: String in sides:
		_mine(s, side)
	for side: String in sides:
		var has: Dictionary = _mine(s, side)
		has["store"] = int(has["store"]) + income(s, side) - int(has["men"])
	for side: String in sides:
		var has: Dictionary = _mine(s, side)
		if int(has["store"]) < 0:                  # whoever signed with them shares, as long as it does not hurt
			for friend: String in Moves.friends(s, side):
				var theirs: Dictionary = _mine(s, friend)
				var gives: int = clampi(int(theirs["store"]) - int(theirs["men"]) * int(table()["shares_from"]), 0, -int(has["store"]))
				theirs["store"] = int(theirs["store"]) - gives
				has["store"] = int(has["store"]) + gives
		if int(has["store"]) < 0:
			has["store"] = 0
			has["hungry"] = int(has["hungry"]) + 1
			_leave(s, side, sides)
			continue
		if int(has["hungry"]) > 0 and int(has["store"]) >= int(has["men"]):
			has["hungry"] = 0
		if int(has["store"]) > int(has["men"]) * int(table()["draws_from"]):
			change(s, side, 1)                      # there is enough here, and word of that gets about
		change(s, side, 0)


## The hungry go where there is bread, and not to somebody they are at war with.
static func _leave(s: GameSession, side: String, sides: Array) -> void:
	var has: Dictionary = _mine(s, side)
	var gone: int = mini(ceili(int(has["men"]) * float(table()["leave"])), int(has["men"]) - int(table()["fewest"]))
	if gone <= 0:
		return
	has["men"] = int(has["men"]) - gone
	var to: String = ""
	for other: String in sides:
		if other != side and not Moves.enemies(s, side, other) and days_left(s, other) >= int(table()["shares_from"]) and (to == "" or days_left(s, other) > days_left(s, to)):
			to = other
	if to != "":
		change(s, to, gone)
	if int(has["hungry"]) == int(table()["tell_after"]):
		var words: Array = table()["text"]["leave" if to != "" else "nowhere"]
		Lore.note(s, Annals._line(str(words[int(has["men"]) % words.size()]), {"A": Lore.side_name(s, side), "B": Lore.side_name(s, to)}))


# ------------------------------------------------------------------ what happens to it

## One side went for the floor of another. Returns the stores that changed hands.
static func fought(s: GameSession, winner: String, loser: String, taken: bool) -> int:
	var t: Dictionary = table()
	change(s, winner, -ceili(int(of(s, winner)["men"]) * float(t["wins"])))
	var loot: int = int(of(s, loser)["store"]) / 3 if taken else 0
	change(s, loser, -ceili(int(of(s, loser)["men"]) * float(t["loses"])), -loot)
	change(s, winner, 0, loot)
	return loot


## The Master's people killed some of whoever holds the floor. Only a few of those who stand there are theirs.
static func after(s: GameSession, r: Dictionary) -> void:
	if not s.lived or not s.lore.has("moves") or s.raid.bp.mission != "" or int(r["floor"]) > 30:
		return
	var side: String = s.raid.mood.get("holder", Moves.holder(s, r["floor"]))
	if side == "" or not (Lore.annals(s)["sides"] as Dictionary).has(side):
		return
	var dead: int = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.team == 1 and u.dead).size()
	change(s, side, -mini(dead / int(table()["killed"]), int(table()["killed_most"])))


# ------------------------------------------------------------------ bread from the Master

static func problem(s: GameSession, side: String) -> String:
	var t: Dictionary = table()["text"]
	if not s.lived or s.lore.is_empty() or not s.lore.has("moves") or not (Lore.annals(s)["sides"] as Dictionary).has(side):
		return str(t["nobody"])
	if s.clock.day() - int(Moves.book(s).get("sent", -99)) < int(table()["again"]):
		return str(t["soon"])
	if s.citadel.rations < float(table()["send"]) + s.heroes.size():       # nobody at home goes hungry for it
		return str(t["short"])
	return ""


static func send(s: GameSession, side: String) -> Dictionary:
	var why: String = problem(s, side)
	if why != "":
		return GameSession.no(why)
	var need: bool = hungry(s, side) or days_left(s, side) < 2
	s.citadel.rations -= float(table()["send"])
	s.lore["moves"]["sent"] = s.clock.day()
	change(s, side, 0, int(table()["send"]))
	if need:
		_mine(s, side)["hungry"] = 0
	Lore.note(s, Annals._line(str(table()["text"]["sent_need" if need else "sent"]), {"A": Lore.side_name(s, side)}), "good")
	Lore.please(s, side, 2 if need else 1)
	return {"ok": true, "reason": ""}


## For the World page.
static func about(s: GameSession, side: String) -> String:
	var t: Dictionary = table()["text"]
	var has: Dictionary = of(s, side)
	var left: int = days_left(s, side)
	var men: int = maxi(5, roundi(float(has["men"]) / 5.0) * 5)       # nobody has counted them
	return str(t["starving" if hungry(s, side) else "thin" if left < 2 else "fed" if left < int(table()["draws_from"]) else "plenty"]).format({"n": men, "days": left}) + (" " + str(t["lean"]) if lean(s, side) else "")
