class_name Reserve extends RefCounted
## The second squad steps in. Whoever holds the portal can be sent into the fight for somebody who has fallen: never more
## than five stand on the field, and whoever goes in no longer holds the portal for the others.
## sim.bench is hero id -> HeroData. It is filled by the session and never saved, the ids in sim.keepers are.

const COST: float = 50.0
const MOST: int = 5


static func room(sim: CombatSimulator) -> int:
	return MOST - sim.in_it(0).size()


## Those at the portal who would go in, in the order they stand there.
static func willing(sim: CombatSimulator) -> Array[String]:
	return sim.keepers.filter(func(id: String) -> bool: return sim.bench.has(id) and Psyche.refuses_deployment(sim.bench[id]) == "")


## "" when they can go in now, otherwise why not.
static func problem(sim: CombatSimulator) -> String:
	if sim.outcome != "" or sim.ctl.evac_called:
		return "Too late for that"
	if sim.keepers.is_empty():
		return "Nobody is at the portal"
	if not sim.night.is_empty():
		return "Not in the dark. They would be heard"
	if room(sim) <= 0:
		return "Five are on the field. There is no room for more"
	if willing(sim).is_empty():
		return "Nobody at the portal is willing"
	return "" if sim.ctl.ce >= COST else "Not enough Command Energy"


## Returns {ok, reason, went: [hero id]}.
static func send(sim: CombatSimulator) -> Dictionary:
	if problem(sim) != "":
		return {"ok": false, "reason": problem(sim), "went": []}
	Rewatch.note(sim, "reserve", [])
	sim.ctl.spend(COST)
	var went: Array[String] = willing(sim).slice(0, room(sim))
	var mid: Vector2 = Vector2.ZERO
	var squad: Array[CombatUnit] = sim.in_it(0)
	for u: CombatUnit in squad:
		mid += u.pos / squad.size()
	# Behind the squad and on their side of any wall, where the portal opens too
	var wall: int = sim.bp.room_of(mid)
	var from: float = mid.x - 4.0 if not sim.bp.rooms.is_empty() else maxf(mid.x - 4.0, 1.4 if wall == 0 else float(sim.bp.walls[wall - 1]["x"]) + 1.4)
	for i: int in went.size():
		var h: HeroData = sim.bench[went[i]]
		var u: CombatUnit = CombatUnit.new()
		u.uid = sim.next_uid
		sim.next_uid += 1
		u.team = 0
		u.hero = h
		u.label = h.given_name()
		var ways: Dictionary = Habits.for_fight(h, Drill.known_by(h, squad.map(func(o: CombatUnit) -> HeroData: return o.hero) + [h]))
		if not ways.is_empty():                  # they fight the way they have learned to, like everybody else
			u.sway = {"ways": ways}
		sim._refresh(u)
		u.hp = u.max_hp
		u.pos = Vector2(from, clampf(mid.y + (i - (went.size() - 1) * 0.5) * 1.5, 0.8, sim.bp.size.y - 0.8))
		if not sim.bp.rooms.is_empty():
			u.pos = FloorRooms.beside(sim.bp, u.pos, mid)
		u.last_pos = u.pos
		sim.units.append(u)
		sim.keepers.erase(went[i])
		sim.events.append({"t": "reserve", "uid": u.uid, "at": u.pos})
		sim.timeline.append({"at": sim.time, "kind": "reserve", "hero": h.hero_id, "name": u.label})
	sim._friends.clear()
	return {"ok": true, "reason": "", "went": went}
