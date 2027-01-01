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


## What follows is this piece of furniture, and goes where the Master put it. "" for what is built in.
static func _piece_of(k: CitadelKit, id: String, thing: String) -> void:
	if not ThreeTerraceCitadel.planned() or not ThreeTerraceCitadel.inside.has(id):
		return
	var move: Variant = ThreeTerraceCitadel.move_of(id)
	var p: Vector3 = at(id)
	if move != null:
		k.carried(move if thing == "" else (move as Transform3D) * Transform3D(Basis.IDENTITY, p) * Inside.move(ThreeTerraceCitadel.inside, id, thing) * Transform3D(Basis.IDENTITY, -p))


static func build(k: CitadelKit, id: String, level: int) -> void:
	_onto(k, id)
	var chosen: Dictionary = ThreeTerraceCitadel.dress.get(id, {})
	if chosen.is_empty():
		_raise(k, id, level)
	else:
		_dressed(k, id, level, chosen)
	k.carried(Transform3D.IDENTITY)


## Made of what the Master chose. That stays what it is, even where the land would lay something else in its place.
static func _dressed(k: CitadelKit, id: String, level: int, chosen: Dictionary) -> void:
	var was: Dictionary = k.swap
	k.swap = was.duplicate()
	for part: String in chosen:
		if part != "colour":
			k.swap.erase(Dress.rows(part)[chosen[part]]["show"])
	if chosen.has("stone"):
		for s: String in ["blocks", "ashlar", "castle", "marble"]:
			k.swap[s] = Dress.rows("stone")[chosen["stone"]]["show"]
	if chosen.has("roof") and not Dress.parts(id).has("walls"):
		k.swap["slate"] = Dress.rows("roof")[chosen["roof"]]["show"]       # a small roof that is one piece
	k.dyed = Dress.dye(chosen.get("colour", ""))
	Architecture.worn = chosen
	_raise(k, id, level)
	Architecture.worn = {}
	k.dyed = 0
	k.swap = was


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
	k.piece("dais", p, 0.0, Vector3(2.95, 1.0, 2.95))
	k.seal(p + Vector3(0, 0.275, 0), 1.75, "rune", 0.9)
	k.lamp(p + Vector3(0, 0.9, 0), 5.5, Color("4cc3f5"), 1.5, true)
	for a: int in 6:
		var turn: float = TAU * (a + 0.5) / 6.0
		var q: Vector3 = p + Vector3(cos(turn), 0.1, sin(turn)) * Vector3(2.55, 1, 2.55)
		var h: float = [1.9, 1.2, 2.3, 2.5, 1.6, 1.0][a]
		k.piece("rune_stone", q, rad_to_deg(-turn) - 90.0 if sin(turn) < 0.0 else 0.0, Vector3(1.0, h / 2.1, 1.0))
		if h > 1.5:
			k.piece("shard", q + Vector3(0, h + (0.55 if level > 1 else 0.3), 0), a * 40.0, Vector3.ONE * (0.8 if level < 3 else 1.1))
	if level > 1:
		k.drum(p + Vector3(0, 0.25, 0), 1.98, 1.95, 0.035, "gold", "gold", 28)
		k.seal(p + Vector3(0, 0.30, 0), 1.75, "rune", 1.0)
	if level > 2:
		for s: float in [-1.0, 1.0]:
			k.brazier(p + Vector3(s * 3.3, 0, 1.0), 0.8)


static func _memorial(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("memorial")
	k.box(p + Vector3(0, 0, 0.1), Vector3(5.2, 0.12, 2.0), "flag")
	k.piece("plinth", p + Vector3(0, -0.03, 1.1), 0.0, Vector3(5.2, 1, 1))
	for i: int in 5:
		k.piece("stele", p + Vector3(-2.0 + i, 0.08, -0.8))
		k.piece("candles", p + Vector3(-1.66 + i, 0.10, -0.32), i * 50.0)
	k.lamp(p + Vector3(0, 0.9, 0.2), 3.6, Color("ffb866"), 1.1)
	for s: float in [-1.0, 1.0]:              # a hall without a front: two pillars, and a roof over the names
		k.piece("pillar", p + Vector3(s * 2.72, 0, -0.85), 0.0, Vector3(0.9, 1.04, 0.9))
	Architecture.roof(k, p + Vector3(0, 2.3, -1.0), 6.2, Architecture.style(), Architecture.dyes(Architecture.style()), 0.44)
	# Weapons nobody took back, wind chimes on two crooked posts, and flowers
	for i: int in 4:
		k.piece(["sword", "axe", "spear", "sword"][i], p + Vector3(-1.5 + i, 0.42, -0.42), 0.0, Vector3(0.8, 0.8, 0.8))
	for s: float in [-1.0, 1.0]:
		var q: Vector3 = p + Vector3(s * 2.7, 0, 0.7)
		k.drum(q, 0.06, 0.05, 1.9, "dark_wood", "", 5)
		k.box(q + Vector3(-s * 0.3, 1.82, 0), Vector3(0.8, 0.06, 0.06), "dark_wood")
		for i: int in 4:
			k.hang(q + Vector3(-s * (0.05 + i * 0.17), 1.8, 0), 0.055, 0.34 + 0.09 * ((i * 2) % 3), "gold" if i % 2 == 0 else "linen", 1.1)
		k.piece("flower_pot", p + Vector3(s * 2.25, 0.12, 0.85), 0.0, Vector3.ONE * 0.8)
	if level > 1:
		for s: float in [-1.0, 1.0]:
			k.piece("figure", p + Vector3(s * 3.35, 0, -0.5), -s * 20.0, Vector3.ONE * 1.9)
	if level > 2:
		for s: float in [-1.0, 1.0]:
			k.piece("cypress", p + Vector3(s * 3.4, 0, -1.6), 0.0, Vector3.ONE * 0.8)
			k.piece("planter", p + Vector3(s * 3.3, 0, 0.75), 0.0, Vector3(0.7, 0.9, 0.8)).piece("flowers", p + Vector3(s * 3.3, 0.3, 0.75))


static func relic(k: CitadelKit, i: int) -> void:
	_onto(k, "memorial")
	var p: Vector3 = at("memorial") + Vector3(-2.0 + i % 5, 0.56 + (0.0 if i < 5 else 0.62), -0.55)
	k.box(p, Vector3(0.1, 0.72, 0.05), "wall_top", "", 0.35)
	k.box(p + Vector3(0, 0.72, 0), Vector3(0.36, 0.08, 0.08), "gold", "", 0.5)
	k.box(p + Vector3(0, 0.80, 0), Vector3(0.08, 0.2, 0.06), "logs")
	k.carried(Transform3D.IDENTITY)


static func _dummy(k: CitadelKit, d: Vector3, armoured: bool) -> void:
	k.piece("dummy_armour" if armoured else "dummy", d, sin(d.x * 9.0) * 14.0)


static func _yard(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("yard")
	for i: int in 3:
		k.piece("fence", p + Vector3(-2.2 + i * 2.2, 0, -2.5), 0.0, Vector3(1.1, 1, 1))
	for i: int in 2:
		k.piece("fence", p + Vector3(3.3, 0, -1.25 + i * 2.5), -90.0, Vector3(1.25, 1, 1))
	for i: int in 3:
		_dummy(k, p + Vector3(-2.0 + i * 2.0, 0.03, -1.6), level >= 2 and i != 1)
	k.piece("weapon_rack", p + Vector3(2.75, 0, 0.5), -90.0, Vector3(0.9, 0.9, 0.9))
	k.piece("hay_bale", p + Vector3(2.45, 0.03, 2.0), 8.0)
	k.piece("hay_bale", p + Vector3(2.5, 0.49, 1.98), -14.0, Vector3(0.8, 0.9, 0.9))
	k.piece("bucket", p + Vector3(1.75, 0.03, 2.2))
	if level >= 2:
		k.piece("banner_pole", p + Vector3(-3.3, 0, -2.5), 0.0, Vector3.ONE, {"banner": "banner_blue"})
		k.piece("target", p + Vector3(-3.0, 0.0, 0.2), 62.0)
		for i: int in 3:                      # low walls to jump
			k.piece("wall_plank_low", p + Vector3(-2.7 + i * 0.6, 0.03, 1.95), 90.0, Vector3(0.5, 0.55 if i != 1 else 0.85, 0.7))
	if level >= 3:
		k.piece("banner_pole", p + Vector3(2.6, 0, -2.6))
		k.piece("rug", p + Vector3(0.2, 0.035, 0.7), 0.0, Vector3(2.8, 1, 2.2), {"rug": "sand", "banner_blue_plain": "path"})
		k.torch(p + Vector3(-3.3, 0, 1.2), 1.5).torch(p + Vector3(3.3, 0, 2.6), 1.5)
	if level >= 4:                            # a second rack, and shields won from somebody
		k.piece("weapon_rack", p + Vector3(2.75, 0, -1.2), -90.0, Vector3(0.9, 0.9, 0.9))
		for i: int in 3:
			k.piece("shield", p + Vector3(-2.2 + i * 2.2, 0.62, -2.38), 0.0, Vector3.ONE * 0.75)
	if level >= 5:
		for s: float in [-1.0, 1.0]:
			k.piece("figure", p + Vector3(s * 1.1, 0, -3.05), 0.0, Vector3.ONE * 2.0)
		k.piece("banner_pole", p + Vector3(-3.3, 0, 2.6), 0.0, Vector3.ONE, {"banner": "banner_blue"})


## Level 1 has eight beds. Each level adds four: bunks over the back row, over the front row, then tents.
static func _barracks(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("barracks")
	# An inn, not a ward: a common roof, a sign over the door, and the beds behind the windows
	Architecture.closed(k, p - Vector3(0, 0.02, 0), 7.3, 6.8, mini(level, 3), "floor_wood", 0.0, mini(maxi(level - 1, 0), 3))
	k.piece("door", Vector3(p.x - 3.86, 0, p.z - 0.1), -90.0, Vector3(1.35, 1.40, 1.0), Architecture.door())
	k.piece("sign_inn", Vector3(p.x - 1.35, 2.0, p.z + 3.95))
	k.piece("bench", Vector3(p.x + 2.2, 0, p.z + 4.05), 0.0, Vector3(1.0, 1.0, 1.1))
	k.piece("barrel", Vector3(p.x - 2.6, 0, p.z + 4.0), 0.0, Vector3.ONE * 0.9)
	k.piece("flower_pot", Vector3(p.x + 1.05, 0, p.z + 3.95), 0.0, Vector3.ONE * 0.9)
	var zb: float = p.z - 3.3
	for i: int in 8:
		var b: Vector3 = _bed(i)
		b.y = 0.05
		_piece_of(k, "barracks", "bed%d" % i)
		k.bed(b, ["tatter", "canvas", "canvas_red", "hay"][(i * 3) % 4])
		if (i < 4 and level >= 2) or (i >= 4 and level >= 3):
			k.bed(b, ["canvas", "banner_blue", "tatter", "canvas_red"][i % 4], "dark_wood", 1.0)
	_piece_of(k, "barracks", "")
	k.torch(Vector3(p.x - 3.3, 0, zb + 0.5), 1.5).torch(Vector3(p.x + 3.2, 0, p.z + 0.1), 1.4)
	_piece_of(k, "barracks", "chest")
	k.crate(Vector3(p.x - 0.05, 0.05, p.z - 0.4), 0.42, 20.0)
	_piece_of(k, "barracks", "bench")
	k.piece("bench", Vector3(p.x + 1.2, 0.05, p.z - 0.45), 4.0, Vector3(0.8, 0.8, 0.9))
	_piece_of(k, "barracks", "sack")
	k.piece("sack", Vector3(p.x - 1.2, 0.05, p.z - 0.5), 0.0, Vector3.ONE * 0.8)
	_piece_of(k, "barracks", "")
	k.piece("shield", Vector3(p.x + 0.9, 1.5, zb + 0.24), 0.0, Vector3.ONE * 0.8)
	# Washing on a line behind it, and what does not fit inside
	k.piece("laundry", p + Vector3(4.25, 0, -1.5), -86.0)
	k.piece("firewood", p + Vector3(-4.2, 0, -1.6), 90.0)
	k.piece("barrel_water", p + Vector3(-4.15, 0, -0.3))
	if level >= 2:
		k.piece("banner_wall", Vector3(p.x - 0.95, 2.2, zb + 0.24), 0.0, Vector3.ONE * 0.9)
		k.piece("sconce", Vector3(p.x - 2.6, 1.8, zb + 0.24))
	if level >= 3:
		k.piece("chimney", Vector3(p.x - 2.7, 0, zb - 0.45), 0.0, Vector3(0.9, 1.32, 0.9))
		k.fire(Vector3(p.x - 2.7, 6.4, zb - 0.45), "chimney")
	if level >= 4:
		for i: int in 4:
			var b: Vector3 = _bed(16 + i)
			if ThreeTerraceCitadel.planned():
				k.carried(ThreeTerraceCitadel._moves[ThreeTerraceCitadel.cell_of(b, 0)])
			k.piece("bedroll", b)


## Where bed n stands, and where its pillow is. 0 to 7 the floor, 8 to 15 the bunks above, 16 to 19 outside, where there is room.
static func bed_at(n: int) -> Vector3:
	return ThreeTerraceCitadel.moved(_bed(n)) if ThreeTerraceCitadel.planned() else _bed(n)


## Which way the foot of a bed points, for a bed of the first settlement.
static func foot_of(home: Vector3) -> Vector2:
	return ThreeTerraceCitadel.turned(home, Vector2(0, 1))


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
	Architecture.house(k, p, 7.0, 5.4, level, "floor_wood")
	var zb: float = p.z - 2.7
	for i: int in 2:
		var t: Vector3 = p + Vector3(-1.8 + i * 3.3, 0.06, 0.95)
		_piece_of(k, "mess", "table%d" % i)
		k.table(t, 2.5, 0.8)
		k.bench(t + Vector3(0, 0, -0.72), 2.3).bench(t + Vector3(0, 0, 0.72), 2.3)
		k.piece("meal", t + Vector3(-0.6, 0.65, 0), 0.0, Vector3.ONE * 0.95)
		k.piece("meal", t + Vector3(0.6, 0.65, 0), 180.0, Vector3.ONE * 0.95)
		k.lamp(t + Vector3(0.35, 1.0, 0), 3.4, Color("ffba6a"), 0.9)
	_piece_of(k, "mess", "")
	k.piece("cook_hearth", p + Vector3(-0.7, 0.06, -2.05))
	k.piece("chimney", p + Vector3(-0.7, 0, -3.1), 0.0, Vector3(0.9, 1.12 + 0.05 * level, 0.9))
	k.lamp(p + Vector3(-0.7, 0.9, -1.0), 4.8, Color("ff9c48"), 1.6, true)
	k.fire(p + Vector3(-1.1, 1.5, -2.0), "steam")
	k.fire(p + Vector3(-0.7, 5.0, -3.1), "chimney")
	_piece_of(k, "mess", "barrel")
	k.piece("barrel", p + Vector3(-2.95, 0.06, -2.05))
	_piece_of(k, "mess", "water")
	k.piece("barrel_water", p + Vector3(-2.3, 0.06, -2.25), 0.0, Vector3.ONE * 0.85)
	_piece_of(k, "mess", "board")
	k.piece("table", p + Vector3(1.6, 0.06, -2.15), 0.0, Vector3(1.1, 1.1, 0.75))
	k.piece("meal", p + Vector3(1.5, 0.86, -2.15), 10.0)
	_piece_of(k, "mess", "")
	k.piece("window", Vector3(p.x + 2.1, p.y + 1.12, zb + 0.24), 0.0, Vector3(0.7, 0.7, 0.8))
	k.lamp(p + Vector3(2.1, 1.5, -1.9), 2.6, Color("ffc070"), 0.8)
	k.piece("herbs", p + Vector3(0.9, 2.0, -2.0), 0.0, Vector3.ONE * 1.1)
	k.piece("sack", p + Vector3(4.05, 0, -1.7)).piece("crate", p + Vector3(4.15, 0, -0.8), 14.0).piece("barrel", p + Vector3(4.1, 0, 0.1))
	k.piece("firewood", p + Vector3(-4.15, 0, -1.4), 90.0)
	if level >= 2:
		_piece_of(k, "mess", "shelf")
		k.piece("shelf", p + Vector3(3.15, 0.06, -1.5), -90.0, Vector3(0.9, 0.95, 0.9))
		_piece_of(k, "mess", "")
		k.piece("rug", p + Vector3(0, 0.06, 2.2), 0.0, Vector3(2.4, 1, 0.8))
	if level >= 3:
		k.piece("banner_wall", p + Vector3(-1.9, 2.15, -2.45))
		k.piece("barrel", p + Vector3(2.9, 0.06, 1.95), 0.0, Vector3.ONE * 1.1)
		k.piece("lamp_post", p + Vector3(-4.0, 0, 2.5))
		k.lamp(p + Vector3(-3.5, 2.0, 2.5), 5.0, Color("ffb060"), 1.4)
	if level >= 4:
		k.piece("banner_wall", p + Vector3(0.75, 2.35, -2.45), 0.0, Vector3.ONE, {"banner": "banner_blue"})
		k.piece("barrel", p + Vector3(4.1, 0.0, 0.95)).piece("herbs", p + Vector3(2.0, 2.15, -2.0), 0.0, Vector3.ONE * 1.1)
		k.piece("flower_pot", p + Vector3(-3.35, 0, 3.1)).piece("flower_pot", p + Vector3(3.35, 0, 3.1))
	if level >= 5:                            # a sign of its own, and lights for the feast days
		k.piece("sign_inn", p + Vector3(-3.95, 1.55, 1.2))
		k.piece("lamp_post", p + Vector3(4.0, 0, 2.5), 180.0)
		k.lamp(p + Vector3(3.5, 2.0, 2.5), 5.0, Color("ffb060"), 1.4)
	_cots(k, level)


static func _cots(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("infirmary")
	_onto(k, "infirmary")
	k.box(p + Vector3(0, -0.06, -0.8), Vector3(4.0, 0.1, 2.6), "floor_wood")
	for i: int in 3:
		k.piece("bed", p + Vector3(-1.15 + i * 1.15, 0.0, -0.9), 0.0, Vector3(0.85, 0.8, 0.92), {"canvas_red": "linen" if level < 3 else "banner_blue_plain"})
	for x: float in [-1.9, 1.9]:
		for z: float in [-2.0, -0.6]:
			k.piece("post_low", p + Vector3(x, -0.06, z), 0.0, Vector3(0.7, (2.2 if z < -1.0 else 1.75) / 1.16, 0.7))
	k.opens = true
	k.slope(p + Vector3(-2.1, 2.3, -2.2), p + Vector3(2.1, 2.3, -2.2), p + Vector3(2.1, 1.72, -0.5), p + Vector3(-2.1, 1.72, -0.5), "linen", 0.2)
	k.opens = false
	k.hang(p + Vector3(0, 1.70, -0.48), 0.5, 0.42, "canvas_red", 0.3)
	k.piece("table", p + Vector3(1.9, 0, 0.15), 0.0, Vector3(0.42, 0.85, 0.7))
	k.piece("shelf", p + Vector3(0, 0, -2.15), 0.0, Vector3(1.0, 0.8, 0.8))


## In the middle of everything, on purpose.
static func _synthesis(k: CitadelKit) -> void:
	var p: Vector3 = at("synthesis")
	k.piece("dais", p, 0.0, Vector3(2.25, 1.0, 2.25), {"blocks": "castle", "trim": "iron", "stone_fine": "slate"})
	k.seal(p + Vector3(0, 0.27, 0), 1.45, "rune_violet", 1.0)
	k.lamp(p + Vector3(0, 0.9, 0), 6.0, Color("a06bff"), 1.9, true)
	for i: int in 6:
		var a: float = TAU * (i + 0.5) / 6.0
		var q: Vector3 = p + Vector3(cos(a), 0.06, sin(a)) * Vector3(2.05, 1, 2.05)
		k.piece("seal_pillar", q, 0.0, Vector3(0.9, 1.0 if sin(a) < -0.1 else 0.46, 0.9))
	# The door it all came through, shut, and the chains that keep it so
	k.piece("vault_door", p + Vector3(0, 0, -2.55), 0.0, Vector3(0.95, 0.95, 1.0))
	for s: float in [-1.0, 1.0]:
		k.piece("buttress", p + Vector3(s * 1.62, 0, -2.6), s * 90.0, Vector3(0.8, 0.9, 0.8), {"ashlar": "castle"})
		for i: int in 9:
			k.box(p + Vector3(s * (0.55 + i * 0.16), 0.29 + i * 0.09, -0.5 - i * 0.2), Vector3(0.14, 0.05, 0.08) if i % 2 == 0 else Vector3(0.06, 0.10, 0.10), "iron")


static func _smithy(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("smithy")
	Architecture.house(k, p, 7.0, 5.2, level, "flag")
	var back: float = -2.6
	k.piece("chimney", p + Vector3(1.7, 0, back - 0.42), 0.0, Vector3(1.0, 1.12 + 0.06 * level, 1.0))
	k.piece("forge_hearth", p + Vector3(1.7, 0.06, -1.52))
	k.lamp(p + Vector3(1.6, 1.5, -0.3), 7.5, Color("ff7a2e"), 2.6, true)
	k.fire(p + Vector3(1.7, 5.0, back - 0.45), "forge")
	k.fire(p + Vector3(1.7, 1.35, -1.4), "brazier")
	k.piece("bellows", p + Vector3(3.0, 0.06, -1.35), 90.0)
	_piece_of(k, "smithy", "anvil")
	k.piece("anvil", p + Vector3(-0.3, 0.06, 0.1), 8.0)
	_piece_of(k, "smithy", "rack")
	k.piece("weapon_rack", p + Vector3(-2.1, 0.06, back + 0.42))
	_piece_of(k, "smithy", "")
	k.piece("window", p + Vector3(-0.35, 1.05, back + 0.24), 0.0, Vector3(0.72, 0.72, 0.8))
	k.lamp(p + Vector3(-0.35, 1.5, back + 0.9), 2.6, Color("ffc070"), 0.8)
	_piece_of(k, "smithy", "water")
	k.piece("barrel_water", p + Vector3(0.05, 0.06, -1.55))
	_piece_of(k, "smithy", "coal")
	k.piece("coal_heap", p + Vector3(2.85, 0.06, 0.45), 0.0, Vector3(0.8, 0.8, 0.8))
	_piece_of(k, "smithy", "table")
	k.piece("table", p + Vector3(-2.75, 0.06, 0.95), 0.0, Vector3(0.75, 1.0, 1.0))
	k.piece("hammer", p + Vector3(-3.0, 0.82, 1.12), 90.0, Vector3(0.6, 0.6, 0.6))
	if level >= 3:
		k.piece("sword", p + Vector3(-2.5, 0.80, 0.85), 90.0)
	if level >= 4:
		k.piece("weapon_rack", p + Vector3(-3.05, 0.06, 0.5), 90.0, Vector3(0.9, 0.9, 0.9))
	_piece_of(k, "smithy", "")
	k.piece("sign_hammer", p + Vector3(-3.62, 0.95, 1.75), 0.0, Vector3(1.1, 1.1, 1.1))
	k.piece("firewood", p + Vector3(4.35, 0, -1.2), 90.0)
	k.piece("bucket", p + Vector3(-3.0, 0.06, -0.55))
	k.piece("lamp_post", p + Vector3(3.9, 0, 2.5), 180.0)
	k.lamp(p + Vector3(3.4, 2.0, 2.5), 5.5, Color("ffb060"), 1.6)
	if level >= 2:
		_piece_of(k, "smithy", "anvil2")
		k.piece("anvil", p + Vector3(2.1, 0.06, 0.95), -14.0)
		_piece_of(k, "smithy", "wheel")
		k.piece("grindstone", p + Vector3(-1.7, 0.06, 1.55), 20.0)
		_piece_of(k, "smithy", "")
		k.piece("ingots", p + Vector3(-4.35, 0, 0.6), 80.0)
		k.piece("banner_pole", p + Vector3(-3.95, 0, 2.45))
	if level >= 3:
		k.piece("shield", p + Vector3(-1.05, 1.62, back + 0.27), 0.0, Vector3(0.8, 0.8, 0.8))
		k.piece("banner_wall", p + Vector3(0.45, 2.15, back + 0.24), 0.0, Vector3(0.8, 0.8, 0.8))
		k.piece("crate", p + Vector3(-4.4, 0, -0.9), 12.0)
		k.piece("sack", p + Vector3(-4.5, 0, -1.75))
		k.lamp(p + Vector3(-2.0, 1.4, 0.4), 4.0, Color("ff9c48"), 1.2)
	if level >= 4:
		k.piece("ingots", p + Vector3(-4.35, 0, 1.5), 74.0).piece("barrel_water", p + Vector3(4.3, 0, 0.3))
	if level >= 5:                            # two suits it is proud of stand at the front
		for s: float in [-1.0, 1.0]:
			k.piece("figure", p + Vector3(s * 3.25, 0, 2.9), -s * 12.0, Vector3.ONE * 1.9, {"trim": "iron", "ashlar": "iron", "blocks": "iron"})
		k.piece("banner_wall", p + Vector3(2.55, 2.3, back + 0.24), 0.0, Vector3(0.8, 0.8, 0.8), {"banner": "banner_blue"})


static func _workshop(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("workshop")
	if level <= 0:
		k.foundation(p, 4.4, 4.0, 210)
		k.sign_post(p + Vector3(-1.6, 0, 2.2))
		return
	Architecture.house(k, p, 4.6, 4.2, level, "floor_wood")
	# Saw bench on the left, still on the right: wood and glass under one roof
	_piece_of(k, "workshop", "saw")
	k.piece("saw_bench", p + Vector3(-1.05, 0.06, 0.1), 0.0, Vector3(0.9, 0.85, 0.9))
	_piece_of(k, "workshop", "")
	k.piece("lumber", p + Vector3(-3.1, 0.0, -0.4), 88.0)
	_piece_of(k, "workshop", "glass")
	k.piece("alembic", p + Vector3(1.05, 0.06, -0.75), 0.0, Vector3(0.95, 0.95, 0.9))
	_piece_of(k, "workshop", "pot")
	k.piece("cauldron", p + Vector3(1.55, 0.06, 0.65), 0.0, Vector3.ONE * 0.85, {"honey": "leaf"})
	k.fire(p + Vector3(1.55, 0.9, 0.65), "steam")
	k.lamp(p + Vector3(1.2, 1.0, 0.2), 3.8, Color("9fe07a"), 1.0, true)
	_piece_of(k, "workshop", "shelf")
	k.piece("shelf", p + Vector3(-0.9, 0.06, -1.72), 0.0, Vector3(1.05, 0.95, 0.9))
	_piece_of(k, "workshop", "")
	k.piece("herbs", p + Vector3(1.1, 1.95, -1.4))
	k.piece("window", p + Vector3(1.1, 1.0, -1.86), 0.0, Vector3(0.6, 0.62, 0.8))
	k.lamp(p + Vector3(1.1, 1.4, -1.3), 2.4, Color("ffc070"), 0.7)
	_piece_of(k, "workshop", "stool")
	k.piece("stool", p + Vector3(-0.1, 0.06, 0.95), 0.0, Vector3.ONE * 0.9)
	_piece_of(k, "workshop", "")
	if level >= 2:
		k.piece("shard", p + Vector3(0.15, 1.35, -1.55), 0.0, Vector3.ONE * 0.8, {"crystal": "crystal_violet"})
		k.crate(p + Vector3(-1.95, 0.06, -0.9), 0.5, 10.0)
		k.piece("chimney", p + Vector3(1.6, 0, -2.5), 0.0, Vector3(0.75, 1.12, 0.75))
		k.fire(p + Vector3(1.6, 4.8, -2.5), "steam")
	if level >= 3:
		k.piece("banner_pole", p + Vector3(2.7, 0, 1.95), 0.0, Vector3.ONE * 0.9, {"banner": "banner_blue"})
		k.piece("cart", p + Vector3(-3.3, 0, 1.6), 80.0, Vector3.ONE * 0.9)
		k.piece("flower_pot", p + Vector3(-2.65, 0, 2.3))


static func _altar(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("altar")
	if level <= 0:
		k.foundation(p, 3.2, 3.0, 211)
		k.sign_post(p + Vector3(1.9, 0, 1.4))
		return
	k.piece("dais", p, 0.0, Vector3(1.8, 1.05, 1.8), {"blocks": "marble"} if level >= 3 else {})
	k.piece("altar", p + Vector3(0, 0.25, 0), 0.0, Vector3(0.95, 0.78, 0.95))
	# One pillar for each stone
	var hue: Array = [["ember", Color("ff7a35")], ["crystal", Color("5fc3ff")], ["cactus", Color("9fe07a")]]
	for i: int in 3:
		var a: float = -PI / 2.0 + TAU * i / 3.0
		var q: Vector3 = p + Vector3(cos(a), 0.1, sin(a)) * Vector3(1.42, 1, 1.42)
		var h: float = 1.25 if level == 1 else 1.7
		k.piece("obelisk", q, 0.0, Vector3(0.95, h / 1.56, 0.95))
		k.piece("shard", q + Vector3(0, h + 0.30, 0), i * 30.0, Vector3.ONE * (0.8 + 0.12 * level), {"crystal": hue[i][0]})
		k.lamp(q + Vector3(0, h, 0.2), 2.8, hue[i][1], 1.0, true)
	if level >= 2:
		k.seal(p + Vector3(0, 0.275, 0), 1.05, "rune", 0.9)
	if level >= 3:
		k.piece("shard", p + Vector3(0, 1.45, 0), 0.0, Vector3.ONE * 1.3)
		for i: int in 5:                      # and small ones that go round it
			var a: float = TAU * i / 5.0
			k.piece("shard", p + Vector3(cos(a) * 0.6, 1.35 + 0.12 * (i % 2), sin(a) * 0.6), i * 70.0, Vector3.ONE * 0.38)


# ------------------------------------------------------------------ high keep

## No window, one door.
static func _promotion(k: CitadelKit) -> void:
	var p: Vector3 = at("promotion") + Vector3(0, 0, -2.7)
	k.box(p, Vector3(5.6, 3.0, 2.8), "castle", "slate", 0.0, 0.6)
	for x: float in [-2.0, 2.0]:
		k.piece("wall_stone", p + Vector3(x, 0, 1.42), 0.0, Vector3(1.0, 1.3, 0.9), {"ashlar": "castle"})
	for s: float in [-1.0, 1.0]:
		k.piece("wall_stone", p + Vector3(s * 2.82, 0, 0), 90.0, Vector3(1.4, 1.3, 0.9), {"ashlar": "castle"})
	k.box(p + Vector3(0, 3.0, 0), Vector3(6.1, 0.22, 3.4), "trim")
	k.box(p + Vector3(0, 3.22, -0.1), Vector3(4.6, 0.6, 2.2), "castle", "slate")
	k.box(p + Vector3(0, 3.82, -0.1), Vector3(4.9, 0.18, 2.5), "trim")
	for z: float in [-0.62, 0.62]:                        # a barred shaft, for the smoke
		k.box(p + Vector3(0, 4.0, z - 0.1), Vector3(2.8, 0.34, 0.2), "castle", "trim")
	for x: float in [-1.3, 1.3]:
		k.box(p + Vector3(x, 4.0, -0.1), Vector3(0.2, 0.34, 1.05), "castle", "trim")
	k.box(p + Vector3(0, 4.0, -0.1), Vector3(2.4, 0.04, 1.05), "slate")
	for i: int in 7:
		k.box(p + Vector3(-1.05 + i * 0.35, 4.2, -0.1), Vector3(0.07, 0.07, 1.05), "iron")
	for i: int in 5:
		k.piece("merlon", p + Vector3(-2.4 + i * 1.2, 3.2, 1.45), 0.0, Vector3(0.62, 0.6, 0.6))
	k.piece("blast_door", p + Vector3(0, 0, 1.62))
	for s: float in [-1.0, 1.0]:
		k.drum(p + Vector3(s * 3.15, 0, 1.3), 0.62, 0.52, 3.9, "castle", "trim", 14)
		k.drum(p + Vector3(s * 3.15, 3.9, 1.3), 0.70, 0.70, 0.2, "trim", "", 14)
		k.brazier(p + Vector3(s * 3.15, 4.1, 1.3), 0.9)
		k.lamp(p + Vector3(s * 1.4, 3.3, 2.3), 5.0, Color("ff4a34"), 1.6, true)
		k.piece("banner_wall", p + Vector3(s * 2.32, 2.75, 1.66), 0.0, Vector3(1.0, 1.35, 1.0))
		k.piece("seal_pillar", p + Vector3(s * 2.1, 0, 3.1), 0.0, Vector3(0.7, 0.5, 0.7), {"rune_violet_plain": "signal", "crystal_violet": "signal"})
	k.lamp(p + Vector3(0, 1.3, 2.8), 4.0, Color("ffd27a"), 1.1, true)
	k.box(p + Vector3(0, 0, 2.2), Vector3(3.4, 0.12, 0.9), "marble")


## Rooms with doors. Five beds a level, and nobody has to share a blanket.
static func _quarters(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("quarters")
	if level <= 0:
		k.foundation(p + Vector3(0, 0, 0.1), 8.2, 6.4, 212)
		k.sign_post(p + Vector3(3.2, 0, 3.5), "marble")
		return
	Architecture.closed(k, p, 8.4, 6.8, 3 if level >= 2 else 2, "polished", 0.8, 2 if level < 2 else 3)
	var zb: float = p.z - 3.4
	for x: float in [-3.1, -1.2, 3.2]:
		k.piece("planter", p + Vector3(x, 0, 3.95), 0.0, Vector3(1.1, 1.0, 0.8))
		k.piece("flowers", p + Vector3(x - 0.2, 0.33, 3.95)).piece("flowers", p + Vector3(x + 0.25, 0.33, 3.95), 90.0)
	k.piece("chimney", p + Vector3(-2.6, 0.2, -2.2), 0.0, Vector3(0.85, 1.32, 0.85))
	k.fire(p + Vector3(-2.6, 6.5, -2.2), "chimney")
	k.piece("rug", Vector3(p.x, p.y + 0.075, p.z + 1.45), 0.0, Vector3(6.8, 1, 2.3))
	for i: int in 5:
		var b: Vector3 = _suite(i)
		_piece_of(k, "quarters", "bed%d" % i)
		k.bed(b, "banner_blue" if i % 2 == 0 else "banner_red", "dark_wood")
		if level >= 2:
			k.bed(b, "banner_red" if i % 2 == 0 else "banner_blue", "dark_wood", 1.05)
		_piece_of(k, "quarters", "")
		k.piece("window", Vector3(b.x, HIGH + 1.4, zb + 0.24), 0.0, Vector3(0.52, 0.72, 0.8))
		if i < 4 and not ThreeTerraceCitadel.inside.get("quarters", {}).has("bed%d" % i):      # a screen only where there is still a row
			k.piece("wall_plank_low", Vector3(b.x + 0.83, HIGH + 0.06, zb + 1.35), 90.0, Vector3(1.2, 1.35, 0.6), {"planks": "polished", "beam": "polished", "beam_dark": "polished"})
	# Where they sit in the evening
	_piece_of(k, "quarters", "table")
	k.table(p + Vector3(-1.4, 0.07, 1.4), 1.6, 0.9, "dark_wood")
	k.bench(p + Vector3(-1.4, 0.07, 0.6), 1.4).bench(p + Vector3(-1.4, 0.07, 2.2), 1.4)
	k.piece("meal", p + Vector3(-1.4, 0.72, 1.4))
	k.lamp(p + Vector3(-1.2, 1.3, 1.4), 5.0, Color("ffc27a"), 1.5)
	_piece_of(k, "quarters", "books")
	k.piece("bookcase", p + Vector3(-3.8, 0.06, 0.5), 90.0, Vector3(0.9, 0.9, 0.9))
	_piece_of(k, "quarters", "chair")
	k.piece("armchair", p + Vector3(2.7, 0.07, 1.5), -62.0)
	_piece_of(k, "quarters", "")
	k.piece("balcony", p + Vector3(-1.5, 2.55, 3.4 - 6.75), 0.0, Vector3(1.0, 0.9, 0.9))
	for s: float in [-1.0, 1.0]:
		k.piece("flower_pot", p + Vector3(s * 4.5, 0, 3.3))
	if level >= 2:
		k.piece("banner_pole", p + Vector3(4.6, 0, 2.6), 0.0, Vector3.ONE, {"banner": "banner_blue"})
		k.piece("balcony", p + Vector3(1.5, 2.55, 3.4 - 6.75), 0.0, Vector3(1.0, 0.9, 0.9))
		_piece_of(k, "quarters", "plant")
		k.piece("flower_pot", p + Vector3(1.2, 0.07, 1.4), 0.0, Vector3.ONE * 1.2, {"clay": "gold"})
		_piece_of(k, "quarters", "")
	if level >= 3:                            # clipped trees and lamps by the door
		for s: float in [-1.0, 1.0]:
			k.piece("cypress", p + Vector3(0.8 + s * 1.35, 0, 4.0), 0.0, Vector3.ONE * 0.55)
		k.piece("lamp_post", p + Vector3(-4.7, 0, 3.6))
		k.lamp(p + Vector3(-4.2, 2.0, 3.6), 5.0, Color("ffc27a"), 1.4)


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
	k.drum(p, 3.40, 3.32, 0.11, "trim", "blocks", 28)
	k.drum(p + Vector3(0, 0.11, 0), 2.75, 2.7, 0.035, "sand", "sand", 28)
	k.seal(p + Vector3(0, 0.16, 0), 1.0, "rune_red", 0.15)
	for i: int in 14:
		var a: float = TAU * (i + 0.5) / 14.0
		if sin(a) > 0.55:                     # open toward the camera and the way in
			continue
		var q: Vector3 = p + Vector3(cos(a) * 3.1, 0.08, sin(a) * 3.1)
		k.piece("ring_post", q, rad_to_deg(-a))
		var b: float = TAU * (i + 1.5) / 14.0
		if sin(b) <= 0.55:
			var r: Vector3 = p + Vector3(cos(b) * 3.1, 0.08, sin(b) * 3.1)
			for y: float in [0.48, 0.80]:
				k.quad(q + Vector3(0, y - 0.04, 0), q + Vector3(0, y + 0.04, 0), r + Vector3(0, y + 0.04, 0), r + Vector3(0, y - 0.04, 0), "canvas_red", [Vector2(0, 0.1), Vector2.ZERO, Vector2(1.4, 0), Vector2(1.4, 0.1)])
	# Steps for the ones who watch
	for i: int in 2 if level == 1 else 3:
		for x: float in [-1.75, 0.0, 1.75]:
			k.piece("seat_tier", p + Vector3(x, i * 0.36, -3.62 - i * 0.50), 0.0, Vector3(0.885, 1, 1))
			if i > 0:
				k.box(p + Vector3(x, 0, -3.62 - i * 0.50), Vector3(1.74, i * 0.36, 0.5), "ashlar")
	k.piece("banner_pole", p + Vector3(-3.6, 0, -2.9)).piece("banner_pole", p + Vector3(3.2, 0, -2.9), 0.0, Vector3.ONE, {"banner": "banner_blue"})
	k.brazier(p + Vector3(-3.6, 0, 1.3), 0.85).brazier(p + Vector3(3.6, 0, 1.3), 0.85)
	k.piece("weapon_rack", p + Vector3(3.75, 0, -0.6), -80.0)
	if level >= 2:
		for x: float in [-2.6, 0.0, 2.6]:
			k.piece("pillar", p + Vector3(x, 0, -5.0), 0.0, Vector3(0.8, 1.2, 0.8))
		for x: float in [-1.3, 1.3]:
			k.piece("banner_wall", p + Vector3(x, 2.55, -5.0), 0.0, Vector3(1.6, 1.0, 1.0), {} if x < 0.0 else {"banner": "banner_blue"})
			k.box(p + Vector3(x, 2.55, -5.0), Vector3(2.6, 0.18, 0.24), "polished")
	if level >= 3:
		for s: float in [-1.0, 1.0]:
			k.piece("figure", p + Vector3(s * 2.9, 1.1, -4.6), 0.0, Vector3.ONE * 1.9, {"marble": "bronze"})


static func _tactics(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("tactics")
	if level <= 0:
		k.foundation(p, 3.0, 2.6, 214)
		k.sign_post(p + Vector3(0, 0, 1.7), "marble")
		return
	k.piece("rug", p + Vector3(0, 0.02, 0), 0.0, Vector3(3.4, 1, 2.8))
	k.piece("map_table", p)
	k.lamp(p + Vector3(0.3, 1.5, 0.2), 4.0, Color("ffc27a"), 1.4)
	k.piece("telescope", p + Vector3(-1.65, 0, -1.0), 150.0)
	# A lookout on four legs behind it: it has to see what the map only says
	var up: float = 2.2 + 0.7 * level
	var q: Vector3 = p + Vector3(0.6, 0, -2.5)
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.62, 0.62]:
			k.box(q + Vector3(x, 0, z), Vector3(0.18, up + (1.7 if z < 0.0 or level >= 2 else 0.7), 0.18), "beam_dark")
	for x: float in [-0.72, 0.72]:
		k.quad(q + Vector3(x, 0.3, -0.62), q + Vector3(x, 0.46, -0.62), q + Vector3(x, up - 0.2, 0.62), q + Vector3(x, up - 0.36, 0.62), "beam", [Vector2(0, 0.2), Vector2.ZERO, Vector2(2.6, 0), Vector2(2.6, 0.2)])
	k.box(q + Vector3(0, up - 0.14, 0), Vector3(1.9, 0.14, 1.7), "planks")
	for side: Array in [[Vector3(0, up, 0.78), 0.0], [Vector3(-0.88, up, 0), 90.0], [Vector3(0.88, up, 0), -90.0]]:
		k.piece("fence", q + side[0], side[1], Vector3(0.9, 0.8, 0.8))
	for i: int in 8:                          # a ladder up to it
		k.box(q + Vector3(0, 0.25 + i * (up - 0.3) / 8.0, 0.84), Vector3(0.44, 0.05, 0.06), "log")
	for x: float in [-0.24, 0.24]:
		k.box(q + Vector3(x, 0, 0.84), Vector3(0.06, up + 0.5, 0.06), "log")
	k.piece("lantern", q + Vector3(0.6, up + 0.7, 0.66))
	k.lamp(q + Vector3(0.6, up + 0.9, 0.9), 4.2, Color("ffb060"), 1.3)
	if level >= 2:
		k.opens = true
		k.piece("cone_roof", q + Vector3(0, up + 1.6, 0), 0.0, Vector3(1.45, 1.0, 1.35))
		k.opens = false
		k.piece("bookcase", p + Vector3(-1.85, 0, 0.35), 90.0, Vector3(0.62, 0.7, 0.9))
	if level >= 3:
		k.piece("banner_pole", p + Vector3(1.95, 0, -1.2), 0.0, Vector3.ONE * 0.9, {"banner": "banner_blue"})
		k.piece("obelisk", p + Vector3(1.9, 0, 0.7), 0.0, Vector3(0.7, 0.62, 0.7))
		k.piece("shard", p + Vector3(1.9, 1.25, 0.7), 0.0, Vector3.ONE * 0.8)


static func _gifts(k: CitadelKit, level: int) -> void:
	var p: Vector3 = at("gifts")
	if level <= 0:
		k.foundation(p, 3.0, 3.0, 215)
		k.sign_post(p + Vector3(0, 0, 1.9), "marble")
		return
	k.piece("dais", p, 0.0, Vector3(1.95, 0.55, 1.95), {"blocks": "marble"})
	for i: int in 6:
		var a: float = TAU * i / 6.0
		if cos(a) < 0.4:                      # the two in front are left out, so that one sees in
			k.piece("column", p + Vector3(sin(a) * 1.55, 0.13, cos(a) * 1.55), 0.0, Vector3(0.55, 1.0, 0.55), {"trim": "marble", "blocks": "marble"})
	k.opens = true
	k.piece("gazebo_roof", p + Vector3(0, 2.48, 0), 0.0, Vector3(0.95, 0.8 + 0.1 * level, 0.95), {"slate": "banner_blue_plain" if level < 3 else "gold"})
	k.opens = false
	for s: float in [-1.0, 1.0]:              # cloth gathered at the pillars
		k.piece("banner_wall", p + Vector3(s * 1.35, 2.35, -0.55), s * 60.0, Vector3(0.7, 1.2, 1.0), {"banner": "linen"})
		k.piece("flower_pot", p + Vector3(s * 1.95, 0, 0.75))
		k.piece("bush", p + Vector3(s * 2.0, 0, -0.9), s * 40.0, Vector3.ONE * 0.8, {"leaf": "petal"} if s < 0.0 else {})
	k.table(p + Vector3(0, 0.14, -0.35), 1.9, 0.7, "dark_wood")
	var wraps: Array = ["painted_red", "gold", "banner_blue_plain", "linen", "roof"]
	for i: int in 2 + level:
		k.piece("gift", p + Vector3(-0.72 + i * 0.36, 0.79, -0.4 + 0.12 * (i % 2)), i * 23.0, Vector3.ONE * (0.95 - 0.13 * (i % 3)), {"painted_red": wraps[i % 5], "gold": "linen" if i % 5 == 1 else "gold"})
	k.lamp(p + Vector3(0, 1.4, 0.4), 4.2, Color("ffc98a"), 1.3)
	# The Warhorse Statue. Five thousand gold, and it does nothing at all
	if level >= 2:
		k.piece("horse_statue", p + Vector3(2.15, 0, 1.55), -18.0)
	if level >= 3:
		k.crate(p + Vector3(-1.05, 0.14, 0.7), 0.45, 20.0)
		k.piece("gift", p + Vector3(-1.05, 0.59, 0.7), 10.0)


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
