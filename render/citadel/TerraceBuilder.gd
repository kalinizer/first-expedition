class_name TerraceBuilder extends RefCounted
## The three wards of the floating island, their walls and stairs: everything that never changes during a game.
## IslandBuilder has the outline and the rock. Down here is what lies on it, and it gets better kept with every step up.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
## The upper wards were drawn round the middle of the world, and stand here now.
const MID_AT: Vector3 = Vector3(21, 0, -21)
const HIGH_AT: Vector3 = Vector3(-19, 0, -14.5)


static func build(host: Node3D) -> Array[CitadelKit]:
	var out: Array[CitadelKit] = [_lower(), _middle(), _keep()]
	for k: CitadelKit in out:
		host.add_child(k.node())
	host.add_child(IslandBuilder.rock().node(false))
	return out


static func _lower() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	IslandBuilder.ring_floor(k, 0, LOW, "flag")
	# Somebody paved this ward once. Where people live now it has been walked back to earth
	IslandBuilder.disc(k, Vector2(0, 10.4), 18.9, LOW + 0.008, "dirt", 1.0, 0.47)
	# Mud and trodden ways: nobody paved anything down here
	for r: Array in [[-1.7, 8.0, 3.0, 9.4], [-9.6, 8.3, 9.0, 1.7], [0.9, 8.0, 9.4, 1.3], [8.6, 8.0, 1.8, 5.9]]:
		k.floor_rect(Rect2(r[0], r[1], r[2], r[3]), 0.012 + float(r[2]) * 0.0004, "path", 0.94)
	for i: int in 5:                       # the way to the stairs
		k.patch(Vector2(0.8, 8.0).lerp(Vector2(7.6, 1.6), i / 4.0), 1.7, 0.016 + i * 0.001, "path", 40 + i, 0.94)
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
	# Clutter
	for c: Array in [[9.9, 6.3, 0.7, 12.0], [10.7, 6.1, 0.55, -20.0], [10.2, 6.9, 0.45, 40.0], [-10.6, 14.4, 0.6, 15.0], [-17.3, 11.6, 0.55, 30.0], [9.2, 14.5, 0.6, 8.0]]:
		k.crate(Vector3(c[0], LOW, c[1]), c[2], c[3])
	k.barrel(Vector3(11.6, LOW, 6.3)).barrel(Vector3(12.4, LOW, 6.1), 0.9).barrel(Vector3(-2.7, LOW, 6.0), 0.9, "water").barrel(Vector3(-10.0, LOW, 13.9), 0.85)
	_cart(k, Vector3(14.9, LOW, 6.3), 8.0)
	k.at(Vector3(17.0, LOW, 8.0), 10.0).box(Vector3.ZERO, Vector3(0.9, 0.5, 1.4), "hay").box(Vector3(0, 0.5, 0.1), Vector3(0.7, 0.35, 0.9), "hay").at(Vector3.ZERO)
	for t: Array in [[-2.7, 8.7], [2.7, 8.7], [9.0, 7.5], [-9.7, 7.9], [-1.9, 14.7], [1.9, 14.7]]:
		k.torch(Vector3(t[0], LOW, t[1]), 1.25)
	# What they grow for themselves, in the soil nobody asked for
	for g: Array in [[-17.4, 17.0, 4.2, 1.5, "field_green"], [-16.0, 19.4, 3.4, 1.0, "fresh_earth"], [12.6, 16.6, 4.6, 1.3, "field_green"], [12.0, 18.8, 3.6, 0.9, "field_gold"]]:
		k.box(Vector3(float(g[0]) + float(g[2]) / 2.0, LOW, float(g[1]) + float(g[3]) / 2.0), Vector3(g[2], 0.18, g[3]), "logs", g[4])
	k.crate(Vector3(17.4, LOW, 16.6), 0.55, 25.0).barrel(Vector3(-12.6, LOW, 18.0), 0.85, "water")
	# The round plaza. Nothing is sold here and nobody trains here. The lanterns come later, one at a time
	var c: Vector2 = ThreeTerraceCitadel.LANTERN_PLAZA
	IslandBuilder.plaza(k, c, 7.9, LOW + 0.03, "flag", "wall_top", 0.95)
	IslandBuilder.shrine(k, Vector3(c.x, LOW + 0.03, c.y), 1.5)
	# Houses along the high wall, built for people who never came back to them
	for h: Array in [[-16.4, 1.6, 52.0], [-12.8, -2.0, 34.0], [-8.2, -4.4, 18.0], [-3.0, -5.6, 5.0], [2.4, -5.4, -8.0], [18.6, 4.0, -66.0]]:
		_shut_house(k, Vector3(h[0], LOW, h[1]), h[2], "thatch", "moss_wall")
	for t: Array in [[-18.6, 5.0, 3.0], [-10.4, -0.2, 2.6], [-5.6, -1.6, 3.2], [-0.4, -2.2, 2.7], [19.2, 20.0, 2.9], [-18.8, 22.4, 3.2], [13.4, 27.4, 2.8], [-13.0, 28.0, 2.9]]:
		k.autumn(Vector3(t[0], LOW, t[1]), t[2])
	IslandBuilder.ring_wall(k, 0, LOW, 7.4, "wall", "wall_top")
	IslandBuilder.flight(k, 0, "wall")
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
	IslandBuilder.ring_floor(k, 1, MID, "cobble")
	k.from(MID_AT)
	# The square: laid stone, worn in a ring round the Pad
	k.floor_rect(Rect2(-3.6, -1.6, 7.2, 6.5), MID + 0.012, "flag", 0.96)
	k.floor_rect(Rect2(-9.2, 1.75, 18.0, 2.2), MID + 0.010, "flag", 0.9)
	# Rings round the Synthesis Pad: every way through this ward bends past it
	var pad: Vector2 = Vector2(0, 1.7)
	IslandBuilder.band(k, IslandBuilder.circle(pad, 2.2), IslandBuilder.circle(pad, 3.0), MID + 0.022, "cobble", 0.74)
	IslandBuilder.band(k, IslandBuilder.circle(pad, 3.0), IslandBuilder.circle(pad, 3.2), MID + 0.03, "wall_top", 0.95)
	k.patch(Vector2(-16.4, 3.4), 1.0, MID + 0.03, "grass", 121)
	k.patch(Vector2(16.4, -4.2), 0.8, MID + 0.03, "grass", 122)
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
	# Behind the workshops: fuel on the smiths' side, herbs on the cooks'
	for i: int in 3:
		k.box(Vector3(-11.4 + i * 1.3, MID, -8.6), Vector3(0.95, 0.2, 3.0), "dark_wood", "field_green" if i != 1 else "leaf_gold")
	for x: float in [9.0, 12.2]:
		for i: int in 3:
			for j: int in 3 - i:
				k.box(Vector3(x, MID + i * 0.34, -8.6 + (j + i * 0.5) * 0.4), Vector3(2.4, 0.32, 0.36), "logs")
	k.box(Vector3(6.2, MID, -8.4), Vector3(1.9, 0.5, 1.3), "planks", "coal")
	# The market square, with its well. Three stalls' worth of ground and one stall
	IslandBuilder.plaza(k, Vector2(3.4, 11.4), 5.0, MID + 0.02, "flag", "wall_top", 0.98)
	k.drum(Vector3(3.4, MID, 11.4), 1.5, 1.5, 0.5, "wall", "wall_top", 14)
	k.drum(Vector3(3.4, MID + 0.5, 11.4), 1.2, 1.2, 0.02, "water", "water", 14)
	k.drum(Vector3(3.4, MID + 0.5, 11.4), 0.3, 0.22, 1.5, "ashlar", "marble", 8)
	for h: Array in [[-3.4, -13.6, 14.0], [2.8, -14.0, -10.0], [-13.6, -10.0, 48.0], [14.4, -9.2, -56.0], [13.6, 9.8, -128.0]]:
		_shut_house(k, Vector3(h[0], MID, h[1]), h[2], "roof", "wall")
	for t: Array in [[-8.4, -12.4, 3.4], [-0.4, -11.4, 2.8], [7.6, -12.6, 3.6], [11.4, -11.2, 3.0], [-14.0, 6.6, 3.0], [9.6, 13.0, 3.1], [-3.4, 15.2, 2.6]]:
		k.pine(Vector3(t[0], MID, t[1]), t[2])
	for t: Array in [[-6.8, 13.4], [-12.6, 9.4], [8.6, 7.6]]:
		k.torch(Vector3(t[0], MID, t[1]), 1.5)
	k.from(Vector3.ZERO)
	IslandBuilder.ring_wall(k, 1, MID, 7.4, "wall", "marble")
	IslandBuilder.flight(k, 1, "ashlar")
	return k


static func _keep() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	IslandBuilder.ring_floor(k, 2, HIGH, "marble")
	k.from(HIGH_AT)
	# Carpet from the stairs to the doors nobody wants to go through
	k.floor_rect(Rect2(-1.15, -10.6, 2.3, 5.3), HIGH + 0.02, "rug", 0.95)
	k.floor_rect(Rect2(-6.0, -6.3, 12.0, 0.9), HIGH + 0.012, "ashlar", 1.05)
	# The hall nobody below has seen the inside of
	IslandBuilder.dome(k, Vector3(0, HIGH, -18.6), 3.7)
	IslandBuilder.plaza(k, Vector2(-1.0, 1.2), 5.2, HIGH + 0.02, "ashlar", "gold", 1.05)
	k.drum(Vector3(-1.0, HIGH, 1.2), 1.3, 1.1, 0.5, "marble", "marble", 12)
	k.drum(Vector3(-1.0, HIGH + 0.5, 1.2), 0.42, 0.34, 1.7, "ashlar", "gold", 8)
	for s: float in [-1.0, 1.0]:
		k.brazier(Vector3(s * 2.45, HIGH + 0.02, -5.9), 1.0)
		# Water that nobody drinks, and hedges cut every week
		k.box(Vector3(s * 9.4, HIGH, 0.4 if s < 0.0 else 3.2), Vector3(4.2, 0.2, 1.6), "marble", "water")
		for z: float in [-16.4, -19.6, -22.4]:
			k.drum(Vector3(s * (6.2 + (z + 16.4) * 0.12), HIGH, z), 0.42, 0.34, 0.5, "marble", "fresh_earth", 8)
			k.drum(Vector3(s * (6.2 + (z + 16.4) * 0.12), HIGH + 0.5, z), 0.44, 0.0, 1.7, "leaf", "", 7)
		_shut_house(k, Vector3(s * 10.4, HIGH, -17.6), -s * 34.0, "slate", "ashlar")
		k.drum(Vector3(s * 7.6, HIGH, -5.7), 0.42, 0.34, 0.5, "marble", "fresh_earth", 8)
		k.drum(Vector3(s * 7.6, HIGH + 0.5, -5.7), 0.42, 0.0, 1.25, "leaf", "", 7)
	k.from(Vector3.ZERO)
	IslandBuilder.ring_wall(k, 2, HIGH, 8.0, "ashlar", "marble", "banner_red")
	return k


## A small house with its shutters closed. No lamp: nobody has lit one for a long time.
static func _shut_house(k: CitadelKit, p: Vector3, yaw: float, roof: String, stone: String) -> void:
	var keep: Vector3 = k.origin
	k.from(Vector3.ZERO)
	k.at(keep + p, yaw)
	k.box(Vector3.ZERO, Vector3(3.0, 1.9, 2.2), stone, "", 0.0, 0.6)
	k.at(keep + p + Vector3(0, 1.85, 0), yaw + 90.0).tent(Vector3.ZERO, 2.8, 3.5, 1.15, roof)
	k.at(keep + p, yaw)
	k.box(Vector3(0, 0, 1.1), Vector3(0.62, 1.15, 0.08), "dark_wood")
	for x: float in [-0.95, 0.95]:
		k.box(Vector3(x, 0.75, 1.1), Vector3(0.5, 0.55, 0.06), "dark", "")
	k.box(Vector3(0.9, 2.1, -0.4), Vector3(0.4, 1.3, 0.4), stone, "dark")
	k.from(keep)
