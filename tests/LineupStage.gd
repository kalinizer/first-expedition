extends RefCounted
## The body of Lineup.gd. A separate file, because a main script is compiled before the autoloads exist.

var _stage: Node3D
var _camera: MasterCamera
var _people: ModularSpriteAssembler
var _bosses: ModularSpriteAssembler


func show_all(tree: SceneTree, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	_stage = Node3D.new()
	tree.root.add_child(_stage)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("232a30")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("8fa0b8")
	world.environment.ambient_light_energy = 0.55
	_stage.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("fff0d8")
	_stage.add_child(sun)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(80, 80)
	var dirt: StandardMaterial3D = StandardMaterial3D.new()
	dirt.albedo_color = Color("5d5648")
	floor_mesh.material_override = dirt
	_stage.add_child(floor_mesh)
	_camera = MasterCamera.new()
	_stage.add_child(_camera)
	_people = ModularSpriteAssembler.new()
	_stage.add_child(_people)
	_bosses = ModularSpriteAssembler.new()
	_bosses.sheet = "boss"
	_stage.add_child(_bosses)
	for a: ModularSpriteAssembler in [_people, _bosses]:
		a.fit_to_pitch(MasterCamera.PITCH)
	await _ranks(tree, out)
	await _monsters(tree, out)
	await _covered(tree, out)
	sun.light_energy = 0.12
	world.environment.ambient_light_energy = 0.3
	await _night(tree, out)
	tree.quit()


func _shoot(tree: SceneTree, path: String, focus: Vector3, distance: float) -> void:
	_people.finish()
	_bosses.finish()
	_camera.goal_focus = focus
	_camera.goal_distance = distance
	_camera.snap()
	for i: int in 4:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(path)
	_people.begin()
	_bosses.begin()


func _look(body: String, head: String, main: String, off: String, seed_value: int) -> Dictionary:
	return {"body": "body_" + body, "head": "head_" + head, "main": "main_" + main, "off": "off_" + off if off != "" else "",
		"skin": seed_value % 6, "hair": (seed_value * 5 + 2) % 6, "cloth": (seed_value * 3) % 8, "trim": seed_value % 4}


func _hero(v: Dictionary, star: int, at: Vector3, state: String = "idle", t: float = 0.0, face: Vector2 = Vector2(1, 0.4), opts: Dictionary = {}) -> void:
	_people.add(ModularSpriteAssembler.hero_layers(v, star, star >= 4), Palettes.hero_row(v), at, state, t, face, 0.0, 0.0, 0.0, 1.0, opts)


func _ranks(tree: SceneTree, out: String) -> void:
	var looks: Array[Dictionary] = [_look("tunic", "crop", "sword", "round", 3), _look("robe", "long", "staff", "", 4), _look("coat", "undercut", "bow", "", 1), _look("leather", "curly", "pick", "", 7)]
	for row: int in looks.size():
		for star: int in range(1, 7):
			var v: Dictionary = looks[row].duplicate()
			if row == 0 and star >= 3:
				v["body"] = "body_mail" if star == 3 else "body_plate"
				v["off"] = "off_kite" if star < 5 else "off_tower"
			_hero(v, star, Vector3(star * 2.4 - 8.4, 0, row * 2.8 - 4.2), "idle", 0.0, Vector2(1, 0.4) if star % 2 == 1 or row % 2 == 0 else Vector2(-1, -0.6))
	await _shoot(tree, out.path_join("ranks.png"), Vector3(0, 0, -0.6), 19.0)


func _monsters(tree: SceneTree, out: String) -> void:
	var i: int = 0
	for kind: String in ["goblin", "slinger", "raider", "shaman"]:
		var parts: Array[String] = []
		parts.assign(MonsterFactory.row(kind)["layers"])
		_people.add(parts, Palettes.row_for(kind), Vector3(-9.0 + i * 1.9, 0, 1.5), "idle", 0.0, Vector2(1, 0.4))
		_people.add(parts, Palettes.row_for(kind), Vector3(-9.0 + i * 1.9, 0, 4.0), MonsterFactory.row(kind)["anim"], 0.36, Vector2(1, 0.4))
		i += 1
	var row: int = Palettes.row_for("chieftain")
	_bosses.add(ModularSpriteAssembler.chief_layers(), row, Vector3(0, 0, 2.5), "idle", 0.0, Vector2(-1, 0.4))
	_bosses.add(ModularSpriteAssembler.chief_layers(false), row, Vector3(4.4, 0, 2.5), "weapon_swing", 0.35, Vector2(-1, 0.4), 0, 0, 0.2)
	_bosses.add(ModularSpriteAssembler.chief_layers(false, false, false), row, Vector3(8.4, 0, 2.5), "hit", 0.12, Vector2(-1, 0.4))
	await _shoot(tree, out.path_join("monsters.png"), Vector3(0, 0, 0.8), 20.0)
	_bosses.add(ModularSpriteAssembler.chief_layers(), row, Vector3(0, 0, 4.5), "idle", 0.0, Vector2(-1, 0.4), 0, 0, 0, 2.0)
	_hero(_look("tunic", "spiky", "sword", "round", 3), 1, Vector3(-4.0, 0, 5.0))
	await _shoot(tree, out.path_join("boss_x2.png"), Vector3(0, 0, 0.8), 22.0)


func _covered(tree: SceneTree, out: String) -> void:
	var cyan: Color = Color("38bdf8")
	for i: int in 3:
		var opts: Dictionary = [{}, {"xray": cyan}, {"xray": cyan, "outline": Color("e6f6ff")}][i]
		var x: float = i * 6.0 - 6.0
		_hero(_look("tunic", "pony", "spear", "", 2), 1, Vector3(x - 0.5, 0, -0.3), "attack", 0.35, Vector2(1, 0.4), opts)
		_hero(_look("vest", "beard", "axe", "", 5), 2, Vector3(x + 0.6, 0, 1.2), "idle", 0.0, Vector2(1, 0.4), opts)
		_people.add(["body_goblin_raider", "head_goblin_raider", "main_axe"], Palettes.row_for("raider"), Vector3(x + 0.1, 0, 0.6), "idle", 0.0, Vector2(-1, 0.4))
		_bosses.add(ModularSpriteAssembler.chief_layers(), Palettes.row_for("chieftain"), Vector3(x + 2.3, 0, 0.9), "idle", 0.0, Vector2(-1, 0.4))
		_hero(_look("robe", "hood", "staff", "", 9), 1, Vector3(x + 2.0, 0, -0.4), "cast", 0.3, Vector2(1, 0.4), opts)
	await _shoot(tree, out.path_join("covered.png"), Vector3(0, 0, -0.4), 19.0)


func _night(tree: SceneTree, out: String) -> void:
	for l: Array in [[Vector3(-5, 1.6, 0.6), Color("ff9a3c")], [Vector3(0, 1.6, -1.4), Color("5fb4ff")], [Vector3(5, 1.4, 1.4), Color("c58bff")]]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = l[0]
		lamp.light_color = l[1]
		lamp.light_energy = 3.0
		lamp.omni_range = 6.0
		_stage.add_child(lamp)
	for i: int in 9:
		_hero(_look(["mail", "coat", "leather", "tunic", "plate", "vest", "dress", "robe", "apron"][i], ["bob", "topknot", "bald", "crop", "helm", "bandana", "braid", "hood", "curly"][i],
			["sword", "bow", "hammer", "knife", "greatsword", "spear", "knife", "staff", "fork"][i], "kite" if i in [0, 4] else "", i + 1), [3, 1, 2, 1, 4, 2, 1, 5, 1][i],
			Vector3(i * 1.7 - 6.8, 0, 0.6 if i % 2 == 0 else -1.0), "idle", 0.0, Vector2(1 if i < 5 else -1, 0.4))
	await _shoot(tree, out.path_join("night.png"), Vector3(0, 0, -0.6), 17.0)
