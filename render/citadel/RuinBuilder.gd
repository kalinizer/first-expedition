class_name RuinBuilder extends RefCounted
## What a ward looks like before it has been won back: broken stairs, rubble where the open plots are, and, while people
## are at it, poles and planks along the way up.


static func _rng(n: int) -> DeterministicStream:
	return DeterministicStream.new(int(ThreeTerraceCitadel.variant.get("scatter", 0)) + 900 + n)


## Fallen stone on every plot that will be open ground later, and a few beams over it.
static func ward(k: CitadelKit, t: int) -> void:
	var rng: DeterministicStream = _rng(t)
	var share: float = 1.0 if ThreeTerraceCitadel.WARDS[t] == Wards.LOCKED_RUIN else 0.45
	for id: String in ThreeTerraceCitadel._plan["plots"]:
		var plot: Dictionary = ThreeTerraceCitadel._plan["plots"][id]
		if int(plot["ward"]) != t:
			continue
		var c: Vector3 = Vector3(plot["at"].x, ThreeTerraceCitadel.FLOOR[t], plot["at"].y)
		var yaw: float = rad_to_deg(float(plot["yaw"]))
		var size: Vector2 = plot["size"]
		for side: int in 3:                                   # what is left of its walls: high at the back, gone in front
			var along: bool = side == 0
			var long: float = (size.x if along else size.y) - 1.6
			for i: int in 4:
				var h: float = (rng.range_f(0.9, 2.6) if along else rng.range_f(0.3, 1.5)) * share
				var at: float = (i + 0.5) / 4.0 - 0.5
				var p: Vector3 = Vector3(at * long, 0, -size.y / 2.0 + 0.8) if along else Vector3((size.x / 2.0 - 0.8) * (1.0 if side == 1 else -1.0), 0, at * long)
				k.at(c, yaw).box(p, Vector3(long / 4.0, h, 0.5) if along else Vector3(0.5, h, long / 4.0), "wall", "moss_wall")
		for i: int in roundi(13.0 * share):
			k.at(c, yaw).box(Vector3(rng.range_f(-0.38, 0.38) * size.x, 0, rng.range_f(-0.34, 0.38) * size.y), Vector3(rng.range_f(0.4, 1.1), rng.range_f(0.25, 0.7), rng.range_f(0.4, 0.9)), "ashlar", "moss_wall")
		for i: int in 2:
			k.at(c + Vector3(rng.range_f(-1.4, 1.4), 0.5, rng.range_f(-1.4, 1.4)), rng.range_f(0, 180)).box(Vector3.ZERO, Vector3(3.6, 0.24, 0.24), "dark_wood")
	k.at(Vector3.ZERO)


## A way that has come down: the lowest steps are there, the middle is a gap with stone in it, the top hangs on.
static func broken(k: CitadelKit, i: int, look: Dictionary) -> void:
	var rng: DeterministicStream = _rng(20 + i)
	var a: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][0]
	var b: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][1]
	var run: float = Vector2(b.x - a.x, b.z - a.z).length()
	var yaw: float = rad_to_deg(atan2(-(b.x - a.x), -(b.z - a.z)))
	var w: float = ThreeTerraceCitadel.STAIR_WIDTH
	var n: int = 16
	k.ruin = 0.8
	k.at(Vector3(a.x, 0, a.z), yaw)
	for j: int in n:
		var t: float = (j + 0.5) / n
		var y: float = lerpf(a.y, b.y, (j + 1.0) / n)
		if t > 0.32 and t < 0.80:
			continue
		var frayed: float = clampf(minf(absf(t - 0.32), absf(t - 0.80)) * 9.0, 0.35, 1.0)      # narrower towards the break
		k.box(Vector3(w * (1.0 - frayed) * rng.range_f(-0.4, 0.4), y - (1.3 if t > 0.5 else y - a.y + 0.6), -run * t), Vector3(w * frayed, 1.3 if t > 0.5 else y - a.y + 0.6, run / n + 0.01), look["wall"], "flag", 0.0, 0.55)
	for j: int in 22:
		var t: float = rng.range_f(0.26, 0.86)
		var s: float = rng.range_f(0.35, 1.05)
		k.at(Vector3(a.x, 0, a.z), yaw).box(Vector3(rng.range_f(-0.75, 0.75) * w, a.y - 0.5 + rng.range_f(0.0, 0.5) + maxf(0.0, t - 0.5) * (b.y - a.y) * 0.4, -run * t), Vector3(s, s * 0.7, s * 0.8), look["wall"], "moss_wall", 0.0, 0.5)
	k.at(Vector3.ZERO)
	k.ruin = 0.0


## Poles, planks and dust along a way that is being built again.
static func scaffold(k: CitadelKit, i: int) -> void:
	var a: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][0]
	var b: Vector3 = ThreeTerraceCitadel.FLIGHTS[i][1]
	var run: float = Vector2(b.x - a.x, b.z - a.z).length()
	var yaw: float = rad_to_deg(atan2(-(b.x - a.x), -(b.z - a.z)))
	var side: float = ThreeTerraceCitadel.STAIR_WIDTH / 2.0 + 0.75
	k.at(Vector3(a.x, 0, a.z), yaw)
	var n: int = maxi(3, roundi(run / 2.2))
	for s: float in [-1.0, 1.0]:
		for j: int in n + 1:
			var z: float = -run * j / n
			var y: float = lerpf(a.y, b.y, float(j) / n)
			k.drum(Vector3(s * side, a.y - 0.4, z), 0.09, 0.08, y - a.y + 2.7, "logs", "", 6)
			if j < n:
				var up: float = lerpf(a.y, b.y, (j + 0.5) / n)
				k.box(Vector3(s * side, up + 1.35, z - run / n / 2.0), Vector3(0.62, 0.09, run / n + 0.1), "planks")
				k.box(Vector3(s * side, up + 2.0, z - run / n / 2.0), Vector3(0.07, 0.07, run / n + 0.1), "dark_wood")
	k.at(Vector3.ZERO)
	k.fires.append({"at": a.lerp(b, 0.35) + Vector3(0, 0.6, 0), "kind": "work"})
	k.fires.append({"at": a.lerp(b, 0.75) + Vector3(0, 0.6, 0), "kind": "work"})
