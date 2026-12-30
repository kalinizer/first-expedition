class_name GroundMesh extends RefCounted
## The floor of a ward as one net of points that know how near they are to a way, a wall and the edge.

const ROUND: int = 144
const RINGS: int = 30

## The points of the floor laid last and what was found out about each, for whatever grows on it.
static var laid: PackedVector3Array = []
static var known: PackedColorArray = []


## edge: the outline, first corner repeated at the end. roads: pairs of points. walls: four corners each. kinds: presets of floor, way, green, earth.
static func build(edge: PackedVector2Array, middle: Vector2, y: float, roads: Array, walls: Array, kinds: Array[String], ruin: float, seed_value: int) -> MeshInstance3D:
	var points: PackedVector3Array = []
	var colors: PackedColorArray = []
	var normals: PackedVector3Array = []
	var index: PackedInt32Array = []
	var rng: DeterministicStream = DeterministicStream.new(seed_value)
	var greens: Array[Vector3] = []                        # where the green has come in from the edge
	for i: int in 7:
		var on: Vector2 = edge[rng.range_i(0, edge.size() - 1)]
		greens.append(Vector3(on.x, on.y, 0.0).lerp(Vector3(middle.x, middle.y, 0.0), rng.range_f(0.05, 0.45)) + Vector3(0, 0, rng.range_f(1.6, 4.0)))
	var n: int = edge.size() - 1
	for r: int in RINGS + 1:
		for a: int in ROUND:
			var f: float = float(a) * n / ROUND
			var rim: Vector2 = edge[int(f)].lerp(edge[int(f) + 1], fposmod(f, 1.0))
			var k: float = sqrt(float(r) / RINGS) if r < RINGS else 1.0
			k = lerpf(k, float(r) / RINGS, 0.6)
			var p: Vector2 = middle.lerp(rim, k)
			var way: float = 9.0
			for road: PackedVector2Array in roads:
				way = minf(way, Geometry2D.get_closest_point_to_segment(p, road[0], road[1]).distance_to(p))
			var wall: float = 9.0
			for q: PackedVector2Array in walls:
				wall = minf(wall, HomePlan._apart(q, p))
			var green: float = smoothstep(3.4, 0.3, p.distance_to(rim)) * 0.95
			for g: Vector3 in greens:
				green = maxf(green, smoothstep(g.z, g.z * 0.35, p.distance_to(Vector2(g.x, g.y))) * 0.9)
			points.append(Vector3(p.x, y, p.y))
			normals.append(Vector3.UP)
			colors.append(Color(smoothstep(1.75, 0.55, way), green * smoothstep(0.5, 1.8, wall), smoothstep(1.3, 0.1, wall) * 0.85, lerpf(0.74, 1.0, smoothstep(0.0, 0.9, wall))))
	for r: int in RINGS:
		for a: int in ROUND:
			var b: int = (a + 1) % ROUND
			var i: int = r * ROUND
			index.append_array(PackedInt32Array([i + a, i + ROUND + a, i + ROUND + b, i + a, i + ROUND + b, i + b]))
	laid = points
	known = colors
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
	skin.set_shader_parameter("kinds", Vector4i(Surfaces.id(kinds[0]), Surfaces.id(kinds[1]), Surfaces.id(kinds[2]), Surfaces.id(kinds[3])))
	skin.set_shader_parameter("ruin", ruin)
	m.material_override = skin
	WorldSkin.follow(skin)
	return m
