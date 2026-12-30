class_name Marks extends RefCounted
## What a mark does besides making somebody bigger. The row of an elite in MonsterFactory.elites() may have "does":
## rise: gets up again once with this share. mend: closes its wounds when nobody has hit it for a while. thorns: this share of a blow in
## close goes back. drink: heals by this share of what it does. dread: wears at everybody near it. hold: whoever is hit is slow for so long.
## first: how hard the first blow is. last: how hard it hits when nearly down. burst: what it leaves where it falls. call: the others hit
## this much harder while it stands. A boss has the same in bp.lore["does"].

const REST: float = 3.0
const NEAR: float = 4.5
const POOL: float = 6.0


static func does(sim: CombatSimulator, u: CombatUnit) -> Dictionary:
	if u.team != 1:
		return {}
	if u.boss:
		return sim.bp.lore.get("does", {})
	return MonsterFactory.elites()[u.elite].get("does", {}) if u.elite != "" else {}


## How much harder a blow of u's is.
static func power(sim: CombatSimulator, u: CombatUnit) -> float:
	var out: float = 1.0
	var own: Dictionary = does(sim, u)
	if own.has("first") and not u.special_cd.has("begun"):
		u.special_cd["begun"] = 0.0
		out *= float(own["first"])
	if own.has("last") and u.ratio() < 0.4:
		out *= float(own["last"])
	for m: CombatUnit in sim.units:
		if m != u and m.team == 1 and m.elite != "" and m.active() and m.pos.distance_to(u.pos) < NEAR * 1.5:
			var c: Dictionary = does(sim, m)
			if c.has("call"):
				return out * float(c["call"])           # one voice is enough
	return out


## u has hit t.
static func hit(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, before: float) -> void:
	var own: Dictionary = does(sim, u)
	if own.has("drink"):
		u.hp = minf(u.max_hp, u.hp + maxf(0.0, before - t.hp) * float(own["drink"]))
	if own.has("hold") and t.active() and t.hp < before:
		t.special_cd["chilled"] = maxf(float(t.special_cd.get("chilled", 0.0)), float(own["hold"]))


## t, one of theirs, has been hit by u.
static func struck(sim: CombatSimulator, t: CombatUnit, u: CombatUnit, dmg: float) -> void:
	var own: Dictionary = does(sim, t)
	if own.has("mend"):
		t.special_cd["struck"] = REST
	if own.has("thorns") and u.style == "melee":
		u.hp = maxf(minf(u.hp, 1.0), u.hp - dmg * float(own["thorns"]))        # it cuts, it does not kill
		u.lowest = minf(u.lowest, maxf(u.ratio(), 0.0))


static func rises(sim: CombatSimulator, t: CombatUnit) -> bool:
	var own: Dictionary = does(sim, t)
	if not own.has("rise") or t.special_cd.has("risen"):
		return false
	t.special_cd["risen"] = 0.0
	t.hp = t.max_hp * float(own["rise"])
	t.bleed = 0.0
	t.stagger = 1.8
	t.windup = -1.0
	t.tag = "Gets up again"
	t.tag_left = 2.0
	sim.events.append({"t": "rises", "uid": t.uid})
	return true


static func fell(sim: CombatSimulator, t: CombatUnit) -> void:
	var own: Dictionary = does(sim, t)
	if own.has("burst") and sim.bp.hazards.filter(func(z: Dictionary) -> bool: return z.has("left")).size() < 4:
		sim.bp.hazards.append({"kind": own["burst"], "pos": t.pos, "radius": 1.5, "left": POOL})


static func tick(sim: CombatSimulator, dt: float) -> void:
	for m: CombatUnit in sim.units:
		if m.team != 1 or not m.active() or m.elite == "" and not m.boss:
			continue
		var own: Dictionary = does(sim, m)
		if own.has("mend") and float(m.special_cd.get("struck", 0.0)) <= 0.0:
			m.hp = minf(m.max_hp, m.hp + m.max_hp * float(own["mend"]) * dt)
		if own.has("dread"):
			for u: CombatUnit in sim.living(0):
				if u.pos.distance_to(m.pos) < NEAR:
					u.hero.add_stress(float(own["dread"]) * dt)
