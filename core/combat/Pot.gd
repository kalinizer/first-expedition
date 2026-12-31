class_name Pot extends RefCounted
## What goes into the pot at a camp: something that tried to eat them an hour ago. Whoever cooks best tries it. The first time nobody knows how it
## is done, and it can go wrong. What has worked once is known at home and works for every squad after them.
## GameSession.recipes: kind -> {tries, known, by, day}. In a fight they lie in sim.mind["recipes"], and what is cooked in sim.tour["pot"]:
## {kind, cook, good, first, eaten}. Numbers and words: data/mechanics.json, "pot".


static func table() -> Dictionary:
	return Tables.table("mechanics")["pot"]


static func bring(s: GameSession) -> void:
	if not s.recipes.is_empty() and Explore.on(s.raid):
		s.raid.mind["recipes"] = s.recipes.duplicate(true)


## How likely it is to turn out, the way this cook would do it.
static func chance(row: Dictionary, cook: HeroData) -> float:
	if bool(row.get("known", false)):
		return 1.0
	var t: Dictionary = table()
	return clampf(float(t["base"]) + float(t["skill"]) * float(cook.artisan_aptitudes["cooking"]) / 100.0 + float(t["again"]) * int(row.get("tries", 0)), 0.0, 0.95)


## The fire is lit. Something known first, otherwise what there is.
static func put_on(sim: CombatSimulator) -> void:
	if not bool(table()["on"]):
		return
	var known: Dictionary = sim.mind.get("recipes", {})
	var pick: String = ""
	for kind: String in table()["dishes"]:
		if sim.units.any(func(u: CombatUnit) -> bool: return u.team == 1 and u.dead and u.kind == kind) and (pick == "" or bool(known.get(kind, {}).get("known", false)) and not bool(known.get(pick, {}).get("known", false))):
			pick = kind
	if pick == "":
		return
	var cook: CombatUnit = sim.in_it(0)[0]
	for u: CombatUnit in sim.in_it(0):
		if float(u.hero.artisan_aptitudes["cooking"]) > float(cook.hero.artisan_aptitudes["cooking"]):
			cook = u
	var row: Dictionary = known.get(pick, {})
	sim.tour["pot"] = {"kind": pick, "cook": cook.uid, "good": sim.minds.chance(chance(row, cook.hero)), "first": not bool(row.get("known", false)), "eaten": false}


## Halfway through the evening it is done.
static func serve(sim: CombatSimulator) -> void:
	var p: Dictionary = sim.tour.get("pot", {})
	if p.is_empty() or p["eaten"]:
		return
	p["eaten"] = true
	var t: Dictionary = table()
	var dish: Dictionary = t["dishes"][p["kind"]]
	var cook: CombatUnit = sim.unit(int(p["cook"]))
	for u: CombatUnit in sim.in_it(0):
		if Vows.dry(sim, u):
			continue
		if p["good"]:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * float(dish.get("heal", 0.0)))
			u.power *= float(dish.get("power", 1.0))
			u.hero.add_stress(-float(dish.get("calm", 0.0)))
		else:
			u.hp = maxf(u.max_hp * 0.1, u.hp - u.max_hp * float(t["sick"]))
			u.hero.add_stress(float(t["sour"]))
	var said: String = str(dish["name"]) + ". " + str(dish["does"]) if p["good"] else str(t["bad"])
	sim.events.append({"t": "callout", "kind": "look", "uid": cook.uid, "text": "%s: %s" % [cook.label, said]})
	sim.timeline.append({"at": sim.time, "kind": "pot", "hero": cook.hero.hero_id, "name": cook.label, "what": str(dish["name"]) if p["good"] else ""})


static func bring_home(s: GameSession, r: Dictionary) -> void:
	var p: Dictionary = s.raid.tour.get("pot", {})
	if p.is_empty() or not p["eaten"] or not p["first"] or s.raid.outcome == "wipe":
		return
	var cook: CombatUnit = s.raid.unit(int(p["cook"]))
	var row: Dictionary = s.recipes.get_or_add(p["kind"], {"tries": 0, "known": false})
	row["tries"] = int(row["tries"]) + 1
	var line: String = str(table()["learned" if p["good"] else "not_yet"])
	if p["good"]:
		row.merge({"known": true, "by": cook.hero.hero_id, "day": s.clock.day()}, true)
	r["pot"] = line.format({"who": cook.hero.given_name(), "dish": str(table()["dishes"][p["kind"]]["name"]), "beast": str(Tables.table("floors_1_20")["monsters"][p["kind"]]["name"]).to_lower()})
	s.say(r["pot"], "good" if p["good"] else "bad")
