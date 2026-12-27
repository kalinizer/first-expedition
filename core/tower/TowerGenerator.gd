class_name TowerGenerator extends RefCounted
## (seed, floor) -> blueprint. The tables say what a floor is; Stream 3 shifts the details, so two
## accounts meet different versions of the same floor and one account always meets the same one.


static func top_floor() -> int:
	return (Tables.table("floors_1_20")["floors"] as Dictionary).size()


## Returns null above the floors that exist. A patrol of a cleared floor meets one wave fewer, so three
## rookies can earn their way back after a disaster. Boss floors have no lighter version.
static func blueprint(root: int, floor_num: int, difficulty: String, patrol: bool = false) -> FloorBlueprint:
	var t: Dictionary = Tables.table("floors_1_20")
	if not t["floors"].has(str(floor_num)):
		return null
	var f: Dictionary = t["floors"][str(floor_num)]
	var rng: DeterministicStream = DeterministicStream.derive(root, "TOWER", floor_num)
	var b: FloorBlueprint = FloorBlueprint.new()
	b.floor_number = floor_num
	b.floor_name = f["name"]
	b.intro = f["intro"]
	b.biome_type = t["biome"]["name"]
	b.mission_mode = f["mode"]
	b.hazard_tag = f["hazard"]
	b.time_limit_sec = float(f["time_limit"])
	b.size = Vector2(float(f["size"][0]), float(f["size"][1]))
	b.reward = f["reward"]
	for w: Dictionary in f["walls"]:
		var slide: float = rng.range_f(-1.8, 1.8)
		b.walls.append({"x": float(w["x"]) + rng.range_f(-0.8, 0.8), "gap_from": float(w["gap"][0]) + slide, "gap_to": float(w["gap"][1]) + slide})
	for m: Array in f["mud"]:
		b.mud.append(Vector3(float(m[0]) + rng.range_f(-1.2, 1.2), clampf(float(m[1]) + rng.range_f(-1.5, 1.5), 2.0, b.size.y - 2.0), float(m[2])))
	for i: int in b.walls.size():
		var w: Dictionary = b.walls[i]
		var door: Vector2 = Vector2(w["x"], (float(w["gap_from"]) + float(w["gap_to"])) / 2.0)
		(b.room_nav_graph.get_or_add(i, []) as Array).append({"to": i + 1, "at": door})
		(b.room_nav_graph.get_or_add(i + 1, []) as Array).append({"to": i, "at": door})
	for w: Dictionary in f["waves"]:
		var wave: Dictionary = {"at_x": float(w["at_x"]), "after_clear": bool(w.get("after_clear", false)), "side": str(w["side"]),
			"ambush": bool(w.get("ambush", false)), "units": []}
		for pair: Array in w["spawn"]:
			for n: int in int(pair[1]):
				wave["units"].append({"kind": pair[0], "at": _place(b, wave["side"], pair[0], rng)})
		b.enemy_squad_definitions.append(wave)
	if patrol and b.mission_mode != "Boss":
		b.enemy_squad_definitions.pop_back()
	b.patrol = patrol
	if b.mission_mode == "Boss":
		var titles: Dictionary = t["boss_titles"]
		b.boss_title = "%s %s" % [rng.pick(titles["last"]), rng.pick(titles["first"])]
		b.boss_weak_point = rng.pick((t["boss_weak_points"] as Dictionary).keys())
		if difficulty != "Standard":
			b.boss_affix = rng.pick(t["hardcore_affixes"])
	return b


static func _place(b: FloorBlueprint, side: String, kind: String, rng: DeterministicStream) -> Vector2:
	if kind == "chieftain":
		return Vector2(b.size.x - 6.0, b.size.y / 2.0)
	var back: float = 2.5 if kind in ["slinger", "shaman"] else 0.0
	var z: float = rng.range_f(2.0, b.size.y - 2.0)
	match side:
		"far":       # behind the last wall
			return Vector2(float(b.walls[-1]["x"]) + 4.5 + back + rng.range_f(0.0, 2.0), z)
		"rear":      # the way the squad came in
			return Vector2(1.0 + rng.range_f(0.0, 1.5), z)
	return Vector2(b.size.x - 5.5 + minf(back, 2.0) + rng.range_f(0.0, 2.0), z)
