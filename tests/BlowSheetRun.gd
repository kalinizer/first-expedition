extends RefCounted
const OUT: String = "../runs/models"
const BLOWS: Array[String] = ["weapon_swing", "back_cut", "low_cut", "stab", "chop", "pole_sweep", "pole_high"]
const FALLS: Array[String] = ["death", "death_front", "death_side_l", "death_side_r", "death_knees"]
const WAYS: Array = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, -1)]
const CELL: Vector2i = Vector2i(300, 270)
const PPM: float = 84.0
const BACK: Color = Color("aeb6c2")
## kind -> [body, head, what is swung, what is chopped with, what is thrust with two hands]
const WEARS: Dictionary = {
	"man": ["body_leather", "head_beard", "main_sword", "main_axe", "main_spear"],
	"woman": ["body_leather_slim", "head_long_slim", "main_sword", "main_axe", "main_spear"],
	"goblin": ["body_goblin_leather", "head_goblin", "main_sword_gob", "main_axe_gob", "main_spear_gob"],
	"hob": ["body_hob", "head_hob", "main_greatsword_hob", "main_axe_hob", "main_banner_hob"],
	"chief": ["body_chief", "head_chief", "main_cleaver", "main_cleaver", ""],
}
var tree: SceneTree
var port: SubViewport
var eye: Camera3D
var show: LiveFigures

func _layers(kind: String, clip: String) -> Array[String]:
	var w: Array = WEARS[kind]
	var held: String = w[4] if clip.begins_with("pole") else w[3] if clip == "chop" else w[2]
	return [w[0], w[1], held] as Array[String]

func _has(kind: String, clip: String) -> bool:
	return LiveFigures._kind(kind).spans.has(clip)

func run(t: SceneTree, args: PackedStringArray) -> void:
	tree = t
	Motion.on = false          # the clip as it was made, with nothing on top
	var check: bool = args.has("check")
	var kinds: Array = Array(args).filter(func(a: String) -> bool: return WEARS.has(a))
	if kinds.is_empty():
		kinds = ["man"]
	port = SubViewport.new()
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(port)
	eye = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.rotation.x = -deg_to_rad(MasterCamera.PITCH)
	eye.far = 200.0
	port.add_child(eye)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = BACK
	port.add_child(env)
	show = LiveFigures.new()
	port.add_child(show)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://") + OUT)
	if args.has("tempers"):
		await _tempers()
		return
	for kind: String in kinds:
		if check:
			_numbers(kind)
		else:
			var tail: String = "" if kind == "man" else "_" + kind
			await _sheets(kind, BLOWS, [2, 4, 6, 7], "blows" + tail)
			await _sheets(kind, FALLS, [2, 4, 7, 15], "falls" + tail)

## One picture for each clip (rows: four ways; left four drawings as they look, right four in black), and all of them under one another.
func _sheets(kind: String, clips: Array[String], drawings: Array, called: String) -> void:
	var made: Array[Image] = []
	var fps: float = 10.0 if clips == FALLS else 12.0
	for clip: String in clips:
		if not _has(kind, clip):
			continue
		port.size = Vector2i(CELL.x * 4, CELL.y * 4)
		eye.size = port.size.y / PPM
		var up: Vector3 = Vector3.FORWARD / sin(-eye.rotation.x)
		eye.position = eye.basis.y * 0.75 + eye.basis.z * 40.0
		var row: int = Palettes.foe_row("goblin", 1) if kind in ["goblin", "hob", "chief"] else 3
		var state: String = clip
		var layers: Array[String] = _layers(kind, clip)
		for i: int in 40:
			show.begin()
			for way: int in 4:
				for n: int in 4:
					var at: Vector3 = Vector3((n - 1.5) * CELL.x / PPM, 0, 0) - up * ((way - 1.5) * CELL.y / PPM)
					show.add([clip, way, n], layers, row, at, state, drawings[n] / fps + 0.001, (WAYS[way] as Vector2).normalized(), 0.05)
			show.finish(0.05)
			await tree.process_frame
		await RenderingServer.frame_post_draw
		var seen: Image = port.get_texture().get_image()
		seen.convert(Image.FORMAT_RGBA8)
		var both: Image = Image.create_empty(seen.get_width() * 2, seen.get_height(), false, Image.FORMAT_RGBA8)
		both.blit_rect(seen, Rect2i(Vector2i.ZERO, seen.get_size()), Vector2i.ZERO)
		var bare: Color = seen.get_pixel(0, 0)
		for y: int in seen.get_height():
			for x: int in seen.get_width():
				var c: Color = seen.get_pixel(x, y)
				var empty: bool = absf(c.r - bare.r) + absf(c.g - bare.g) + absf(c.b - bare.b) < 0.02
				both.set_pixel(seen.get_width() + x, y, Color.WHITE if empty else Color.BLACK)
		for n: int in range(1, 8):
			both.fill_rect(Rect2i(n * CELL.x, 0, 3 if n == 4 else 1, both.get_height()), Color("d04040"))
		both.fill_rect(Rect2i(0, 0, both.get_width(), 3), Color("d04040"))
		both.save_png("%s%s/%s_%s.png" % [ProjectSettings.globalize_path("res://"), OUT, called, clip])
		made.append(both)
		show.begin()
		show.finish(0.05)
	if made.is_empty():
		return
	var all: Image = Image.create_empty(made[0].get_width(), made[0].get_height() * made.size(), false, Image.FORMAT_RGBA8)
	for i: int in made.size():
		all.blit_rect(made[i], Rect2i(Vector2i.ZERO, made[i].get_size()), Vector2i(0, i * made[0].get_height()))
	all.save_png("%s%s/%s.png" % [ProjectSettings.globalize_path("res://"), OUT, called])
	print("SHEET ", called, " ", made.size(), " clips")

## The same blow by everybody there is (rows), as the game shows it: guard, drawn back, landing, and three moments after that.
func _tempers() -> void:
	Motion.on = true
	var at: Array[float] = [-0.1, 0.2, 0.3333, 0.45, 0.55, 0.65]
	var tempers: Array = Carriage.STANDS.keys()
	port.size = Vector2i(CELL.x * at.size(), CELL.y * tempers.size())
	eye.size = port.size.y / PPM
	var up: Vector3 = Vector3.FORWARD / sin(-eye.rotation.x)
	eye.position = eye.basis.y * 0.75 + eye.basis.z * 40.0
	for state: String in ["weapon_swing", "chop"]:
		for i: int in 48:                         # every body ends at its own moment
			show.begin()
			for row: int in tempers.size():
				for n: int in at.size():
					var t: float = at[n] + (i - 47) / 60.0
					show.add([state, row, n], ["body_leather", "head_beard", "main_sword"] as Array[String], row, Vector3((n - (at.size() - 1) * 0.5) * CELL.x / PPM, 0, 0) - up * ((row - (tempers.size() - 1) * 0.5) * CELL.y / PPM),
						state if t >= 0.0 else "ready", fposmod(t, 10.0), Vector2(1, 0.45).normalized(), 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0, {"stand": Carriage.STANDS[tempers[row]]})
			show.finish(1.0 / 60.0)
			await tree.process_frame
		await RenderingServer.frame_post_draw
		port.get_texture().get_image().save_png("%s%s/tempers_%s.png" % [ProjectSettings.globalize_path("res://"), OUT, state])
	print("SHEET tempers ", tempers)


## Where the corners of what somebody wears are, in their own space, with the bone that holds each most.
func _corners(b: LiveFigures.Body, k: LiveFigures.Kind, part: String) -> Array:
	var a: Array = k.pieces[part]
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / at.size()
	var moved: Array[Transform3D] = []
	var named: PackedStringArray = []
	var between: Transform3D = show._between(b)
	for i: int in k.skin.get_bind_count():
		var bone: int = k.skin.get_bind_bone(i)
		if bone < 0:
			bone = b.bones.find_bone(k.skin.get_bind_name(i))
		moved.append(between * b.bones.get_bone_global_pose(bone) * k.skin.get_bind_pose(i))
		named.append(b.bones.get_bone_name(bone))
	var out: Array = []
	for v: int in at.size():
		var p: Vector3 = Vector3.ZERO
		var most: int = 0
		for j: int in per:
			var w: float = weights[v * per + j]
			if w > 0.0:
				p += moved[bones[v * per + j]] * at[v] * w
			if w > weights[v * per + most]:
				most = j
		out.append([p, named[bones[v * per + most]]])
	return out

func _loose(bone: String) -> bool:
	return ["skirt", "cape", "scarf", "hair_", "sleeve"].any(func(s: String) -> bool: return bone.begins_with(s))

func _numbers(kind: String) -> void:
	var k: LiveFigures.Kind = LiveFigures._kind(kind)
	var clips: Array[String] = []
	clips.assign((BLOWS + FALLS + (["ready", "walk"] as Array[String])).filter(func(c: String) -> bool: return _has(kind, c)))
	print("== ", kind, " clips ", clips)
	for clip: String in clips:
		var layers: Array[String] = _layers(kind, clip)
		show.begin()
		show.add(["n", kind], layers, 0, Vector3.ZERO, "idle", 0.0, Vector2.DOWN, 0.05)
		show.finish(0.05)
		var b: LiveFigures.Body = show._bodies[["n", kind]]
		assert(b.kind == kind, "%s wears the body of a %s" % [kind, b.kind])
		if b.kind != kind:
			printerr("WRONG BODY ", kind, " ", b.kind)
		var body: String = ""
		for p: String in k.pieces:
			if p.begins_with(WEARS[kind][0].trim_suffix("_slim")) or p == WEARS[kind][0]:
				body = p
				break
		var falls: bool = clip.begins_with("death")
		var long: float = float(k.spans[clip][1])
		var feet_low: float = INF
		var all_low: float = INF
		var turned: float = 0.0
		var low_at: String = ""
		var turned_what: String = ""
		var before: Array[Quaternion] = []
		var drawings: int = roundi(long * (10.0 if falls else 12.0)) + 1
		var pelvis_at: PackedFloat32Array = []
		for frame: int in roundi(long * 30.0) + 1:          # every frame of the file, not only the drawings
			show._clip_pose(b, k, show._clip_time(k, clip, frame / 30.0))
			if frame % (3 if falls else 1) == 0:
				var parts: Array = [body, "face"] + k.pieces.keys().filter(func(p: String) -> bool: return p.begins_with("head_" + kind))
				for part: String in parts:
					if not k.pieces.has(part):
						continue
					for c: Array in _corners(b, k, part):
						var bone: String = c[1]
						if _loose(bone):
							continue
						all_low = minf(all_low, (c[0] as Vector3).y)
						if bone.begins_with("foot") or bone.begins_with("ball"):
							if (c[0] as Vector3).y < feet_low:
								feet_low = (c[0] as Vector3).y
								low_at = "%s f%d" % [bone, frame]
				pelvis_at.append((show._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone("pelvis")).origin).y)
		for d: int in drawings:
			show._clip_pose(b, k, show._clip_time(k, clip, d / (10.0 if falls else 12.0)))
			var now: Array[Quaternion] = []
			for r: Array in b.turn_of:
				now.append(b.bones.get_bone_pose_rotation(r[1]))
			for i: int in before.size():
				var bone: String = b.bones.get_bone_name(b.turn_of[i][1])
				var a: float = rad_to_deg(before[i].angle_to(now[i]))
				if a > turned and not _loose(bone) and not bone.begins_with("index") and not bone.begins_with("thumb"):
					turned = a
					turned_what = "%s %d-%d" % [bone, d - 1, d]
			before = now
		var line: String = "%-13s feet_low %+.3f [%s] body_low %+.3f turn %3.0f (%s)" % [clip, feet_low, low_at, all_low, turned, turned_what]
		var between: Transform3D
		var where: Callable = func(bone: String) -> Vector3: return show._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone(bone)).origin
		if falls:
			show._clip_pose(b, k, show._clip_time(k, clip, long))
			var end_low: float = INF
			for c: Array in _corners(b, k, body):
				if not _loose(c[1]):
					end_low = minf(end_low, (c[0] as Vector3).y)
			line += " | end: lowest %+.3f pelvis %.2f head %.2f hand_l %.2f hand_r %.2f, head at (%+.2f, %+.2f)" % [end_low, where.call("pelvis").y,
				where.call("head").y, where.call("hand_l").y, where.call("hand_r").y, where.call("head").x, where.call("head").z]
		else:
			show._clip_pose(b, k, show._clip_time(k, clip, 4.0 / 12.0))
			between = show._between(b)
			var tip: Vector3 = between * b.bones.get_bone_global_pose(b.hand) * b.tip
			line += " | contact: forward %+.2f height %.2f left %+.2f (%s)" % [tip.z, tip.y, tip.x, layers[2]]
			if clip.begins_with("pole") and not k.shaft.is_empty():
				var worst: float = 0.0
				for d: int in 8:
					show._clip_pose(b, k, show._clip_time(k, clip, d / 12.0))
					var right: Transform3D = b.bones.get_bone_global_pose(b.hand)
					var on: Vector3 = right * (k.shaft[0] as Vector3)
					var dir: Vector3 = (right.basis * (k.shaft[1] as Vector3)).normalized()
					var left: Vector3 = b.bones.get_bone_global_pose(b.other) * k.fist
					worst = maxf(worst, (left - on - dir * (left - on).dot(dir)).length())
				line += " left hand off shaft %.2f" % worst
		var told: String = ProjectSettings.globalize_path("res://") + "../runs/hands_%s.json" % kind
		if FileAccess.file_exists(told):
			var hands: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(told))
			if hands.has(clip):
				var off: float = 0.0
				for f: int in (hands[clip] as Array).size():
					show._clip_pose(b, k, show._clip_time(k, clip, f / 30.0))
					for side: int in 2:
						var p: Array = hands[clip][f][side]          # Blender: z up, facing -y
						var there: Vector3 = show._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone(["hand_r", "hand_l"][side])).origin
						off = maxf(off, there.distance_to(Vector3(p[0], p[2], -p[1])))
				line += " | import off %.3f" % off
		print(line)
