class_name Anatomy extends RefCounted
## Where on the body a blow lands. See docs/APEX_BODY.md.
##
## The place comes from who struck whom on which tick and from the fight's own body_seed. Nothing is drawn from
## a stream anybody else uses, so a fight goes exactly as it did before blows had a place.
## CombatUnit.parts holds what each part has taken, as a share of their whole health. A limb or a head that has
## taken enough gives, once in a fight, for both sides alike; CombatUnit.gave keeps which ones.

static var giving: bool = true            # for fights that begin now; a test turns it off to show that nothing else has changed


static func table() -> Dictionary:
	return Tables.table("anatomy")


## "head", "body", "arm_r" (the weapon), "arm_l" (the shield), "leg_r" or "leg_l". On four legs the arms are the forelegs.
## tick: when, if not now. The picture asks before the blow lands, so that the weapon goes where it will count.
static func struck(sim: CombatSimulator, by: CombatUnit, t: CombatUnit, tick: int = -1) -> String:
	var tab: Dictionary = table()
	var aim: Dictionary = (tab["aims"] as Dictionary).get(_strikes_with(by), tab["aims"]["blow"])      # whatever was lying around is a thing to hit with
	var build: String = build_of(t)
	var allows: Dictionary = (tab["builds"] as Dictionary).get(build, {})
	var low: Dictionary = tab["low"] if build == "" and by.style == "melee" and build_of(by) in ["small", "beast"] else {}
	var way: Vector2 = way_from(by, t)
	var behind: Dictionary = tab["behind"] if t.facing.dot(way) < -0.25 else {}
	var side: float = way.dot(Vector2(-t.facing.y, t.facing.x))          # above 0: from their right
	var weights: PackedFloat32Array = []
	var all: float = 0.0
	for part: String in tab["order"]:
		var limb: String = part.get_slice("_", 0)
		var w: float = float(aim[limb]) * float(allows.get(limb, 1.0)) * float(low.get(limb, 1.0)) * float(behind.get(limb, 1.0))
		if limb != part:
			var near: bool = (side > 0.0) == part.ends_with("_r")
			w *= 0.5 * (lerpf(1.0, float(tab["near_side"] if near else tab["far_side"]), absf(side)))
		weights.append(w)
		all += w
	var x: float = DeterministicStream.derive(sim.body_seed, "BODY", (sim.ticks if tick < 0 else tick) * 1000000 + by.uid * 1000 + t.uid).randf01() * all
	for i: int in weights.size():
		x -= weights[i]
		if x < 0.0:
			return tab["order"][i]
	return "body"


## What they wear covers the chest better than the arms, and the head hardly: how much more or less than its worth it takes off a blow
## that lands there. Over a whole fight it is worth what it says, see "covers" in data/heroes.json.
static func covered(t: CombatUnit, part: String) -> float:
	if t.hero == null or t.hero.armour.is_empty() or t.armor <= 0.0 or not giving:
		return 0.0
	var over: Dictionary = Tables.table("heroes")["armours"][t.hero.armour["kind"]]["covers"]
	return t.hero.armour_worth() * (float(over[part.get_slice("_", 0)]) - 1.0)


## What a blow that was stopped lands on: the arm behind the shield, or the one that turned it aside.
static func stopped_by(t: CombatUnit) -> String:
	return "arm_l" if (Tables.table("heroes")["weapons"] as Dictionary).get(CombatSimulator.hand_kind(t), {}).has("shield") else "arm_r"


static func take(t: CombatUnit, part: String, dmg: float) -> void:
	t.parts[part] = float(t.parts.get(part, 0.0)) + dmg / t.max_hp


## Whether this blow was the one too many for that part. Bosses have parts of their own. Draws no luck.
static func gives(sim: CombatSimulator, t: CombatUnit, part: String, by: CombatUnit) -> void:
	var row: Dictionary = (table()["gives"] as Dictionary).get(part, {})
	if not sim.gives or t.boss or row.is_empty() or t.gave.has(part) or t.bound_up.has(part) or float(t.parts.get(part, 0.0)) < float(row["at"]):
		return
	var limits: Dictionary = table()["limits"]
	var guards: int = t.gave.keys().filter(func(p: String) -> bool: return table()["gives"][p].has("guards")).size()
	if t.gave.size() >= int(limits["parts"]) or row.has("guards") and guards >= int(limits["guards"]):
		return                           # worn down is enough, nobody spirals
	t.gave[part] = by.uid
	_lose(t, row)
	t.stagger = maxf(t.stagger, float(row.get("stagger", 0.0)))
	sim.events.append({"t": "gives", "uid": t.uid, "part": part, "by": by.uid, "says": row["says"]})


## What they can do was worked out anew: what gave has still given.
static func still_gone(u: CombatUnit) -> void:
	for part: String in u.gave:
		_lose(u, table()["gives"][part])


## A strip of cloth round it: the arm holds again, the leg carries. What the parts have taken stays, for the wound they bring home.
static func bound(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.gave.is_empty():
		return
	u.bound_up.merge(u.gave)
	u.gave.clear()
	sim._refresh(u)


static func _lose(u: CombatUnit, row: Dictionary) -> void:
	u.power *= float(row.get("power", 1.0))
	u.block *= float(row.get("block", 1.0))
	u.dodge *= float(row.get("dodge", 1.0))
	u.speed *= float(row.get("speed", 1.0))


## The part that took the most, or "" when nothing has a place: a fight saved by an older build, or cold and hunger alone.
static func worst(parts: Dictionary) -> String:
	var out: String = ""
	for part: String in table()["order"]:             # in one order everywhere, so that a tie falls the same way
		if float(parts.get(part, 0.0)) > float(parts.get(out, 0.0)):
			out = part
	return out


static func way_from(by: CombatUnit, t: CombatUnit) -> Vector2:
	var d: Vector2 = by.pos - t.pos
	return d.normalized() if d.length_squared() > 0.0001 else t.facing


static func build_of(u: CombatUnit) -> String:
	if u.team == 0:
		return ""
	for l: String in MonsterFactory.row(u.kind).get("layers", []):
		if l.begins_with("body_"):
			return str((table()["build_of"] as Dictionary).get(l, ""))
	return ""


static func _strikes_with(u: CombatUnit) -> String:
	return CombatSimulator.hand_kind(u) if u.hero != null else Wounds.harm_of(u.kind)
