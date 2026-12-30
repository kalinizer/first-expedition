class_name BreedRun extends RefCounted
## The body of tests/Breed.gd.


func run(path: String) -> void:
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var c: Dictionary = JSON.parse_string(line)
		var out: Array = []
		for f: Array in c["fights"]:
			out.append(judge(c, int(f[0]), int(f[1]), int(f[2]), int(f[3])))
		print("BRED ", JSON.stringify({"id": c["id"], "fights": out}))


## [worth, won, dead, how far they stood from each other, how far from the enemy]. The last two say what kind of fighting it is,
## whether or not it worked.
static func judge(c: Dictionary, floor_num: int, level: int, star: int, seed_value: int) -> Array:
	var seen: Array[float] = [0.0, 0.0, 0.0]
	var r: Dictionary = WayTrialRun.fight(floor_num, level, seed_value, star, {"heroes": c.get("ways", {}), "folk": c.get("folk", {}), "net": c.get("net", [])}, func(sim: CombatSimulator) -> void:
		var ours: Array[CombatUnit] = sim.living(0)
		var foes: Array[CombatUnit] = sim.living(1)
		if ours.size() < 2 or foes.is_empty():
			return
		for u: CombatUnit in ours:
			var near: float = INF
			for a: CombatUnit in ours:
				if a != u:
					near = minf(near, a.pos.distance_to(u.pos))
			seen[0] += near
			seen[1] += minf(12.0, sim._nearest(u.pos, foes).pos.distance_to(u.pos))
			seen[2] += 1.0)
	return [snappedf(r["worth"], 0.0001), int(r["won"]), r["dead"], snappedf(seen[0] / maxf(1.0, seen[2]), 0.001), snappedf(seen[1] / maxf(1.0, seen[2]), 0.001)]
