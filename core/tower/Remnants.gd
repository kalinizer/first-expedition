class_name Remnants extends RefCounted
## The history of a world on the floors of the Tower: which town a floor was, what happened there, who still holds it and how that
## changes the fight. Called by TowerGenerator.blueprint with what the account has done to it so far, see Lore.mood.
## bp.lore: {event, holder, role, person, twist, props, does, known, store}


static func place(root: int, floor_num: int) -> Dictionary:
	return (Annals.of(root)["floors"] as Dictionary).get(floor_num, {})


## Of the bands a floor could have, the one that looks most like whoever holds it. All of them were weighed when the floor was made.
static func band(bands: Array, root: int, floor_num: int, drawn: Array, mood: Dictionary = {}) -> Array:
	var at: Dictionary = place(root, floor_num)
	if at.is_empty():
		return drawn
	var likes: Array = Annals.table()["kinds"][Annals.of(root)["sides"][mood.get("holder", at["holder"])]["kind"]]["likes"]
	var best: Array = drawn
	var most: float = -1.0
	for b: Array in bands:
		var all: int = 0
		var mine: int = 0
		for pair: Array in b:
			all += int(pair[1])
			mine += int(pair[1]) * int(likes.has(pair[0]))
		var share: float = float(mine) / maxi(1, all) + (0.01 if b == drawn else 0.0)
		if share > most:
			most = share
			best = b
	return best


static func tell(b: FloorBlueprint, root: int, mood: Dictionary, difficulty: String) -> void:
	var at: Dictionary = place(root, b.floor_number)
	if at.is_empty():
		return
	at = at.merged({"holder": mood.get("holder", at["holder"])}, true)       # it may have changed hands since, see Moves
	var a: Dictionary = Annals.of(root)
	var e: Dictionary = a["events"][at["event"]]
	var side: Dictionary = a["sides"][at["holder"]]
	var rng: DeterministicStream = DeterministicStream.derive(root, "ANNALS", 2000 + b.floor_number)
	b.lore = at.merged({"props": e["props"], "twist": e["twist"], "known": bool(mood.get("known", false))})
	var made: bool = (a["facts"] as Array).has("made:" + str(at["holder"])) or e["twist"] == "made"
	for w: Dictionary in b.enemy_squad_definitions:
		for u: Dictionary in w["units"]:
			if u.has("elite") and not str(u["elite"]).begins_with("mark_"):
				u["elite"] = "made_" + str(a["use"]) if made and rng.chance(0.5) else "side_" + str(side["kind"])
	if b.mission_mode == "Boss":
		_boss(b, a, at, rng, difficulty)
	elif b.mission_mode == "Annihilation" and b.mission == "":
		_twist(b, a, e, rng)
	if b.mission == "" and not b.enemy_squad_definitions.is_empty():       # how they feel about you counts on every kind of floor
		if mood.get("hostile", false):
			_more(b, "side_" + str(side["kind"]), rng)
		elif mood.get("friendly", false):
			_fewer(b.enemy_squad_definitions[-1])
	b.lore["mood"] = "hostile" if mood.get("hostile", false) else "friendly" if mood.get("friendly", false) else ""


static func _plain(w: Dictionary) -> Array:
	return (w["units"] as Array).filter(func(u: Dictionary) -> bool: return not u.has("elite") and str(u["kind"]) != "egg" and not bool(MonsterFactory.row(u["kind"]).get("boss", false)))


static func _fewer(w: Dictionary) -> void:
	if (w["units"] as Array).size() > 1 and not _plain(w).is_empty():
		(w["units"] as Array).erase(_plain(w)[-1])


## One more in the last band, and that one is somebody. A mark alone was measured to change nothing.
static func _more(b: FloorBlueprint, mark: String, rng: DeterministicStream) -> void:
	for w: Dictionary in b.enemy_squad_definitions.slice(-1):
		var like: Array = _plain(w)
		if like.is_empty():
			continue
		var one: Dictionary = rng.pick(like)
		var u: Dictionary = {"kind": one["kind"], "at": ((one["at"] as Vector2) + Vector2(0.9, -0.9)).clamp(Vector2(1, 1), b.size - Vector2(1, 1))}
		if mark != "":
			u["elite"] = mark
			mark = ""
		(w["units"] as Array).append(u)


## One of them becomes somebody. With instead another one stays away for it.
static func _raise(b: FloorBlueprint, mark: String, rng: DeterministicStream, instead: bool) -> void:
	var fit: Array = b.enemy_squad_definitions.filter(func(w: Dictionary) -> bool: return _plain(w).size() >= (2 if instead else 1))
	if fit.is_empty():
		return
	var w: Dictionary = rng.pick(fit)
	(rng.pick(_plain(w)) as Dictionary)["elite"] = mark
	if instead:
		_fewer(w)


static func _twist(b: FloorBlueprint, a: Dictionary, e: Dictionary, rng: DeterministicStream) -> void:
	var waves: Array = b.enemy_squad_definitions
	match str(e["twist"]):
		"quarrel":                   # they have been at each other: one more of them, and all of them hurt
			var w: Dictionary = waves[-1]
			var some: Array = _plain(w)
			if some.size() >= 2:
				for u: Dictionary in some:
					u["worn"] = 0.72
				(w["units"] as Array).append({"kind": some[0]["kind"], "at": ((some[0]["at"] as Vector2) + Vector2(0.8, 1.0)).clamp(Vector2(1, 1), b.size - Vector2(1, 1)), "worn": 0.72})
			else:
				b.lore["twist"] = ""
		"behind":                    # one band comes the way they came themselves, and is one short for it
			var fit: Array = range(1, waves.size()).filter(func(i: int) -> bool: return not bool(waves[i]["ambush"]) and waves[i]["side"] in ["front", "far"] and waves[i]["units"].size() >= 2)
			if fit.is_empty():
				b.lore["twist"] = ""
				return
			var w: Dictionary = waves[rng.pick(fit)]
			_fewer(w)
			w["side"] = "behind"
			for u: Dictionary in w["units"]:
				u["at"] = Vector2(maxf(float(w["at_x"]) - 9.0 - rng.range_f(0.0, 1.5), 1.0), (u["at"] as Vector2).y)
		"wall":
			if b.barricades.is_empty() and b.barricade_hp <= 0.0:
				b.barricade_hp = 90.0
				b.barricades.append(Vector2(6.0, b.size.y / 2.0))
		"store":
			b.lore["store"] = true
		"made":
			if not waves.any(func(w: Dictionary) -> bool: return (w["units"] as Array).any(func(u: Dictionary) -> bool: return str(u.get("elite", "")).begins_with("made_"))):
				_raise(b, "made_" + str(a["use"]), rng, true)


## Who it was before the Tower gave them another body. What they did in life is a little of what they do now.
static func _boss(b: FloorBlueprint, a: Dictionary, at: Dictionary, rng: DeterministicStream, difficulty: String) -> void:
	var who: Dictionary = a["people"][at["person"]]
	b.boss_title = "%s, %s" % [who["name"], who["role"]] if who["role"] != "" else "%s of %s" % [who["name"], who["town"]]
	var mark: Dictionary = Annals.table()["kinds"][a["sides"][who["side"]]["kind"]]["mark"]
	var does: Dictionary = {}
	for k: String in (mark.get("does", {}) as Dictionary):
		if k in ["dread", "last", "first", "drink"]:
			does[k] = lerpf(1.0, float(mark["does"][k]), 0.5) if k in ["last", "first"] else float(mark["does"][k]) * 0.4
	b.lore["does"] = does
	if difficulty != "Standard":
		b.boss_affix = Tables.table("floors_1_20")["hardcore_affixes"][{"crown": 0, "watch": 0, "guild": 0, "growers": 0, "diggers": 0, "temple": 2, "scholars": 2, "healers": 2}.get(a["sides"][who["side"]]["kind"], 1)]
	rng.randf01()
