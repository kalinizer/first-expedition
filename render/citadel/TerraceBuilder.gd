class_name TerraceBuilder extends RefCounted
## Ground, walls, stairs, the outskirts and the country around: everything that never changes during a game.
## What people can bump into here is listed again in ThreeTerraceCitadel.WALLS and ROUND.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
const VALLEY: float = -7.0
const RUN: float = ThreeTerraceCitadel.STAIR_RUN
const FRONT: float = ThreeTerraceCitadel.Z_FRONT


static func build(host: Node3D) -> Array[CitadelKit]:
	var out: Array[CitadelKit] = [_lower(), _middle(), _keep(), _outskirts()]
	for i: int in out.size():
		out[i].zone = i
		host.add_child(out[i].node())
	var land: CitadelKit = _country()
	land.zone = CitadelKit.Zone.FAR
	host.add_child(land.node(false))
	var woods: CitadelKit = _woods()
	woods.zone = CitadelKit.Zone.FAR
	host.add_child(woods.node())
	out.append(land)
	return out


# ------------------------------------------------------------------ shared pieces

## A retaining wall with a lip, buttresses and a gap for the stairs.
static func _retain(k: CitadelKit, z: float, from: float, to: float, half: float, tile: String, lip: String, moss: Array) -> void:
	var gap: float = ThreeTerraceCitadel.STAIR_WIDTH / 2.0
	var tall: float = to - from
	for s: float in [-1.0, 1.0]:
		var mid_x: float = s * (gap + half) / 2.0
		var length: float = half - gap
		k.box(Vector3(mid_x, from, z + 0.1), Vector3(length, tall, 0.4), tile, lip, 0.0, 0.5)
		k.box(Vector3(mid_x, to - 0.02, z + 0.1), Vector3(length, 0.42, 0.6), lip)
		k.box(Vector3(mid_x, from, z + 0.36), Vector3(length, 0.5, 0.5), tile, lip, 0.0, 0.5)
		var n: int = roundi(length / 4.4)
		for i: int in n:
			var x: float = s * (gap + 2.6 + i * (length - 3.6) / maxf(1.0, n - 1))
			k.box(Vector3(x, from, z + 0.5), Vector3(0.9, tall * 0.84, 0.6), tile, lip, 0.0, 0.5)
		# Newel posts with a fire on each, and the cheeks of the stairs stepping down with them
		k.box(Vector3(s * (gap + 0.5), from, z + 0.3), Vector3(1.05, tall + 1.0, 1.05), tile, lip, 0.0, 0.55)
		k.box(Vector3(s * (gap + 0.5), to + 1.0, z + 0.3), Vector3(1.3, 0.2, 1.3), lip)
		k.put(Vector3(s * (gap + 0.5), to + 1.2, z + 0.3)).brazier(Vector3(0, -0.3, 0), 0.75)
		k.done()
		for i: int in 6:
			var h: float = tall * (1.0 - (i + 0.5) / 6.0) + 0.55
			k.box(Vector3(s * (gap + 0.25), from, z + 0.9 + i * (RUN - 0.6) / 6.0), Vector3(0.5, h, (RUN - 0.6) / 6.0 + 0.02), tile, lip, 0.0, 0.55)
		k.box(Vector3(s * (gap + 0.3), from, z + RUN + 0.2), Vector3(0.8, 1.3, 0.8), tile, lip, 0.0, 0.6)
	for m: Array in moss:
		k.quad(Vector3(m[0], from, z + 0.32), Vector3(m[0], from + tall * float(m[2]), z + 0.32), Vector3(m[1], from + tall * float(m[2]), z + 0.32), Vector3(m[1], from, z + 0.32),
			"ivy" if tile == "ashlar" else "moss_wall", [Vector2(m[0], tall), Vector2(m[0], 0), Vector2(m[1], 0), Vector2(m[1], tall)], 0.5, 0.9)
	k.stairs(Vector3(0, from, z + RUN), ThreeTerraceCitadel.STAIR_WIDTH, tall, RUN, 10, tile)


## A round tower with a roof, a window and a flag. top is where the roof begins.
static func _tower(k: CitadelKit, p: Vector3, r: float, top: float, tile: String, lip: String, roof: String, banner: String) -> void:
	k.drum(p, r * 1.18, r, top - p.y, tile, lip, 10)
	k.drum(Vector3(p.x, top, p.z), r * 1.2, r * 1.2, 0.5, tile, lip, 10)
	k.drum(Vector3(p.x, top + 0.5, p.z), r * 1.3, 0.0, r * 1.9, roof, "", 10)
	k.flag(Vector3(p.x, top + 0.2 + r * 1.9, p.z), 1.7, banner, 1.5, 0.95)


## Water from a pipe in a wall into a stone basin.
static func _spring(k: CitadelKit, p: Vector3) -> void:
	k.put(p)
	k.drum(Vector3(0, 1.3, 0.4), 0.16, 0.16, 0.22, "iron", "dark", 6)
	k.stream(Vector3(0, 1.45, 0.5), Vector3(0, 0.3, 0.95), 0.3)
	k.fire(Vector3(0, 0.3, 1.05), "spray")
	k.box(Vector3(0, 0, 1.15), Vector3(2.2, 0.3, 1.3), "wall", "water")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.15, 0, 1.15), Vector3(0.22, 0.44, 1.6), "wall", "wall_top")
	k.box(Vector3(0, 0, 1.86), Vector3(2.5, 0.44, 0.2), "wall", "wall_top")
	k.done()


## A lamp on a post, taller than the people who walk under it.
static func _lamps(k: CitadelKit, y: float, places: Array, h: float = 2.0) -> void:
	for t: Array in places:
		k.put(Vector3(t[0], y, t[1])).torch(Vector3.ZERO, h)
	k.done()


static func _tent(k: CitadelKit, p: Vector3, yaw: float, w: float, h: float, tile: String = "tatter") -> void:
	k.put(p, yaw)
	k.tent(Vector3.ZERO, w, 2.3, h, tile)
	for z: float in [1.2, -1.15]:
		k.drum(Vector3(0, 0, z), 0.05, 0.04, h + 0.22, "logs", "", 5)
	k.box(Vector3(0, 0.02, 0.35), Vector3(0.72, 0.1, 1.6), "hay", "canvas")
	k.hang(Vector3(w * 0.28, h * 0.50, 1.18), w * 0.42, h * 0.46, tile, 0.8)
	k.done()


static func _cart(k: CitadelKit, p: Vector3, yaw: float, load_tile: String) -> void:
	k.put(p, yaw)
	k.box(Vector3(0, 0.42, 0), Vector3(1.7, 0.1, 1.0), "planks")
	for z: float in [-0.5, 0.5]:
		k.box(Vector3(0, 0.52, z), Vector3(1.7, 0.3, 0.07), "planks")
		for i: int in 8:
			var a: float = TAU * i / 8.0
			k.box(Vector3(0.1 + cos(a) * 0.32, 0.26 + sin(a) * 0.32, z * 1.2), Vector3(0.24, 0.12, 0.08), "dark_wood")
		k.box(Vector3(0.1, 0.3, z * 1.2), Vector3(0.12, 0.12, 0.12), "iron")
	k.box(Vector3(-1.4, 0.42, 0), Vector3(1.2, 0.08, 0.1), "logs")
	k.box(Vector3(0.1, 0.52, 0), Vector3(1.4, 0.42, 0.84), load_tile, load_tile)
	k.done()


static func _tree(k: CitadelKit, x: float, y: float, z: float, h: float, gold: bool = true) -> void:
	if gold:
		k.autumn(Vector3(x, y, z), h)
	else:
		k.pine(Vector3(x, y, z), h)


# ------------------------------------------------------------------ lower courtyard

static func _lower() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 2.2
	var w: float = ThreeTerraceCitadel.HALF[0]
	var z0: float = ThreeTerraceCitadel.Z_LOW_MID
	k.floor_rect(Rect2(-w, z0, w * 2.0, FRONT - z0), LOW, "dirt")
	_retain(k, z0, LOW, MID, w, "wall", "wall_top", [[-29.4, -20.0, 0.75], [-6.0, -4.6, 0.55], [7.0, 14.0, 0.7], [25.0, 29.6, 0.6]])
	# Grass where nobody walks, then the ways everybody does
	var green: Array = [[-23.0, 12.2, 5.6, "grass"], [-28.0, 16.5, 2.2, "grass"], [-19.8, 17.4, 1.7, "grass"], [6.6, 16.3, 1.6, "grass"], [28.2, 27.0, 1.5, "grass"], [-8.4, 26.6, 1.6, "grass"],
		[-28.4, 27.0, 1.5, "grass"], [14.4, 11.0, 1.8, "grass"], [6.6, 27.0, 1.2, "grass"], [28.6, 15.4, 1.3, "grass"], [-9.0, 15.6, 1.2, "flowers"]]
	for i: int in green.size():
		k.patch(Vector2(green[i][0], green[i][1]), green[i][2], 0.014 + i * 0.001, green[i][3], 100 + i, 1.02)
	k.trail([Vector3(-28.4, 0.028, 17.2), Vector3(-19.0, 0.028, 16.8), Vector3(-6.0, 0.028, 16.6), Vector3(6.0, 0.028, 16.6), Vector3(20.0, 0.028, 16.2), Vector3(28.8, 0.028, 16.2)] as Array[Vector3], 2.7, "path", 11)
	k.trail([Vector3(-20.5, 0.030, 22.6), Vector3(-10.0, 0.030, 21.8), Vector3(-5.0, 0.030, 21.4)] as Array[Vector3], 2.4, "path", 12)
	k.trail([Vector3(4.6, 0.030, 26.4), Vector3(12.0, 0.030, 26.9), Vector3(27.6, 0.030, 27.0)] as Array[Vector3], 1.7, "path", 13)
	k.trail([Vector3(0, 0.033, 13.6), Vector3(0, 0.033, 17.0)] as Array[Vector3], 6.6, "pave", 14)
	k.trail([Vector3(0, 0.033, 24.6), Vector3(0, 0.033, 29.4)] as Array[Vector3], 6.2, "pave", 15)
	_court(k)
	# The camp: patched tents round a fire, where people end up when there is no bed
	k.patch(Vector2(-24.4, 22.8), 4.4, 0.036, "mud", 60, 1.2)
	k.put(Vector3(-24.2, LOW, 22.8)).campfire(Vector3.ZERO)
	k.done()
	_tent(k, Vector3(-28.0, LOW, 25.6), 52.0, 1.9, 1.35)
	_tent(k, Vector3(-28.2, LOW, 19.8), 104.0, 2.0, 1.4)
	_tent(k, Vector3(-20.4, LOW, 26.2), -28.0, 1.7, 1.25, "sack")
	for b: Array in [[-26.6, 23.4, 80.0], [-21.8, 23.6, -72.0], [-24.2, 20.8, 4.0]]:
		k.put(Vector3(b[0], LOW, b[1]), b[2]).box(Vector3.ZERO, Vector3(1.5, 0.26, 0.32), "logs", "planks")
	k.done()
	for i: int in 2:                          # washing on a line between two posts
		k.drum(Vector3(-29.2 + i * 4.6, LOW, 18.2 - i * 0.2), 0.08, 0.07, 2.7, "logs", "", 5)
	for i: int in 5:
		k.hang(Vector3(-28.6 + i * 0.95, 2.62 - 0.12 * sin(PI * (i + 0.5) / 5.0), 18.15), 0.74, 1.0, ["linen", "tatter", "canvas_red", "linen", "sack"][i], 1.0)
	_graves(k)
	_spring(k, Vector3(5.6, LOW, 9.2))
	# Stores against the wall: a lean-to with room for four more beds, wood, hay, a cart
	k.opens = true
	k.slope(Vector3(16.6, 3.0, 9.4), Vector3(27.0, 3.0, 9.4), Vector3(27.0, 2.4, 11.6), Vector3(16.6, 2.4, 11.6), "thatch")
	k.opens = false
	for x: float in [16.8, 20.2, 23.6, 26.8]:
		k.drum(Vector3(x, LOW, 11.5), 0.12, 0.1, 2.4, "logs", "", 6)
	k.floor_rect(Rect2(16.7, 9.5, 10.2, 5.0), 0.022, "planks", 0.86)
	k.put(Vector3(28.4, LOW, 11.0)).log_pile(Vector3.ZERO, 4)
	k.put(Vector3(14.2, LOW, 10.6)).hay_bale(Vector3.ZERO, 8.0).hay_bale(Vector3(0.1, 0.55, 0), -12.0, 0.9)
	k.put(Vector3(17.9, LOW, 10.2)).crate(Vector3.ZERO, 0.7, 12.0).crate(Vector3(0.85, 0, 0.1), 0.55, -20.0).crate(Vector3(0.1, 0.7, 0), 0.5, 30.0)
	k.put(Vector3(21.8, LOW, 10.2)).barrel(Vector3.ZERO).barrel(Vector3(0.8, 0, -0.1), 0.9).sacks(Vector3(2.0, 0, 0)).barrel(Vector3(3.0, 0, 0), 0.85, "water")
	k.done()
	_cart(k, Vector3(28.0, LOW, 13.8), 78.0, "coal")
	k.put(Vector3(17.6, LOW, 26.6)).crate(Vector3.ZERO, 0.6, 15.0).barrel(Vector3(-0.8, 0, 0.1))
	k.put(Vector3(-6.4, LOW, 26.9)).crate(Vector3.ZERO, 0.6, 15.0).sacks(Vector3(-0.9, 0, 0))
	k.done()
	_lamps(k, LOW, [[-4.4, 17.8], [4.4, 17.8], [-4.2, 25.4], [4.2, 25.4], [-18.6, 18.2], [17.4, 17.8], [-14.8, 14.0], [28.8, 17.8], [-19.0, 25.0]])
	_tree(k, -28.2, LOW, 14.6, 5.4)
	_tree(k, 28.6, LOW, 26.0, 4.6)
	_tree(k, -17.4, LOW, 11.0, 4.8)
	_wall_and_gate(k, w)
	return k


## The round court in the middle, laid stone in three rings, and a fountain whose figure lost its head.
static func _court(k: CitadelKit) -> void:
	var c: Vector3 = Vector3(0, LOW, 21.2)
	k.drum(c, 5.5, 5.4, 0.045, "wall", "pave", 24)
	k.drum(c, 4.4, 4.35, 0.07, "wall", "flag", 24)
	k.drum(c, 3.3, 3.25, 0.1, "wall", "pave", 24)
	k.put(c)
	k.drum(Vector3.ZERO, 1.95, 1.85, 0.42, "wall", "wall_top", 12)
	k.drum(Vector3(0, 0.36, 0), 1.62, 1.62, 0.075, "wall", "pond", 12)
	k.drum(Vector3(0, 0.3, 0), 0.5, 0.42, 0.75, "ashlar", "marble", 8)
	k.drum(Vector3(0, 1.05, 0), 0.75, 0.85, 0.12, "ashlar", "water", 10)
	k.drum(Vector3(0, 1.05, 0), 0.2, 0.24, 1.15, "marble", "", 7)              # a robe with nobody's head on it
	k.drum(Vector3(0, 2.2, 0), 0.26, 0.12, 0.28, "marble", "marble", 7)
	k.box(Vector3(0.36, 1.9, 0.05), Vector3(0.6, 0.12, 0.12), "marble")
	k.box(Vector3(0.62, 1.5, 0.05), Vector3(0.07, 1.25, 0.05), "gold")
	for i: int in 4:
		var a: float = TAU * (i + 0.5) / 4.0
		k.stream(Vector3(cos(a) * 0.8, 1.12, sin(a) * 0.8), Vector3(cos(a) * 1.15, 0.44, sin(a) * 1.15), 0.2)
		k.fire(Vector3(cos(a) * 1.15, 0.42, sin(a) * 1.15), "spray")
	k.done()
	for s: float in [-1.0, 1.0]:              # benches and tubs with flowers round the edge
		k.put(Vector3(s * 4.5, LOW, 18.3), s * -52.0).bench(Vector3.ZERO, 1.7)
		k.put(Vector3(s * 4.9, LOW, 23.9)).drum(Vector3.ZERO, 0.42, 0.5, 0.42, "logs", "flowers", 8)
		k.drum(Vector3(0, 0.42, 0), 0.4, 0.12, 0.3, "leaf", "flowers", 7)
	k.done()


## The people the wall has no more room for. The crypt was here first.
static func _graves(k: CitadelKit) -> void:
	k.trail([Vector3(-18.6, 0.034, 16.0), Vector3(-19.0, 0.034, 13.6), Vector3(-22.4, 0.034, 14.0)] as Array[Vector3], 1.1, "gravel", 21)
	var places: Array = [[-21.6, 10.6], [-20.0, 10.5], [-18.5, 10.7], [-21.9, 12.5], [-17.0, 12.7], [-28.6, 10.8], [-28.8, 12.9]]
	for i: int in places.size():
		k.put(Vector3(places[i][0], LOW, places[i][1])).grave(Vector3.ZERO, 40 + i)
	k.done()
	k.fence(Vector3(-22.8, LOW, 14.9), Vector3(-19.5, LOW, 14.9), 1.3).fence(Vector3(-17.4, LOW, 14.9), Vector3(-15.8, LOW, 14.9), 1.3).fence(Vector3(-15.8, LOW, 14.9), Vector3(-15.8, LOW, 10.4), 1.3)
	k.put(Vector3(-19.6, LOW, 10.4)).box(Vector3(0, 0.95, -0.02), Vector3(0.06, 0.3, 0.06), "linen")
	k.done()


static func _wall_and_gate(k: CitadelKit, w: float) -> void:
	var gap: float = ThreeTerraceCitadel.GATE / 2.0
	for s: float in [-1.0, 1.0]:
		var length: float = w - gap - 1.4
		k.box(Vector3(s * (gap + 1.4 + length / 2.0), LOW, FRONT), Vector3(length, 1.5, 0.9), "wall", "wall_top", 0.0, 0.5)
		for i: int in roundi(length / 1.7):
			k.box(Vector3(s * (gap + 2.4 + i * 1.7), 1.5, FRONT + 0.2), Vector3(0.95, 0.5, 0.5), "moss_wall" if i % 5 == 2 else "wall", "wall_top", 0.0, 0.8)
		_tower(k, Vector3(s * (gap + 1.2), LOW, FRONT), 1.3, 4.6, "wall", "wall_top", "slate", "banner_red")
		k.hang(Vector3(s * (gap + 1.2), 4.2, FRONT + 1.5), 1.2, 2.2, "banner_red", 0.35)
		_tower(k, Vector3(s * (w - 0.2), VALLEY, FRONT - 0.2), 1.5, 3.4, "wall", "wall_top", "roof", "banner_blue")
		# The gate stands open; nobody remembers the last time it was shut
		k.put(Vector3(s * (gap - 0.1), LOW, FRONT + 1.4), s * 78.0).box(Vector3(0, 0.05, 0), Vector3(2.0, 1.9, 0.14), "dark_wood")
		for y: float in [0.4, 1.4]:
			k.box(Vector3(0, y, 0.08), Vector3(1.9, 0.12, 0.05), "iron")
		k.done()
		# Side walls down into the valley, and a small tower where they meet the middle terrace
		k.box(Vector3(s * (w + 0.1), VALLEY, (ThreeTerraceCitadel.Z_LOW_MID + FRONT) / 2.0), Vector3(0.9, 1.2 - VALLEY, FRONT - ThreeTerraceCitadel.Z_LOW_MID), "wall", "wall_top", 0.0, 0.35)
		_tower(k, Vector3(s * (w - 0.4), VALLEY, ThreeTerraceCitadel.Z_LOW_MID), 1.6, MID + 2.4, "wall", "wall_top", "roof", "banner_blue")
	k.opens = true
	k.box(Vector3(0, 4.7, FRONT), Vector3(gap * 2.0 + 1.0, 0.7, 0.6), "dark_wood", "planks")
	k.opens = false
	for i: int in 9:
		k.drum(Vector3(-2.9 + i * 0.725, 4.1, FRONT), 0.0, 0.1, 0.62, "iron", "", 4)


# ------------------------------------------------------------------ middle terrace

static func _middle() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 2.2
	var w: float = ThreeTerraceCitadel.HALF[1]
	var z0: float = ThreeTerraceCitadel.Z_MID_HIGH
	var z1: float = ThreeTerraceCitadel.Z_LOW_MID
	k.floor_rect(Rect2(-w - 1.0, z0, w * 2.0 + 2.0, z1 - z0), MID, "cobble")
	_retain(k, z0, MID, HIGH, ThreeTerraceCitadel.HALF[2] + 2.0, "ashlar", "marble", [[-24.6, -20.6, 0.5], [-7.4, -5.4, 0.6], [6.0, 7.6, 0.4], [21.6, 24.6, 0.6]])
	# The square, laid stone worn in a ring round the Pad, and one street from end to end
	k.trail([Vector3(-26.4, MID + 0.012, 7.2), Vector3(-8.0, MID + 0.012, 7.4), Vector3(8.0, MID + 0.012, 7.4), Vector3(26.4, MID + 0.012, 7.2)] as Array[Vector3], 2.9, "flag", 31, 0.97)
	k.floor_rect(Rect2(-5.8, -3.8, 11.6, 12.6), MID + 0.014, "flag", 1.0)
	k.trail([Vector3(-25.0, MID + 0.013, 1.7), Vector3(-6.0, MID + 0.013, 0.9)] as Array[Vector3], 1.7, "flag", 32, 0.97)
	k.trail([Vector3(6.0, MID + 0.013, 0.9), Vector3(25.0, MID + 0.013, 1.7)] as Array[Vector3], 1.9, "flag", 33, 0.97)
	k.patch(Vector2(0, 2.2), 4.6, MID + 0.022, "cobble", 80, 0.8)
	for g: Array in [[-24.6, 3.2, 2.0, "grass"], [25.0, 1.6, 2.1, "grass"], [-26.0, -7.6, 1.6, "grass"], [26.0, -7.4, 1.5, "grass"], [-13.0, 6.0, 0.9, "grass"]]:
		k.patch(Vector2(g[0], g[1]), g[2], MID + 0.03 + absf(float(g[0])) * 0.0001, g[3], 120 + int(g[1]))
	_spring(k, Vector3(5.7, MID, z0 + 0.2))
	# Two trees somebody built a seat round
	for t: Array in [[-24.6, 3.2], [25.0, 1.6]]:
		k.put(Vector3(t[0], MID, t[1])).drum(Vector3.ZERO, 0.9, 0.85, 0.3, "wall", "planks", 10)
		k.done()
		_tree(k, t[0], MID + 0.4, t[1], 5.0)
	# The market: three stalls, and what did not fit on them
	k.put(Vector3(11.7, MID, 5.8)).stall(Vector3.ZERO, "canvas_red", ["leaf_gold", "roof", "leaf", "bone"])
	k.put(Vector3(17.0, MID, 5.8)).stall(Vector3.ZERO, "banner_blue", ["linen", "canvas_red", "gold"])
	k.put(Vector3(22.3, MID, 5.8)).stall(Vector3.ZERO, "canvas", ["hay", "bone", "roof", "hay"])
	k.put(Vector3(14.4, MID, 5.4)).barrel(Vector3.ZERO).crate(Vector3(0.1, 0, 0.75), 0.5, 14.0)
	k.put(Vector3(19.6, MID, 5.4)).sacks(Vector3.ZERO)
	k.put(Vector3(24.9, MID, 5.6)).crate(Vector3.ZERO, 0.6, 14.0).crate(Vector3(0.1, 0.6, 0), 0.45, 40.0).barrel(Vector3(-0.1, 0, 0.8), 0.8, "leaf_gold")
	k.done()
	for i: int in 7:                          # pennants from stall to stall
		k.hang(Vector3(9.2 + i * 2.4, MID + 4.2 - 0.2 * (i % 2), 4.4), 0.4, 0.55, ["canvas_red", "banner_blue", "linen"][i % 3], 0.8)
	# The well, wood for the hearth, coal for the forge
	k.put(Vector3(-13.6, MID, 4.6)).drum(Vector3.ZERO, 0.75, 0.7, 0.6, "wall", "wall_top", 10)
	k.drum(Vector3(0, 0.52, 0), 0.5, 0.5, 0.1, "wall", "dark", 10)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.72, 0, 0), Vector3(0.12, 1.75, 0.12), "logs")
	k.box(Vector3(0, 1.7, 0), Vector3(1.7, 0.12, 0.14), "logs")
	k.box(Vector3(0, 0.85, 0), Vector3(0.05, 0.85, 0.05), "rope").drum(Vector3(0, 0.7, 0), 0.16, 0.19, 0.24, "planks", "water", 7)
	k.put(Vector3(-25.0, MID, -4.6)).log_pile(Vector3.ZERO, 4).barrel(Vector3(0.0, 0, 1.5), 1.0, "water")
	k.put(Vector3(25.2, MID, -4.4)).box(Vector3.ZERO, Vector3(1.4, 0.5, 1.5), "planks", "coal").log_pile(Vector3(0, 0, 1.9), 3)
	k.put(Vector3(-5.0, MID, 7.0)).box(Vector3(0, 0, -0.9), Vector3(1.6, 0.36, 0.45), "wall", "wall_top")
	k.done()
	_lamps(k, MID, [[-5.4, -3.0], [5.4, 4.6], [-12.6, 7.9], [8.6, 7.9], [-23.0, 7.9], [24.6, 7.9], [-13.0, -6.6], [13.4, -0.6]])
	for s: float in [-1.0, 1.0]:              # side walls
		k.box(Vector3(s * (w + 0.7), VALLEY, 0.0), Vector3(1.1, MID - VALLEY + 1.0, z1 - z0), "wall", "wall_top", 0.0, 0.35)
		for i: int in 7:
			k.box(Vector3(s * (w + 0.8), MID + 1.0, -6.6 + i * 2.2), Vector3(0.7, 0.55, 1.0), "wall", "wall_top")
		_tower(k, Vector3(s * (w - 0.2), VALLEY, z0 + 0.2), 1.6, HIGH + 1.6, "ashlar", "marble", "slate", "banner_red")
	return k


# ------------------------------------------------------------------ high keep

static func _keep() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 2.2
	var w: float = ThreeTerraceCitadel.HALF[2]
	var z0: float = ThreeTerraceCitadel.Z_BACK
	var z1: float = ThreeTerraceCitadel.Z_MID_HIGH
	k.floor_rect(Rect2(-w - 1.4, z0, w * 2.0 + 2.8, z1 - z0), HIGH, "marble")
	# Carpet from the stairs to the doors nobody wants to go through
	k.floor_rect(Rect2(-5.4, z1 - 3.4, 10.8, 3.2), HIGH + 0.010, "ashlar", 1.06)
	k.floor_rect(Rect2(-1.92, -17.9, 3.84, 8.7), HIGH + 0.025, "rug", 0.95)
	# Gardens: clipped hedges, a lawn, flowers, a few trees in a row
	for r: Array in [[-21.4, -12.2, 10.2, 2.0], [10.6, -11.2, 10.4, 1.5]]:
		k.floor_rect(Rect2(r[0], r[1], r[2], r[3]), HIGH + 0.03, "meadow", 1.0)
		k.floor_rect(Rect2(float(r[0]) + 0.5, float(r[1]) + 0.62, float(r[2]) - 1.0, 0.55), HIGH + 0.05, "flowers", 1.1)
		k.hedge(Rect2(r[0], r[1], r[2], 0.42), HIGH, 0.75)
		k.hedge(Rect2(r[0], r[1], 0.42, r[3]), HIGH, 0.75)
		k.hedge(Rect2(float(r[0]) + float(r[2]) - 0.42, r[1], 0.42, r[3]), HIGH, 0.75)
		for i: int in 3:
			var x: float = float(r[0]) + 1.6 + i * (float(r[2]) - 3.2) / 2.0
			k.drum(Vector3(x, HIGH, float(r[1]) + 1.0), 0.13, 0.1, 0.9, "logs", "", 5)
			k.drum(Vector3(x, HIGH + 0.8, float(r[1]) + 1.0), 0.75, 0.0, 2.3, "leaf", "", 8)
	# Fortress wall with battlements, towers, banners
	var top: float = HIGH + 4.0
	k.box(Vector3(0, VALLEY, z0 - 0.45), Vector3(w * 2.0 + 3.4, top - VALLEY, 1.1), "ashlar", "marble", 0.0, 0.35)
	for i: int in 28:
		k.box(Vector3(-w + 0.4 + i * (w * 2.0 - 0.8) / 27.0, top, z0 - 0.2), Vector3(0.95, 0.75, 0.5), "ashlar", "marble")
	for x: float in [-20.5, -9.0, 9.0, 20.5]:
		k.hang(Vector3(x, top - 0.4, z0 + 0.14), 1.5, 2.7, "banner_blue" if absf(x) > 12.0 else "banner_red", 0.3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (w + 1.0), VALLEY, (z0 + z1) / 2.0), Vector3(1.0, HIGH - VALLEY + 1.4, z1 - z0), "ashlar", "marble", 0.0, 0.35)
		for i: int in 8:
			k.box(Vector3(s * (w + 1.0), HIGH + 1.4, z0 + 2.4 + i * 1.7), Vector3(0.7, 0.6, 0.9), "ashlar", "marble")
		_tower(k, Vector3(s * (w + 0.6), VALLEY, z0 - 0.2), 2.3, HIGH + 6.0, "ashlar", "marble", "slate", "banner_red")
		k.pane(Vector3(s * (w + 0.6) - s * 0.5, HIGH + 3.4, z0 + 2.2), 0.7, 1.3)
		# Banners down the front of the terrace, where the courtyard has to look at them
		for x: float in [7.6, 13.6, 19.6]:
			k.box(Vector3(s * x, HIGH - 0.05, z1 + 0.95), Vector3(1.8, 0.12, 0.12), "gold")
			k.hang(Vector3(s * x, HIGH - 0.05, z1 + 1.0), 1.5, 2.6, "banner_red" if x != 13.6 else "banner_blue", 0.45)
		k.put(Vector3(s * 3.9, HIGH, -10.6)).brazier(Vector3.ZERO, 0.95)
		k.done()
		# Seats and a pair of old trees along the back wall
		k.put(Vector3(s * 7.4, HIGH, -22.4)).bench(Vector3.ZERO, 1.8)
		k.done()
	k.drum(Vector3(-22.6, HIGH, -11.0), 0.6, 0.5, 0.7, "marble", "fresh_earth", 8)
	k.drum(Vector3(-22.6, HIGH + 0.7, -11.0), 0.62, 0.0, 1.9, "leaf", "", 7)
	k.drum(Vector3(22.2, HIGH, -11.0), 0.6, 0.5, 0.7, "marble", "fresh_earth", 8)
	k.drum(Vector3(22.2, HIGH + 0.7, -11.0), 0.62, 0.0, 1.9, "leaf", "", 7)
	return k


# ------------------------------------------------------------------ before the gate

static func _outskirts() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 2.6
	var w: float = ThreeTerraceCitadel.OUT_HALF
	var end: float = ThreeTerraceCitadel.Z_OUT
	k.floor_rect(Rect2(-w, FRONT, w * 2.0, end - FRONT), LOW, "meadow", 0.98)
	for g: Array in [[-3.0, 33.0, 2.2, "grass"], [17.0, 34.6, 2.6, "grass"], [30.0, 42.4, 2.6, "flowers"], [-18.4, 37.6, 1.6, "flowers"], [18.0, 43.6, 2.0, "grass"], [-4.4, 42.6, 1.8, "flowers"], [31.6, 35.0, 1.8, "grass"], [3.6, 34.8, 1.0, "flowers"]]:
		k.patch(Vector2(g[0], g[1]), g[2], 0.012 + absf(float(g[0])) * 0.0002, g[3], 300 + int(g[1]), 1.04)
	# The road, and the paths that leave it
	k.trail([Vector3(0, 0.03, 28.4), Vector3(0, 0.03, 32.0), Vector3(0.9, 0.03, 36.0), Vector3(0.6, 0.03, 41.0), Vector3(0, 0.03, 46.1)] as Array[Vector3], 4.4, "gravel", 41, 0.98)
	k.trail([Vector3(-0.6, 0.026, 37.0), Vector3(-5.6, 0.026, 37.6), Vector3(-14.0, 0.026, 37.5), Vector3(-32.0, 0.026, 38.1)] as Array[Vector3], 1.7, "path", 42)
	k.trail([Vector3(0.6, 0.026, 34.4), Vector3(9.0, 0.026, 34.2), Vector3(20.0, 0.026, 33.8), Vector3(31.6, 0.026, 34.0)] as Array[Vector3], 1.8, "path", 43)
	k.trail([Vector3(16.6, 0.027, 34.4), Vector3(16.9, 0.027, 44.4)] as Array[Vector3], 1.3, "path", 44)
	# Grain, cabbages, and one field that waits for spring
	k.grain(Rect2(-31.4, 31.2, 10.8, 5.4), LOW, 51)
	k.floor_rect(Rect2(-31.4, 39.6, 10.8, 4.8), 0.03, "crop_green", 1.0)
	k.floor_rect(Rect2(-13.8, 40.2, 7.8, 4.2), 0.03, "crop_green", 1.0)
	for i: int in 24:
		var q: Vector2 = Vector2(-30.8 + (i % 8) * 1.4, 40.4 + floorf(i / 8.0) * 1.6)
		k.drum(Vector3(q.x, LOW, q.y), 0.34, 0.16, 0.36, "leaf", "crop_green", 6)
	k.fence(Vector3(-31.6, LOW, 45.0), Vector3(-20.4, LOW, 45.0)).fence(Vector3(-20.0, LOW, 31.0), Vector3(-20.0, LOW, 36.6))
	k.put(Vector3(-26.4, LOW, 42.0)).drum(Vector3.ZERO, 0.06, 0.05, 1.9, "logs", "", 5)       # a scarecrow in somebody's old coat
	k.box(Vector3(0, 1.3, 0), Vector3(1.4, 0.09, 0.09), "logs")
	k.hang(Vector3(0, 1.42, 0.06), 0.95, 0.85, "tatter", 0.4)
	k.drum(Vector3(0, 1.5, 0), 0.2, 0.17, 0.32, "sack", "sack", 7).drum(Vector3(0, 1.8, 0), 0.34, 0.06, 0.26, "hay", "", 8)
	k.done()
	# The farm and the mill. The sails are drawn by CitadelCritters
	k.put(Vector3(-13.3, LOW, 32.2)).house(3.5, 2.5, 1.95, "plaster", "thatch", 1)
	k.put(Vector3(-16.6, LOW, 34.8)).hay_bale(Vector3.ZERO, 20.0).hay_bale(Vector3(0.3, 0, 0.8), -8.0)
	k.put(Vector3(-9.6, LOW, 34.6)).sacks(Vector3.ZERO)
	k.done()
	_mill(k, Vector3(-6.8, LOW, 32.1))
	_paddock(k)
	_pond(k)
	# Two cottages for people with families, and the archery range along the wall
	k.put(Vector3(25.4, LOW, 31.0)).house(3.0, 2.2, 1.9, "plaster", "roof", 2)
	k.put(Vector3(30.4, LOW, 31.2), -6.0).house(2.7, 2.2, 1.8, "wall", "slate", 3)
	k.put(Vector3(28.0, LOW, 32.6)).log_pile(Vector3.ZERO, 3)
	k.done()
	for i: int in 2:
		k.put(Vector3(21.8, LOW, 30.6 + i * 1.6), -90.0).box(Vector3.ZERO, Vector3(0.95, 1.3, 0.35), "hay")
		k.hang(Vector3(0, 1.12, 0.19), 0.7, 0.7, "canvas_red", 0.0)
		k.hang(Vector3(0, 0.92, 0.20), 0.3, 0.3, "gold", 0.0)
	k.done()
	k.fence(Vector3(9.4, LOW, 29.4), Vector3(9.4, LOW, 32.4), 1.2)
	k.put(Vector3(4.2, LOW, 31.0)).sign_post(Vector3.ZERO, "parchment")
	k.done()
	_cart(k, Vector3(-3.6, LOW, 39.8), 82.0, "hay")
	_lamps(k, LOW, [[-3.0, 31.2], [3.6, 36.6], [-3.4, 44.2], [3.4, 44.2], [19.2, 34.8], [-17.4, 36.4]])
	for t: Array in [[-33.0, 30.0, 6.0, false], [-32.6, 46.2, 5.4, true], [-17.6, 30.2, 5.6, true], [-16.4, 44.8, 5.8, true], [32.6, 44.6, 6.6, false], [15.8, 30.0, 5.2, true], [29.4, 45.2, 5.2, true],
			[33.0, 36.6, 5.0, true], [18.6, 45.4, 4.6, false], [-19.0, 41.6, 4.6, true], [4.4, 42.0, 5.0, true], [-1.2, 33.4 + 100.0, 1.0, true]]:
		if t[1] < 60.0:
			_tree(k, t[0], LOW, t[1], t[2], t[3])
	# A dry wall along the drop
	for s: float in [-1.0, 1.0]:
		for i: int in 17:
			var x: float = s * (3.4 + i * 1.82)
			if i % 7 != 5:
				k.box(Vector3(x, LOW, end - 0.2), Vector3(1.76, [0.7, 0.55, 0.8, 0.45, 0.62][(i * 3 + int(s)) % 5], 0.55), "moss_wall" if i % 4 == 1 else "wall", "wall_top", 0.0, 0.7)
		k.box(Vector3(s * 3.0, LOW, end - 0.2), Vector3(0.9, 1.7, 0.9), "wall", "wall_top")
	return k


static func _mill(k: CitadelKit, p: Vector3) -> void:
	k.put(p)
	k.drum(Vector3.ZERO, 1.35, 1.2, 0.8, "wall", "wall_top", 10)
	k.drum(Vector3(0, 0.8, 0), 1.2, 0.85, 2.9, "plaster", "", 10)
	k.drum(Vector3(0, 3.7, 0), 1.08, 1.08, 0.14, "dark_wood", "planks", 10)
	k.drum(Vector3(0, 3.84, 0), 1.0, 0.0, 1.05, "roof", "", 10)
	k.box(Vector3(0, 4.4, 0.75), Vector3(0.2, 0.2, 1.7), "dark_wood")
	k.entrance(Vector3(0, 0, 1.28), 0.85, 1.7)
	k.pane(Vector3(0.05, 2.35, 1.12), 0.5, 0.55)
	k.done()


static func _paddock(k: CitadelKit) -> void:
	var a: Vector3 = Vector3(5.8, LOW, 36.6)
	var c: Vector3 = Vector3(14.9, LOW, 44.4)
	k.floor_rect(Rect2(a.x, a.z, c.x - a.x, c.z - a.z), 0.02, "grass", 1.12)
	k.patch(Vector2(9.0, 41.6), 1.9, 0.03, "path", 330)
	k.fence(a, Vector3(c.x, LOW, a.z)).fence(Vector3(a.x, LOW, c.z), c).fence(a, Vector3(a.x, LOW, c.z)).fence(Vector3(c.x, LOW, a.z), c)
	k.put(Vector3(13.4, LOW, 37.7)).box(Vector3.ZERO, Vector3(1.5, 0.34, 0.5), "planks", "water").hay_bale(Vector3(-1.9, 0, 0.1), 6.0)
	k.done()


## A pond with a jetty, reeds, and water deep enough to stand in up to the belt.
static func _pond(k: CitadelKit) -> void:
	var c: Vector2 = Vector2(23.4, 38.8)
	for i: int in 3:
		var tile: String = ["path", "mud", "pond"][i]
		var r: float = [1.0, 0.95, 0.9][i]
		var n: int = 26
		for j: int in n:
			var p: Array[Vector2] = []
			for q: int in 2:
				var a: float = TAU * (j + q) / n
				p.append(c + Vector2(cos(a) * 7.0, sin(a) * 4.3) * r * (1.0 + 0.07 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 5.0)))
			var y: float = 0.02 + i * 0.012
			var m: Vector3 = Vector3(c.x, y, c.y)
			k.quad(m, Vector3(p[0].x, y, p[0].y), Vector3(p[1].x, y, p[1].y), m, tile, [c, p[0], p[1], c], 1.05, 1.05)
	k.put(Vector3(17.9, LOW, 38.4)).box(Vector3(0.7, 0.16, 0), Vector3(3.4, 0.1, 1.0), "planks")
	for x: float in [-0.4, 0.9, 2.3]:
		for z: float in [-0.5, 0.5]:
			k.drum(Vector3(x, 0, z), 0.08, 0.08, 0.5, "logs", "planks", 5)
	k.done()
	var rng: DeterministicStream = DeterministicStream.new(77)
	for i: int in 46:                         # reeds along the far bank and the corners
		var a: float = rng.range_f(PI * 1.08, PI * 1.92) if i < 32 else rng.range_f(0.1, 0.5)
		var p: Vector2 = c + Vector2(cos(a) * 6.6, sin(a) * 4.0) * rng.range_f(0.86, 1.02)
		k.box(Vector3(p.x, 0, p.y), Vector3(0.12, rng.range_f(0.8, 1.7), 0.12), "reed", "logs" if i % 3 == 0 else "reed", 0.0, 0.6)
	for i: int in 9:
		var a: float = rng.range_f(0.3, 2.8)
		k.drum(Vector3(c.x + cos(a) * 4.4, 0.045, c.y + sin(a) * 2.6), 0.42, 0.42, 0.03, "leaf", "leaf", 7)
	for r: Array in [[17.0, 41.2, 0.6], [29.6, 41.6, 0.8], [30.4, 40.6, 0.5], [25.6, 43.4, 0.5]]:
		k.rock(Vector3(r[0], 0, r[1]), r[2], 600 + int(r[0]))


# ------------------------------------------------------------------ the country

static func _country() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 0.0
	k.floor_rect(Rect2(-150, -130, 300, 220), VALLEY, "grass", 0.80)
	var rng: DeterministicStream = DeterministicStream.new(4812)
	var out: float = ThreeTerraceCitadel.OUT_HALF
	var end: float = ThreeTerraceCitadel.Z_OUT
	# The crag the settlement stands on
	k.box(Vector3(0, VALLEY, end + 0.2), Vector3(out * 2.0 + 1.0, -VALLEY + 0.01, 0.8), "cliff", "wall_top", 0.0, 0.3)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * (out + 0.1), VALLEY, (FRONT + end) / 2.0), Vector3(1.0, -VALLEY + 0.01, end - FRONT), "cliff", "moss_wall", 0.0, 0.35)
		k.box(Vector3(s * (out + ThreeTerraceCitadel.HALF[0]) / 2.0, VALLEY, FRONT), Vector3(out - ThreeTerraceCitadel.HALF[0] + 0.6, -VALLEY + 0.01, 0.8), "cliff", "moss_wall", 0.0, 0.35)
	for i: int in 150:
		var s: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = rng.range_f(-28.0, end)
		var x: float = s * ((out if z > FRONT else ThreeTerraceCitadel.HALF[0]) + rng.range_f(0.8, 3.6))
		if i >= 96:
			x = rng.range_f(-out, out)
			z = end + rng.range_f(0.8, 3.4)
			if absf(x) < 4.0:
				continue
		k.rock(Vector3(x, VALLEY - 0.4, z), rng.range_f(1.6, 4.2) * (1.15 if i % 3 == 0 else 0.8), 400 + i)
	# River
	var bends: Array[Vector3] = []
	for i: int in 30:
		var z: float = -110.0 + i * 6.8
		bends.append(Vector3(-51.0 + sin(z * 0.075) * 6.0 - z * 0.10, VALLEY + 0.10, z))
	for i: int in bends.size() - 1:
		k.stream(bends[i], bends[i + 1] + (bends[i + 1] - bends[i]) * 0.06, 7.0)
		k.quad(bends[i + 1] + Vector3(-4.6, -0.05, 0.3), bends[i] + Vector3(-4.6, -0.05, -0.3), bends[i] + Vector3(4.6, -0.05, -0.3), bends[i + 1] + Vector3(4.6, -0.05, 0.3), "path",
			[Vector2(0, 6), Vector2.ZERO, Vector2(9, 0), Vector2(9, 6)], 0.9, 0.9)
	# Fields and farms, some of them empty
	for f: Array in FIELDS:
		k.floor_rect(Rect2(f[0], f[1], f[2], f[3]), VALLEY + 0.04, f[4], 0.86)
	for h: Array in [[53.0, 1.0, 12.0], [51.5, 23.5, -20.0], [44.4, -15.2, 40.0], [-73.0, -5.0, -30.0], [-70.5, 14.5, 15.0], [17.0, -53.0, 5.0], [-6.0, -52.0, -12.0], [55.0, -33.0, 25.0], [62.0, 40.0, 10.0], [-74.0, 40.0, -14.0]]:
		k.put(Vector3(h[0], VALLEY, h[1]), h[2], Vector3(1.5, 1.7, 1.5)).house(3.2, 2.4, 1.8, "plaster", "thatch" if h[0] < 50.0 else "roof", int(h[0]))
	k.done()
	# The road that comes up to the outskirts on a causeway, and goes on below
	var up: Vector3 = Vector3(0, LOW + 0.012, end + 0.4)
	var low: Vector3 = Vector3(0, VALLEY + 0.05, end + 17.0)
	for i: int in 9:
		var a: Vector3 = up.lerp(low, i / 9.0)
		var b: Vector3 = up.lerp(low, (i + 1) / 9.0)
		k.quad(Vector3(-2.3, b.y, b.z), Vector3(-2.3, a.y, a.z), Vector3(2.3, a.y, a.z), Vector3(2.3, b.y, b.z), "gravel", [Vector2(0, b.z), Vector2(0, a.z), Vector2(4.6, a.z), Vector2(4.6, b.z)], 0.95, 0.95)
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 2.6, VALLEY, (a.z + b.z) / 2.0), Vector3(0.7, a.y - VALLEY + 0.55, b.z - a.z), "wall", "wall_top", 0.0, 0.4)
	for i: int in 16:
		var a: Vector3 = Vector3(-2.3 + sin(i * 0.5) * 4.2 * smoothstep(1.0, 6.0, i), VALLEY + 0.05, end + 16.6 + i * 2.6)
		k.floor_rect(Rect2(a.x, a.z, 4.6, 2.9), a.y + i * 0.001, "gravel", 0.88)
	# Hills, then mountains
	for m: Array in [[-84, -84, 26, 17], [-54, -96, 30, 23], [-18, -102, 28, 21], [18, -98, 32, 25], [54, -92, 27, 19], [90, -78, 28, 21], [104, -34, 22, 12], [-106, -36, 24, 14]]:
		k.drum(Vector3(m[0], VALLEY - 0.5, m[1]), m[2], float(m[2]) * 0.42, float(m[3]) * 0.6, "forest", "cliff", 9)
		k.drum(Vector3(m[0], VALLEY - 0.5 + float(m[3]) * 0.6, m[1]), float(m[2]) * 0.44, 0.0, float(m[3]) * 0.55, "cliff", "", 9)
	return k


const FIELDS: Array[Array] = [[42, -10, 14, 9, "field_gold"], [58, -12, 11, 11, "field_green"], [43, 4, 12, 9, "field_green"], [57, 4, 13, 11, "field_gold"], [41, -26, 15, 11, "field_green"],
	[-84, -14, 13, 12, "field_gold"], [-86, 2, 12, 11, "field_green"], [-82, 18, 12, 10, "field_gold"], [48, -44, 16, 11, "field_gold"], [20, -56, 15, 11, "field_green"], [-24, -58, 16, 10, "field_gold"],
	[44, 28, 13, 10, "field_gold"], [60, 28, 12, 12, "field_green"], [46, 46, 14, 11, "field_green"], [-68, 40, 14, 11, "field_green"], [-24, 66, 15, 9, "field_gold"], [14, 64, 16, 10, "field_green"]]


static func _woods() -> CitadelKit:
	var k: CitadelKit = CitadelKit.new()
	k.fine = 0.0
	var rng: DeterministicStream = DeterministicStream.new(1935)
	for i: int in 420:
		var p: Vector2 = Vector2(rng.range_f(-100, 100), rng.range_f(-78, 72))
		var river: float = -51.0 + sin(p.y * 0.075) * 6.0 - p.y * 0.10
		var in_field: bool = false
		for f: Array in FIELDS:
			in_field = in_field or Rect2(f[0], f[1], f[2], f[3]).grow(1.5).has_point(p)
		if in_field or absf(p.x) < 39.0 and p.y > -31.0 and p.y < 52.0 or absf(p.x - river) < 7.0 or absf(p.x) < 9.0 and p.y > 40.0:
			continue
		if i % 6 == 0:
			k.autumn(Vector3(p.x, VALLEY, p.y), rng.range_f(5.0, 7.4))
		else:
			k.pine(Vector3(p.x, VALLEY, p.y), rng.range_f(5.0, 9.6))
	for t: Array in [[-25.6, -6.4, 4.6], [25.8, -6.6, 5.0]]:       # two that found soil on the ledges
		k.pine(Vector3(t[0], MID, t[1]), t[2])
	return k
