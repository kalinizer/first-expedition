class_name TerraceBuilder extends RefCounted
## Ground, walls, stairs and the country around: everything that never changes during a game.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
const VALLEY: float = -6.5


static func build(host: Node3D) -> Array[CitadelKit]:
	var out: Array[CitadelKit] = [_lower(), _middle(), _keep()]
	for k: CitadelKit in out:
		host.add_child(k.node())
	var land: CitadelKit = _country()
	host.add_child(land.node(false))
	var woods: CitadelKit = _woods()
	host.add_child(woods.node())
	out.append(land)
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
	k.floor_rect(Rect2(-w, z0, w * 2.0, ThreeTerraceCitadel.Z_FRONT - z0), LOW, "dirt")
	_retain(k, z0, LOW, MID, w, "wall", "wall_top", [[-17.6, -11.6, 0.7], [-5.6, -4.1, 0.55], [8.2, 12.0, 0.8], [15.0, 17.6, 0.6]])
	# Mud and trodden ways: nobody paved anything down here
	for r: Array in [[-1.7, 8.0, 3.0, 7.0], [-9.6, 8.3, 9.0, 1.7], [0.9, 8.0, 9.4, 1.3], [8.6, 8.0, 1.8, 5.9]]:
		k.floor_rect(Rect2(r[0], r[1], r[2], r[3]), 0.012 + float(r[2]) * 0.0004, "path", 0.94)
	var bare: Array = [[-5.6, 12.0, 2.5, "mud", 1.15], [-9.2, 13.8, 1.2, "mud", 1.0], [0.4, 12.6, 1.1, "mud", 1.05], [9.4, 14.2, 1.0, "mud", 1.0], [-16.6, 9.4, 1.0, "mud", 1.0]]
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
	for x: float in [-3.0, -0.6]:
		pass
	k.drum(Vector3(-16.8, LOW, 10.6), 0.05, 0.05, 1.7, "logs", "", 5)
	k.drum(Vector3(-14.9, LOW, 14.4), 0.05, 0.05, 1.7, "logs", "", 5)
	for i: int in 4:
		var p: Vector3 = Vector3(-16.8, 1.62, 10.6).lerp(Vector3(-14.9, 1.62, 14.4), (i + 0.7) / 4.5)
		k.hang(p, 0.55, 0.62, ["linen", "tatter", "canvas_red", "linen"][i], 1.0)
	_spring(k, -3.5, z0, LOW, 1.45, 14.95)
	for z: float in [9.0, 12.0]:
		k.box(Vector3(-3.5, 0.06, z), Vector3(0.95, 0.07, 1.1), "planks")
	# Clutter
	for c: Array in [[9.9, 6.3, 0.7, 12.0], [10.7, 6.1, 0.55, -20.0], [10.2, 6.9, 0.45, 40.0], [-10.6, 14.4, 0.6, 15.0], [-17.3, 11.6, 0.55, 30.0], [9.2, 14.5, 0.6, 8.0]]:
		k.crate(Vector3(c[0], LOW, c[1]), c[2], c[3])
	k.barrel(Vector3(11.6, LOW, 6.3)).barrel(Vector3(12.4, LOW, 6.1), 0.9).barrel(Vector3(-2.7, LOW, 6.0), 0.9, "water").barrel(Vector3(-10.0, LOW, 13.9), 0.85)
	_cart(k, Vector3(14.9, LOW, 6.3), 8.0)
	k.at(Vector3(17.0, LOW, 8.0), 10.0).box(Vector3.ZERO, Vector3(0.9, 0.5, 1.4), "hay").box(Vector3(0, 0.5, 0.1), Vector3(0.7, 0.35, 0.9), "hay").at(Vector3.ZERO)
	for t: Array in [[-2.7, 8.7], [2.7, 8.7], [9.0, 7.5], [-9.7, 7.9], [-1.9, 14.7], [1.9, 14.7]]:
		k.torch(Vector3(t[0], LOW, t[1]), 1.25)
	# The front edge: a parapet of odd stones, and the gate where the road comes up
	for s: float in [-1.0, 1.0]:
		for i: int in 11:
			var x: float = s * (2.2 + i * 1.45 + 0.7)
			var h: float = [0.55, 0.42, 0.62, 0.3, 0.5][(i * 3 + int(s)) % 5]
			k.box(Vector3(x, LOW, 15.1), Vector3(1.42, h, 0.42), "moss_wall" if i % 4 == 1 else "wall", "wall_top", 0.0, 0.7)
		k.box(Vector3(s * 1.9, LOW, 15.1), Vector3(0.6, 1.1, 0.6), "wall", "wall_top")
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
	var z1: float = ThreeTerraceCitadel.Z_LOW_MID
	k.floor_rect(Rect2(-w - 1.0, z0, w * 2.0 + 2.0, z1 - z0), MID, "cobble")
	_retain(k, z0, MID, HIGH, ThreeTerraceCitadel.HALF[2], "ashlar", "marble", [[-14.8, -12.2, 0.4], [12.6, 14.8, 0.35]])
	# The square: laid stone, worn in a ring round the Pad
	k.floor_rect(Rect2(-3.6, -1.6, 7.2, 6.5), MID + 0.012, "flag", 0.96)
	k.floor_rect(Rect2(-9.2, 1.75, 18.0, 2.2), MID + 0.010, "flag", 0.9)
	for i: int in 12:
		var a: float = TAU * i / 12.0
		k.patch(Vector2(cos(a) * 2.95, 1.7 + sin(a) * 2.95), 0.62, MID + 0.02 + i * 0.0006, "path", 80 + i, 0.88)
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
	k.bunting(Vector3(-2.4, MID + 1.6, 4.9), Vector3(-9.0, MID + 1.7, 4.5), ["canvas_red", "banner_blue", "linen"], 11)
	k.bunting(Vector3(2.4, MID + 1.6, 4.9), Vector3(8.0, MID + 1.7, 4.5), ["banner_blue", "canvas_red", "linen"], 9)
	# Side cliffs
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (w + 1.4), VALLEY, 0.0), Vector3(0.9, MID - VALLEY + 0.62, 10.6), "cliff", "wall_top", 0.0, 0.35)
	return k


static func _keep() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	var w: float = ThreeTerraceCitadel.HALF[2]
	var z0: float = ThreeTerraceCitadel.Z_BACK
	var z1: float = ThreeTerraceCitadel.Z_MID_HIGH
	k.floor_rect(Rect2(-w, z0, w * 2.0, z1 - z0), HIGH, "marble")
	# Carpet from the stairs to the doors nobody wants to go through
	k.floor_rect(Rect2(-1.15, -10.6, 2.3, 5.3), HIGH + 0.02, "rug", 0.95)
	k.floor_rect(Rect2(-6.0, -6.3, 12.0, 0.9), HIGH + 0.012, "ashlar", 1.05)
	# Fortress wall with battlements, two towers, banners
	var top: float = HIGH + 2.6
	k.box(Vector3(0, VALLEY, z0 - 0.45), Vector3(w * 2.0 + 1.6, top - VALLEY, 0.9), "ashlar", "marble", 0.0, 0.35)
	for i: int in 22:
		k.box(Vector3(-w + 0.4 + i * (w * 2.0 - 0.8) / 21.0, top, z0 - 0.2), Vector3(0.72, 0.5, 0.4), "ashlar", "marble")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (w + 0.35), VALLEY, -9.6), Vector3(0.9, HIGH - VALLEY + 0.95, 9.6), "ashlar", "marble", 0.0, 0.35)
		for i: int in 6:
			k.box(Vector3(s * (w + 0.35), HIGH + 0.95, -13.2 + i * 1.5), Vector3(0.6, 0.4, 0.7), "ashlar", "marble")
		var t: Vector3 = Vector3(s * (w + 0.1), VALLEY, z0 - 0.3)
		k.drum(t, 1.9, 1.55, HIGH + 4.2 - VALLEY, "ashlar", "marble", 10)
		k.drum(t + Vector3(0, HIGH + 4.2 - VALLEY, 0), 1.85, 1.85, 0.4, "ashlar", "marble", 10)
		k.drum(t + Vector3(0, HIGH + 4.6 - VALLEY, 0), 1.75, 0.0, 2.3, "slate", "", 10)
		k.flag(t + Vector3(0, HIGH + 6.7 - VALLEY, 0), 1.6, "banner_red", 1.3, 0.8)
		k.pane(Vector3(s * (w + 0.1) - s * 0.35, HIGH + 2.4, z0 + 1.28), 0.42, 0.8)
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


static func _country() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 0.0
	k.floor_rect(Rect2(-90, -80, 180, 130), VALLEY, "grass", 0.80)
	# The crag
	var rng: DeterministicStream = DeterministicStream.new(4812)
	k.box(Vector3(0, VALLEY, 15.25), Vector3(37.0, -VALLEY + 0.02, 0.6), "cliff", "wall_top", 0.0, 0.3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 18.45, VALLEY, 10.0), Vector3(0.9, -VALLEY + 0.55, 10.8), "cliff", "wall_top", 0.0, 0.35)
	for i: int in 64:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = rng.range_f(-17.0, 16.0)
		var x: float = side * rng.range_f(18.8, 21.5) if i < 44 else rng.range_f(-18.0, 18.0)
		if i >= 44:
			z = rng.range_f(16.0, 18.0)
		k.rock(Vector3(x, VALLEY - 0.3, z), rng.range_f(1.2, 3.0) * (1.15 if i % 3 == 0 else 0.8), 400 + i)
	# River, with a bridge and a mill
	var bends: Array[Vector3] = []
	for i: int in 26:
		var z: float = -62.0 + i * 4.2
		bends.append(Vector3(-29.0 + sin(z * 0.11) * 4.5 - z * 0.10, VALLEY + 0.10, z))
	for i: int in bends.size() - 1:
		k.stream(bends[i], bends[i + 1] + (bends[i + 1] - bends[i]) * 0.06, 4.6)
		k.quad(bends[i + 1] + Vector3(-3.0, -0.05, 0.3), bends[i] + Vector3(-3.0, -0.05, -0.3), bends[i] + Vector3(3.0, -0.05, -0.3), bends[i + 1] + Vector3(3.0, -0.05, 0.3), "path",
			[Vector2(0, 4), Vector2.ZERO, Vector2(6, 0), Vector2(6, 4)], 0.9, 0.9)
	# Fields and farms, some of them empty
	for f: Array in [[24, -6, 9, 7, "field_gold"], [34, -7, 7, 8, "field_green"], [25, 3, 8, 6, "field_green"], [35, 3, 9, 7, "field_gold"], [23, -17, 10, 8, "field_green"],
			[-46, -14, 9, 8, "field_gold"], [-47, -3, 8, 8, "field_green"], [-43, 7, 8, 7, "field_gold"], [30, -30, 11, 8, "field_gold"], [12, -36, 10, 8, "field_green"], [-14, -38, 11, 7, "field_gold"]]:
		k.floor_rect(Rect2(f[0], f[1], f[2], f[3]), VALLEY + 0.04, f[4], 0.86)
	for h: Array in [[33.0, -1.0, 12.0], [31.5, 11.5, -20.0], [22.4, -9.2, 40.0], [-39.0, -5.0, -30.0], [-37.5, 4.5, 15.0], [9.0, -33.0, 5.0], [-2.0, -34.0, -12.0], [27.0, -21.0, 25.0]]:
		_farm(k, Vector3(h[0], VALLEY, h[1]), h[2])
	# The road that climbs to the front gate
	for i: int in 16:
		var a: Vector3 = Vector3(-1.3 + sin(i * 0.5) * 3.2 * smoothstep(2.0, 8.0, i), VALLEY + 0.05, 17.5 + i * 2.2)
		k.floor_rect(Rect2(a.x, a.z, 3.0, 2.5), a.y + i * 0.001, "path", 0.92)
	# Hills, then mountains
	for m: Array in [[-52, -48, 17, 11], [-34, -56, 20, 15], [-12, -60, 18, 13], [10, -58, 21, 17], [33, -54, 18, 12], [54, -46, 19, 14], [60, -20, 14, 8], [-64, -22, 15, 9]]:
		k.drum(Vector3(m[0], VALLEY - 0.5, m[1]), m[2], float(m[2]) * 0.42, float(m[3]) * 0.6, "forest", "cliff", 9)
		k.drum(Vector3(m[0], VALLEY - 0.5 + float(m[3]) * 0.6, m[1]), float(m[2]) * 0.44, 0.0, float(m[3]) * 0.55, "cliff", "", 9)
	return k


static func _farm(k: CitadelKit, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	k.box(Vector3.ZERO, Vector3(3.0, 1.5, 2.2), "linen")
	k.tent(Vector3(0, 1.45, 0), 3.5, 2.5, 1.2, "thatch")
	k.box(Vector3(1.0, 1.5, -0.4), Vector3(0.45, 1.5, 0.45), "wall")
	k.at(Vector3.ZERO)
	var q: Vector3 = p + Vector3(0, 0.45, 1.35)
	k.box(q, Vector3(0.5, 0.6, 0.05), "window")
	k.box(q + Vector3(0.9, 0, 0), Vector3(0.5, 0.6, 0.05), "window")
	k.lamps.append({"at": q + Vector3(0.4, 0.3, 0.3), "reach": 3.0, "color": Color("ffb860"), "strength": 0.35, "always": false})


static func _woods() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 0.0
	var rng: DeterministicStream = DeterministicStream.new(1935)
	for i: int in 230:
		var p: Vector2 = Vector2(rng.range_f(-56, 56), rng.range_f(-46, 26))
		var river: float = -29.0 + sin(p.y * 0.11) * 4.5 - p.y * 0.10
		if absf(p.x) < 21.5 and p.y > -18.5 and p.y < 19.0 or absf(p.x - river) < 4.6 or p.x > 21.0 and p.x < 45.0 and p.y > -19.0 and p.y < 11.0 or p.x < -36.0 and p.x > -50.0 and p.y > -16.0 and p.y < 15.0:
			continue
		if absf(p.x) < 6.0 and p.y > 16.0:
			continue
		if i % 6 == 0:
			k.autumn(Vector3(p.x, VALLEY, p.y), rng.range_f(3.6, 5.0))
		else:
			k.pine(Vector3(p.x, VALLEY, p.y), rng.range_f(3.4, 6.4))
	# A few that found soil on the ledges
	k.pine(Vector3(-17.2, 2.2, -4.0), 2.6)
	k.pine(Vector3(17.2, 2.2, -3.4), 3.0)
	k.autumn(Vector3(17.3, 0, 13.9), 2.6)
	k.autumn(Vector3(-17.2, 0, 5.9), 2.4)
	return k
