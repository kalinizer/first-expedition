class_name Ruins extends RefCounted
## What stands in the rooms of a floor to explore, and what is left lying after whatever ended the place. See Places.gd.
## Everything stands against a wall or at the rim of the open ground and stays low: it is never in the way of an eye.


## p on the ground, its front turned so many degrees from south.
static func stand(s: ArenaSet, what: String, p: Vector2, turn: float = 0.0) -> void:
	var k: ArenaKit = s._k
	var old: bool = str(s._bp.place["age"]) != "new"
	var wood: String = "planks_old" if old else "planks"
	var charred: bool = str(s._bp.place["fate"]) in ["burnt", "quarrel"] and s._rng.chance(0.5)
	if charred:
		wood = "logs_old"
	var yaw: float = s._rng.range_f(-7.0, 7.0) if s._rng.chance(0.75) else s._rng.range_f(-40.0, 40.0)
	k.at(s._on(p), turn + yaw)
	match what:
		"table":
			k.box(Vector3(0, 0.62, 0), Vector3(1.5, 0.09, 0.75), wood)
			for x: float in [-0.62, 0.62]:
				k.box(Vector3(x, 0, 0), Vector3(0.1, 0.62, 0.6), "logs_old")
			k.drum(Vector3(0.3, 0.71, 0.1), 0.08, 0.10, 0.14, "iron", "", 7)
		"desk":
			k.box(Vector3(0, 0, 0), Vector3(1.3, 0.72, 0.6), wood, "planks").box(Vector3(-0.2, 0.72, 0.05), Vector3(0.45, 0.05, 0.32), "linen").drum(Vector3(0.45, 0.72, 0), 0.05, 0.05, 0.16, "bone", "gold", 6, 0.3)
		"counter":
			k.box(Vector3.ZERO, Vector3(2.4, 0.85, 0.55), wood, "planks")
			for x: float in [-0.8, -0.3, 0.6]:
				k.drum(Vector3(x, 0.85, 0), 0.08, 0.09, 0.18, "iron", "", 7)
		"bench":
			k.box(Vector3(0, 0.32, 0), Vector3(1.7, 0.09, 0.36), wood)
			for x: float in [-0.65, 0.65]:
				k.box(Vector3(x, 0, 0), Vector3(0.12, 0.32, 0.3), "logs_old")
		"shelf":
			for x: float in [-0.7, 0.7]:
				k.box(Vector3(x, 0, 0), Vector3(0.09, 1.25, 0.34), wood)
			for y: float in [0.15, 0.6, 1.1]:
				k.box(Vector3(0, y, 0), Vector3(1.4, 0.07, 0.34), wood)
			k.box(Vector3(-0.35, 0.67, 0), Vector3(0.3, 0.24, 0.22), "linen").drum(Vector3(0.3, 0.22, 0), 0.12, 0.09, 0.26, "stone_dark", "", 7)
		"books":
			k.box(Vector3.ZERO, Vector3(1.7, 1.3, 0.34), wood)
			for y: float in [0.12, 0.52, 0.92]:
				var x: float = -0.76
				while x < 0.7:
					var w: float = s._rng.range_f(0.07, 0.15)
					if s._rng.chance(0.8):
						k.box(Vector3(x, y, 0.16), Vector3(w, s._rng.range_f(0.2, 0.3), 0.08), s._rng.pick(["carpet", "canvas", "canvas_red", "linen"]))
					x += w + 0.02
		"bed":
			k.box(Vector3.ZERO, Vector3(0.95, 0.32, 1.7), wood).box(Vector3(0, 0.32, 0.1), Vector3(0.85, 0.09, 1.4), "linen").box(Vector3(0, 0.33, -0.62), Vector3(0.6, 0.15, 0.28), "linen")
		"rack":
			for x: float in [-0.6, 0.6]:
				k.box(Vector3(x, 0, 0), Vector3(0.1, 1.1, 0.1), wood)
			k.box(Vector3(0, 0.9, 0), Vector3(1.3, 0.09, 0.09), wood)
			for i: int in 4:
				if s._rng.chance(0.7):
					k.box(Vector3(-0.42 + i * 0.28, 0.05, 0.1), Vector3(0.05, 1.15, 0.05), "iron" if i % 2 else "logs")
		"anvil":
			k.drum(Vector3.ZERO, 0.32, 0.28, 0.42, "logs_old", "", 8).box(Vector3(0, 0.42, 0), Vector3(0.7, 0.22, 0.26), "iron")
		"forge", "oven":
			k.box(Vector3.ZERO, Vector3(1.4, 0.8, 0.9), "stone_dark", "wall_top").box(Vector3(0, 0.8, -0.2), Vector3(0.7, 0.75, 0.5), "stone_dark", "wall_top")
			k.box(Vector3(0, 0.25, 0.44), Vector3(0.55, 0.38, 0.05), "ash", "", 0.0)
		"altar":
			k.box(Vector3.ZERO, Vector3(2.0, 0.18, 1.1), "stone_dark", "wall_top").box(Vector3(0, 0.18, 0), Vector3(1.4, 0.72, 0.6), "wall", "carpet")
			for x: float in [-0.5, 0.5]:
				k.drum(Vector3(x, 0.9, 0), 0.05, 0.05, 0.24, "bone", "gold", 6, 0.4)
		"candles":
			for i: int in 5:
				k.drum(Vector3(s._rng.range_f(-0.4, 0.4), 0, s._rng.range_f(-0.25, 0.25)), 0.05, 0.05, s._rng.range_f(0.08, 0.28), "bone", "gold", 6, 0.4)
		"tomb":
			k.box(Vector3.ZERO, Vector3(1.0, 0.55, 1.9), "stone_dark").box(Vector3(0.12 if s._rng.chance(0.5) else 0.0, 0.55, 0), Vector3(1.1, 0.14, 2.0), "wall_top")
		"statue":
			k.box(Vector3.ZERO, Vector3(0.95, 0.5, 0.95), "wall", "wall_top").drum(Vector3(0, 0.5, 0), 0.30, 0.20, 0.8, "stone_dark", "", 8)
			if s._rng.chance(0.5):           # the other half of them lost their heads
				k.drum(Vector3(0, 1.3, 0), 0.14, 0.12, 0.26, "stone_dark", "", 8)
		"pillar":
			k.box(Vector3.ZERO, Vector3(0.8, 0.22, 0.8), "wall_top").drum(Vector3(0, 0.22, 0), 0.30, 0.27, s._rng.pick([0.5, 0.9, 1.5]), "wall", "", 10)
		"throne":
			k.box(Vector3.ZERO, Vector3(1.9, 0.2, 1.3), "wall_top", "carpet").box(Vector3(0, 0.2, 0), Vector3(0.8, 0.42, 0.7), wood).box(Vector3(0, 0.2, -0.36), Vector3(0.85, 1.35, 0.12), wood, "gold")
		"well":
			k.drum(Vector3.ZERO, 0.72, 0.68, 0.6, "wall", "wall_top", 10).drum(Vector3(0, 0.605, 0), 0.5, 0.5, 0.01, "stone_dark", "stone_dark", 10)
			for x: float in [-0.7, 0.7]:
				k.box(Vector3(x, 0, 0), Vector3(0.1, 1.5, 0.1), wood)
			k.box(Vector3(0, 1.45, 0), Vector3(1.6, 0.1, 0.1), wood)
		"trough":
			k.box(Vector3.ZERO, Vector3(1.8, 0.42, 0.55), wood).box(Vector3(0, 0.40, 0), Vector3(1.6, 0.03, 0.38), "stone_dark")
		"pool":
			k.box(Vector3.ZERO, Vector3(2.6, 0.24, 1.7), "wall", "wall_top").box(Vector3(0, 0.225, 0), Vector3(2.1, 0.03, 1.2), "rune")
		"stall":
			for x: float in [-0.8, 0.8]:
				k.box(Vector3(x, 0, 0.25), Vector3(0.08, 1.45, 0.08), wood)
			k.box(Vector3(0, 0, 0), Vector3(1.8, 0.65, 0.6), wood).box(Vector3(0, 1.42, 0), Vector3(2.0, 0.05, 1.0), s._rng.pick(["canvas_red", "canvas", "linen"]))
		"hay":
			k.drum(Vector3.ZERO, 0.85, 0.35, 0.75, "hay", "hay", 9)
		"sacks":
			for i: int in 3:
				k.drum(Vector3((i - 1) * 0.5, 0, s._rng.range_f(-0.15, 0.15)), 0.26, 0.16, 0.55, "linen", "", 8)
		"millstone":
			k.drum(Vector3.ZERO, 0.95, 0.95, 0.3, "wall", "wall_top", 14).drum(Vector3(0, 0.3, 0), 0.85, 0.85, 0.24, "stone_dark", "wall_top", 14).drum(Vector3(0, 0.54, 0), 0.09, 0.08, 0.7, "logs_old", "", 6)
		"dummy":
			k.drum(Vector3.ZERO, 0.08, 0.07, 1.35, "logs_old", "", 6).box(Vector3(0, 0.95, 0), Vector3(0.95, 0.09, 0.09), "logs_old").drum(Vector3(0, 0.6, 0), 0.2, 0.24, 0.5, "hay", "", 8)
		"bars":
			for i: int in 7:
				k.box(Vector3(-0.9 + i * 0.3, 0, 0), Vector3(0.05, 1.3, 0.05), "iron")
			k.box(Vector3(0, 1.25, 0), Vector3(1.95, 0.08, 0.09), "iron")
		"strongbox":
			k.box(Vector3.ZERO, Vector3(0.8, 0.5, 0.5), "iron", "iron").box(Vector3(0, 0.2, 0.26), Vector3(0.14, 0.14, 0.03), "gold")
		"ore":
			for i: int in 4:
				k.drum(Vector3(s._rng.range_f(-0.6, 0.6), 0, s._rng.range_f(-0.2, 0.3)), s._rng.range_f(0.25, 0.5), 0.12, s._rng.range_f(0.3, 0.7), "stone_dark", "gold" if i == 0 else "", 6)
		"bollards":
			for x: float in [-0.7, 0.7]:
				k.drum(Vector3(x, 0, 0), 0.20, 0.24, 0.6, "stone_dark", "wall_top", 8)
		"loom":
			for x: float in [-0.7, 0.7]:
				k.box(Vector3(x, 0, 0), Vector3(0.1, 1.2, 0.5), wood)
			k.box(Vector3(0, 0.35, 0), Vector3(1.3, 0.75, 0.04), "linen").box(Vector3(0, 1.1, 0), Vector3(1.5, 0.1, 0.1), wood)
		"platform":
			k.box(Vector3.ZERO, Vector3(3.2, 0.28, 1.6), wood, "planks")
			k.box(Vector3(-1.5, 0.28, -0.7), Vector3(0.12, 1.5, 0.12), wood).box(Vector3(1.5, 0.28, -0.7), Vector3(0.12, 1.5, 0.12), wood).box(Vector3(-1.1, 0.4, -0.7), Vector3(0.7, 1.35, 0.05), "canvas_red")
		"bed_of_earth":
			k.box(Vector3.ZERO, Vector3(1.9, 0.16, 0.8), wood, "logs_old")
		"campseat":
			k.drum(Vector3.ZERO, 0.24, 0.24, 0.36, "logs", "planks", 8).drum(Vector3(0.8, 0, 0.3), 0.22, 0.22, 0.3, "logs", "planks", 8)
	k.at(Vector3.ZERO)
	match what:                              # those the other floors have as well
		"barrels": s._barrels(p, 2)
		"crates": s._crates(p, 2)
		"cart": s._cart(p, s._rng.range_f(-30, 30))
		"tree": s._tree(p, s._rng.range_f(1.6, 2.2))
		"tent": s._tent(p, 0.75, s._rng.pick(["hide", "canvas_red"]))
		"bed_of_earth": s._bush(p, 0.55)


## One thing the end of the place left behind.
static func leave(s: ArenaSet, what: String, p: Vector2) -> void:
	match what:
		"rubble": s._rubble(p, 4)
		"bones": s._bones(p, 5)
		"arrows":
			for i: int in 3:
				s._doodad("arrows", p + Vector2(s._rng.range_f(-1, 1), s._rng.range_f(-1, 1)), 0.8)
		"bush": s._bush(p, s._rng.range_f(0.5, 0.95))
		"tree": s._tree(p, s._rng.range_f(1.5, 2.3))
		"deadtree": s._dead_tree(p, s._rng.range_f(1.6, 2.4))
		"boulder": s._boulder(p, s._rng.range_f(0.35, 0.7))
		"barrels": s._barrels(p, 1)
		"crates": s._crates(p, 1)
		"cart": s._cart(p, s._rng.range_f(-60, 60))
		"planks": s._planks_down(p, 3)
		"stakes": s._stakes(p, 3, Vector2(0.55, 0.1), s._rng.pick([-0.4, 0.4]))
		"skulls": s._skull_post(p, 1.2)
		"graves":
			s._wear(p, 0.7, "earth")
			s._k.at(Vector3(p.x, 0, p.y), s._rng.range_f(-12, 12)).box(Vector3.ZERO, Vector3(0.09, 0.85, 0.09), "planks_old").box(Vector3(0, 0.52, 0), Vector3(0.46, 0.09, 0.07), "planks_old")
			s._k.at(Vector3.ZERO)
		"char":
			s._wear(p, 1.3, "earth", 1.5)
			for i: int in 3:
				s._k.at(Vector3(p.x + (i - 1) * 0.5, 0, p.y + s._rng.range_f(-0.3, 0.3)), s._rng.range_f(-30, 30)).box(Vector3.ZERO, Vector3(0.15, s._rng.range_f(0.3, 1.1), 0.15), "logs_old")
			s._k.at(Vector3.ZERO)


## A stretch of wall in what this place was built of, ragged along the top.
static func wall(s: ArenaSet, a: Vector2, b: Vector2, tall: float) -> void:
	var of: String = s._bp.place["walls"]
	var broken: float = float(Places.fate(s._bp)["broken"])
	var long: float = a.distance_to(b)
	var piece: float = {"timber": 2.0, "boards": 1.5, "rock": 1.1}.get(of, 1.15)
	var n: int = maxi(1, roundi(long / piece))
	var yaw: float = -rad_to_deg((b - a).angle())
	for i: int in n:
		var p: Vector2 = a.lerp(b, (i + 0.5) / n)
		var len: float = long / n
		var h: float = tall * s._rng.range_f(0.80, 1.08)
		if s._rng.chance(broken * 0.7) or n > 1 and (i == 0 or i == n - 1) and s._rng.chance(0.5):
			h *= s._rng.range_f(0.30, 0.7)
		s._k.at(Vector3(p.x, 0, p.y), yaw)
		match of:
			"timber":
				s._k.palisade(Vector3(-len * 0.5, 0, 0), len, h)
			"boards":
				s._k.box(Vector3.ZERO, Vector3(len + 0.02, h, 0.2), "planks" if s._rng.chance(0.6) else "planks_old", "logs_old")
				s._k.box(Vector3(-len * 0.5, 0, 0), Vector3(0.26, minf(tall, h + 0.18), 0.28), "logs_old")
			"rock":
				s._k.box(Vector3.ZERO, Vector3(len + 0.1, h, s._rng.range_f(0.55, 0.8)), "stone_dark", "stone_dark")
			_:
				s._k.box(Vector3.ZERO, Vector3(len + 0.02, h, 0.52), "wall", "wall_top")
		if h < tall * 0.6 and s._rng.chance(0.7):
			s._k.at(Vector3.ZERO)
			s._rubble(p + (b - a).orthogonal().normalized() * s._rng.range_f(-0.9, 0.9), 2)
	s._k.at(Vector3.ZERO)


## What a house was for, along the walls that still stand, facing whoever comes in.
static func live_in(s: ArenaSet, h: Dictionary, part: int) -> void:
	var half: Vector2 = (h["size"] as Vector2) * 0.5
	var turn: float = h["turn"]
	var taken: Array[Vector2] = []
	for what: String in Places.use(s._bp, part).get("props", []):
		for i: int in 14:
			var side: int = s._rng.pick([0, 0, 1, 2, 3])
			var u: float = s._rng.range_f(-0.78, 0.78)
			var at: Vector2 = [Vector2(u * half.x, -half.y + 0.85), Vector2(u * half.x, half.y - 0.85), Vector2(-half.x + 0.85, u * half.y), Vector2(half.x - 0.85, u * half.y)][side]
			var p: Vector2 = (h["at"] as Vector2) + at.rotated(turn)
			var back: Vector2 = [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)][side].rotated(turn)
			# Against something that stands, and with room of its own
			if taken.any(func(o: Vector2) -> bool: return o.distance_to(p) < 1.9) or s._bp.land.at(p) != Country.OPEN \
					or s._bp.land.at(p + back * 0.85) == Country.OPEN and s._bp.land.at(p + back * 1.1) == Country.OPEN:
				continue
			taken.append(p)
			var face: float = -rad_to_deg(turn) + [0.0, 180.0, 90.0, -90.0][side]
			if absf(wrapf(face, -180.0, 180.0)) > 110.0:       # nobody looks at the back of a shelf
				face += 180.0
			stand(s, what, p, face)
			break


## The middle of a part: its light, whatever stood in the open, and then what happened.
static func furnish(s: ArenaSet, r: int) -> void:
	var b: FloorBlueprint = s._bp
	var l: Country = b.land
	var mid: Vector2 = l.sites[r]
	var use: Dictionary = Places.use(b, r)
	var wide: float = l.room_for[r]
	var taken: Array[Vector2] = [mid]
	for d: Dictionary in b.room_nav_graph[r]:
		taken.append(l.next(mid, d["at"]))
	var lamp: Vector2 = _edge_of(s, mid, wide, taken, true)
	s._torch(lamp, 1.5)
	if r == b.goal_room:
		for side: float in [-1.0, 1.0]:
			s._brazier(l.beside(mid + Vector2(side * 2.6, -1.6), mid))
		s._pole_flag(l.beside(mid + Vector2(0.0, -2.6), mid), 3.2)
	if not use.has("walls"):
		for what: String in use.get("props", []):
			stand(s, what, _edge_of(s, mid, wide, taken, true))
	var fate: Dictionary = Places.fate(b)
	for i: int in 4:
		leave(s, Places._drawn(fate["leaves"], s._rng), _edge_of(s, mid, wide + 2.5, taken, false))
	if str(fate["ground"]) != "":
		s._wear(mid + Vector2(s._rng.range_f(-3, 3), s._rng.range_f(-3, 3)), s._rng.range_f(1.4, 2.8), fate["ground"], 0.8)


## On the rim of the open ground round a place, apart from what is there already.
static func _edge_of(s: ArenaSet, mid: Vector2, wide: float, taken: Array[Vector2], back: bool) -> Vector2:
	var best: Vector2 = mid
	var top: float = -INF
	for i: int in 9:
		var a: float = s._rng.range_f(PI * 1.05, PI * 1.95) if back else s._rng.range_f(0.0, TAU)
		var p: Vector2 = s._bp.land.beside(mid + Vector2.from_angle(a) * wide * s._rng.range_f(0.75, 1.15), mid)
		p = p.move_toward(mid, 0.35)
		var room: float = minf(p.distance_to(mid), 3.5)
		for o: Vector2 in taken:
			room = minf(room, p.distance_to(o) * 1.2)
		if room > top:
			top = room
			best = p
	taken.append(best)
	return best
