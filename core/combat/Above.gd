class_name Above extends RefCounted
## The first time anybody of an account goes up, something walks over their heads. It is not seen, it does nothing, and nobody
## ever says what it was. Once in an account, on Floor 1, and never while somebody is at their throat.
## sim.mind["above"] = {at: seconds, left, steps: how many were heard}

const AFTER: float = 3.5           # seconds into it at the earliest
const HOLDS: float = 4.4
const EVERY: float = 1.05          # from one step to the next
const CLEAR: float = 9.0           # metres to the nearest enemy, or it waits


static func begin(s: GameSession) -> void:
	if not s.greeted or s.floors_cleared > 0 or s.raid.bp.floor_number != 1 or not s.memorial.fallen.is_empty() \
			or s.heroes.any(func(h: HeroData) -> bool: return h.expeditions > 1):          # this one is counted already
		return
	s.raid.mind["above"] = {"left": HOLDS, "steps": 0}


static func on(sim: CombatSimulator) -> bool:
	return sim.mind.has("above") and sim.mind["above"].has("at") and float(sim.mind["above"]["left"]) > 0.0


static func tick(sim: CombatSimulator, dt: float) -> void:
	if not sim.mind.has("above"):
		return
	var a: Dictionary = sim.mind["above"]
	var ours: Array[CombatUnit] = sim.in_it(0)
	if float(a["left"]) <= 0.0 or ours.is_empty():
		return
	var near: bool = sim.in_it(1).any(func(m: CombatUnit) -> bool: return ours.any(func(u: CombatUnit) -> bool: return u.pos.distance_to(m.pos) < CLEAR))
	if not a.has("at"):
		if sim.time < AFTER or near:
			return
		a["at"] = sim.time
	if near or sim.ctl.evac_called:          # what is down here comes first
		a["left"] = 0.0
		for u: CombatUnit in ours:
			u.special_cd.erase("hush")
		return
	a["left"] = float(a["left"]) - dt
	for u: CombatUnit in ours:
		u.special_cd["hush"] = 0.3
	if int(a["steps"]) < 4 and HOLDS - float(a["left"]) >= 0.5 + EVERY * int(a["steps"]):
		a["steps"] = int(a["steps"]) + 1
		sim.events.append({"t": "above", "uid": ours[0].uid, "step": a["steps"]})
