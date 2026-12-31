extends SceneTree
## Pictures of weapons and armour for the interface, taken from the models that people carry: assets/icons_gear.png and .json.
##   godot --path . --resolution 320x200 --script res://tools/dev/WeaponIcons.gd        (needs a window, or xvfb-run)

const TILE: int = 96
const WANTED: Dictionary = {"sword": ["main_sword"], "spear": ["main_spear"], "axe": ["main_axe"], "bow": ["main_bow"], "staff": ["main_staff"], "shield": ["off_round"], "dagger": ["main_knife"],
	"armour": ["gear_5"], "twin": ["main_sabre", "off_sabre"], "crossbow": ["main_crossbow"], "wand": ["main_wand"], "satchel": ["satchel"], "bulwark": ["off_tower"],
	"banner": ["main_standard"], "hammer": ["main_hammer"], "fists": ["wraps_r", "wraps_l"]}
const PART: Dictionary = {"spear": 0.44, "staff": 0.46, "banner": 0.50}      # of a long pole only the business end is shown


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var room: SubViewport = SubViewport.new()
	room.size = Vector2i(TILE, TILE)
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_8X
	room.scaling_3d_scale = 2.0
	root.add_child(room)
	var people: LiveFigures = LiveFigures.new()
	room.add_child(people)
	people.stand_straight()
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.position = Vector3(0, 0, 10)
	eye.environment = Environment.new()
	eye.environment.background_mode = Environment.BG_COLOR
	eye.environment.background_color = Color(0, 0, 0, 0)
	eye.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	eye.environment.ambient_light_color = Color.WHITE
	eye.environment.ambient_light_energy = 0.8
	room.add_child(eye)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -38, 0)
	room.add_child(sun)
	var thing: MeshInstance3D = MeshInstance3D.new()
	room.add_child(thing)
	thing.material_override = people._looks[0]
	thing.set_instance_shader_parameter("row", float(Palettes.hero_row({"skin": 1, "hair": 2, "cloth": 1, "trim": 0, "body": "body_tunic"})))
	var k: LiveFigures.Kind = LiveFigures._kind("man")
	var sheet: Image = Image.create(TILE * WANTED.size(), TILE, false, Image.FORMAT_RGBA8)
	var index: Dictionary = {}
	for id: String in WANTED:
		var mesh: ArrayMesh = ArrayMesh.new()
		var pieces: Array = WANTED[id]
		for i: int in pieces.size():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _laid(k, pieces[i], id, i))
		thing.mesh = mesh
		var box: AABB = mesh.get_aabb()
		thing.position = -box.get_center()
		eye.size = maxf(box.size.x, box.size.y) * 1.06
		for n: int in 3:
			room.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
		var shot: Image = room.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		for y: int in TILE:                      # what is half there is not half dark
			for x: int in TILE:
				var c: Color = shot.get_pixel(x, y)
				if c.a > 0.01:
					shot.set_pixel(x, y, Color(minf(1.0, c.r / c.a), minf(1.0, c.g / c.a), minf(1.0, c.b / c.a), c.a))
		shot.fix_alpha_edges()
		sheet.blit_rect(shot, Rect2i(0, 0, TILE, TILE), Vector2i(index.size() * TILE, 0))
		index[id] = index.size()
	sheet.save_png("res://assets/icons_gear.png")
	var f: FileAccess = FileAccess.open("res://assets/icons_gear.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index))
	quit()


## The corners of a piece, turned so that its flat side is seen and its point is up and to the right.
func _laid(k: LiveFigures.Kind, piece: String, id: String, nth: int) -> Array:
	var a: Array = (k.pieces[piece] as Array).duplicate()
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if id in ["armour", "satchel"]:                # as it is worn
		var turn: Basis = Basis(Vector3.UP, deg_to_rad(-24.0 if id == "armour" else -70.0))
		var kept: PackedInt32Array = []            # without what goes on the arms, and without the strap
		var all: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i: int in range(0, all.size(), 3):
			var c: Vector3 = (at[all[i]] + at[all[i + 1]] + at[all[i + 2]]) / 3.0
			if absf(c.x) < 0.30 and c.y > 1.08 if id == "armour" else c.y < 1.02:
				kept.append_array([all[i], all[i + 1], all[i + 2]])
		a[Mesh.ARRAY_INDEX] = kept
		return _turned(a, turn)
	var mid: Vector3 = Vector3.ZERO
	for v: Vector3 in at:
		mid += v / at.size()
	var axes: Array[Vector3] = []
	for n: int in 2:                               # its longest way, and then the longest across that
		var d: Vector3 = Vector3(0.3, 0.7, 0.5).normalized()
		for _i: int in 60:
			var sum: Vector3 = Vector3.ZERO
			for j: int in range(0, at.size(), 3):
				var q: Vector3 = at[j] - mid
				for b: Vector3 in axes:
					q -= b * q.dot(b)
				sum += q * q.dot(d)
			d = sum.normalized()
		axes.append(d)
	var one: Node = load(LiveFigures.MODELS + "man.glb").instantiate()
	var bones: Skeleton3D = one.find_children("*", "Skeleton3D", true, false)[0]
	var hand: Vector3 = bones.get_bone_global_rest(bones.find_bone("hand_l" if piece == "off_sabre" or piece == "main_bow" else "hand_r")).origin
	one.free()
	if not piece.begins_with("off_") or piece == "off_sabre":
		if (mid - hand).dot(axes[0]) < 0.0:
			axes[0] = -axes[0]
	elif axes[0].y < 0.0:
		axes[0] = -axes[0]
	var out: Vector3 = axes[1].cross(axes[0]).normalized()
	if piece.begins_with("off_") and piece != "off_sabre" and out.z < 0.0:
		axes[1] = -axes[1]
		out = -out
	var flat: Basis = Basis(axes[1], axes[0], out).inverse()
	var tilt: float = {"shield": 0.0, "bulwark": 8.0, "twin": 40.0 if nth == 0 else -40.0, "fists": 24.0 if nth == 0 else -24.0}.get(id, -45.0)
	flat = Basis(Vector3.BACK, deg_to_rad(tilt)) * flat
	if id in ["shield", "bulwark"]:
		flat = Basis(Vector3.UP, 0.45) * flat
	if PART.has(id):                               # only the end that matters
		var far: float = -INF
		var near: float = INF
		for v: Vector3 in at:
			far = maxf(far, v.dot(axes[0]))
			near = minf(near, v.dot(axes[0]))
		var from: float = lerpf(far, near, PART[id])
		var keep: PackedInt32Array = []
		var was: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var moved: PackedVector3Array = at.duplicate()
		for i: int in moved.size():
			var low: float = from - moved[i].dot(axes[0])
			if low > 0.0:
				moved[i] += axes[0] * low
		for i: int in range(0, was.size(), 3):
			if maxf(at[was[i]].dot(axes[0]), maxf(at[was[i + 1]].dot(axes[0]), at[was[i + 2]].dot(axes[0]))) > from:
				keep.append_array([was[i], was[i + 1], was[i + 2]])
		a[Mesh.ARRAY_VERTEX] = moved
		a[Mesh.ARRAY_INDEX] = keep
	var done: Array = _turned(a, flat)
	if id == "fists":                              # beside each other
		var v: PackedVector3Array = done[Mesh.ARRAY_VERTEX]
		for i: int in v.size():
			v[i] += Vector3(0.075 if nth == 0 else -0.075, 0, 0) - flat * mid
		done[Mesh.ARRAY_VERTEX] = v
	return done


func _turned(a: Array, by: Basis) -> Array:
	var used: Dictionary = {}                      # corners nobody uses would count for how large it is
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate()
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL].duplicate()
	for i: int in a[Mesh.ARRAY_INDEX]:
		used[i] = true
	var some: Vector3 = by * v[a[Mesh.ARRAY_INDEX][0]]
	for i: int in v.size():
		v[i] = by * v[i] if used.has(i) else some
		n[i] = (by * n[i]).normalized()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	return a
