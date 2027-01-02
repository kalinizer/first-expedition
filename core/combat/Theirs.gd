class_name Theirs extends RefCounted
## One of them who is somebody: the youngest of a band, whom the others stand in front of; a cook who throws what is at hand; one who wears what
## somebody of yours was buried without; one who sneezes in an ambush; two who cannot agree who goes first; one who waves and runs, and is met again.
## Every chance is drawn from a stream of its own, as in Mishaps, so that none of it moves anybody else's luck. Numbers and words: data/theirs.json.
## Who is who lies in sim.mind["theirs"], {uid: role}, and is saved with the fight. What a session gives to a fight: sim.mind["lost"] {dead, id, thing}, sim.mind["waved"].

static var on: bool = true             # a test turns it off to compare


static func table() -> Dictionary:
	return Tables.table("theirs")


static func _chance(sim: CombatSimulator, tag: String, who: int, p: float) -> bool:
	return DeterministicStream.derive(sim.body_seed, "theirs_" + tag, who).chance(p)


static func role(sim: CombatSimulator, m: CombatUnit) -> String:
	return str((sim.mind.get("theirs", {}) as Dictionary).get(str(m.uid), ""))


static func _is(sim: CombatSimulator, m: CombatUnit, what: String) -> void:
	(sim.mind.get_or_add("theirs", {}) as Dictionary)[str(m.uid)] = what


static func _line(sim: CombatSimulator, says: Variant, more: Dictionary = {}) -> void:
	if sim.in_it(0).is_empty():
		return
	var who: CombatUnit = Surprise._speaks(sim)
	var text: String = str(says[(sim.ticks + who.uid) % (says as Array).size()] if says is Array else says)
	sim.events.append({"t": "callout", "kind": "look", "uid": who.uid, "text": text.format({"a": who.label}.merged(more))})


## Before a fight: which of your dead they have taken something from, and whether one of them has waved before.
static func lay(s: GameSession, mission: String) -> void:
	if not on or mission != "" or s.raid == null or s.raid.bp.patrol:
		return
	var w: Dictionary = table()["worn"]
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "THEIRS", int(s.cursors["RAID"]))
	var back: Array = s.hearth.get("brought_back", [])
	var from: Array = s.memorial.fallen.filter(func(f: Dictionary) -> bool:
		return MemorialArchive.way(f) == "" and int(f.get("floor", 0)) > 0 and s.clock.day() - int(f["day"]) <= int(w["days"]) and not back.has(f["id"]))
	if not from.is_empty() and rng.chance(float(w["chance"])):
		var f: Dictionary = rng.pick(from)
		s.raid.mind["lost"] = {"id": f["id"], "dead": str(f["name"]).get_slice(" ", 0), "thing": rng.pick(w["things"])}
	if s.hearth.has("waved"):
		s.raid.mind["waved"] = int(s.hearth["waved"])
	var came: int = int((s.hearth.get("doors", {}) as Dictionary).get(str(s.raid.bp.floor_number), 0))
	if came >= int(table()["door"]["from"]):
		s.raid.mind["strokes"] = came


## By the door, once: how often you have come through it, in strokes. They count as well.
static func tick(sim: CombatSimulator) -> void:
	if on and sim.mind.has("strokes") and not sim.mind.has("strokes_seen") and sim.time > 2.0:
		sim.mind["strokes_seen"] = true
		_line(sim, table()["door"]["says"], {"n": sim.mind["strokes"]})


## A band has come.
static func arrived(sim: CombatSimulator, w: Dictionary, band: Array[CombatUnit]) -> void:
	if not on or sim.mock:
		return
	var plain: Array = band.filter(func(m: CombatUnit) -> bool: return not m.boss and m.elite == "" and m.speed > 0.0 and m.active() and m.kind != LeftBehind.KIND)
	var no: int = maxi(0, sim.next_wave)
	if plain.is_empty():
		return
	if sim.mind.has("lost") and not (sim.mind["lost"] as Dictionary).has("uid"):
		var r: Dictionary = table()["worn"]
		var m: CombatUnit = plain[0]
		m.max_hp *= float(r["hp"])
		m.hp *= float(r["hp"])
		m.armor += float(r["armor"])
		_is(sim, m, "worn")
		sim.mind["lost"]["uid"] = m.uid
		_line(sim, r["says"], sim.mind["lost"])
		return                               # one of them at a time is enough
	if plain.size() == 1 and plain[0].style == "melee" and not w.get("goal", false):
		if sim.mind.has("waved") and sim.bp.floor_number >= int(sim.mind["waved"]) + int(table()["wave"]["higher"]):
			_is(sim, plain[0], "again")
			return
		if not sim.mind.has("waved") and _chance(sim, "wave", no, float(table()["wave"]["chance"]) * 4.0):
			_is(sim, plain[0], "waves")
			return
	if plain.size() == 1 and plain[0].style == "melee" and not w.get("ambush", false) and _chance(sim, "sleeper", no, float(table()["sleeper"]["chance"])):
		_is(sim, plain[0], "sleeper")
		return
	if plain.size() < int(table()["from"]):
		return
	if not w.get("ambush", false) and _chance(sim, "scout", no, float(table()["scout"]["chance"])):
		for m: CombatUnit in plain.slice(1):                  # one of them has seen everything, and nobody listens
			m.stagger = maxf(m.stagger, float(table()["scout"]["seconds"]))
		sim._face(plain[0], Surprise._speaks(sim).pos)
		sim.events.append({"t": "points", "uid": plain[0].uid})
		_line(sim, table()["scout"]["says"])
		return
	if sim.in_it(0).any(func(a: CombatUnit) -> bool: return _fear(a)) and _chance(sim, "fear", no, float(table()["same_fear"]["chance"])):
		_is(sim, plain[-1], "fears")
		return
	if not w.get("ambush", false) and _chance(sim, "argue", no, float(table()["argue"]["chance"])):
		for m: CombatUnit in plain.slice(0, 2):
			m.stagger = maxf(m.stagger, float(table()["argue"]["seconds"]))
		_line(sim, table()["argue"]["says"])
		return
	var fists: Array = plain.filter(func(m: CombatUnit) -> bool: return m.style == "melee")
	if fists.size() >= int(table()["from"]) and _chance(sim, "young", no, float(table()["young"]["chance"])):
		var m: CombatUnit = fists[-1]
		m.max_hp *= float(table()["young"]["hp"])
		m.hp *= float(table()["young"]["hp"])
		m.power *= float(table()["young"]["power"])
		_is(sim, m, "young")
		_line(sim, table()["young"]["says"])
		return
	for m: CombatUnit in plain:
		if (table()["cook"]["kinds"] as Array).has(m.kind) and _chance(sim, "cook", no, float(table()["cook"]["chance"])):
			_is(sim, m, "cook")
			return


static func _fear(a: CombatUnit) -> bool:
	return a.hero != null and (table()["same_fear"]["says"] as Dictionary).has(a.hero.trauma)


## An ambush that gave itself away.
static func sneezes(sim: CombatSimulator) -> bool:
	if not on or sim.mock or sim.in_it(0).is_empty() or not _chance(sim, "sneeze", sim.next_wave, float(table()["sneeze"]["chance"])):
		return false
	_line(sim, table()["sneeze"]["says"])
	return true


## Whoever really gets the blow: now and then another one has stepped in front of the young one.
static func before(sim: CombatSimulator, by: CombatUnit, t: CombatUnit) -> CombatUnit:
	if by.style != "melee" or role(sim, t) != "young":
		return t
	var r: Dictionary = table()["young"]
	for m: CombatUnit in sim.in_it(1):
		if m != t and m.band == t.band and m.active() and not m.boss and m.stagger <= 0.0 and not m.special_cd.has("leaving") and m.pos.distance_to(t.pos) < float(r["near"]) \
				and by.pos.distance_to(m.pos) - m.radius < by.reach + 0.8 and sim.bp.together(by.pos, m.pos):
			if not _chance(sim, "step", sim.ticks * 512 + t.uid, float(r["steps"])):
				return t
			sim.events.append({"t": "steps_in", "uid": m.uid, "for": t.uid, "by": by.uid})
			return m
	return t


## What a blow of theirs is worth, beside what it always is.
static func power(sim: CombatSimulator, by: CombatUnit) -> float:
	if not on:
		return 1.0
	var out: float = float(table()["young"]["worse"]) if float(by.special_cd.get("angry", 0.0)) > 0.0 else 1.0
	if (table()["rain"]["kinds"] as Array).has(by.kind) and Wild.wet(sim):
		out *= float(table()["rain"]["power"])
	return out


static func fell(sim: CombatSimulator, t: CombatUnit) -> void:
	if role(sim, t) == "young":
		for m: CombatUnit in sim.in_it(1):
			if m.band == t.band and not m.boss:
				m.special_cd["angry"] = float(table()["young"]["angry"])
				m.special_cd.erase("leaving")
				sim.events.append({"t": "angry", "uid": m.uid})
	elif t.band >= 0 and sim.mind.has("theirs"):
		for m: CombatUnit in sim.in_it(1):                   # whoever was afraid all along does not wait for a second one
			if m.band == t.band and m != t and role(sim, m) == "fears" and not m.special_cd.has("leaving"):
				WarBand._go(sim, m)
		var left: Array = sim.in_it(1).filter(func(m: CombatUnit) -> bool: return m.band == t.band)
		if left.size() == 1 and role(sim, left[0]) == "young" and not left[0].special_cd.has("leaving"):
			WarBand._go(sim, left[0])                # nobody is left to stand in front of it


## True when this turn of theirs went into it.
static func mind(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	if not on or sim.mock or foes.is_empty() or u.special_cd.has("leaving"):
		return false
	if _drags(sim, u) or _under_something(sim, u, foes):
		return true
	var who: String = role(sim, u)
	if who == "":
		return false
	var near: CombatUnit = sim._nearest(u.pos, foes)
	var gap: float = u.pos.distance_to(near.pos)
	match who:
		"waves", "again":
			if gap > float(table()["wave"]["sees"]) or not sim.bp.sees(u.pos, near.pos):
				return false
			sim._face(u, near.pos)
			sim.events.append({"t": "waves", "uid": u.uid})
			_line(sim, table()["wave"]["says" if who == "waves" else "again"])
			sim.mind["wave_seen"] = who
			WarBand._go(sim, u)
			return true
		"sleeper":                               # it hopes that they walk past. Whoever comes too close learns better
			var r: Dictionary = table()["sleeper"]
			if u.special_cd.has("woke"):
				return false
			if gap > float(r["wakes"]) and u.hp >= u.max_hp:
				if gap < float(r["sees"]) and not u.special_cd.has("seen_asleep") and sim.bp.sees(u.pos, near.pos):
					u.special_cd["seen_asleep"] = Mishaps.EVER
					sim.events.append({"t": "sleeps", "uid": u.uid})
					_line(sim, r["says"])
				u.set_state("idle")
				return true
			u.special_cd["woke"] = Mishaps.EVER
			u.cooldown = 0.0
			sim._face(u, near.pos)
			sim.events.append({"t": "woke", "uid": u.uid})
			_line(sim, r["woke"])
			return false
		"fears":                                 # the two who are afraid of the same thing see it in each other, and neither strikes first
			var a: Dictionary = table()["same_fear"]
			var us: Array = foes.filter(func(f: CombatUnit) -> bool: return _fear(f) and f.active() and f.pos.distance_to(u.pos) < float(a["near"]))
			if us.is_empty() or u.special_cd.has("seen_fear"):
				return false
			u.special_cd["seen_fear"] = Mishaps.EVER
			var f: CombatUnit = us[0]
			for x: CombatUnit in [u, f]:
				x.stagger = maxf(x.stagger, float(a["seconds"]))
			sim._face(u, f.pos)
			sim._face(f, u.pos)
			sim.events.append({"t": "same_fear", "uid": u.uid, "with": f.uid})
			sim.events.append({"t": "callout", "kind": "look", "uid": f.uid, "text": str(a["says"][f.hero.trauma]).format({"a": f.label})})
			return true
		"cook":
			var r: Dictionary = table()["cook"]
			if u.special_cd.get("threw", 0.0) > 0.0 or u.cooldown > 0.0 or gap < float(r["least"]) or gap > float(r["far"]) or not sim.bp.sees(u.pos, near.pos):
				return false
			if not u.special_cd.has("threw"):
				_line(sim, r["says"])
			u.special_cd["threw"] = float(r["every"])
			u.cooldown = maxf(u.cooldown, 0.8)
			sim._face(u, near.pos)
			u.set_state("weapon_swing", true)
			sim.events.append({"t": "pan", "uid": u.uid, "to": near.uid, "from": u.pos, "at": near.pos})
			sim._hurt(near, u.power * float(r["harm"]), u, false)
			if near.active():
				near.stagger = maxf(near.stagger, float(r["stagger"]))
			return true
	return false


## Somebody lies there bleeding, and a friend lets go of the weapon and takes them by the collar instead. Both are out of it.
static func _drags(sim: CombatSimulator, u: CombatUnit) -> bool:
	var r: Dictionary = table()["drags"]
	if u.style != "melee" or u.boss or u.elite != "" or u.band < 0 or u.ratio() < 0.5 or u.windup >= 0.0:
		return false
	for m: CombatUnit in sim.in_it(1):
		if m == u or m.band != u.band or m.boss or m.elite != "" or not m.active() or m.ratio() >= float(r["under"]) or m.special_cd.has("leaving") or m.special_cd.has("dragged") \
				or m.pos.distance_to(u.pos) > float(r["near"]) or not sim.bp.together(m.pos, u.pos):
			continue
		m.special_cd["dragged"] = Mishaps.EVER                  # one question for each of them, whoever asks it first
		if not _chance(sim, "drags", m.uid, float(r["chance"])):
			continue
		WarBand._go(sim, m)
		WarBand._go(sim, u)
		u.speed = minf(u.speed, m.speed)
		sim.events.append({"t": "drags", "uid": u.uid, "whom": m.uid})
		_line(sim, r["says"])
		return true
	return false


## Those who live by fire and bowstring go under the nearest wall when it rains, each of them once in a while. INF: nothing to get under.
static func _under_something(sim: CombatSimulator, u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	if u.boss or not (table()["rain"]["kinds"] as Array).has(u.kind) or not Wild.wet(sim):
		return false
	var r: Dictionary = table()["under"]
	if u.special_cd.has("under_at"):
		if float(u.special_cd["under_at"]) <= 0.0:
			return false
		var roof: Vector2 = sim.mind["roofs"][str(u.uid)]
		if u.pos.distance_to(sim._nearest(u.pos, foes).pos) < float(r["calm"]) or u.pos.distance_to(roof) < 0.6:          # they are being looked for, or dry
			u.special_cd["under_at"] = minf(float(u.special_cd["under_at"]), 1.5) if u.pos.distance_to(roof) < 0.6 else 0.0
			u.set_state("idle")
			return float(u.special_cd["under_at"]) > 0.0
		sim._walk(u, roof, CombatSimulator.DT, 1.0)
		return true
	u.special_cd["under_at"] = 0.0
	if not _chance(sim, "under", u.uid, float(r["chance"])) or u.pos.distance_to(sim._nearest(u.pos, foes).pos) < float(r["calm"]):
		return false
	var at: Vector2 = roof_near(sim, u.pos, float(r["steps"]))
	if is_inf(at.x):
		return false
	u.special_cd["under_at"] = float(r["seconds"])
	(sim.mind.get_or_add("roofs", {}) as Dictionary)[str(u.uid)] = at
	if not sim.mind.has("under_said"):
		sim.mind["under_said"] = true
		_line(sim, r["says"])
	return true


## The nearest free spot beside something one can stand under: a tree, a rock, a wall.
static func roof_near(sim: CombatSimulator, from: Vector2, steps: float) -> Vector2:
	if sim.bp.land == null:
		return Vector2.INF
	for far: float in [1.0, 2.0, 3.0, 4.0]:
		if far > steps:
			break
		for i: int in 8:
			var p: Vector2 = from + Vector2.from_angle(TAU * i / 8.0) * far
			if sim.bp.land.at(p) != Country.OPEN or not sim.bp.together(from, p):
				continue
			for n: int in 4:
				if sim.bp.land.at(p + Vector2.from_angle(TAU * n / 4.0) * 0.8) in [Country.WOOD, Country.ROCK, Country.WALL]:
					return p
	return Vector2.INF


## Who has stood in deep water for long, second by second.
static func wade(sim: CombatSimulator, dt: float) -> void:
	if not on or sim.mock or sim.bp.water < float(table()["leech"]["deep"]):
		return
	var all: Dictionary = sim.mind.get_or_add("waded", {})
	for u: CombatUnit in sim.in_it(0):
		if u.hero != null and not Lands.on_dry_ground(sim.bp, u.pos):
			all[u.hero.hero_id] = float(all.get(u.hero.hero_id, 0.0)) + dt


## At home, when the boots come off.
static func _leech(s: GameSession, sim: CombatSimulator, home: Array) -> void:
	var r: Dictionary = table()["leech"]
	var all: Dictionary = sim.mind.get("waded", {})
	for id: String in home:
		if float(all.get(id, 0.0)) >= float(r["after"]) and _chance(sim, "leech", 0, float(r["chance"])):
			s.hero(id).add_stress(float(r["stress"]))
			s.say(str(r["says"][int(s.cursors["RAID"]) % (r["says"] as Array).size()]).format({"who": s.hero(id).given_name()}))
			return


## Whoever went in first is the last one they see, until the time is up. See "last_seen" in data/met.json.
static func unseen(sim: CombatSimulator, h: CombatUnit) -> bool:
	var q: Dictionary = sim.mind.get("last_seen", {})
	return not q.is_empty() and int(q["uid"]) == h.uid and sim.time < float(q["until"]) and sim.in_it(0).size() > 1


static func bring_home(s: GameSession, r: Dictionary) -> void:
	var sim: CombatSimulator = s.raid
	if not sim.bp.patrol and not sim.mock:
		var doors: Dictionary = s.hearth.get_or_add("doors", {})
		doors[str(sim.bp.floor_number)] = int(doors.get(str(sim.bp.floor_number), 0)) + 1
	var ran: Array = sim.units.filter(func(m: CombatUnit) -> bool: return m.team == 1 and not m.dead and m.special_cd.has("leaving") and not m.boss)
	if not ran.is_empty() and sim.outcome == "clear" and _chance(sim, "follows", int(s.cursors["RAID"]), float(table()["follows"]["chance"])):
		s.hearth["follower"] = {"day": s.clock.day(), "kind": ran[0].kind}
	if sim.outcome == "wipe" or (r["survivors"] as Array).is_empty():
		return
	_leech(s, sim, r["survivors"])
	match str(sim.mind.get("wave_seen", "")):
		"waves":
			s.hearth["waved"] = sim.bp.floor_number
		"again":
			s.hearth["waved"] = 9999               # once, and never again
			s.citadel.gold += int(table()["wave"]["gold"])
			r["worn"] = {"title": table()["wave"]["title"], "text": str(table()["wave"]["home"]).format({"gold": int(table()["wave"]["gold"])})}
	var lost: Dictionary = sim.mind.get("lost", {})
	var m: CombatUnit = sim.unit(int(lost["uid"])) if lost.has("uid") else null
	if m == null or not m.dead:
		return
	(s.hearth.get_or_add("brought_back", []) as Array).append(lost["id"])
	var who: HeroData = s.hero(str((sim.record.get("slew", {}) as Dictionary).get(str(m.uid), r["survivors"][0])))
	for h: HeroData in s.heroes:
		h.add_composure(float(table()["worn"]["close" if s.bonds.bonded_partners(h.hero_id).has(lost["id"]) else "composure"]))
	r["worn"] = {"title": str(table()["worn"]["title"]).format(lost), "text": str(table()["worn"]["home"]).format(lost.merged({"who": who.given_name() if who != null else "Somebody"}))}
