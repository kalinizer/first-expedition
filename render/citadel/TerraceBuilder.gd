class_name TerraceBuilder extends RefCounted
## The three wards of the floating island, their walls and stairs: everything that never changes during a game.
## IslandBuilder has the outline and the rock. Down here is what lies on it, and it gets better kept with every step up.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
const ROCK: float = -0.5          # where the outer walls meet the rock


static func build(host: Node3D) -> Array[CitadelKit]:
	var out: Array[CitadelKit] = [_lower(), _middle(), _keep()]
	for k: CitadelKit in out:
		host.add_child(k.node())
	host.add_child(IslandBuilder.rock().node(false))
	return out


## A retaining wall with a lip, buttresses and a gap for the stairs.
static func _retain(k: CitadelKit, z: float, from: float, to: float, half: float, tile: String, lip: String, moss: Array) -> void:
	var gap: float = ThreeTerraceCitadel.STAIR_WIDTH / 2.0
	var tall: float = to - from
	for s: float in [-1.0, 1.0]:
		var mid_x: float = s * (gap + half) / 2.0
		var length: float = half - gap
		k.box(Vector3(mid_x, from, z + 0.1), Vector3(length, tall, 0.34), tile, lip, 0.0, 0.5)
		k.box(Vector3(mid_x, to - 0.02, z + 0.1), Vector3(length, 0.26, 0.5), lip)
		for i: int in 5:
			var x: float = s * (gap + 1.6 + i * (length - 2.0) / 4.2)
			k.box(Vector3(x, from, z + 0.36), Vector3(0.62, tall * 0.82, 0.34), tile, lip, 0.0, 0.5)
		# Newel posts with a fire on each
		k.box(Vector3(s * (gap + 0.32), from, z + 0.2), Vector3(0.72, tall + 0.7, 0.72), tile, lip, 0.0, 0.55)
		k.box(Vector3(s * (gap + 0.32), to + 0.7, z + 0.2), Vector3(0.88, 0.14, 0.88), lip)
		k.box(Vector3(s * (gap + 0.2), from, z + ThreeTerraceCitadel.STAIR_RUN + 0.1), Vector3(0.5, 0.9, 0.5), tile, lip, 0.0, 0.6)
		# The cheeks of the stairs, stepping down with them
		for i: int in 5:
			var h: float = tall * (1.0 - (i + 0.5) / 5.0) + 0.3
			k.box(Vector3(s * (gap + 0.16), from, z + 0.5 + i * 0.54), Vector3(0.34, h, 0.56), tile, lip, 0.0, 0.55)
	for m: Array in moss:
		k.quad(Vector3(m[0], from, z + 0.285), Vector3(m[0], from + tall * float(m[2]), z + 0.285), Vector3(m[1], from + tall * float(m[2]), z + 0.285), Vector3(m[1], from, z + 0.285),
			"moss_wall", [Vector2(m[0], tall), Vector2(m[0], 0), Vector2(m[1], 0), Vector2(m[1], tall)], 0.5, 0.9)
	k.stairs(Vector3(0, from, z + ThreeTerraceCitadel.STAIR_RUN), ThreeTerraceCitadel.STAIR_WIDTH, tall, ThreeTerraceCitadel.STAIR_RUN, 8, tile)


## Water from a pipe in a wall, a stone basin, and a gutter that carries it to the edge.
static func _spring(k: CitadelKit, x: float, z: float, y: float, drop: float, end_z: float) -> void:
	k.drum(Vector3(x, y + drop - 0.16, z + 0.45), 0.16, 0.16, 0.22, "iron", "dark", 6)
	k.stream(Vector3(x, y + drop, z + 0.55), Vector3(x, y + 0.2, z + 0.85), 0.26)
	k.fires.append({"at": Vector3(x, y + 0.25, z + 0.95), "kind": "spray"})
	k.box(Vector3(x, y, z + 1.0), Vector3(1.5, 0.12, 1.1), "wall", "water")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(x + s * 0.8, y, z + 1.0), Vector3(0.18, 0.3, 1.3), "wall", "wall_top")
	k.box(Vector3(x - 0.46, y, z + 1.6), Vector3(0.52, 0.3, 0.18), "wall", "wall_top")
	k.box(Vector3(x + 0.46, y, z + 1.6), Vector3(0.52, 0.3, 0.18), "wall", "wall_top")
	if end_z > z + 2.0:
		k.stream(Vector3(x, y + 0.035, z + 1.5), Vector3(x, y + 0.035, end_z), 0.42)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(x + s * 0.29, y, (z + 1.7 + end_z) / 2.0), Vector3(0.13, 0.07, end_z - z - 1.7), "wall", "wall_top")


static func _lower() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	var w: float = ThreeTerraceCitadel.HALF[0]
	var z0: float = ThreeTerraceCitadel.Z_LOW_MID
	IslandBuilder.floor_of(k, 0, LOW, "dirt")
	# A paved walk follows the edge. It is the only stone the newcomers get, and the lanterns of the dead stand on it
	IslandBuilder.band(k, IslandBuilder.rim(0, 0.865), IslandBuilder.rim(0, 0.985), LOW + 0.03, "flag", 0.92)
	IslandBuilder.band(k, IslandBuilder.rim(0, 0.845), IslandBuilder.rim(0, 0.865), LOW + 0.05, "wall_top", 0.9)
	_retain(k, z0, LOW, MID, w, "wall", "wall_top", [[-17.6, -11.6, 0.7], [-5.6, -4.1, 0.55], [8.2, 12.0, 0.8], [15.0, 17.6, 0.6]])
	# Mud and trodden ways: nobody paved anything down here
	for r: Array in [[-1.7, 8.0, 3.0, 13.2], [-9.6, 8.3, 9.0, 1.7], [0.9, 8.0, 9.4, 1.3], [8.6, 8.0, 1.8, 5.9]]:
		k.floor_rect(Rect2(r[0], r[1], r[2], r[3]), 0.012 + float(r[2]) * 0.0004, "path", 0.94)
	var bare: Array = [[-5.6, 12.0, 2.5, "mud", 1.15], [-9.2, 13.8, 1.2, "mud", 1.0], [9.4, 14.2, 1.0, "mud", 1.0], [-16.6, 9.4, 1.0, "mud", 1.0]]
	for i: int in bare.size():
		k.patch(Vector2(bare[i][0], bare[i][1]), bare[i][2], 0.022 + i * 0.001, bare[i][3], 60 + i, bare[i][4])
	var weeds: Array = [[-17.0, 14.2, 1.1], [-9.6, 6.0, 0.8], [2.9, 6.0, 0.9], [9.6, 6.1, 1.1], [17.0, 6.2, 1.2], [-2.8, 14.6, 0.7], [-17.4, 7.6, 0.7], [1.0, 14.6, 0.6]]
	for i: int in weeds.size():
		k.patch(Vector2(weeds[i][0], weeds[i][1]), weeds[i][2], 0.028 + i * 0.001, "grass", 100 + i)
	# Tents, patched and leaning, round a fire: where people end up when there is no bed
	k.campfire(Vector3(-5.6, LOW, 12.0))
	for t: Array in [[-8.6, 14.0, 24.0, 1.9, 1.5], [-3.2, 14.1, -18.0, 1.8, 1.35], [-16.7, 13.2, 62.0, 2.0, 1.5], [-9.0, 9.0, 80.0, 1.7, 1.25]]:
		_tent(k, Vector3(t[0], LOW, t[1]), t[2], t[3], t[4])
	for b: Array in [[-6.9, 12.4, 70.0], [-4.3, 12.5, -62.0], [-5.5, 10.8, 4.0]]:
		k.at(Vector3(b[0], LOW, b[1]), b[2]).drum(Vector3.ZERO, 0.2, 0.2, 0.001, "logs").box(Vector3.ZERO, Vector3(1.5, 0.28, 0.32), "logs", "planks").at(Vector3.ZERO)
	# Washing on a line between two posts
	k.drum(Vector3(-16.8, LOW, 10.6), 0.05, 0.05, 1.7, "logs", "", 5)
	k.drum(Vector3(-14.9, LOW, 14.4), 0.05, 0.05, 1.7, "logs", "", 5)
	for i: int in 4:
		var p: Vector3 = Vector3(-16.8, 1.62, 10.6).lerp(Vector3(-14.9, 1.62, 14.4), (i + 0.7) / 4.5)
		k.hang(p, 0.55, 0.62, ["linen", "tatter", "canvas_red", "linen"][i], 1.0)
	_spring(k, -3.5, z0, LOW, 1.45, 22.4)
	# and over the edge
	k.stream(Vector3(-3.5, LOW + 0.05, 22.3), Vector3(-3.5, -1.0, 23.5), 0.5)
	k.stream(Vector3(-3.5, -1.0, 23.5), Vector3(-3.5, -24.0, 25.0), 0.7)
	for z: float in [9.0, 12.0, 21.5]:
		k.box(Vector3(-3.5, 0.06, z), Vector3(0.95, 0.07, 1.1), "planks")
	# Clutter
	for c: Array in [[9.9, 6.3, 0.7, 12.0], [10.7, 6.1, 0.55, -20.0], [10.2, 6.9, 0.45, 40.0], [-10.6, 14.4, 0.6, 15.0], [-17.3, 11.6, 0.55, 30.0], [9.2, 14.5, 0.6, 8.0]]:
		k.crate(Vector3(c[0], LOW, c[1]), c[2], c[3])
	k.barrel(Vector3(11.6, LOW, 6.3)).barrel(Vector3(12.4, LOW, 6.1), 0.9).barrel(Vector3(-2.7, LOW, 6.0), 0.9, "water").barrel(Vector3(-10.0, LOW, 13.9), 0.85)
	_cart(k, Vector3(14.9, LOW, 6.3), 8.0)
	k.at(Vector3(17.0, LOW, 8.0), 10.0).box(Vector3.ZERO, Vector3(0.9, 0.5, 1.4), "hay").box(Vector3(0, 0.5, 0.1), Vector3(0.7, 0.35, 0.9), "hay").at(Vector3.ZERO)
	for t: Array in [[-2.7, 8.7], [2.7, 8.7], [9.0, 7.5], [-9.7, 7.9], [-1.9, 14.7], [1.9, 14.7]]:
		k.torch(Vector3(t[0], LOW, t[1]), 1.25)
	# What they grow for themselves, in the soil nobody asked for
	for g: Array in [[-15.6, 15.4, 4.2, 1.5, "field_green"], [-13.6, 17.2, 3.4, 1.0, "fresh_earth"], [10.6, 16.0, 4.6, 1.3, "field_green"], [9.4, 17.7, 3.6, 0.9, "field_gold"]]:
		k.box(Vector3(float(g[0]) + float(g[2]) / 2.0, LOW, float(g[1]) + float(g[3]) / 2.0), Vector3(g[2], 0.18, g[3]), "logs", g[4])
	k.crate(Vector3(15.8, LOW, 16.6), 0.55, 25.0).barrel(Vector3(-11.0, LOW, 16.2), 0.85, "water")
	for t: Array in [[19.6, 15.4, 2.8], [-19.8, 9.0, 3.0]]:
		k.autumn(Vector3(t[0], LOW, t[1]), t[2])
	# The rim: odd stones, low toward the camera so that nobody is ever behind them, higher at the sides
	IslandBuilder.wall(k, IslandBuilder.rim(0), ROCK, LOW, func(i: int) -> float:
		if IslandBuilder.rim_at(0, (i + 0.5) / IslandBuilder.STEPS).distance_to(Vector2(-3.5, 22.9)) < 1.1:
			return 0.0                         # the gutter runs out here
		var side: float = absf(i + 0.5 - IslandBuilder.STEPS / 2.0) / (IslandBuilder.STEPS / 2.0)
		return lerpf(0.34, 1.5, smoothstep(0.45, 0.8, side)) + [0.12, 0.0, 0.2, 0.05, 0.1][i * 3 % 5], 0.5, "wall", "wall_top")
	for s: float in [-1.0, 1.0]:
		IslandBuilder.tower(k, Vector2(s * 23.0, 11.5), ROCK, LOW + 3.0, 1.4, "wall", "wall_top", "thatch")
	return k


static func _tent(k: CitadelKit, p: Vector3, yaw: float, w: float, h: float) -> void:
	k.at(p, yaw)
	k.tent(Vector3.ZERO, w, 2.3, h, "tatter")
	k.drum(Vector3(0, 0, 1.2), 0.05, 0.04, h + 0.22, "logs", "", 5)
	k.drum(Vector3(0, 0, -1.15), 0.05, 0.04, h + 0.22, "logs", "", 5)
	k.box(Vector3(0, 0.02, 0.35), Vector3(0.72, 0.1, 1.6), "hay", "canvas")
	k.hang(Vector3(w * 0.28, h * 0.50, 1.18), w * 0.42, h * 0.46, "tatter", 0.8)
	k.at(Vector3.ZERO)


static func _cart(k: CitadelKit, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	k.box(Vector3(0, 0.42, 0), Vector3(1.7, 0.1, 1.0), "planks")
	for z: float in [-0.5, 0.5]:
		k.box(Vector3(0, 0.52, z), Vector3(1.7, 0.3, 0.07), "planks")
		k.at(p, yaw)
		for i: int in 8:
			var a: float = TAU * i / 8.0
			k.box(Vector3(0.1 + cos(a) * 0.32, 0.30 + sin(a) * 0.32, z * 1.2), Vector3(0.24, 0.12, 0.08), "dark_wood")
		k.box(Vector3(0.1, 0.34, z * 1.2), Vector3(0.12, 0.12, 0.12), "iron")
	k.box(Vector3(-1.4, 0.42, 0), Vector3(1.2, 0.08, 0.1), "logs")
	k.box(Vector3(0.2, 0.52, 0), Vector3(1.0, 0.34, 0.7), "coal", "coal")
	k.at(Vector3.ZERO)


static func _middle() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	var w: float = ThreeTerraceCitadel.HALF[1]
	var z0: float = ThreeTerraceCitadel.Z_MID_HIGH
	IslandBuilder.floor_of(k, 1, MID, "cobble")
	_retain(k, z0, MID, HIGH, ThreeTerraceCitadel.HALF[2], "ashlar", "marble", [[-14.8, -12.2, 0.4], [12.6, 14.8, 0.35]])
	# The square: laid stone, worn in a ring round the Pad
	k.floor_rect(Rect2(-3.6, -1.6, 7.2, 6.5), MID + 0.012, "flag", 0.96)
	k.floor_rect(Rect2(-9.2, 1.75, 18.0, 2.2), MID + 0.010, "flag", 0.9)
	# Rings round the Synthesis Pad: every way through this ward bends past it
	var pad: Vector2 = Vector2(0, 1.7)
	IslandBuilder.band(k, IslandBuilder.circle(pad, 2.2), IslandBuilder.circle(pad, 3.0), MID + 0.022, "cobble", 0.74)
	IslandBuilder.band(k, IslandBuilder.circle(pad, 3.0), IslandBuilder.circle(pad, 3.2), MID + 0.03, "wall_top", 0.95)
	k.patch(Vector2(-16.4, 3.4), 1.0, MID + 0.03, "grass", 121)
	k.patch(Vector2(16.4, -4.2), 0.8, MID + 0.03, "grass", 122)
	_spring(k, 3.4, z0, MID, 1.55, z0 + 1.0)
	# A tree they built round, with a bench
	k.drum(Vector3(9.4, MID, 3.6), 0.95, 0.95, 0.34, "wall", "wall_top", 10)
	k.patch(Vector2(9.4, 3.6), 0.75, MID + 0.36, "grass", 131)
	k.autumn(Vector3(9.4, MID + 0.3, 3.6), 3.0)
	# Market stall and the well
	k.box(Vector3(13.6, MID, 3.9), Vector3(2.2, 0.62, 0.7), "planks")
	for x: float in [-1.0, 1.0]:
		k.drum(Vector3(13.6 + x, MID, 3.5), 0.05, 0.05, 1.7, "logs", "", 5)
		k.drum(Vector3(13.6 + x, MID, 4.3), 0.05, 0.05, 1.35, "logs", "", 5)
	k.opens = true
	k.slope(Vector3(12.4, MID + 1.75, 3.35), Vector3(14.8, MID + 1.75, 3.35), Vector3(14.8, MID + 1.35, 4.5), Vector3(12.4, MID + 1.35, 4.5), "canvas_red", 0.25)
	k.opens = false
	for i: int in 5:
		k.box(Vector3(12.8 + i * 0.4, MID + 0.62, 3.9), Vector3(0.28, 0.14, 0.4), ["leaf_gold", "hay", "roof", "leaf", "bone"][i])
	k.barrel(Vector3(15.3, MID, 3.8)).crate(Vector3(16.1, MID, 3.9), 0.6, 14.0).crate(Vector3(15.9, MID, 3.1), 0.45, 40.0)
	k.box(Vector3(3.4, MID, 4.2), Vector3(1.7, 0.36, 0.45), "wall", "wall_top")
	k.box(Vector3(-3.6, MID, 4.3), Vector3(1.4, 0.36, 0.45), "wall", "wall_top")
	k.torch(Vector3(-3.4, MID, -1.6), 1.5).torch(Vector3(3.4, MID, 0.4), 1.5).torch(Vector3(-9.0, MID, 4.3), 1.4).torch(Vector3(8.0, MID, 4.4), 1.4)
	# The bastions: a round yard at each end, fuel on the smiths' side and herbs on the cooks'
	for s: float in [-1.0, 1.0]:
		IslandBuilder.band(k, IslandBuilder.bastion(s, 0.80), IslandBuilder.bastion(s, 0.96), MID + 0.016, "flag", 0.94)
		IslandBuilder.wall(k, IslandBuilder.bastion(s), ROCK, MID, func(i: int) -> float: return 1.0 + 0.12 * (i % 2), 0.55, "wall", "wall_top")
		IslandBuilder.tower(k, Vector2(s * 23.9, 0.0), ROCK, MID + 2.5, 1.35, "wall", "wall_top", "roof", "banner_blue")
		k.torch(Vector3(s * 19.8, MID, 3.4), 1.4)
	for i: int in 3:
		k.box(Vector3(-19.4, MID, -2.6 + i * 1.5), Vector3(2.6, 0.2, 0.95), "dark_wood", "field_green" if i != 1 else "leaf_gold")
	k.autumn(Vector3(-20.6, MID, 2.4), 2.8)
	for i: int in 3:
		for j: int in 3 - i:
			k.box(Vector3(19.2, MID + i * 0.34, -2.9 + (j + i * 0.5) * 0.4), Vector3(2.2, 0.32, 0.36), "logs")
	k.box(Vector3(19.4, MID, 0.2), Vector3(1.9, 0.5, 1.3), "planks", "coal")
	k.pine(Vector3(20.6, MID, 2.0), 2.9)
	return k


static func _keep() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	var z1: float = ThreeTerraceCitadel.Z_MID_HIGH
	IslandBuilder.floor_of(k, 2, HIGH, "marble")
	# Laid in rings, with a line of gold: somebody planned this one
	IslandBuilder.band(k, IslandBuilder.rim(2, 0.86), IslandBuilder.rim(2, 0.97), HIGH + 0.014, "ashlar", 1.05)
	IslandBuilder.band(k, IslandBuilder.rim(2, 0.845), IslandBuilder.rim(2, 0.86), HIGH + 0.02, "gold", 0.95)
	# Carpet from the stairs to the doors nobody wants to go through
	k.floor_rect(Rect2(-1.15, -10.6, 2.3, 5.3), HIGH + 0.02, "rug", 0.95)
	k.floor_rect(Rect2(-6.0, -6.3, 12.0, 0.9), HIGH + 0.012, "ashlar", 1.05)
	# The high wall stands at the far side, where it hides nobody
	IslandBuilder.wall(k, IslandBuilder.rim(2), ROCK, HIGH, func(i: int) -> float:
		var back: float = 1.0 - absf(i + 0.5 - IslandBuilder.STEPS / 2.0) / (IslandBuilder.STEPS / 2.0)
		return lerpf(0.9, 2.6, smoothstep(0.1, 0.55, back)), 0.8, "ashlar", "marble", true)
	IslandBuilder.dome(k, Vector3(0, HIGH, -17.0), 2.9)
	for s: float in [-1.0, 1.0]:
		IslandBuilder.tower(k, Vector2(s * 20.3, -11.2), ROCK, HIGH + 2.4, 1.35, "ashlar", "marble", "slate")
		IslandBuilder.tower(k, Vector2(s * 14.4, -18.4), ROCK, HIGH + 4.4, 1.7, "ashlar", "marble", "slate", "banner_red")
		IslandBuilder.tower(k, Vector2(s * 7.0, -20.6), ROCK, HIGH + 4.0, 1.25, "ashlar", "marble", "slate", "banner_blue")
		# Water that nobody drinks
		k.box(Vector3(s * 17.0, HIGH, -9.0), Vector3(1.7, 0.2, 4.4), "marble", "water")
		for z: float in [-12.2, -6.2]:
			k.drum(Vector3(s * 17.0, HIGH, z), 0.42, 0.34, 0.5, "marble", "fresh_earth", 8)
			k.drum(Vector3(s * 17.0, HIGH + 0.5, z), 0.42, 0.0, 1.5, "leaf", "", 7)
		# Banners down the front of the terrace, where the courtyard has to look at them
		for x: float in [3.6, 9.6]:
			k.box(Vector3(s * (x + 1.6), HIGH - 0.12, z1 + 0.62), Vector3(1.3, 0.08, 0.08), "gold")
			k.hang(Vector3(s * (x + 1.6), HIGH - 0.12, z1 + 0.64), 1.1, 1.9, "banner_red" if x < 5.0 else "banner_blue", 0.45)
		k.brazier(Vector3(s * 2.45, HIGH + 0.02, -5.9), 1.0)
		k.drum(Vector3(s * 7.6, HIGH, -5.7), 0.42, 0.34, 0.5, "marble", "fresh_earth", 8)
		k.drum(Vector3(s * 7.6, HIGH + 0.5, -5.7), 0.42, 0.0, 1.25, "leaf", "", 7)
		k.drum(Vector3(s * 14.2, HIGH, -5.9), 0.42, 0.34, 0.5, "marble", "fresh_earth", 8)
		k.drum(Vector3(s * 14.2, HIGH + 0.5, -5.9), 0.42, 0.0, 1.25, "leaf", "", 7)
	return k

