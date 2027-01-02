class_name Wild extends RefCounted
## What goes on on a floor while nobody of yours is there. Its folk and its beasts eat what grows there; they get more or fewer, the beasts
## hunt the folk, and whoever has nothing to eat or no room goes to the next floor of the same land. Whom your people kill is missing
## afterwards, until others move in. The weather changes every few days and decides what grows. And what your people did to the land stays:
## a wall that came down is down. Once a day, a few sums for each floor, nobody is simulated one by one. Numbers and words: data/wild.json.
##
##   GameSession.wild  {day, floors: {"4": {folk, beasts, food, hit: day of the last visit that cost them, from, why, came: day,
##                     used: [{i, kind, day}], after: {what, day}}}}
## It goes into a fight as mood["wild"] (add, drop, weather, hungry), which is kept with the fight: a running one stays as it began.


static func table() -> Dictionary:
	return Tables.table("wild")


static func rule(key: String) -> float:
	return float(table()["rules"][key])


static func _land(floor_num: int) -> Dictionary:
	return table()["lands"].get(Lands.of(floor_num)["name"], {})


static func floors(s: GameSession) -> Dictionary:
	return s.wild.get("floors", {})


## As it stands today. A floor nobody has won yet is as it was made.
static func of(s: GameSession, floor_num: int) -> Dictionary:
	return floors(s).get(str(floor_num), {"folk": 1.0, "beasts": 0.5, "food": 0.8})


static func _row(s: GameSession, floor_num: int) -> Dictionary:
	return s.wild.get_or_add("floors", {}).get_or_add(str(floor_num), {"folk": 1.0, "beasts": 0.5, "food": 0.8})


# ------------------------------------------------------------------ weather

## The same for a whole land, and for a few days at a time.
static func weather(s: GameSession, floor_num: int, day: int = -1) -> String:
	if SideDoors.is_door(floor_num) or _land(floor_num).is_empty() or (_land(floor_num)["weather"] as Dictionary).is_empty():
		return "clear"
	day = s.clock.day() if day < 0 else day
	var odds: Dictionary = _land(floor_num)["weather"]
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "WEATHER", day / int(rule("spell")) * 64 + int((Lands.of(floor_num)["floors"] as Array)[0]))
	var sum: float = 0.0
	for k: String in odds:
		sum += float(odds[k])
	var at: float = rng.range_f(0.0, sum)
	for k: String in odds:
		at -= float(odds[k])
		if at <= 0.0:
			return k
	return "clear"


## Good years and bad ones, for each floor its own: how much grows there, around 1.
static func year(s: GameSession, floor_num: int, day: int) -> float:
	var own: float = float(absi(hash("%d:%d" % [s.root, floor_num])) % 1000) / 1000.0
	return 1.0 + rule("swing") * sin(TAU * (float(day) / (rule("year") * (0.8 + 0.4 * own)) + own))


# ------------------------------------------------------------------ every dawn

static func dawn(s: GameSession) -> void:
	var top: int = mini(s.floors_cleared, 30)
	var day: int = s.clock.day()
	var last: int = int(s.wild.get("day", day - 1))
	s.wild["day"] = day
	for d: int in range(maxi(last, day - int(rule("catch_up"))) + 1, day + 1):
		_a_day(s, top, d)


static func _a_day(s: GameSession, top: int, day: int) -> void:
	for f: int in range(1, top + 1):
		var r: Dictionary = _row(s, f)
		var land: Dictionary = _land(f)
		var folk: float = r["folk"]
		var beasts: float = r["beasts"]
		var food: float = float(r["food"]) + float(land["yield"]) * year(s, f, day) * float(table()["weather"][weather(s, f, day)]["food"])
		var need: float = folk * rule("eats") + beasts * rule("beast_eats")
		if food >= need:
			food -= need
			folk += rule("grow") * folk * (1.0 - folk / rule("most"))
			beasts += rule("grow") * beasts * (1.0 - beasts / rule("most"))
		else:
			food = 0.0
			folk -= rule("starve") * folk
			beasts -= rule("starve") * beasts
		var eaten: float = rule("hunt") * beasts * folk
		r["folk"] = clampf(folk - eaten, rule("least"), rule("most"))
		r["beasts"] = clampf(beasts + eaten * rule("feeds") - rule("hunt") * 0.5 * beasts * beasts, rule("least"), rule("most"))
		r["food"] = minf(food, rule("larder"))
		if day - int((r.get("after", {}) as Dictionary).get("day", day)) > int(_after(r).get("days", 0)):
			r.erase("after")
		for u: Dictionary in (r.get("used", []) as Array).duplicate():
			var mend: int = int(table()["mend"][u["kind"]])
			if mend > 0 and day - int(u["day"]) >= mend:
				(r["used"] as Array).erase(u)
	var going: Array = []                    # first everybody makes up their mind, then they go
	for f: int in range(1, top + 1):
		var r: Dictionary = of(s, f)
		var best: int = 0
		var most: float = rule("better")
		for n: int in [f - 1, f + 1]:
			if n >= 1 and n <= top and Lands.of(n)["name"] == Lands.of(f)["name"] and _good(of(s, n)) - _good(r) > most:
				most = _good(of(s, n)) - _good(r)
				best = n
		if best > 0:
			going.append([f, best])
	for g: Array in going:
		var a: Dictionary = _row(s, g[0])
		var b: Dictionary = _row(s, g[1])
		var n: float = minf(float(a["folk"]) * rule("move"), rule("most") - float(b["folk"]))
		if n <= 0.0:
			continue
		a["folk"] = maxf(rule("least"), float(a["folk"]) - n)
		b["folk"] = float(b["folk"]) + n
		b["from"] = g[0]
		b["why"] = "why_food" if float(a["food"]) <= rule("hungry") else "why_room"
		b["came"] = day


## How good it is to live there: food, and room.
static func _good(r: Dictionary) -> float:
	return minf(1.0, float(r["food"])) + (1.0 - float(r["folk"])) - 0.3 * float(r["beasts"])


# ------------------------------------------------------------------ into a fight

## What a floor is like today: Lore.mood, and what lives there.
static func mood(s: GameSession, floor_num: int, mission: String = "") -> Dictionary:
	var out: Dictionary = Lore.mood(s, floor_num, mission)
	var left: Dictionary = Trodden.mood(s, floor_num, mission)
	if not left.is_empty():
		out = out.duplicate()
		out["trodden"] = left
	if mission != "" or SideDoors.is_door(floor_num) or _land(floor_num).is_empty():
		return out
	var w: Dictionary = {}
	if weather(s, floor_num) != "clear":
		w["weather"] = weather(s, floor_num)
	if floor_num <= s.floors_cleared and floors(s).has(str(floor_num)):
		var r: Dictionary = of(s, floor_num)
		w["folk"] = snappedf(r["folk"], 0.05)
		w["beasts"] = snappedf(r["beasts"], 0.05)
	if not w.is_empty():
		out = out.duplicate()
		out["wild"] = w
	return out


## Called by TowerGenerator once everybody has a place. Its own stream: the rest stays as it was.
static func apply(b: FloorBlueprint, root: int, w: Dictionary) -> void:
	if w.has("weather"):
		var row: Dictionary = table()["weather"][w["weather"]]
		b.air = b.air.duplicate()
		for k: String in ["breath", "pace", "shots"]:
			if row.has(k):
				b.air[k] = float(b.air.get(k, 1.0)) * float(row[k])
		b.weather = w["weather"]
	if not w.has("folk") or not b.patrol or b.mission_mode == "Boss":
		return
	var rng: DeterministicStream = DeterministicStream.derive(root, "WEATHER", 1000000 + b.floor_number)
	var beast: String = _land(b.floor_number)["beast"]
	var all: Array = []                      # [wave, unit] that can go or be joined: nobody with a name, no eggs
	for wave: Dictionary in b.enemy_squad_definitions:
		for u: Dictionary in wave["units"]:
			if not u.has("elite") and u["kind"] != "egg" and u["kind"] != beast:
				all.append([wave, u])
	var change: int = roundi(all.size() * clampf(float(w["folk"]) - 1.0, -rule("fewer"), rule("more")))
	while change < 0 and not all.is_empty():
		var i: int = rng.range_i(0, all.size() - 1)
		var one: Array = all.pop_at(i)
		if (one[0]["units"] as Array).size() > 1:      # somebody is always there
			(one[0]["units"] as Array).erase(one[1])
			change += 1
	for i: int in maxi(0, change):
		var one: Array = all[rng.range_i(0, all.size() - 1)] if not all.is_empty() else []
		if not one.is_empty():
			_join(b, one[0], one[1]["kind"], rng)
	if float(w["beasts"]) > 1.0 and not all.is_empty():
		for i: int in 1 + int(float(w["beasts"]) > 1.3):
			var one: Array = all[rng.range_i(0, all.size() - 1)]
			_join(b, one[0], beast, rng)


static func _join(b: FloorBlueprint, wave: Dictionary, kind: String, rng: DeterministicStream) -> void:
	if b.land == null:
		(wave["units"] as Array).append({"kind": kind, "at": TowerGenerator._place(b, wave["side"], kind, rng, wave["at_x"])})
		return
	var beside: Vector2 = wave["units"][0]["at"]
	(wave["units"] as Array).append({"kind": kind, "at": b.land.beside(beside + Vector2.from_angle(rng.range_f(0.0, TAU)) * rng.range_f(0.9, 1.8), beside)})


static func wet(sim: CombatSimulator) -> bool:
	return bool((table()["weather"].get(sim.bp.weather, {}) as Dictionary).get("wet", false))


## Places in the land that are already used up, see Ground.lay.
static func lay(s: GameSession) -> void:
	var all: Array = Ground.places(s.raid)
	for u: Dictionary in of(s, s.raid.bp.floor_number).get("used", []):
		if int(u["i"]) < all.size() and all[int(u["i"])]["kind"] == u["kind"]:
			all[int(u["i"])]["done"] = true
			all[int(u["i"])]["old"] = true


## How much more likely somebody digs up what was buried there.
static func dig(s: GameSession, floor_num: int) -> float:
	return 3.0 if floors(s).has(str(floor_num)) and float(of(s, floor_num)["food"]) <= rule("hungry") else 1.0


# ------------------------------------------------------------------ out of a fight

static func after(s: GameSession, r: Dictionary) -> void:
	var f: int = int(r["floor"])
	if SideDoors.is_door(f) or f > 30 or s.raid.bp.mission != "" or _land(f).is_empty():
		return
	var row: Dictionary = _row(s, f)
	var beast: String = _land(f)["beast"]
	var there: Array[int] = [0, 0]
	var fell: Array[int] = [0, 0]
	for u: CombatUnit in s.raid.units:
		if u.team == 1 and u.kind != "egg":
			var k: int = int(u.kind == beast)
			there[k] += 1
			fell[k] += int(u.dead and not u.gone)
	var all_told: Array[int] = [0, 0]        # those your people never met count too
	for w: Dictionary in s.raid.bp.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			all_told[int(u["kind"] == beast)] += int(u["kind"] != "egg")
	for k: int in 2:
		there[k] = maxi(there[k], all_told[k])
		if there[k] > 0 and fell[k] > 0:
			var key: String = ["folk", "beasts"][k]
			row[key] = maxf(rule("least"), float(row[key]) * (1.0 - rule("killed") * fell[k] / there[k]))
	if fell[0] > 0:
		row["hit"] = s.clock.day()
	var all: Array = Ground.places(s.raid)
	for i: int in all.size():
		if all[i]["done"] and not all[i].get("old", false):
			row["used"] = (row.get("used", []) as Array).filter(func(u: Dictionary) -> bool: return int(u["i"]) != i) + [{"i": i, "kind": all[i]["kind"], "day": s.clock.day()}]
	if r["outcome"] == "clear" and int(_after(row).get("food", 0)) > 0 and s.clock.day() > int(row["after"]["day"]):
		var n: int = int(_after(row)["food"])
		s.citadel.rations += n
		s.say(str(_after(row)["home"]).format({"n": n}), "good")
	var q: Dictionary = Surprise.of(s.raid)
	if not q.is_empty() and q["state"] == "done" and r["outcome"] != "wipe" and (table()["after"] as Dictionary).has("%s %d" % [q["kind"], int(q["pick"])]):
		row["after"] = {"what": "%s %d" % [q["kind"], int(q["pick"])], "day": s.clock.day()}


static func _after(r: Dictionary) -> Dictionary:
	return table()["after"].get((r.get("after", {}) as Dictionary).get("what", ""), {})


# ------------------------------------------------------------------ to be read at the door

## [[text, how: "" | "bad" | "good"]]
static func lines(s: GameSession, floor_num: int, mission: String = "") -> Array:
	var out: Array = []
	if mission != "" or SideDoors.is_door(floor_num) or _land(floor_num).is_empty():
		return out
	var sky: Dictionary = table()["weather"][weather(s, floor_num)]
	if sky.has("text"):
		out.append(["%s. %s" % [sky["name"], sky["text"]], ""])
	if floor_num > s.floors_cleared or not floors(s).has(str(floor_num)):
		return out
	var t: Dictionary = table()["text"]
	var r: Dictionary = of(s, floor_num)
	if not _after(r).is_empty():
		out.append([_after(r)["line"], "good" if int(_after(r)["food"]) > 0 else ""])
	if float(r["beasts"]) > 1.0:
		out.append([str(t["beasts"]).format({"pack": _land(floor_num)["pack"]}), "bad"])
	if float(r["folk"]) < rule("few"):
		var ago: int = s.clock.day() - int(r.get("hit", -100))
		out.append([str(t["few_you"]).format({"days": t["today"] if ago <= 0 else t["yesterday"] if ago == 1 else str(t["ago"]).format({"n": ago})}) if ago < 15 else t["few"], "good"])
	elif float(r["folk"]) > rule("many"):
		out.append([str(t["came"]).format({"from": int(r["from"]), "why": t[r["why"]]}) if s.clock.day() - int(r.get("came", -100)) < 10 else t["many"], "bad"])
	if float(r["food"]) <= rule("hungry"):
		out.append([t["hungry"], ""])
	if (r.get("used", []) as Array).any(func(u: Dictionary) -> bool: return u["kind"] == "wall"):
		out.append([t["used"], ""])
	return out
