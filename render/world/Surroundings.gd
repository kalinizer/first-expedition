class_name Surroundings extends RefCounted
## The land a home lies in: shores and hills round the wards, mountains behind them, woods on both, and water, cloud or fire in
## the low parts. All of it follows from the account's own world: what fills it is home_ground.json's "below", what grows is its land.
## The camera always looks down, so there is no horizon to paint. What closes the view is land that rises at the back into the haze.

const CELLS: Vector2i = Vector2i(136, 108)
const SIZE: Vector2 = Vector2(420, 330)

static var _box: Rect2
static var _heights: PackedFloat32Array = []
static var _level: float
static var _row: Dictionary
static var _rounds: Array[Vector3] = []               # x, z, radius of the wards, a little wide
static var _won: Array[Vector3] = []                  # the same for land that was won: low under it, and nothing else moves
static var _hills: FastNoiseLite
static var _ridges: FastNoiseLite


static func _prepare() -> void:
	_row = Land.below()
	_level = float(_row["level"])
	_rounds.clear()
	var middle: Vector2 = Vector2.ZERO
	for t: int in 3:
		var g: Vector3 = ThreeTerraceCitadel.SEED_RING[t]
		middle += Vector2(g.x, g.y) / 3.0
		_rounds.append(Vector3(g.x, g.y, g.z + 2.0))
	_won.clear()
	for l: Dictionary in ThreeTerraceCitadel.land:
		if l["done"]:
			var out: Vector2 = ThreeTerraceCitadel.OUTLINE[0][l["way"]]
			var way: Vector2 = (out - Vector2(_rounds[0].x, _rounds[0].y)).normalized()
			_won.append(Vector3(out.x - way.x * 6.0, out.y - way.y * 6.0, 11.0))
	_box = Rect2(middle - Vector2(SIZE.x / 2.0, SIZE.y * 0.66), SIZE)
	var seed_value: int = int(ThreeTerraceCitadel.variant.get("scatter", 7))
	_hills = FastNoiseLite.new()
	_hills.seed = seed_value % 100000
	_hills.frequency = 0.021
	_hills.fractal_octaves = 4
	_ridges = FastNoiseLite.new()
	_ridges.seed = seed_value % 100000 + 7
	_ridges.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.frequency = 0.011
	_ridges.fractal_octaves = 4


## How high the land is here. Under the wards it is low, in front of them it stays low, behind them it climbs.
static func height(p: Vector2) -> float:
	var off: float = INF
	var behind: float = INF
	var front: float = -INF
	for g: Vector3 in _rounds:
		off = minf(off, p.distance_to(Vector2(g.x, g.y)) - g.z)
		behind = minf(behind, g.y - g.z)
		front = maxf(front, g.y + g.z)
	for g: Vector3 in _won:
		off = minf(off, p.distance_to(Vector2(g.x, g.y)) - g.z)
	var n: float = _hills.get_noise_2d(p.x, p.y)
	var open: float = 1.0 - 0.75 * smoothstep(-25.0, 25.0, p.y - front + 18.0)
	var liquid: bool = int(_row["fill"]) >= 0
	var land: float = smoothstep(3.0, 30.0, off + n * 30.0) * open
	var h: float = _level + (-2.6 if liquid else -0.4) + land * float(_row["rise"]) * (0.9 + 1.3 * n)
	var back: float = smoothstep(4.0, 52.0, behind - p.y)
	var side: float = smoothstep(58.0, 110.0, absf(p.x - _box.get_center().x)) * smoothstep(60.0, -60.0, p.y - front) * 0.6
	var peak: float = maxf(back, side)
	h += peak * float(_row["ridge"]) * (0.35 + 0.75 * maxf(0.0, _ridges.get_noise_2d(p.x, p.y) + 0.25))
	return h


## The same out of the net that was built, which is a good deal quicker.
static func lies(p: Vector2) -> float:
	var q: Vector2 = ((p - _box.position) / _box.size * Vector2(CELLS)).clamp(Vector2.ZERO, Vector2(CELLS) - Vector2(0.01, 0.01))
	var i: int = int(q.y) * (CELLS.x + 1) + int(q.x)
	var f: Vector2 = Vector2(fposmod(q.x, 1.0), fposmod(q.y, 1.0))
	return lerpf(lerpf(_heights[i], _heights[i + 1], f.x), lerpf(_heights[i + CELLS.x + 1], _heights[i + CELLS.x + 2], f.x), f.y)


## For whoever builds before the land does. Afterwards foot(), steep() and dry() know it.
static func survey() -> void:
	_prepare()


## The lowest ground within a few metres, so that nothing hangs in the air on its downhill side.
static func foot(p: Vector2, wide: float) -> float:
	if float(_row["rise"]) <= 0.0:
		return -INF
	return minf(minf(height(p + Vector2(wide, 0)), height(p - Vector2(wide, 0))), minf(height(p + Vector2(0, wide)), height(p - Vector2(0, wide))))


## How much the ground rises from one side of a thing to the other.
static func steep(p: Vector2, wide: float) -> float:
	return maxf(absf(height(p + Vector2(wide, 0)) - height(p - Vector2(wide, 0))), absf(height(p + Vector2(0, wide)) - height(p - Vector2(0, wide))))


## Whether there is land here, and not water, cloud or nothing.
static func dry(p: Vector2) -> bool:
	return float(_row["rise"]) > 0.0 and (int(_row["fill"]) < 0 or height(p) > _level)


## Builds all of it under host, and gives back the material of what fills the low parts, which set_hour() colours.
static func build(host: Node3D) -> ShaderMaterial:
	_prepare()
	var heights: PackedFloat32Array = []
	var w: int = CELLS.x + 1
	var d: int = CELLS.y + 1
	heights.resize(w * d)
	for z: int in d:
		for x: int in w:
			heights[z * w + x] = height(_box.position + _box.size * Vector2(float(x) / CELLS.x, float(z) / CELLS.y))
	_heights = heights
	if float(_row["rise"]) > 0.0:
		_land(host, heights)
		_woods(host)
	var fill: ShaderMaterial = ShaderMaterial.new()
	fill.shader = preload("res://render/shaders/world_below.gdshader")
	fill.set_shader_parameter("noise", load("res://assets/noise.png"))
	if int(_row["fill"]) < 0:
		return fill
	var depth: PackedFloat32Array = []
	depth.resize(heights.size())
	for i: int in heights.size():
		depth[i] = _level - heights[i]
	fill.set_shader_parameter("mode", int(_row["fill"]))
	fill.set_shader_parameter("depths", ImageTexture.create_from_image(Image.create_from_data(w, d, false, Image.FORMAT_RF, depth.to_byte_array())))
	fill.set_shader_parameter("box", Vector4(_box.position.x, _box.position.y, _box.size.x, _box.size.y))
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(900, 760)
	plane.material = fill
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = plane
	m.position = Vector3(0, _level, -100)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(m)
	return fill


static func _land(host: Node3D, heights: PackedFloat32Array) -> void:
	var w: int = CELLS.x + 1
	var d: int = CELLS.y + 1
	var step: Vector2 = _box.size / Vector2(CELLS)
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var colors: PackedColorArray = []
	var index: PackedInt32Array = []
	var rise: float = float(_row["rise"])
	for z: int in d:
		for x: int in w:
			var h: float = heights[z * w + x]
			var dx: float = heights[z * w + mini(x + 1, w - 1)] - heights[z * w + maxi(x - 1, 0)]
			var dz: float = heights[mini(z + 1, d - 1) * w + x] - heights[maxi(z - 1, 0) * w + x]
			var n: Vector3 = Vector3(-dx / (2.0 * step.x), 1.0, -dz / (2.0 * step.y)).normalized()
			var p: Vector2 = _box.position + Vector2(x, z) * step
			points.append(Vector3(p.x, h, p.y))
			normals.append(n)
			var steep: float = smoothstep(0.90, 0.72, n.y)
			var shore: float = smoothstep(_level + 1.3, _level + 0.2, h)
			var wild: float = smoothstep(-0.05, 0.3, _hills.get_noise_2d(p.x * 1.7 + 90.0, p.y * 1.7)) * (1.0 - steep)
			colors.append(Color(steep, wild, shore * (1.0 - steep), clampf(0.7 + 0.3 * (h - _level) / rise, 0.6, 1.0)))
	for z: int in CELLS.y:
		for x: int in CELLS.x:
			var i: int = z * w + x
			index.append_array(PackedInt32Array([i, i + 1, i + w, i + 1, i + w + 1, i + w]))
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_NORMAL] = normals
	all[Mesh.ARRAY_COLOR] = colors
	all[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	var m: MeshInstance3D = MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skin: ShaderMaterial = Surfaces.dressed(preload("res://render/shaders/world_ground.gdshader"))
	var land: Dictionary = Land.row()
	var ground: String = _row["ground"] if _row["ground"] != "" else land["green"]
	var dry: bool = ground == "snow" and land["earth"] in ["sand", "gravel"]       # drifts are sand where the land is dry
	ground = "sand" if dry else ground
	skin.set_shader_parameter("kinds", Vector4i(Surfaces.id(ground), Surfaces.id(land["rock"]), Surfaces.id("forest" if ground not in ["snow", "sand", "cracked", "cobble"] else ground), Surfaces.id("sand" if dry else _row["shore"])))
	skin.set_shader_parameter("puddles", -1.0)
	skin.set_shader_parameter("zoom", 0.42)
	m.material_override = skin
	WorldSkin.follow(skin)
	host.add_child(m)


## Woods in stands, thickest on gentle slopes, none on the shore or close under the wards; or the roofs of a town.
static func _woods(host: Node3D) -> void:
	var rng: DeterministicStream = DeterministicStream.new(int(ThreeTerraceCitadel.variant.get("scatter", 7)) + 91)
	var trees: Array[Transform3D] = []
	var roofs: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var town: float = float(_row.get("town", 0.0))
	for i: int in 9500:
		var p: Vector2 = _box.position + _box.size * Vector2(rng.randf01(), rng.randf01())
		var turn: float = rng.range_f(0, TAU)
		var big: float = rng.range_f(1.15, 2.1)
		var keep: float = rng.randf01()
		var h: float = lies(p)
		if h < _level + (0.9 if int(_row["fill"]) >= 0 else -9.0) or SceneryBuilder._off(p) < 7.0:
			continue
		if town > 0.0 and i % 4 == 0:
			roofs.append(Transform3D(Basis(Vector3.UP, roundf(turn / (PI / 2.0)) * PI / 2.0 + _hills.get_noise_2d(p.x * 0.3, p.y * 0.3)).scaled(Vector3.ONE * big * 0.7), Vector3(p.x, h - 0.1, p.y)))
			continue
		var stand: float = smoothstep(-0.12, 0.22, _hills.get_noise_2d(p.x * 1.7 + 90.0, p.y * 1.7))
		var slope: float = absf(lies(p + Vector2(2.0, 0)) - h) + absf(lies(p + Vector2(0, 2.0)) - h)
		if i % 23 == 0 or slope > 3.4 and i % 2 == 0:             # crags where it is steep, and here and there for no reason
			var s: float = big * rng.range_f(0.35, 0.75) * (0.55 if SceneryBuilder._in_front(p, 0.0) else 1.0) * (1.5 if slope > 3.4 else 0.8)
			rocks.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(s * 1.2, s * rng.range_f(0.5, 1.0), s * 1.2)), Vector3(p.x, h - 0.5, p.y)))
			continue
		if keep > (0.10 + 0.9 * stand) * float(_row["trees"]) or slope > 3.4:
			continue
		trees.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(big, big * rng.range_f(0.85, 1.25), big)), Vector3(p.x, h - 0.15, p.y)))
	if not _won.is_empty():
		var clear: Callable = func(w: Transform3D) -> bool: return not ThreeTerraceCitadel.on_land(Vector2(w.origin.x, w.origin.z), 5.0)
		trees = trees.filter(clear)
		rocks = rocks.filter(clear)
		roofs = roofs.filter(clear)
	var land: Dictionary = Land.row()
	var kind: String = "pine_far" if _row["ground"] == "snow" and land["tree"] == "tree_far" else land["tree"]
	Undergrowth.many(host, kind, trees, {"leaf": "leaf_gold"} if land["blade"] == "leaf_gold" else {}, rng, true)
	Undergrowth.many(host, "crag_a", rocks, {"cliff": land["rock"]}, rng, true)
	Undergrowth.many(host, "house_far", roofs, {}, rng, true)
