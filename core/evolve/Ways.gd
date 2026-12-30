class_name Ways extends RefCounted
## How somebody goes about a fight, in a few numbers that a life can move: data/ways.json. Each lies between its two ends, and
## 0 is the judgement everybody had before anybody learned anything, so no numbers at all means nothing is different.
## They are kept for each sort of enemy apart: what works on a pack of goblins says little about a chieftain.
##   CombatUnit.sway["ways"]     sort of enemy -> {way: number}, for a hero; worked out before the fight, see Habits.for_fight
##   CombatUnit.sway["now"]      the same with what the whole fight looks like just now added, see Hunch
##   CombatSimulator.mind["folk"]  {way: number}, for the enemies of this fight, see Folk
## Only asked during a fight. Nothing is learned here.

const SWARM: String = "swarm"            # many, small, close
const SHOTS: String = "shots"            # whoever fights from afar
const BRUTES: String = "brutes"          # big ones, and those who come for the weak
const BOSS: String = "boss"
const SORTS: Array[String] = [SWARM, SHOTS, BRUTES, BOSS]


static func table() -> Dictionary:
	return Tables.table("ways")


## The sort of enemy somebody is.
static func sort_of(m: CombatUnit) -> String:
	if m.boss:
		return BOSS
	if m.style != "melee":
		return SHOTS
	return BRUTES if MonsterFactory.row(m.kind).has("heavy") or CombatSimulator.way_of(m) in ["cull", "stalk"] else SWARM


## The sorts that wait on a floor in any number, for whoever is deciding whether to go.
static func sorts_on(floor_num: int) -> Array[String]:
	var out: Array[String] = []
	var row: Dictionary = (Tables.table("floors_1_20")["floors"] as Dictionary).get(str(floor_num), {})
	for wave: Dictionary in row.get("waves", []):
		for spawn: Array in wave.get("spawn", []):
			var m: Dictionary = MonsterFactory.row(spawn[0])
			var sort: String = SHOTS if m["style"] != "melee" else BRUTES if m.has("heavy") or str(m.get("way", "")) in ["cull", "stalk"] else SWARM
			if not out.has(sort):
				out.append(sort)
	if row.get("mode", "") == "Boss":
		out.append(BOSS)
	return out


## One number of a hero against one enemy.
static func of(u: CombatUnit, m: CombatUnit, way: String) -> float:
	var all: Dictionary = u.sway.get("now", u.sway.get("ways", {}))
	return 0.0 if all.is_empty() else float((all.get(sort_of(m), {}) as Dictionary).get(way, 0.0))


## One number of the enemies' side.
static func folk(sim: CombatSimulator, way: String) -> float:
	return float((sim.mind.get("folk", {}) as Dictionary).get(way, 0.0))


static func clamped(way: String, value: float, side: String = "heroes") -> float:
	var row: Dictionary = table()[side][way]
	return clampf(value, float(row["ends"][0]), float(row["ends"][1]))


# ------------------------------------------------------------------ what the numbers do, for a hero

## Metres nearer (below zero: further) an enemy seems.
static func pull(u: CombatUnit, m: CombatUnit, victim: CombatUnit, called: bool) -> float:
	var all: Dictionary = u.sway.get("now", u.sway.get("ways", {}))
	if all.is_empty():
		return 0.0
	var mine: Dictionary = all.get(sort_of(m), {})
	var p: float = float(mine.get("finish", 0.0)) * (0.5 - m.ratio()) * 4.0
	if victim != null and victim.team == 0 and victim != u and victim.ratio() < u.ratio() + 0.1:
		p += float(mine.get("guard", 0.0)) * 2.5
	if called:
		p += float(mine.get("together", 0.0)) * 1.4
	return p


## What a place around an enemy costs, by which side of him it is on.
static func place(u: CombatUnit, t: CombatUnit, at: Vector2) -> float:
	var flank: float = of(u, t, "flank")
	return flank * 2.0 * t.facing.dot((at - t.pos).normalized()) if flank != 0.0 and t.target != u.uid else 0.0


## Too short of breath to swing just now, for somebody who has learned to breathe.
static func breathes(u: CombatUnit, t: CombatUnit) -> bool:
	var save: float = of(u, t, "breath")
	return save > 0.0 and u.wind < CombatSimulator.WINDED_AT + 30.0 * save and u.ratio() > 0.35


# ------------------------------------------------------------------ and for the other side

## Metres nearer a hero seems to an enemy, because of what his people have learned about yours.
static func folk_pull(sim: CombatSimulator, u: CombatUnit, h: CombatUnit) -> float:
	if u.boss or (sim.mind.get("folk", {}) as Dictionary).is_empty():
		return 0.0
	var p: float = 0.0
	if h.style != "melee":
		p += folk(sim, "reach_back") * 3.0
	if CombatSimulator.act_of(h.hero).get("id", "") != "" and float(h.special_cd.get("act", 0.0)) <= 0.0:
		p += folk(sim, "break_up") * 1.5
	var on: CombatUnit = sim.unit(h.target)
	if on != null and on.team == 1 and on != u and (on.style != "melee" or MonsterFactory.row(on.kind).has("heals")):
		p += folk(sim, "shield") * 3.0
	return p + folk(sim, "pick_off") * (1.0 - h.ratio()) * 3.0
