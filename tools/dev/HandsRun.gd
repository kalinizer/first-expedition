extends RefCounted
## The work of Hands.gd.


static func go(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var room: StarRoom = StarRoom.new()
	var size: int = 420
	room.size = Vector2i(size, size)
	tree.root.add_child(room)
	await tree.process_frame
	room.set_process(false)
	room.msaa_3d = Viewport.MSAA_2X
	room.people.patient = false
	var looks: Array = []
	for w: int in [0, 1]:
		var look: PackedByteArray = StarLook.dressed(StarLook.plain(), StarLook.SETS.get("Vanguard", {}))
		StarLook.put(look, "body", w)
		looks.append(look)
	room.figure.visible = false
	var rows: PackedStringArray = a[1].split(";")
	var views: PackedStringArray = a[3].split(",")
	var states: PackedStringArray = a[2].split(",")
	var sheet: Image = Image.create(size * views.size() * states.size(), size * rows.size(), false, Image.FORMAT_RGB8)
	for r: int in rows.size():
		var it: PackedStringArray = rows[r].split("+")
		var woman: int = int(it[0] == "w")
		var layers: Array[String] = ["star_her" if woman else "star", "body_coat"]
		if it[0].length() > 1:               # somebody else, by the name of their body
			layers.assign([it[0]])
		for l: String in it.slice(1):
			layers.append(l)
		for s: int in states.size():
			var st: String = states[s].get_slice("@", 0)
			var till: float = float(states[s].get_slice("@", 1))
			room.people._bodies.values().map(func(x: Variant) -> void: x.node.queue_free())
			room.people._bodies.clear()
			for m: int in 30:
				room.people.begin()
				room.people.add("star", layers, 0, Vector3.ZERO, st, maxf(0.0, till - (29 - m) / 60.0), Vector2(0, 1), 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0,
					{"cut": ";;0!" + StarLook.text(looks[woman]), "awake": true, "eyes": 0.0})
				room.people.finish(1.0 / 60.0)
			var b: LiveFigures.Body = room.people._bodies["star"]
			b.mesh.visible = true
			for v: int in views.size():
				var side: String = views[v].left(1)
				var hand: Transform3D = b.node.transform * room.people._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone("hand_" + side if side != "b" else "spine_03"))
				var c: Vector3 = hand * Vector3(0, 0.06, 0)
				var far: float = 0.75 if side != "b" else 3.2
				var ang: float = deg_to_rad(float(views[v].substr(1)))
				room._sun.directional_shadow_max_distance = 4
				room._camera.fov = 32
				room._camera.position = c + Vector3(sin(ang), 0.25, cos(ang)) * far * (1.3 if side != "b" else 1.0)
				room._camera.look_at(c)
				for i: int in 2:
					await tree.process_frame
				var img: Image = room.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(img, Rect2i(0, 0, size, size), Vector2i((s * views.size() + v) * size, r * size))
	sheet.save_jpg(a[0], 0.9)
	tree.quit()
