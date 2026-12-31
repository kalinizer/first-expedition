class_name SalinFight extends RefCounted
## Stage 1: a word shouted in a fight. Everybody who knows it does what their own copy says, right or wrong.
## sim.mind["salin"]["fight"]: see docs/SALIN.md. Beside what stands there:
##   word:    fits, roles, truth (the beats as it was), who {role: hero id of whoever did it}, and in a carrier: wrong {role: line key of what is wrong with it}
##   now:     axis (from the target towards the bait's side), step, left (seconds for this step), last_step, wary, slow {uid: pace}, out {uid: why}, hit ("", "plain", "open"), by (whose blow that was),
##            struck {uid: when}, late (uid of the first who did not get done in time, or -1), told (the mistake is told already), sure [uid of whoever has their part right]
##   uses:    hero id -> how often while tired; rest: seconds until the next shout
## A side is always seen from the target: "front" is where the squad stood when it was shouted.

const RANK: Dictionary = {"did": 0, "saw": 1, "heard": 2}


static func table() -> Dictionary:
	return Tables.table("salin_fight")


static func state(sim: CombatSimulator) -> Dictionary:
	return sim.mind["salin"].get("fight", {}) if sim.mind.has("salin") else {}


# ------------------------------------------------------------------ before the fight

## The ready-made word: two did it, one or two were told. It waits until there is somebody to tell. Everybody who comes later is a stranger to it.
static func begin(s: GameSession) -> void:
	var book: Dictionary = Salin.book(s)
	var ready: Dictionary = Salin.table()["ready"]
	if book["moments"].has(ready["id"]) or s.heroes.size() <= (ready["roles"] as Array).size():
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
	people.append_array(s.support.filter(func(id: String) -> bool: return not people.has(id)))      # Party 2 may step in later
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
		list.append({"id": id, "word": m["word"], "carriers": carriers, "fits": str(m.get("fits", "")), "roles": (m["roles"] as Array).duplicate(), "truth": (m["beats"] as Array).duplicate(true), "who": (m.get("who", {}) as Dictionary).duplicate()})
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
	if NightWatch.quiet(sim):
		return no["dark"]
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
	Parley.broken(sim)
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
		_say(sim, f, _line("nobody", {"word": w["word"]}), -1, false)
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
		"axis": axis, "step": 0, "left": float(t["step"]), "last_step": 0, "wary": false, "slow": {}, "out": {}, "hit": "", "by": -1, "struck": {}, "late": -1, "told": false, "sure": []}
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
		if not (c["wrong"] as Dictionary).has(role):
			now["sure"].append(u.uid)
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
## The ready-made word is there to show what this is about: when somebody who did it and somebody who was told are both here, each gets a
## part, and whoever was told gets the one they have wrong. Who does not want that leaves them at home.
static func _cast(f: Dictionary, w: Dictionary, here: Array[CombatUnit], mark: CombatUnit) -> Dictionary:
	var free: Array[CombatUnit] = here.filter(func(u: CombatUnit) -> bool: return not _fed_up(f, u))
	var out: Dictionary = {}
	if w["id"] == Salin.table()["ready"]["id"]:
		out = _mixed(w, free, mark)
		if not out.is_empty():
			return out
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


static func _mixed(w: Dictionary, free: Array[CombatUnit], mark: CombatUnit) -> Dictionary:
	var told: CombatUnit = null
	var top: float = INF
	for u: CombatUnit in free:
		var c: Dictionary = w["carriers"][u.hero.hero_id]
		var far: float = u.pos.distance_to(mark.pos) + (1000.0 if (c["wrong"] as Dictionary).is_empty() else 0.0)
		if c["how"] == "heard" and far < top:
			top = far
			told = u
	if told == null:
		return {}
	var wrong: Dictionary = w["carriers"][told.hero.hero_id]["wrong"]
	var theirs: String = w["roles"][-1]
	for role: String in w["roles"]:
		if wrong.has(role):
			theirs = role
	var out: Dictionary = {}
	for role: String in w["roles"]:
		if role == theirs:
			out[role] = told.hero.hero_id
			continue
		var best: CombatUnit = null
		top = INF
		for u: CombatUnit in free:
			var id: String = u.hero.hero_id
			var far: float = u.pos.distance_to(mark.pos) - (1000.0 if str((w["who"] as Dictionary).get(role, "")) == id else 0.0)
			if w["carriers"][id]["how"] == "did" and not out.values().has(id) and far < top:
				top = far
				best = u
		if best == null:
			return {}
		out[role] = best.hero.hero_id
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


## fits: "" for anybody, a kind of enemy, or a sort as SalinMoments writes it down. "archer" is everybody who shoots or throws.
static func fits(w: Dictionary, m: CombatUnit) -> bool:
	return str(w["fits"]) in ["", m.kind, SalinMoments.fits(m)] or w["fits"] == "archer" and m.style != "melee" and not m.boss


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
			if not b["done"] or b["does"] in ["bait", "hold"]:
				var about: CombatUnit = mark
				if b["to"] == "mate":
					for other: int in now["does"]:
						about = sim.unit(other) if other != uid else about
				if b["side"] != "":
					b["at"] = _spot(sim, about.pos, _way(now["axis"], b["side"]), _reach(u))
				elif b["does"] == "strike" or b["does"] == "hold" and b["to"] == "target":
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
	if not now["told"]:                      # they start, and whoever has it wrong can be seen to
		now["told"] = true
		var wrong: Dictionary = _mistake(sim, f, now)
		if not wrong.is_empty():
			now["why"] = wrong["text"]
			_say(sim, f, wrong["text"], wrong["uid"], false)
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
		if not open.is_empty():
			_slowest(sim, now, mark)
		for b: Dictionary in open:           # out of time: the others do not wait for it
			b["done"] = true
			b["given_up"] = true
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
	if now["sure"].has(u.uid):               # whoever knows what comes next is not where the blow lands
		u.special_cd["bound_up"] = maxf(0.2, float(u.special_cd.get("bound_up", 0.0)))
		u.sway["bound"] = maxf(float(table()["sure"]), float(u.sway.get("bound", 0.0)))
	var later: bool = false
	var bait: Dictionary = {}
	for b: Dictionary in mine:
		if not b["done"] and int(b["when"]) == int(now["step"]):
			_act(sim, now, u, mark, b, dt)
			return true
		later = later or not b["done"]
		if b["done"] and b["does"] in ["bait", "hold"]:
			bait = b
	if not bait.is_empty():                  # goes on being looked at, or holding it, until it is over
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
		"bait", "hold":
			var near: bool = u.pos.distance_to(at) <= 1.0
			if not now["wary"] and b["to"] == "target":
				u.special_cd["covering"] = 0.3       # what the enemy goes by when somebody gets in the way, see SquadMind
			if u.pos.distance_to(at) > 0.6:
				sim._walk(u, at, dt, _pace(now, u))
			else:
				sim._face(u, mark.pos)
				if u.cooldown <= 0.0 and u.pos.distance_to(mark.pos) - mark.radius <= u.reach and sim.bp.sees(u.pos, mark.pos):
					sim._swing(u)
				elif u.state_time > 0.45 or u.state == "walk":
					u.set_state("idle")
			if b["does"] == "bait":
				b["done"] = b["done"] or near and (now["wary"] or mark.target == u.uid)
			elif near or b.has("held"):      # first there, and then for as long as it takes
				b["held"] = float(b.get("held", 0.0)) + dt
				b["done"] = b["done"] or float(b["held"]) >= float(table()["hold"])
		"round":
			var there: bool = absf((u.pos - mark.pos).angle_to(at - mark.pos)) < 0.6 and u.pos.distance_to(mark.pos) <= _reach(u) + 0.9
			if u.pos.distance_to(at) <= 0.6 or there and sim.bp.together(u.pos, mark.pos):
				b["done"] = true
				_stand(sim, u, mark)
			else:
				sim._walk(u, _round(sim, u.pos, mark.pos, at, b), dt, _pace(now, u))
		"strike":
			var reach: float = u.reach if u.style == "melee" else minf(u.reach, float(table()["far"]) + 1.0)
			if u.pos.distance_to(mark.pos) - mark.radius > reach or not sim.bp.sees(u.pos, mark.pos):
				sim._walk(u, mark.pos, dt, _pace(now, u))
				return
			b["done"] = true
			var w: Dictionary = _word(state(sim), now["id"])
			var open: bool = _open(sim, now, w, u, mark)
			now["struck"][u.uid] = sim.time
			now["by"] = u.uid if open or now["hit"] == "" else now["by"]
			now["hit"] = "open" if open or now["hit"] == "open" else "plain"
			sim._face(u, mark.pos)
			u.set_state(u.swing, true)
			u.cooldown = u.interval
			if u.style != "melee":
				sim.events.append({"t": "shoot", "uid": u.uid, "kind": u.style})
			sim._strain(u, CombatSimulator.SWING_WIND * u.interval)
			sim._strike(u, mark, float(table()["plain"]) if not open else _worth(w, mark))
			if open and mark.active() and not mark.boss:
				mark.windup = -1.0
				mark.stagger = maxf(mark.stagger, float(table()["reel"]))
			if open:
				_startle(sim, mark)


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


static func _has(beats: Array, acts: Array) -> bool:
	return beats.any(func(b: Dictionary) -> bool: return acts.has(b["does"]))


## Whoever the target is looking at because of the word, or null.
static func _bait(sim: CombatSimulator, now: Dictionary) -> CombatUnit:
	for uid: int in now["does"]:
		if (now["does"][uid] as Array).any(func(b: Dictionary) -> bool: return b["does"] in ["bait", "hold"] and b["to"] == "target"):
			return sim.unit(uid)
	return null


## What a blow is worth when it came as it did then: most from behind somebody's back, less when they only hold it or strike together.
static func _worth(w: Dictionary, mark: CombatUnit) -> float:
	var best: bool = _has(w["truth"], ["bait"]) and _has(w["truth"], ["round"])
	return float(table()[("boss" if best else "boss_joined") if mark.boss else "open" if best else "joined"])


## Whether this blow comes as it did then. With somebody to look at or to hold it: while it looks at them, and from behind or beside if
## somebody went round then. With blows only: right after somebody else's.
static func _open(sim: CombatSimulator, now: Dictionary, w: Dictionary, u: CombatUnit, mark: CombatUnit) -> bool:
	if not _has(w["truth"], ["bait", "hold"]):
		for uid: int in now["struck"]:
			if uid != u.uid and sim.time - float(now["struck"][uid]) <= float(table()["together"]):
				return true
		return false
	for uid: int in now["does"]:
		if uid != u.uid and mark.target == uid and (now["does"][uid] as Array).any(func(b: Dictionary) -> bool: return b["does"] in ["bait", "hold"] and b["done"]):
			return not _has(w["truth"], ["round"]) or _apart(sim.unit(uid), u, mark)
	return false


## It came off: the others around it did not expect that either, and stand there for a moment. A boss does not. Ours saw it too: whatever
## they were saving, now is the time, as after a flare.
static func _startle(sim: CombatSimulator, mark: CombatUnit) -> void:
	for m: CombatUnit in sim.in_sight():
		if m != mark and not m.boss and m.pos.distance_to(mark.pos) <= float(table()["startle"]):
			m.windup = -1.0
			m.stagger = maxf(m.stagger, float(table()["gape"]))
			_bare(m)
	if mark.active():
		_bare(mark)
	for u: CombatUnit in sim.in_it(0):
		if u.panic <= 0.0 and u.pos.distance_to(mark.pos) <= float(table()["cheer"]):
			u.wind = minf(CombatSimulator.wind_top(u), u.wind + CombatSimulator.FLARE_WIND)
			u.special_cd["act"] = 0.0
			u.special_cd["urged"] = float(table()["urged"])


static func _bare(m: CombatUnit) -> void:
	m.special_cd["gaping"] = float(table()["bare"])
	m.tag = str(table()["bare_tag"])
	m.tag_left = float(table()["bare"])


## What every blow of ours is worth against somebody who has just been startled. 1 without Salin.
static func opening(m: CombatUnit) -> float:
	return 1.0 if float(m.special_cd.get("gaping", 0.0)) <= 0.0 else 1.0 + float(table()["bare_boss" if m.boss else "bare_worth"])


static func _apart(a: CombatUnit, b: CombatUnit, mark: CombatUnit) -> bool:
	return (a.pos - mark.pos).normalized().dot((b.pos - mark.pos).normalized()) <= 0.25


## Out of time: remembers the first who was not where they should have been. Whoever only waits to be looked at is not late.
static func _slowest(sim: CombatSimulator, now: Dictionary, _mark: CombatUnit) -> void:
	for uid: int in now["does"]:
		for b: Dictionary in now["does"][uid]:
			if now["late"] == -1 and not b["done"] and int(b["when"]) == int(now["step"]) and (b["does"] != "bait" or sim.unit(uid).pos.distance_to(b["at"]) > 1.0):
				now["late"] = uid


## A word in which nobody strikes: it came off when everybody did their part, one on each side of it.
static func _all_done(sim: CombatSimulator, now: Dictionary, w: Dictionary, mark: CombatUnit) -> bool:
	if _has(w["truth"], ["strike"]) or not mark.active() or now["wary"] or (now["does"] as Dictionary).size() < (w["roles"] as Array).size():
		return false
	var there: Array[CombatUnit] = []
	for uid: int in now["does"]:
		if (now["does"][uid] as Array).is_empty() or (now["does"][uid] as Array).any(func(b: Dictionary) -> bool: return not b["done"] or b.get("given_up", false)):
			return false
		there.append(sim.unit(uid))
	return not _has(w["truth"], ["round"]) or _apart(there[0], there[-1], mark)


# ------------------------------------------------------------------ the one line afterwards

static func _end(sim: CombatSimulator, f: Dictionary, now: Dictionary, mark: CombatUnit) -> void:
	for uid: int in now["does"]:
		var u: CombatUnit = sim.unit(uid)
		if not (now["does"][uid] as Array).is_empty():
			u.special_cd["covering"] = 0.0
			u.target = -1
	if now["late"] == -1 and float(now["wait"]) <= 0.0 and mark.active():
		_slowest(sim, now, mark)
	var told: Dictionary = _verdict(sim, f, now, mark)
	if now["hit"] == "" and told.get("worked", false):
		_startle(sim, mark)
	f["now"] = {}
	if told["text"] != now["why"]:           # a mistake has been told when they started
		_say(sim, f, told["text"], told["uid"], told.get("worked", false))


static func _say(sim: CombatSimulator, f: Dictionary, text: String, uid: int, worked: bool) -> void:
	f["last"] = text
	sim.events.append({"t": "salin_line", "text": text, "uid": uid, "worked": worked})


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
			return {"text": str(table()["how"][c["how"]]).format({"who": u.label, "what": table()["what"][key]}), "uid": u.uid, "how": c["how"], "name": u.label}
	return {}


## The most telling reason, and only that one.
static func _verdict(sim: CombatSimulator, f: Dictionary, now: Dictionary, mark: CombatUnit) -> Dictionary:
	var w: Dictionary = _word(f, now["id"])
	var bait: CombatUnit = _bait(sim, now)
	var last: CombatUnit = _body(sim, (now["cast"] as Dictionary).values()[-1])
	var names: Dictionary = {"word": w["word"], "who": last.label, "bait": bait.label if bait != null else ""}
	var wrong: Dictionary = _mistake(sim, f, now)
	var all: bool = _all_done(sim, now, w, mark)
	if now["hit"] == "open" or all:
		var by: int = last.uid if all else int(now["by"])
		if not wrong.is_empty():
			return {"text": str(table()["though"][wrong["how"]]).format({"who": wrong["name"]}), "uid": wrong["uid"], "worked": true}
		names["who"] = sim.unit(by).label
		return {"text": _line("worked" if bait != null and _has(w["truth"], ["bait"]) else "as_then", names), "uid": by, "worked": true}
	if not wrong.is_empty():
		return wrong
	for uid: int in now["out"]:
		names["who"] = sim.unit(uid).label
		return {"text": _line(now["out"][uid], names), "uid": uid}
	var key: String = "nothing"
	var who: CombatUnit = last
	if (now["cast"] as Dictionary).size() < (w["roles"] as Array).size():
		key = "alone"
	elif not mark.active() and not now["struck"].has(last.uid):
		key = "down" if mark.dead else "away"
	elif now["wary"] and bait != null:
		key = "wary"
	elif now["late"] != -1:
		who = sim.unit(now["late"])
		key = "tired" if now["slow"].has(who.uid) else "late"
	elif bait != null and mark.active():
		if mark.target != bait.uid:
			key = "looked"
		elif now["hit"] != "":
			key = "seen"
			who = sim.unit(now["by"])
	names["who"] = who.label
	return {"text": _line(key, names), "uid": who.uid}


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass
