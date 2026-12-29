class_name CitadelKit extends BlockKit
## BlockKit with the citadel's own tile sheet and material, small faces so that torchlight falls off
## nicely across a floor, cloth that moves, and the pieces that only a settlement has.

const TILES: Dictionary = {"dirt": 0, "grass": 1, "cobble": 2, "flag": 3, "wall": 4, "wall_top": 5, "planks": 6, "logs": 7, "roof": 8,
	"canvas": 9, "canvas_red": 10, "hay": 11, "iron": 12, "coal": 13, "rune": 14, "rune_violet": 15, "mud": 16, "path": 17, "bone": 18,
	"water": 19, "leaf": 20, "gold": 21, "linen": 22, "cliff": 23, "window": 24, "flame": 25, "banner_red": 26, "banner_blue": 27,
	"rug": 28, "slate": 29, "thatch": 30, "marble": 31, "ashlar": 32, "moss_wall": 33, "ivy": 34, "dark_wood": 35, "parchment": 36,
	"tatter": 37, "books": 38, "crystal": 39, "rune_red": 40, "field_gold": 41, "field_green": 42, "leaf_gold": 43, "forest": 44,
	"fresh_earth": 45, "rope": 46, "dark": 47, "plaster": 48, "door": 49, "crop_green": 50, "crop_gold": 51, "hedge": 52, "flowers": 53,
	"meadow": 54, "pave": 55, "gravel": 56, "brick": 57, "sack": 58, "reed": 59, "roof_green": 60, "pond": 61}

## People stand 2.3 m tall and are drawn half as tall again, because the camera looks down on them (see
## ModularSpriteAssembler.fit_to_pitch). Furniture and buildings are written in plain metres and grow by this.
const GROW: Vector3 = Vector3(1.35, 1.7, 1.35)
## One material for each part of the map, so that each part has its own list of lamps.
const CORNERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]
const ZONES: int = 5
enum Zone { LOWER, MIDDLE, KEEP, OUTSIDE, FAR }

static var _shared: Array[ShaderMaterial] = []

## Longest edge of a face in metres before it is split. 0 leaves faces whole.
var fine: float = 1.9
var zone: int = Zone.LOWER
var _outer: Transform3D = Transform3D.IDENTITY
var _picture: bool = false              # the tile is one picture, not a pattern: it stretches with its face
## Parts added while this is on open up when somebody stands behind them.
var opens: bool = false
var _sway: Array[float] = [0.0, 0.0, 0.0, 0.0]
var lamps: Array[Dictionary] = []        # {at, reach, color, flicker, always}, collected while building
var fires: Array[Dictionary] = []        # {at, kind}, for smoke, embers and halos


static func citadel_material(which: int = Zone.LOWER) -> ShaderMaterial:
	while _shared.size() < ZONES:
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = preload("res://render/shaders/citadel_tiles.gdshader")
		m.set_shader_parameter("tiles", load("res://assets/citadel_tiles.png"))
		_shared.append(m)
	return _shared[which]


# ------------------------------------------------------------------ size and place

## Everything until done() is made larger around c, which stays where it is.
func grow(c: Vector3, by: Vector3 = GROW) -> CitadelKit:
	_outer = Transform3D(Basis.from_scale(by), c - c * by)
	_turn = _outer
	return self


## Everything until done() is written around the origin, then turned, made larger and set down at p.
func put(p: Vector3, yaw: float = 0.0, by: Vector3 = GROW) -> CitadelKit:
	_outer = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(by), p)
	_turn = _outer
	return self


func done() -> CitadelKit:
	_outer = Transform3D.IDENTITY
	_turn = _outer
	return self


func at(pos: Vector3, yaw: float = 0.0) -> BlockKit:
	super.at(pos, yaw)
	_turn = _outer * _turn
	return self


## uv is in metres before growing; the pattern keeps its size however large the piece becomes.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: String, uv: Array[Vector2], low: float = 1.0, high: float = 1.0, glow: float = 0.0) -> void:
	var a1: Vector3 = _turn * a
	var b1: Vector3 = _turn * b
	var c1: Vector3 = _turn * c
	var d1: Vector3 = _turn * d
	var n: Vector3 = (c1 - a1).cross(b1 - a1)
	if n.length_squared() < 0.0000001:
		n = (d1 - a1).cross(c1 - a1)
	n = n.normalized()
	var up: float = maxf(a1.distance_to(b1), d1.distance_to(c1))
	var along: float = maxf(a1.distance_to(d1), b1.distance_to(c1))
	var w0: Vector2 = uv[0]
	var w1: Vector2 = uv[1]
	var w2: Vector2 = uv[2]
	var w3: Vector2 = uv[3]
	if not _picture and _outer != Transform3D.IDENTITY:
		var rv: float = up / maxf(0.001, maxf(a.distance_to(b), d.distance_to(c)))
		var ru: float = along / maxf(0.001, maxf(a.distance_to(d), b.distance_to(c)))
		w1 = w0 + (uv[1] - uv[0]) * rv
		w3 = w0 + (uv[3] - uv[0]) * ru
		w2 = w1 + (uv[2] - uv[1]) * ru
	var id: float = float(TILES[tile]) / 255.0
	var nu: int = 1
	var nv: int = 1
	if fine > 0.0:
		nu = clampi(ceili(along / fine), 1, 60)
		nv = clampi(ceili(up / fine), 1, 60)
	var flat_piece: bool = nu == 1 and nv == 1
	_st.set_normal(n)
	_st.set_uv2(Vector2(1.0 if opens else 0.0, 0.0))
	for i: int in nu:
		for j: int in nv:
			for k: Vector2i in CORNERS:
				var u: float = float(i + k.x) / nu
				var v: float = float(j + k.y) / nv
				_st.set_uv(w0.lerp(w1, v).lerp(w3.lerp(w2, v), u) / METERS_PER_TILE)
				_st.set_color(Color(id, lerpf(low, high, v), glow, lerpf(lerpf(_sway[0], _sway[1], v), lerpf(_sway[3], _sway[2], v), u)))
				if flat_piece:
					_st.add_vertex([a1, b1, d1, c1][k.x * 2 + k.y])
				else:
					_st.add_vertex(a1.lerp(b1, v).lerp(d1.lerp(c1, v), u))


func seal(pos: Vector3, radius: float, tile: String, glow: float) -> BlockKit:
	_picture = true
	super.seal(pos, radius, tile, glow)
	_picture = false
	return self


func node(casts_shadow: bool = true) -> MeshInstance3D:
	var m: MeshInstance3D = super.node(casts_shadow)
	m.material_override = citadel_material(zone)
	return m


# ------------------------------------------------------------------ light

func lamp(at_point: Vector3, reach: float, color: Color, strength: float, always: bool = false) -> void:
	lamps.append({"at": _turn * at_point, "reach": reach * lerpf(1.0, _outer.basis.get_scale().x, 0.6), "color": color, "strength": strength, "always": always})


## Something that burns, steams or splashes, for whoever draws the air.
func fire(p: Vector3, kind: String) -> void:
	fires.append({"at": _turn * p, "kind": kind})


func torch(p: Vector3, h: float = 1.35, lit: bool = true) -> CitadelKit:
	box(p, Vector3(0.1, h, 0.1), "dark_wood")
	drum(p + Vector3(0, h - 0.05, 0), 0.08, 0.15, 0.2, "iron", "coal", 6)
	if lit:
		drum(p + Vector3(0, h + 0.12, 0), 0.11, 0.0, 0.34, "flame", "", 5, 1.0)
		lamp(p + Vector3(0, h + 0.3, 0), 4.6, Color("ff9a45"), 1.5)
		fire(p + Vector3(0, h + 0.3, 0), "torch")
	return self


## An iron bowl of fire on a stone foot.
func brazier(p: Vector3, size: float = 1.0) -> CitadelKit:
	drum(p, 0.3 * size, 0.2 * size, 0.55 * size, "wall", "wall", 6)
	drum(p + Vector3(0, 0.55 * size, 0), 0.22 * size, 0.42 * size, 0.3 * size, "iron", "coal", 8)
	drum(p + Vector3(0, 0.83 * size, 0), 0.3 * size, 0.0, 0.55 * size, "flame", "", 6, 1.0)
	lamp(p + Vector3(0, 1.3 * size, 0), 6.0 * size, Color("ff9140"), 1.9)
	fire(p + Vector3(0, 1.05 * size, 0), "brazier")
	return self


func campfire(p: Vector3) -> CitadelKit:
	for i: int in 8:
		rock(p + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 0.62, 0.17, 700 + i)
	for i: int in 3:
		at(p, i * 60.0).box(Vector3(0, 0.05, 0), Vector3(0.95, 0.12, 0.14), "logs").at(Vector3.ZERO)
	drum(p + Vector3(0, 0.1, 0), 0.32, 0.0, 0.75, "flame", "", 6, 1.0)
	drum(p + Vector3(0.12, 0.08, 0.1), 0.18, 0.0, 0.45, "flame", "", 5, 1.0)
	lamp(p + Vector3(0, 1.0, 0), 6.5, Color("ff8a35"), 2.1)
	fire(p + Vector3(0, 0.45, 0), "campfire")
	return self


## A pane set flush on a wall that faces the camera.
func pane(p: Vector3, w: float, h: float, side: float = 0.0) -> CitadelKit:
	var x: Vector3 = Vector3(w / 2.0, 0, 0) if side == 0.0 else Vector3(0, 0, -w / 2.0 * side)
	var uv: Array[Vector2] = [Vector2(0, METERS_PER_TILE), Vector2.ZERO, Vector2(METERS_PER_TILE, 0), Vector2(METERS_PER_TILE, METERS_PER_TILE)]
	_picture = true
	quad(p - x, p - x + Vector3(0, h, 0), p + x + Vector3(0, h, 0), p + x, "window", uv)
	_picture = false
	lamp(p + (Vector3(0, h * 0.4, 0.7) if side == 0.0 else Vector3(0.7 * side, h * 0.4, 0)), 2.6, Color("ffc070"), 0.8)
	return self


# ------------------------------------------------------------------ cloth and rope

## One picture of a tile hung from the top edge.
func hang(top: Vector3, w: float, h: float, tile: String, free: float = 1.0, along_z: bool = false) -> CitadelKit:
	var x: Vector3 = Vector3(0, 0, w / 2.0) if along_z else Vector3(w / 2.0, 0, 0)
	var t: float = METERS_PER_TILE
	_sway.assign([free, 0.0, 0.0, free])
	_picture = true
	quad(top - x - Vector3(0, h, 0), top - x, top + x, top + x - Vector3(0, h, 0), tile, [Vector2(0.02, t * 0.99), Vector2(0.02, 0), Vector2(t * 0.99, 0), Vector2(t * 0.99, t * 0.99)], 0.85, 1.0)
	_picture = false
	_sway.assign([0.0, 0.0, 0.0, 0.0])
	return self


## A flag that streams away from its pole.
func flag(p: Vector3, h: float, tile: String, w: float = 1.1, d: float = 0.65) -> CitadelKit:
	drum(p, 0.06, 0.045, h, "dark_wood", "gold", 5)
	var a: Vector3 = p + Vector3(0, h - 0.08, 0)
	_sway.assign([0.0, 0.0, 1.8, 1.8])
	_picture = true
	quad(a - Vector3(0, d, 0), a, a + Vector3(w, -0.06, 0.1), a + Vector3(w, -d * 0.94, 0.1), tile,
		[Vector2(0, 1.27), Vector2.ZERO, Vector2(1.27, 0), Vector2(1.27, 1.27)], 0.9, 1.0)
	_picture = false
	_sway.assign([0.0, 0.0, 0.0, 0.0])
	return self


## A sloped sheet or roof between a high back edge and a low front edge.
func slope(back_left: Vector3, back_right: Vector3, front_right: Vector3, front_left: Vector3, tile: String, sag: float = 0.0) -> CitadelKit:
	_sway.assign([sag, 0.0, 0.0, sag])
	var w: float = back_left.distance_to(back_right)
	var h: float = back_left.distance_to(front_left)
	quad(front_left, back_left, back_right, front_right, tile, [Vector2(0, h), Vector2.ZERO, Vector2(w, 0), Vector2(w, h)], 0.9, 1.0)
	_sway.assign([0.0, 0.0, 0.0, 0.0])
	return self


# ------------------------------------------------------------------ buildings

## Three walls open toward the camera: a tall back that carries a strip of roof, sides that step down.
## The roof only covers ground nobody walks on, so nobody is ever under it.
func hall(c: Vector3, w: float, d: float, back_h: float, floor_tile: String, wall_tile: String, roof_tile: String, post: String = "dark_wood") -> CitadelKit:
	box(c, Vector3(w, 0.06, d), floor_tile)
	var zb: float = c.z - d / 2.0
	box(Vector3(c.x, c.y, zb), Vector3(w + 0.3, back_h, 0.3), wall_tile, "wall_top")
	for s: float in [-1.0, 1.0]:
		var x: float = c.x + s * w / 2.0
		box(Vector3(x, c.y, zb + d * 0.20), Vector3(0.28, back_h * 0.78, d * 0.32), wall_tile, "wall_top")
		box(Vector3(x, c.y, zb + d * 0.53), Vector3(0.28, 0.8, d * 0.36), wall_tile, "wall_top")
		box(Vector3(x, c.y, zb + 0.1), Vector3(0.42, back_h + 0.15, 0.42), post)
		box(Vector3(x, c.y, zb + d * 0.37), Vector3(0.34, back_h * 0.78 + 0.12, 0.34), post)
		box(Vector3(x, c.y, zb + d * 0.72), Vector3(0.38, 1.05, 0.38), post)
	if roof_tile != "":
		var y: float = c.y + back_h
		opens = true
		slope(Vector3(c.x - w / 2.0 - 0.45, y + 0.55, zb - 0.55), Vector3(c.x + w / 2.0 + 0.45, y + 0.55, zb - 0.55),
			Vector3(c.x + w / 2.0 + 0.45, y - 0.02, zb + 0.75), Vector3(c.x - w / 2.0 - 0.45, y - 0.02, zb + 0.75), roof_tile)
		box(Vector3(c.x, y - 0.12, zb + 0.72), Vector3(w + 0.9, 0.12, 0.12), post)
		opens = false
	return self


## A lot that waits for a building: turned earth inside a rope, four corner stakes with pennants, the first
## stones, timber, and a board with the plan on it. Reads as "to be built" from far away.
func lot(c: Vector3, w: float, d: float, seed_value: int, stone: String = "wall", lip: String = "wall_top") -> CitadelKit:
	floor_rect(Rect2(c.x - w / 2.0, c.z - d / 2.0, w, d), c.y + 0.02, "fresh_earth", 1.05)
	for i: int in 5:
		patch(Vector2(c.x + (i - 2) * w * 0.21, c.z + (0.5 if i % 2 == 0 else -0.5) * d * 0.94), w * 0.13, c.y + 0.022 + i * 0.001, "fresh_earth", seed_value + i, 1.05)
	patch(Vector2(c.x, c.z), minf(w, d) * 0.30, c.y + 0.032, "mud", seed_value + 7, 1.2)
	var x: float = w / 2.0
	var z: float = d / 2.0
	for q: Vector2 in [Vector2(-x, -z), Vector2(x, -z), Vector2(-x, z), Vector2(x, z)]:
		drum(c + Vector3(q.x, 0, q.y), 0.07, 0.05, 1.15, "logs", "linen", 5)
		flag(c + Vector3(q.x, 0.35, q.y), 0.95, "canvas_red", 0.5, 0.3)
	for s: float in [-1.0, 1.0]:
		box(c + Vector3(0, 0.62, s * z), Vector3(w, 0.05, 0.05), "rope")
		box(c + Vector3(s * x, 0.62, 0), Vector3(0.05, 0.05, d), "rope")
		for i: int in maxi(2, roundi(w / 1.2)):      # rags tied to the line, or nobody sees it
			hang(c + Vector3(-x + (i + 0.5) * w / maxi(2, roundi(w / 1.2)), 0.64, s * z), 0.16, 0.24, "linen" if i % 2 == 0 else "canvas_red", 0.8)
	# The first course of the back wall, with a gap nobody has closed
	box(c + Vector3(-w * 0.18, 0, -z + 0.4), Vector3(w * 0.5, 0.22, 0.32), stone, lip)
	box(c + Vector3(w * 0.30, 0, -z + 0.4), Vector3(w * 0.22, 0.42, 0.32), stone, lip)
	at(c + Vector3(w * 0.24, 0, d * 0.06), 24.0)
	for i: int in 3:
		box(Vector3(0, i * 0.16, (i % 2) * 0.1), Vector3(minf(1.7, w * 0.4), 0.15, 0.6 - i * 0.1), "planks")
	at(c + Vector3(-w * 0.27, 0, 0), -15.0)
	for i: int in 5:
		box(Vector3((i % 2) * 0.46, floorf(i / 2.0) * 0.24, 0), Vector3(0.42, 0.24, 0.4), stone, lip)
	at(Vector3.ZERO)
	sign_post(c + Vector3(0, 0, z + 0.15), "parchment")
	return self


## A board on two legs with one picture on it.
func sign_post(p: Vector3, tile: String = "parchment") -> CitadelKit:
	for s: float in [-0.42, 0.42]:
		drum(p + Vector3(s, 0, 0), 0.05, 0.05, 1.15, "logs", "", 5)
	box(p + Vector3(0, 0.45, 0), Vector3(1.0, 0.62, 0.06), "dark_wood")
	hang(p + Vector3(0, 1.03, 0.05), 0.88, 0.5, tile, 0.0)
	return self


func crate(p: Vector3, s: float, yaw: float = 0.0) -> CitadelKit:
	at(p, yaw).box(Vector3.ZERO, Vector3(s, s, s), "planks").at(Vector3.ZERO)
	return self


func barrel(p: Vector3, s: float = 1.0, inside: String = "planks") -> CitadelKit:
	drum(p, 0.28 * s, 0.34 * s, 0.4 * s, "logs", "", 8)
	drum(p + Vector3(0, 0.4 * s, 0), 0.34 * s, 0.29 * s, 0.4 * s, "logs", inside, 8)
	return self


func bed(p: Vector3, blanket: String, frame: String = "logs", rise: float = 0.0) -> CitadelKit:
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.92, 0.92]:
			if rise > 0.0:
				box(p + Vector3(x, 0, z), Vector3(0.09, rise + 0.75, 0.09), frame)
	var q: Vector3 = p + Vector3(0, rise, 0)
	box(q + Vector3(0, 0.10 if rise == 0.0 else 0.0, 0), Vector3(1.04, 0.24, 1.94), frame, "linen")
	box(q + Vector3(0, 0.34, 0.28), Vector3(1.08, 0.09, 1.3), blanket)
	box(q + Vector3(0, 0.34, -0.70), Vector3(0.72, 0.13, 0.36), "linen")
	box(q + Vector3(0, 0, -0.99), Vector3(1.08, 0.78, 0.09), frame)
	return self


func table(p: Vector3, w: float, d: float, top: String = "planks", h: float = 0.56) -> CitadelKit:
	box(p + Vector3(0, h, 0), Vector3(w, 0.09, d), top)
	for x: float in [-1.0, 1.0]:
		box(p + Vector3(x * (w / 2.0 - 0.14), 0, 0), Vector3(0.12, h, d * 0.7), "logs")
	return self


func bench(p: Vector3, w: float) -> CitadelKit:
	box(p + Vector3(0, 0.24, 0), Vector3(w, 0.07, 0.3), "planks")
	for x: float in [-1.0, 1.0]:
		box(p + Vector3(x * (w / 2.0 - 0.12), 0, 0), Vector3(0.1, 0.24, 0.26), "logs")
	return self


func autumn(p: Vector3, h: float) -> CitadelKit:
	drum(p, 0.2, 0.13, h * 0.5, "logs", "", 6)
	for i: int in 4:
		var a: float = TAU * i / 4.0 + 0.4
		drum(p + Vector3(cos(a) * h * 0.17, h * (0.40 + 0.05 * (i % 2)), sin(a) * h * 0.17), h * 0.17, h * 0.13, h * 0.2, "leaf_gold", "leaf_gold", 7)
	drum(p + Vector3(0, h * 0.52, 0), h * 0.23, h * 0.13, h * 0.26, "leaf_gold", "leaf_gold", 7)
	return self


## Water that runs along z (and down, where from is higher than to). u is across, v along the stream.
func stream(from: Vector3, to: Vector3, width: float) -> CitadelKit:
	var side: Vector3 = Vector3(to.z - from.z, 0, from.x - to.x).normalized() * width / 2.0
	if side.length() < 0.01:
		side = Vector3(width / 2.0, 0, 0)
	var l: float = from.distance_to(to)
	quad(to + side, from + side, from - side, to - side, "water", [Vector2(0, l), Vector2.ZERO, Vector2(width, 0), Vector2(width, l)], 1.0, 1.0, 0.05)
	return self


# ------------------------------------------------------------------ what a settlement grows by itself

## A closed house: door and windows toward the camera, a gable roof with its ridge along x.
## Written in plain metres around its own middle; use inside put().
func house(w: float, d: float, h: float, wall_tile: String, roof_tile: String, seed_value: int, chimney: bool = true) -> CitadelKit:
	var x: float = w / 2.0
	var z: float = d / 2.0
	box(Vector3.ZERO, Vector3(w + 0.16, 0.3, d + 0.16), "wall", "wall_top")
	box(Vector3(0, 0.3, 0), Vector3(w, h - 0.3, d), wall_tile, "planks", 0.0, 0.8)
	var top: float = h + d * 0.42
	for s: float in [-1.0, 1.0]:
		quad(Vector3(s * x, h, z), Vector3(s * x, top, 0), Vector3(s * x, top, 0), Vector3(s * x, h, -z), wall_tile, [Vector2(0, d * 0.42), Vector2(z, 0), Vector2(z, 0), Vector2(d, d * 0.42)], 0.9, 1.0)
		box(Vector3(s * x, 0, z), Vector3(0.18, h, 0.18), "dark_wood")
	# Two roof planes that hang over on all sides, and the ridge
	var out_x: float = x + 0.3
	var low_y: float = h - 0.16
	var out_z: float = z + 0.38
	for s: float in [1.0, -1.0]:
		var l: float = Vector2(out_z, top - low_y).length()
		quad(Vector3(-out_x * s, low_y, out_z * s), Vector3(-out_x * s, top + 0.08, 0), Vector3(out_x * s, top + 0.08, 0), Vector3(out_x * s, low_y, out_z * s), roof_tile,
			[Vector2(0, l), Vector2.ZERO, Vector2(out_x * 2.0, 0), Vector2(out_x * 2.0, l)], 0.86, 1.05)
	box(Vector3(0, top, 0), Vector3(out_x * 2.0, 0.14, 0.2), "dark_wood")
	box(Vector3(0, low_y - 0.06, out_z - 0.05), Vector3(out_x * 2.0, 0.12, 0.1), "dark_wood")
	var door_x: float = -w * 0.18 if seed_value % 2 == 0 else w * 0.2
	entrance(Vector3(door_x, 0, z + 0.01), 0.95, 1.75)
	pane(Vector3(-door_x * 1.35, 0.85, z + 0.03), 0.62, 0.62)
	box(Vector3(-door_x * 1.35, 0.7, z + 0.08), Vector3(0.8, 0.14, 0.2), "dark_wood", "flowers")
	if chimney:
		box(Vector3(w * 0.28, h, -z * 0.3), Vector3(0.5, d * 0.42 + 0.7, 0.5), "brick", "coal")
		fire(Vector3(w * 0.28, h + d * 0.42 + 0.75, -z * 0.3), "hearth")
	return self


## A door with a frame, a lintel and a worn step, on a wall that faces the camera.
func entrance(p: Vector3, w: float, h: float, frame: String = "dark_wood") -> CitadelKit:
	box(p + Vector3(0, 0, 0.02), Vector3(w + 0.24, h + 0.14, 0.08), frame)
	hang(p + Vector3(0, h, 0.075), w, h, "door", 0.0)
	box(p + Vector3(0, 0, 0.28), Vector3(w + 0.3, 0.1, 0.5), "wall_top")
	return self


## A path through these points with worn, uneven edges.
func trail(points: Array[Vector3], w: float, tile: String, seed_value: int, shade: float = 0.96) -> CitadelKit:
	var rng: DeterministicStream = DeterministicStream.new(seed_value)
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i: int in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var n: int = maxi(1, roundi(a.distance_to(b) / 1.5))
		for j: int in n + (1 if i == points.size() - 2 else 0):
			var p: Vector3 = a.lerp(b, float(j) / n)
			var side: Vector3 = Vector3(b.z - a.z, 0, a.x - b.x).normalized()
			left.append(p + side * w / 2.0 * rng.range_f(0.84, 1.12))
			right.append(p - side * w / 2.0 * rng.range_f(0.84, 1.12))
	for i: int in left.size() - 1:
		var q: Array[Vector3] = [left[i], left[i + 1], right[i + 1], right[i]]
		quad(q[0], q[1], q[2], q[3], tile, [Vector2(q[0].x, q[0].z), Vector2(q[1].x, q[1].z), Vector2(q[2].x, q[2].z), Vector2(q[3].x, q[3].z)], shade, shade)
	return self


func fence(from: Vector3, to: Vector3, h: float = 1.1) -> CitadelKit:
	var l: float = from.distance_to(to)
	var n: int = maxi(1, roundi(l / 2.0))
	var yaw: float = rad_to_deg(atan2(-(to.z - from.z), to.x - from.x))
	for i: int in n + 1:
		drum(from.lerp(to, float(i) / n), 0.11, 0.09, h, "logs", "planks", 5)
	at((from + to) / 2.0, yaw)
	for y: float in [0.42, 0.8]:
		box(Vector3(0, h * y, 0), Vector3(l, 0.12, 0.08), "planks")
	at(Vector3.ZERO)
	return self


func hedge(r: Rect2, y: float, h: float = 0.9) -> CitadelKit:
	box(Vector3(r.get_center().x, y, r.get_center().y), Vector3(r.size.x, h, r.size.y), "hedge", "hedge", 0.0, 0.6)
	return self


## A headstone, leaning a little; some have a mound and somebody's flowers.
func grave(p: Vector3, seed_value: int) -> CitadelKit:
	var rng: DeterministicStream = DeterministicStream.new(seed_value)
	var s: float = rng.range_f(0.85, 1.15)
	box(p + Vector3(0, 0, 0.85), Vector3(0.8, 0.12, 1.4), "fresh_earth" if seed_value % 3 == 0 else "grass")
	at(p, rng.range_f(-9.0, 9.0))
	match seed_value % 3:
		0:
			box(Vector3.ZERO, Vector3(0.74, 1.15 * s, 0.2), "ashlar", "wall_top")
			box(Vector3(0, 1.15 * s, 0), Vector3(0.5, 0.18, 0.2), "ashlar", "wall_top")
		1:
			box(Vector3.ZERO, Vector3(0.24, 1.6 * s, 0.2), "wall", "wall_top")
			box(Vector3(0, 1.0 * s, 0), Vector3(0.84, 0.24, 0.2), "wall", "wall_top")
		_:
			box(Vector3.ZERO, Vector3(0.8, 0.95 * s, 0.24), "moss_wall", "wall_top")
	at(Vector3.ZERO)
	if seed_value % 4 == 1:
		box(p + Vector3(0.1, 0.12, 0.6), Vector3(0.34, 0.16, 0.24), "leaf", "flowers")
	return self


## Standing grain, high enough to hide a pair of legs.
func grain(r: Rect2, y: float, seed_value: int) -> CitadelKit:
	var rng: DeterministicStream = DeterministicStream.new(seed_value)
	floor_rect(r, y + 0.02, "fresh_earth", 0.9)
	var rows: int = roundi(r.size.y / 0.95)
	for i: int in rows:
		var z: float = r.position.y + (i + 0.5) * r.size.y / rows
		var from: float = r.position.x + rng.range_f(0.0, 0.6)
		var to: float = r.end.x - rng.range_f(0.0, 0.6)
		_sway.assign([0.0, 0.7, 0.7, 0.0])
		box(Vector3((from + to) / 2.0, y, z), Vector3(to - from, rng.range_f(0.85, 1.05), 0.5), "crop_gold", "crop_gold", 0.0, 0.55)
		_sway.assign([0.0, 0.0, 0.0, 0.0])
	return self


## A stall with a striped roof. The counter reaches the ground, so whoever sells stands behind it.
func stall(p: Vector3, cloth_tile: String, goods: Array) -> CitadelKit:
	box(p, Vector3(2.4, 0.62, 0.7), "planks", "planks")
	hang(p + Vector3(0, 0.62, 0.37), 2.4, 0.42, cloth_tile, 0.15)
	for x: float in [-1.15, 1.15]:
		drum(p + Vector3(x, 0, -1.35), 0.05, 0.05, 2.35, "logs", "", 5)
		drum(p + Vector3(x, 0, -0.95), 0.05, 0.05, 2.15, "logs", "", 5)
	opens = true
	slope(p + Vector3(-1.4, 2.5, -1.75), p + Vector3(1.4, 2.5, -1.75), p + Vector3(1.4, 2.1, -0.75), p + Vector3(-1.4, 2.1, -0.75), cloth_tile, 0.2)
	opens = false
	for i: int in goods.size():
		var q: Vector3 = p + Vector3(-0.95 + i * 1.9 / maxf(1.0, goods.size() - 1), 0.62, 0.02)
		box(q, Vector3(0.36, 0.1, 0.5), "dark_wood", "dark_wood")
		box(q + Vector3(0, 0.1, 0), Vector3(0.28, 0.1, 0.42), goods[i], goods[i])
	return self


func hay_bale(p: Vector3, yaw: float = 0.0, s: float = 1.0) -> CitadelKit:
	at(p, yaw).box(Vector3.ZERO, Vector3(1.0, 0.55, 0.62) * s, "hay").at(Vector3.ZERO)
	return self


func log_pile(p: Vector3, n: int = 3) -> CitadelKit:
	for row: int in n:
		for i: int in n - row:
			box(p + Vector3((i - (n - row - 1) / 2.0) * 0.34, row * 0.29, 0), Vector3(0.31, 0.28, 1.5), "logs", "logs")
	return self


func sacks(p: Vector3) -> CitadelKit:
	for q: Vector3 in [Vector3(-0.3, 0, 0), Vector3(0.28, 0, 0.1), Vector3(0, 0.36, 0.02)]:
		drum(p + q, 0.3, 0.2, 0.4, "sack", "sack", 7)
	return self
