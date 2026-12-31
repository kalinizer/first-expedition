class_name SalinFight extends RefCounted
## Stage 1: a word shouted in a fight. Everybody who knows it does what their own copy says, right or wrong.
## sim.mind["salin"]["fight"]: see docs/SALIN.md. Beside what stands there:
##   word:    fits, roles, who {role: hero id of whoever did it}, and in a carrier: wrong {role: line key of what is wrong with it}
##   now:     axis (from the target towards the bait's side), step, left (seconds for this step), last_step, wary, slow {uid: pace}, out {uid: why}, hit ("", "plain", "open")
##   uses:    hero id -> how often while tired; rest: seconds until the next shout
## A side is always seen from the target: "front" is where the squad stood when it was shouted.

const RANK: Dictionary = {"did": 0, "saw": 1, "heard": 2}


static func table() -> Dictionary:
	return Tables.table("salin_fight")


static func state(sim: CombatSimulator) -> Dictionary:
	return sim.mind["salin"].get("fight", {}) if sim.mind.has("salin") else {}


# ------------------------------------------------------------------ before the fight

## The ready-made word: two did it, one or two were told. Everybody who comes later is a stranger to it.
static func begin(s: GameSession) -> void:
	var book: Dictionary = Salin.book(s)
	var ready: Dictionary = Salin.table()["ready"]
	if book["moments"].has(ready["id"]) or s.heroes.size() < (ready["roles"] as Array).size():
		return
	var luck: DeterministicStream = DeterministicStream.derive(s.root, "SALIN", 0)
	var first: Array = luck.shuffled(s.heroes.slice(0, 5))
	var moment: Dictionary = ready.duplicate(true)
	moment["who"] = {}
	for i: int in (moment["roles"] as Array).size():
		moment["who"][moment["roles"][i]] = (first[i] as HeroData).hero_id
	var right: String = SalinCore.add(book, moment)
	var trust: Dictionary = Salin.table()["trust"]
	var did: int = (moment["roles"] as Array).size()
	for h: HeroData in first.slice(0, did):
		SalinCore.give(book, h.hero_id, right, "did", "", float(trust["did"]), s.clock.day())
	for h: HeroData in first.slice(did, did + luck.range_i(1, 2)):
		var from: HeroData = first[luck.range_i(0, did - 1)]
		SalinCore.give(book, h.hero_id, SalinCore.misheard(book, right, luck.range_i(0, 9999)), "heard", from.hero_id, float(trust["heard"]), s.clock.day())


static func lay(s: GameSession) -> void:
	if not Salin.on(s, "word"):
		return
	begin(s)
	var book: Dictionary = Salin.book(s)
	var people: Array = s.raid.units.filter(func(u: CombatUnit) -> bool: return u.hero != null).map(func(u: CombatUnit) -> String: return u.hero.hero_id)
	people.append_array(s.raid.bench.keys().filter(func(id: String) -> bool: return not people.has(id)))
	var list: Array = []
	for id: String in book["moments"]:
		var m: Dictionary = book["moments"][id]
		var carriers: Dictionary = {}
		for who: String in people:
			var c: Dictionary = SalinCore.of(book, who, id)
			if not c.is_empty():
				var change: Dictionary = book["versions"][c["version"]]["change"]
				carriers[who] = {"how": c["how"], "version": c["version"], "from": c["from"], "right": change.is_empty(),
					"beats": SalinCore.beats(book, c["version"]), "wrong": _wrong(m, change)}
		list.append({"id": id, "word": m["word"], "carriers": carriers, "fits": str(m.get("fits", "")), "roles": (m["roles"] as Array).duplicate(), "who": (m.get("who", {}) as Dictionary).duplicate()})
	s.raid.mind["salin"]["fight"] = {"words": list, "now": {}, "tired": {}, "uses": {}, "heard": {}, "last": "", "rest": 0.0}


## role -> what somebody with this copy gets wrong in it. Whoever takes a part the mistake is not in does it right.
static func _wrong(moment: Dictionary, change: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if change.is_empty():
		return out
	var true_beats: Array = moment["beats"]
	var told: Array = SalinCore.changed(moment, change)
	var b: Dictionary = true_beats[int(change["beat"])]
	for role: String in moment["roles"]:
		var mine: Callable = func(x: Dictionary) -> bool: return x["who"] == role
		if true_beats.filter(mine) == told.filter(mine):
			continue
		match change["kind"]:
			"side":
				out[role] = str(told[int(change["beat"])]["side"])
			"missing":
				out[role] = str(b["does"])
			"role":
				out[role] = "role"
			"order":
				var early: bool = false
				for i: int in true_beats.size():
					early = early or true_beats[i]["who"] == role and int(told[i]["when"]) < int(true_beats[i]["when"])
				out[role] = "early" if early else "late"
	return out


# ------------------------------------------------------------------ the shout

static func words(sim: CombatSimulator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w: Dictionary in state(sim).get("words", []):
		var why: String = problem(sim, w["id"])
		out.append({"id": w["id"], "word": w["word"], "ok": why == "", "why": why, "cost": float(table()["cost"]), "known": _here(sim, w).size()})
	return out


## "" when it can be shouted now. A word nobody knows can always be shouted at anybody or nobody.
static func problem(sim: CombatSimulator, id: String) -> String:
	var no: Dictionary = table()["no"]
	var f: Dictionary = state(sim)
	var w: Dictionary = _word(f, id)
	if w.is_empty() or not Salin.in_fight(sim, "word"):
		return no["unknown"]
	if sim.outcome != "" or sim.ctl.evac_called:
		return no["over"]
	if not (f["now"] as Dictionary).is_empty():
		return no["busy"]
	if float(f["rest"]) > 0.0:
		return str(no["rest"]) % ceili(f["rest"])
	if sim.ctl.ce < float(table()["cost"]):
		return no["energy"]
	var here: Array[CombatUnit] = _here(sim, w)
	if here.is_empty():
		return ""
	if here.all(func(u: CombatUnit) -> bool: return _fed_up(f, u)):
		return no["tired"]
	if _target(sim, w) == null:
		return no["archer"] if w["fits"] == "archer" else no["any"]
	return ""


static func order(sim: CombatSimulator, id: String, bluff: bool) -> Dictionary:
	var why: String = problem(sim, id)
	if why != "":
		return GameSession.no(why)
	Rewatch.note(sim, "salin", [id, bluff])
	var t: Dictionary = table()
	var f: Dictionary = state(sim)
	var w: Dictionary = _word(f, id)
	sim.ctl.spend(float(t["cost"]))
	f["rest"] = float(t["rest"])
	var mark: CombatUnit = _target(sim, w)
	var here: Array[CombatUnit] = _here(sim, w)
	sim.events.append({"t": "salin", "id": id, "word": w["word"], "bluff": bluff})
	if here.is_empty():
		_listen(sim, f, here, mark)
		_say(sim, f, _line("nobody", {"word": w["word"]}), -1)
	else:
		_begin(sim, f, w, mark, here, bluff)
	Theft.heard(sim, id, bluff)
	return {"ok": true, "reason": ""}


static func _begin(sim: CombatSimulator, f: Dictionary, w: Dictionary, mark: CombatUnit, here: Array[CombatUnit], bluff: bool) -> void:
	var t: Dictionary = table()
	for u: CombatUnit in here:
		if _fed_up(f, u):
			u.tag = t["tag"]
			u.tag_left = 2.6
			sim.events.append({"t": "refuse", "uid": u.uid, "tag": t["tag"]})
	var cast: Dictionary = _cast(f, w, here, mark)
	var middle: Vector2 = Vector2.ZERO
	for id: String in cast.values():
		middle += _body(sim, id).pos / cast.size()
	var axis: Vector2 = (middle - mark.pos).normalized() if middle.distance_to(mark.pos) > 0.1 else Vector2.LEFT
	var now: Dictionary = {"id": w["id"], "bluff": bluff, "target": mark.uid, "since": sim.time, "wait": float(t["wait"]), "cast": cast, "does": {}, "why": "",
		"axis": axis, "step": 0, "left": float(t["step"]), "last_step": 0, "wary": false, "slow": {}, "out": {}, "hit": ""}
	for role: String in cast:
		var u: CombatUnit = _body(sim, cast[role])
		var c: Dictionary = w["carriers"][cast[role]]
		var todo: Array = []
		for b: Dictionary in c["beats"]:
			if b["who"] != role:
				continue
			var side: String = str(b["side"])
			if bluff and side != "":
				side = Salin.table()["sides"][side]
			todo.append({"does": b["does"], "to": b["to"], "side": side, "when": int(b["when"]), "at": u.pos, "done": false})
			now["last_step"] = maxi(now["last_step"], int(b["when"]))
		now["does"][u.uid] = todo
		if int(f["uses"].get(cast[role], 0)) > 0:
			now["slow"][u.uid] = float(t["weary"])
		f["uses"][cast[role]] = int(f["uses"].get(cast[role], 0)) + 1
		f["tired"][cast[role]] = float(t["tired"])
		u.order_left = 0.0
		u.windup = -1.0
		sim._step_out(u)
	var odds: float = minf(float(t["most_wary"]), float(t["wary"]) * int(f["heard"].get(mark.uid, 0)))
	now["wary"] = odds > 0.0 and sim.minds.chance(odds)
	f["now"] = now
	_places(sim, now, mark)
	_listen(sim, f, here, mark)


## Who takes which part: whoever took it then, and after them those who did it, saw it, heard it, the nearest first.
static func _cast(f: Dictionary, w: Dictionary, here: Array[CombatUnit], mark: CombatUnit) -> Dictionary:
	var free: Array[CombatUnit] = here.filter(func(u: CombatUnit) -> bool: return not _fed_up(f, u))
	var out: Dictionary = {}
	for role: String in w["roles"]:
		for u: CombatUnit in free:
			if str((w["who"] as Dictionary).get(role, "")) == u.hero.hero_id:
				out[role] = u.hero.hero_id
				free.erase(u)
				break
	free.sort_custom(func(a: CombatUnit, b: CombatUnit) -> bool:
		var x: int = RANK[w["carriers"][a.hero.hero_id]["how"]]
		var y: int = RANK[w["carriers"][b.hero.hero_id]["how"]]
		if x != y:
			return x < y
		var near: float = a.pos.distance_squared_to(mark.pos) - b.pos.distance_squared_to(mark.pos)
		return near < 0.0 if near != 0.0 else a.uid < b.uid)
	for role: String in w["roles"]:
		if not out.has(role) and not free.is_empty():
			out[role] = free.pop_front().hero.hero_id
	return out


## Every enemy near enough has heard it once more. It counts from the next shout on.
static func _listen(sim: CombatSimulator, f: Dictionary, here: Array[CombatUnit], mark: CombatUnit) -> void:
	for m: CombatUnit in sim.in_sight():
		var near: bool = mark != null and m.pos.distance_to(mark.pos) <= float(table()["ears"])
		if near or here.any(func(u: CombatUnit) -> bool: return m.pos.distance_to(u.pos) <= float(table()["ears"])):
			f["heard"][m.uid] = int(f["heard"].get(m.uid, 0)) + 1


# ------------------------------------------------------------------ who and where

static func _word(f: Dictionary, id: String) -> Dictionary:
	for w: Dictionary in f.get("words", []):
		if w["id"] == id:
			return w
	return {}


static func _body(sim: CombatSimulator, hero_id: String) -> CombatUnit:
	for u: CombatUnit in sim.units:
		if u.hero != null and u.hero.hero_id == hero_id:
			return u
	return null


static func _able(u: CombatUnit) -> bool:
	return u.active() and u.panic <= 0.0


## Those on the field who know it and are in their right mind.
static func _here(sim: CombatSimulator, w: Dictionary) -> Array[CombatUnit]:
	return sim.living(0).filter(func(u: CombatUnit) -> bool: return u.panic <= 0.0 and w["carriers"].has(u.hero.hero_id))


static func _fed_up(f: Dictionary, u: CombatUnit) -> bool:
	return int(f["uses"].get(u.hero.hero_id, 0)) >= int(table()["often"])


static func fits(w: Dictionary, m: CombatUnit) -> bool:
	match str(w["fits"]):
		"":
			return true
		"archer":
			return m.style != "melee" and not m.boss
	return m.kind == w["fits"]


## The one it is about: the nearest it fits, one they can get at first.
static func _target(sim: CombatSimulator, w: Dictionary) -> CombatUnit:
	var from: Array[CombatUnit] = _here(sim, w)
	if from.is_empty():
		from = sim.living(0)
	var best: CombatUnit = null
	var top: float = float(table()["sees"])
	for m: CombatUnit in sim.in_sight():
		if not fits(w, m):
			continue
		var far: float = INF
		for u: CombatUnit in from:
			far = minf(far, u.pos.distance_to(m.pos) + (0.0 if sim.bp.together(u.pos, m.pos) else 4.0))
		if far < top:
			top = far
			best = m
	return best


static func _way(axis: Vector2, side: String) -> Vector2:
	match side:
		"behind":
			return -axis
		"left":
			return axis.orthogonal()
		"right":
			return -axis.orthogonal()
	return axis


## A place on that side of somebody that can be stood on. A little beside it, or nearer, when there is a wall.
static func _spot(sim: CombatSimulator, around: Vector2, way: Vector2, far: float) -> Vector2:
	var room: Rect2 = Rect2(Vector2(0.7, 0.7), sim.bp.size - Vector2(1.4, 1.4))
	for part: float in [1.0, 0.7]:
		for aside: float in [0.0, 0.4, -0.4, 0.8, -0.8]:
			var p: Vector2 = around + way.rotated(aside) * far * part
			if room.has_point(p) and sim.bp.together(p, around) and sim.burning(p).is_empty():
				return p
	return (around + way * 1.0).clamp(room.position, room.end)


static func _reach(u: CombatUnit) -> float:
	return clampf(u.reach, 1.2, float(table()["near"])) if u.style == "melee" else float(table()["far"])


## Where everybody believes they have to be, as the target moves.
static func _places(sim: CombatSimulator, now: Dictionary, mark: CombatUnit) -> void:
	for uid: int in now["does"]:
		var u: CombatUnit = sim.unit(uid)
		var before: Vector2 = u.pos
		for b: Dictionary in now["does"][uid]:
			if not b["done"] or b["does"] == "bait":
				var about: CombatUnit = mark
				if b["to"] == "mate":
					for other: int in now["does"]:
						about = sim.unit(other) if other != uid else about
				if b["side"] != "":
					b["at"] = _spot(sim, about.pos, _way(now["axis"], b["side"]), _reach(u))
				elif b["does"] == "strike":
					b["at"] = before if before.distance_to(about.pos) <= _reach(u) + about.radius + 0.3 else about.pos + (before - about.pos).normalized() * _reach(u)
				else:
					b["at"] = before
			before = b["at"]


# ------------------------------------------------------------------ while it goes on

static func tick(sim: CombatSimulator, dt: float) -> void:
	var f: Dictionary = state(sim)
	if f.is_empty():
		return
	f["rest"] = maxf(0.0, float(f["rest"]) - dt)
	for id: String in (f["tired"] as Dictionary).keys():
		f["tired"][id] = float(f["tired"][id]) - dt
		if f["tired"][id] <= 0.0:
			f["tired"].erase(id)
			f["uses"].erase(id)
	var now: Dictionary = f["now"]
	if now.is_empty():
		return
	var mark: CombatUnit = sim.unit(now["target"])
	for uid: int in (now["does"] as Dictionary).keys():
		var u: CombatUnit = sim.unit(uid)
		if not _able(u) or u.order_left > 0.0:
			now["out"][uid] = "fell" if not u.active() else "panic" if u.panic > 0.0 else "sent"
			now["does"].erase(uid)
	if sim.outcome != "" or sim.ctl.evac_called or not mark.active() or mark.hidden or Parley.parted(mark) \
			or (now["does"] as Dictionary).is_empty() or sim.time - float(now["since"]) >= float(table()["cap"]):
		_end(sim, f, now, mark)
		return
	_places(sim, now, mark)
	if float(now["wait"]) > 0.0:
		now["wait"] = maxf(0.0, float(now["wait"]) - dt)
		return
	if now["why"] == "":
		now["why"] = _mistake(sim, f, now).get("text", "")
	var bait: CombatUnit = _bait(sim, now)
	if bait != null and not now["wary"] and float(bait.special_cd.get("covering", 0.0)) > 0.0 and bait.pos.distance_to(mark.pos) < CombatSimulator.ACT_REACH and sim.bp.sees(mark.pos, bait.pos):
		mark.target = bait.uid               # with "covering" this decides whom it goes for, and whom the arrow on the string is for
		mark.special_cd["backed"] = 0.3      # and it does not think of moving off
	now["left"] = float(now["left"]) - dt
	while int(now["step"]) <= int(now["last_step"]):
		var open: Array = []
		for uid: int in now["does"]:
			open.append_array((now["does"][uid] as Array).filter(func(b: Dictionary) -> bool: return b["when"] == now["step"] and not b["done"]))
		if not open.is_empty() and now["left"] > 0.0:
			return
		for b: Dictionary in open:           # out of time: the others do not wait for it
			b["done"] = true
			now["late"] = true
		now["step"] = int(now["step"]) + 1
		now["left"] = float(table()["step"])
	_end(sim, f, now, mark)


## True while somebody is busy with their part. Whoever has nothing left to do in it fights on.
static func turn(sim: CombatSimulator, u: CombatUnit, dt: float) -> bool:
	var now: Dictionary = state(sim).get("now", {})
	if now.is_empty() or not now["does"].has(u.uid):
		return false
	var mine: Array = now["does"][u.uid]
	var mark: CombatUnit = sim.unit(now["target"])
	if mine.is_empty() or not mark.active():
		return false
	if float(now["wait"]) > 0.0:
		return _stand(sim, u, mark)
	var later: bool = false
	var bait: Dictionary = {}
	for b: Dictionary in mine:
		if not b["done"] and int(b["when"]) == int(now["step"]):
			_act(sim, now, u, mark, b, dt)
			return true
		later = later or not b["done"]
		if b["done"] and b["does"] == "bait":
			bait = b
	if not bait.is_empty():                  # goes on being looked at until it is over
		_act(sim, now, u, mark, bait, dt)
		return true
	return later and _stand(sim, u, mark)


static func _stand(sim: CombatSimulator, u: CombatUnit, mark: CombatUnit) -> bool:
	sim._face(u, mark.pos)
	u.set_state("idle")
	return true


static func _pace(now: Dictionary, u: CombatUnit) -> float:
	return float(table()["pace"]) * float(now["slow"].get(u.uid, 1.0))


static func _act(sim: CombatSimulator, now: Dictionary, u: CombatUnit, mark: CombatUnit, b: Dictionary, dt: float) -> void:
	u.target = mark.uid
	var at: Vector2 = b["at"]
	match b["does"]:
		"bait":
			if not now["wary"]:
				u.special_cd["covering"] = 0.3       # what the enemy goes by when somebody gets in the way, see SquadMind
			if u.pos.distance_to(at) > 0.6:
				sim._walk(u, at, dt, _pace(now, u))
			else:
				sim._face(u, mark.pos)
				if u.cooldown <= 0.0 and u.pos.distance_to(mark.pos) - mark.radius <= u.reach and sim.bp.sees(u.pos, mark.pos):
					sim._swing(u)
				elif u.state_time > 0.45 or u.state == "walk":
					u.set_state("idle")
			if u.pos.distance_to(at) <= 1.0 and (now["wary"] or mark.target == u.uid):
				b["done"] = true
		"round":
			var there: bool = absf((u.pos - mark.pos).angle_to(at - mark.pos)) < 0.6 and u.pos.distance_to(mark.pos) <= _reach(u) + 0.9
			if u.pos.distance_to(at) <= 0.6 or there and sim.bp.together(u.pos, mark.pos):
				b["done"] = true
				_stand(sim, u, mark)
			else:
				sim._walk(u, _round(sim, u.pos, mark.pos, at, b), dt, _pace(now, u))
		"hold":
			b["held"] = float(b.get("held", 0.0)) + dt
			b["done"] = b["held"] >= float(table()["hold"])
			_stand(sim, u, mark)
		"strike":
			var reach: float = u.reach if u.style == "melee" else minf(u.reach, float(table()["far"]) + 1.0)
			if u.pos.distance_to(mark.pos) - mark.radius > reach or not sim.bp.sees(u.pos, mark.pos):
				sim._walk(u, mark.pos, dt, _pace(now, u))
				return
			b["done"] = true
			var open: bool = _open(sim, now, u, mark)
			now["hit"] = "open" if open or now["hit"] == "open" else "plain"
			now["by"] = u.uid if open or not now.has("by") else now["by"]
			sim._face(u, mark.pos)
			u.set_state(u.swing, true)
			u.cooldown = u.interval
			if u.style != "melee":
				sim.events.append({"t": "shoot", "uid": u.uid, "kind": u.style})
			sim._strain(u, CombatSimulator.SWING_WIND * u.interval)
			sim._strike(u, mark, float(table()["plain"]) if not open else float(table()["boss"]) if mark.boss else float(table()["open"]))
			if open and mark.active() and not mark.boss:
				mark.windup = -1.0
				mark.stagger = maxf(mark.stagger, float(table()["reel"]))


## Past it in a curve and not through it, always the same way round, the shorter one that is open. b["turn"]: 1 or -1, 0 for straight there.
static func _round(sim: CombatSimulator, from: Vector2, about: Vector2, goal: Vector2, b: Dictionary) -> Vector2:
	var angle: float = (from - about).angle_to(goal - about)
	if absf(angle) < 0.9:
		return goal
	var wide: float = maxf(2.2, goal.distance_to(about) + 0.4)
	if not b.has("turn"):
		b["turn"] = 0
		for side: int in [1, -1] if angle > 0.0 else [-1, 1]:
			if _open_curve(sim, about, (from - about).normalized() * wide, fposmod(angle * side, TAU), side):
				b["turn"] = side
				break
	if int(b["turn"]) == 0:
		return goal
	return about + (from - about).normalized().rotated(int(b["turn"]) * 0.8) * wide


static func _open_curve(sim: CombatSimulator, about: Vector2, arm: Vector2, angle: float, side: int) -> bool:
	var room: Rect2 = Rect2(Vector2(0.5, 0.5), sim.bp.size - Vector2(1.0, 1.0))
	var last: Vector2 = about + arm
	for i: int in range(1, ceili(angle / 0.5) + 1):
		var p: Vector2 = about + arm.rotated(side * minf(angle, i * 0.5))
		if not room.has_point(p) or not sim.bp.together(p, about) or sim.bp.land != null and not sim.bp.land.passes(last, p):
			return false
		last = p
	return true


## Whoever the target is looking at because of the word, or null.
static func _bait(sim: CombatSimulator, now: Dictionary) -> CombatUnit:
	for uid: int in now["does"]:
		if (now["does"][uid] as Array).any(func(b: Dictionary) -> bool: return b["does"] == "bait"):
			return sim.unit(uid)
	return null


## Behind or beside it, while it looks at somebody who is there to be looked at.
static func _open(sim: CombatSimulator, now: Dictionary, u: CombatUnit, mark: CombatUnit) -> bool:
	for uid: int in now["does"]:
		var o: CombatUnit = sim.unit(uid)
		if o != u and mark.target == uid and (now["does"][uid] as Array).any(func(b: Dictionary) -> bool: return b["does"] == "bait" and b["done"]):
			return (o.pos - mark.pos).normalized().dot((u.pos - mark.pos).normalized()) <= 0.25
	return false


# ------------------------------------------------------------------ the one line afterwards

static func _end(sim: CombatSimulator, f: Dictionary, now: Dictionary, mark: CombatUnit) -> void:
	for uid: int in now["does"]:
		var u: CombatUnit = sim.unit(uid)
		if not (now["does"][uid] as Array).is_empty():
			u.special_cd["covering"] = 0.0
			u.target = -1
	var told: Dictionary = _verdict(sim, f, now, mark)
	f["now"] = {}
	_say(sim, f, told["text"], told["uid"])


static func _say(sim: CombatSimulator, f: Dictionary, text: String, uid: int) -> void:
	f["last"] = text
	sim.events.append({"t": "salin_line", "text": text, "uid": uid})


static func _line(key: String, names: Dictionary) -> String:
	return str(table()["lines"][key]).format(names)


## Somebody in it whose copy was wrong in the part they took: {text, uid}, or {}.
static func _mistake(sim: CombatSimulator, f: Dictionary, now: Dictionary) -> Dictionary:
	var w: Dictionary = _word(f, now["id"])
	for role: String in now["cast"]:
		var c: Dictionary = w["carriers"][now["cast"][role]]
		if (c["wrong"] as Dictionary).has(role):
			var u: CombatUnit = _body(sim, now["cast"][role])
			var key: String = c["wrong"][role]
			if now["bluff"] and Salin.table()["sides"].has(key):
				key = Salin.table()["sides"][key]
			return {"text": str(table()["how"][c["how"]]).format({"who": u.label, "what": table()["what"][key]}), "uid": u.uid}
	return {}


## The most telling reason, and only that one.
static func _verdict(sim: CombatSimulator, f: Dictionary, now: Dictionary, mark: CombatUnit) -> Dictionary:
	var w: Dictionary = _word(f, now["id"])
	var bait: CombatUnit = _bait(sim, now)
	var last: CombatUnit = _body(sim, (now["cast"] as Dictionary).values()[-1])
	var names: Dictionary = {"word": w["word"], "who": last.label, "bait": bait.label if bait != null else ""}
	if now["hit"] == "open":
		names["who"] = sim.unit(now["by"]).label
		return {"text": _line("worked", names), "uid": now["by"]}
	var wrong: Dictionary = _mistake(sim, f, now)
	if not wrong.is_empty():
		return wrong
	for uid: int in now["out"]:
		names["who"] = sim.unit(uid).label
		return {"text": _line(now["out"][uid], names), "uid": uid}
	var key: String = "nothing"
	if (now["cast"] as Dictionary).size() < (w["roles"] as Array).size():
		key = "alone"
	elif now["hit"] == "" and not mark.active():
		key = "down" if mark.dead else "away"
	elif now["wary"] and bait != null:
		key = "wary"
	elif now["hit"] == "":
		key = "late"
	elif bait != null:
		key = "looked" if mark.target != bait.uid else "seen"
	return {"text": _line(key, names), "uid": last.uid}


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass
