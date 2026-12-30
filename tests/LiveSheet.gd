extends SceneTree
## Everything the live figures can wear, on contact sheets. Needs a window: Godot --path . --resolution 1600x900 --script res://tests/LiveSheet.gd -- <folder> [sheet ...]
var live: Node3D
var pages: Array = []
var page: int = 0
var wait: int = 0
var to: String
var labels: Control
var cam: Camera3D

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	to = args[0]
	var w: WorldEnvironment = WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("605854")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color.WHITE
	w.environment.ambient_light_energy = 0.75
	root.add_child(w)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.8
	root.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.rotation_degrees.x = -50.0
	labels = Control.new()
	root.add_child(labels)
	live = load("res://render/hero/LiveFigures.gd").new()
	root.add_child(live)
	live.ready.connect(func() -> void: live.cast_shadows(Vector2(0.5, -0.3)))
	var bodies: Array = ["coat", "robe", "mail", "plate", "tunic", "vest", "apron", "rags", "leather", "dress"]
	var t: Array = []
	for back: bool in [false, true]:
		for s: String in ["", "_slim"]:
			for b: String in bodies:
				t.append([b, ["body_" + b + s, "head_long_slim" if s else "head_crop"], "idle" if back else "ready", 0.2, Vector2(0.8, -0.6) if back else Vector2(0.8, 0.6), "man"])
	pages.append(["bodies", 10, 2.2, t])
	t = []
	for s: String in ["", "_slim"]:
		for g: int in range(2, 7):
			var l: Array = ["body_tunic" + s, "gear_%d%s" % [g, s], "head_pony_slim" if s else "head_spiky", "main_sword" + s]
			if g > 3: l.append("cape_%d%s" % [g, s])
			if g > 4: l.append("aura_rune_high" + s)
			t.append(["rank %d" % g, l, "ready", 0.2, Vector2(0.8, 0.6), "man"])
			t.append(["rank %d back" % g, l, "walk", 0.3, Vector2(0.8, -0.6), "man"])
	pages.append(["ranks", 10, 2.6, t])
	t = []
	for h: String in ["spiky", "crop", "curly", "undercut", "topknot", "bald", "beard", "bandana", "hood", "helm", "long", "pony", "bun", "bob", "braid"]:
		for back: bool in [false, true]:
			t.append([h, ["body_tunic" + ("_slim" if h in ["long", "pony", "bun", "bob", "braid"] else ""), "head_" + h], "idle", 0.2, Vector2(0.6, -0.8) if back else Vector2(0.6, 0.8), "man"])
	for c: String in ["shag", "open", "curtains", "wolf", "swept"]: t.append([c, ["body_tunic", "head_crop"], "idle", 0.2, Vector2(0.6, 0.8), "man", {"cut": c}])
	for c: String in ["half", "waves", "hime", "lob"]: t.append([c, ["body_tunic_slim", "head_long"], "idle", 0.2, Vector2(0.6, 0.8), "man", {"cut": c}])
	for m: String in ["scar", "paint", "patch", "freckles", "burn", "ink"]: t.append([m, ["body_tunic", "head_crop", "mark_" + m], "idle", 0.2, Vector2(0.3, 1.0), "man"])
	for m: String in ["worried", "shocked"]: t.append([m, ["body_tunic", "head_crop"], "idle", 0.2, Vector2(0.3, 1.0), "man", {"mood": m}])
	t.append(["asleep", ["head_long"], "idle", 0.2, Vector2(0.3, 1.0), "man", {"asleep": true}])
	pages.append(["heads", 12, 0.95, t])
	t = []
	for h: String in ["long", "pony", "bun", "bob", "braid"]:
		for f: Vector2 in [Vector2(1, 0.1), Vector2(0.2, -1), Vector2(0.8, 0.6)]: t.append([h, ["body_tunic_slim", "head_" + h], "walk", 0.3, f, "man"])
	pages.append(["tails", 8, 2.2, t])
	var arms: Array = ["sword", "staff", "cleaver", "greatsword", "knife", "spear", "fork", "axe", "pick", "hammer", "bow", "crook", "stub", "club", "sabre", "crossbow", "wand", "wraps", "flask", "standard"]
	for state: String in ["ready", "idle", "walk", "weapon_swing", "attack"]:
		t = []
		for a: String in arms: t.append([a, ["body_tunic", "head_crop", "main_" + a], state, 0.36, Vector2(0.8, 0.6), "man"])
		if state in ["ready", "idle"]:
			for o: String in ["round", "buckler", "kite", "tower", "sabre", "wraps", "satchel"]: t.append([o, ["body_tunic", "head_crop", "main_sword", "off_" + o], state, 0.2, Vector2(0.8, 0.6), "man"])
		pages.append(["arms_" + state, 7, 3.1, t])
	t = []
	for state: String in ["sit", "kneel", "idle", "ready", "walk", "limp_walk", "panicked", "weapon_swing", "chop", "attack", "shoot", "cast", "block", "hit", "death"]:
		var arm: String = {"chop": "axe", "attack": "spear", "shoot": "bow", "cast": "staff"}.get(state, "sword")
		for i: int in 8: t.append([state if i == 0 else "", ["body_coat", "head_spiky", "main_" + arm], state, i * (0.18 if state == "death" else 0.085), Vector2(1, 0.35), "man"])
	pages.append(["moves", 16, 2.9, t])
	t = []
	var floors: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/floors_1_20.json"))["monsters"]
	for n: String in floors:
		if floors[n].has("layers") and FileAccess.file_exists("res://assets/live/%s.glb" % live.kind_of(Array(floors[n]["layers"], TYPE_STRING, "", null))):
			for l: Array in [floors[n]["layers"]] + floors[n].get("alt", []): t.append([n, l, "ready", 0.2, Vector2(0.8, 0.6), n])
	t.append(["chieftain", ["body_chief", "head_chief", "off_door", "main_cleaver"], "idle", 0.2, Vector2(0.8, 0.6), "chieftain"])
	t.append(["chief bare", ["body_chief", "head_chief_bare"], "weapon_swing", 0.36, Vector2(0.8, 0.6), "chieftain"])
	pages.append(["monsters", 9, 2.7, t])
	t = []
	for b: String in ["warg", "warg_rider", "toad", "drake", "dragon", "egg", "wolf", "stag", "hart", "tusker", "moth", "worm", "statue", "castellan"]:
		for m: Array in [["idle", 0.1], ["walk", 0.25], ["walk", 0.7], ["attack", 0.17], ["attack", 0.36], ["hit", 0.1], ["death", 1.4]]:
			var state: String = m[0]
			t.append([b + " " + state, ["body_" + b], state, m[1], Vector2(1, 0.4), b])
		t.append([b + " front", ["body_" + b], "idle", 0.1, Vector2(0.2, 1), b])
		t.append([b + " back", ["body_" + b], "idle", 0.1, Vector2(0.6, -0.8), b])
	pages.append(["beasts", 9, 2.6, t])
	if args.size() > 1:
		pages = pages.filter(func(p: Array) -> bool: return args.slice(1).has(p[0]))


func _process(delta: float) -> bool:
	if page >= pages.size():
		return true
	var p: Array = pages[page]
	var cols: int = p[1]
	var items: Array = p[3]
	var lines: int = ceili(items.size() / float(cols))
	var size: Vector2 = Vector2(root.size)
	var cell: float = minf(size.x / cols, size.y / lines)
	var metre: float = cell / float(p[2])
	cam.size = size.y / metre
	cam.position = Vector3(0, sin(deg_to_rad(50.0)), cos(deg_to_rad(50.0))) * 40.0
	var pal: GDScript = load("res://render/hero/Palettes.gd")
	live.begin()
	for i: int in items.size():
		var it: Array = items[i]
		var px: Vector2 = Vector2((i % cols + 0.5) * cell, (i / cols + (0.93 if p[0] != "heads" else 2.32)) * cell)
		if wait == 0:
			var l: Label = Label.new()
			l.text = it[0]
			l.position = Vector2((i % cols) * cell + 4, (i / cols) * cell)
			l.add_theme_font_size_override("font_size", 13)
			labels.add_child(l)
		var from: Vector3 = cam.project_ray_origin(px)
		var dir: Vector3 = cam.project_ray_normal(px)
		var layers: Array[String] = []
		layers.assign(it[1])
		var row: int = pal.hero_row({"skin": i % 3, "hair": i % 6, "cloth": 1 + i % 5, "trim": i % 4, "body": "body_tunic"}) if it[5] == "man" else pal.row_for("chief") if it[5] == "chieftain" else pal.foe_row(it[5], i)
		live.add(i + page * 1000, layers, row, from - dir * (from.y / dir.y), it[2], it[3], it[4], delta, 0.0, 0.0, 0.0, 1.0, it[6] if it.size() > 6 else {})
	live.finish(delta)
	wait += 1
	if wait > 40:
		root.get_texture().get_image().save_png("%s/%s.png" % [to, p[0]])
		wait = 0
		page += 1
		for c: Node in labels.get_children(): c.queue_free()
	return false
