class_name Planter extends ArenaKit
## A kit for what grows: every tree, bush and stone of a kind is one mesh that stands in many places. A wood of two hundred
## trees is then as many meshes as there are kinds, and costs the memory of one of each.

static var _meshes: Dictionary = {}

var stands: Dictionary = {}              # piece -> where, Array[Transform3D]


func piece(name: String, p: Vector3 = Vector3.ZERO, yaw: float = 0.0, big: Vector3 = Vector3.ONE, dye: Dictionary = {}) -> CitadelKit:
	if not dye.is_empty():
		return super(name, p, yaw, big, dye)
	if not stands.has(name):
		stands[name] = [] as Array[Transform3D]
	(stands[name] as Array[Transform3D]).append(_turn * Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(big), p))
	return self


func nodes() -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	for name: String in stands:
		if not _meshes.has(name):
			var kit: ArenaKit = ArenaKit.new()
			kit.piece(name)
			var of: MeshInstance3D = kit.node()
			_meshes[name] = of.mesh
			of.free()
		var at: Array[Transform3D] = stands[name]
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _meshes[name]
		many.instance_count = at.size()
		for i: int in at.size():
			many.set_instance_transform(i, at[i])
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = many
		out.append(node)
	return out
