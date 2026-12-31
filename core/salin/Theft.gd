class_name Theft extends RefCounted
## Stage 7, for this game only and with a switch of its own: enemies who heard a word.
## Whoever heard it and lived knows how it begins, and tells the floor next to theirs. When it is shouted there, they look where the one going
## round is to arrive. If the Master bluffs, that is the wrong side. How far they go by the word at all changes with what it was the last time.
## Numbers and words in data/salin_theft.json.
##   GameSession.salin["theft"]           {floors: {floor: [word ids]}, day: {floor: {word id: day last heard}}, told: [floors whose first line was said], taught: day}
##   CombatSimulator.mind["salin"]["theft"] {ears: {uid: {word id: times}}, knows: [word ids], first: {word id: [beats]}, trust: {word id: 0..1}, fooled: {uid: [word ids]},
##                                         line: the first line or "", last: time of the last shout answered, now: {} or {id, since, left, came, wrong, uids: {uid: {off: from the target, who: uid or -1, wrong}}}}
## All uids and floors in here are strings.

const TURNS: Dictionary = {"front": 0.0, "right": PI / 2.0, "behind": PI, "left": -PI / 2.0}


static func table() -> Dictionary:
	return Tables.table("salin_theft")


static func text(key: String) -> String:
	return str(table()["text"][key])


# ------------------------------------------------------------------ on the way in

static func _floor_of(sim: CombatSimulator) -> String:
	return str(sim.bp.floor_number) if sim.bp.mission == "" and not SideDoors.is_door(sim.bp.floor_number) and Folk.people_of(sim.bp.floor_number) != "" else ""


static func _kept(s: GameSession) -> Dictionary:
	return (s.salin as Dictionary).get_or_add("theft", {"floors": {}, "day": {}, "told": [], "taught": s.clock.day()})


static func lay(s: GameSession) -> void:
	if not Salin.on(s, "theft"):
		return
	var m: Dictionary = {"ears": {}, "knows": [], "first": {}, "trust": {}, "fooled": {}, "line": "", "last": -1.0, "now": {}}
	s.raid.mind["salin"]["theft"] = m
	var f: String = _floor_of(s.raid)
	for id: String in floor_knows(s, f):
		var beats: Array = Salin.book(s)["moments"][id]["beats"]
		var early: int = beats.map(func(b: Dictionary) -> int: return int(b["when"])).min()
		m["knows"].append(id)
		m["first"][id] = beats.filter(func(b: Dictionary) -> bool: return int(b["when"]) == early).duplicate(true)
		m["trust"][id] = float(table()["trust"]["start"])
	if not (m["knows"] as Array).is_empty() and not (_kept(s)["told"] as Array).has(f):
		_kept(s)["told"].append(f)
		m["line"] = text("first").format({"word": _word(s, m["knows"][0])})
		s.say(m["line"], "bad")


static func _word(s: GameSession, id: String) -> String:
	return str(Salin.book(s)["moments"][id]["word"])


## The words they have heard of on this floor, as long as there is such a word.
static func floor_knows(s: GameSession, f: String) -> Array:
	var all: Array = ((s.salin.get("theft", {}) as Dictionary).get("floors", {}) as Dictionary).get(f, [])
	return all.filter(func(id: String) -> bool: return (Salin.book(s).get("moments", {}) as Dictionary).has(id))


## For the page before the door, "" for nothing.
static func known(s: GameSession, floor_num: int) -> String:
	var all: Array = floor_knows(s, str(floor_num)) if Salin.on(s, "theft") else []
	return "" if all.is_empty() else text("floor" if all.size() == 1 else "floor_two").format({"words": " and ".join(all.map(func(id: String) -> String: return _word(s, id)))})


## Whether they know how this one begins. For the button.
static func knows(sim: CombatSimulator, id: String) -> bool:
	return Salin.in_fight(sim, "theft") and (sim.mind["salin"]["theft"]["knows"] as Array).has(id)


## What the button page says about it, "" when they do not know it.
static func says(sim: CombatSimulator, id: String) -> String:
	return "" if not knows(sim, id) else text("known" if float(sim.mind["salin"]["theft"]["trust"][id]) >= 0.5 else "doubted")


# ------------------------------------------------------------------ in the fight

## A word was shouted. SalinFight calls this, once for each shout.
static func heard(sim: CombatSimulator, id: String, _bluff: bool) -> void:
	if not Salin.in_fight(sim, "theft"):
		return
	var ears: Dictionary = sim.mind["salin"]["theft"]["ears"]
	for m: CombatUnit in sim.in_it(1):
		if m.speed > 0.0 and sim.in_it(0).any(func(u: CombatUnit) -> bool:
				return u.pos.distance_to(m.pos) <= float(table()["earshot" if sim.bp.sees(u.pos, m.pos) else "behind_wall"])):
			var row: Dictionary = ears.get_or_add(str(m.uid), {})
			row[id] = int(row.get(id, 0)) + 1


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not Salin.in_fight(sim, "theft"):
		return
	var m: Dictionary = sim.mind["salin"]["theft"]
	var now: Dictionary = (sim.mind["salin"].get("fight", {}) as Dictionary).get("now", {})
	var mine: Dictionary = m["now"]
	if not mine.is_empty() and (now.is_empty() or float(now["since"]) != float(mine["since"])):
		m["now"] = {}
		mine = {}
	if now.is_empty() or float(now["wait"]) > 0.0 or not (m["knows"] as Array).has(now["id"]):
		return
	if mine.is_empty():
		if float(m["last"]) != float(now["since"]):
			_begin(sim, m, now)
		return
	mine["left"] = float(mine["left"]) - dt
	if not bool(mine["came"]) and _arrived(sim, now):
		_came(sim, m, now)
	if float(mine["left"]) <= 0.0 or _struck(now):
		m["now"] = {}


## Who of them goes by it, and which way that makes them look.
static func _begin(sim: CombatSimulator, m: Dictionary, now: Dictionary) -> void:
	m["last"] = float(now["since"])
	var t: CombatUnit = sim.unit(int(now["target"]))
	var act: Dictionary = _comes(now)
	if t == null or not t.active() or act.is_empty():
		return
	var id: String = now["id"]
	var side: String = _awaited(m["first"][id])
	var turned: float = float(TURNS[side]) - float(TURNS[act["side"]]) if side != "" and act["side"] != "" else 0.0
	var off: Vector2 = (act["at"] as Vector2) - t.pos
	var wrong: bool = absf(wrapf(turned, -PI, PI)) > 0.1
	var uids: Dictionary = {}
	for u: CombatUnit in sim.in_it(1):
		if u.speed <= 0.0 or u.hidden or u != t and u.pos.distance_to(t.pos) > float(table()["beside"]):
			continue
		if sim.minds.chance(float(m["trust"][id])):
			uids[str(u.uid)] = {"off": off.rotated(turned), "who": _there(now, off.rotated(turned), t.pos) if wrong else int(act["uid"]), "wrong": wrong}
			sim.events.append({"t": "salin_known", "uid": u.uid, "id": id})
		elif wrong and bool(now["bluff"]):       # whoever does not go by the word sees a bluff coming. A plain word works on them
			uids[str(u.uid)] = {"off": off, "who": int(act["uid"]), "wrong": false}
	m["now"] = {"id": id, "since": float(now["since"]), "left": float(table()["holds"]), "came": false, "wrong": wrong, "uids": uids}


## The one of ours they have to reckon with: whoever goes round, or else whoever strikes. {uid, side, at, done} or {}.
static func _comes(now: Dictionary) -> Dictionary:
	for what: String in ["round", "strike", "hold"]:
		for uid: Variant in now["does"]:
			for a: Dictionary in now["does"][uid]:
				if a["does"] == what:
					return {"uid": int(uid), "side": str(a["side"]), "at": a["at"], "done": bool(a["done"])}
	return {}


## Whoever of ours in this has their place on that side, -1 for nobody.
static func _there(now: Dictionary, off: Vector2, about: Vector2) -> int:
	for uid: Variant in now["does"]:
		for a: Dictionary in now["does"][uid]:
			if a["side"] != "" and ((a["at"] as Vector2) - about).normalized().dot(off.normalized()) > 0.5:
				return int(uid)
	return -1


## On which side of them it is to come, going by the first beat alone: "" when that does not say.
static func _awaited(first: Array) -> String:
	for what: String in ["round", "strike"]:
		for b: Dictionary in first:
			if b["does"] == what and b["side"] != "":
				return b["side"]
	for b: Dictionary in first:          # whoever knows it for bait looks the other way
		if b["does"] == "bait" and b["side"] != "":
			return Salin.table()["sides"][b["side"]]
	return ""


static func _arrived(sim: CombatSimulator, now: Dictionary) -> bool:
	var act: Dictionary = _comes(now)
	var u: CombatUnit = sim.unit(int(act["uid"])) if not act.is_empty() else null
	return u != null and u.active() and (bool(act["done"]) or u.pos.distance_to(act["at"]) <= float(table()["near"]))


static func _struck(now: Dictionary) -> bool:
	for uid: Variant in now["does"]:
		if (now["does"][uid] as Array).any(func(a: Dictionary) -> bool: return a["does"] == "strike" and a["done"]):
			return true
	return false


## Now everybody sees what it was. Each of them is taken in once, and after that they all go by the word less.
static func _came(sim: CombatSimulator, m: Dictionary, now: Dictionary) -> void:
	var mine: Dictionary = m["now"]
	var id: String = now["id"]
	var trust: Dictionary = table()["trust"]
	mine["came"] = true
	var was: float = float(m["trust"][id])
	m["trust"][id] = clampf(was - float(trust["bluff"]) if bool(mine["wrong"]) else was + float(trust["plain"]), float(trust["least"]), float(trust["most"]))
	for uid: String in mine["uids"]:
		var u: CombatUnit = sim.unit(uid.to_int())
		var row: Dictionary = mine["uids"][uid]
		if not u.active() or not bool(row["wrong"]):
			continue
		var before: Array = (m["fooled"] as Dictionary).get_or_add(uid, [])
		if before.has(id):               # not a second time: they catch themselves
			var act: Dictionary = _comes(now)
			row.merge({"off": (act["at"] as Vector2) - sim.unit(int(now["target"])).pos, "who": act["uid"], "wrong": false}, true)
			continue
		before.append(id)
		u.target = int(row["who"]) if int(row["who"]) >= 0 else u.target
		u.stagger = maxf(u.stagger, float(table()["open_boss" if u.boss else "open"]))
		sim.events.append({"t": "salin_fooled", "uid": u.uid})


## True while this one goes by the word: no eye for the bait, and turned to where the other one is to come.
static func turn(sim: CombatSimulator, u: CombatUnit, _dt: float) -> bool:
	if not Salin.in_fight(sim, "theft"):
		return false
	var row: Dictionary = ((sim.mind["salin"]["theft"]["now"] as Dictionary).get("uids", {}) as Dictionary).get(str(u.uid), {})
	if row.is_empty() or sim._gathering(u):
		return false
	var place: Vector2 = sim.unit(int(sim.mind["salin"]["fight"]["now"]["target"])).pos + (row["off"] as Vector2)
	var who: CombatUnit = sim.unit(int(row["who"])) if int(row["who"]) >= 0 else null
	sim._face(u, place)
	if who != null and who.active():
		u.target = who.uid
		if not bool(row["wrong"]) and who.pos.distance_to(place) <= float(table()["near"]) and u.pos.distance_to(who.pos) - who.radius <= u.reach and sim.bp.together(u.pos, who.pos):
			sim._face(u, who.pos)
			if u.cooldown <= 0.0:
				sim._swing(u)
				return true
	u.set_state("idle")
	return true


# ------------------------------------------------------------------ afterwards

## Whoever of them heard it and is not dead can tell the others, as in Folk: they ran, or were still standing when yours left.
static func after(s: GameSession, _r: Dictionary) -> void:
	if not Salin.on(s, "theft") or not Salin.in_fight(s.raid, "theft") or s.raid.mock:
		return
	var f: String = _floor_of(s.raid)
	var ears: Dictionary = s.raid.mind["salin"]["theft"]["ears"]
	if f == "" or ears.is_empty():
		return
	for m: CombatUnit in s.raid.units:
		if m.team == 1 and not m.dead and Folk._noticed(s.raid, m):
			for id: String in ears.get(str(m.uid), {}):
				if (Salin.book(s).get("moments", {}) as Dictionary).has(id) and _learns(s, f, id, s.clock.day()):
					s.say(text("took").format({"word": _word(s, id)}), "bad")


## True when it is new to them. With no room left, what they have not heard for longest goes.
static func _learns(s: GameSession, f: String, id: String, day: int) -> bool:
	var k: Dictionary = _kept(s)
	var all: Array = k["floors"].get_or_add(f, [])
	var days: Dictionary = k["day"].get_or_add(f, {})
	days[id] = maxi(day, int(days.get(id, day)))
	if all.has(id):
		return false
	while all.size() >= int(table()["most"]):
		var oldest: String = all[0]
		for other: String in all:
			if int(days[other]) < int(days[oldest]):
				oldest = other
		all.erase(oldest)
		days.erase(oldest)
	all.append(id)
	return true


## What nobody has heard for weeks is forgotten, and every few days one floor tells the next.
static func dawn(s: GameSession) -> void:
	if not Salin.on(s, "theft") or not s.salin.has("theft"):
		return
	var k: Dictionary = s.salin["theft"]
	var today: int = s.clock.day()
	for f: String in (k["floors"] as Dictionary).keys():
		for id: String in (k["floors"][f] as Array).duplicate():
			if today - int(k["day"][f][id]) >= int(table()["forgets"]):
				k["floors"][f].erase(id)
				k["day"][f].erase(id)
		if (k["floors"][f] as Array).is_empty():
			k["floors"].erase(f)
			k["day"].erase(f)
			k["told"].erase(f)
	if today - int(k["taught"]) < int(table()["teaches"]):
		return
	k["taught"] = today
	var ways: Array = []                 # [from, to, word], in an order that does not depend on who learned it first
	var floors: Array = (k["floors"] as Dictionary).keys()
	floors.sort_custom(func(a: String, b: String) -> bool: return a.to_int() < b.to_int())
	for f: String in floors:
		for next: int in [f.to_int() - 1, f.to_int() + 1]:
			var there: Array = (k["floors"] as Dictionary).get(str(next), [])
			if Folk.people_of(next) == "" or Folk.people_of(next) != Folk.people_of(f.to_int()) or there.size() >= int(table()["most"]):
				continue
			for id: String in k["floors"][f]:
				if not there.has(id):
					ways.append([f, str(next), id])
	if not ways.is_empty():
		var way: Array = DeterministicStream.derive(s.root, "THEFT", today).pick(ways)
		_learns(s, way[1], way[2], int(k["day"][way[0]][way[2]]))      # hearsay is as old as what it comes from
