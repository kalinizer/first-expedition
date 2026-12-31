class_name Lore extends RefCounted
## What an account has found out about its world's history (Annals), what it has said aloud, and how the sides feel about that.
## What is said and what can be proved are kept apart: a side that did something lies about it, and the others repeat what they were told.
## GameSession.lore: {told: {event: {day, by}}, proof: {event: day}, public: {event: day}, lost: {event: day}, stand: {side: n},
## log: [{day, text}], loose: [{name, kind, times}], dead: [person], relics: [event], errands: [..], last, n, used}. Only accounts with
## GameSession.lived have any of it. See also Errands.gd.

const FOE: int = -3
const FRIEND: int = 3


static func book(s: GameSession, page: String) -> Dictionary:
	return s.lore.get_or_add(page, {})


static func list(s: GameSession, page: String) -> Array:
	return s.lore.get_or_add(page, [])


static func annals(s: GameSession) -> Dictionary:
	return Annals.of(s.root, s.world)


static func event(s: GameSession, n: int) -> Dictionary:
	return annals(s)["events"][n]


static func side_name(s: GameSession, id: String) -> String:
	return str(annals(s)["sides"][id]["name"]) if id != "" else ""


static func told(s: GameSession, n: int) -> bool:
	return s.lore.get("told", {}).has(str(n)) or proven(s, n)


static func proven(s: GameSession, n: int) -> bool:
	return s.lore.get("proof", {}).has(str(n))


static func is_public(s: GameSession, n: int) -> bool:
	return s.lore.get("public", {}).has(str(n))


static func lost(s: GameSession, n: int) -> bool:
	return s.lore.get("lost", {}).has(str(n))


static func note(s: GameSession, text: String, tone: String = "plain") -> void:
	list(s, "log").append({"day": s.clock.day(), "text": text})
	s.say(text, tone)


# ------------------------------------------------------------------ hearing and proving

static func tell(s: GameSession, n: int, by: String, r: Dictionary = {}) -> void:
	if told(s, n):
		return
	var e: Dictionary = event(s, n)
	if not e["hidden"]:
		prove(s, n, r)
		return
	book(s, "told")[str(n)] = {"day": s.clock.day(), "by": by}
	var line: String = "%s %s" % [Annals._cap_side(side_name(s, by), str(e["claim"])), Annals.words("doubt")]
	_found(r, "told", line)
	s.say(line)


static func prove(s: GameSession, n: int, r: Dictionary = {}) -> void:
	if proven(s, n):
		return
	var e: Dictionary = event(s, n)
	book(s, "proof")[str(n)] = s.clock.day()
	book(s, "lost").erase(str(n))
	var line: String = "%s %s" % [e["proof"], e["truth"]] if e["hidden"] else str(e["truth"])
	_found(r, "proof", line)
	s.say(line, "good")
	s.citadel.gems += 30 if e["hidden"] else 10
	# One thing leads to another: whatever came of it is talked about now
	for next: Dictionary in annals(s)["events"]:
		if (next["causes"] as Array).has(n) and next["hidden"] and not told(s, next["n"]):
			tell(s, next["n"], annals(s)["liar"] if next["by"] == annals(s)["liar"] else next["by"])
			break


static func _found(r: Dictionary, how: String, line: String) -> void:
	if not r.is_empty():
		(r.get_or_add("lore", []) as Array).append({"how": how, "text": line})


## {hidden events proved, hidden events there are}
static func score(s: GameSession) -> Dictionary:
	var all: Array = Annals.hidden(annals(s))
	return {"found": all.filter(func(e: Dictionary) -> bool: return proven(s, e["n"])).size(), "all": all.size()}


## Enough of it in writing to say all of it, and be believed.
static func whole(s: GameSession) -> bool:
	return s.lived and float(score(s)["found"]) >= 0.6 * float(score(s)["all"])


# ------------------------------------------------------------------ the sides

static func standing(s: GameSession, side: String) -> int:
	return int(s.lore.get("stand", {}).get(side, 0))


static func please(s: GameSession, side: String, by: int) -> void:
	if side == "" or by == 0:
		return
	var was: int = standing(s, side)
	book(s, "stand")[side] = clampi(was + by, -6, 6)
	var now: int = standing(s, side)
	if was > FOE and now <= FOE:
		note(s, Annals._line("{side} has turned against you. Their floors will be harder.", {"side": side_name(s, side)}), "bad")
	elif was < FRIEND and now >= FRIEND:
		note(s, Annals._line("{side} is on your side now. Their people will stand aside where they can.", {"side": side_name(s, side)}), "good")


## Nobody hates for ever: every fifth morning a grudge is one smaller. Without this whole accounts were seen to play on against
## three sides at once, for good. Goodwill does not wear off.
static func cool(s: GameSession) -> void:
	if s.clock.day() % 5 != 0:
		return
	for side: String in s.lore.get("stand", {}).keys():
		if standing(s, side) < 0:
			var was: int = standing(s, side)
			s.lore["stand"][side] = was + 1
			if was == FOE:
				note(s, Annals._line("{side} has let it go. Their floors are as they were.", {"side": side_name(s, side)}))


static func word(s: GameSession, side: String) -> String:
	var n: int = standing(s, side)
	return (Annals.table()["text"]["standing"] as Array)[0 if n <= FOE else 1 if n < 0 else 2 if n == 0 else 3 if n < FRIEND else 4]


## Said aloud in the yard. Those who did it take it badly, and those it was done to do not forget it either.
static func publish(s: GameSession, n: int) -> void:
	if is_public(s, n):
		return
	var e: Dictionary = event(s, n)
	book(s, "public")[str(n)] = s.clock.day()
	note(s, "It was read out in the yard. %s" % e["truth"], "good")
	please(s, e["by"], -3)
	please(s, e["to"], -2 if (e["knows"] as Array).has(e["to"]) else 2)
	if unpaid(s) and not s.lore.has("unpaid"):
		s.lore["unpaid"] = s.clock.day()
		note(s, str(Keepers.table()["gone"]), "good")


## Nobody pays people to guard what everybody knows.
static func unpaid(s: GameSession) -> bool:
	if not s.lived:
		return false
	var a: Dictionary = annals(s)
	return is_public(s, a["events"].size() - 1) or a["events"].filter(func(e: Dictionary) -> bool: return e["hidden"] and int(s.lore.get("public", {}).get(str(e["n"]), 0)) > 0).size() >= 3


# ------------------------------------------------------------------ the Tower

## What a floor has to know about this account.
static func mood(s: GameSession, floor_num: int, mission: String = "") -> Dictionary:
	if not s.lived or not s.tower_air or mission != "" or SideDoors.is_door(floor_num):
		return {}
	var at: Dictionary = Remnants.place(s.root, floor_num)
	if at.is_empty():
		return {}
	var whose: String = Moves.holder(s, floor_num)
	return {"holder": whose, "hostile": Moves.hostile(s, whose), "friendly": standing(s, whose) >= FRIEND, "known": at["role"] == "boss" and proven(s, at["event"])}


## What stands on a floor's page: [what the place is, what is waiting there]
static func lines(s: GameSession, floor_num: int, mission: String = "") -> Array[String]:
	var out: Array[String] = []
	if mood(s, floor_num, mission).is_empty():
		return out
	var at: Dictionary = Remnants.place(s.root, floor_num)
	var a: Dictionary = annals(s)
	var e: Dictionary = a["events"][at["event"]]
	out.append(Annals.words("here").format({"town": e["town"], "left": e["left"]}))
	var m: Dictionary = mood(s, floor_num, mission)
	if m["known"] and floor_num > s.floors_cleared:
		out.append(Annals.words("boss_known").format({"name": a["people"][at["person"]]["name"], "town": e["town"]}))
	else:
		out.append(Annals._line(Annals.words("hostile" if m["hostile"] else "friendly" if m["friendly"] else "holder"), {"side": side_name(s, m["holder"])}))
	return out


static func after(s: GameSession, r: Dictionary) -> void:
	if not s.lived:
		return
	var f: int = int(r["floor"])
	if r["outcome"] == "clear" and s.raid.bp.mission == "" and not s.raid.bp.lore.is_empty() and not (r["survivors"] as Array).is_empty():
		var at: Dictionary = Remnants.place(s.root, f)
		var e: Dictionary = event(s, at["event"])
		var whose: String = s.raid.mood.get("holder", at["holder"])        # as it was when they went in
		if s.raid.bp.lore.get("store", false) and r["first_clear"]:
			s.citadel.scrap += 6
			s.citadel.rations += 6.0
			_found(r, "store", "Somebody had put things by here. 6 scrap and 6 rations.")
		if standing(s, whose) >= FRIEND and (e["knows"] as Array).has(whose) and whose != annals(s)["liar"]:
			prove(s, e["n"], r)            # they had it all along, and give it to somebody they trust
		else:
			tell(s, e["n"], whose, r)
		if at["role"] == "boss" and r["first_clear"]:
			_boss(s, at, r)
	Errands.after(s, r)
	Moves.after(s, r)
	Holdings.after(s, r)


static func _boss(s: GameSession, at: Dictionary, r: Dictionary) -> void:
	var who: Dictionary = annals(s)["people"][at["person"]]
	list(s, "dead").append(at["person"])
	note(s, Annals.words("boss_dead").format({"name": who["name"], "side": side_name(s, who["side"])}))
	please(s, who["side"], -1)
	relic(s, int(at["event"]), r)


## Something that was there. A weapon a good smith could have made, and nobody else has one.
static func relic(s: GameSession, n: int, r: Dictionary = {}) -> Dictionary:
	if list(s, "relics").has(n):
		return {}
	list(s, "relics").append(n)
	var e: Dictionary = event(s, n)
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "ANNALS", 3000 + n)
	var kind: String = rng.pick(s.world["arms"]) if rng.chance(0.5) else rng.pick(ForgeEngine.NAMES.keys())
	var row: Dictionary = Annals.table()["relics"][rng.range_i(0, 3)]
	var text: String = Annals._line(str(row["text"]), (e["v"] as Dictionary).merged({"gist": e["gist"]}))
	var w: Dictionary = {"name": "%s's %s" % [e["v"]["p"], str(ForgeEngine.NAMES[kind][1]).get_slice(" ", 1)], "kind": kind, "look": ForgeEngine.NAMES[kind][0], "mark": "From %s" % e["town"],
		"masterwork": false, "blueprint": false, "effects": (row["effects"] as Dictionary).duplicate(), "quality": minf(1.45, 1.22 + 0.012 * s.floors_cleared), "maker": "", "history": text, "bosses": 0, "durability": 100.0, "event": n}
	s.citadel.armory.append(w)
	var line: String = Annals.words("relic").format({"name": w["name"], "text": text})
	_found(r, "relic", line)
	note(s, line, "good")
	return w


# ------------------------------------------------------------------ the keepers

## What the keeper of a floor stands in front of.
static func guards(s: GameSession, floor_num: int) -> Dictionary:
	return event(s, int((annals(s)["guards"] as Dictionary).get(floor_num, 0)))


## Whoever ran is out there somewhere, and will know you.
static func ran(s: GameSession, name: String, kind: String) -> void:
	for l: Dictionary in list(s, "loose"):
		if l["name"] == name:
			l["times"] = int(l["times"]) + 1
			return
	list(s, "loose").append({"name": name, "kind": kind, "times": 1})
