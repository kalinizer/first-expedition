class_name Solid extends RefCounted
## What a camera must not stand in and cannot look through: every triangle the arena is built of, asked directly. So it
## holds for any map, also for ones that are drawn later. Grass, mist and water do not count.

const THROUGH: Array[String] = ["mist", "arena_water", "arena_gust", "fx", "ground_mark"]
const ROUND: int = 10
const NEAR: float = 18.0                 # metres round what is filmed in which single trees and rocks count

var _parts: Array[Array] = []            # [TriangleMesh, into the mesh, box in the world]
var _known: Dictionary = {}              # node -> true
var _always: int = 0                     # how many of the parts are buildings and ground, before the trees that stand near
var _shapes: Dictionary = {}             # mesh of a tree or rock -> TriangleMesh


## Takes in whatever has been built since the last time, and the trees and rocks round this place.
func look_at(host: Node3D, at: Vector3 = Vector3.ZERO) -> void:
	_parts.resize(_always)
	for n: Node in host.get_children():
		var m: MeshInstance3D = n as MeshInstance3D
		if m == null or m.mesh == null or _known.has(m.get_instance_id()):
			continue
		var skin: ShaderMaterial = (m.material_override if m.material_override != null else m.mesh.surface_get_material(0) if m.mesh.get_surface_count() > 0 else null) as ShaderMaterial
		if skin != null and skin.shader != null and THROUGH.has(skin.shader.resource_path.get_file().get_basename()):
			continue
		var t: TriangleMesh = m.mesh.generate_triangle_mesh()
		_known[m.get_instance_id()] = true
		if t != null:
			_parts.append([t, m.global_transform.affine_inverse(), m.global_transform * m.get_aabb()])
	_always = _parts.size()
	for n: Node in host.find_children("*", "MultiMeshInstance3D", true, false):
		var many: MultiMeshInstance3D = n as MultiMeshInstance3D
		var skin: ShaderMaterial = many.material_override as ShaderMaterial
		if many.multimesh == null or many.multimesh.mesh == null or skin == null or skin.shader.resource_path.get_file() == "doodads.gdshader":      # grass has its look on the mesh
			continue
		var of: Mesh = many.multimesh.mesh
		for i: int in many.multimesh.instance_count:
			var stands: Transform3D = many.global_transform * many.multimesh.get_instance_transform(i)
			if is_zero_approx(stands.basis.determinant()):
				continue
			var box: AABB = stands * of.get_aabb()
			if box.size.y < 0.8 or not box.grow(NEAR).has_point(at):        # one looks over grass
				continue
			if not _shapes.has(of):
				_shapes[of] = of.generate_triangle_mesh()
			if _shapes[of] != null:
				_parts.append([_shapes[of], stands.affine_inverse(), box])


## How far one gets from a to b before something is in the way. The whole length when nothing is.
func reach(a: Vector3, b: Vector3) -> float:
	var best: float = a.distance_to(b)
	for p: Array in _parts:
		if not (p[2] as AABB).grow(0.05).intersects_segment(a, b):
			continue
		var into: Transform3D = p[1]
		var hit: Dictionary = (p[0] as TriangleMesh).intersect_segment(into * a, into * b)
		if not hit.is_empty():
			best = minf(best, a.distance_to(into.affine_inverse() * (hit["position"] as Vector3)))
	return best


func clear(a: Vector3, b: Vector3) -> bool:
	return reach(a, b) >= a.distance_to(b) - 0.02


## Whether there is this much air on every side of a point.
func room(at: Vector3, wide: float) -> bool:
	for i: int in ROUND:
		var a: float = TAU * i / ROUND
		if not clear(at, at + Vector3(cos(a), 0.35 * (1.0 if i % 2 == 0 else -1.0), sin(a)).normalized() * wide):
			return false
	return clear(at, at + Vector3.DOWN * wide) and clear(at, at + Vector3.UP * wide)
