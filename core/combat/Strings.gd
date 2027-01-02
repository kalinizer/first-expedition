class_name Strings extends RefCounted
## One blow after another: data/strings.json. What somebody carries and the road they are on give them strings of blows, each of which begins where
## the last one ended. A quick blow takes less time and does less, a slow one more of both, so that nobody is stronger over a minute for it;
## but a slow blow can be knocked out of somebody's hands, and a quick one cannot.

const SHIELDS: Array[String] = ["off_round", "off_buckler", "off_kite", "off_tower", "off_planks", "off_door"]

static var resting: bool = false         # for tests that count blows


static func table() -> Dictionary:
	return Tables.table("strings")


## Somebody who does not know yet which end to hold.
static func raw(h: HeroData) -> bool:
	return h.skill_level(h.main_skill()) < int(table()["learned"]) and not Roads.settled(h)


## How they fight with what they have: {stance, strings, back}. The sword has two ways down each of its roads.
static func way(h: HeroData, kind: String, looks: Dictionary = {}) -> Dictionary:
	if kind == "sword" and both_hands(looks):
		return table()["great"]["low" if str(h.roads.get(kind, "")) == "edge" else ""]
	var rows: Dictionary = (table()["kinds"] as Dictionary).get(kind, {})
	var road: String = str(h.roads.get(kind, ""))
	var second: Array = rows.keys().filter(func(r: String) -> bool: return r.begins_with(road + "/"))
	if road != "" and not second.is_empty() and (table()["close"] as Array).any(func(t: String) -> bool: return h.has_trait(t)):
		return rows[second[0]]
	return rows.get(road, {})


static func both_hands(looks: Dictionary) -> bool:
	return str(looks.get("main", "")) == "main_greatsword" and str(looks.get("off", "")) == ""


static func weight(blow: String) -> float:
	for w: String in ["quick", "slow"]:
		if (table()[w]["blows"] as Array).has(blow):
			return float(table()[w]["time"])
	return 1.0


## u begins a blow: which one it is, and how much of a middle one.
static func begin(sim: CombatSimulator, u: CombatUnit) -> void:
	u.blow = ""
	u.tempo = 1.0
	u.bent = false
	if resting or u.hero == null or u.scavenged != "" or u.special_cd.has("bare") or u.hero.weapon_broken():
		return
	var kind: String = CombatSimulator.hand_kind(u)
	var both: bool = both_hands(u.hero.visual)
	var known: Array = way(u.hero, kind, u.hero.visual).get("strings", [])
	if known.is_empty():
		return
	var late: bool = sim.time - u.blow_at > u.interval * (1.0 + float(table()["again"]))
	u.blow_at = sim.time
	if raw(u.hero):
		u.blow = str((table()["raw"] as Dictionary).get(kind, [""])[0])
		return
	var run: Dictionary = table()["run"]
	if u.style == "melee" and sim.time - u.ran_at < 0.25 and u.ran >= float(run["far"]) and (run["kinds"] as Array).has(kind) and not both:
		u.ran = 0.0
		u.blow = run["blow"]
		u.string_at = 0
		u.tempo = weight(u.blow)
		return
	u.ran = 0.0
	if late or u.string_at >= (known[u.string % known.size()] as Array).size():
		u.string += 1 if not late else 0
		u.string_at = 0
	var string: Array = known[(u.string + u.uid) % known.size()]
	u.blow = string[mini(u.string_at, string.size() - 1)]
	u.string_at += 1
	if u.blow.begins_with("shield_") and not str(u.hero.visual.get("off", "")) in SHIELDS:
		u.blow = "hilt"
	u.tempo = weight(u.blow)


## Whoever they meant is down before the blow comes. It is not thrown away: once, and only while the arm is still coming, it goes over into
## another one, for somebody who stands within its reach. It costs a moment, and some of its strength.
static func turns(sim: CombatSimulator, u: CombatUnit) -> void:
	if resting or u.bent or u.windup < 0.0 or u.style != "melee" or u.boss or u.block_id >= 0:
		return
	var t: CombatUnit = sim.unit(u.target)
	if t != null and t.active():
		return
	var rule: Dictionary = table()["turns"]
	var best: CombatUnit = null
	for o: CombatUnit in sim.in_it(1 - u.team):
		if not o.hidden and o.pos.distance_to(u.pos) - o.radius < u.reach + 0.3 and u.facing.dot((o.pos - u.pos).normalized()) > float(rule["front"]) \
				and (best == null or o.pos.distance_squared_to(u.pos) < best.pos.distance_squared_to(u.pos)):
			best = o
	if best == null:
		return
	u.bent = true
	u.target = best.uid
	u.windup += float(rule["costs"])
	u.tempo *= float(rule["keeps"])
	if u.hero != null and not raw(u.hero) and u.scavenged == "":
		var to_left: bool = u.facing.angle_to(best.pos - u.pos) < 0.0
		u.blow = str((rule["great"] as Array if both_hands(u.hero.visual) else (rule["into"] as Dictionary).get(CombatSimulator.hand_kind(u), ["", ""]) as Array)[0 if to_left else 1])
	sim._face(u, best.pos)
	sim.events.append({"t": "turned_blow", "uid": u.uid, "to": best.uid})
