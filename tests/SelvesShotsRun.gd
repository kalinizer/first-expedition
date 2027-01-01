class_name SelvesShotsRun extends RefCounted
## The body of tests/SelvesShots.gd, apart because it names project classes.

var tree: SceneTree
var main: Node
var s: GameSession
var out: String


func run(of: SceneTree, a: PackedStringArray) -> void:
	tree = of
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	Sound.muted = true
	var gs: Node = tree.root.get_node("GameState")
	gs.autosave = false
	main = load("res://Main.tscn").instantiate()
	tree.root.add_child(main)
	await tree.process_frame
	gs.new_account(4401, "Standard")
	main.screen.started.emit()
	gs.paused = true
	s = TestCase.raid(93)
	s.raid = null
	s.decision = {}
	gs.session = s
	await _hands()


## Two of the same person's weapon, in the right hand and in the left, side by side.
func _hands() -> void:
	main._dress_citadel()
	main.hud.visible = false
	var h: HeroData = s.heroes[0]
	var o: HeroData = s.heroes[1]
	o.visual = h.visual.duplicate(true)
	h.visual["main"] = "main_sword"
	o.visual["main"] = "main_sword"
	o.weapon = h.weapon.duplicate(true)
	h.visual["left"] = true
	o.visual.erase("left")
	for one: HeroData in s.heroes:
		one.activity = "Talk"
	main.crowd._worn.clear()
	main.crowd.settle()
	for i: int in 10:
		main.crowd._process(0.02)
		await tree.process_frame
	var at: Vector3 = Vector3(0, 0, 20)
	var k: int = 0
	for one: HeroData in [h, o]:
		var actor: Dictionary = main.crowd.actors[one.hero_id]
		actor["pos"] = at + Vector3(k * 2.4 - 1.2, 0, 0)
		actor["path"] = []
		actor["do"] = "stand"
		actor["look"] = Vector2(0, 1)
		actor["face"] = Vector2(0, 1)
		actor["goal"] = main.crowd._wish(one)
		actor["spot"] = actor["pos"]
		k += 1
	await look("hands", at + Vector3(0, 0, -2.5), 8.0)
	for one: HeroData in [h, o]:
		main.crowd.actors[one.hero_id]["do"] = "spar"
	await look("armed", at + Vector3(0, 0, -2.5), 8.0)


func look(name: String, focus: Vector3, far: float) -> void:
	main.camera.goal_focus = focus
	main.camera.goal_distance = far
	main.camera.side_shift = 0.0
	main.camera.snap()
	for i: int in 30:
		main.crowd._process(0.02)
		await tree.process_frame
	await shot(name)


func shot(name: String) -> void:
	for i: int in 30:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SHOTS saved ", name)
