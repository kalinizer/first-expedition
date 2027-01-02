extends RefCounted
## Every movement there is, six at a time, in sixty seconds, each with its name and with the weapon it was made for (item 265). To be looked at by people.
const WEAPON: Dictionary = {"sword": ["main_sword", "off_kite"], "dagger": ["main_knife"], "axe": ["main_axe"], "hammer": ["main_hammer"], "twin": ["main_sword", "off_sword"],
	"fists": ["main_wraps", "off_wraps"], "bulwark": ["main_club", "off_tower"], "spear": ["main_spear"], "bow": ["main_bow"], "crossbow": ["main_crossbow"], "staff": ["main_staff"],
	"wand": ["main_wand"], "greatsword": ["main_greatsword"], "banner": ["main_standard"], "satchel": ["main_flask", "off_satchel"]}
const BY_NAME: Dictionary = {"great": "greatsword", "twin": "twin", "axe": "axe", "spear": "spear", "pole": "spear", "knife": "dagger", "fists": "fists", "bow": "bow", "far": "bow", "cross": "crossbow", "lob": "satchel"}
const LONG: float = 60.0
const LANES: int = 6


## move -> the weapon it belongs to, read from where the strings use it
static func _belongs() -> Dictionary:
	var out: Dictionary = {}
	var kinds: Dictionary = Strings.table()["kinds"]
	for kind: String in kinds:
		for road: String in kinds[kind]:
			var row: Dictionary = kinds[kind][road]
			for m: String in [str(row.get("stance", "")), str(row.get("end", ""))]:
				out.get_or_add(m, kind)
			for s: Array in row.get("strings", []):
				for m: String in s:
					out.get_or_add(m, kind)
	return out


func run(tree: SceneTree) -> void:
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("59616b")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	tree.root.add_child(env)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	tree.root.add_child(sun)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 5.9
	eye.rotation.x = -deg_to_rad(MasterCamera.PITCH)
	tree.root.add_child(eye)
	eye.current = true
	eye.position = Vector3(0, 0.55, 0) + eye.basis.z * 20.0
	var people: LiveFigures = LiveFigures.new()
	tree.root.add_child(people)
	people.patient = false
	var k: LiveFigures.Kind = LiveFigures._kind("star")
	var all: Array = k.spans.keys()
	all.sort()
	var belongs: Dictionary = _belongs()
	var each: float = LONG / ceilf(float(all.size()) / LANES)
	print("MOVES %d, each %.2f s" % [all.size(), each])
	var signs: Array[Label3D] = []
	for i: int in LANES:
		var l: Label3D = Label3D.new()
		l.pixel_size = 0.005
		l.font_size = 34
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tree.root.add_child(l)
		signs.append(l)
	var dt: float = 1.0 / 30.0
	for i: int in int(LONG / dt):
		var t: float = i * dt
		var turn: int = int(t / each)
		people.begin()
		for lane: int in LANES:
			var n: int = turn * LANES + lane
			if n >= all.size():
				signs[lane].text = ""
				continue
			var act: String = all[n]
			var kind: String = ["star", "star_her"][(lane + turn) % 2]
			var looks: PackedByteArray = StarLook.plain()
			StarLook.put(looks, "body", (lane + turn) % 2)
			var layers: Array[String] = [kind, "body_coat"]
			var with: String = belongs.get(act, "sword")
			for w: String in BY_NAME:
				if with == "sword" and act.contains(w) and not act.contains("punch"):
					with = BY_NAME[w]
			layers.append_array(WEAPON.get(with, WEAPON["sword"]) if not act.begins_with("do_") and not act in ["sit", "kneel", "lie", "sleep"] else [])
			var at: Vector3 = Vector3((lane % 3 - 1) * 3.1, 0, -1.9 + (lane / 3) * 3.6)
			people.add("%d %d" % [lane, turn], layers, 0, at, act, fmod(t, each), Vector2(0.75, 0.66).normalized(), dt, 0.0, 0.0, 0.0, 1.0, {"cut": ";;0!" + StarLook.text(looks)})
			signs[lane].text = act.replace("_", " ")
			signs[lane].position = at + Vector3(0, -0.32, 0.5)
		people.finish(dt)
		await tree.process_frame
	tree.quit()
