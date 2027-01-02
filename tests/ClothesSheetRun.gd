extends RefCounted
## The work of ClothesSheet.gd, apart because the autoloads are not there yet when that file is read.
var near: float = maxf(1.0, float(OS.get_environment("NEAR")))          # NEAR=2.5 to look closer
var CELL: Vector2i = Vector2i(330, 400) * near
var PPM: float = 165.0 * near
const MOMENTS: int = 40          # cloth needs some moments to hang


func run(tree: SceneTree, args: PackedStringArray) -> void:
	var cut: int = args.find("--")
	var who: PackedStringArray = args.slice(1, cut)
	var poses: PackedStringArray = args.slice(cut + 1)
	var port: SubViewport = SubViewport.new()
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port.msaa_3d = Viewport.MSAA_4X
	port.size = Vector2i(CELL.x * poses.size(), CELL.y * who.size())
	tree.root.add_child(port)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.rotation.x = -deg_to_rad(12.0)
	eye.size = port.size.y / PPM
	eye.far = 300.0
	port.add_child(eye)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b4bac4")
	port.add_child(env)
	var show: LiveFigures = LiveFigures.new()
	show.patient = false
	port.add_child(show)
	var up: Vector3 = Vector3.UP / cos(eye.rotation.x)
	eye.position = eye.basis.y * 1.0 + eye.basis.z * 60.0
	for i: int in MOMENTS:
		show.begin()
		for row: int in who.size():
			var said: PackedStringArray = who[row].split("=")
			var k: LiveFigures.Kind = LiveFigures._kind(said[0])
			if i == 0 and OS.get_environment("EXTRA") != "" and not said[0].begins_with("star"):
				_lend(k, OS.get_environment("EXTRA"))
			var layers: Array[String] = []
			layers.assign(said[1].split("+"))
			var opts: Dictionary = {}
			if said[0].begins_with("star"):
				layers.append(said[0])
				var look: PackedByteArray = StarLook.plain()
				StarLook.put(look, "body", int(said[0] == "star_her"))
				for kv: String in (said[2] if said.size() > 2 else "").split(",", false):
					StarLook.put(look, kv.get_slice(":", 0), int(kv.get_slice(":", 1)))
				opts["cut"] = ";;0!" + StarLook.text(look)
			for n: int in poses.size():
				var p: PackedStringArray = poses[n].split(":")
				var span: Array = k.spans[p[0]]
				var loop: bool = bool(span[2])
				var t: float = 0.3 + i / 60.0 if loop else maxf(0.001, float(span[1]) * (float(p[2]) if p.size() > 2 else 0.5) * 0.999 - (MOMENTS - 1 - i) / 60.0)
				var turn: float = deg_to_rad(float(p[1]) if p.size() > 1 else 20.0)
				var at: Vector3 = Vector3((n - (poses.size() - 1) * 0.5) * CELL.x / PPM, 0, 0) - up * ((row - (who.size() - 1) * 0.5) * CELL.y / PPM)
				show.add([row, n], layers, 3, at, p[0], t, Vector2(sin(turn), cos(turn)), 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0, opts)
		show.finish(1.0 / 60.0)
		await tree.process_frame
	await RenderingServer.frame_post_draw
	port.get_texture().get_image().save_png(args[0])


static func _lend(k: LiveFigures.Kind, file: String) -> void:
	var doc: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	if doc.append_from_file(file, state) != OK:
		push_error("no such file: " + file)
		return
	var one: Node = doc.generate_scene(state)
	var frame: Skeleton3D = one.find_children("*", "Skeleton3D", true, false)[0]
	for m: Node in one.find_children("*", "MeshInstance3D", true, false):
		if k.pieces.has(String(m.name)):
			continue
		var mesh: Mesh = (m as MeshInstance3D).mesh
		var a: Array = mesh.surface_get_arrays(0)
		var skin: Skin = (m as MeshInstance3D).skin
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var to: Dictionary = {}
		for i: int in skin.get_bind_count():
			var bone: StringName = skin.get_bind_name(i) if skin.get_bind_name(i) != &"" else StringName(frame.get_bone_name(skin.get_bind_bone(i)))
			for j: int in k.skin.get_bind_count():
				if k.skin.get_bind_name(j) == bone:
					to[i] = j
		for i: int in bones.size():
			bones[i] = to[bones[i]]
		var keep: Array = []
		keep.resize(Mesh.ARRAY_MAX)
		for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
			keep[what] = a[what]
		keep[Mesh.ARRAY_BONES] = bones
		var flat: PackedVector2Array = []
		var deep: PackedVector2Array = []
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
			flat.append(Vector2(v.x, v.y))
			deep.append(Vector2(v.z, 0.0))
		keep[Mesh.ARRAY_TEX_UV] = flat
		keep[Mesh.ARRAY_TEX_UV2] = deep
		k.pieces[String(m.name)] = keep
		print(m.name, ": ", (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, " triangles")
	one.free()
