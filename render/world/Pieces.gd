class_name Pieces extends RefCounted
## The modelled pieces as plain arrays, ready to be copied into a kit: assets/world/pieces.glb, made in Blender by
## tools/world/pieces.py, and carved.glb, made without it by tools/world/carve.py.
## There are two sets of the same names; the plain one has a third of the corners and is for "low" and "medium".

static var _all: Dictionary = {}        # name -> [{surface, points, normals, uv, colors}]

static var _plain: bool = false


static func _read() -> void:
	var plain: bool = int(Quality.get_value("detail")) == 0
	if not _all.is_empty() and plain == _plain:
		return
	_plain = plain
	_all.clear()
	for file: String in ["pieces", "carved"]:
		_take("res://assets/world/%s%s.glb" % [file, "_plain" if plain else ""])


static func _take(path: String) -> void:
	var root: Node = (load(path) as PackedScene).instantiate()
	for m: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (m as MeshInstance3D).mesh
		var parts: Array[Dictionary] = []
		for i: int in mesh.get_surface_count():
			var st: SurfaceTool = SurfaceTool.new()
			st.create_from(mesh, i)
			st.deindex()
			var a: Array = st.commit_to_arrays()
			parts.append({"surface": mesh.surface_get_material(i).resource_name, "points": a[Mesh.ARRAY_VERTEX], "normals": a[Mesh.ARRAY_NORMAL], "uv": a[Mesh.ARRAY_TEX_UV], "colors": a[Mesh.ARRAY_COLOR]})
		_all[str(m.name)] = parts
	root.free()


static func has(name: String) -> bool:
	_read()
	return _all.has(name)


static func names() -> Array:
	_read()
	return _all.keys()


static func parts(name: String) -> Array[Dictionary]:
	_read()
	assert(_all.has(name), "no piece " + name)
	return _all[name]
