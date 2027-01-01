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
	await _page()
	await _sill()
	await _worn()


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


## The page of one who has a question for you and has written something.
func _page() -> void:
	main.hud.visible = true
	var h: HeroData = s.heroes[2]
	h.selves = {"ask": "brave", "unread": true, "cut_by": s.heroes[1].given_name(), "cut_day": 1, "diary": [
		{"day": 1, "lines": ["Floor 2. One short.", "I keep turning to tell Gaso something.", "The Master does not bleed."]}]}
	main._open_dossier(h.hero_id)
	main.dossier._tab = "story"
	main.dossier.refresh()
	await scroll_to("Read their diary")
	await shot("page_asks")
	main.dossier._reading = true
	main.dossier.refresh()
	await scroll_to("")
	await shot("page_diary")


## Brings the button with these words, or else the last thing of the section before "Who they are", into the picture.
func scroll_to(words: String) -> void:
	for i: int in 5:
		await tree.process_frame
	for c: Node in main.dossier.find_children("*", "Label", true, false) + main.dossier.find_children("*", "Button", true, false):
		var t: String = str(c.get("text"))
		if t == (words if words != "" else "Who they are"):
			var p: Node = c.get_parent()
			while p != null and not p is ScrollContainer:
				p = p.get_parent()
			if p != null:
				(p as ScrollContainer).ensure_control_visible(c)


func _sill() -> void:
	main.dossier.dismiss()
	main.crowd.selected = ""
	main.hud.visible = false
	var row: Array = []
	for i: int in 12:
		row.append({"floor": i + 1, "thing": "a thing"})
	s.heroes[3].selves = {"things": row}
	s.clock.hours += 1
	for i: int in 5:
		main.crowd._process(0.02)
		await tree.process_frame
	await look("sill", CitadelCrowd.SILL + Vector3(0, 0, -2.5), 9.0)
	await look("yard", Vector3(-3, 0, 12), 32.0)


## Patched cloth, seen from the front, and somebody laughing with somebody turning to look.
func _worn() -> void:
	main.hud.visible = false
	var h: HeroData = s.heroes[0]
	var o: HeroData = s.heroes[1]
	h.visual.erase("left")
	h.selves = {"patches": 3, "laughed": s.clock.hours + 1}
	s.clock.hours += 1
	for one: HeroData in s.heroes:
		one.activity = "Talk"
		one.selves.erase("ill")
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
	main.crowd._lived = 0.5
	main.camera.goal_focus = at + Vector3(0, 0, -4.5)
	main.camera.goal_distance = 10.0
	main.camera.snap()
	for i: int in 30:
		main.crowd._lived = 0.5
		main.crowd._process(0.0)
		await tree.process_frame
	print("SHOTS laughing=", main.crowd._laughing, " id=", h.hero_id, " label=", main.crowd._laugh.visible if main.crowd._laugh != null else "none", " do=", main.crowd.actors[h.hero_id]["do"], " at ", main.crowd._laugh.position if main.crowd._laugh != null else Vector3.ZERO)
	await shot("patched")
