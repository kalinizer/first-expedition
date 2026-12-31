class_name ToldBoss extends RefCounted
## Stage 9: a boss made of what the survivors say. A boss they have beaten stands on its floor again, by day, and every part of it is one
## question about that fight. Where they give the same answer the part is solid. Where they do not it flickers.
## Nobody's answer is thrown for: it follows from what they hold of the fight (Minds, Witness, Accounts, their copy of a word of that day)
## and from their nature. An answer they share may be wrong. It is solid all the same.
## GameSession.salin["told"]: {open: {} or {floor, until, deed, boss}, day: last time one rose, done: {floor: day it was beaten}, sworn: {floor: questions settled by an oath}}
## In a fight sim.mind["salin"]["told"]: {uid, floor, boss, parts, there: [hero ids], out: seconds of each cycle in which the disputed parts are gone, word: when the last
## word was heard}. A part: {id, hit, says: {hero id: answer}, say: the most common one, true: the right one, agree: 0..1, solid, until: held solid till then, rest: no blow can hold it before then, keep: see _spare}
## Parts are those of sim.boss_parts, and "body" for all the rest of it. Words and numbers: data/salin_boss.json.

const BODY: String = "body"
const RIGHTED: Array[String] = ["truth", "confessed", "out"]
const UNTRUE: Array[String] = ["alone", "kept", "stands", "never"]


static func table() -> Dictionary:
	return Tables.table("salin_boss")


static func _mine(s: GameSession) -> Dictionary:
	return s.salin.get_or_add("told", {"open": {}, "day": -999, "done": {}, "sworn": {}})


## The one that stands somewhere, or {}. An echo comes first: on such a day there is none.
static func open(s: GameSession) -> Dictionary:
	return (s.salin.get("told", {}) as Dictionary).get("open", {}) if Salin.on(s, "told") and Echo.open(s).is_empty() else {}


static func at(s: GameSession, floor_num: int, mission: String = "") -> Dictionary:
	return open(s) if mission == "" and int(open(s).get("floor", 0)) == floor_num else {}


# ------------------------------------------------------------------ what they hold of it

## The last time this boss went down, as the mesh wrote it.
static func deed_of(s: GameSession, floor_num: int) -> Dictionary:
	var all: Array = Deeds.all(s)
	for i: int in range(all.size() - 1, -1, -1):
		if all[i]["kind"] == "boss" and int(all[i]["floor"]) == floor_num:
			return all[i]
	return {}


## Everybody at home who was there or was told.
static func tellers(s: GameSession, deed: Dictionary) -> Array[HeroData]:
	return Minds.holders(s, deed)


static func _accounts(s: GameSession, deed: Dictionary) -> Array:
	var out: Array = Accounts.list(s).duplicate()
	if not (s.accounts.get("open", {}) as Dictionary).is_empty():
		out.append(s.accounts["open"])
	return out.filter(func(a: Dictionary) -> bool: return int(a["floor"]) == int(deed["floor"]) and int(a["day"]) == int(deed["day"]))


## Which answer one side of what they hold comes to: 0 is what was, 1 and 2 are the two ways of having it wrong.
static func _from(s: GameSession, deed: Dictionary, id: String, by: String) -> int:
	var m: Dictionary = Minds.of(s, deed, id)
	match by:
		"size":                          # it grows in the telling, and so do the dead of that day
			var n: int = int(m["grown"])
			for d: Dictionary in Deeds.beside(s, deed):
				if d["kind"] == "death":
					n = maxi(n, int(Minds.of(s, d, id).get("grown", 0)))
			return mini(n, 2)
		"side":                          # their copy of a word of that day. Without one: whoever was told it face to face has it mirrored
			var book: Dictionary = Salin.book(s)
			for moment: String in book.get("moments", {}):
				var c: Dictionary = SalinCore.of(book, id, moment)
				if not c.is_empty() and int(book["moments"][moment]["day"]) == int(deed["day"]):
					var kind: String = str((book["versions"][c["version"]]["change"] as Dictionary).get("kind", ""))
					return 0 if kind == "" else 1 if kind in ["side", "role"] else 2
			return 0 if m["saw"] else 1
		"look":                          # who looks at somebody else's glory does not look at the boss, who blames the Master did not look at all
			for d: Dictionary in Deeds.beside(s, deed):
				if d["kind"] == "death" and Minds.of(s, d, id).get("take", "") == "sent":
					return 2
			return 1 if Minds.fair(deed, m) == "false" else 0
		"kept":                          # an account that was never put right, for whoever gave it and whoever was given it
			for a: Dictionary in _accounts(s, deed):
				if (a["state"] if a.has("state") else "open") in UNTRUE + (["open"] as Array[String]) and (a["teller"] == id or a["friend"] == id):
					return 1
	return 0


static func _says(s: GameSession, deed: Dictionary, h: HeroData, q: Dictionary, also_kept: bool) -> int:
	var n: int = 0
	for by: String in (q["by"] as Array) + (["kept"] if also_kept else []):
		n = maxi(n, _from(s, deed, h.hero_id, by))
	if n == 0:
		n = int((q["nature"] as Dictionary).get(Witness._temper(h), 0))
	return n


## The parts of the one on this floor for this squad. The most disputed ones first lose their dispute for everything that was put right.
static func parts_for(s: GameSession, floor_num: int, squad: Array, rows: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var deed: Dictionary = deed_of(s, floor_num)
	if deed.is_empty():
		return out
	var people: Array[HeroData] = tellers(s, deed)
	var shield: bool = rows.any(func(p: Dictionary) -> bool: return p["hit"] == "guard")
	for p: Dictionary in rows + [{"id": BODY, "hit": BODY}]:
		var q: Dictionary = table()["questions"][p["hit"]]
		var says: Dictionary = {}
		for h: HeroData in people:
			says[h.hero_id] = str(q["says"][_says(s, deed, h, q, not shield and p["hit"] == "flank")])
		out.append({"id": p["id"], "hit": p["hit"], "says": says, "true": str(q["says"][0]), "agree": 0.0, "solid": false, "until": -1.0, "rest": -1.0, "keep": -1.0})
	for p: Dictionary in out:
		var all: Dictionary = votes(p["says"], squad)
		p["agree"] = 1.0 if all.is_empty() else float(all.values().max()) / float(all.values().reduce(func(a: float, b: float) -> float: return a + b))
		p["say"] = p["true"] if all.is_empty() else str(all.find_key(all.values().max()))
	var settled: int = int((_mine(s)["sworn"] as Dictionary).get(str(floor_num), 0))
	for a: Dictionary in _accounts(s, deed):
		settled += int(RIGHTED.has(str(a.get("state", "open"))))
	for i: int in settled:
		var worst: Dictionary = _pick(out, false)
		if float(worst["agree"]) >= float(table()["agreed"]):
			break
		for id: String in worst["says"]:
			worst["says"][id] = worst["true"]
		worst["agree"] = 1.0
		worst["say"] = worst["true"]
	for p: Dictionary in out:
		p["solid"] = float(p["agree"]) >= float(table()["agreed"])
	if not out.any(func(p: Dictionary) -> bool: return p["solid"]):
		_pick(out, true)["solid"] = true          # there is always one thing nobody quarrels about any longer
	return out


## The part they agree on most, or least. The first of equals.
static func _pick(parts: Array, most: bool) -> Dictionary:
	var best: Dictionary = parts[0]
	for p: Dictionary in parts:
		if float(p["agree"]) > float(best["agree"]) if most else float(p["agree"]) < float(best["agree"]):
			best = p
	return best


## Answer -> how many give it, somebody in the squad counting for more than somebody at home. Whoever knows nothing of it says nothing.
static func votes(says: Dictionary, squad: Array) -> Dictionary:
	var out_of: Dictionary = {}
	for id: String in says:
		out_of[says[id]] = float(out_of.get(says[id], 0.0)) + (float(table()["weight"]) if squad.has(id) else 1.0)
	return out_of


## An oath about that fight, sworn on what was seen: one question less.
static func sworn(s: GameSession, floor_num: int) -> void:
	if not s.salin.is_empty():
		var all: Dictionary = _mine(s)["sworn"]
		all[str(floor_num)] = int(all.get(str(floor_num), 0)) + 1


# ------------------------------------------------------------------ the days between

static func dawn(s: GameSession) -> void:
	if not Salin.on(s, "told") or s.raid != null:
		return
	var t: Dictionary = table()
	var mine: Dictionary = _mine(s)
	var up: Dictionary = mine["open"]
	if not up.is_empty() and (s.clock.day() >= int(up["until"]) or not Echo.open(s).is_empty()):
		s.say(str(t["gone"]).format(up))
		mine["open"] = {}
		return
	if not (mine["open"] as Dictionary).is_empty() or s.clock.day() < int(t["first_day"]) or s.clock.day() - int(mine["day"]) < int(t["rest"]) or _echo_today(s):
		return
	var able: Array[int] = fit(s)
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "TOLDBOSS", s.clock.day())
	if not able.is_empty() and rng.chance(float(t["chance"])):
		rise(s, rng.pick(able))


## The floors it could stand on today.
static func fit(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for f: int in range(1, s.floors_cleared + 1):
		var deed: Dictionary = deed_of(s, f)
		if not deed.is_empty() and not (_mine(s)["done"] as Dictionary).has(str(f)) and s.clock.day() - int(deed["day"]) >= int(table()["after"]) and tellers(s, deed).size() >= int(table()["people"]):
			out.append(f)
	return out


static func rise(s: GameSession, floor_num: int) -> void:
	var deed: Dictionary = deed_of(s, floor_num)
	_mine(s)["open"] = {"floor": floor_num, "until": s.clock.day() + int(table()["stands"]), "deed": int(deed["id"]), "boss": str(deed["by"])}
	_mine(s)["day"] = s.clock.day()
	s.say(str(table()["rises"]).format(_mine(s)["open"]), "bad")


## Echo.dawn comes after this one, and nobody should meet both on one morning. The same questions it asks itself, on its own stream.
static func _echo_today(s: GameSession) -> bool:
	if not Echo.open(s).is_empty():
		return true
	var t: Dictionary = Echo.table()
	if not bool(t["on"]) or s.clock.day() - int(s.echoes.get("day", -999)) < int(t["rest"]):
		return false
	for f: String in s.echoes.get("won", {}):
		if s.clock.day() - int(s.echoes["won"][f]["day"]) >= int(t["after"]) and int((s.echoes.get("met", {}) as Dictionary).get(f, -1)) != Echo.stretch(s) and int(f) <= s.floors_cleared:
			return DeterministicStream.derive(s.root, "ECHO", s.clock.day()).chance(float(t["chance"]))
	return false


# ------------------------------------------------------------------ what is said about it

static func _asks(parts: Array) -> String:
	var all: PackedStringArray = []
	for p: Dictionary in parts:
		all.append(str(table()["questions"][p["hit"]]["ask"]).format({"part": str(p.get("name", ""))}))
	return ", or ".join(all)


static func _named(parts: Array, rows: Array) -> Array:
	return parts.map(func(p: Dictionary) -> Dictionary:
		for row: Dictionary in rows:
			if row["id"] == p["id"]:
				return p.merged({"name": str(row["name"]).to_lower()})
		return p)


## The signs at the door for this squad, in the shape of Echo.signs: [icon, sentence, "bad" | "good" | ""].
static func signs(s: GameSession, floor_num: int, squad: Array, mission: String = "") -> Array[Array]:
	var out: Array[Array] = []
	var up: Dictionary = at(s, floor_num, mission)
	if up.is_empty():
		return out
	var t: Dictionary = table()["signs"]
	var rows: Array = _rows(floor_num)
	var parts: Array = _named(parts_for(s, floor_num, squad, rows), rows)
	var solid: Array = parts.filter(func(p: Dictionary) -> bool: return p["solid"])
	var split: Array = parts.filter(func(p: Dictionary) -> bool: return not p["solid"])
	out.append(["crown", str(t["stands"]).format(up), ""])
	out.append(["star", str(t["solid"]).format({"asks": _asks(solid)}), "good"])
	if not split.is_empty():
		out.append(["eye", str(t["split"]).format({"asks": _asks(split)}), "bad"])
		var there: Array = _there(s, floor_num)
		for id: String in squad:
			if there.has(id) and split.any(func(p: Dictionary) -> bool: return (p["says"] as Dictionary).get(id, "") == p["true"]):
				out.append(["person", str(t["right"]).format({"who": s.hero(id).given_name()}), "good"])
				break
	out.append(["star", str(t["prize"]).format(prize(floor_num)), "good"])
	return out


static func _there(s: GameSession, floor_num: int) -> Array:
	var deed: Dictionary = deed_of(s, floor_num)
	return tellers(s, deed).filter(func(h: HeroData) -> bool: return bool(Minds.of(s, deed, h.hero_id)["saw"])).map(func(h: HeroData) -> String: return h.hero_id)


## The parts of whoever is the boss of this floor.
static func _rows(floor_num: int) -> Array:
	for wave: Dictionary in Tables.table("floors_1_20")["floors"][str(floor_num)]["waves"]:
		for squad: Array in wave.get("any", [wave.get("spawn", [])]):
			for one: Array in squad:
				if not (MonsterFactory.row(one[0]).get("parts", []) as Array).is_empty():
					return MonsterFactory.row(one[0])["parts"]
	return []


# ------------------------------------------------------------------ in the fight

static func of(sim: CombatSimulator) -> Dictionary:
	return (sim.mind.get("salin", {}) as Dictionary).get("told", {})


static func lay(s: GameSession) -> void:
	var sim: CombatSimulator = s.raid
	var up: Dictionary = at(s, sim.bp.floor_number, sim.bp.mission)
	var boss: CombatUnit = sim.the_boss()
	if up.is_empty() or boss == null or not sim.bp.patrol or Echo.on(sim):
		return
	var squad: Array = sim.in_it(0).map(func(u: CombatUnit) -> String: return u.hero.hero_id)
	var parts: Array[Dictionary] = parts_for(s, sim.bp.floor_number, squad, sim.boss_parts)
	if parts.is_empty():
		return
	var told: Dictionary = {"uid": boss.uid, "floor": sim.bp.floor_number, "boss": up["boss"], "parts": parts, "there": _there(s, sim.bp.floor_number), "out": 0.0, "word": -1.0}
	sim.mind["salin"]["told"] = told
	boss.max_hp *= float(table()["hp"])
	boss.power *= float(table()["power"])
	for p: Dictionary in parts:
		if p["solid"] and float(p["agree"]) >= float(table()["agreed"]):
			_does(sim, boss, p)
	boss.hp = boss.max_hp
	boss.label = str(table()["name"]).format({"boss": sim.bp.boss_title})
	_count(told)
	var split: Array = _named(parts.filter(func(p: Dictionary) -> bool: return not p["solid"]), sim.boss_parts)
	var says: String = str(table()["one"]) if split.is_empty() else str(table()["split"]).format({"asks": _asks(split)})
	sim.events.append({"t": "callout", "kind": "look", "uid": sim.in_it(0)[0].uid, "text": says})


## What they all say it was, it is.
static func _does(sim: CombatSimulator, boss: CombatUnit, p: Dictionary) -> void:
	var q: Dictionary = table()["questions"][p["hit"]]
	var does: Dictionary = q["does"][(q["says"] as Array).find(p["say"])]
	boss.power *= float(does.get("power", 1.0))
	boss.max_hp *= float(does.get("max_hp", 1.0))
	for b: Dictionary in sim.boss_parts:
		if b["id"] == p["id"]:
			b["hp"] = float(b["hp"]) * float(does.get("hp", 1.0))
			b["max_hp"] = b["hp"]
			if b["hit"] == "guard":
				boss.guard = b["hp"]
				boss.guard_max = b["hp"]


## How long the disputed parts are gone in each cycle, by how much is disputed.
static func _count(told: Dictionary) -> void:
	var much: float = 0.0
	for p: Dictionary in told["parts"]:
		if not p["solid"]:
			much += (1.0 - float(p["agree"])) / (told["parts"] as Array).size()
	told["out"] = float(table()["cycle"]) * minf(float(table()["most"]), much * float(table()["dispute"]))


static func solid(sim: CombatSimulator, p: Dictionary) -> bool:
	return p["solid"] or sim.time < float(p["until"])


## The disputed parts are gone just now: the last seconds of each cycle, so every fight starts with them there.
static func out(sim: CombatSimulator) -> bool:
	var told: Dictionary = of(sim)
	return not told.is_empty() and float(told["out"]) > 0.0 and fposmod(sim.time, float(table()["cycle"])) >= float(table()["cycle"]) - float(told["out"])


static func _part(told: Dictionary, id: String) -> Dictionary:
	for p: Dictionary in told["parts"]:
		if p["id"] == id:
			return p
	return {}


static func broken(sim: CombatSimulator, id: String) -> bool:
	return bool(CombatRules.part(sim, id).get("broken", false))


## The part a blow of u lands on. Being sent at one that is not there means striking at nothing. Else it is what the blow reaches from
## where they stand, as in CombatSimulator._hit_part, and the body when that is no part or a broken one.
static func lands_on(sim: CombatSimulator, u: CombatUnit, boss: CombatUnit) -> Dictionary:
	var told: Dictionary = of(sim)
	if u.aim_part != "" and not _part(told, u.aim_part).is_empty() and not broken(sim, u.aim_part) and not solid(sim, _part(told, u.aim_part)):
		return _part(told, u.aim_part)
	var where: String = "shots" if u.style != "melee" else "flank" if boss.facing.dot((u.pos - boss.pos).normalized()) < 0.55 else "guard"
	for b: Dictionary in sim.boss_parts:
		if b["hit"] == where and not b["broken"]:
			return _part(told, b["id"])
	return _part(told, BODY)


static func _hold(sim: CombatSimulator, p: Dictionary, seconds: float) -> void:
	p["until"] = sim.time + seconds
	p["rest"] = float(p["until"]) + float(table()["rest_part"])
	sim.events.append({"t": "told_solid", "part": p["id"]})


## True when a blow of ours goes through it. Asked once for every blow, before it does anything.
static func misses(sim: CombatSimulator, u: CombatUnit, t: CombatUnit) -> bool:
	var told: Dictionary = of(sim)
	if told.is_empty() or t.uid != int(told["uid"]) or u.hero == null:
		return false
	var p: Dictionary = lands_on(sim, u, t)
	if solid(sim, p):
		return false
	if sim.time >= float(p["rest"]) and (told["there"] as Array).has(u.hero.hero_id) and (p["says"] as Dictionary).get(u.hero.hero_id, "") == p["true"]:
		_hold(sim, p, float(table()["hold"]))
		return false
	if out(sim) or u.aim_part == p["id"]:
		sim.events.append({"t": "told_miss", "uid": t.uid, "by": u.uid, "part": p["id"]})
		return true
	_spare(sim, t, p)
	return false


## A blow that lands while the part is disputed hits the boss, not the part: the part is put out of reach until the next tick gives it back.
static func _spare(sim: CombatSimulator, boss: CombatUnit, p: Dictionary) -> void:
	if p["id"] == BODY or float(p["keep"]) >= 0.0:
		return
	if p["hit"] == "guard":
		p["keep"] = boss.guard
		boss.guard = 0.0
		return
	var b: Dictionary = CombatRules.part(sim, p["id"])
	p["keep"] = float(b["hp"])
	b["hp"] = float(b["hp"]) + boss.max_hp * 10.0


static func _give_back(sim: CombatSimulator, boss: CombatUnit, told: Dictionary) -> void:
	for p: Dictionary in told["parts"]:
		if float(p["keep"]) < 0.0:
			continue
		if p["hit"] == "guard":
			boss.guard = p["keep"]
		CombatRules.part(sim, p["id"])["hp"] = p["keep"]
		p["keep"] = -1.0


static func tick(sim: CombatSimulator, dt: float) -> void:
	var told: Dictionary = of(sim)
	if told.is_empty():
		return
	var boss: CombatUnit = sim.unit(int(told["uid"]))
	if boss == null or not boss.active():
		return
	_give_back(sim, boss, told)
	_listen(sim, told)
	if not (told["parts"] as Array).any(func(p: Dictionary) -> bool: return p["solid"] and not broken(sim, p["id"])):
		var left: Array = (told["parts"] as Array).filter(func(p: Dictionary) -> bool: return not p["solid"])
		var next: Dictionary = _pick(left, true)          # they all saw the last one break. That settles another
		next["solid"] = true
		_count(told)
		sim.events.append({"t": "told_solid", "part": next["id"]})
	if boss.windup >= 0.0 and boss.windup - dt < 0.0 and boss.block_id < 0 and out(sim) and fposmod(sim.time, float(table()["cycle"])) >= float(table()["cycle"]) - float(told["out"]) * float(table()["whiff"]):
		boss.windup = -1.0                                 # what is not there does not hit either
		sim.events.append({"t": "told_miss", "uid": boss.uid, "by": boss.uid, "part": ""})


## A word of ours: one part holds that somebody of those who follow it saw, and has right.
static func _listen(sim: CombatSimulator, told: Dictionary) -> void:
	var now: Dictionary = ((sim.mind["salin"] as Dictionary).get("fight", {}) as Dictionary).get("now", {})
	if now.is_empty() or float(now.get("since", 0.0)) == float(told["word"]):
		return
	told["word"] = float(now.get("since", 0.0))
	if bool(now.get("bluff", false)):
		return
	for role: String in now.get("cast", {}):
		var id: String = str(now["cast"][role])
		for p: Dictionary in told["parts"]:
			if (told["there"] as Array).has(id) and not solid(sim, p) and not broken(sim, p["id"]) and (p["says"] as Dictionary).get(id, "") == p["true"]:
				_hold(sim, p, float(table()["word"]))
				return


# ------------------------------------------------------------------ what becomes of it

static func prize(floor_num: int) -> Dictionary:
	var first: Dictionary = Tables.table("floors_1_20")["floors"][str(floor_num)]["reward"]
	var out_of: Dictionary = {}
	for k: String in table()["prize"]:
		out_of[k] = maxi(1, roundi(float(first[k]) * float(table()["prize"][k])))
	return out_of


## Beaten, it is told one way from now on, and there is nothing left for it to be made of. It pays once for each boss.
static func after(s: GameSession, r: Dictionary) -> void:
	var told: Dictionary = of(s.raid)
	if told.is_empty() or r["outcome"] != "clear" or (r["survivors"] as Array).is_empty():
		return
	var won: Dictionary = prize(int(told["floor"]))
	for k: String in won:
		s.citadel.set(k, int(s.citadel.get(k)) + int(won[k]))
	_mine(s)["done"][str(int(told["floor"]))] = s.clock.day()
	_mine(s)["open"] = {}
	r["told"] = {"title": str(table()["title"]), "text": str(table()["won"]).format({"boss": told["boss"]}), "prize": won}
	s.say(r["told"]["text"], "good")
