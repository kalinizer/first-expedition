class_name CitadelKit extends BlockKit
## BlockKit with the citadel's own tile sheet and material, small faces so that torchlight falls off
## nicely across a floor, cloth that moves, and the pieces that only a settlement has.

const TILES: Dictionary = {"dirt": 0, "grass": 1, "cobble": 2, "flag": 3, "wall": 4, "wall_top": 5, "planks": 6, "logs": 7, "roof": 8,
	"canvas": 9, "canvas_red": 10, "hay": 11, "iron": 12, "coal": 13, "rune": 14, "rune_violet": 15, "mud": 16, "path": 17, "bone": 18,
	"water": 19, "leaf": 20, "gold": 21, "linen": 22, "cliff": 23, "window": 24, "flame": 25, "banner_red": 26, "banner_blue": 27,
	"rug": 28, "slate": 29, "thatch": 30, "marble": 31, "ashlar": 32, "moss_wall": 33, "ivy": 34, "dark_wood": 35, "parchment": 36,
	"tatter": 37, "books": 38, "crystal": 39, "rune_red": 40, "field_gold": 41, "field_green": 42, "leaf_gold": 43, "forest": 44,
	"fresh_earth": 45, "rope": 46, "dark": 47}

static var _shared: ShaderMaterial

## Longest edge of a face in metres before it is split. 0 leaves faces whole.
var fine: float = 1.6
## Parts added while this is on open up when somebody stands behind them.
var opens: bool = false
## How far what is added now has gone to ruin, 0 to 1: grey and dark, and nothing in it burns.
var ruin: float = 0.0
## Where the ward being built lies. Everything placed with at() counts from here.
var origin: Vector3 = Vector3.ZERO
## How the building being built was moved and turned, see carried().
var base: Transform3D = Transform3D.IDENTITY
## Tiles that are laid as another one: what a wall is made of here.
var swap: Dictionary = {}
var _sway: Array[float] = [0.0, 0.0, 0.0, 0.0]
var lamps: Array[Dictionary] = []        # {at, reach, color, flicker, always}, collected while building
var fires: Array[Dictionary] = []        # {at, kind}, for smoke, embers and halos


static func citadel_material() -> ShaderMaterial:
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = preload("res://render/shaders/citadel_tiles.gdshader")
		_shared.set_shader_parameter("tiles", load("res://assets/citadel_tiles.png"))
	return _shared


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: String, uv: Array[Vector2], low: float = 1.0, high: float = 1.0, glow: float = 0.0) -> void:
	var n: Vector3 = _turn.basis * (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		n = _turn.basis * (d - a).cross(c - a)
	n = n.normalized()
	var id: float = float(TILES[swap.get(tile, tile)]) / 255.0
	var nu: int = 1
	var nv: int = 1
	if fine > 0.0:
		nu = clampi(ceili(maxf(a.distance_to(d), b.distance_to(c)) / fine), 1, 40)
		nv = clampi(ceili(maxf(a.distance_to(b), d.distance_to(c)) / fine), 1, 40)
	for i: int in nu:
		for j: int in nv:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var u: float = float(i + k.x) / nu
				var v: float = float(j + k.y) / nv
				_st.set_normal(n)
				_st.set_uv(uv[0].lerp(uv[1], v).lerp(uv[3].lerp(uv[2], v), u) / METERS_PER_TILE)
				_st.set_uv2(Vector2(1.0 if opens else 0.0, ruin))
				_st.set_color(Color(id, lerpf(low, high, v), glow, lerpf(lerpf(_sway[0], _sway[1], v), lerpf(_sway[3], _sway[2], v), u)))
				_st.add_vertex(_turn * a.lerp(b, v).lerp(d.lerp(c, v), u))


func at(pos: Vector3, yaw: float = 0.0) -> BlockKit:
	super.at(origin + pos, yaw)
	_turn = base * _turn
	return self


## Everything after this is built where the first settlement has it, and carried from there to where it stands now.
func carried(by: Transform3D) -> CitadelKit:
	base = by
	at(Vector3.ZERO)
	return self


## Builds what follows as if the ward's old middle were the middle of the world.
func from(where: Vector3) -> CitadelKit:
	origin = where
	at(Vector3.ZERO)
	return self


func node(casts_shadow: bool = true) -> MeshInstance3D:
	var m: MeshInstance3D = super.node(casts_shadow)
	m.material_override = citadel_material()
	return m


# ------------------------------------------------------------------ light

func lamp(at_point: Vector3, reach: float, color: Color, strength: float, always: bool = false) -> void:
	lamps.append({"at": _turn * at_point, "reach": reach, "color": color, "strength": strength, "always": always})


func torch(p: Vector3, h: float = 1.35, lit: bool = true) -> CitadelKit:
	box(p, Vector3(0.1, h, 0.1), "dark_wood")
	drum(p + Vector3(0, h - 0.05, 0), 0.08, 0.15, 0.2, "iron", "coal", 6)
	if lit:
		drum(p + Vector3(0, h + 0.12, 0), 0.11, 0.0, 0.34, "flame", "", 5, 1.0)
		lamp(p + Vector3(0, h + 0.3, 0), 4.6, Color("ff9a45"), 1.5)
		fires.append({"at": _turn * (p + Vector3(0, h + 0.3, 0)), "kind": "torch"})
	return self


## An iron bowl of fire on a stone foot.
func brazier(p: Vector3, size: float = 1.0) -> CitadelKit:
	drum(p, 0.3 * size, 0.2 * size, 0.55 * size, "wall", "wall", 6)
	drum(p + Vector3(0, 0.55 * size, 0), 0.22 * size, 0.42 * size, 0.3 * size, "iron", "coal", 8)
	drum(p + Vector3(0, 0.83 * size, 0), 0.3 * size, 0.0, 0.55 * size, "flame", "", 6, 1.0)
	lamp(p + Vector3(0, 1.3 * size, 0), 6.0 * size, Color("ff9140"), 1.9)
	fires.append({"at": _turn * (p + Vector3(0, 1.05 * size, 0)), "kind": "brazier"})
	return self


func campfire(p: Vector3) -> CitadelKit:
	for i: int in 8:
		rock(p + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 0.62, 0.17, 700 + i)
	for i: int in 3:
		at(p, i * 60.0).box(Vector3(0, 0.05, 0), Vector3(0.95, 0.12, 0.14), "logs").at(Vector3.ZERO)
	drum(p + Vector3(0, 0.1, 0), 0.32, 0.0, 0.75, "flame", "", 6, 1.0)
	drum(p + Vector3(0.12, 0.08, 0.1), 0.18, 0.0, 0.45, "flame", "", 5, 1.0)
	lamp(p + Vector3(0, 1.0, 0), 6.5, Color("ff8a35"), 2.1)
	fires.append({"at": _turn * (p + Vector3(0, 0.45, 0)), "kind": "campfire"})
	return self


## A pane set flush on a wall that faces the camera.
func pane(p: Vector3, w: float, h: float, side: float = 0.0) -> CitadelKit:
	var x: Vector3 = Vector3(w / 2.0, 0, 0) if side == 0.0 else Vector3(0, 0, -w / 2.0 * side)
	var uv: Array[Vector2] = [Vector2(0, METERS_PER_TILE), Vector2.ZERO, Vector2(METERS_PER_TILE, 0), Vector2(METERS_PER_TILE, METERS_PER_TILE)]
	quad(p - x, p - x + Vector3(0, h, 0), p + x + Vector3(0, h, 0), p + x, "window", uv)
	lamp(p + (Vector3(0, h * 0.4, 0.7) if side == 0.0 else Vector3(0.7 * side, h * 0.4, 0)), 2.6, Color("ffc070"), 0.8)
	return self


# ------------------------------------------------------------------ cloth and rope

## One picture of a tile hung from the top edge.
func hang(top: Vector3, w: float, h: float, tile: String, free: float = 1.0, along_z: bool = false) -> CitadelKit:
	var x: Vector3 = Vector3(0, 0, w / 2.0) if along_z else Vector3(w / 2.0, 0, 0)
	var t: float = METERS_PER_TILE
	_sway.assign([free, 0.0, 0.0, free])
	quad(top - x - Vector3(0, h, 0), top - x, top + x, top + x - Vector3(0, h, 0), tile, [Vector2(0.02, t * 0.99), Vector2(0.02, 0), Vector2(t * 0.99, 0), Vector2(t * 0.99, t * 0.99)], 0.85, 1.0)
	_sway.assign([0.0, 0.0, 0.0, 0.0])
	return self


## A flag that streams away from its pole.
func flag(p: Vector3, h: float, tile: String, w: float = 1.1, d: float = 0.65) -> CitadelKit:
	drum(p, 0.06, 0.045, h, "dark_wood", "gold", 5)
	var a: Vector3 = p + Vector3(0, h - 0.08, 0)
	_sway.assign([0.0, 0.0, 1.8, 1.8])
	quad(a - Vector3(0, d, 0), a, a + Vector3(w, -0.06, 0.1), a + Vector3(w, -d * 0.94, 0.1), tile,
		[Vector2(0, 1.27), Vector2.ZERO, Vector2(1.27, 0), Vector2(1.27, 1.27)], 0.9, 1.0)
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


## What a facility looks like before anybody has paid for it.
func foundation(c: Vector3, w: float, d: float, seed_value: int) -> CitadelKit:
	patch(Vector2(c.x, c.z), minf(w, d) * 0.46, c.y + 0.035, "fresh_earth", seed_value)
	for s: float in [-1.0, 1.0]:
		box(c + Vector3(s * w / 2.0, 0, -d * 0.08), Vector3(0.32, 0.2, d * 0.72), "wall", "wall_top")
		drum(c + Vector3(s * w / 2.0, 0, d / 2.0), 0.06, 0.05, 0.75, "logs", "", 5)
		drum(c + Vector3(s * w / 2.0, 0, d * 0.0), 0.06, 0.05, 0.75, "logs", "", 5)
		box(c + Vector3(s * w / 2.0, 0.6, d / 4.0), Vector3(0.035, 0.035, d / 2.0), "rope")
	box(c + Vector3(-w * 0.2, 0, -d / 2.0), Vector3(w * 0.6, 0.2, 0.32), "wall", "wall_top")
	box(c + Vector3(w * 0.36, 0, -d / 2.0), Vector3(w * 0.28, 0.34, 0.32), "wall", "wall_top")
	box(c + Vector3(0, 0.6, d / 2.0), Vector3(w, 0.035, 0.035), "rope")
	at(c + Vector3(w * 0.22, 0, -d * 0.12), 24.0)
	for i: int in 3:
		box(Vector3(0, i * 0.16, (i % 2) * 0.1), Vector3(1.5, 0.15, 0.55 - i * 0.1), "planks")
	at(c + Vector3(-w * 0.24, 0, d * 0.05), -15.0)
	for i: int in 4:
		box(Vector3((i % 2) * 0.46, (i / 2) * 0.24, 0), Vector3(0.42, 0.24, 0.4), "wall", "wall_top")
	at(Vector3.ZERO)
	return self


func sign_post(p: Vector3, tile: String = "planks") -> CitadelKit:
	drum(p, 0.05, 0.05, 1.0, "logs", "", 5)
	box(p + Vector3(0, 0.62, 0.05), Vector3(0.75, 0.42, 0.06), tile)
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
