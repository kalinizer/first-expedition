class_name BlockKit extends RefCounted
## Builds low-poly pieces with 32x32 pixel textures into one mesh. Everything added to a kit shares
## one material, so a whole terrace costs one draw call. 25 pixels to the metre, same as the sprites.

const TILE: Dictionary = {
	"dirt": 0, "grass": 1, "cobble": 2, "flag": 3, "wall": 4, "wall_top": 5, "planks": 6, "logs": 7, "roof": 8, "canvas": 9,
	"canvas_red": 10, "hay": 11, "iron": 12, "coal": 13, "rune": 14, "rune_violet": 15, "mud": 16, "path": 17, "bone": 18,
	"water": 19, "leaf": 20, "gold": 21, "linen": 22, "cliff": 23,
}
const METERS_PER_TILE: float = 1.28
## Tiles 24 and up are only in assets/arena_tiles.png, which repeats the first 24 in the same places.
const ARENA_TILE: Dictionary = {
	"rock": 24, "rock_warm": 25, "rock_night": 26, "turf": 27, "turf_dry": 28, "turf_night": 29, "gravel": 30, "ash": 31, "hide": 32,
	"planks_old": 33, "logs_old": 34, "carpet": 35, "stone_dark": 36, "clay": 37, "clay_light": 38, "rope": 39,
	"earth": 40, "track": 41, "sludge": 42, "red_earth": 43, "pale_track": 44, "meadow": 45, "straw_grass": 46,
}

## How far the top of what is added next swings in the wind, 0 to 1. Only the arena's material reads it.
var sway: float = 0.0

var _st: SurfaceTool = SurfaceTool.new()
var _turn: Transform3D = Transform3D.IDENTITY
static var _material: ShaderMaterial


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


static func tile_id(tile: String) -> int:
	return int(TILE[tile]) if TILE.has(tile) else int(ARENA_TILE[tile])


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://render/shaders/tiles.gdshader")
		_material.set_shader_parameter("tiles", load("res://assets/tiles.png"))
	return _material


## Everything added after this is placed relative to pos and turned by yaw degrees.
func at(pos: Vector3, yaw: float = 0.0) -> BlockKit:
	_turn = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos)
	return self


## Corners in clockwise order seen from outside. uv in metres. low/high are the baked shade at the bottom and top edges.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: String, uv: Array[Vector2], low: float = 1.0, high: float = 1.0, glow: float = 0.0) -> void:
	var n: Vector3 = (_turn.basis * (c - a).cross(b - a)).normalized()
	var id: float = float(tile_id(tile)) / 255.0
	var pts: Array[Vector3] = [a, b, c, d]
	var shade: Array[float] = [low, high, high, low]
	for i: int in [0, 1, 2, 0, 2, 3]:
		_st.set_normal(n)
		_st.set_uv(uv[i] / METERS_PER_TILE)
		_st.set_color(Color(id, shade[i], glow, 1.0 - sway))
		_st.add_vertex(_turn * pts[i])


## size is full width, height and depth; pos is the middle of the bottom face.
func box(pos: Vector3, size: Vector3, side: String, top: String = "", glow: float = 0.0, ground_shade: float = 0.72) -> BlockKit:
	var h: Vector3 = size / 2.0
	var x0: float = pos.x - h.x
	var x1: float = pos.x + h.x
	var y0: float = pos.y
	var y1: float = pos.y + size.y
	var z0: float = pos.z - h.z
	var z1: float = pos.z + h.z
	var t: String = side if top == "" else top
	var w: float = size.x
	var d: float = size.z
	var v: float = size.y
	# front, right, back, left
	quad(Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1), side, [Vector2(0, v), Vector2(0, 0), Vector2(w, 0), Vector2(w, v)], ground_shade, 1.0, glow)
	quad(Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), side, [Vector2(0, v), Vector2(0, 0), Vector2(d, 0), Vector2(d, v)], ground_shade, 0.94, glow)
	quad(Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0), side, [Vector2(0, v), Vector2(0, 0), Vector2(w, 0), Vector2(w, v)], ground_shade, 0.9, glow)
	quad(Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), side, [Vector2(0, v), Vector2(0, 0), Vector2(d, 0), Vector2(d, v)], ground_shade, 0.94, glow)
	floor_rect(Rect2(x0, z0, w, d), y1, t, 1.0, glow)
	return self


func floor_rect(r: Rect2, y: float, tile: String, shade: float = 1.0, glow: float = 0.0) -> BlockKit:
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	quad(Vector3(a.x, y, b.y), Vector3(a.x, y, a.y), Vector3(b.x, y, a.y), Vector3(b.x, y, b.y), tile,
		[Vector2(a.x, b.y), a, Vector2(b.x, a.y), b], shade, shade, glow)
	return self


## A flat patch with a ragged round edge, for grass, mud and trodden earth.
func patch(center: Vector2, radius: float, y: float, tile: String, seed_value: int, shade: float = 1.0) -> BlockKit:
	var rng: DeterministicStream = DeterministicStream.new(seed_value)
	var ring: Array[Vector2] = []
	for i: int in 14:
		var a: float = TAU * i / 14.0
		ring.append(center + Vector2(cos(a), sin(a)) * radius * rng.range_f(0.82, 1.08))
	for i: int in 14:
		var p: Vector2 = ring[i]
		var q: Vector2 = ring[(i + 1) % 14]
		var c3: Vector3 = Vector3(center.x, y, center.y)
		quad(c3, Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), c3, tile, [center, p, q, center], shade, shade)
	return self


## A round post, barrel, pillar or cone. top_r 0 makes a cone.
func drum(pos: Vector3, bottom_r: float, top_r: float, height: float, side: String, top: String = "", sides: int = 8, glow: float = 0.0) -> BlockKit:
	for i: int in sides:
		var a0: float = TAU * i / sides
		var a1: float = TAU * (i + 1) / sides
		var d0: Vector3 = Vector3(sin(a0), 0, cos(a0))
		var d1: Vector3 = Vector3(sin(a1), 0, cos(a1))
		var u0: float = i * TAU * bottom_r / sides
		var u1: float = (i + 1) * TAU * bottom_r / sides
		var lift: Vector3 = Vector3(0, height, 0)
		quad(pos + d0 * bottom_r, pos + lift + d0 * top_r, pos + lift + d1 * top_r, pos + d1 * bottom_r, side,
			[Vector2(u0, height), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, height)], 0.72, 1.0, glow)
		if top_r > 0.01:
			var c: Vector3 = pos + lift
			quad(c, c + d1 * top_r, c + d0 * top_r, c, side if top == "" else top,
				[Vector2.ZERO, Vector2(d1.x, d1.z) * top_r, Vector2(d0.x, d0.z) * top_r, Vector2.ZERO], 1.0, 1.0, glow)
	return self


## A disc whose whole face shows one copy of a tile, for the rune circles.
func seal(pos: Vector3, radius: float, tile: String, glow: float) -> BlockKit:
	var mid: Vector2 = Vector2.ONE * METERS_PER_TILE * 0.5
	var reach: float = METERS_PER_TILE * 0.425      # just outside the drawn ring
	for i: int in 24:
		var d0: Vector2 = Vector2.from_angle(TAU * i / 24.0)
		var d1: Vector2 = Vector2.from_angle(TAU * (i + 1) / 24.0)
		quad(pos, pos + Vector3(d0.x, 0, d0.y) * radius, pos + Vector3(d1.x, 0, d1.y) * radius, pos, tile,
			[mid, mid + d0 * reach, mid + d1 * reach, mid], 1.0, 1.0, glow)
	return self


## Steps climbing toward -z. pos is the middle of the bottom front edge.
func stairs(pos: Vector3, width: float, rise: float, run: float, steps: int, tile: String) -> BlockKit:
	for i: int in steps:
		var h: float = rise * (i + 1) / steps
		var d: float = run / steps
		box(pos + Vector3(0, 0, -d * (i + 0.5)), Vector3(width, h, d), tile, "flag", 0.0, 0.8)
	return self


func tent(pos: Vector3, width: float, depth: float, height: float, tile: String) -> BlockKit:
	var x: float = width / 2.0
	var z: float = depth / 2.0
	var ridge: Vector3 = Vector3(0, height, 0)
	var slope: float = Vector2(x, height).length()
	quad(pos + Vector3(-x, 0, -z), pos + ridge + Vector3(0, 0, -z), pos + ridge + Vector3(0, 0, z), pos + Vector3(-x, 0, z), tile,
		[Vector2(0, slope), Vector2.ZERO, Vector2(depth, 0), Vector2(depth, slope)], 0.75, 1.0)
	quad(pos + Vector3(x, 0, z), pos + ridge + Vector3(0, 0, z), pos + ridge + Vector3(0, 0, -z), pos + Vector3(x, 0, -z), tile,
		[Vector2(0, slope), Vector2.ZERO, Vector2(depth, 0), Vector2(depth, slope)], 0.75, 1.0)
	return self


func pine(pos: Vector3, height: float) -> BlockKit:
	drum(pos, 0.16, 0.12, height * 0.3, "logs", "", 5)
	drum(pos + Vector3(0, height * 0.22, 0), height * 0.30, height * 0.12, height * 0.34, "leaf", "leaf", 7)
	drum(pos + Vector3(0, height * 0.48, 0), height * 0.22, 0.0, height * 0.52, "leaf", "", 7)
	return self


func rock(pos: Vector3, size: float, seed_value: int) -> BlockKit:
	var keep: Transform3D = _turn
	var rng: DeterministicStream = DeterministicStream.new(seed_value)
	_turn = keep * Transform3D(Basis(Vector3.UP, rng.range_f(0, TAU)), pos)
	drum(Vector3.ZERO, size, size * rng.range_f(0.45, 0.7), size * rng.range_f(0.6, 1.0), "cliff", "cobble", 6)
	_turn = keep
	return self


## Sharpened logs in a row along x (turn with at() for other directions).
func palisade(from: Vector3, length: float, height: float) -> BlockKit:
	var n: int = maxi(1, roundi(length / 0.42))
	for i: int in n:
		var p: Vector3 = from + Vector3((i + 0.5) * length / n, 0, 0)
		var h: float = height * (0.92 + 0.12 * float((i * 7) % 3) / 2.0)
		drum(p, 0.2, 0.19, h - 0.3, "logs", "", 6)
		drum(p + Vector3(0, h - 0.3, 0), 0.19, 0.0, 0.34, "logs", "", 6)
	return self


func node(casts_shadow: bool = true) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	_st.index()                      # shared corners: the lamp loop runs once for each, not once per triangle
	m.mesh = _st.commit()
	m.material_override = material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
