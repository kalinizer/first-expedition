class_name BossWays extends RefCounted
## What kind of somebody waits at the end of a boss's floor. Each has one way of its own for the first half of the fight, and asks another
## question in the second; neither is a bigger number. Dealt for every account, the same each time. Two floors before it lies what it did
## to others, people at home talk about it and one of them is wrong, and its name is known to whoever asked the right prisoner.
## data/boss_ways.json has words and numbers. A fight keeps it in CombatSimulator.boss_way, empty everywhere else:
##   {kind, asks, uid, state "far"|"on"|"done", at, t, n, open, rest, mate, who, duel, left, told, named, sign}
## GameSession.hearth: "boss_met" floor -> true, "boss_names" floor -> true, "boss_signs" floor of the boss -> [floors it was read on]

const FAR: String = "far"
const ON: String = "on"
const DONE: String = "done"

static var asked: String = ""                        # a test or a picture that wants a certain one
static var asks: String = ""                         # and a certain second half
static var resting: bool = false                     # a test that wants a boss as plain as it used to be


static func table() -> Dictionary:
	return Tables.table("boss_ways")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func row(sim: CombatSimulator) -> Dictionary:
	return table()["kinds"][sim.boss_way["kind"]]


static func has(sim: CombatSimulator, kind: String) -> bool:
	return not sim.boss_way.is_empty() and sim.boss_way.get("kind", "") == kind and not sim.boss_way.has("sign")


## The second half has begun, and this is what it asks.
static func asking(sim: CombatSimulator, what: String) -> bool:
	if sim.boss_way.is_empty() or sim.boss_way.has("sign") or sim.boss_way["asks"] != what:
		return false
	var b: CombatUnit = him(sim)
	return b != null and b.active() and b.enraged


static func him(sim: CombatSimulator) -> CombatUnit:
	return sim.unit(int(sim.boss_way.get("uid", -1)))


# ------------------------------------------------------------------ which floor has which

static func _floor(f: int) -> Dictionary:
	return Tables.table("floors_1_20")["floors"].get(str(f), {})


static func is_boss(f: int) -> bool:
	return _floor(f).get("mode", "") == "Boss"


static func _monster(f: int) -> Dictionary:
	for w: Dictionary in _floor(f)["waves"]:
		for band: Array in w.get("any", [w.get("spawn", [])]):
			for pair: Array in band:
				if bool(MonsterFactory.row(pair[0]).get("boss", false)):
					return MonsterFactory.row(pair[0])
	return {}


## Somebody without hands cannot put the weapon away, and nobody brings a wife who has nobody to call.
static func fits(kind: String, m: Dictionary, f: int) -> bool:
	if m.is_empty() or int(table()["kinds"][kind]["from"]) > f:
		return false
	match kind:
		"bare":
			return (m.get("layers", []) as Array).any(func(l: String) -> bool: return l.begins_with("main_"))
		"wed":
			return not (m.get("adds", []) as Array).is_empty()
	return true


## The one of this floor as {kind, asks}, or {}. Like the floors with a problem: none comes twice before all that can have been dealt.
static func of(root: int, floor_num: int) -> Dictionary:
	if not is_boss(floor_num):
		return {}
	if asked != "":
		return {"kind": asked, "asks": asks if asks != "" else "throws"}
	var left: Array = []
	var second: Array = []
	for f: int in range(1, floor_num + 1):
		if not is_boss(f):
			continue
		var rng: DeterministicStream = DeterministicStream.derive(root, "BOSSWAY", f)
		var can: Array = left.filter(func(k: String) -> bool: return fits(k, _monster(f), f))
		if can.is_empty():
			left = (table()["kinds"] as Dictionary).keys()
			can = left.filter(func(k: String) -> bool: return fits(k, _monster(f), f))
		if second.is_empty():
			second = (table()["asks"] as Dictionary).keys()
		var open_to: Array = second.filter(func(q: String) -> bool: return q != "shuts" or _monster(f).has("guard_hp"))
		if open_to.is_empty():                       # only one is left, and it is not for this one
			second = (table()["asks"] as Dictionary).keys()
			open_to = second.filter(func(q: String) -> bool: return q != "shuts" or _monster(f).has("guard_hp"))
		if can.is_empty():
			continue
		var got: Dictionary = {"kind": rng.pick(can), "asks": rng.pick(open_to)}
		left.erase(got["kind"])
		second.erase(got["asks"])
		if f == floor_num:
			return got
	return {}


## The boss's floor that this one lies before, or 0: the last two before it where one walks about, for only there something can lie.
static func before(floor_num: int) -> int:
	if _floor(floor_num).get("mode", "") != "Annihilation":
		return 0
	var open_ones: int = 0
	for f: int in range(floor_num + 1, floor_num + 8):
		if is_boss(f):
			return f if open_ones < int(rule("signs")) else 0
		open_ones += int(_floor(f).get("mode", "") == "Annihilation")
	return 0


# ------------------------------------------------------------------ what is known at home

static func _kept(s: GameSession, key: String) -> Dictionary:
	return s.hearth.get(key, {})


static func met(s: GameSession, f: int) -> bool:
	return _kept(s, "boss_met").has(str(f)) or s.floors_cleared >= f


static func named(s: GameSession, f: int) -> bool:
	return _kept(s, "boss_names").has(str(f)) or s.floors_cleared >= f


static func learn_name(s: GameSession, f: int) -> void:
	(s.hearth.get_or_add("boss_names", {}) as Dictionary)[str(f)] = true


## What it is called by whoever has not been told.
static func stranger(b: FloorBlueprint) -> String:
	var n: String = str(_monster(b.floor_number).get("name", b.boss_title))
	return n if n.begins_with("The ") else "The " + n


## What people at home say about the one on this floor: [{who, text, wrong}]. One of them is wrong, and nobody knows which. Whoever has
## met it knows better, and says so.
static func said(s: GameSession, f: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var way: Dictionary = of(s.root, f)
	if way.is_empty() or f <= s.floors_cleared or resting:
		return out
	var t: Dictionary = table()["kinds"]
	if met(s, f):
		out.append({"who": "", "text": str(t[way["kind"]]["met"]), "wrong": false})
		out.append({"who": "", "text": str(table()["asks"][way["asks"]]["met"]), "wrong": false})
		return out
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "BOSSWAY", 1000 + f)
	var others: Array = t.keys().filter(func(k: String) -> bool: return k != way["kind"])
	var lines: Array = [[str(t[way["kind"]]["talk"]), false], [str(t[rng.pick(others)]["talk"]), true], [str(table()["asks"][way["asks"]]["talk"]), false]]
	var tellers: Array = s.heroes.map(func(h: HeroData) -> String: return h.hero_id)
	tellers.sort()
	for l: Array in rng.shuffled(lines):
		if tellers.is_empty():
			break
		var id: String = tellers.pop_at(rng.range_i(0, tellers.size() - 1))
		out.append({"who": s.hero(id).given_name(), "text": l[0], "wrong": l[1]})
	return out


## What the squads before it read off the ground, for the door: always true.
static func read(s: GameSession, f: int) -> String:
	var way: Dictionary = of(s.root, f)
	var on: Array = _kept(s, "boss_signs").get(str(f), [])
	if way.is_empty() or on.is_empty() or f <= s.floors_cleared:
		return ""
	return str(table()["text"]["read"]).format({"floor": on[-1], "sign": table()["kinds"][way["kind"]]["sign"]})


# ------------------------------------------------------------------ into the fight

static func lay(s: GameSession, mission: String) -> void:
	var sim: CombatSimulator = s.raid
	var f: int = sim.bp.floor_number
	if resting or mission != "" or sim.bp.patrol or sim.front != null or not Echo.at(s, f, mission).is_empty() or f <= s.floors_cleared:
		return
	if sim.bp.mission_mode != "Boss":
		_sign(s)
		return
	var way: Dictionary = of(s.root, f)
	if way.is_empty():
		return
	put(sim, way["kind"], way["asks"], met(s, f), named(s, f))
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "BOSSWAY", 3000 + f)
	sim.boss_way["duels"] = rng.chance(rule("duel_chance"))
	sim.boss_way["stays"] = rng.chance(rule("stay"))
	(s.hearth.get_or_add("boss_met", {}) as Dictionary)[str(f)] = true


static func put(sim: CombatSimulator, kind: String, second: String, was_met: bool, is_named: bool) -> void:
	sim.boss_way = {"kind": kind, "asks": second, "uid": -1, "state": FAR, "at": Vector2.ZERO, "t": 0.0, "n": 0, "open": 0.0, "rest": 0.0,
		"mate": -1, "who": -1, "one": -1, "duel": "", "left": 0.0, "told": 0, "named": is_named, "met": was_met, "go": Vector2.INF, "duels": true, "stays": false, "down": false}
	for m: CombatUnit in sim.units:
		if m.boss and m.team == 1:
			enter(sim, m)


## On the two floors before it lies what it did to somebody, in a place the squad comes past.
static func _sign(s: GameSession) -> void:
	var sim: CombatSimulator = s.raid
	var f: int = before(sim.bp.floor_number)
	if f == 0 or sim.bp.land == null or sim.bp.rooms.is_empty() or not Explore.on(sim) or of(s.root, f).is_empty():
		return
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "BOSSWAY", 2000 + sim.bp.floor_number)
	var way: Array[int] = Wilds.way(sim.bp)
	var room: int = way[clampi(rng.range_i(1, maxi(1, way.size() - 2)), 0, way.size() - 1)]
	var site: Vector2 = sim.bp.land.sites[room]
	sim.boss_way = {"sign": of(s.root, f)["kind"], "for": f, "at": sim.bp.land.beside(site + Vector2.from_angle(rng.range_f(0.0, TAU)) * 2.2, site), "told": 0}


static func enter(sim: CombatSimulator, m: CombatUnit) -> void:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign") or int(q["uid"]) >= 0 or not m.boss:
		return
	q["uid"] = m.uid
	q["at"] = m.pos
	var r: Dictionary = row(sim)
	var more: float = rule("tougher") * float(r.get("hp", 1.0))
	m.max_hp *= more
	m.hp *= more
	if not bool(q["named"]):
		m.label = stranger(sim.bp)
	match str(q["kind"]):
		"loath":
			m.pos = Vector2(sim.bp.size.x - 4.4, 2.4)
			m.last_pos = m.pos
			m.special_cd["let_be"] = Mishaps.EVER
			q["n"] = ceili(m.hp)
		"wed":
			m.max_hp *= float(r["share"])
			m.hp *= float(r["share"])
			var other: CombatUnit = sim._spawn(str(MonsterFactory.row(m.kind)["adds"][0]), (m.pos + Vector2(0.0, 2.4)).clamp(Vector2(1, 1), sim.bp.size - Vector2(1, 1)))
			other.max_hp = m.max_hp * float(r["mate_hp"])
			other.hp = other.max_hp
			other.power *= float(r["mate_power"])
			other.label = str(r["mate"])
			other.special_cd["last"] = Mishaps.EVER          # this one does not run
			q["mate"] = other.uid
		"keeps":
			q["at"] = (m.pos + Vector2(3.2, 0.0)).clamp(Vector2(1.5, 1.5), sim.bp.size - Vector2(1.5, 1.5))
		"bare":
			m.power *= float(r["power"])
			m.interval *= float(r["quick"])


static func _tell(sim: CombatSimulator, line: String, good: bool = false) -> void:
	if line != "":
		sim.events.append({"t": "turned" if good else "turn", "kind": "boss", "at": sim.boss_way["at"], "line": line})


static func _names(sim: CombatSimulator) -> Dictionary:
	var b: CombatUnit = him(sim)
	var who: CombatUnit = sim.unit(int(sim.boss_way.get("who", -1)))
	return {"boss": "" if b == null else b.label, "who": "" if who == null else who.label}


## Said by whoever leads them, to the others.
static func _looks(sim: CombatSimulator, bit: int, line: String) -> void:
	if int(sim.boss_way["told"]) & bit != 0:
		return
	sim.boss_way["told"] = int(sim.boss_way["told"]) | bit
	var lead: CombatUnit = _leader(sim)
	if lead == null and not sim.in_it(0).is_empty():
		lead = sim.in_it(0)[0]
	if lead != null:
		sim.events.append({"t": "callout", "kind": "look", "uid": lead.uid, "text": line})


## 32. It has a voice, when it is something that talks.
static func _speaks(sim: CombatSimulator, b: CombatUnit, key: String) -> void:
	if not (MonsterFactory.row(b.kind).get("layers", []) as Array).has("body_hart") and row(sim).has(key):
		sim.events.append({"t": "callout", "kind": "look", "uid": b.uid, "text": str(row(sim)[key])})


static func _once(sim: CombatSimulator, bit: int, key: String, good: bool = false) -> void:
	if int(sim.boss_way["told"]) & bit != 0:
		return
	sim.boss_way["told"] = int(sim.boss_way["told"]) | bit
	_tell(sim, str(row(sim).get(key, table()["text"].get(key, ""))).format(_names(sim)), good)


# ------------------------------------------------------------------ as the fight goes on

static func tick(sim: CombatSimulator, dt: float) -> void:
	var q: Dictionary = sim.boss_way
	if q.is_empty():
		return
	if q.has("sign"):
		_reads(sim)
		return
	var b: CombatUnit = him(sim)
	if b == null:
		return
	if b.dead or b.gone:
		_after_him(sim, b)
		return
	if sim.time > rule("looks"):
		_looks(sim, 1, str(row(sim)["room"]))
	if sim.time > rule("enters") + 1.0:
		if int(q["told"]) & 64 == 0 and sim.boss_way["kind"] != "loath":
			q["told"] = int(q["told"]) | 64
			_speaks(sim, b, "says")
		_once(sim, 2, "said")
		if q["state"] == FAR and q["kind"] != "loath":
			q["state"] = ON
	q["open"] = maxf(0.0, float(q["open"]) - dt)
	_breath(sim, b, dt)
	_duel(sim, b, dt)
	match str(q["kind"]):
		"loath":
			_loath(sim, b, dt)
		"wed":
			_wed(sim, b)
		"sheds":
			_sheds(sim, b)
		"first":
			if not bool(q["met"]) and b.ratio() <= float(row(sim)["shut"]):
				b.hp = b.max_hp * float(row(sim)["shut"])
				if q["state"] != DONE:
					q["state"] = DONE
					_once(sim, 4, "won")
					sim.timeline.append({"at": sim.time, "kind": "boss_shut", "name": b.label})
		"mimic":
			if (q["go"] as Vector2) != Vector2.INF or int(q["who"]) >= 0 and q["duel"] != ON and not b.enraged:
				q["t"] = float(q["t"]) - dt
				if float(q["t"]) <= 0.0:
					q["go"] = Vector2.INF
					q["who"] = -1 if not b.enraged else q["who"]
	if b.enraged and q["duel"] != ON:
		_second(sim, b, dt)


static func _reads(sim: CombatSimulator) -> void:
	var q: Dictionary = sim.boss_way
	if int(q["told"]) > 0 or not sim.in_it(1).is_empty():
		return
	for u: CombatUnit in sim.in_it(0):
		if u.pos.distance_to(q["at"]) < rule("reads") and sim.bp.sees(u.pos, q["at"]):
			q["told"] = 1
			sim.events.append({"t": "callout", "kind": "look", "uid": u.uid, "text": "Look: %s." % table()["kinds"][q["sign"]]["sign"]})
			sim.timeline.append({"at": sim.time, "kind": "boss_sign", "hero": u.hero.hero_id, "name": u.label, "floor": q["for"]})
			return


## 124. Somebody that size has to get its breath back when it has thrown itself at nothing. Whoever strikes does more; whoever has been
## sent back out of its reach gets theirs back as well.
static func misses(sim: CombatSimulator, u: CombatUnit) -> void:
	if sim.boss_way.is_empty() or sim.boss_way.has("sign") or u != him(sim) or float(sim.boss_way["rest"]) > 0.0:
		return
	kneel(sim, u, rule("kneels"), "kneel")


static func kneel(sim: CombatSimulator, b: CombatUnit, how_long: float, why: String, who: String = "") -> void:
	sim.boss_way["rest"] = how_long
	b.stagger = maxf(b.stagger, how_long)
	b.windup = -1.0
	sim.events.append({"t": "boss_kneels", "uid": b.uid, "left": how_long})
	_tell(sim, str(table()["text"][why]).format({"who": who}), true)


static func kneels(sim: CombatSimulator, u: CombatUnit) -> bool:
	return not sim.boss_way.is_empty() and float(sim.boss_way.get("rest", 0.0)) > 0.0 and u == him(sim)


static func _breath(sim: CombatSimulator, b: CombatUnit, dt: float) -> void:
	if float(sim.boss_way["rest"]) <= 0.0:
		return
	sim.boss_way["rest"] = maxf(0.0, float(sim.boss_way["rest"]) - dt)
	b.stagger = maxf(b.stagger, float(sim.boss_way["rest"]))
	for u: CombatUnit in sim.in_it(0):
		if u.pos.distance_to(b.pos) > rule("clear") and u.target != b.uid:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * rule("mends") * dt)
			u.hero.add_stress(-rule("calms") * dt)


# ------------------------------------------------------------------ the kinds

## 121. It sits there. Hit it and it fights; leave it be once the others are dealt with, and it goes.
static func _loath(sim: CombatSimulator, b: CombatUnit, dt: float) -> void:
	var q: Dictionary = sim.boss_way
	if q["state"] == ON or q["state"] == DONE:
		return
	if b.hp < float(q["n"]) - 1.0:
		q["state"] = ON
		b.special_cd.erase("let_be")
		b.power *= float(row(sim)["angry"])
		_once(sim, 4, "woken")
		return
	if sim.in_it(1).size() > 1:
		q["t"] = 0.0
		return
	if int(q["who"]) < int(row(sim)["bands"]):            # it does not fight for them, they fight for it
		q["t"] = float(q["t"]) + dt
		if float(q["t"]) > float(row(sim)["between"]):
			q["who"] = maxi(0, int(q["who"])) + 1
			q["t"] = 0.0
			var m: Dictionary = MonsterFactory.row(b.kind)
			var all: Array = (m.get("adds", []) as Array) + ((m.get("call", {}) as Dictionary).get("spawn", []) as Array)
			for i: int in all.size():
				sim._spawn(all[i], Vector2(sim.bp.size.x - 1.5, sim.bp.size.y * (i + 1.0) / (all.size() + 1.0))).power *= float(row(sim)["band_power"])
			_once(sim, 32, "come")
		return
	q["t"] = float(q["t"]) + dt
	if float(q["t"]) > float(row(sim)["waits"]):
		q["state"] = DONE
		_once(sim, 8, "won", true)
		b.special_cd["parted"] = 0.0
		b.gone = true
		sim.events.append({"t": "ran", "uid": b.uid})
		sim.timeline.append({"at": sim.time, "kind": "boss_left", "name": b.label})


## On its knees at its plants, and will not look up.
static func tends(sim: CombatSimulator) -> bool:
	return has(sim, "loath") and sim.boss_way["state"] == FAR


## It was left alone, and has left.
static func went(sim: CombatSimulator) -> bool:
	return sim != null and has(sim, "loath") and sim.boss_way["state"] == DONE


## 122. Whoever of the two is left.
static func _wed(sim: CombatSimulator, b: CombatUnit) -> void:
	var q: Dictionary = sim.boss_way
	var other: CombatUnit = sim.unit(int(q["mate"]))
	if q["state"] == DONE or other == null or not other.dead:
		return
	q["state"] = DONE
	q["at"] = other.pos
	kneel(sim, b, float(row(sim)["mourns"]), "mourns")
	b.power *= float(row(sim)["angry"])
	for id: String in other.scars:                     # it goes for whoever did most of it
		var u: CombatUnit = sim.units.filter(func(a: CombatUnit) -> bool: return a.hero != null and a.hero.hero_id == id).front()
		if u != null and (int(q["who"]) < 0 or float(other.scars[id]) > float(other.scars[sim.unit(int(q["who"])).hero.hero_id])):
			q["who"] = u.uid


## 127. Every fifth of its strength a plate comes off, and there is less of it, and it is quicker.
static func _sheds(sim: CombatSimulator, b: CombatUnit) -> void:
	var q: Dictionary = sim.boss_way
	var r: Dictionary = row(sim)
	while int(q["n"]) < int(r["plates"]) and b.ratio() < 1.0 - (int(q["n"]) + 1) / float(int(r["plates"]) + 1):
		q["n"] = int(q["n"]) + 1
		b.armor = maxf(0.0, b.armor - float(r["armour"]))
		b.speed *= 1.0 + float(r["faster"])
		b.interval *= 1.0 - float(r["quicker"])
		b.radius *= 1.0 - float(r["smaller"])
		sim.events.append({"t": "boss_sheds", "uid": b.uid, "n": q["n"]})
		_once(sim, 4, "won", true)


## How large it still is, for the picture.
static func size(sim: CombatSimulator, u: CombatUnit) -> float:
	return pow(1.0 - float(row(sim)["smaller"]), int(sim.boss_way["n"])) if has(sim, "sheds") and u.uid == int(sim.boss_way["uid"]) else 1.0


## 130. It has watched whoever gives the orders. Sent at one of theirs, it goes for your leader; sent somewhere, it goes there too.
static func ordered(sim: CombatSimulator, goal: Vector2) -> void:
	if not has(sim, "mimic"):
		return
	var b: CombatUnit = him(sim)
	if b == null or not b.active():
		return
	var q: Dictionary = sim.boss_way
	_once(sim, 4, "won")
	q["who"] = -1
	q["go"] = Vector2.INF
	q["t"] = float(row(sim)["lasts"])
	for m: CombatUnit in sim.in_it(1):
		if m.pos.distance_to(goal) < m.radius + 1.2:
			var lead: CombatUnit = _leader(sim)
			q["who"] = lead.uid if lead != null else -1
			q["go"] = Vector2.INF if lead == null else lead.pos
			return
	q["go"] = goal


static func _leader(sim: CombatSimulator) -> CombatUnit:
	for u: CombatUnit in sim.in_it(0):
		if u.leader:
			return u
	return null


# ------------------------------------------------------------------ the second half

## 128 and 120. Not quicker: something else to answer.
static func _second(sim: CombatSimulator, b: CombatUnit, dt: float) -> void:
	var q: Dictionary = sim.boss_way
	var r: Dictionary = table()["asks"][q["asks"]]
	if int(q["told"]) & 16 == 0:
		q["told"] = int(q["told"]) | 16
		_tell(sim, str(r["said"]).format(_names(sim)))
		sim.timeline.append({"at": sim.time, "kind": "boss_asks", "name": b.label, "what": q["asks"]})
		q["left"] = 2.0
		if q["asks"] == "shuts" and b.guard_max > 0.0:
			b.guard = b.guard_max * float(r["again"])
			for p: Dictionary in sim.boss_parts:
				if p["hit"] == "guard":
					p["broken"] = false
	q["left"] = float(q["left"]) - dt
	if float(q["left"]) > 0.0 or b.stagger > 0.0 or sim.in_it(0).is_empty():
		return
	match str(q["asks"]):
		"throws":                                     # whatever stands about goes to whoever stands farthest off
			q["left"] = float(r["every"])
			var far: CombatUnit = null
			for u: CombatUnit in sim.in_it(0):
				if far == null or u.pos.distance_to(b.pos) > far.pos.distance_to(b.pos):
					far = u
			sim._telegraph({"uid": b.uid, "shape": "circle", "at": far.pos, "radius": r["radius"], "left": r["windup"], "total": r["windup"],
				"power": r["power"], "furniture": true}, sim.in_it(0))
			sim.events.append({"t": "boss_throws", "uid": b.uid, "at": far.pos, "left": r["windup"]})
		"hunts":                                      # one of them, until it has had enough of them
			q["left"] = float(r["every"])
			var most: CombatUnit = null
			for u: CombatUnit in sim.in_it(0):
				if u.uid != int(q["who"]) and (most == null or float(b.scars.get(u.hero.hero_id, 0.0)) > float(b.scars.get(most.hero.hero_id, 0.0))):
					most = u
			if most != null:
				q["who"] = most.uid
				sim.events.append({"t": "boss_hunts", "uid": b.uid, "at": most.pos, "who": most.uid})
				_tell(sim, str(r["next"]).format(_names(sim)))


## Who it can go for at all: one who stands by what it keeps, one it hunts, the one in the duel, or anybody.
static func prey(sim: CombatSimulator, m: CombatUnit, all: Array[CombatUnit]) -> Array[CombatUnit]:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign") or m.uid != int(q["uid"]) or all.size() < 2:
		return all
	var only: Callable = func(uid: int) -> Array[CombatUnit]: return all.filter(func(u: CombatUnit) -> bool: return u.uid == uid)
	var one: Array[CombatUnit] = []
	if q["duel"] == ON:
		one = only.call(int(q["one"]))
	elif q["kind"] == "keeps":
		one = all.filter(func(u: CombatUnit) -> bool: return u.pos.distance_to(q["at"]) < float(row(sim)["near"]))
	if one.is_empty() and m.enraged and q["asks"] == "hunts" or one.is_empty() and q["kind"] in ["wed", "mimic"]:
		one = only.call(int(q["who"]))
	return one if not one.is_empty() else all


## 119. Metres nearer the leader seems. It knows whom the others look to.
static func pull(sim: CombatSimulator, u: CombatUnit, h: CombatUnit) -> float:
	return rule("leader_pull") if h.leader and not sim.boss_way.is_empty() and not sim.boss_way.has("sign") and u.uid == int(sim.boss_way["uid"]) else 0.0


## True while it does something of its own instead of fighting.
static func mind(sim: CombatSimulator, m: CombatUnit, dt: float) -> bool:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign"):
		return false
	if q["duel"] == ON and m.uid != int(q["uid"]) or q["duel"] == "asked":      # they stand and watch
		m.set_state("idle")
		if him(sim) != null and m.uid != int(q["uid"]):
			sim._face(m, him(sim).pos)
		return true
	if int(q["mate"]) == m.uid and him(sim) != null and him(sim).dead:          # and this one has nobody left to fight for
		m.tag = str(row(sim)["sits"])
		m.tag_left = 0.3
		m.set_state("idle")
		return true
	if m.uid != int(q["uid"]):
		return false
	if q["kind"] == "loath" and q["state"] == FAR:                              # its back to them, at its plants
		m.tag = str(row(sim)["sits"])
		m.tag_left = 0.3
		m.set_state("idle")
		sim._face(m, Vector2(sim.bp.size.x - 4.2, 1.1))
		return true
	if sim.time < rule("enters"):                                               # let it be looked at
		m.set_state("idle")
		var near: CombatUnit = sim._nearest(m.pos, sim.in_it(0))
		if near != null:
			sim._face(m, near.pos)
		return true
	if q["kind"] == "keeps" and m.pos.distance_to(q["at"]) > float(row(sim)["leash"]):
		sim._walk(m, q["at"], dt, 1.0)
		return true
	if q["kind"] == "mimic" and (q["go"] as Vector2) != Vector2.INF and int(q["who"]) < 0:
		if m.pos.distance_to(q["go"]) > 1.2:
			sim._walk(m, q["go"], dt, 1.15)
			return true
		q["go"] = Vector2.INF
	return false


## Whom one of ours will go for by themselves. In a duel that is nobody, but for the two it is about.
static func foes(sim: CombatSimulator, u: CombatUnit, list: Array[CombatUnit]) -> Array[CombatUnit]:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign"):
		return list
	if q["duel"] == "asked":
		return []
	if q["duel"] == ON:
		return list.filter(func(m: CombatUnit) -> bool: return u.uid == int(q["one"]) and m.uid == int(q["uid"]))
	if int(q["mate"]) >= 0 and him(sim) != null and him(sim).dead:
		return list.filter(func(m: CombatUnit) -> bool: return m.uid != int(q["mate"]))
	return list


## Times a blow, either way.
static func blow(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> float:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign"):
		return 1.0
	if u.uid == int(q["uid"]):
		return (rule("leader_blow") if t.leader else 1.0) * (rule("duel_blow") if q["duel"] == ON else 1.0)
	if t.uid != int(q["uid"]):
		return 1.0
	var out: float = 1.0
	if float(q["rest"]) > 0.0:
		out *= rule("kneeling")
	if q["kind"] == "bait":
		out *= float(row(sim)["open"] if float(q["open"]) > 0.0 else row(sim)["closed"])
	if asking(sim, "dark") and u.style != "melee" and u.pos.distance_to(t.pos) > float(table()["asks"]["dark"]["eyes"]):
		out *= float(table()["asks"]["dark"]["blind"])
	if asking(sim, "shuts") and t.facing.dot((u.pos - t.pos).normalized()) > 0.35:
		out *= float(table()["asks"]["shuts"]["front"])
	return out


## Its health after a blow: the one that cannot be killed yet does not fall below where it closes.
static func bears(sim: CombatSimulator, t: CombatUnit) -> void:
	if has(sim, "first") and t.uid == int(sim.boss_way["uid"]) and not bool(sim.boss_way["met"]):
		t.hp = maxf(t.hp, t.max_hp * float(row(sim)["shut"]))


## One of its great blows has come down. 125: on somebody who was told to stand there. 129: with bare hands it throws them.
static func came_down(sim: CombatSimulator, u: CombatUnit, under: Array[CombatUnit], t: Dictionary) -> void:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign") or u.uid != int(q["uid"]) or bool(t.get("breath", false)) or bool(t.get("furniture", false)):
		return
	if under.is_empty():
		if t["shape"] == "line":
			misses(sim, u)
		return
	if q["kind"] == "bait" and under.any(func(h: CombatUnit) -> bool: return h.active() and h.order_left > 0.0):
		q["open"] = float(row(sim)["seconds"])
		q["at"] = u.pos
		_tell(sim, str(row(sim)["won"]).format(_names(sim)), true)
		sim.events.append({"t": "boss_open", "uid": u.uid, "left": q["open"]})
	if q["kind"] == "bare":
		for h: CombatUnit in under:
			if h.active():
				var was: Vector2 = h.pos
				var away: Vector2 = (h.pos - u.pos).normalized()
				h.pos = (h.pos + (away if away != Vector2.ZERO else Vector2.LEFT) * float(row(sim)["throws"])).clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8))
				sim._keep_inside(h, was)
				h.stagger = maxf(h.stagger, float(row(sim)["down"]))
				sim.events.append({"t": "boss_flings", "uid": h.uid, "from": was, "by": u.uid})
		_once(sim, 4, "won")


# ------------------------------------------------------------------ 135. the duel

static func _duel(sim: CombatSimulator, b: CombatUnit, dt: float) -> void:
	var q: Dictionary = sim.boss_way
	if q["duel"] == "":
		if q["kind"] in ["loath", "first", "keeps"] or b.ratio() > rule("duel_at") or b.enraged or b.stagger > 0.0 or sim.in_it(0).size() < 3 or sim.ctl.evac_called:
			return
		if not bool(q["duels"]):
			q["duel"] = "no"
			return
		var best: CombatUnit = null
		for u: CombatUnit in sim.in_it(0):
			if u.style == "melee" and u.panic <= 0.0 and u.ratio() > rule("duel_fit") and (best == null or float(b.scars.get(u.hero.hero_id, 0.0)) > float(b.scars.get(best.hero.hero_id, 0.0))):
				best = u
		if best == null:
			return
		q["duel"] = "asked"
		q["one"] = best.uid
		q["left"] = rule("duel_waits")
		q["at"] = b.pos
		sim.telegraphs.clear()
		sim.events.append({"t": "boss_asks_duel", "uid": b.uid, "who": best.uid})
	elif q["duel"] == "asked":
		q["left"] = float(q["left"]) - dt
		if float(q["left"]) <= 0.0:
			answer(sim, false)
	elif q["duel"] == ON:
		var one: CombatUnit = sim.unit(int(q["one"]))
		q["left"] = float(q["left"]) - dt
		if one == null or not one.active() or one.ratio() < rule("duel_lost") or one.panic > 0.0:
			_ends(sim, b, one, false)
		elif float(q["left"]) <= 0.0:
			_ends(sim, b, one, true)


static func _pair(sim: CombatSimulator) -> Dictionary:
	return {"who": sim.unit(int(sim.boss_way["one"])).label if sim.unit(int(sim.boss_way["one"])) != null else "", "boss": _names(sim)["boss"]}


static func duel_open(sim: CombatSimulator) -> bool:
	return sim != null and sim.boss_way.get("duel", "") == "asked" and sim.outcome == ""


## What it would mean, for whoever has to say yes.
static func terms(sim: CombatSimulator) -> String:
	return str(table()["text"]["terms"]).format(_pair(sim).merged({"time": roundi(rule("duel_time")), "lost": roundi(rule("duel_lost") * 100.0), "gives": roundi(rule("duel_gives") * 100.0)}))


static func order(sim: CombatSimulator, word: String) -> Dictionary:
	if not duel_open(sim):
		return {"ok": false, "reason": "Nobody has asked for that"}
	if not word in ["yes", "no"]:
		return {"ok": false, "reason": "Nobody knows what that is"}
	Rewatch.note(sim, "duel", [word])
	answer(sim, word == "yes")
	return {"ok": true, "reason": ""}


static func answer(sim: CombatSimulator, yes: bool) -> void:
	var q: Dictionary = sim.boss_way
	_tell(sim, str(table()["text"]["duel_yes" if yes else "duel_no"]).format(_pair(sim)), yes)
	sim.timeline.append({"at": sim.time, "kind": "boss_duel", "hero": sim.unit(int(q["one"])).hero.hero_id, "name": sim.unit(int(q["one"])).label, "taken": yes})
	q["duel"] = ON if yes else "no"
	q["left"] = rule("duel_time") if yes else 2.0
	if not yes:
		q["one"] = -1


static func _ends(sim: CombatSimulator, b: CombatUnit, one: CombatUnit, stood: bool) -> void:
	var q: Dictionary = sim.boss_way
	q["duel"] = "over"
	q["left"] = 2.0
	_tell(sim, str(table()["text"]["duel_won" if stood else "duel_lost"]).format(_pair(sim)), stood)
	if stood:
		b.hp = maxf(1.0, b.hp - b.max_hp * rule("duel_gives"))
		kneel(sim, b, rule("kneels"), "bows", one.label)
		one.hero.add_feat("duels_stood")
	else:
		for u: CombatUnit in sim.in_it(0):
			u.hero.add_stress(rule("duel_stress"))
	sim.timeline.append({"at": sim.time, "kind": "boss_duel_over", "hero": "" if one == null else one.hero.hero_id, "name": "" if one == null else one.label, "stood": stood})
	q["one"] = -1


# ------------------------------------------------------------------ 126, and when it is over

## It is down: true when those who came with it stay, and then they fight harder.
static func fell(sim: CombatSimulator, b: CombatUnit) -> bool:
	if sim.boss_way.is_empty() or sim.boss_way.has("sign") or b.uid != int(sim.boss_way["uid"]):
		return false
	sim.boss_way["duel"] = "over" if sim.boss_way["duel"] == ON else sim.boss_way["duel"]
	var rest: Array[CombatUnit] = sim.living(1).filter(func(m: CombatUnit) -> bool: return m.uid != b.uid and m.uid != int(sim.boss_way["mate"]))
	if not bool(sim.boss_way["stays"]) or rest.is_empty():
		if int(sim.boss_way["mate"]) >= 0:          # one of the two does not run, and does not fight either
			for m: CombatUnit in rest:
				WarBand._go(sim, m)
			return true
		return false
	for m: CombatUnit in rest:
		m.power *= rule("stay_power")
	sim.boss_way["at"] = b.pos
	_tell(sim, str(table()["text"]["stay"]).format(_names(sim)))
	return true


static func _after_him(sim: CombatSimulator, b: CombatUnit) -> void:
	var q: Dictionary = sim.boss_way
	var mate: CombatUnit = sim.unit(int(q["mate"]))
	if bool(q["down"]):
		if mate != null and mate.active() and sim.in_it(1).size() == 1:
			q["t"] = float(q["t"]) + CombatSimulator.DT
			if float(q["t"]) > float(row(sim)["sits_for"]):
				mate.gone = true
				sim.events.append({"t": "ran", "uid": mate.uid})
		return
	q["down"] = true
	if b.dead:
		_speaks(sim, b, "last")
	q["t"] = 0.0
	q["at"] = b.pos
	if b.dead and q["kind"] == "keeps" or b.dead and q["kind"] == "wed" and mate != null and mate.active():
		_tell(sim, str(row(sim)["won"]).format(_names(sim)))


## The word under the clock, or "".
static func goal(sim: CombatSimulator) -> String:
	var q: Dictionary = sim.boss_way
	if q.is_empty() or q.has("sign") or him(sim) == null or him(sim).dead:
		return ""
	if has(sim, "first") and q["state"] == DONE:
		return str(row(sim)["goal"])
	if him(sim).enraged:
		return str(table()["asks"][q["asks"]]["goal"])
	return str(row(sim)["goal"]) if int(q["told"]) & 2 != 0 and q["kind"] != "first" else ""


## 136. Nobody has struck a blow yet, and it has only just been seen.
static func hushed(sim: CombatSimulator) -> bool:
	if sim.boss_way.is_empty() or sim.boss_way.has("sign"):
		return false
	var b: CombatUnit = him(sim)
	return b == null or not b.dead and (sim.time < rule("enters") or b.scars.is_empty() and sim.time < rule("hush") or sim.boss_way["kind"] == "loath" and sim.boss_way["state"] == FAR)


# ------------------------------------------------------------------ home again

static func bring_home(s: GameSession) -> void:
	var q: Dictionary = s.raid.boss_way
	if s.raid.bp.mission == "" and not s.raid.living(0).is_empty() and (Mercy.spared(s.raid) > 0 or bool((s.raid.tour.get("parley", {}) as Dictionary).get("taken", false))):
		var name: String = told_by(s)
		if name != "":
			s.say(str(table()["text"]["name"]).format({"name": name}))
	if q.is_empty():
		return
	if q.has("sign"):
		if int(q["told"]) > 0 and not s.raid.living(0).is_empty():
			var on: Array = (s.hearth.get_or_add("boss_signs", {}) as Dictionary).get_or_add(str(q["for"]), [])
			if not on.has(s.raid.bp.floor_number):
				on.append(s.raid.bp.floor_number)
		return


## Somebody of theirs was let go, or talked round, on a floor before it: they know what it is called.
static func told_by(s: GameSession) -> String:
	for f: int in range(s.raid.bp.floor_number + 1, s.raid.bp.floor_number + 6):
		if is_boss(f):
			if named(s, f) or of(s.root, f).is_empty() or resting:
				return ""
			learn_name(s, f)
			return s.floor_preview(f).boss_title
	return ""
