extends RefCounted
## The work of Shots.gd.


static func go(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = 0
	var room: StarRoom = StarRoom.new()
	room.size = Vector2i(maxi(int(OS.get_environment("W")), 200), maxi(int(OS.get_environment("H")), 200))
	tree.root.add_child(room)
	await tree.process_frame
	room.set_process(false)
	room.msaa_3d = Viewport.MSAA_2X
	room.people.patient = false          # or the lighter copy keeps the last clothes until the next are sewn
	for step: String in a[1].split(";"):
		var p: PackedStringArray = step.split(":")
		p.resize(8)
		var look: PackedByteArray = StarLook.dressed(StarLook.plain(), StarLook.SETS.get(p[0], {}))
		for kv: String in p[5].split(",", false):
			StarLook.put(look, kv.get_slice("=", 0), int(kv.get_slice("=", 1)))
		room.wear(look)
		room.look_at_them(p[3], true)
		room.figure.armed = p[3] == "whole"
		room.figure.wear(look)
		for t: String in p[4].split(","):
			room.turn = deg_to_rad(float(t))
			for m: int in 24:          # cloth and hair need some moments to hang
				room.people.begin()
				room.people.add("star", room.layers, 0, Vector3.ZERO, p[1], maxf(0.0, float(p[2]) - (23 - m) / 30.0) if p[1] != "idle" else float(p[2]) + m / 30.0,
					Vector2(sin(room.turn), cos(room.turn)), 1.0 / 30.0, 0.0, 0.0, 0.0, 1.0, {"cut": ";;0!" + StarLook.text(look), "awake": true, "eyes": 0.0})
				room.people.finish(1.0 / 30.0)
			var b: LiveFigures.Body = room.people._bodies["star"]
			b.mesh.visible = OS.get_environment("LIGHT") != ""
			room.figure.visible = not b.mesh.visible
			room.figure.stance = p[6]
			room.figure.posed = 1.0 if p[6] != "" else 0.0
			room.figure._stood.clear()
			room.figure.follow(b)
			var v: Array = room.VIEWS[p[3]]
			room._sun.directional_shadow_max_distance = v[1] + 1.4
			room._camera.fov = v[2]
			room._camera.position = v[0] + Vector3(0, 0.1 * v[1], v[1])
			room._camera.look_at(v[0])
			room.figure.set_process(false)
			room.figure.feel_now({p[7]: 1.0} if p[7] != "" else {})
			for i: int in 2:
				await tree.process_frame
			room.get_texture().get_image().save_png(a[0] % n)
			n += 1
	tree.quit()
