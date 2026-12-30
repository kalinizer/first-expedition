class_name Forms extends RefCounted
## Techniques nobody wrote down: when this happens, they do that, at a price. Put together out of data/forms.json from what
## somebody has done often and who they are. The id says all of it, form:weapon:when:then:price:name, so a technique goes into a
## save, a copy or another account as one word, and means the same there.
## In a fight on() is asked wherever something happens that could set one off. Nobody without one is touched by any of this.

const KIND: String = "form:"
const REACH: float = 3.5
const MOST: int = 6                      # two for each of three weapons
const TIME: float = 3.0
const BARED: float = 0.25                # how much worse a blow is for somebody who has opened themselves

static var _rows: Dictionary = {}


static func table() -> Dictionary:
	return Tables.table("forms")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func is_one(id: String) -> bool:
	return id.begins_with(KIND)


static func part(id: String, i: int) -> String:
	return id.get_slice(":", i)


static func sound(id: String) -> bool:
	var p: PackedStringArray = id.split(":")
	return p.size() == 6 and p[0] == "form" and (table()["arms"] as Dictionary).has(p[1]) and (table()["when"] as Dictionary).has(p[2]) \
		and (table()["then"] as Dictionary).has(p[3]) and (table()["price"] as Dictionary).has(p[4]) and p[5].is_valid_int() and int(p[5]) >= 0 and int(p[5]) < 32 \
		and goes(p[1], p[2], p[3], p[4])


## Read like a technique out of skills.json. {} for nonsense.
static func row(id: String) -> Dictionary:
	if not _rows.has(id):
		_rows[id] = {"id": id, "name": called(id), "text": text(id), "effects": {}, "needs": {}, "weapon": part(id, 1)} if sound(id) else {}
	return _rows[id]


static func called(id: String) -> String:
	var n: int = int(part(id, 5))
	var a: Array = table()["when"][part(id, 2)]["words"]
	var b: Array = table()["then"][part(id, 3)]["words"]
	return "%s %s" % [a[n % 4], b[(n / 4) % 4]]


static func text(id: String) -> String:
	return "%s, %s. %s." % [table()["when"][part(id, 2)]["text"], table()["then"][part(id, 3)]["text"], table()["price"][part(id, 4)]["text"]]


static func hands(weapon: String) -> String:
	if weapon == "satchel":
		return "mend"
	var style: String = str(Tables.table("heroes")["weapons"][weapon]["style"])
	return "shot" if style == "ranged" else style


## Whether the parts make sense together, in those hands.
static func goes(weapon: String, w: String, t: String, p: String) -> bool:
	var hand: String = hands(weapon)
	var when: Dictionary = table()["when"][w]
	var then: Dictionary = table()["then"][t]
	var price: Dictionary = table()["price"][p]
	return (when.get("hands", [hand]) as Array).has(hand) and (then.get("hands", [hand]) as Array).has(hand) and not (then.get("not", []) as Array).has(w) \
		and not (price.get("not", []) as Array).has(w) and not (price.get("not", []) as Array).has(t)


## Of this hero with what is in their hands.
static func of(h: HeroData) -> Array[String]:
	var out: Array[String] = []
	for id: String in h.fused_skills:
		if is_one(id) and part(id, 1) == str(h.weapon["kind"]) and sound(id):
			out.append(id)
	return out


## The same technique with another weapon: "" where that cannot be done.
static func in_hands(id: String, weapon: String) -> String:
	return "form:%s:%s:%s:%s:%s" % [weapon, part(id, 2), part(id, 3), part(id, 4), part(id, 5)] if hands(weapon) == hands(part(id, 1)) and goes(weapon, part(id, 2), part(id, 3), part(id, 4)) else ""


## Whatever it is held in, it is the same thing.
static func same(a: String, b: String) -> bool:
	return is_one(a) and is_one(b) and a.substr(a.find(":", 5)) == b.substr(b.find(":", 5)) and hands(part(a, 1)) == hands(part(b, 1))


# ------------------------------------------------------------------ making one up

static func _pick(rng: DeterministicStream, odds: Dictionary) -> String:
	var sum: float = 0.0
	for k: String in odds:
		sum += float(odds[k])
	var at: float = rng.range_f(0.0, sum)
	for k: String in odds:
		at -= float(odds[k])
		if at < 0.0:
			return k
	return odds.keys()[-1]


static func _drawn(h: HeroData, r: Dictionary) -> float:
	var out: float = 1.0
	for t: String in r.get("traits", []):
		out += 1.5 if h.has_trait(t) else 0.0
	return out


## What would come to them now: from what they have done most, then from who they are.
static func make(h: HeroData, rng: DeterministicStream) -> String:
	var weapon: String = h.weapon["kind"]
	var odds: Dictionary = {}
	for w: String in table()["when"]:
		var r: Dictionary = table()["when"][w]
		var much: float = 0.6 if str(r["feat"]) == "" else minf(3.0, float(h.feats.get(r["feat"], 0)) / float(r["usual"]))
		if much >= 0.5 and (r.get("hands", [hands(weapon)]) as Array).has(hands(weapon)):
			odds[w] = much * _drawn(h, r)
	var when: String = _pick(rng, odds)
	odds = {}
	for t: String in table()["then"]:
		if goes(weapon, when, t, "plain"):
			odds[t] = _drawn(h, table()["then"][t])
	var then: String = _pick(rng, odds)
	return "form:%s:%s:%s:%s:%d" % [weapon, when, then, _price(h, rng, weapon, when, then), rng.range_i(0, 15)]


static func _price(h: HeroData, rng: DeterministicStream, weapon: String, when: String, then: String) -> String:
	var odds: Dictionary = {}
	for p: String in table()["price"]:
		if goes(weapon, when, then, p):
			odds[p] = _drawn(h, table()["price"][p])
	return _pick(rng, odds)


## The same thing in other hands: one part of it is theirs.
static func varied(id: String, h: HeroData, rng: DeterministicStream) -> String:
	var weapon: String = part(id, 1)
	var when: String = part(id, 2)
	var then: String = part(id, 3)
	var price: String = part(id, 4)
	if rng.chance(0.5):
		var odds: Dictionary = {}
		for t: String in table()["then"]:
			if t != then and goes(weapon, when, t, price):
				odds[t] = _drawn(h, table()["then"][t])
		then = _pick(rng, odds)
	else:
		var odds: Dictionary = {}
		for p: String in table()["price"]:
			if p != price and goes(weapon, when, then, p):
				odds[p] = _drawn(h, table()["price"][p])
		price = _pick(rng, odds)
	return "form:%s:%s:%s:%s:%d" % [weapon, when, then, price, rng.range_i(0, 15)]


# ------------------------------------------------------------------ in a fight

static func _rest(id: String) -> float:
	return float(table()["when"][part(id, 2)]["rest"]) * float(table()["then"][part(id, 3)]["worth"]) * float(table()["price"][part(id, 4)].get("rest", 1.0))


## Something happened to u that could set one off. t is whom it is about: whoever struck, was struck, or fell.
static func on(sim: CombatSimulator, u: CombatUnit, when: String, t: CombatUnit) -> void:
	if u.hero == null or not u.active() or u.panic > 0.0 or sim.busy_form or u.hero.weapon_broken() or u.scavenged != "" or NightWatch.quiet(sim):
		return
	for id: String in u.hero.fused_skills:
		if not is_one(id) or part(id, 2) != when or part(id, 1) != str(u.hero.weapon["kind"]) or float(u.special_cd.get(id, 0.0)) > 0.0 or row(id).is_empty():
			continue
		sim.busy_form = true             # what comes of one never sets off another
		var done: bool = _do(sim, u, t, part(id, 3), float(table()["price"][part(id, 4)]["pays"]))
		sim.busy_form = false
		if done:
			u.special_cd[id] = _rest(id)
			_pay(sim, u, part(id, 4))
			u.hero.add_feat("forms")
			Stolen.shown(sim, id, u.hero.given_name())
			sim.events.append({"t": "act", "uid": u.uid, "id": "form", "name": called(id)})
			return


## A blow of theirs has landed and t still stands.
static func struck(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, front: bool, crit: bool, fresh: bool) -> void:
	if sim.busy_form or not u.hero.fused_skills.any(is_one):
		return
	if fresh:
		on(sim, u, "fresh", t)
	if crit:
		on(sim, u, "crit", t)
	if not front and u.style == "melee":
		on(sim, u, "behind", t)
	if u.winded:
		on(sim, u, "spent", t)
	if u.ratio() < 0.35:
		on(sim, u, "edge", t)
	if u.style == "melee":
		if sim._close_to(u.pos) >= 3:
			on(sim, u, "crowd", t)
	else:
		var far: float = u.pos.distance_to(t.pos)
		if far > 5.0:
			on(sim, u, "far", t)
		elif far - t.radius < 3.5:
			on(sim, u, "near", t)


## One of ours was hit hard: whoever stands beside them may answer.
static func friend_hit(sim: CombatSimulator, hurt: CombatUnit, by: CombatUnit) -> void:
	if sim.busy_form or hurt.ratio() > 0.5:
		return
	for a: CombatUnit in sim.in_it(0):
		if a != hurt and a.hero.fused_skills.any(is_one) and a.pos.distance_to(hurt.pos) < REACH:
			on(sim, a, "friend", by)


static func _do(sim: CombatSimulator, u: CombatUnit, t: CombatUnit, what: String, k: float) -> bool:
	if what in ["again", "bleed", "stagger", "push", "topple", "chill", "slip"] and not _reaches(sim, u, t):
		t = _next(sim, u)
		if t == null:
			return false
	var near: Array[CombatUnit] = sim.in_it(0).filter(func(a: CombatUnit) -> bool: return a != u and a.pos.distance_to(u.pos) < REACH)
	match what:
		"again":
			sim._strike(u, t, 0.7 * k)
		"bleed":
			t.bleed += u.power * 0.8 * k
			t.bleed_by = u.uid
		"stagger":
			if t.boss:
				CombatRules.shake(sim, t, 14.0 * k)
			else:
				t.stagger = maxf(t.stagger, 1.0 * k)
				t.windup = -1.0
		"push":
			if t.boss:
				CombatRules.shake(sim, t, 10.0 * k)
			else:
				var before: Vector2 = t.pos
				t.pos += (t.pos - u.pos).normalized() * 1.6 * k
				sim._keep_inside(t, before)
				t.windup = -1.0
		"topple":
			CombatRules.shake(sim, t, 28.0 * k)
		"chill":
			if t.boss:
				CombatRules.shake(sim, t, 10.0 * k)
			t.special_cd["chilled"] = TIME * k
		"wide":
			var all: Array[CombatUnit] = sim.in_it(1).filter(func(m: CombatUnit) -> bool: return _there(sim, u, m) and m.pos.distance_to(u.pos if u.style == "melee" or t == null else t.pos) - m.radius < 2.4)
			if all.size() < 2:
				return false
			for m: CombatUnit in all:
				if m.active():
					sim._strike(u, m, 0.4 * k)
		"slip":
			var old: Vector2 = u.pos
			u.pos = t.pos - t.facing * (t.radius + u.radius + 0.2)
			sim._keep_inside(u, old)
			u.facing = (t.pos - u.pos).normalized()
			u.cooldown = minf(u.cooldown, 0.25)
		"breath":
			if u.wind > 70.0:
				return false
			u.wind = minf(sim.wind_top(u), u.wind + 26.0 * k)
			u.winded = false
		"mend":
			if u.ratio() > 0.85:
				return false
			u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.07 * k)
		"shelter":
			if near.is_empty():
				return false
			u.special_cd["shelter"] = maxf(float(u.special_cd.get("shelter", 0.0)), TIME * k)
		"call":
			if near.is_empty():
				return false
			u.special_cd["rally"] = maxf(float(u.special_cd.get("rally", 0.0)), TIME * k)
		"calm":
			if not near.any(func(a: CombatUnit) -> bool: return a.panic > 0.0 or a.fear > 25.0):
				return false
			for a: CombatUnit in near:
				a.panic = 0.0
				a.hero.add_stress(-3.0 * k)
		"draw":
			var turned: bool = false
			for m: CombatUnit in sim.in_it(1):
				if not m.boss and _there(sim, u, m) and m.target != u.uid and m.pos.distance_to(u.pos) < REACH + 1.0:
					m.target = u.uid
					turned = true
			if not turned:
				return false
	return true


static func _next(sim: CombatSimulator, u: CombatUnit) -> CombatUnit:
	var m: CombatUnit = sim._nearest(u.pos, sim.in_it(1).filter(func(e: CombatUnit) -> bool: return _there(sim, u, e)))
	return m if m != null and _reaches(sim, u, m) else null


## To be seen, still fighting, and no wall between.
static func _there(sim: CombatSimulator, u: CombatUnit, m: CombatUnit) -> bool:
	return m.active() and not m.hidden and not m.special_cd.has("leaving") and sim.bp.together(m.pos, u.pos)


static func _reaches(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> bool:
	return t != null and t.team == 1 and _there(sim, u, t) and t.pos.distance_to(u.pos) - t.radius <= u.reach + 0.7


static func _pay(sim: CombatSimulator, u: CombatUnit, price: String) -> void:
	match price:
		"wind": sim._strain(u, 14.0)
		"slow": u.cooldown += 0.7
		"bare": u.special_cd["bared"] = TIME
		"blood": u.hp = maxf(1.0, u.hp - u.max_hp * 0.03)
		"edge_worn": sim._wear(u, 1.5)
		"nerve": u.hero.add_stress(1.5)
