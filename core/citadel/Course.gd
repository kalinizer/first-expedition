class_name Course extends RefCounted
## The island can be moved. It drifts over one of the lands of the world for as long as you like, and that land notices: more of those who
## are called come from there, whoever was born there sleeps better, and when a town under it goes out, somebody may still get up the ladder.
## Getting there takes days, gold and bread. Only in accounts whose people share one world. Numbers and words: data/course.json.
##   GameSession.course   {over: number of a land or -1, to: the same, day: arrival}


static func table() -> Dictionary:
	return Tables.table("course")


static func over(s: GameSession) -> int:
	return int(s.course.get("over", -1))


static func going(s: GameSession) -> int:
	return int(s.course.get("to", -1))


static func _lands(s: GameSession) -> Array:
	return s.world.get("lands", []) if s.one_world else []


static func _up(s: GameSession, land: int) -> Array[DimensionData]:
	var out: Array[DimensionData] = []
	if land >= 0 and land < _lands(s).size():
		for d: DimensionData in _lands(s)[land]["towns"]:
			if not s.collapsed.has(d.dimension_id):
				out.append(d)
	return out


static func _name(s: GameSession, land: int) -> String:
	return "the " + str(_lands(s)[land]["name"])


static func days(s: GameSession, land: int) -> int:
	return int(table()["rules"]["days"]) + absi(land - maxi(0, over(s)))


## {gold, rations}
static func cost(s: GameSession, land: int) -> Dictionary:
	var r: Dictionary = table()["rules"]
	return {"gold": int(r["gold"]) * days(s, land), "rations": int(r["rations"]) * days(s, land)}


static func open(s: GameSession) -> bool:
	return s.one_world and s.floors_cleared >= int(table()["rules"]["after_floor"])


static func problem(s: GameSession, land: int) -> String:
	var t: Dictionary = table()["text"]
	if not open(s) or land < 0 or land >= _lands(s).size():
		return t["shut"]
	if going(s) >= 0:
		return str(t["moving"]).format({"land": _name(s, going(s)), "day": s.course["day"]})
	if over(s) == land:
		return t["here"]
	if _up(s, land).is_empty():
		return t["gone"]
	if s.citadel.gold < cost(s, land)["gold"] or s.citadel.rations < cost(s, land)["rations"]:
		return str(t["poor"]).format(cost(s, land))
	return ""


static func steer(s: GameSession, land: int) -> Dictionary:
	if problem(s, land) != "":
		return GameSession.no(problem(s, land))
	var price: Dictionary = cost(s, land)
	var takes: int = days(s, land)
	s.citadel.gold -= int(price["gold"])
	s.citadel.rations -= float(price["rations"])
	s.course = {"over": -1, "to": land, "day": s.clock.day() + takes}
	s.say(str(table()["text"]["off"]).format({"land": _name(s, land), "days": takes}))
	return {"ok": true, "reason": ""}


static func dawn(s: GameSession) -> void:
	var t: Dictionary = table()["text"]
	if going(s) >= 0 and s.clock.day() >= int(s.course["day"]):
		s.course = {"over": going(s), "to": -1, "day": int(s.course["day"])}
		s.say(str(t["there"]).format({"land": _name(s, over(s))}), "good")
	if over(s) < 0:
		return
	if _up(s, over(s)).is_empty():
		s.say(str(t["dark"]).format({"land": _name(s, over(s))}), "bad")
		s.course = {"over": -1, "to": -1, "day": s.clock.day()}
		return
	var r: Dictionary = table()["rules"]
	for h: HeroData in s.heroes:
		if from_there(s, h):
			h.add_stress(float(r["rest"]) * (2.0 if h.has_trait("Homesick") else 1.0))


static func from_there(s: GameSession, h: HeroData) -> bool:
	return over(s) >= 0 and over(s) < _lands(s).size() and (_lands(s)[over(s)]["towns"] as Array).any(func(d: DimensionData) -> bool: return d.dimension_id == h.home_dimension_id)


## The town whoever is called next comes from because the island is over it, or null.
static func calls(s: GameSession, index: int) -> DimensionData:
	var towns: Array[DimensionData] = _up(s, over(s))
	var rng: DeterministicStream = DeterministicStream.derive(s.root, "COURSE", index)
	return rng.pick(towns) if not towns.is_empty() and rng.chance(float(table()["rules"]["calls"])) else null


## A town under the island goes out. If there is a bed, somebody gets up the ladder in time.
static func town_lost(s: GameSession, d: DimensionData) -> void:
	if over(s) < 0 or s.beds_left() <= 0 or not (_lands(s)[over(s)]["towns"] as Array).any(func(t: DimensionData) -> bool: return t.dimension_id == d.dimension_id):
		return
	var h: HeroData = s.up_the_ladder(d)
	s.say(str(table()["text"]["ladder"]).format({"town": d.world_name, "name": h.hero_name}), "good")


## Under a land there is another sky.
static func sky(s: GameSession) -> String:
	var skies: Array = table()["skies"]
	return str(s.home["sky"]) if over(s) < 0 else str(skies[(over(s) + skies.find(str(s.home["sky"])) + 1) % skies.size()])


static func line(s: GameSession) -> String:
	if going(s) >= 0:
		return str(table()["text"]["moving"]).format({"land": _name(s, going(s)), "day": s.course["day"]})
	return str(table()["text"]["over"]).format({"land": _name(s, over(s))}) if over(s) >= 0 else str(table()["text"]["nowhere"])
