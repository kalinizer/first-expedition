class_name CitadelKit extends BlockKit
## BlockKit with the citadel's own tile sheet and material, small faces so that torchlight falls off
## nicely across a floor, cloth that moves, and the pieces that only a settlement has.

## Longest edge of a face in metres before it is split. 0 leaves faces whole.
var fine: float = 1.6
## Parts added while this is on open up when somebody stands behind them.
var opens: bool = false
## Parts added while this is on lie under a roof: no snow and no rain.
var dry: bool = false
## How far what is added now has gone to ruin, 0 to 1: grey and dark, and nothing in it burns.
var ruin: float = 0.0
## Where the ward being built lies. Everything placed with at() counts from here.
var origin: Vector3 = Vector3.ZERO
## How the building being built was moved and turned, see carried().
var base: Transform3D = Transform3D.IDENTITY
## Tiles that are laid as another one: what a wall is made of here.
var swap: Dictionary = {}
## The colour that cloth and paint have from here on, a place in the row of data/dress.json from 1. 0: their own.
var dyed: int = 0
const TAKES_DYE: Array[String] = ["banner", "banner_blue", "banner_red", "banner_blue_plain", "canvas_red", "painted", "painted_red"]
var _sway: Array[float] = [0.0, 0.0, 0.0, 0.0]
var lamps: Array[Dictionary] = []        # {at, reach, color, flicker, always}, collected while building
var fires: Array[Dictionary] = []        # {at, kind}, for smoke, embers and halos


## What is built so far, corner by corner. SurfaceTool takes one at a time; whole pieces are copied in here at once.
var _points: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _uv: PackedVector2Array = []
var _uv2: PackedVector2Array = []
var _colors: PackedColorArray = []
var _count: int = 0
var _open_spans: Array[Vector2i] = []    # the stretches of corners that were added while opens was on


static func citadel_material() -> ShaderMaterial:
	return Surfaces.material()


## What the shader needs to know of a surface beside its place: which it is, and what sets this piece apart from the next.
func _mark(surface: String) -> Vector2:
	_count += 1
	var made_of: String = swap.get(surface, surface)
	return Vector2(Surfaces.id(made_of) + (100 if opens else 200 if dry else 0) + (1000 * dyed if dyed > 0 and TAKES_DYE.has(surface) else 0), floorf(ruin * 99.0) + fposmod(_count * 0.61803, 0.98) + 0.01)


## A modelled piece. dye: surfaces of it that are another one here, {"slate": "tile"}. big: its size, never uneven by more than a little.
func piece(name: String, p: Vector3 = Vector3.ZERO, yaw: float = 0.0, big: Vector3 = Vector3.ONE, dye: Dictionary = {}) -> CitadelKit:
	var here: Transform3D = _turn * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(big), p)
	var turn: Transform3D = Transform3D(here.basis.inverse().transposed(), Vector3.ZERO)
	for part: Dictionary in Pieces.parts(name):
		var points: PackedVector3Array = here * (part["points"] as PackedVector3Array)
		_note_open(points.size())
		_points.append_array(points)
		_normals.append_array(turn * (part["normals"] as PackedVector3Array))
		_uv.append_array(part["uv"])
		_colors.append_array(part["colors"])
		var marks: PackedVector2Array = []
		marks.resize(points.size())
		marks.fill(_mark(dye.get(part["surface"], part["surface"])))
		_uv2.append_array(marks)
	return self


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: String, uv: Array[Vector2], low: float = 1.0, high: float = 1.0, glow: float = 0.0) -> void:
	var n: Vector3 = _turn.basis * (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		n = _turn.basis * (d - a).cross(c - a)
	n = n.normalized()
	var made_of: String = swap.get(tile, tile)
	var once: float = METERS_PER_TILE if Surfaces.preset(made_of).picture else 1.0
	var mark: Vector2 = _mark(tile)
	var nu: int = 1
	var nv: int = 1
	if fine > 0.0:
		nu = clampi(ceili(maxf(a.distance_to(d), b.distance_to(c)) / fine), 1, 40)
		nv = clampi(ceili(maxf(a.distance_to(b), d.distance_to(c)) / fine), 1, 40)
	_note_open(nu * nv * 6)
	for i: int in nu:
		for j: int in nv:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var u: float = float(i + k.x) / nu
				var v: float = float(j + k.y) / nv
				_normals.append(n)
				_uv.append(uv[0].lerp(uv[1], v).lerp(uv[3].lerp(uv[2], v), u) / once)
				_uv2.append(mark)
				_colors.append(Color(lerpf(low, high, v), 0.0, glow, lerpf(lerpf(_sway[0], _sway[1], v), lerpf(_sway[3], _sway[2], v), u) / 2.0))
				_points.append(_turn * a.lerp(b, v).lerp(d.lerp(c, v), u))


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


## One mesh of everything built. What opens round people is a surface of its own, because its shader is the dear one.
func node(casts_shadow: bool = true) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh: ArrayMesh = ArrayMesh.new()
	m.mesh = mesh
	var opening: Array[Vector2i] = _open_spans
	var solid: Array[Vector2i] = []
	var from: int = 0
	for span: Vector2i in opening:
		if span.x > from:
			solid.append(Vector2i(from, span.x))
		from = span.y
	if _points.size() > from:
		solid.append(Vector2i(from, _points.size()))
	for part: Array in [[solid, Surfaces.solid()], [opening, citadel_material()]]:
		if (part[0] as Array).is_empty():
			continue
		_surface(mesh, part[0])
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[1])
	return m


func _surface(mesh: ArrayMesh, spans: Array[Vector2i]) -> void:
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var colors: PackedColorArray = []
	for span: Vector2i in spans:
		points.append_array(_points.slice(span.x, span.y))
		normals.append_array(_normals.slice(span.x, span.y))
		uv.append_array(_uv.slice(span.x, span.y))
		uv2.append_array(_uv2.slice(span.x, span.y))
		colors.append_array(_colors.slice(span.x, span.y))
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_TEX_UV] = uv
	all[Mesh.ARRAY_TEX_UV2] = uv2
	all[Mesh.ARRAY_COLOR] = colors
	var st: SurfaceTool = SurfaceTool.new()
	st.create_from_arrays(all)
	st.index()                      # shared corners: the lamp loop runs once for each, not once per triangle
	st.commit(mesh)


## Call before the next so many corners are added.
func _note_open(many: int) -> void:
	if not opens or many == 0:
		return
	var at: int = _points.size()
	if not _open_spans.is_empty() and _open_spans[-1].y == at:
		_open_spans[-1].y = at + many
	else:
		_open_spans.append(Vector2i(at, at + many))


# ------------------------------------------------------------------ light

func lamp(at_point: Vector3, reach: float, color: Color, strength: float, always: bool = false) -> void:
	lamps.append({"at": _turn * at_point, "reach": reach, "color": color, "strength": strength, "always": always})


## Smoke, sparks or steam from here, for what has no fire of its own to be seen.
func fire(p: Vector3, kind: String) -> CitadelKit:
	fires.append({"at": _turn * p, "kind": kind})
	return self


func torch(p: Vector3, h: float = 1.35, lit: bool = true) -> CitadelKit:
	piece("torch", p, 0.0, Vector3(1.0, h / 1.35, 1.0), {} if lit else {"flame": "coal"})
	if lit:
		lamp(p + Vector3(0, h + 0.3, 0), 4.6, Color("ff9a45"), 1.5)
		fires.append({"at": _turn * (p + Vector3(0, h + 0.3, 0)), "kind": "torch"})
	return self


## An iron bowl of fire on a stone foot.
func brazier(p: Vector3, size: float = 1.0) -> CitadelKit:
	piece("brazier", p, 0.0, Vector3.ONE * size)
	lamp(p + Vector3(0, 1.3 * size, 0), 6.0 * size, Color("ff9140"), 1.9)
	fires.append({"at": _turn * (p + Vector3(0, 1.05 * size, 0)), "kind": "brazier"})
	return self


func campfire(p: Vector3) -> CitadelKit:
	piece("campfire", p)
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

## What a facility looks like before anybody has paid for it: cleared ground, pegs and rope, and the first of what it will be made of.
func foundation(c: Vector3, w: float, d: float, seed_value: int) -> CitadelKit:
	if not ThreeTerraceCitadel.planned():                    # where there is a plan, the ground itself is bare there
		patch(Vector2(c.x, c.z), minf(w, d) * 0.52, c.y + 0.03, "fresh_earth", seed_value)
	var n: int = maxi(1, roundi(w / 2.0))
	var m: int = maxi(1, roundi(d / 2.0))
	for i: int in n:
		for s: float in [-1.0, 1.0]:
			piece("stakes", c + Vector3((i + 0.5) * w / n - w / 2.0, 0, s * d / 2.0), 0.0 if s > 0.0 else 180.0, Vector3(w / n / 2.0, 1, 1))
	for i: int in m:
		for s: float in [-1.0, 1.0]:
			piece("stakes", c + Vector3(s * w / 2.0, 0, (i + 0.5) * d / m - d / 2.0), 90.0 * s, Vector3(d / m / 2.0, 1, 1))
	piece("plinth", c + Vector3(-w * 0.18, -0.02, -d * 0.36), 0.0, Vector3(w * 0.42, 1.3, 1.6))
	piece("plinth", c + Vector3(-w * 0.36, -0.02, -d * 0.12), 90.0, Vector3(d * 0.4, 1.3, 1.6))
	piece("lumber", c + Vector3(w * 0.20, 0.03, -d * 0.16), 24.0)
	piece("block_pile", c + Vector3(-w * 0.10, 0.03, d * 0.12), -14.0)
	piece("sack", c + Vector3(w * 0.32, 0.03, d * 0.22))
	piece("bucket", c + Vector3(w * 0.22, 0.03, d * 0.28))
	return self


func sign_post(p: Vector3, _tile: String = "planks") -> CitadelKit:
	piece("notice", p)
	return self


func crate(p: Vector3, s: float, yaw: float = 0.0) -> CitadelKit:
	piece("crate", p, yaw, Vector3.ONE * s / 0.70)
	return self


func barrel(p: Vector3, s: float = 1.0, inside: String = "planks") -> CitadelKit:
	piece("barrel" if inside == "planks" else "barrel_water", p, 0.0, Vector3.ONE * s, {"water": inside})
	return self


func bed(p: Vector3, blanket: String, _frame: String = "logs", rise: float = 0.0) -> CitadelKit:
	var cloth: String = {"banner_blue": "banner_blue_plain", "banner_red": "canvas_red"}.get(blanket, blanket)
	dry = true
	piece("bed" if rise == 0.0 else "bunk", p, 0.0, Vector3.ONE, {"canvas_red": cloth})
	dry = false
	return self


func table(p: Vector3, w: float, d: float, top: String = "planks", h: float = 0.56) -> CitadelKit:
	dry = true
	piece("table", p, 0.0, Vector3(w / 1.6, (h + 0.09) / 0.73, d / 0.74), {"planks": "polished"} if top == "dark_wood" else {})
	dry = false
	return self


func bench(p: Vector3, w: float) -> CitadelKit:
	piece("bench", p, 0.0, Vector3(w / 1.6, 0.31 / 0.45, 1.0))
	return self


func autumn(p: Vector3, h: float) -> CitadelKit:
	piece("tree_a", p, fposmod(p.x * 73.0 + p.z * 31.0, 360.0), Vector3.ONE * h / 4.3, {"leaf": "leaf_gold", "leaf_deep": "leaf_gold"})
	return self


func pine(p: Vector3, h: float) -> BlockKit:
	piece("pine", p, fposmod(p.x * 73.0 + p.z * 31.0, 360.0), Vector3.ONE * h / 4.9)
	return self


func rock(p: Vector3, size: float, seed_value: int) -> BlockKit:
	piece(["rock_a", "rock_b", "rock_c"][absi(seed_value) % 3], p, fposmod(seed_value * 47.0, 360.0), Vector3.ONE * size / 0.62)
	return self


func tent(p: Vector3, w: float, d: float, h: float, tile: String) -> BlockKit:
	if h > 3.0 or tile in ["slate", "roof", "thatch", "tile", "shingle"]:
		return super.tent(p, w, d, h, tile)
	piece("tent", p, 0.0, Vector3(w / 2.6, h / 1.9, d / 2.8), {"canvas": tile})
	return self


func palisade(from: Vector3, length: float, height: float) -> BlockKit:
	var n: int = maxi(1, roundi(length / 2.0))
	for i: int in n:
		piece("palisade", from + Vector3((i + 0.5) * length / n, 0, 0), 0.0, Vector3(length / n / 2.0, height / 1.95, 1.0))
	return self


## A board from one point to another, in the plane of z and y.
func box_between(a: Vector3, b: Vector3, thick: float, broad: float, tile: String) -> CitadelKit:
	var keep: Transform3D = _turn
	var way: Vector3 = (b - a).normalized()
	_turn = keep * Transform3D(Basis(Vector3.RIGHT, way, Vector3.RIGHT.cross(way)), a)
	box(Vector3.ZERO, Vector3(thick, a.distance_to(b), broad), tile)
	_turn = keep
	return self


# ------------------------------------------------------------------ plain solids, but with the edges of a made thing

## Rounded edges that catch the light and are rubbed bare first. The underside is left out.
func box(p: Vector3, size: Vector3, side: String, top: String = "", glow: float = 0.0, ground_shade: float = 0.72) -> BlockKit:
	var small: float = minf(size.x, minf(size.y, size.z))
	if small < 0.05 or int(Quality.get_value("detail")) == 0 or Surfaces.preset(swap.get(side, side)).picture:
		return super.box(p, size, side, top, glow, ground_shade)
	var b: float = clampf(small * 0.16, 0.008, 0.05)
	var h: Vector3 = size / 2.0
	var mark: Vector2 = _mark(side)
	var lid: Vector2 = mark if top == "" or top == side else _mark(top)
	var from: Vector2 = Vector2(fposmod(p.x + p.z, 7.0), fposmod(p.z - p.x, 7.0))
	for i: int in 4:                                       # the four sides, each with the round corner to its right and the round edge above
		var n: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][i]
		var r: Vector3 = Vector3(n.z, 0, -n.x)
		var w: float = h.x if i % 2 == 0 else h.z
		var out: float = h.z if i % 2 == 0 else h.x
		var foot: Vector3 = p + n * out
		var y1: Vector3 = Vector3(0, size.y - b, 0)
		var l0: Vector3 = foot - r * (w - b)
		var r0: Vector3 = foot + r * (w - b)
		var dark: float = [1.0, 0.94, 0.9, 0.94][i]
		var next: Vector3 = p + r * w + n * (out - b)
		var lift: Vector3 = Vector3(0, b, 0)
		_net(l0, l0 + y1, r0 + y1, r0, n, n, n, n, mark, from, ground_shade, dark, 0.0, glow, size.y)
		_net(r0, r0 + y1, next + y1, next, n, n, r, r, mark, from + Vector2(w * 2.0, 0), ground_shade, dark, 1.0, glow, size.y)
		_net(l0 + y1, l0 + y1 + lift - n * b, r0 + y1 + lift - n * b, r0 + y1, n, Vector3.UP, Vector3.UP, n, lid, from, 1.0, 1.0, 1.0, glow, b)
		_net(r0 + y1, r0 + y1 + lift - n * b, r0 + y1 + lift - n * b, next + y1, n, Vector3.UP, Vector3.UP, r, lid, from, 1.0, 1.0, 1.0, glow, b)
	var y: float = p.y + size.y
	var u: Vector3 = Vector3.UP
	_net(Vector3(p.x - h.x + b, y, p.z + h.z - b), Vector3(p.x - h.x + b, y, p.z - h.z + b), Vector3(p.x + h.x - b, y, p.z - h.z + b), Vector3(p.x + h.x - b, y, p.z + h.z - b), u, u, u, u, lid, from, 1.0, 1.0, 0.0, glow, size.z)
	return self


## Round things are round: the light runs over them, unless they are cut like crystal.
func drum(p: Vector3, bottom_r: float, top_r: float, height: float, side: String, top: String = "", sides: int = 8, glow: float = 0.0) -> BlockKit:
	if sides < 5 or side.begins_with("crystal") or Surfaces.preset(swap.get(side, side)).picture:
		return super.drum(p, bottom_r, top_r, height, side, top, sides, glow)
	var most: float = maxf(bottom_r, top_r)
	var n: int = maxi(sides, clampi(roundi(8.0 + most * 5.0), 8, 28))
	var mark: Vector2 = _mark(side)
	var lid: Vector2 = mark if top == "" or top == side else _mark(top)
	var lift: Vector3 = Vector3(0, height, 0)
	var rise: float = (bottom_r - top_r) / maxf(height, 0.01)
	for i: int in n:
		var a: float = TAU * i / n
		var b: float = TAU * (i + 1) / n
		var d: Vector3 = Vector3(sin(a), 0, cos(a))
		var e: Vector3 = Vector3(sin(b), 0, cos(b))
		var nd: Vector3 = (d + Vector3(0, rise, 0)).normalized()
		var ne: Vector3 = (e + Vector3(0, rise, 0)).normalized()
		if height > 0.03:
			_net(p + d * bottom_r, p + lift + d * top_r, p + lift + e * top_r, p + e * bottom_r, nd, nd, ne, ne, mark, Vector2(a * most, 0), 0.72, 1.0, 0.0, glow, height)
		if top_r > 0.01:
			_net(p + lift, p + lift + e * top_r, p + lift + d * top_r, p + lift, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, lid, Vector2(p.x, p.z), 1.0, 1.0, 0.0, glow, 0.0)
	return self


## Four corners (clockwise from below left), a normal for each, one mark for all. Split as finely as the lamps need it.
func _net(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, mark: Vector2, from: Vector2, low: float, high: float, worn: float, glow: float, tall: float) -> void:
	var nu: int = 1
	var nv: int = 1
	var wide: float = maxf(a.distance_to(d), b.distance_to(c))
	if fine > 0.0:
		nu = clampi(ceili(wide / fine), 1, 40)
		nv = clampi(ceili(maxf(a.distance_to(b), d.distance_to(c)) / fine), 1, 40)
	var flat: bool = na.y > 0.99 and nc.y > 0.99
	for i: int in nu:
		for j: int in nv:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var u: float = float(i + k.x) / nu
				var v: float = float(j + k.y) / nv
				var at_point: Vector3 = a.lerp(b, v).lerp(d.lerp(c, v), u)
				_points.append(_turn * at_point)
				_normals.append((_turn.basis * na.lerp(nb, v).lerp(nd.lerp(nc, v), u)).normalized())
				_uv.append(Vector2(at_point.x, at_point.z) if flat else from + Vector2(u * wide, tall * (1.0 - v)))
				_uv2.append(mark)
				_colors.append(Color(lerpf(low, high, v), worn, glow, 0.0))


## Water that runs along z (and down, where from is higher than to). u is across, v along the stream.
func stream(from: Vector3, to: Vector3, width: float) -> CitadelKit:
	var side: Vector3 = Vector3(to.z - from.z, 0, from.x - to.x).normalized() * width / 2.0
	if side.length() < 0.01:
		side = Vector3(width / 2.0, 0, 0)
	var l: float = from.distance_to(to)
	quad(to + side, from + side, from - side, to - side, "water", [Vector2(0, l), Vector2.ZERO, Vector2(width, 0), Vector2(width, l)], 1.0, 1.0, 0.05)
	return self
