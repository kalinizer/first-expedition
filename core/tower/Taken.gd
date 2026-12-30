class_name Taken extends RefCounted
## Dragged off instead of killed. It can only happen once the portal is open and somebody else gets out: the enemy then sometimes keeps
## whoever they bring down. They are not dead and nobody is told so. The floor and the last day are known from the first evening. Whoever
## goes up there in time finds them; after that they are dead like everybody else. One at a time. Numbers and words: data/mechanics.json, "taken".
## GameSession.taken: {} or {id, name, floor, day, until, by, told, hero: HeroData as saved, ties, last}. {last: day} between two.
## CombatSimulator.taken: {may} for a squad that could lose somebody, {uid, by} once it has, {held: name} where somebody is kept.

const KIND: String = "captive"


static func table() -> Dictionary:
	return Tables.table("mechanics")["taken"]


static func is_one(s: GameSession) -> bool:
	return s.taken.has("hero")


static func words(s: GameSession, key: String, more: Dictionary = {}) -> String:
	return str(table()["text"][key]).format({"who": s.taken["name"], "floor": s.taken["floor"], "by": s.taken["by"], "left": left(s)}.merged(more, true))


static func left(s: GameSession) -> String:
	var days: int = maxi(1, int(s.taken["until"]) - s.clock.day())
	return "one day" if days == 1 else "%d days" % days


# ------------------------------------------------------------------ in the fight

static func wait_for(s: GameSession, mission: String) -> void:
	var f: int = s.raid.bp.floor_number
	if mission != "" or not bool(table()["on"]) or SideDoors.is_door(f) or not s.raid.night.is_empty():
		return
	if not is_one(s):
		if f >= int(table()["from_floor"]) and s.clock.day() - int(s.taken.get("last", -99)) >= int(table()["rest"]):
			s.raid.taken = {"may": true}
		return
	if int(s.taken["floor"]) != f:
		return
	s.raid.taken = {"held": s.taken["name"]}
	if not Explore.on(s.raid):
		return                           # a floor without a country: whoever wins it has them
	var bp: FloorBlueprint = s.raid.bp
	var start: int = bp.room_of(Explore.middle(s.raid))
	var room: int = -1
	var steps: Dictionary = Wilds.steps(bp, start)
	for r: int in bp.rooms.size():       # as far from the door as there is, short of the goal
		if r != bp.goal_room and r != start and (room < 0 or int(steps[r]) > int(steps[room])):
			room = r
	if room < 0:
		return
	var at: Vector2 = bp.land.sites[room]
	s.raid.tour["finds"].append({"kind": KIND, "room": room, "at": bp.land.beside(at + Vector2(1.5, 0.8), at), "left": float(table()["takes"]), "by": ""})
	s.raid.tour["told"] = room           # they saw which way it went


## Whether this one is dragged off instead of dying here.
static func takes(sim: CombatSimulator, t: CombatUnit, killer: String) -> bool:
	if not bool(sim.taken.get("may", false)) or sim.mock or not sim.ctl.evac_called or killer == "the cold":
		return false
	if not sim.units.any(func(u: CombatUnit) -> bool: return u.team == 0 and u != t and u.gone):
		return false                     # with nobody out there is nobody to tell it
	var by: CombatUnit = sim._nearest(t.pos, sim.in_it(1))
	if by == null or by.pos.distance_to(t.pos) > float(table()["reach"]) or not sim.minds.chance(float(table()["chance"])):
		return false
	sim.taken = {"uid": t.uid, "by": by.label}
	t.gone = true
	t.hp = maxf(1.0, t.hp)
	sim.events.append({"t": "taken", "uid": t.uid, "by": by.uid})
	sim.timeline.append({"at": sim.time, "kind": "taken", "hero": t.hero.hero_id, "name": t.label, "what": by.label})
	return true


static func is_him(sim: CombatSimulator, u: CombatUnit) -> bool:
	return u.uid == int(sim.taken.get("uid", -1))


# ------------------------------------------------------------------ afterwards

## Before anything else is counted: whoever was dragged off is in none of the lists of this fight, neither dead nor home.
static func after(s: GameSession, r: Dictionary) -> void:
	var gone: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return is_him(s.raid, u))
	if gone.is_empty():
		return
	var h: HeroData = (gone[0] as CombatUnit).hero
	s.raid.units.erase(gone[0])
	s.raid_squad.erase(h.hero_id)
	h.expeditions = maxi(0, h.expeditions)
	s.taken = {"id": h.hero_id, "name": h.given_name(), "floor": int(r["floor"]), "day": s.clock.day(), "until": s.clock.day() + int(table()["stay"]), "by": Tables.a_or_an(str(s.raid.taken["by"]).to_lower()),
		"told": false, "hero": h.to_dict(), "ties": s.bonds.ties.filter(func(t: Dictionary) -> bool: return t["a"] == h.hero_id or t["b"] == h.hero_id).duplicate(true)}
	r["taken"] = {"id": h.hero_id, "name": h.given_name(), "floor": int(r["floor"]), "until": s.taken["until"], "text": words(s, "news")}
	for o: String in s.bonds.bonded_partners(h.hero_id):
		if s.hero(o) != null:
			s.hero(o).add_stress(float(table()["friend_stress"]))
	s._remove(h)
	s.bonds.forget(h.hero_id)
	s.say(words(s, "news"), "bad")


static func dawn(s: GameSession) -> void:
	if not is_one(s) or s.raid != null and s.raid.taken.has("held"):
		return
	if s.clock.day() >= int(s.taken["until"]):
		_too_late(s)
	elif not bool(s.taken["told"]) and int(s.taken["until"]) - s.clock.day() <= int(table()["warn"]):
		s.taken["told"] = true
		s.say(words(s, "clue"), "bad")


static func _too_late(s: GameSession) -> void:
	var h: HeroData = HeroData.from_dict(s.taken["hero"])
	s.bonds.ties.append_array((s.taken["ties"] as Array).filter(func(t: Dictionary) -> bool: return s.hero(t["b"] if t["a"] == h.hero_id else t["a"]) != null))
	s.memorial.record_death(h, s.world_of(h).world_name, s.clock.day(), words(s, "cause"), int(s.taken["floor"]),
		{"how": words(s, "how"), "last_words": Grief.last_words(h), "mourners": Grief.spread(s, h)})
	Nature.inherit(s, h)
	s.bonds.forget(h.hero_id)
	s.say(words(s, "late"), "bad")
	s.taken = {"last": s.clock.day()}


## What the floor's page says, or "".
static func line(s: GameSession, floor_num: int) -> String:
	return words(s, "line") if is_one(s) and int(s.taken["floor"]) == floor_num else ""


## Whoever was fetched comes home with the others, and not as they went. Rewards and wounds of this fight are not theirs.
static func bring_home(s: GameSession, r: Dictionary) -> void:
	if not is_one(s) or not s.raid.taken.has("held") or s.raid.outcome == "wipe":
		return
	var where: Array = (s.raid.tour.get("finds", []) as Array).filter(func(f: Dictionary) -> bool: return f["kind"] == KIND)
	if where[0]["by"] == "" if not where.is_empty() else s.raid.outcome != "clear":
		return
	var h: HeroData = HeroData.from_dict(s.taken["hero"])
	var days: int = maxi(1, s.clock.day() - int(s.taken["day"]))
	var how: String = "hard" if h.composure >= 60.0 else "thankful" if days <= int(table()["soon"]) else "quiet"
	var row: Dictionary = table()["changed"][how]
	h.add_composure(float(row.get("composure", 0.0)))
	h.add_loyalty(float(row.get("loyalty", 0.0)))
	h.stress = clampf(h.stress + float(table()["stress"]) + days * float(table()["a_day"]), 0.0, 95.0)
	h.hunger = 90.0
	h.fatigue = 90.0
	h.station = "barracks"
	h.remember({"kind": "taken", "day": s.clock.day(), "floor": int(s.taken["floor"]), "days": days})
	s.heroes.append(h)
	for t: Dictionary in s.taken["ties"]:
		if s.hero(t["b"] if t["a"] == h.hero_id else t["a"]) != null and s.bonds.between(t["a"], t["b"]).is_empty():
			s.bonds.ties.append(t)
	r["fetched"] = {"id": h.hero_id, "name": h.given_name(), "text": words(s, "home") + " " + str(row["text"]).format({"who": h.given_name()})}
	s.say(r["fetched"]["text"], "good")
	s.taken = {"last": s.clock.day()}
