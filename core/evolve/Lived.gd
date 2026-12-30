class_name Lived extends RefCounted
## What somebody lived through in a fight, counted while it happens: CombatUnit.lived, "moment/sort of enemy" -> how often.
## Only written during a fight, never read by it, so it cannot change one. What people make of it is Habits, and the
## enemy's side of it is Folk.

const NEAR: float = 4.0                  # with no friend this near somebody was alone
const CLOSE_BY: float = 6.0              # whoever fell this near was close by
const MANY: int = 3
const ON_THEM: float = 2.6


static func note(u: CombatUnit, moment: String, sort: String, n: float = 1.0) -> void:
	var key: String = moment + "/" + sort
	u.lived[key] = float(u.lived.get(key, 0.0)) + n


static func count(u: CombatUnit, moment: String, sort: String) -> float:
	return float(u.lived.get(moment + "/" + sort, 0.0))


static func total(u: CombatUnit, moment: String) -> float:
	var n: float = 0.0
	for sort: String in Ways.SORTS:
		n += count(u, moment, sort)
	return n


## Somebody of ours was hit.
static func hurt(sim: CombatSimulator, t: CombatUnit, by: CombatUnit, heavy: bool, was: float, dmg: float) -> void:
	t.lived["took"] = float(t.lived.get("took", 0.0)) + dmg
	var sort: String = Ways.sort_of(by)
	if heavy:
		note(t, "big_hit", sort)
	if t.winded:
		note(t, "out_of_breath", sort)
	if was < CombatSimulator.PERIL or t.ratio() >= CombatSimulator.PERIL or t.lived.has("peril"):
		return
	t.lived["peril"] = 1.0                # once in a fight: how it came to that
	var on: int = 0
	for m: CombatUnit in sim.units:
		if m.team == 1 and m.active() and m.pos.distance_to(t.pos) < ON_THEM:
			on += 1
	if t.style != "melee" and by.style == "melee":
		note(t, "caught_close", sort)
	elif WarBand.beside(sim, t, NEAR) == 0 and sim.in_it(0).size() > 1:
		note(t, "caught_alone", sort)
	else:
		note(t, "swamped" if on >= MANY else "worn_down", sort)


## One of theirs was hit by one of ours.
static func struck(u: CombatUnit, t: CombatUnit, dmg: float, from_side: bool, art: bool, chain: bool) -> void:
	var sort: String = Ways.sort_of(t)
	note(u, "blows", sort)
	note(u, "harm", sort, dmg)
	if from_side:
		note(u, "from_behind", sort)
	if art:
		note(u, "art_harm", sort, dmg)
	if chain:
		note(u, "opened", sort)
	t.lived["last"] = float(u.uid)


static func killed(sim: CombatSimulator, t: CombatUnit, by: CombatUnit) -> void:
	var sort: String = Ways.sort_of(t)
	note(by, "kills", sort)
	if t.special_cd.has("leaving") or float(t.special_cd.get("rout", 0.0)) > 0.0:
		note(by, "ran_down", sort)
	var prey: CombatUnit = sim.unit(t.target)
	if prey != null and prey.team == 0 and prey != by and prey.active() and prey.ratio() < CombatSimulator.SHIELD_PERIL:
		note(by, "saved_one", sort)


static func got_away(sim: CombatSimulator, m: CombatUnit) -> void:
	var by: CombatUnit = sim.unit(int(m.lived.get("last", -1.0)))
	if by != null and by.active():
		note(by, "got_away", Ways.sort_of(m))


static func fell(sim: CombatSimulator, t: CombatUnit, by: int) -> void:
	var killer: CombatUnit = sim.unit(by)
	if killer == null or killer.team == 0:
		return                           # the portal closed: nobody could have fought that differently
	for a: CombatUnit in sim.in_it(0):
		if a.pos.distance_to(t.pos) < CLOSE_BY:
			note(a, "friend_fell", Ways.sort_of(killer))


static func stepped_out(sim: CombatSimulator, u: CombatUnit) -> void:
	var from: CombatUnit = sim.unit(u.target)
	note(u, "stepped_out", Ways.sort_of(from) if from != null and from.team == 1 else Ways.SWARM)
