class_name HighStars extends RefCounted
## What five and six stars are, beyond a higher ceiling: one condition they go on, one act that only they have, and for anybody who has
## earned it, a weapon that is theirs. Numbers and words in data/high_stars.json.


static func table() -> Dictionary:
	return Tables.table("high_stars")


static func has_will(h: HeroData) -> bool:
	return h.star_rank >= int(table()["from"])


# ------------------------------------------------------------------ the condition

## Which one. It comes from what happened to them, or else from who they are, and so it never changes.
static func term(h: HeroData) -> String:
	var all: Dictionary = table()["terms"]
	for id: String in all:
		if (all[id]["of"] as Array).has(h.trauma):
			return id
	return all.keys()[posmod(h.hero_id.hash(), all.size())]


## Who or what breaks it in this squad, as words, or "".
static func broken_by(h: HeroData, squad: Array[HeroData], leader_id: String) -> String:
	if not has_will(h):
		return ""
	var id: String = term(h)
	var row: Dictionary = table()["terms"][id]
	if id == "full":
		return str(row["broken"]).format({"count": squad.size()}) if squad.size() < int(row["count"]) else ""
	for o: HeroData in squad:
		if o == h:
			continue
		var is_it: bool = false
		match id:
			"whole":
				is_it = not o.persistent_injuries.is_empty()
			"ready":
				is_it = o.level < h.level * float(row["share"])
			"rested":
				is_it = o.stress > float(row["stress"])
			"led":
				is_it = o.hero_id == leader_id and o.star_rank <= h.star_rank - int(row["below"])
		if is_it:
			return str(row["broken"]).format({"other": o.given_name()})
	return ""


## For the Expedition page: [[text, broken]] for everybody going who has a condition.
static func lines(squad: Array[HeroData], leader_id: String) -> Array:
	var out: Array = []
	for h: HeroData in squad:
		if has_will(h):
			var why: String = broken_by(h, squad, leader_id)
			out.append(["%s: \"%s\"%s" % [h.given_name(), table()["terms"][term(h)]["line"], "" if why == "" else " Today %s. Their own act will not wake." % why], why != ""])
	return out


## Who goes up with their word broken. Decided at the door: what happens inside does not change it.
static func slighted(squad: Array[HeroData], leader_id: String) -> Array[String]:
	var out: Array[String] = []
	for h: HeroData in squad:
		if broken_by(h, squad, leader_id) != "":
			out.append(h.hero_id)
	return out


## Home again. Returns what to say about it, one line for each whose word was broken.
static func settle(home: Array[HeroData], broken: Array) -> Array[String]:
	var said: Array[String] = []
	for h: HeroData in home:
		if not has_will(h):
			continue
		var row: Dictionary = table()["broke" if broken.has(h.hero_id) else "kept"]
		h.loyalty = clampf(h.loyalty + float(row["loyalty"]), 0.0, 100.0)
		if broken.has(h.hero_id):
			h.add_stress(float(row["stress"]))
			said.append("%s had asked for one thing: \"%s\"" % [h.given_name(), table()["terms"][term(h)]["line"]])
	return said


# ------------------------------------------------------------------ the act

static func sign_id(h: HeroData) -> String:
	if has_will(h) and not h.weapon_broken():
		for id: String in table()["signs"]:
			if (table()["signs"][id]["of"] as Array).has(h.weapon["kind"]):
				return id
	return ""


## Their own judgement of when it is bad enough. True when they did it.
static func act(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	if u.special_cd.has("sign") or sim.slighted.has(u.hero.hero_id) or foes.is_empty():
		return false
	var id: String = sign_id(u.hero)
	if id == "":
		return false
	var when: Dictionary = table()["when"]
	var friends: Array[CombatUnit] = sim.living(0)
	var low: int = friends.filter(func(a: CombatUnit) -> bool: return a.ratio() < float(when["share"])).size()
	var boss: CombatUnit = sim.the_boss()
	if low < int(when["friends"]) and u.ratio() >= float(when["edge"]) and (boss == null or not boss.active() or not boss.enraged):
		return false
	var row: Dictionary = table()["signs"][id]
	var more: float = float(table()["seventh" if u.hero.star_rank >= 7 else "sixth"]) if u.hero.star_rank >= 6 else 1.0
	match id:
		"wall":
			u.special_cd["stand"] = float(row["time"]) * more
			for a: CombatUnit in friends.filter(func(f: CombatUnit) -> bool: return f != u):
				a.special_cd["walled"] = float(row["time"]) * more
			u.set_state("block", true)
		"storm":
			var near: Array[CombatUnit] = foes.filter(func(m: CombatUnit) -> bool: return m.pos.distance_to(u.pos) - m.radius < float(row["reach"]))
			if near.is_empty():
				return false
			u.set_state(u.swing, true)
			sim.events.append({"t": "burst", "at": u.pos, "radius": float(row["reach"])})
			for m: CombatUnit in near:
				if m.active():
					sim._strike(u, m, float(row["power"]) * more)
		"still":
			u.set_state(u.swing, true)
			for m: CombatUnit in foes:
				m.windup = -1.0
				m.stagger = maxf(m.stagger, float(row["boss"] if m.boss else row["time"]) * more)
		"hearth":
			u.set_state("cast", true)
			for a: CombatUnit in friends:
				sim._give(u, a, a.max_hp * float(row["heal"]) * more)
				a.panic = 0.0
	u.special_cd["sign"] = 0.0           # the key stays, so it is once in a fight
	u.cooldown = u.interval
	u.hero.add_feat("signs")
	sim.events.append({"t": "callout", "kind": "sign", "uid": u.uid, "text": row["name"]})
	sim.timeline.append({"at": sim.time, "kind": "sign", "hero": u.hero.hero_id, "name": u.label, "act": row["name"]})
	return true


# ------------------------------------------------------------------ the weapon

## A boss has died to this weapon in this hand. "own" when it has just become theirs, "wakes" when somebody else's has got used to them, or "".
static func killed_with(h: HeroData) -> String:
	var w: Dictionary = h.weapon
	var by: Dictionary = w.get_or_add("by", {})
	by[h.hero_id] = int(by.get(h.hero_id, 0)) + 1
	var rule: Dictionary = table()["own"]
	if not w.has("own"):
		if int(by[h.hero_id]) >= int(rule["bosses"]):
			w["own"] = h.hero_id
			return "own"
		return ""
	return "wakes" if w["own"] != h.hero_id and int(by[h.hero_id]) == int(rule["wakes"]) else ""


static func answers(h: HeroData) -> bool:
	return h.weapon.has("own") and (h.weapon["own"] == h.hero_id or int((h.weapon.get("by", {}) as Dictionary).get(h.hero_id, 0)) >= int(table()["own"]["wakes"]))


static func weapon_effect(h: HeroData, key: String) -> float:
	return float((table()["own"]["effects"] as Dictionary).get(key, 0.0)) if h.weapon.has("own") and answers(h) else 0.0


## What there is to say about it on a person's page, or "".
static func weapon_line(h: HeroData) -> String:
	if not h.weapon.has("own"):
		return ""
	return "It is theirs, and nobody else's" if h.weapon["own"] == h.hero_id else "It has got used to them" if answers(h) else "It does not know them yet. A boss would change that"
