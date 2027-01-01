extends "res://tests/cases/node8_9_client.gd"
## The island: every place somebody stands is on a ward's floor, every way between two places can be walked,
## the ward map can be touched, and each lantern is one of the dead.


func title() -> String:
	return "The island: wards, the way between them, the ward map and the lanterns"


func run() -> void:
	Sound.muted = true
	UiKit.motion = false
	_places()
	_ways()
	_tables()
	_map()
	_lanterns()
	await _remembered()
	Sound.muted = false
	finished = true


func _spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for id: String in ThreeTerraceCitadel.PADS:
		if id != "dig":
			out.append(ThreeTerraceCitadel.PADS[id]["at"])
	for id: String in ThreeTerraceCitadel.RUINS:
		out.append(ThreeTerraceCitadel.RUINS[id])
	for table: Dictionary in [CitadelCrowd.SPOTS, CitadelCrowd.KEEP_SPOTS]:
		for wish: String in table:
			if wish != "Dig":                      # those count from the ruin being dug
				for s: Array in table[wish]:
					out.append(s[0])
	for i: int in 20:
		out.append(FacilityBuilder.bed_at(i))
	for i: int in 10:
		out.append(FacilityBuilder.suite_at(i))
	return out


func _places() -> void:
	var lost: Array[String] = []
	for p: Vector3 in _spots():
		var ward: int = ThreeTerraceCitadel.terrace_of(p)
		var g: Vector3 = ThreeTerraceCitadel.RING[ward]
		var floor_y: float = [ThreeTerraceCitadel.LOW, ThreeTerraceCitadel.MID, ThreeTerraceCitadel.HIGH][ward]
		if Vector2(p.x - g.x, p.z - g.y).length() > g.z - 0.8 or p.y < floor_y - 0.01 or p.y > floor_y + 1.8:
			lost.append(str(p))
	check(lost.is_empty(), "every station, seat, bed and ruin stands on its ward's floor, inside the wall", ", ".join(lost.slice(0, 4)))


## Walks between every pair of stations in 20 cm steps.
func _ways() -> void:
	var off: Array[String] = []
	var jumps: Array[String] = []
	var ids: Array = ThreeTerraceCitadel.PADS.keys()
	for a: String in ids:
		for b: String in ids:
			if a == b or "dig" in [a, b]:
				continue
			var from: Vector3 = ThreeTerraceCitadel.PADS[a]["at"]
			var at: Vector2 = Vector2(from.x, from.z)
			var y: float = ThreeTerraceCitadel.height_at(at.x, at.y)
			for stop: Vector3 in ThreeTerraceCitadel.path(from, ThreeTerraceCitadel.PADS[b]["at"]):
				var goal: Vector2 = Vector2(stop.x, stop.z)
				while at.distance_to(goal) > 0.001:
					at = at.move_toward(goal, 0.2)
					var here: float = ThreeTerraceCitadel.height_at(at.x, at.y)
					if absf(here - y) > 0.35 and not jumps.has(a + " to " + b):
						jumps.append(a + " to " + b)
					y = here
					if not _on_ground(at) and not off.any(func(o: String) -> bool: return o.begins_with(a + " to " + b)):
						off.append("%s to %s at %s" % [a, b, at])
	check(off.is_empty(), "nobody walks off the island on the way from one station to another", ", ".join(off.slice(0, 4)))
	check(jumps.is_empty(), "and nobody jumps: the ground under them rises like stairs", ", ".join(jumps.slice(0, 4)))


## From the door to every place in an open room, and from each place to every other: round the tables, not through them.
func _tables() -> void:
	var through: Array[String] = []
	var ways: int = 0
	for room: Dictionary in ThreeTerraceCitadel.ROOMS:
		if not room.has("things"):
			continue
		var w: PackedVector2Array = ThreeTerraceCitadel.walls_of(room)
		var u: Vector2 = (w[1] - w[0]).normalized()
		var v: Vector2 = (w[3] - w[0]).normalized()
		var spots: Array[Vector3] = [room["door"][0]]
		for wish: String in CitadelCrowd.SPOTS:
			for s: Array in CitadelCrowd.moved(CitadelCrowd.SPOTS, wish) if wish != "Dig" else []:
				if Geometry2D.is_point_in_polygon(Vector2(s[0].x, s[0].z), w):
					spots.append(s[0])
		for a: Vector3 in spots:
			for b: Vector3 in spots:
				if a == b:
					continue
				ways += 1
				var at: Vector2 = Vector2(a.x, a.z)
				for stop: Vector3 in ThreeTerraceCitadel.path(a, b):
					var goal: Vector2 = Vector2(stop.x, stop.z)
					while at.distance_to(goal) > 0.001:
						at = at.move_toward(goal, 0.05)
						var here: Vector2 = Vector2((at - w[0]).dot(u), (at - w[0]).dot(v))
						if at.distance_to(Vector2(a.x, a.z)) > 0.5 and at.distance_to(Vector2(b.x, b.z)) > 0.5 \
								and (room["things"] as Array).any(func(r: Rect2) -> bool: return r.grow(-0.02).has_point(here)):
							through.append("%s to %s" % [a, b])
							break
	check(ways > 100 and through.is_empty(), "nobody walks through a table or an anvil to get to their place", "%d of %d: %s" % [through.size(), ways, ", ".join(through.slice(0, 3))])


static func _on_ground(p: Vector2) -> bool:
	for f: Array in ThreeTerraceCitadel.FLIGHTS:
		if Geometry2D.get_closest_point_to_segment(p, Vector2(f[0].x, f[0].z), Vector2(f[1].x, f[1].z)).distance_to(p) <= ThreeTerraceCitadel.STAIR_WIDTH / 2.0:
			return true
	for i: int in 3:
		if ThreeTerraceCitadel.on_ward(Vector3(p.x, 0, p.y), i):
			return true
	return false


func _map() -> void:
	var small: Array[String] = []
	for i: int in 3:
		var r: Vector3 = WardMap.ring(i)
		if r.z * 2.0 < 47.0 or WardMap.ward_at(Vector2(r.x, r.y)) != i:
			small.append("%d: %.1f" % [i, r.z * 2.0])
	check(small.is_empty(), "each ring on the ward map is as wide as a fingertip and answers for itself", ", ".join(small))
	same(WardMap.ward_at(Vector2(-20, -20)), -2, "a touch beside the map goes to the world")


func _lanterns() -> void:
	var seen: Dictionary = {}
	var lost: Array[int] = []
	for i: int in ThreeTerraceCitadel.LANTERNS:
		var p: Vector3 = ThreeTerraceCitadel.lantern_at(i)
		seen["%.1f %.1f" % [p.x, p.z]] = true
		if ThreeTerraceCitadel.terrace_of(p) != 0 or not ThreeTerraceCitadel.on_ward(p, 0):
			lost.append(i)
	same(seen.size(), ThreeTerraceCitadel.LANTERNS, "no two of the dead share a lantern")
	check(lost.is_empty(), "and every lantern stands in the lower ward", str(lost))


func _remembered() -> void:
	var g: Node = suite.root.get_node("GameState")
	var before: Variant = g.session
	var s: GameSession = GameSession.create(4401, "Standard")
	for i: int in 3:
		s.summon("normal")
	s.memorial.record_death(s.heroes[0], "Ashfall", 4, "a goblin", 2, {"last_words": "Is everyone out?", "how": "A goblin killed them."})
	s.memorial.record_death(s.heroes[1], "Ashfall", 5, "a goblin", 2)
	var row: Dictionary = s.memorial.fallen[1]
	for key: String in ["days", "expeditions", "last_words", "how", "mourners"]:      # as an old save has it
		row.erase(key)
	g.session = s
	for i: int in 2:
		var o: ArchiveOverlay = ArchiveOverlay.new()
		o.lost = i
		suite.root.add_child(o)
		await suite.process_frame
		var words: Array[String] = []
		for l: Node in o.find_children("*", "Label", true, false):
			words.append((l as Label).text)
		check(words.find(str(s.memorial.fallen[i]["name"])) >= 0, "a lantern opens the archive at its own person" if i == 0 else "also when an old save kept little about them")
		if i == 0:
			check(" ".join(words).contains("Is everyone out?"), "with the last thing they said")
		o.queue_free()
		await suite.process_frame
	g.session = before
