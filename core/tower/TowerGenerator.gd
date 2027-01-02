class_name TowerGenerator extends RefCounted
## (seed, floor) -> blueprint. The tables say what a floor is; Stream 3 shifts the details, so two
## accounts meet different versions of the same floor and one account always meets the same one.


static func top_floor() -> int:
	return (Tables.table("floors_1_20")["floors"] as Dictionary).size()


## Returns null above the floors that exist. A patrol of a cleared floor meets one wave fewer, so three
## rookies can earn their way back after a disaster. Boss floors have no lighter version. mission is a row of
## "missions" in the table: the same place with something in it that has to last.
static func blueprint(root: int, floor_num: int, difficulty: String, patrol: bool = false, mission: String = "", airs: bool = false, mood: Dictionary = {}, maps: bool = false) -> FloorBlueprint:
	var wild: Dictionary = mood.get("wild", {})      # what lives there today, see Wild; the rest of the mood is history
	if mood.has("wild"):
		mood = mood.duplicate()
		mood.erase("wild")
	var trodden: Dictionary = mood.get("trodden", {})      # and what earlier visits left, see Trodden
	if mood.has("trodden"):
		mood = mood.duplicate()
		mood.erase("trodden")
	var t: Dictionary = Tables.table("floors_1_20")
	var beside: bool = SideDoors.id_of(floor_num) != ""
	if not t["floors"].has(str(SideDoors.depth_of(floor_num) if beside else floor_num)):
		return null
	var f: Dictionary = SideDoors.ground(floor_num) if beside else t["floors"][str(floor_num)]
	var rng: DeterministicStream = DeterministicStream.derive(root, "SIDE_DOOR" if beside else "TOWER", floor_num)
	if mission != "":
		f = f.merged(t["missions"][mission], true)
		if not f.has("guards"):          # a night visit finds the very ground it knows from the day
			rng = DeterministicStream.derive(root, "MISSION", floor_num)
	var b: FloorBlueprint = FloorBlueprint.new()
	b.floor_number = floor_num
	b.mission = mission
	b.floor_name = f["name"]
	b.intro = f["intro"]
	b.biome_type = Lands.of(SideDoors.depth_of(floor_num) if beside else floor_num)["name"]
	b.mission_mode = f["mode"]
	b.hazard_tag = f["hazard"]
	b.time_limit_sec = float(f["time_limit"])
	b.size = Vector2(float(f["size"][0]), float(f["size"][1]))
	b.reward = f["reward"]
	b.level = int(f.get("level", 6))
	b.might = float(f.get("might", 1.0)) * float((f.get("eased", {}) as Dictionary).get(difficulty, 1.0))
	for w: Dictionary in f["walls"]:
		var slide: float = rng.range_f(-1.8, 1.8)
		b.walls.append({"x": float(w["x"]) + rng.range_f(-0.8, 0.8), "gap_from": float(w["gap"][0]) + slide, "gap_to": float(w["gap"][1]) + slide})
	for m: Array in f["mud"]:
		b.mud.append(Vector3(float(m[0]) + rng.range_f(-1.2, 1.2), clampf(float(m[1]) + rng.range_f(-1.5, 1.5), 2.0, b.size.y - 2.0), float(m[2])))
	b.water = float(f.get("water", 0.0))
	for d: Array in f.get("dry", []):
		b.dry.append(Vector3(float(d[0]) + rng.range_f(-0.9, 0.9), clampf(float(d[1]) + rng.range_f(-1.0, 1.0), 2.0, b.size.y - 2.0), float(d[2])))
	for z: Array in f.get("burns", []):
		b.hazards.append({"kind": "magma", "pos": Vector2(float(z[0]) + rng.range_f(-0.8, 0.8), float(z[1]) + rng.range_f(-0.5, 0.5)), "radius": float(z[2]), "all": true})
	b.winter = f.get("winter", {})
	for h: Array in f.get("hearths", []):
		b.hearths.append(Vector2(float(h[0]) + rng.range_f(-0.8, 0.8), clampf(float(h[1]) + rng.range_f(-0.8, 0.8), 1.4, b.size.y - 1.4)))
	for p: Array in f.get("ice", []):
		b.ice.append(Vector3(float(p[0]) + rng.range_f(-1.0, 1.0), clampf(float(p[1]) + rng.range_f(-1.0, 1.0), 1.5, b.size.y - 1.5), float(p[2])))
	for i: int in b.walls.size():
		var w: Dictionary = b.walls[i]
		var door: Vector2 = Vector2(w["x"], (float(w["gap_from"]) + float(w["gap_to"])) / 2.0)
		(b.room_nav_graph.get_or_add(i, []) as Array).append({"to": i + 1, "at": door})
		(b.room_nav_graph.get_or_add(i + 1, []) as Array).append({"to": i, "at": door})
	if f.has("guards"):
		_night(b, f, DeterministicStream.derive(root, "NIGHT", floor_num))
	for w: Dictionary in f["waves"]:
		var wave: Dictionary = {"at_x": float(w["at_x"]), "after_clear": bool(w.get("after_clear", false)), "side": str(w["side"]),
			"ambush": bool(w.get("ambush", false)), "at_t": float(w.get("at_t", 0.0)), "units": []}
		# "any" holds several bands, of which each account always meets the same one. A third entry marks the first of a
		# kind as an elite, whose trait is drawn as well.
		var band: Array = rng.pick(w["any"]) if w.has("any") else w["spawn"]
		if w.has("any") and not mood.is_empty():
			band = Remnants.band(w["any"], root, floor_num, band, mood)
		for pair: Array in band:
			for n: int in int(pair[1]):
				var one: Dictionary = {"kind": pair[0], "at": _place(b, wave["side"], pair[0], rng, wave["at_x"])}
				if n == 0 and pair.size() > 2:
					one["elite"] = rng.pick((t["elites"] as Dictionary).keys())
				wave["units"].append(one)
		for at: Array in w.get("eggs", []):
			wave["units"].append({"kind": "egg", "at": Vector2(float(at[0]) + rng.range_f(-0.8, 0.8), clampf(float(at[1]) + rng.range_f(-0.8, 0.8), 1.2, b.size.y - 1.2))})
		if w.has("after_alarm"):
			wave["after_alarm"] = float(w["after_alarm"])
		b.enemy_squad_definitions.append(wave)
	b.ward = f.get("ward", {})
	if f.has("barricades"):
		var row: Dictionary = f["barricades"]
		var door: Dictionary = b.walls[0]
		b.barricade_hp = float(row["hp"])
		for side: float in [-1.0, 1.0]:      # on the squad's side of the opening, shoulder to shoulder
			b.barricades.append(Vector2(float(door["x"]) - float(row["ahead"]), (float(door["gap_from"]) + float(door["gap_to"])) / 2.0 + side * float(row["spread"])))
	if patrol and mission == "" and b.mission_mode != "Boss":
		b.enemy_squad_definitions.pop_back()
	if f.has("stand"):
		b.stand = Vector2(float(f["stand"][0]), float(f["stand"][1])) * b.size
	if mission == "":
		Trace.place(b, root)
	b.patrol = patrol
	if airs:
		_air(b, root)
		Keepers.mark(b, root)
	if b.mission_mode == "Boss":
		var titles: Dictionary = t["boss_titles"]
		b.boss_title = "%s %s" % [rng.pick(f.get("names", titles["last"])), rng.pick(f.get("titles", titles["first"]))]
		b.boss_weak_point = rng.pick((t["boss_weak_points"] as Dictionary).keys())
		b.boss_weak_text = f.get("weak", t["boss_weak_points"])[b.boss_weak_point]
		if difficulty != "Standard":
			b.boss_affix = rng.pick(t["hardcore_affixes"])
	if not mood.is_empty():
		Remnants.tell(b, root, mood, difficulty)
	if maps and Wilds.fits(b):
		var happened: Array = Annals.of(root)["events"] if not mood.is_empty() else []
		var town: String = str(happened[floor_num % happened.size()]["town"]) if not happened.is_empty() and floor_num % 2 == 0 else ""
		Wilds.furnish(b, root, str(happened[b.lore["event"]]["town"]) if b.lore.has("event") else town)      # one floor, one town
	if not wild.is_empty():
		Wild.apply(b, root, wild)
	if not trodden.is_empty():
		Trodden.apply(b, root, trodden)
	return b


## What this account's world adds to the ground. Its own stream, so everything else on the floor stays where it was.
static func _air(b: FloorBlueprint, root: int) -> void:
	b.air = TowerWorld.air(root, b.floor_number)
	var rng: DeterministicStream = DeterministicStream.derive(root, "TOWER_AIR", b.floor_number)
	for i: int in int(b.air.get("mud", 0)):
		for tries: int in 20:
			var m: Vector3 = Vector3(rng.range_f(b.size.x * 0.28, b.size.x * 0.8), rng.range_f(2.2, b.size.y - 2.2), rng.range_f(1.5, 2.1))
			if not b.mud.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(Vector2(m.x, m.y)) < o.z + m.z) \
					and not b.walls.any(func(w: Dictionary) -> bool: return absf(float(w["x"]) - m.x) < m.z + 0.8):
				b.mud.append(m)
				break
	if int(b.air.get("mud", 0)) < 0:
		b.mud.pop_back()


## Who watches where, the fires they watch by, and the cage. Places are measured from the wall or the far edge.
static func _night(b: FloorBlueprint, f: Dictionary, rng: DeterministicStream) -> void:
	var gate: Vector2 = Vector2(b.walls[0]["x"], (float(b.walls[0]["gap_from"]) + float(b.walls[0]["gap_to"])) / 2.0)
	for row: Array in f["fires"]:
		b.fires.append(Vector3((gate.x if row[0] == "wall" else b.size.x) + float(row[1]), float(row[2]), float(row[3])))
	b.cage_at = Vector2(gate.x + float(f["cage"]["hangs"][0]), float(f["cage"]["hangs"][1]))
	b.cage = Vector2(b.cage_at.x, float(f["cage"]["reach_from"]))
	b.cage_time = float(f["cage"]["time"])
	for row: Dictionary in f["guards"]:
		var stops: Array[Dictionary] = []
		for s: Dictionary in row["stops"]:
			var at: Vector2 = Vector2(gate.x + float(s["at"][0]) + rng.range_f(-0.6, 0.6), float(s["at"][1]) + rng.range_f(-0.5, 0.5) + (gate.y if bool(row.get("by_gap", false)) else 0.0))
			stops.append({"at": at.clamp(Vector2(1, 1), b.size - Vector2(1, 1)), "looks": s["looks"]})
		b.guards.append({"kind": row["kind"], "stops": stops, "from": rng.range_i(0, stops.size() - 1), "left": rng.range_f(0.5, 4.0)})
		if row.has("starts"):            # the one nearest the door begins at his first stop, looking away, so that nobody is caught arriving
			b.guards[-1].merge({"from": 0, "left": float(row["starts"])}, true)


static func _place(b: FloorBlueprint, side: String, kind: String, rng: DeterministicStream, from_x: float = 0.0) -> Vector2:
	var row: Dictionary = MonsterFactory.row(kind)
	if bool(row.get("boss", false)):
		return Vector2(b.size.x - 6.0, b.size.y / 2.0)
	var back: float = 2.5 if row["style"] != "melee" else 0.0
	var z: float = rng.range_f(2.0, b.size.y - 2.0)
	match side:
		"far":       # behind the last wall
			return Vector2(float(b.walls[-1]["x"]) + 4.5 + back + rng.range_f(0.0, 2.0), z)
		"rear":      # the way the squad came in
			return Vector2(1.0 + rng.range_f(0.0, 1.5), z)
		"ahead":     # out of the rocks, in front of wherever the squad has got to
			return Vector2(minf(from_x + 7.0 + back + rng.range_f(0.0, 1.5), b.size.x - 1.0), z)
		"cliffs":    # down both sides of a gorge at once
			return Vector2(clampf(from_x + rng.range_f(-2.0, 5.0), 1.0, b.size.x - 1.0), 0.9 if rng.chance(0.5) else b.size.y - 0.9)
		"behind":
			return Vector2(maxf(from_x - 9.0 - rng.range_f(0.0, 1.5), 1.0), z)
	return Vector2(b.size.x - 5.5 + minf(back, 2.0) + rng.range_f(0.0, 2.0), z)


## The mission a cleared floor offers besides a plain patrol, or "".
static func mission_of(floor_num: int) -> String:
	var all: Array[String] = missions_of(floor_num)
	return all[0] if not all.is_empty() else ""


static func missions_of(floor_num: int) -> Array[String]:
	var all: Dictionary = Tables.table("floors_1_20")["missions"]
	var out: Array[String] = []
	for id: String in all:
		if not id.begins_with("_") and int(all[id]["floor"]) == floor_num:
			out.append(id)
	return out


static func mission_row(id: String) -> Dictionary:
	return Tables.table("floors_1_20")["missions"].get(id, {})
