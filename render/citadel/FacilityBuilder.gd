class_name FacilityBuilder extends RefCounted
## One function per facility. Level 0 is a staked-out foundation, 1 is built, 2 and up add to it.

const LOW: float = ThreeTerraceCitadel.LOW
const MID: float = ThreeTerraceCitadel.MID
const HIGH: float = ThreeTerraceCitadel.HIGH
const ON_TERRACE: Array = [["plaza", "memorial", "yard", "barracks"], ["mess", "synthesis", "smithy", "workshop", "altar"],
	["promotion", "quarters", "arena", "tactics", "gifts"]]
## What stands when nobody says otherwise.
const DEFAULT: Dictionary = {"plaza": 1, "memorial": 1, "yard": 1, "barracks": 1, "mess": 1, "synthesis": 1, "smithy": 1, "workshop": 0,
	"altar": 0, "promotion": 1, "quarters": 0, "arena": 0, "tactics": 0, "gifts": 0}


## Where to build it. In a settlement with a plan everything is built where the first one has it, and carried: _onto().
static func at(id: String) -> Vector3:
	return ThreeTerraceCitadel.PADS[id]["at"] if not ThreeTerraceCitadel.planned() else ThreeTerraceCitadel._pads_home[id]["at"]


## From here on the kit builds where this building, ruin or place stands now, turned as it is.
static func _onto(k: CitadelKit, id: String) -> void:
	if ThreeTerraceCitadel.planned():
		var move: Variant = ThreeTerraceCitadel.move_of(id)
		k.carried(move if move != null else Transform3D(Basis.IDENTITY, ThreeTerraceCitadel.NOWHERE))


static func build(k: CitadelKit, id: String, level: int) -> void:
	_onto(k, id)
	_raise(k, id, level)
	k.carried(Transform3D.IDENTITY)


static func _raise(k: CitadelKit, id: String, level: int) -> void:
	match id:
		"plaza": _plaza(k, level)
		"memorial": _memorial(k, level)
		"yard": _yard(k, level)
		"barracks": _barracks(k, level)
		"mess": _mess(k, level)
		"synthesis": _synthesis(k)
		"smithy": _smithy(k, level)
		"workshop": _workshop(k, level)
		"altar": _altar(k, level)
		"promotion": _promotion(k)
		"quarters": _quarters(k, level)
		"arena": _arena(k, level)
		"tactics": _tactics(k, level)
		"gifts": _gifts(k, level)


# ------------------------------------------------------------------ lower courtyard

static func _plaza(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("plaza")
	k.drum(p, 2.95, 2.8, 0.14, "wall", "flag", 18)
	k.drum(p + Vector3(0, 0.14, 0), 2.35, 2.25, 0.12, "wall", "flag", 18)
	k.seal(p + Vector3(0, 0.275, 0), 1.75, "rune", 0.9)
	k.lamp(p + Vector3(0, 0.9, 0), 5.5, Color("4cc3f5"), 1.5, true)
	for a: int in 6:
		var q: Vector3 = p + Vector3(cos(TAU * (a + 0.5) / 6.0), 0, sin(TAU * (a + 0.5) / 6.0)) * 2.6
		var h: float = [1.9, 1.2, 2.3, 2.5, 1.6, 1.0][a]
		k.box(q, Vector3(0.5, h, 0.5), "moss_wall" if a % 3 == 0 else "wall", "wall_top")
		k.box(q + Vector3(0, h * 0.35, 0.26), Vector3(0.18, h * 0.45, 0.03), "rune", "", 0.9)
		if h > 1.5:
			k.box(q + Vector3(0, h + (0.35 if level > 1 else 0.0), 0), Vector3(0.28, 0.28, 0.28), "rune", "rune", 1.0)
	if level > 1:
		k.drum(p + Vector3(0, 0.26, 0), 2.05, 2.0, 0.05, "gold", "gold", 18)
		k.seal(p + Vector3(0, 0.33, 0), 1.75, "rune", 1.0)


static func _memorial(k: CitadelKit, _level: int) -> void:
	var p: Vector3 = at("memorial")
	k.box(p + Vector3(0, 0, 0.1), Vector3(5.0, 0.12, 1.9), "flag")
	k.box(p + Vector3(0, 0, -0.9), Vector3(5.0, 2.0, 0.4), "iron", "wall_top")
	k.box(p + Vector3(0, 2.0, -0.9), Vector3(5.4, 0.16, 0.6), "wall_top")
	for i: int in 5:
		k.box(p + Vector3(-2.0 + i, 0.5, -0.66), Vector3(0.68, 1.2, 0.1), "dark", "iron")
		k.box(p + Vector3(-2.0 + i, 0.42, -0.58), Vector3(0.78, 0.08, 0.24), "wall_top")
		k.drum(p + Vector3(-1.62 + i, 0.5, -0.5), 0.045, 0.04, 0.12, "linen", "", 5)
		k.drum(p + Vector3(-1.62 + i, 0.62, -0.5), 0.035, 0.0, 0.1, "flame", "", 4, 1.0)
	k.lamp(p + Vector3(0, 0.9, 0.2), 3.6, Color("ffb866"), 1.1)
	# Wind chimes on two crooked posts, and flowers
	for s: float in [-1.0, 1.0]:
		var q: Vector3 = p + Vector3(s * 2.7, 0, 0.7)
		k.drum(q, 0.06, 0.05, 1.9, "dark_wood", "", 5)
		k.box(q + Vector3(-s * 0.3, 1.82, 0), Vector3(0.8, 0.06, 0.06), "dark_wood")
		for i: int in 4:
			k.hang(q + Vector3(-s * (0.05 + i * 0.17), 1.8, 0), 0.055, 0.34 + 0.09 * ((i * 2) % 3), "gold" if i % 2 == 0 else "linen", 1.1)
	for i: int in 7:
		k.box(p + Vector3(-2.1 + i * 0.7, 0.12, 0.72 + 0.1 * (i % 2)), Vector3(0.1, 0.13, 0.1), ["linen", "canvas_red", "gold"][i % 3])


static func relic(k: CitadelKit, i: int) -> void:
	_onto(k, "memorial")
	var p: Vector3 = at("memorial") + Vector3(-2.0 + i % 5, 0.56 + (0.0 if i < 5 else 0.62), -0.55)
	k.box(p, Vector3(0.1, 0.72, 0.05), "wall_top", "", 0.35)
	k.box(p + Vector3(0, 0.72, 0), Vector3(0.36, 0.08, 0.08), "gold", "", 0.5)
	k.box(p + Vector3(0, 0.80, 0), Vector3(0.08, 0.2, 0.06), "logs")
	k.carried(Transform3D.IDENTITY)


static func _dummy(k: CitadelKit, d: Vector3, armoured: bool) -> void:
	k.drum(d, 0.32, 0.3, 0.1, "logs", "planks", 8)
	k.drum(d, 0.09, 0.09, 1.55, "logs", "", 6)
	k.drum(d + Vector3(0, 0.55, 0), 0.32, 0.27, 0.72, "iron" if armoured else "hay", "hay", 8)
	k.drum(d + Vector3(0, 1.34, 0), 0.2, 0.17, 0.32, "iron" if armoured else "canvas", "canvas", 8)
	k.box(d + Vector3(0, 1.02, 0), Vector3(1.15, 0.1, 0.1), "planks")
	k.box(d + Vector3(0, 0.8, 0.3), Vector3(0.24, 0.24, 0.04), "canvas_red")


static func _yard(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("yard")
	k.floor_rect(Rect2(p.x - 3.3, p.z - 2.5, 6.6, 5.0), 0.035, "mud", 1.3)
	for x: float in [-3.3, -1.1, 1.1, 3.3]:
		k.drum(p + Vector3(x, 0, -2.5), 0.11, 0.1, 0.85, "logs", "planks", 6)
	for z: float in [-0.4, 2.5]:
		k.drum(p + Vector3(3.3, 0, z), 0.11, 0.1, 0.85, "logs", "planks", 6)
	k.box(p + Vector3(0, 0.5, -2.5), Vector3(6.6, 0.1, 0.09), "planks")
	k.box(p + Vector3(3.3, 0.5, 0), Vector3(0.09, 0.1, 5.0), "planks")
	for i: int in 3:
		_dummy(k, p + Vector3(-2.0 + i * 2.0, 0.03, -1.6), level >= 2 and i != 1)
	# A rack of blunt swords, a target on straw
	k.box(p + Vector3(2.75, 0, 0.6), Vector3(0.12, 0.85, 1.7), "planks")
	for i: int in 4:
		k.box(p + Vector3(2.62, 0.2, 0.0 + i * 0.38), Vector3(0.05, 0.95, 0.08), "wall_top" if i % 2 == 0 else "logs")
	k.box(p + Vector3(2.4, 0.03, 2.0), Vector3(0.9, 0.55, 0.6), "hay")
	k.box(p + Vector3(1.6, 0.03, 2.15), Vector3(0.6, 0.45, 0.5), "hay")
	if level >= 2:
		k.flag(p + Vector3(-3.3, 0, -2.5), 2.5, "banner_blue", 1.0, 0.6)
		k.box(p + Vector3(-2.7, 0.03, 1.9), Vector3(0.16, 0.5, 1.0), "planks")
		k.box(p + Vector3(-2.1, 0.03, 1.9), Vector3(0.16, 0.8, 1.0), "planks")
		k.box(p + Vector3(-1.5, 0.03, 1.9), Vector3(0.16, 0.5, 1.0), "planks")
	if level >= 3:
		k.flag(p + Vector3(3.3, 0, -2.5), 2.5, "banner_red", 1.0, 0.6)
		k.floor_rect(Rect2(p.x - 1.2, p.z - 0.4, 2.8, 2.2), 0.045, "path", 1.1)
		k.torch(p + Vector3(-3.3, 0, 0.2), 1.3).torch(p + Vector3(3.3, 0, 2.5), 1.3)


## Level 1 has eight beds. Each level adds four: bunks over the back row, over the front row, then tents.
static func _barracks(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("barracks")
	k.box(p, Vector3(7.0, 0.05, 6.6), "planks")
	var zb: float = p.z - 3.3
	k.box(Vector3(p.x, 0, zb), Vector3(7.3, 1.75, 0.26), "logs", "planks")
	k.box(Vector3(p.x + 3.55, 0, p.z - 1.0), Vector3(0.26, 1.0, 4.6), "logs", "planks")
	k.box(Vector3(p.x - 3.55, 0, p.z + 0.35), Vector3(0.26, 0.75, 2.0), "logs", "planks")
	for x: float in [-3.55, 0.0, 3.55]:
		k.box(Vector3(p.x + x, 0, zb), Vector3(0.36, 2.1, 0.36), "dark_wood")
	k.opens = true
	k.slope(Vector3(p.x - 4.0, 2.55, zb - 0.6), Vector3(p.x + 4.0, 2.55, zb - 0.6), Vector3(p.x + 4.0, 1.95, zb + 0.7), Vector3(p.x - 4.0, 1.95, zb + 0.7), "thatch" if level < 3 else "roof")
	k.opens = false
	k.hang(Vector3(p.x - 1.4, 2.2, zb + 0.35), 1.1, 0.7, "tatter", 0.3)
	for i: int in 8:
		var b: Vector3 = _bed(i)
		b.y = 0.05
		k.bed(b, ["tatter", "canvas", "canvas_red", "hay"][(i * 3) % 4])
		if (i < 4 and level >= 2) or (i >= 4 and level >= 3):
			k.bed(b, ["canvas", "banner_blue", "tatter", "canvas_red"][i % 4], "dark_wood", 1.0)
			for s: int in 3:
				k.box(b + Vector3(-0.56, 0.3 + s * 0.32, 0.6), Vector3(0.05, 0.05, 0.36), "logs")
	k.torch(Vector3(p.x - 3.3, 0, zb + 0.5), 1.5).torch(Vector3(p.x + 3.2, 0, p.z + 0.1), 1.4)
	k.crate(Vector3(p.x - 0.05, 0.05, p.z - 0.4), 0.42, 20.0)
	k.box(Vector3(p.x + 0.9, 0.05, p.z - 0.45), Vector3(0.5, 0.3, 0.4), "planks")
	if level >= 4:
		for i: int in 4:
			var b: Vector3 = _bed(16 + i)
			if ThreeTerraceCitadel.planned():
				k.carried(ThreeTerraceCitadel._moves[ThreeTerraceCitadel.cell_of(b, 0)])
			k.box(b, Vector3(1.0, 0.16, 1.9), "hay", "canvas")
			k.box(b + Vector3(0, 0.16, 0.3), Vector3(1.02, 0.08, 1.2), "canvas_red")
			k.box(b + Vector3(0, 0.16, -0.7), Vector3(0.66, 0.1, 0.32), "linen")


## Where bed n stands, and where its pillow is. 0 to 7 the floor, 8 to 15 the bunks above, 16 to 19 outside, where there is room.
static func bed_at(n: int) -> Vector3:
	return ThreeTerraceCitadel.moved(_bed(n)) if ThreeTerraceCitadel.planned() else _bed(n)


static func _bed(n: int) -> Vector3:
	if n >= 16:
		var home: Vector3 = [Vector3(3.3, LOW, 6.3), Vector3(-14.4, LOW, 14.0), Vector3(-12.9, LOW, 14.0), Vector3(-11.4, LOW, 14.0)][mini(n - 16, 3)]
		return home if ThreeTerraceCitadel.planned() else ThreeTerraceCitadel.moved(home)
	var p: Vector3 = at("barracks")
	var i: int = n % 8
	return Vector3(p.x - 2.62 + (i % 4) * 1.74, 0.05 + (1.0 if n >= 8 else 0.0), p.z - 2.1 if i < 4 else p.z + 1.45)


# ------------------------------------------------------------------ middle terrace

static func _mess(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("mess")
	k.hall(p, 7.0, 5.4, 2.1, "planks", "wall", "roof" if level >= 2 else "thatch")
	var zb: float = p.z - 2.7
	for i: int in 2:
		var t: Vector3 = p + Vector3(-1.8 + i * 3.3, 0.06, 0.95)
		k.table(t, 2.5, 0.8)
		k.bench(t + Vector3(0, 0, -0.72), 2.3).bench(t + Vector3(0, 0, 0.72), 2.3)
		for j: int in 3:
			k.drum(t + Vector3(-0.8 + j * 0.8, 0.65, 0.12 - 0.2 * (j % 2)), 0.11, 0.15, 0.09, "linen", ["mud", "hay", "leaf"][j], 6)
		k.drum(t + Vector3(0.35, 0.65, 0.2), 0.05, 0.05, 0.16, "linen", "", 5)
		k.lamp(t + Vector3(0.35, 1.0, 0), 3.4, Color("ffba6a"), 0.9)
	# Hearth, pot, chimney
	k.box(p + Vector3(-0.7, 0.06, -2.05), Vector3(2.0, 0.85, 0.9), "wall", "iron")
	k.box(p + Vector3(-0.7, 0.14, -1.58), Vector3(0.9, 0.48, 0.06), "flame", "", 1.0)
	k.drum(p + Vector3(-0.7, 0.91, -2.05), 0.36, 0.46, 0.44, "iron", "mud", 8)
	k.box(p + Vector3(-0.7, 0.9, -2.6), Vector3(1.0, 2.6, 0.6), "wall", "coal")
	k.lamp(p + Vector3(-0.7, 0.9, -1.0), 4.8, Color("ff9c48"), 1.6, true)
	k.fires.append({"at": p + Vector3(-0.7, 1.5, -2.0), "kind": "steam"})
	k.fires.append({"at": p + Vector3(-0.7, 3.6, -2.7), "kind": "chimney"})
	k.barrel(p + Vector3(-2.9, 0.06, -2.0)).barrel(p + Vector3(-2.2, 0.06, -2.2), 0.8, "water")
	k.box(p + Vector3(1.6, 0.06, -2.2), Vector3(1.8, 0.8, 0.5), "planks")
	for i: int in 4:
		k.box(p + Vector3(1.0 + i * 0.4, 0.86, -2.2), Vector3(0.26, 0.16, 0.3), ["leaf_gold", "bone", "leaf", "roof"][i])
	k.pane(Vector3(p.x + 1.7, MID + 1.12, zb + 0.17), 0.9, 0.62).pane(Vector3(p.x - 2.6, MID + 1.12, zb + 0.17), 0.7, 0.62)
	for i: int in 5:                          # sausages and herbs under the beam
		k.hang(p + Vector3(0.6 + i * 0.32, 1.95, -1.9), 0.12, 0.3, ["roof", "leaf", "roof", "hay", "leaf"][i], 0.4)
	if level >= 2:
		k.box(p + Vector3(3.0, 0.06, -1.6), Vector3(0.6, 1.6, 1.4), "books")
		k.box(p + Vector3(0, 0.07, 2.4), Vector3(2.4, 0.03, 0.6), "canvas_red")
	if level >= 3:
		k.hang(p + Vector3(-2.7, 2.0, -2.4), 0.8, 1.0, "banner_red", 0.2)
		k.drum(p + Vector3(2.7, 0.06, 1.9), 0.4, 0.4, 0.85, "logs", "gold", 8)
	_cots(k, level)


static func _cots(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("infirmary")
	_onto(k, "infirmary")
	for i: int in 3:
		var c: Vector3 = p + Vector3(-1.15 + i * 1.15, 0, -0.9)
		k.box(c, Vector3(0.88, 0.3, 1.75), "logs", "linen")
		k.box(c + Vector3(0, 0.3, 0.3), Vector3(0.9, 0.07, 1.05), "linen" if level < 3 else "banner_blue")
		k.box(c + Vector3(0, 0.3, -0.62), Vector3(0.6, 0.12, 0.3), "linen")
	for x: float in [-1.85, 1.85]:
		k.drum(p + Vector3(x, 0, -1.9), 0.07, 0.06, 2.1, "logs", "", 6)
	k.opens = true
	k.slope(p + Vector3(-2.0, 2.3, -2.1), p + Vector3(2.0, 2.3, -2.1), p + Vector3(2.0, 1.75, -1.0), p + Vector3(-2.0, 1.75, -1.0), "linen", 0.2)
	k.opens = false
	k.hang(p + Vector3(0, 1.95, -1.5), 0.5, 0.5, "canvas_red", 0.3)
	k.box(p + Vector3(1.8, 0, 0.1), Vector3(0.6, 0.6, 0.5), "planks", "linen")
	k.drum(p + Vector3(1.7, 0.6, 0.1), 0.06, 0.05, 0.2, "crystal", "", 5)
	k.drum(p + Vector3(1.92, 0.6, 0.05), 0.05, 0.05, 0.16, "roof", "", 5)


## In the middle of everything, on purpose.
static func _synthesis(k: CitadelKit) -> void:
	var p: Vector3 = at("synthesis")
	k.drum(p, 2.25, 2.1, 0.18, "iron", "iron", 14)
	k.drum(p + Vector3(0, 0.18, 0), 1.75, 1.7, 0.08, "dark", "iron", 14)
	k.seal(p + Vector3(0, 0.27, 0), 1.5, "rune_violet", 1.0)
	k.lamp(p + Vector3(0, 0.9, 0), 6.0, Color("a06bff"), 1.9, true)
	for i: int in 6:
		var a: float = TAU * (i + 0.5) / 6.0
		var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * 2.0
		var tall: float = 2.3 if sin(a) < -0.1 else 1.0
		k.box(q, Vector3(0.36, tall, 0.36), "iron", "iron")
		k.box(q + Vector3(0, tall * 0.3, 0.19), Vector3(0.14, tall * 0.5, 0.03), "rune_violet", "", 1.0)
		k.drum(q + Vector3(0, tall, 0), 0.14, 0.0, 0.42, "rune_violet", "", 4, 1.0)
	# Chains that lead in
	for s: float in [-1.0, 1.0]:
		for i: int in 5:
			k.box(p + Vector3(s * (0.9 + i * 0.2), 0.28, 0.5 - i * 0.12), Vector3(0.14, 0.05, 0.08), "wall_top")


static func _smithy(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("smithy")
	k.hall(p, 7.0, 5.2, 2.1, "flag", "wall", "slate" if level >= 2 else "roof")
	var zb: float = p.z - 2.6
	# Forge with a hood and a real chimney
	k.box(p + Vector3(1.7, 0.06, -1.7), Vector3(2.3, 0.95, 1.4), "wall", "iron")
	k.box(p + Vector3(1.7, 0.28, -0.98), Vector3(1.2, 0.55, 0.08), "flame", "", 1.0)
	k.box(p + Vector3(1.7, 1.01, -1.6), Vector3(1.7, 0.08, 0.95), "coal", "coal", 1.0)
	k.box(p + Vector3(1.7, 1.0, -2.45), Vector3(1.3, 3.0, 0.7), "wall", "coal")
	k.lamp(p + Vector3(1.5, 1.4, -0.4), 7.0, Color("ff7a2e"), 2.4, true)
	k.fires.append({"at": p + Vector3(1.7, 4.0, -2.5), "kind": "forge"})
	# Two anvils, quench barrel, racks of what they make
	for a: Vector3 in [Vector3(-0.3, 0.06, 0.1), Vector3(-0.3 + 2.4, 0.06, 0.9)] if level >= 2 else [Vector3(-0.3, 0.06, 0.1)]:
		k.drum(p + a, 0.34, 0.3, 0.45, "logs", "planks", 8)
		k.box(p + a + Vector3(0, 0.36, 0), Vector3(0.42, 0.14, 0.28), "iron")
		k.box(p + a + Vector3(0, 0.48, 0), Vector3(0.9, 0.22, 0.36), "iron", "wall_top")
		k.box(p + a + Vector3(0.12, 0.70, 0), Vector3(0.5, 0.04, 0.1), "flame", "", 1.0)
	k.box(p + Vector3(-2.2, 0.06, zb - p.z + 0.35), Vector3(2.2, 1.5, 0.14), "dark_wood")
	for i: int in 5 + mini(level, 3):
		var x: float = -3.1 + i * 0.30
		k.box(p + Vector3(x, 0.45, zb - p.z + 0.46), Vector3(0.08, 1.0, 0.04), "wall_top", "", 0.05)
		k.box(p + Vector3(x, 1.42, zb - p.z + 0.46), Vector3(0.24, 0.06, 0.06), "gold" if i % 3 == 0 else "iron")
	k.barrel(p + Vector3(-1.4, 0.06, -0.9), 1.0, "water")
	k.box(p + Vector3(2.9, 0.06, 0.4), Vector3(0.8, 0.45, 0.9), "logs", "coal")
	k.box(p + Vector3(-2.7, 0.06, 0.9), Vector3(1.1, 0.7, 0.7), "planks")
	k.box(p + Vector3(-2.6, 0.76, 0.9), Vector3(0.7, 0.06, 0.3), "wall_top")
	k.pane(Vector3(p.x - 0.2, MID + 1.15, zb + 0.17), 0.7, 0.6)
	if level >= 2:
		k.drum(p + Vector3(3.0, 0.06, -0.7), 0.42, 0.42, 1.0, "logs", "dark_wood", 8)
		k.flag(p + Vector3(-3.6, 0, 2.3), 2.2, "banner_red", 0.9, 0.55)
	if level >= 3:
		k.box(p + Vector3(-2.7, 0.8, 0.8), Vector3(0.5, 0.75, 0.3), "gold")
		k.lamp(p + Vector3(-2.0, 1.4, 0.4), 4.0, Color("ff9c48"), 1.2)


static func _workshop(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("workshop")
	if level <= 0:
		k.foundation(p, 4.4, 4.0, 210)
		k.sign_post(p + Vector3(-1.6, 0, 2.2))
		return
	k.hall(p, 4.4, 4.2, 2.0, "planks", "dark_wood", "thatch" if level == 1 else "slate")
	# Saw bench on the left, still on the right: wood and glass under one roof
	k.table(p + Vector3(-1.0, 0.06, 0.1), 1.5, 0.75, "planks")
	k.box(p + Vector3(-1.1, 0.68, 0.1), Vector3(1.7, 0.12, 0.24), "logs", "planks")
	k.box(p + Vector3(-0.6, 0.78, 0.1), Vector3(0.05, 0.3, 0.5), "wall_top")
	for i: int in 4:
		k.box(p + Vector3(-1.9 + i * 0.07, 0.06 + i * 0.12, 1.5), Vector3(0.9, 0.11, 0.24), "logs", "planks")
	k.table(p + Vector3(1.05, 0.06, -0.7), 1.5, 0.6, "dark_wood", 0.7)
	for i: int in 4:
		k.drum(p + Vector3(0.55 + i * 0.33, 0.85, -0.7), 0.1, 0.05, 0.22 + 0.08 * (i % 2), ["crystal", "roof", "leaf", "rune_violet"][i], "", 6, 0.35)
	k.drum(p + Vector3(1.5, 0.06, 0.6), 0.34, 0.42, 0.5, "iron", "leaf", 8)
	k.box(p + Vector3(1.5, 0.06, 0.6), Vector3(0.5, 0.1, 0.5), "flame", "", 1.0)
	k.fires.append({"at": p + Vector3(1.5, 0.7, 0.6), "kind": "steam"})
	k.lamp(p + Vector3(1.2, 1.0, 0.2), 3.8, Color("9fe07a"), 1.0, true)
	k.box(p + Vector3(-0.9, 0.06, -1.85), Vector3(2.0, 1.5, 0.3), "books" if level >= 2 else "planks")
	for i: int in 3:                          # bows and shields drying on the wall
		k.drum(p + Vector3(-1.5 + i * 0.6, 1.0, -1.64), 0.22, 0.2, 0.04, "planks", "canvas_red", 8)
	k.pane(p + Vector3(1.2, 1.1, -1.93), 0.7, 0.55)
	if level >= 2:
		k.drum(p + Vector3(0.7, 0.85, -1.3), 0.16, 0.05, 0.5, "crystal", "", 8, 0.6)
		k.crate(p + Vector3(-1.9, 0.06, -0.9), 0.5, 10.0)
	if level >= 3:
		k.flag(p + Vector3(2.4, 0, 1.9), 2.1, "banner_blue", 0.9, 0.55)


static func _altar(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("altar")
	if level <= 0:
		k.patch(Vector2(p.x, p.z), 1.7, MID + 0.035, "fresh_earth", 211)
		for i: int in 8:
			var a: float = TAU * i / 8.0
			if i != 2:
				k.box(p + Vector3(cos(a), 0, sin(a)) * 1.45, Vector3(0.6, 0.18 + 0.1 * (i % 3), 0.45), "wall", "wall_top")
		k.sign_post(p + Vector3(1.5, 0, 1.4))
		return
	k.drum(p, 1.7, 1.6, 0.16, "ashlar", "marble", 12)
	k.drum(p + Vector3(0, 0.16, 0), 1.1, 1.05, 0.14, "ashlar", "flag", 12)
	k.drum(p + Vector3(0, 0.3, 0), 0.42, 0.55, 0.55, "ashlar", "marble", 8)
	k.drum(p + Vector3(0, 0.85, 0), 0.4, 0.46, 0.1, "gold", "crystal", 10, 0.5)
	# One pillar for each stone
	var hue: Array = [["flame", Color("ff7a35")], ["crystal", Color("5fc3ff")], ["leaf", Color("9fe07a")]]
	for i: int in 3:
		var a: float = -PI / 2.0 + TAU * i / 3.0
		var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * 1.35
		var h: float = 1.25 if level == 1 else 1.7
		k.box(q, Vector3(0.36, h, 0.36), "ashlar", "marble")
		k.drum(q + Vector3(0, h + 0.05, 0), 0.0, 0.17, 0.2, hue[i][0], "", 5, 0.9)
		k.drum(q + Vector3(0, h + 0.25, 0), 0.17, 0.0, 0.24, hue[i][0], "", 5, 0.9)
		k.lamp(q + Vector3(0, h, 0.2), 2.8, hue[i][1], 1.0, true)
	if level >= 2:
		k.seal(p + Vector3(0, 0.31, 0), 1.0, "rune", 0.9)
	if level >= 3:
		k.drum(p + Vector3(0, 0.95, 0), 0.0, 0.2, 0.25, "crystal", "", 6, 1.0)
		k.drum(p + Vector3(0, 1.2, 0), 0.2, 0.0, 0.4, "crystal", "", 6, 1.0)


# ------------------------------------------------------------------ high keep

## No window, one door.
static func _promotion(k: CitadelKit) -> void:
	var p: Vector3 = at("promotion") + Vector3(0, 0, -2.7)
	k.box(p, Vector3(6.2, 3.1, 3.2), "iron", "wall_top", 0.0, 0.5)
	k.box(p + Vector3(0, 3.1, 0), Vector3(5.2, 0.6, 2.4), "iron", "wall_top")
	k.box(p + Vector3(0, 3.7, 0), Vector3(3.4, 0.5, 1.6), "iron", "wall_top")
	k.box(p + Vector3(0, 0, 1.55), Vector3(3.0, 2.6, 0.36), "ashlar", "marble", 0.0, 0.6)
	for s: float in [-1.0, 1.0]:
		k.box(p + Vector3(s * 0.56, 0, 1.72), Vector3(1.06, 2.15, 0.12), "iron", "gold")
		for i: int in 3:
			k.box(p + Vector3(s * 0.56, 0.35 + i * 0.65, 1.79), Vector3(0.8, 0.1, 0.05), "gold")
		k.drum(p + Vector3(s * 3.15, 0, 1.3), 0.55, 0.46, 3.7, "ashlar", "marble", 10)
		k.drum(p + Vector3(s * 3.15, 3.7, 1.3), 0.3, 0.0, 0.55, "flame", "", 6, 1.0)
		k.lamp(p + Vector3(s * 3.0, 3.6, 2.0), 5.0, Color("ffb04a"), 1.3)
		k.hang(p + Vector3(s * 2.15, 2.75, 1.66), 0.95, 2.1, "banner_red", 0.35)
	k.box(p + Vector3(0, 0, 1.80), Vector3(0.07, 2.15, 0.04), "gold", "gold", 0.9)
	k.drum(p + Vector3(0, 2.3, 1.75), 0.26, 0.26, 0.04, "gold", "gold", 8, 0.7)
	k.lamp(p + Vector3(0, 1.3, 2.8), 4.0, Color("ffd27a"), 1.1, true)
	k.box(p + Vector3(0, 0, 2.1), Vector3(3.2, 0.12, 0.7), "marble")


## Rooms with doors. Five beds a level, and nobody has to share a blanket.
static func _quarters(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("quarters")
	if level <= 0:
		k.foundation(p + Vector3(0, 0, 0.1), 8.2, 6.4, 212)
		k.sign_post(p + Vector3(3.2, 0, 3.5), "marble")
		return
	k.hall(p, 8.4, 6.8, 2.5, "dark_wood", "ashlar", "slate")
	var zb: float = p.z - 3.4
	k.floor_rect(Rect2(p.x - 3.4, p.z + 0.3, 6.8, 2.3), HIGH + 0.075, "rug", 1.0)
	for i: int in 5:
		var b: Vector3 = _suite(i)
		k.bed(b, "banner_blue" if i % 2 == 0 else "banner_red", "dark_wood")
		if level >= 2:
			k.bed(b, "banner_red" if i % 2 == 0 else "banner_blue", "dark_wood", 1.05)
		k.pane(Vector3(b.x, HIGH + 1.45, zb + 0.17), 0.62, 0.7)
		if i < 4:
			k.box(Vector3(b.x + 0.83, HIGH, zb + 1.35), Vector3(0.12, 1.25, 2.4), "dark_wood", "gold")
	# Where they sit in the evening
	k.table(p + Vector3(-1.4, 0.07, 1.4), 1.6, 0.9, "dark_wood")
	k.bench(p + Vector3(-1.4, 0.07, 0.6), 1.4).bench(p + Vector3(-1.4, 0.07, 2.2), 1.4)
	k.drum(p + Vector3(-1.4, 0.72, 1.4), 0.16, 0.24, 0.14, "gold", "leaf_gold", 8)
	k.drum(p + Vector3(-0.9, 0.72, 1.3), 0.05, 0.05, 0.22, "linen", "", 5)
	k.lamp(p + Vector3(-1.2, 1.3, 1.4), 5.0, Color("ffc27a"), 1.5)
	k.box(p + Vector3(-3.85, 0.06, 0.4), Vector3(0.4, 1.6, 1.4), "dark_wood", "dark_wood")
	k.box(p + Vector3(-3.63, 0.16, 0.4), Vector3(0.04, 1.35, 1.25), "books")
	k.box(p + Vector3(2.6, 0.07, 1.5), Vector3(0.9, 0.42, 0.9), "banner_red", "canvas_red")
	k.box(p + Vector3(3.05, 0.07, 1.5), Vector3(0.2, 0.9, 0.9), "dark_wood")
	if level >= 2:
		k.flag(p + Vector3(4.3, 0, 3.2), 2.8, "banner_blue", 1.1, 0.7)
		k.drum(p + Vector3(1.2, 0.07, 1.4), 0.3, 0.42, 0.5, "gold", "fresh_earth", 8)
		k.drum(p + Vector3(1.2, 0.57, 1.4), 0.4, 0.0, 0.9, "leaf", "", 7)


static func suite_at(n: int) -> Vector3:
	return ThreeTerraceCitadel.moved(_suite(n)) if ThreeTerraceCitadel.planned() else _suite(n)


static func _suite(n: int) -> Vector3:
	var p: Vector3 = at("quarters")
	return Vector3(p.x - 3.32 + (n % 5) * 1.66, p.y + 0.06 + (1.05 if n >= 5 else 0.0), p.z - 2.15)


static func _arena(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("arena")
	if level <= 0:
		k.foundation(p, 6.4, 5.6, 213)
		k.sign_post(p + Vector3(-2.6, 0, 3.1), "marble")
		return
	k.drum(p, 3.35, 3.25, 0.12, "ashlar", "marble", 20)
	k.drum(p + Vector3(0, 0.12, 0), 2.75, 2.7, 0.03, "path", "path", 20)
	k.seal(p + Vector3(0, 0.16, 0), 1.0, "rune_red", 0.15)
	for i: int in 14:
		var a: float = TAU * (i + 0.5) / 14.0
		if sin(a) > 0.55:                     # open toward the camera and the way in
			continue
		var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * 3.1
		k.box(q, Vector3(0.24, 0.95, 0.24), "ashlar", "gold")
		var b: float = TAU * (i + 1.5) / 14.0
		if sin(b) <= 0.55:
			var r: Vector3 = p + Vector3(cos(b), 0, sin(b)) * 3.1
			k.quad(q + Vector3(0, 0.66, 0), q + Vector3(0, 0.76, 0), r + Vector3(0, 0.76, 0), r + Vector3(0, 0.66, 0), "canvas_red", [Vector2(0, 0.1), Vector2.ZERO, Vector2(1.4, 0), Vector2(1.4, 0.1)])
	# Two steps for the ones who watch
	for i: int in 2 if level == 1 else 3:
		k.box(p + Vector3(0, i * 0.34, -3.55 - i * 0.42), Vector3(5.2, 0.36, 0.5), "ashlar", "dark_wood")
	k.flag(p + Vector3(-3.3, 0, -2.4), 2.9, "banner_red", 1.1, 0.7).flag(p + Vector3(3.3, 0, -2.4), 2.9, "banner_blue", 1.1, 0.7)
	k.brazier(p + Vector3(-3.5, 0, 1.3), 0.85).brazier(p + Vector3(3.5, 0, 1.3), 0.85)
	if level >= 2:
		for x: float in [-2.2, 0.0, 2.2]:
			k.hang(p + Vector3(x, 2.4, -4.3), 0.9, 1.4, "banner_blue" if x == 0.0 else "banner_red", 0.3)


static func _tactics(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("tactics")
	if level <= 0:
		k.patch(Vector2(p.x, p.z), 1.4, HIGH + 0.035, "fresh_earth", 214)
		for c: Vector3 in [Vector3(-1.2, 0, -0.9), Vector3(1.2, 0, -0.9), Vector3(-1.2, 0, 0.9), Vector3(1.2, 0, 0.9)]:
			k.box(p + c, Vector3(0.4, 0.2, 0.4), "ashlar", "marble")
		k.sign_post(p + Vector3(0, 0, 1.2), "marble")
		return
	k.floor_rect(Rect2(p.x - 1.7, p.z - 1.4, 3.4, 2.8), HIGH + 0.03, "rug", 0.9)
	k.table(p, 2.1, 1.25, "dark_wood", 0.62)
	k.floor_rect(Rect2(p.x - 0.95, p.z - 0.55, 1.9, 1.1), HIGH + 0.725, "parchment", 1.0)
	for m: Array in [[-0.6, -0.2, "banner_blue"], [-0.4, 0.1, "banner_blue"], [-0.65, 0.3, "banner_blue"], [0.35, -0.1, "roof"], [0.6, 0.15, "roof"], [0.5, -0.35, "roof"]]:
		k.box(p + Vector3(m[0], 0.73, m[1]), Vector3(0.11, 0.2, 0.11), m[2])
	k.drum(p + Vector3(0.95, 0.72, 0.5), 0.05, 0.05, 0.2, "linen", "", 5)
	k.lamp(p + Vector3(0.3, 1.5, 0.2), 4.0, Color("ffc27a"), 1.4)
	for s: float in [-1.0, 1.0]:              # a campaign awning on the far side only
		k.drum(p + Vector3(s * 1.6, 0, -1.5), 0.07, 0.06, 2.5, "dark_wood", "gold", 6)
	k.opens = true
	k.slope(p + Vector3(-1.9, 2.55, -1.75), p + Vector3(1.9, 2.55, -1.75), p + Vector3(1.9, 2.15, -0.65), p + Vector3(-1.9, 2.15, -0.65), "canvas_red", 0.25)
	k.opens = false
	if level >= 2:
		k.box(p + Vector3(0, 0.6, -1.55), Vector3(2.2, 1.3, 0.08), "parchment")
		k.box(p + Vector3(-1.7, 0, 0.3), Vector3(0.4, 1.1, 0.9), "dark_wood", "books")
	if level >= 3:
		k.drum(p + Vector3(1.75, 0, 0.6), 0.2, 0.1, 0.8, "gold", "gold", 6)
		k.drum(p + Vector3(1.75, 0.8, 0.6), 0.28, 0.28, 0.3, "crystal", "crystal", 8, 0.5)


static func _gifts(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("gifts")
	if level <= 0:
		k.patch(Vector2(p.x, p.z), 1.5, HIGH + 0.035, "fresh_earth", 215)
		for i: int in 6:
			var a: float = TAU * i / 6.0
			k.box(p + Vector3(cos(a), 0, sin(a)) * 1.35, Vector3(0.4, 0.2, 0.4), "ashlar", "marble")
		k.sign_post(p + Vector3(0, 0, 1.3), "marble")
		return
	k.drum(p, 1.75, 1.7, 0.14, "ashlar", "marble", 12)
	for i: int in 6:
		var a: float = TAU * (i + 0.5) / 6.0
		if sin(a) < 0.3:
			k.drum(p + Vector3(cos(a), 0.14, sin(a)) * Vector3(1.45, 1, 1.45), 0.1, 0.08, 2.1, "marble", "gold", 6)
	k.opens = true
	k.slope(p + Vector3(-1.7, 2.6, -1.5), p + Vector3(1.7, 2.6, -1.5), p + Vector3(1.9, 2.2, -0.3), p + Vector3(-1.9, 2.2, -0.3), "banner_blue", 0.2)
	k.opens = false
	k.table(p + Vector3(0, 0.14, -0.35), 2.0, 0.7, "dark_wood")
	var wraps: Array = [["canvas_red", 0.34], ["gold", 0.24], ["banner_blue", 0.3], ["linen", 0.26], ["roof", 0.22]]
	for i: int in 5:
		var s: float = wraps[i][1]
		var q: Vector3 = p + Vector3(-0.8 + i * 0.4, 0.79, -0.4 + 0.12 * (i % 2))
		k.box(q, Vector3(s, s, s), wraps[i][0])
		k.box(q + Vector3(0, 0, s / 2.0 + 0.01), Vector3(0.06, s, 0.02), "gold")
	k.lamp(p + Vector3(0, 1.4, 0.4), 4.2, Color("ffc98a"), 1.3)
	# The Warhorse Statue. Five thousand gold, and it does nothing at all
	if level >= 2:
		var q: Vector3 = p + Vector3(1.55, 0, 1.0)
		k.box(q, Vector3(0.8, 0.4, 0.5), "marble", "gold")
		k.box(q + Vector3(0, 0.72, 0), Vector3(0.6, 0.3, 0.22), "gold")
		for x: float in [-0.22, 0.22]:
			k.box(q + Vector3(x, 0.4, 0), Vector3(0.08, 0.34, 0.16), "gold")
		k.box(q + Vector3(0.3, 0.92, 0), Vector3(0.14, 0.4, 0.16), "gold")
		k.box(q + Vector3(0.42, 1.2, 0), Vector3(0.3, 0.14, 0.14), "gold")
	if level >= 3:
		k.crate(p + Vector3(-1.4, 0.14, 0.6), 0.45, 20.0)
		k.box(p + Vector3(-1.4, 0.59, 0.6), Vector3(0.3, 0.3, 0.3), "canvas_red")


# ------------------------------------------------------------------ ruins

## state "buried" is a heap, "digging" loses rock in four steps, "open" shows what was under it.
static func ruin(k: CitadelKit, id: String, site: Dictionary) -> void:
	var p: Vector3 = ThreeTerraceCitadel.RUINS[id] if not ThreeTerraceCitadel.planned() else ThreeTerraceCitadel.RUINS_HOME[id]
	_onto(k, id)
	var open: bool = site["state"] == "open"
	var done: float = 1.0 if open else 0.0 if site["state"] == "buried" else floorf(clampf(float(site["progress"]), 0.0, 1.0) * 3.99) / 4.0 + 0.12
	k.patch(Vector2(p.x, p.z), 1.75, p.y + 0.04, "fresh_earth" if done > 0.0 else "mud", 230)
	match id:
		"stasis_crypt":
			_crypt(k, p, done, open)
		"bloodline_altar":
			_bloodline(k, p, done, open)
		"lost_forge":
			_lost_forge(k, p, done, open)
	var rng: DeterministicStream = DeterministicStream.new(DeterministicStream.hash_text(id))
	var heap: int = roundi(26.0 * (1.0 - done))
	for i: int in 26:
		var a: float = rng.range_f(0, TAU)
		var r: float = sqrt(rng.range_f(0.0, 1.0)) * 1.45
		var s: float = rng.range_f(0.28, 0.62) * (1.25 - r * 0.35)
		if i < heap:
			var y: float = p.y + maxf(0.0, 0.75 - r * 0.6) * (1.0 - done)
			if i % 4 == 0:
				k.at(Vector3(p.x + cos(a) * r, y, p.z + sin(a) * r * 0.75), rad_to_deg(a)).box(Vector3.ZERO, Vector3(s * 1.5, s * 0.8, s), "ashlar", "moss_wall").at(Vector3.ZERO)
			else:
				k.rock(Vector3(p.x + cos(a) * r, y, p.z + sin(a) * r * 0.75), s, 500 + i)
	if done > 0.0 and not open:               # props, spoil heap, planks and a lantern
		for x: float in [-1.5, 1.5]:
			k.drum(p + Vector3(x, 0, -0.5), 0.08, 0.08, 1.9, "logs", "", 6)
		k.box(p + Vector3(0, 1.85, -0.5), Vector3(3.3, 0.16, 0.16), "logs")
		k.box(p + Vector3(0.9, 1.5, -0.42), Vector3(0.18, 0.26, 0.18), "flame", "iron", 1.0)
		k.lamp(p + Vector3(0.9, 1.5, 0), 3.6, Color("ffb050"), 1.3, true)
		k.at(p + Vector3(-1.3, 0, 1.0), 30.0).box(Vector3.ZERO, Vector3(1.4, 0.07, 0.4), "planks").at(Vector3.ZERO)
		k.barrel(p + Vector3(1.7, 0, 0.7), 0.7, "fresh_earth")
	elif not open:
		k.box(p + Vector3(-0.4, 0.5, 0.5), Vector3(0.9, 0.3, 0.2), "rune_red" if id == "bloodline_altar" else "ashlar", "", 0.1)
	k.carried(Transform3D.IDENTITY)


static func _crypt(k: CitadelKit, p: Vector3, done: float, open: bool) -> void:
	if done < 0.3:
		return
	k.box(p + Vector3(0, 0, -1.1), Vector3(3.2, 1.9, 0.5), "ashlar", "marble", 0.0, 0.5)
	k.box(p + Vector3(0, 0, -0.84), Vector3(1.5, 1.45, 0.06), "dark")
	for s: float in [-1.0, 1.0]:
		k.box(p + Vector3(s * 0.95, 0, -0.8), Vector3(0.34, 1.7, 0.34), "ashlar", "marble")
	k.box(p + Vector3(0, 1.6, -0.8), Vector3(2.3, 0.24, 0.4), "ashlar", "marble")
	if not open:
		return
	for i: int in 3:                          # three coffins of ice, one of them no longer shut
		var c: Vector3 = p + Vector3(-1.1 + i * 1.1, 0.03, 0.35)
		k.box(c, Vector3(0.75, 0.22, 1.6), "ashlar", "marble")
		k.box(c + Vector3(0.0 if i != 1 else 0.3, 0.22, 0.0 if i != 1 else 0.2), Vector3(0.6, 0.42 if i != 1 else 0.1, 1.4), "crystal", "crystal", 0.55)
	k.lamp(p + Vector3(0, 1.0, 0.3), 4.8, Color("6fd0ff"), 1.8, true)


static func _bloodline(k: CitadelKit, p: Vector3, done: float, open: bool) -> void:
	if done < 0.3:
		return
	k.drum(p, 1.5, 1.4, 0.16, "ashlar", "flag", 10)
	k.seal(p + Vector3(0, 0.17, 0), 1.05, "rune_red", 1.0 if open else 0.15)
	k.box(p + Vector3(0, 0.16, -0.75), Vector3(1.2, 0.75, 0.6), "ashlar", "marble")
	for s: float in [-1.0, 1.0]:
		var h: float = 2.0 if s < 0.0 else 1.3
		k.drum(p + Vector3(s * 1.25, 0, -0.8), 0.2, 0.17, h, "ashlar", "marble", 8)
	if not open:
		return
	k.drum(p + Vector3(0, 0.91, -0.75), 0.28, 0.36, 0.16, "gold", "rune_red", 8, 0.8)
	k.drum(p + Vector3(0, 1.05, -0.75), 0.2, 0.0, 0.5, "rune_red", "", 5, 1.0)
	k.lamp(p + Vector3(0, 1.3, 0), 4.8, Color("ff4f5e"), 1.8, true)
	k.hang(p + Vector3(-1.25, 1.9, -0.6), 0.6, 1.1, "banner_red", 0.5)


static func _lost_forge(k: CitadelKit, p: Vector3, done: float, open: bool) -> void:
	if done < 0.3:
		return
	k.floor_rect(Rect2(p.x - 1.7, p.z - 0.9, 3.4, 1.9), p.y + 0.05, "iron", 1.1)
	k.box(p + Vector3(-0.9, 0, -0.6), Vector3(1.3, 0.8, 0.6), "ashlar", "marble")
	k.drum(p + Vector3(0.7, 0, 0.0), 0.36, 0.3, 0.4, "ashlar", "iron", 8)
	k.box(p + Vector3(0.7, 0.4, 0.0), Vector3(1.1, 0.26, 0.42), "iron", "gold" if open else "iron")
	if not open:
		return
	k.box(p + Vector3(-0.9, 0.2, -0.28), Vector3(0.8, 0.42, 0.05), "crystal", "", 1.0)
	k.box(p + Vector3(-0.9, 0.8, -0.6), Vector3(0.9, 0.08, 0.4), "crystal", "crystal", 1.0)
	k.drum(p + Vector3(-0.9, 0.88, -0.6), 0.22, 0.0, 0.6, "crystal", "", 5, 1.0)
	k.lamp(p + Vector3(-0.6, 1.0, 0.2), 4.6, Color("67d8e8"), 1.7, true)
	k.box(p + Vector3(1.55, 0, -0.4), Vector3(0.16, 1.2, 0.7), "dark_wood")
	k.box(p + Vector3(1.45, 0.35, -0.4), Vector3(0.05, 0.75, 0.5), "parchment")
