class_name Winter extends RefCounted
## Floors 21 to 30. Outside, on the white road, snow comes in gusts and nobody shoots further than they can see. Everywhere it is
## cold: it takes breath first and health last, fires and hot food keep it off, iron lets it in. Inside the Bastion there is ice
## on the floor, and there iron is what holds. What has to be remembered lies in CombatSimulator.winter, {} on every other floor.
## The numbers are in data/floors_1_20.json, "rules", "winter".

const COLD: String = "Cold"
const FREEZING: String = "Freezing"
const WAITS: String = "Waits for the snow"
const WATCHED: String = "Stands still"
const FOOLED: String = "That was no fire"
const SHOWN: String = "The fire shows it"


static func table() -> Dictionary:
	return Tables.table("floors_1_20")["rules"]["winter"]


static func begin(sim: CombatSimulator) -> void:
	if sim.bp.winter.is_empty():
		return
	sim.winter = {"fires": sim.bp.hearths.map(func(at: Vector2) -> Dictionary: return {"at": at, "lit": true, "work": 0.0}),
		"ice": sim.bp.ice.map(func(p: Vector3) -> Dictionary: return {"at": Vector2(p.x, p.y), "radius": p.z}), "blowing": false}


static func tick(sim: CombatSimulator, dt: float) -> void:
	if sim.winter.is_empty():
		return
	var now: bool = _blows(sim)
	if now != bool(sim.winter["blowing"]):
		sim.winter["blowing"] = now
		sim.events.append({"t": "gust", "on": now})
		if now:
			sim._warn("gust")
	for u: CombatUnit in sim.units:
		if u.active():
			_see(sim, u)
	for u: CombatUnit in sim.living(0):
		_chill(sim, u, dt)
	_relight(sim, dt)
	for m: CombatUnit in sim.living(1):
		match str(MonsterFactory.row(m.kind).get("does", "")):
			"link":
				_link(sim, m, dt)
			"castle":
				_refreeze(sim, m)


# ------------------------------------------------------------------ snow

static func blowing(sim: CombatSimulator) -> bool:
	return bool(sim.winter.get("blowing", false))


## Clear, then a gust, always in the same rhythm. While somebody calls the wind it does not let up.
static func _blows(sim: CombatSimulator) -> bool:
	var calm: float = float(sim.bp.winter.get("calm", 0.0))
	if calm <= 0.0:
		return false
	for m: CombatUnit in sim.living(1):
		var row: Dictionary = MonsterFactory.row(m.kind)
		if bool(row.get("gale", false)) or m.enraged and bool(row.get("rage_gale", false)):
			return true
	return fmod(sim.time, calm + float(sim.bp.winter["blow"])) >= calm


## In a gust nobody hits what they cannot see. By a fire they see as far as ever, and some were born in this.
static func _see(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.style == "melee":
		return
	var far: float = float((CombatSimulator.hand_row(u) if u.hero != null else MonsterFactory.row(u.kind))["range"]) * float(sim.bp.air.get("shots", 1.0))
	var free: bool = not blowing(sim) or u.team == 1 and bool(MonsterFactory.row(u.kind).get("snow_eyes", false)) or not lit_by(sim, u.pos, float(table()["light"])).is_empty()
	u.reach = far if free else minf(far, float(table()["sight"]))


# ------------------------------------------------------------------ cold and fire

## The nearest burning fire within reach of a place, or {}.
static func lit_by(sim: CombatSimulator, p: Vector2, reach: float) -> Dictionary:
	return _fire(sim, p, reach, true)


static func _fire(sim: CombatSimulator, p: Vector2, reach: float, lit: bool) -> Dictionary:
	var best: Dictionary = {}
	for f: Dictionary in sim.winter.get("fires", []):
		var d: float = p.distance_to(f["at"])
		if bool(f["lit"]) == lit and d <= reach and sim.bp.together(p, (f["at"] as Vector2)):
			reach = d
			best = f
	return best


## The fire they set out for. In open country that goes by how far the walk is, and by what they have seen, not by whether it is in
## sight from where they stand: behind a corner that changes with every step, and they would never get to any.
static func _next_fire(sim: CombatSimulator, u: CombatUnit, reach: float, lit: bool) -> Dictionary:
	if not Explore.on(sim):
		return _fire(sim, u.pos, reach, lit)
	var best: Dictionary = {}
	for f: Dictionary in sim.winter.get("fires", []):
		if bool(f["lit"]) != lit or u.pos.distance_to(f["at"]) > reach or not Explore.seen(sim, sim.bp.room_of(f["at"])):
			continue
		var d: float = sim.bp.land.metres(u.pos, f["at"])
		if d <= reach:
			reach = d
			best = f
	return best


static func carries_fire(u: CombatUnit) -> bool:
	return u.hero != null and u.active() and CombatSimulator.hand_kind(u) == "staff"


## How fast somebody gets colder here, a second. Nothing by a fire.
static func bite(sim: CombatSimulator, u: CombatUnit) -> float:
	var r: Dictionary = table()
	if not lit_by(sim, u.pos, float(r["warm"])).is_empty():
		return 0.0
	var b: float = float(sim.bp.winter["bite"]) * (1.0 + float(r["iron"]) * u.hero.armour_drag()) * maxf(0.2, 1.0 - float(u.sway.get("warm", 0.0)))
	if blowing(sim):
		b *= float(r["gust"])
	if sim.living(0).any(func(a: CombatUnit) -> bool: return carries_fire(a) and a.pos.distance_to(u.pos) < float(r["beside"])):
		b *= float(r["flame"])
	if sim.living(1).any(func(m: CombatUnit) -> bool: return MonsterFactory.row(m.kind).get("does", "") == "lure" and m.pos.distance_to(u.pos) < float(r["false_light"])):
		b *= float(r["lure"])
	return b


static func _chill(sim: CombatSimulator, u: CombatUnit, dt: float) -> void:
	var r: Dictionary = table()
	var b: float = bite(sim, u)
	u.cold = clampf(u.cold + (b if b > 0.0 else -float(r["thaw"])) * dt, 0.0, 100.0)
	if u.cold >= float(r["freezing"]) or u.cold >= float(r["told"]) and u.tag == "":
		u.tag = FREEZING if u.cold >= float(r["freezing"]) else COLD
		u.tag_left = 0.3
	if u.cold < float(r["freezing"]) or float(u.special_cd.get("bitten", 0.0)) > 0.0:
		return
	u.special_cd["bitten"] = 1.0
	sim._warn("cold", {"name": u.label, "uid": u.uid})
	u.hp -= u.max_hp * float(r["harm"])
	u.lowest = minf(u.lowest, maxf(u.ratio(), 0.0))
	sim.events.append({"t": "hazard", "kind": "frost", "at": u.pos, "uid": u.uid})
	if u.hp <= 0.0:
		sim._kill_hero(u, "the cold")


## The cold a blow of theirs leaves behind.
static func touch(sim: CombatSimulator, by: CombatUnit, t: CombatUnit) -> void:
	if not sim.winter.is_empty() and t.active() and t.hero != null:
		t.cold = minf(100.0, t.cold + float(MonsterFactory.row(by.kind).get("chills", 0.0)) * maxf(0.2, 1.0 - float(t.sway.get("warm", 0.0))))


## Whoever stands by a dead fire with nobody at their throat gets it going again.
static func _relight(sim: CombatSimulator, dt: float) -> void:
	for f: Dictionary in sim.winter["fires"]:
		if bool(f["lit"]):
			continue
		var hands: float = 0.0
		for u: CombatUnit in sim.living(0):
			if u.panic <= 0.0 and u.stagger <= 0.0 and u.pos.distance_to(f["at"]) < 1.8 and not sim.living(1).any(func(m: CombatUnit) -> bool: return not m.hidden and m.pos.distance_to(u.pos) < 2.2):
				hands = maxf(hands, 3.0 if carries_fire(u) else 1.0)
		f["work"] = float(f["work"]) + hands * dt if hands > 0.0 else 0.0
		if float(f["work"]) >= float(table()["relight"]):
			_light(sim, f)


static func _light(sim: CombatSimulator, f: Dictionary) -> void:
	f["lit"] = true
	f["work"] = 0.0
	sim.events.append({"t": "relight", "at": f["at"]})


static func snuff(sim: CombatSimulator, f: Dictionary) -> void:
	f["lit"] = false
	f["work"] = 0.0
	sim.events.append({"t": "snuff", "at": f["at"]})
	sim._warn("snuff")


## What people do about it by themselves. True while they are on their way to a fire, or by it.
static func warms_up(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if sim.winter.is_empty() or Camp.on(sim):
		return false
	var r: Dictionary = table()
	if carries_fire(u) and float(u.special_cd.get("spark", 0.0)) <= 0.0:
		var out: Dictionary = _fire(sim, u.pos, float(r["spark"]), false)
		if not out.is_empty():
			u.special_cd["spark"] = float(r["spark_rest"])
			sim._face(u, out["at"])
			u.set_state(u.swing, true)
			u.cooldown = maxf(u.cooldown, 0.8)
			sim.events.append({"t": "spark", "uid": u.uid, "at": out["at"]})
			_light(sim, out)
			return true
	var calm: bool = foes.is_empty()
	var on: bool = float(u.special_cd.get("warming", 0.0)) > 0.0
	if u.cold < float(r["leave" if on else "seek"][0 if calm else 1]) or not calm and u.style == "melee" and foes.any(func(m: CombatUnit) -> bool: return m.target == u.uid and m.pos.distance_to(u.pos) < 2.2):
		u.special_cd["warming"] = 0.0
		return false
	var far: float = float(r["walk"][0 if calm else 1])
	var fire: Dictionary = _next_fire(sim, u, far, true)
	if fire.is_empty():
		fire = _next_fire(sim, u, far, false)
	# A light in the snow is a light in the snow. Once
	if float(u.special_cd.get("fooled", 0.0)) <= 0.0:
		for m: CombatUnit in foes:
			var d: float = m.pos.distance_to(u.pos)
			if MonsterFactory.row(m.kind).get("does", "") != "lure" or d > far or not fire.is_empty() and d > u.pos.distance_to(fire["at"]):
				continue
			if d < 2.4:
				u.special_cd["fooled"] = 30.0
				u.hero.add_stress(5.0)
				u.tag = FOOLED
				u.tag_left = 2.0
				return false
			u.special_cd["warming"] = 0.5
			sim._walk(u, m.pos, dt, 1.0)
			return true
	if fire.is_empty():
		return false
	u.special_cd["warming"] = 0.5
	var at: Vector2 = fire["at"]
	var way: Vector2 = (u.pos - at).normalized()
	var corner: bool = Explore.on(sim) and not sim.bp.together(u.pos, at)      # near it, with a wall in between, is not by it
	if corner or u.pos.distance_to(at) > 1.7:
		sim._walk(u, at if corner else at + (way if way != Vector2.ZERO else Vector2.LEFT) * 1.3, dt, 1.1)
	else:
		sim._face(u, at)
		u.set_state("idle")
	return true


## What the kitchen sends along: {cost, share}. Nothing when the floor is not cold, there is no kitchen, or the larder is too low.
static func meal(s: GameSession, floor_num: int, people: int) -> Dictionary:
	if not is_cold(floor_num) or people == 0 or not s.citadel.built("mess"):
		return {}
	var r: Dictionary = table()["meal"]
	var cost: int = int(r["each"]) * people
	return {"cost": cost, "enough": s.citadel.rations >= cost, "share": minf(float(r["most"]), float(r["share"]) + float(r["level"]) * (s.citadel.level("mess") - 1))}


static func is_cold(floor_num: int) -> bool:
	return not SideDoors.is_door(floor_num) and (Tables.table("floors_1_20")["floors"] as Dictionary).get(str(floor_num), {}).has("winter")


## What somebody brings against it: see Bearing.
static func parts(s: GameSession, h: HeroData, squad: Array, floor_num: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_cold(floor_num):
		return out
	var m: Dictionary = meal(s, floor_num, squad.size())
	if not m.is_empty() and bool(m["enough"]):
		out.append({"warm": m["share"], "text": "Hot food in them: cold comes %d%% slower" % roundi(float(m["share"]) * 100.0)})
	if h.home_dimension_id >= 0 and s.world_of(h).catastrophe_type == str(table()["native"]):
		out.append({"warm": table()["native_share"], "text": "Their world ended in snow: cold comes %d%% slower" % roundi(float(table()["native_share"]) * 100.0)})
	return out


## What the second squad brings: only this, because the rest of what people carry is not counted over there.
static func fed(s: GameSession, squad: Array[HeroData], floor_num: int) -> Dictionary:
	var out: Dictionary = {}
	for h: HeroData in squad:
		for p: Dictionary in parts(s, h, squad, floor_num):
			out.get_or_add(h.hero_id, {"warm": 0.0})["warm"] += float(p["warm"])
	return out


## Taken out of the larder once they have gone.
static func eat(s: GameSession, floor_num: int, people: int) -> void:
	var m: Dictionary = meal(s, floor_num, people)
	if not m.is_empty() and bool(m["enough"]):
		s.citadel.rations -= float(m["cost"])


## The line about food on the page, [words, whether it is bad news], or [].
static func food_line(s: GameSession, floor_num: int, people: int) -> Array:
	if not is_cold(floor_num):
		return []
	if not s.citadel.built("mess"):
		return ["No Mess Hall, so nobody goes up with hot food in them. The cold comes faster.", true]
	var m: Dictionary = meal(s, floor_num, maxi(1, people))
	if not bool(m["enough"]):
		return ["Hot food for them takes %d rations, and the larder has %d. They go up cold." % [m["cost"], floori(s.citadel.rations)], true]
	return ["The kitchen sends hot food: %d rations, and cold comes %d%% slower." % [m["cost"], roundi(float(m["share"]) * 100.0)], false]


# ------------------------------------------------------------------ ice

static func on_ice(sim: CombatSimulator, p: Vector2) -> bool:
	return (sim.winter.get("ice", []) as Array).any(func(i: Dictionary) -> bool: return p.distance_to(i["at"]) < float(i["radius"]))


## How well somebody stands on it, 0 to 1. Iron has nails under it.
static func grip(u: CombatUnit) -> float:
	if u.boss or u.hero == null and bool(MonsterFactory.row(u.kind).get("icefoot", false)):
		return 1.0
	return clampf(u.hero.armour_drag() * float(table()["grip"]), 0.0, 0.9) if u.hero != null else 0.3


## A blow on ice carries further than it was meant to, whoever it hits.
static func slips(sim: CombatSimulator, t: CombatUnit, by: CombatUnit, weight: float) -> void:
	if sim.winter.is_empty() or not t.active() or not on_ice(sim, t.pos):
		return
	var loose: float = 1.0 - grip(t)
	if loose <= 0.0:
		return
	CombatRules.shake(sim, t, weight * float(table()["slip"]) * loose)
	var before: Vector2 = t.pos
	var way: Vector2 = (t.pos - by.pos).normalized()
	t.pos += way * float(table()["slide"]) * loose
	sim._keep_inside(t, before)
	sim.events.append({"t": "slide", "uid": t.uid, "from": before})
	if t.team == 0:
		sim._warn("ice")


static func freeze(sim: CombatSimulator, at: Vector2, radius: float) -> void:
	if sim.winter.is_empty():
		return
	var all: Array = sim.winter["ice"]
	if all.size() >= int(table()["ice_most"]):
		all.pop_front()
	all.append({"at": at, "radius": radius})


## What fire does here besides hurting: it opens ice, keeps it open, and gets a dead hearth going.
static func burns(sim: CombatSimulator, t: CombatUnit) -> void:
	if sim.winter.is_empty():
		return
	t.special_cd["burnt"] = float(table()["burnt"])
	for i: Dictionary in (sim.winter["ice"] as Array).duplicate():
		if t.pos.distance_to(i["at"]) < float(i["radius"]) + 0.8:
			i["radius"] = float(i["radius"]) - float(table()["melt"])
			if float(i["radius"]) < 0.5:
				sim.winter["ice"].erase(i)
	var out: Dictionary = _fire(sim, t.pos, 1.6, false)
	if not out.is_empty():
		_light(sim, out)


# ------------------------------------------------------------------ who lives here

static func spawned(sim: CombatSimulator, u: CombatUnit) -> void:
	if sim.winter.is_empty():
		return
	var row: Dictionary = MonsterFactory.row(u.kind)
	match str(row.get("does", "")):
		"burrow":
			u.hidden = true
			u.special_cd["under"] = float(row["burrow"]["under"])
		"clad":
			u.special_cd["clad"] = float(row["clad"]["first"])
		"lure":
			u.special_cd["lure"] = 0.0
		"vanish":
			u.special_cd["vanish"] = float(row["vanish"]["first"])


## What each of them does that the others do not. True when that is all it does now.
static func acts(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if sim.winter.is_empty():
		return false
	match str(MonsterFactory.row(u.kind).get("does", "")):
		"circle":
			return _circles(sim, u, foes, dt)
		"snuff":
			return _snuffs(sim, u, dt)
		"burrow":
			return _burrows(sim, u, foes, dt)
		"joust":
			return _turns_away(sim, u, foes, dt)
		"still":
			return _is_watched(sim, u, foes)
		"link":
			return _closes_up(sim, u, foes, dt)
		"clad":
			return _clads(sim, u)
		"glide":
			return _glides(sim, u, dt)
		"vanish":
			return _vanishes(sim, u, foes, dt)
	return false


## Rime wolves go round and round while it is clear, and come in with the snow, or as soon as somebody stands alone.
static func _circles(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if blowing(sim) or foes.any(func(h: CombatUnit) -> bool:
			var d: float = h.pos.distance_to(u.pos)
			return d < 2.2 or d < 7.0 and WarBand.beside(sim, h, WarBand.ALONE) == 0):
		return false
	var mid: Vector2 = Vector2.ZERO
	for h: CombatUnit in foes:
		mid += h.pos / foes.size()
	var way: Vector2 = (u.pos - mid).normalized() if u.pos != mid else Vector2.RIGHT
	if not sim.living(1).any(func(m: CombatUnit) -> bool: return m != u and m.tag == WAITS):      # one of them says it for all
		u.tag = WAITS
		u.tag_left = 0.3
	sim._walk(u, (mid + way.rotated(0.45 if u.uid % 2 == 0 else -0.45) * 6.2).clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8)), dt, 0.8)
	return true


## A moth wants the fire, and the fire does not survive it.
static func _snuffs(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	var f: Dictionary = lit_by(sim, u.pos, 40.0)
	if f.is_empty():
		return false
	if u.pos.distance_to(f["at"]) > 0.9:
		u.waited = 0.0
		sim._walk(u, f["at"], dt, 1.0)
		return true
	u.waited += dt
	u.set_state("ready")
	if u.waited >= float(MonsterFactory.row(u.kind)["snuff"]):
		u.waited = 0.0
		snuff(sim, f)
	return true


## A drift worm comes up under whoever has been standing in one place, and goes down again after a while.
static func _burrows(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var row: Dictionary = MonsterFactory.row(u.kind)["burrow"]
	if not u.hidden:
		if float(u.special_cd.get("up", 0.0)) > 0.0:
			return false
		u.hidden = true
		u.target = -1
		u.special_cd["under"] = float(row["under"])
		sim.events.append({"t": "burrow", "uid": u.uid, "at": u.pos})
		return true
	var prey: CombatUnit = null
	for h: CombatUnit in foes:
		var s: float = h.pos.distance_to(u.pos) + (4.0 if h.state == "walk" else 0.0)
		if prey == null or s < prey.pos.distance_to(u.pos) + (4.0 if prey.state == "walk" else 0.0):
			prey = h
	if float(u.special_cd["under"]) > 0.0 or prey.pos.distance_to(u.pos) > 0.9:
		sim._walk(u, prey.pos, dt, float(row["pace"]))
		return true
	u.hidden = false
	u.special_cd["up"] = float(row["up"])
	sim.events.append({"t": "emerge", "uid": u.uid, "at": u.pos})
	sim._warn("worm")
	sim._telegraph({"uid": u.uid, "shape": "circle", "at": u.pos, "radius": row["radius"], "left": row["windup"], "total": row["windup"], "power": row["power"], "thrown": true}, foes)
	u.set_state("block", true)
	return true


## A stag does not stand and fight. It goes through, gets away, and turns.
static func _turns_away(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	if float(u.special_cd.get("rush", 0.0)) < 1.0 or CombatRules.holder(sim, u, foes) != null:
		return false
	var near: CombatUnit = sim._nearest(u.pos, foes)
	if near.pos.distance_to(u.pos) > 6.0:
		sim._face(u, near.pos)
		u.set_state("ready")
	else:
		sim._walk(u, sim._open_ground(u, near.pos, 4.0), dt, 1.15)
	return true


## It moves when nobody is looking.
static func _is_watched(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	for h: CombatUnit in foes:
		var to: Vector2 = u.pos - h.pos
		if h.panic <= 0.0 and h.stagger <= 0.0 and to.length() < float(MonsterFactory.row(u.kind)["watched"]) and h.facing.dot(to.normalized()) > 0.35 \
				and sim.bp.together(h.pos, u.pos):
			u.tag = WATCHED
			u.tag_left = 0.3
			u.set_state("idle")
			sim._warn("statue")
			return true
	return false


static func _mate(sim: CombatSimulator, u: CombatUnit) -> CombatUnit:
	return sim._nearest(u.pos, sim.living(1).filter(func(m: CombatUnit) -> bool: return m != u and m.kind == u.kind))


## Two of the rime guard side by side are a wall: the ice on their shields grows back. Not where fire has been.
static func _link(sim: CombatSimulator, u: CombatUnit, dt: float) -> void:
	var mate: CombatUnit = _mate(sim, u)
	if u.guard > 0.0 and mate != null and mate.pos.distance_to(u.pos) < 2.8 and float(u.special_cd.get("burnt", 0.0)) <= 0.0:
		u.guard = minf(u.guard_max, u.guard + u.guard_max * float(MonsterFactory.row(u.kind)["link"]) * dt)


static func _closes_up(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var mate: CombatUnit = _mate(sim, u)
	if mate == null or mate.pos.distance_to(u.pos) < 2.4 or sim._nearest(u.pos, foes).pos.distance_to(u.pos) < 3.0:
		return false
	sim._walk(u, mate.pos, dt, 1.0)
	return true


## The mason puts ice on whoever is nearest and has none. Fire goes through it, and when it breaks they stand there bare.
static func _clads(sim: CombatSimulator, u: CombatUnit) -> bool:
	var row: Dictionary = MonsterFactory.row(u.kind)["clad"]
	if float(u.special_cd.get("clad", 0.0)) > 0.0:
		return false
	var who: CombatUnit = sim._nearest(u.pos, sim.living(1).filter(func(m: CombatUnit) -> bool:
		return m != u and not m.boss and m.guard <= 0.0 and not m.special_cd.has("cased") and m.pos.distance_to(u.pos) < float(row["reach"])))
	if who == null:
		return false
	u.special_cd["clad"] = float(row["every"])
	u.cooldown = 1.2
	u.set_state("block", true)
	who.special_cd["cased"] = 0.0
	who.guard_max = who.max_hp * float(row["share"])
	who.guard = who.guard_max
	sim.events.append({"t": "clad", "uid": who.uid, "from": u.uid})
	sim._warn("mason")
	return true


## A skater cuts and is gone, through them and out on the other side.
static func _glides(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	if float(u.special_cd.get("glide", 0.0)) > 0.0:
		if u.pos.distance_to(u.dodge_plan) > 0.6:
			sim._walk(u, u.dodge_plan, dt, float(MonsterFactory.row(u.kind)["glide"]))
			return true
		u.special_cd["glide"] = 0.0
	if u.cooldown > u.interval * 0.5 and float(u.special_cd.get("glided", 0.0)) <= 0.0:
		u.special_cd["glided"] = u.cooldown + 0.1
		u.special_cd["glide"] = 1.4
		var goal: Vector2 = u.pos + u.facing.rotated(0.5 if u.uid % 2 == 0 else -0.5) * 5.5
		if goal.x < 1.0 or goal.x > sim.bp.size.x - 1.0 or not sim.bp.together(goal, u.pos):
			goal.x = u.pos.x - (goal.x - u.pos.x)
		if goal.y < 1.0 or goal.y > sim.bp.size.y - 1.0:
			goal.y = u.pos.y - (goal.y - u.pos.y)
		u.dodge_plan = goal.clamp(Vector2(0.8, 0.8), sim.bp.size - Vector2(0.8, 0.8))
	return false


## Some of them are full of it, and it has to go somewhere.
static func fell(sim: CombatSimulator, u: CombatUnit) -> void:
	var row: Dictionary = MonsterFactory.row(u.kind).get("bursts", {})
	if sim.winter.is_empty() or row.is_empty():
		return
	sim._telegraph({"uid": u.uid, "shape": "circle", "at": u.pos, "radius": row["radius"], "left": row["windup"], "total": row["windup"], "power": row["power"],
		"thrown": true, "after": true, "leaves": {"kind": "ice", "radius": row["ice"]}}, sim.living(0))
	sim._warn("belly")


# ------------------------------------------------------------------ the two who wait

## The White Hart steps out of sight and comes back at a run. Near a fire it has nowhere to go.
static func _vanishes(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit], dt: float) -> bool:
	var row: Dictionary = MonsterFactory.row(u.kind)["vanish"]
	if not u.hidden:
		if float(u.special_cd["vanish"]) > 0.0 or u.cooldown > 0.0:
			return false
		if not lit_by(sim, u.pos, float(row["shown"])).is_empty():
			u.tag = SHOWN
			u.tag_left = 0.3
			return false
		u.hidden = true
		u.target = -1
		u.special_cd["away"] = float(row["away"])
		var mid: Vector2 = Vector2.ZERO
		for h: CombatUnit in foes:
			mid += h.pos / foes.size()
		u.dodge_plan = (mid + Vector2.from_angle(sim.rng.range_f(0.0, TAU)) * 9.0).clamp(Vector2(1.4, 1.4), sim.bp.size - Vector2(1.4, 1.4))
		sim.events.append({"t": "vanish", "uid": u.uid, "at": u.pos})
		sim._warn("hart")
		return true
	if float(u.special_cd["away"]) > 0.0:
		if u.pos.distance_to(u.dodge_plan) > 0.6:
			sim._walk(u, u.dodge_plan, dt, float(row["pace"]))
		return true
	u.hidden = false
	u.special_cd["vanish"] = float(row["every"])
	var prey: CombatUnit = foes[0]
	for h: CombatUnit in foes:
		if WarBand.beside(sim, h, WarBand.ALONE) < WarBand.beside(sim, prey, WarBand.ALONE):
			prey = h
	sim._face(u, prey.pos)
	sim.events.append({"t": "emerge", "uid": u.uid, "at": u.pos})
	sim._telegraph({"uid": u.uid, "shape": "line", "at": u.pos, "dir": u.facing, "length": row["length"], "width": row["width"], "left": row["windup"], "total": row["windup"],
		"power": float(row["power"]) * sim.part_factor("charge")}, foes)
	u.set_state("block", true)
	return true


## The Castellan's ice grows back when it has been broken for a while. Not beside a fire, and not while he burns.
static func _refreeze(sim: CombatSimulator, u: CombatUnit) -> void:
	if u.guard > 0.0:
		return
	var row: Dictionary = MonsterFactory.row(u.kind)
	if not u.special_cd.has("refreeze"):
		u.special_cd["refreeze"] = float(row["refreeze"]["after"])
		return
	if float(u.special_cd["refreeze"]) > 0.0 or float(u.special_cd.get("burnt", 0.0)) > 0.0 or not lit_by(sim, u.pos, float(row["refreeze"]["near"])).is_empty():
		return
	u.special_cd.erase("refreeze")
	u.guard = u.guard_max * float(row["refreeze"]["share"])
	u.armor = float(row["armor"])
	u.shield_down = false
	for p: Dictionary in sim.boss_parts:
		if p["hit"] == "guard":
			p["hp"] = u.guard
			p["broken"] = false
	sim.events.append({"t": "refreeze", "uid": u.uid})
	sim._warn("refreeze")


## What a roar does to the fires near him.
static func roared(sim: CombatSimulator, u: CombatUnit) -> void:
	var reach: float = float(MonsterFactory.row(u.kind).get("snuffs", 0.0))
	for f: Dictionary in sim.winter.get("fires", []):
		if bool(f["lit"]) and u.pos.distance_to(f["at"]) < reach:
			snuff(sim, f)
