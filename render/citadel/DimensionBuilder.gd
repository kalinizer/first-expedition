class_name DimensionBuilder extends RefCounted
## The ground of a settlement that is not the first: what TerraceBuilder is to that one. Stations are built by
## FacilityBuilder as ever; this is the floor, the edge, what holds it up, and what lies about between them.
## Everything on a ward is placed from the ward's middle, so it goes wherever the ward goes.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
const HEIGHTS: Array[float] = [LOW, MID, HIGH]
const WATER: float = -3.0


static func build(host: Node3D) -> Array[CitadelKit]:
	var wet: bool = ThreeTerraceCitadel.dimension == "stillwater"
	var v: Dictionary = ThreeTerraceCitadel.variant
	var lamp: Color = Color(HomeDimension.row(ThreeTerraceCitadel.dimension)["lamps"][v["lamp"]])
	var out: Array[CitadelKit] = []
	for t: int in 3:
		var k: CitadelKit = CitadelKit.new()
		if wet:
			_deck(k, t, lamp, v)
		else:
			_shelf(k, t, lamp, v)
		out.append(k)
		host.add_child(k.node())
	var under: CitadelKit = CitadelKit.new()
	under.fine = 0.0
	var rng: DeterministicStream = DeterministicStream.new(int(v["scatter"]))
	if wet:
		_reeds(under, rng)
		if int(v["landmark"]) == 0:
			_bell_tower(under, Vector3(33.0, WATER, 9.0), lamp)
		else:
			_drowned_hands(under, Vector3(31.0, WATER, 12.0), lamp)
	else:
		for t: int in 3:
			var g: Vector3 = ThreeTerraceCitadel.RING[t]
			IslandBuilder._drum_of_rock(under, Vector2(g.x, g.y), g.z, IslandBuilder.FOOT + 0.02, 1.15, rng)
		_spires(under, rng)
		if int(v["landmark"]) == 0:
			_dead_tree(under, Vector3(37.0, -9.0, -34.0), rng)
		else:
			_broken_arch(under, Vector3(37.0, -9.0, -34.0))
	var n: MeshInstance3D = under.node(false)
	host.add_child(n)
	out[0].lamps.append_array(under.lamps)
	out[0].fires.append_array(under.fires)
	var walk: CitadelKit = CitadelKit.new()
	for i: int in 2:
		IslandBuilder.flight(walk, i, "planks" if wet else "cliff")
	host.add_child(walk.node())
	out.append(walk)
	return out


# ------------------------------------------------------------------ the Stillwater: decks on piles over black water

static func _deck(k: CitadelKit, t: int, lamp: Color, v: Dictionary) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var c: Vector2 = Vector2(g.x, g.y)
	var y: float = HEIGHTS[t]
	IslandBuilder.disc(k, c, g.z, y, "dark_wood", [1.15, 1.3, 1.45][t])
	IslandBuilder.band(k, IslandBuilder.circle(c, g.z - 2.6, 48), IslandBuilder.circle(c, g.z - 0.2, 48), y + 0.03, "planks", 0.7)
	# The edge: a beam round the deck, posts and a slack rope, and the long legs it all stands on
	for i: int in 48:
		var a: float = TAU * i / 48.0
		var p: Vector2 = c + Vector2.from_angle(a) * g.z
		var q: Vector2 = c + Vector2.from_angle(a + TAU / 48.0) * g.z
		var mid: Vector2 = (p + q) / 2.0
		var yaw: float = rad_to_deg(atan2(-(q - p).y, (q - p).x))
		var open: bool = IslandBuilder._open(mid)
		k.at(Vector3(mid.x, y - 0.6, mid.y), yaw).box(Vector3.ZERO, Vector3(p.distance_to(q) + 0.05, 0.6, 0.4), "dark_wood", "logs")
		if not open and i % 2 == 0:
			k.at(Vector3.ZERO)
			k.drum(Vector3(p.x, y, p.y), 0.14, 0.11, 0.85, "dark_wood", "logs", 6)
			k.at(Vector3(mid.x, y + 0.6, mid.y), yaw).box(Vector3.ZERO, Vector3(p.distance_to(q), 0.06, 0.06), "rope")
		k.at(Vector3.ZERO)
		if i % 4 == 0:
			k.drum(Vector3(p.x * 0.995 + c.x * 0.005, WATER - 0.5, p.y * 0.995 + c.y * 0.005), 0.42, 0.34, y - WATER, "dark_wood", "", 7)
		if i % 8 == 2 and not open and sin(a) > -0.3:
			_post_lamp(k, Vector3(p.x, y, p.y), 1.9, lamp)
	for r: float in [0.45, 0.75]:
		for i: int in 8:
			var p: Vector2 = c + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * g.z * r
			k.drum(Vector3(p.x, WATER - 0.5, p.y), 0.4, 0.34, y - WATER, "dark_wood", "", 6)
	var rng: DeterministicStream = DeterministicStream.new(int(v["scatter"]) + t)
	k.from(Vector3(c.x, 0, c.y))
	match t:
		0:
			_walk(k, -12.5, -2.0, 14.0, -2.0, y)
			_walk(k, 0.0, -2.0, 0.0, 6.0, y)
			_walk(k, 8.0, -13.0, 8.0, -2.0, y)
			# The stove everybody sits round, and washing
			k.drum(Vector3(-5.6, y, -2.0), 0.8, 0.8, 0.12, "iron", "coal", 10)
			k.brazier(Vector3(-5.6, y + 0.1, -2.0), 0.8)
			_washing(k, Vector3(-17.0, y, -3.0), Vector3(-13.0, y, 3.5))
			# The dead float: their lanterns go on this pool, one at a time
			var pool: Vector2 = Vector2(0, 11.6)
			k.drum(Vector3(pool.x, y, pool.y), 8.1, 8.1, 0.02, "dark_wood", "dark", 36)
			IslandBuilder.band(k, IslandBuilder.circle(pool, 7.7), IslandBuilder.circle(pool, 8.3), y + 0.06, "logs")
			for i: int in 14:                                  # lily leaves and petals
				var p: Vector2 = pool + Vector2.from_angle(rng.range_f(0, TAU)) * rng.range_f(2.0, 7.2)
				k.drum(Vector3(p.x, y + 0.025, p.y), 0.35, 0.35, 0.01, "leaf", "leaf", 7)
				if i % 3 == 0:
					k.drum(Vector3(p.x, y + 0.04, p.y), 0.12, 0.0, 0.18, "linen", "", 5)
			_post_lamp(k, Vector3(pool.x, y, pool.y), 2.6, lamp)
			for h: Array in [[-13.0, -13.0, 30.0], [-5.0, -16.0, 6.0], [3.5, -16.0, -8.0], [15.5, -11.0, -45.0]]:
				TerraceBuilder._shut_house(k, Vector3(h[0], y, h[1]), h[2], "thatch", "planks")
			for b: Array in [[-18.5, 6.5, 70.0], [17.5, 6.0, -65.0], [15.5, 10.5, -40.0]]:
				_boat(k, Vector3(b[0], y + 0.05, b[1]), b[2])
		1:
			_walk(k, -12.4, 2.6, 13.0, 2.6, y)
			_walk(k, -10.0, 2.6, -13.0, 10.0, y)
			# A rain cistern, and nets drying
			k.drum(Vector3(3.4, y, 11.4), 2.1, 2.1, 0.7, "logs", "water", 14)
			_washing(k, Vector3(-4.0, y, 14.5), Vector3(-10.5, y, 12.5))
			_washing(k, Vector3(14.0, y, 7.0), Vector3(9.0, y, 14.0))
			for h: Array in [[-6.0, -13.5, 12.0], [2.0, -14.5, -6.0], [-12.5, -10.0, 40.0]]:
				TerraceBuilder._shut_house(k, Vector3(h[0], y, h[1]), h[2], "slate", "planks")
			for i: int in 7:
				k.barrel(Vector3(rng.range_f(-4.0, 7.0), y, rng.range_f(-11.0, -8.0)), rng.range_f(0.7, 1.0), "water")
		2:
			_walk(k, -10.4, 6.0, 12.0, 6.0, y)
			k.floor_rect(Rect2(-1.15, 4.2, 2.3, 6.0), y + 0.04, "banner_blue", 0.85)
			# A bell in an open house where the other place has its dome
			for x: float in [-2.6, 2.6]:
				for z: float in [-12.0, -8.4]:
					k.drum(Vector3(x, y, z), 0.3, 0.24, 3.6, "dark_wood", "", 8)
			k.tent(Vector3(0, y + 3.5, -10.2), 6.6, 5.0, 2.2, "slate")
			k.drum(Vector3(0, y + 1.7, -10.2), 1.1, 0.45, 1.5, "gold", "gold", 12)
			k.lamp(Vector3(0, y + 1.2, -9.4), 5.0, lamp, 1.2, true)
			for s: float in [-1.0, 1.0]:
				_post_lamp(k, Vector3(s * 3.0, y, 9.5), 2.4, lamp)
				k.box(Vector3(s * 8.0, y, 9.5), Vector3(3.4, 0.25, 1.4), "dark_wood", "water")
				TerraceBuilder._shut_house(k, Vector3(s * 9.0, y, -11.0), -s * 34.0, "slate", "dark_wood")
	k.from(Vector3.ZERO)


## A raised walk of pale boards from one place to another, x and z from the ward's middle.
static func _walk(k: CitadelKit, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var a: Vector2 = Vector2(x0, z0)
	var b: Vector2 = Vector2(x1, z1)
	var side: Vector2 = (b - a).normalized().orthogonal() * 1.0
	IslandBuilder.band(k, PackedVector2Array([a - side, b - side]), PackedVector2Array([a + side, b + side]), y + 0.05 + absf(side.x) * 0.004, "planks", 1.05)


static func _washing(k: CitadelKit, a: Vector3, b: Vector3) -> void:
	k.drum(a, 0.07, 0.06, 1.9, "dark_wood", "", 5)
	k.drum(b, 0.07, 0.06, 1.9, "dark_wood", "", 5)
	for i: int in 5:
		k.hang(a.lerp(b, (i + 0.7) / 5.5) + Vector3(0, 1.85, 0), 0.6, 0.75, ["linen", "tatter", "banner_blue", "linen", "canvas"][i], 1.0)


static func _post_lamp(k: CitadelKit, p: Vector3, h: float, lamp: Color) -> void:
	k.drum(p, 0.09, 0.07, h, "dark_wood", "", 5)
	k.box(p + Vector3(0, h, 0), Vector3(0.32, 0.38, 0.32), "linen", "dark_wood", 0.9)
	k.lamp(p + Vector3(0, h + 0.3, 0.2), 4.5, lamp, 1.3)


static func _boat(k: CitadelKit, p: Vector3, yaw: float) -> void:
	k.at(p, yaw)
	k.box(Vector3.ZERO, Vector3(0.9, 0.18, 2.6), "dark_wood", "planks")
	for x: float in [-0.5, 0.5]:
		k.box(Vector3(x, 0.1, 0), Vector3(0.1, 0.4, 2.4), "logs")
	for z: float in [-1.45, 1.45]:
		k.box(Vector3(0, 0.1, z), Vector3(0.45, 0.34, 0.4), "logs")
	k.at(Vector3.ZERO)


static func _reeds(k: CitadelKit, rng: DeterministicStream) -> void:
	for i: int in 110:
		var p: Vector2 = Vector2(rng.range_f(-58, 66), rng.range_f(-68, 46))
		if IslandBuilder._open(p) or ThreeTerraceCitadel.RING.any(func(g: Vector3) -> bool: return p.distance_to(Vector2(g.x, g.y)) < g.z + 1.5):
			continue
		if i % 7 == 0:                      # the tops of things that were here before the water
			k.at(Vector3(p.x, WATER, p.y), rng.range_f(0, 180)).box(Vector3.ZERO, Vector3(rng.range_f(0.8, 2.6), rng.range_f(0.4, 2.0), 0.7), "moss_wall", "wall_top").at(Vector3.ZERO)
			continue
		for j: int in 7:
			var q: Vector3 = Vector3(p.x + rng.range_f(-1.0, 1.0), WATER, p.y + rng.range_f(-1.0, 1.0))
			var h: float = rng.range_f(0.9, 2.2)
			k.drum(q, 0.07, 0.0, h, "hay" if j % 3 == 0 else "leaf", "", 4)


static func _bell_tower(k: CitadelKit, p: Vector3, lamp: Color) -> void:
	k.box(p, Vector3(4.6, 9.0, 4.6), "moss_wall", "wall_top")
	for x: float in [-1.9, 1.9]:
		for z: float in [-1.9, 1.9]:
			k.box(p + Vector3(x, 9.0, z), Vector3(0.7, 2.6, 0.7), "wall", "wall_top")
	k.drum(p + Vector3(0, 11.6, 0), 3.4, 0.0, 3.6, "slate", "", 8)
	k.drum(p + Vector3(0, 9.6, 0), 1.0, 0.5, 1.4, "gold", "gold", 10)
	k.pane(p + Vector3(0, 6.2, 2.33), 0.9, 1.4)
	k.lamp(p + Vector3(0, 10.4, 2.6), 7.0, lamp, 1.4, true)


static func _drowned_hands(k: CitadelKit, p: Vector3, lamp: Color) -> void:
	for s: float in [-1.0, 1.0]:                      # two stone hands out of the water, holding one light
		k.drum(p + Vector3(s * 2.4, 0, 0), 1.4, 0.9, 5.0, "marble", "marble", 9)
		k.box(p + Vector3(s * 1.7, 4.6, 0), Vector3(2.0, 0.8, 1.9), "marble", "ashlar")
		for i: int in 4:
			k.box(p + Vector3(s * 0.85, 5.4, -0.75 + i * 0.5), Vector3(0.35, 1.5 - 0.2 * absi(i - 1), 0.34), "marble", "ashlar")
	k.drum(p + Vector3(0, 5.5, 0), 0.2, 0.7, 0.9, "gold", "coal", 8)
	k.drum(p + Vector3(0, 6.3, 0), 0.55, 0.0, 1.5, "flame", "", 6, 1.0)
	k.lamp(p + Vector3(0, 7.0, 0.5), 10.0, lamp, 1.8, true)


# ------------------------------------------------------------------ the Cinder Shelf: red rock, ash, one great fire

static func _shelf(k: CitadelKit, t: int, lamp: Color, v: Dictionary) -> void:
	var g: Vector3 = ThreeTerraceCitadel.RING[t]
	var c: Vector2 = Vector2(g.x, g.y)
	var y: float = HEIGHTS[t]
	IslandBuilder.disc(k, c, g.z, y, ["mud", "dirt", "path"][t], [1.15, 1.05, 1.2][t])
	IslandBuilder._wall(k, c, g.z, y, 2.6, "cliff", "cliff", "", 0.85)
	var rng: DeterministicStream = DeterministicStream.new(int(v["scatter"]) + t)
	for i: int in 18:                                  # ash drifted against everything
		var p: Vector2 = c + Vector2.from_angle(rng.range_f(0, TAU)) * sqrt(rng.range_f(0.05, 0.85)) * g.z
		k.patch(p, rng.range_f(0.7, 2.4), y + 0.02 + i * 0.001, "cobble" if i % 3 == 0 else "fresh_earth", 300 + i, rng.range_f(0.65, 0.85))
	k.from(Vector3(c.x, 0, c.y))
	match t:
		0:
			k.campfire(Vector3(-5.6, y, -2.0))
			k.fires[-1]["at"] += k.origin        # campfire() keeps its smoke where it was told, not where it was put
			for tent: Array in [[-8.6, 0.0, 24.0, 1.9, 1.5], [-3.2, 0.1, -18.0, 1.8, 1.35], [-16.7, -0.8, 62.0, 2.0, 1.5], [-9.0, -5.0, 80.0, 1.7, 1.25]]:
				TerraceBuilder._tent(k, Vector3(tent[0], y, tent[1]), tent[2], tent[3], tent[4])
			# The lantern ground: a ring of standing stones round one great fire
			var ring: Vector2 = Vector2(0, 11.6)
			IslandBuilder.plaza(k, ring, 7.9, y + 0.03, "cobble", "dark", 0.9)
			for i: int in 11:
				var a: float = TAU * (i + 0.5) / 11.0
				var h: float = 1.0 if sin(a) > 0.2 else 2.6 + rng.range_f(0.0, 1.2)
				k.at(Vector3(ring.x + cos(a) * 8.6, y, ring.y + sin(a) * 8.6), rad_to_deg(-a)).box(Vector3.ZERO, Vector3(0.7, h, 1.2), "cliff", "wall_top")
			k.at(Vector3.ZERO)
			k.drum(Vector3(ring.x, y, ring.y), 1.9, 1.6, 0.5, "cliff", "coal", 10)
			k.drum(Vector3(ring.x, y + 0.5, ring.y), 1.1, 0.0, 2.4, "flame", "", 7, 1.0)
			k.drum(Vector3(ring.x + 0.5, y + 0.5, ring.y + 0.3), 0.6, 0.0, 1.5, "flame", "", 5, 1.0)
			k.lamp(Vector3(ring.x, y + 2.4, ring.y), 13.0, lamp, 2.4, true)
			k.fires.append({"at": Vector3(c.x + ring.x, y + 1.8, c.y + ring.y), "kind": "campfire"})
			for p: Array in [[-13.0, -14.0], [-4.0, -17.0], [4.0, -17.5], [17.0, -10.0], [-19.0, 6.0]]:
				_bare_tree(k, Vector3(p[0], y, p[1]), rng.range_f(2.8, 4.2), rng)
		1:
			k.drum(Vector3(3.4, y, 11.4), 1.7, 1.5, 0.6, "cliff", "coal", 12)     # a fire pit where a well would be
			k.brazier(Vector3(3.4, y + 0.5, 11.4), 1.3)
			for p: Array in [[-7.0, -13.5], [1.0, -15.0], [8.0, -13.0], [-3.0, 14.0]]:
				_bare_tree(k, Vector3(p[0], y, p[1]), rng.range_f(2.6, 3.8), rng)
			for h: Array in [[-1.0, -12.0, -8.0], [13.0, -9.5, -52.0], [-10.5, 13.0, 128.0]]:
				TerraceBuilder._shut_house(k, Vector3(h[0], y, h[1]), h[2], "canvas", "cliff")
		2:
			k.floor_rect(Rect2(-1.15, 4.2, 2.3, 8.0), y + 0.05, "rug", 0.95)
			for s: float in [-1.0, 1.0]:                # tall banners either side of the sealed doors
				for i: int in 3:
					var x: float = s * (4.6 + i * 2.4)
					var z: float = -9.0 + i * 1.2
					k.drum(Vector3(x, y, z), 0.4, 0.3, 3.8 - i * 0.6, "cliff", "wall_top", 6)
					k.hang(Vector3(x, y + 3.4 - i * 0.6, z + 0.45), 0.8, 2.0, "banner_red", 0.5)
				k.brazier(Vector3(s * 2.45, y, 9.0), 1.0)
			k.drum(Vector3(0, y, -10.5), 2.4, 1.8, 1.2, "cliff", "coal", 9)
			k.drum(Vector3(0, y + 1.2, -10.5), 1.2, 0.0, 3.0, "flame", "", 7, 1.0)
			k.lamp(Vector3(0, y + 2.4, -9.5), 8.0, lamp, 1.8, true)
	for i: int in 9:                                    # cairns, along the back where nobody walks
		var a: float = PI + 0.25 + i * (PI - 0.5) / 8.0
		var p: Vector3 = Vector3(cos(a), 0, sin(a)) * (g.z - 1.6) + Vector3(0, y, 0)
		if IslandBuilder._open(Vector2(p.x + c.x, p.z + c.y)):
			continue
		for j: int in 3:
			k.box(p + Vector3(0, j * 0.3, 0), Vector3(0.8 - j * 0.2, 0.3, 0.7 - j * 0.16), "cliff", "wall_top")
	k.from(Vector3.ZERO)


static func _bare_tree(k: CitadelKit, p: Vector3, h: float, rng: DeterministicStream) -> void:
	k.drum(p, 0.24, 0.08, h * 0.8, "dark_wood", "", 6)
	for i: int in 4:
		var y: float = h * (0.35 + i * 0.13)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var long: float = rng.range_f(0.6, 1.3)
		k.box(p + Vector3(side * long / 2.0, y, 0), Vector3(long, 0.1, 0.1), "dark_wood")
		k.box(p + Vector3(side * long, y, 0), Vector3(0.09, 0.55, 0.09), "dark_wood")


static func _spires(k: CitadelKit, rng: DeterministicStream) -> void:
	for i: int in 46:
		var p: Vector2 = Vector2(rng.range_f(-62, 62), rng.range_f(-66, 30))
		if ThreeTerraceCitadel.RING.any(func(g: Vector3) -> bool: return p.distance_to(Vector2(g.x, g.y)) < g.z + 4.0) or IslandBuilder._open(p):
			continue
		var r: float = rng.range_f(1.2, 3.6)
		var h: float = rng.range_f(8.0, 26.0)
		k.drum(Vector3(p.x, -28.0, p.y), r * 1.5, r, h, "cliff", "fresh_earth", 7)
		k.drum(Vector3(p.x, -28.0 + h, p.y), r * 0.7, r * 0.2, h * 0.2, "cliff", "cliff", 6)


static func _dead_tree(k: CitadelKit, p: Vector3, rng: DeterministicStream) -> void:
	k.drum(p, 2.2, 0.8, 16.0, "dark_wood", "", 8)
	for i: int in 9:
		var y: float = 8.0 + i * 1.0
		var a: float = i * 2.4
		var long: float = rng.range_f(3.0, 7.0)
		k.at(p + Vector3(0, y, 0), rad_to_deg(a)).box(Vector3(long / 2.0, 0, 0), Vector3(long, 0.4, 0.4), "dark_wood").box(Vector3(long, 0, 0), Vector3(0.3, rng.range_f(1.0, 2.6), 0.3), "dark_wood")
	k.at(Vector3.ZERO)


static func _broken_arch(k: CitadelKit, p: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(p + Vector3(s * 5.0, 0, 0), Vector3(2.6, 17.0 if s < 0.0 else 12.0, 2.6), "ashlar", "marble")
	for i: int in 5:
		k.box(p + Vector3(-5.0 + i * 1.5, 16.6 + sin(i * 0.55) * 1.8, 0), Vector3(1.8, 1.4, 2.2), "ashlar", "marble")
	k.lamp(p + Vector3(-5.0, 18.0, 1.6), 8.0, Color("ff9140"), 1.4, true)
