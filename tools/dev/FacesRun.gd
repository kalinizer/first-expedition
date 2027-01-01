extends RefCounted
## The work of Faces.gd.

## name, and what goes into the options besides the mood
const SHOWN: Array = [["", {}], ["worried", {}], ["shocked", {}], ["angry", {}], ["grim", {}], ["hurt", {}], ["tired", {}], ["sad", {}], ["glad", {}], ["warm", {"up": 0.6}], ["", {"eyes": 1.0}], ["shocked", {"eyes": 1.0, "up": -0.3}]]


static func go(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var far: float = float(a[1]) if a.size() > 1 else 1.1
	var room: StarRoom = StarRoom.new()
	var size: int = 300
	room.size = Vector2i(size, size)
	tree.root.add_child(room)
	await tree.process_frame
	room.set_process(false)
	room.msaa_3d = Viewport.MSAA_4X
	room.people.patient = false
	room.figure.visible = false
	var sheet: Image = Image.create(size * 6, size * 4, false, Image.FORMAT_RGB8)
	for w: int in 2:
		var look: PackedByteArray = StarLook.dressed(StarLook.plain(), StarLook.SETS.get("Vanguard", {}))
		StarLook.put(look, "body", w)
		for s: int in SHOWN.size():
			room.people._bodies.values().map(func(x: Variant) -> void: x.node.queue_free())
			room.people._bodies.clear()
			var frames: int = 60 if s != 10 else 9          # the eyes are there before the head
			for m: int in frames:
				room.people.begin()
				room.people.add("star", ["star_her" if w else "star", "body_coat"] as Array[String], 0, Vector3.ZERO, "idle", m / 60.0, Vector2(0, 1), 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0,
					{"cut": ";;0!" + StarLook.text(look), "awake": true, "eyes": 0.0, "mood": SHOWN[s][0]}.merged(SHOWN[s][1], true))
				room.people.finish(1.0 / 60.0)
			var c: Vector3 = room.people.eyes_of("star") + Vector3(0, -0.03, 0)
			room._camera.fov = 24
			room._camera.position = c + Vector3(0.0, 0.0, far)
			room._camera.look_at(c)
			for i: int in 2:
				await tree.process_frame
			var img: Image = room.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(0, 0, size, size), Vector2i(s % 6, s / 6 + w * 2) * size)
	sheet.save_jpg(a[0], 0.92)
	tree.quit()
