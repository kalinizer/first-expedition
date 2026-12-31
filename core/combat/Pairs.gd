class_name Pairs extends RefCounted
## A move two people have found together. Friends who come through a won fight side by side sometimes work one out by themselves, made of how
## both of them fight. In a fight they use it once, on something worth it, when both can reach it. When one of them is gone so is the move:
## there is nobody to do the other half. Numbers and words: data/mechanics.json, "pairs".
## GameSession.pairs: "idA|idB" -> {name, does, day, floor}. In a fight they lie in sim.mind["pairs"], with "used" on what has been done.


static func table() -> Dictionary:
	return Tables.table("mechanics")["pairs"]


static func of(s: GameSession, id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: String in s.pairs:
		if key.get_slice("|", 0) == id or key.get_slice("|", 1) == id:
			out.append({"with": key.get_slice("|", 1) if key.get_slice("|", 0) == id else key.get_slice("|", 0)}.merged(s.pairs[key]))
	return out


static func words(does: String) -> String:
	return str(table()["does"][does]["text"])


# ------------------------------------------------------------------ at home

## After a won fight: friends who both came home may have found something. Once a fight, and nobody has more than a few.
static func after(s: GameSession, r: Dictionary) -> void:
	if r["outcome"] != "clear" or not bool(table()["on"]):
		return
	var here: Array = r["survivors"]
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "PAIR", int(s.cursors.get("RAID", 0)))
	for t: Dictionary in s.bonds.ties:
		var key: String = SocialBondManager._key(t["a"], t["b"])
		if t["type"] != "bonded" or s.pairs.has(key) or not here.has(t["a"]) or not here.has(t["b"]) \
				or of(s, t["a"]).size() >= int(table()["each"]) or of(s, t["b"]).size() >= int(table()["each"]) or not rng.chance(float(table()["chance"])):
			continue
		var a: HeroData = s.hero(key.get_slice("|", 0))
		var b: HeroData = s.hero(key.get_slice("|", 1))
		var does: String = _does(a, b)
		var taken: Array = s.pairs.values().map(func(p: Dictionary) -> String: return p["name"])
		var name: String = ""
		for i: int in 12:
			name = str(rng.pick(table()["names"])).format({"thing": rng.pick(table()["does"][does]["things"]), "a": a.given_name(), "b": b.given_name(), "place": r["floor_name"]})
			if not taken.has(name):
				break
		s.pairs[key] = {"name": name, "does": does, "day": s.clock.day(), "floor": int(r["floor"])}
		r["pair"] = {"name": name, "text": str(table()["found"]).format({"a": a.given_name(), "b": b.given_name(), "name": name, "does": words(does)})}
		s.say(r["pair"]["text"], "bond")
		return


## What comes of two ways to fight. The heavier hand decides.
static func _does(a: HeroData, b: HeroData) -> String:
	for does: String in table()["does"]:
		var kinds: Array = table()["does"][does]["weapons"]
		if kinds.has(a.weapon["kind"]) or kinds.has(b.weapon["kind"]):
			return does
	return "both"


## Every dawn: a move whose other half is gone is over. Somebody dragged off may still come back.
static func dawn(s: GameSession) -> void:
	for key: String in s.pairs.keys():
		for i: int in 2:
			var id: String = key.get_slice("|", i)
			if s.hero(id) != null or str(s.taken.get("id", "")) == id:
				continue
			var left: HeroData = s.hero(key.get_slice("|", 1 - i))
			if left != null:
				s.say(str(table()["over"]).format({"who": left.given_name(), "name": s.pairs[key]["name"]}), "grief")
			s.pairs.erase(key)
			break


# ------------------------------------------------------------------ in the fight

static func bring(s: GameSession) -> void:
	if not bool(table()["on"]):
		return
	var here: Dictionary = {}
	for key: String in s.pairs:
		if s.raid_squad.has(key.get_slice("|", 0)) and s.raid_squad.has(key.get_slice("|", 1)):
			here[key] = {"name": s.pairs[key]["name"], "does": s.pairs[key]["does"], "used": false}
	if not here.is_empty():
		s.raid.mind["pairs"] = here


## True when they have just done it. Whoever strikes first asks; the other has to be free as well.
static func turn(sim: CombatSimulator, u: CombatUnit) -> bool:
	var all: Dictionary = sim.mind.get("pairs", {})
	if all.is_empty() or u.cooldown > 0.0 or u.windup >= 0.0 or u.winded:
		return false
	for key: String in all:
		var p: Dictionary = all[key]
		if p["used"] or not key.contains(u.hero.hero_id):
			continue
		for o: CombatUnit in sim.in_it(0):
			if o == u or not key.contains(o.hero.hero_id) or o.panic > 0.0 or o.stagger > 0.0 or o.winded:
				continue
			var t: CombatUnit = _on(sim, u, o)
			if t != null:
				p["used"] = true
				_do(sim, p, u, o, t)
				return true
	return false


## Something both can reach that will still be standing after two ordinary blows.
static func _on(sim: CombatSimulator, u: CombatUnit, o: CombatUnit) -> CombatUnit:
	var best: CombatUnit = null
	for m: CombatUnit in sim.in_it(1):
		if m.hidden or m.flees or m.kind == LeftBehind.KIND or not (m.boss or m.elite != "" or m.hp > (u.power + o.power) * float(table()["worth"])):
			continue
		if [u, o].all(func(a: CombatUnit) -> bool: return a.pos.distance_to(m.pos) < a.reach + m.radius + 1.0 and sim.bp.sees(a.pos, m.pos)) and (best == null or m.hp > best.hp):
			best = m
	return best


static func _do(sim: CombatSimulator, p: Dictionary, u: CombatUnit, o: CombatUnit, t: CombatUnit) -> void:
	var r: Dictionary = table()["does"][p["does"]]
	sim.events.append({"t": "chain", "id": "pair", "name": p["name"], "uid": u.uid, "on": t.uid})
	sim.timeline.append({"at": sim.time, "kind": "pair", "hero": u.hero.hero_id, "name": u.label, "with": o.label, "what": p["name"], "on": t.label})
	if r.has("stagger"):
		t.windup = -1.0
		t.stagger = maxf(t.stagger, float(r["stagger"]) * (0.5 if t.boss else 1.0))
	var armor: float = t.armor
	if r.has("opens"):
		t.armor *= 1.0 - float(r["opens"])
	for a: CombatUnit in [o, u]:
		if r.has("breath"):
			a.wind = minf(100.0, a.wind + float(r["breath"]))
			a.hp = minf(a.max_hp, a.hp + a.max_hp * float(r["heals"]))
		sim._face(a, t.pos)
		a.set_state("attack", true)
		a.cooldown = maxf(a.cooldown, a.interval)
		if t.active():
			sim._strike(a, t, float(r["blow"]))
	t.armor = armor
