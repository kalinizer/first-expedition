class_name LossShotsRun extends RefCounted
## The body of tests/LossShots.gd, apart because it names project classes.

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

	# A real fight in which one falls carrying out an order, and the floor is then won
	s = TestCase.raid(93)
	gs.session = s
	for i: int in 80:                      # past the 3 s the order below is set back
		s.raid.tick()
	var first: CombatUnit = s.raid.in_it(0)[0]
	var friend: CombatUnit = s.raid.in_it(0)[1]
	s.bonds.bind(friend.hero, first.hero, "bonded", "Shared Work", "")
	s.raid.record["orders"] = [{"at": s.raid.time - 3.0, "what": "arrow", "uids": [first.uid], "refused": []}]
	s.raid._kill_hero(first, "goblin")
	for m: CombatUnit in s.raid.in_it(1):
		m.dead = true
	s.raid.next_wave = s.raid.bp.enemy_squad_definitions.size()
	for i: int in 900:
		if s.raid.outcome != "":
			break
		s.raid.tick()
	s.finish_expedition()
	var dead: Array = s.report["dead"]
	var id: String = dead[0]["id"]
	main._dress_citadel()

	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	tree.root.add_child(layer)
	var page: FarewellPage = FarewellPage.make(dead)
	layer.add_child(page)
	await shot("farewell")
	s.speak_for(id, Burial.speakers(s, id)[0])
	page._show()
	await shot("farewell_spoken")
	page.queue_free()
	s.report = {}
	s.decision = {}

	var lost: LostPage = LostPage.new()
	lost.index = 0
	layer.add_child(lost)
	await shot("lost")
	await bottom(lost, "lost_foot")
	for c: Node in lost.find_children("*", "Button", true, false):
		if (c as Button).text == "Name a place for them":
			var p: Node = c.get_parent()
			while p != null and not p is ScrollContainer:
				p = p.get_parent()
			(p as ScrollContainer).ensure_control_visible(c)
	await shot("lost_place")
	lost.queue_free()

	var roster: RosterOverlay = RosterOverlay.new()
	layer.add_child(roster)
	await shot("work_list")
	await bottom(roster, "work_list_foot")
	roster.queue_free()

	# One person who carries as much as a page can be asked to
	var h: HeroData = s.heroes[0]
	h.hero_name = "Bartholomew Vantanabe"
	h.hero_class = "Siege Engineer Adept"
	h.nick = "Tall Order"
	h.nick_why = "boss"
	h.first_order = {"text": "go and drill", "day": 1}
	h.carried_by = s.heroes[1].hero_id
	h.changed = {"kind": "wrap", "day": 2}
	h.wears = {"id": id, "name": "Gaso", "thing": "scarf", "visual": dead[0]["visual"]}
	main._open_dossier(h.hero_id)
	main.dossier._tab = "story"
	main.dossier.refresh()
	await shot("person")
	h.hero_name = "Mira Oto"
	h.hero_class = "Novice"
	main.dossier.refresh()
	await shot("person_short")
	main.dossier.dismiss()
	main.crowd.selected = ""

	# And at home: the wrap, the scarf, the sign, what was left half done
	s.name_place(id, "yard")
	var f: Dictionary = s.memorial.of(id)
	f["work"] = {"at": "smithy", "thing": "a blade still without its grip", "by": "", "by_name": ""}
	s.clock.hours += 1
	main.hud.visible = false
	main.crowd.settle()
	await tree.process_frame
	main.crowd.settle()
	await look("sign", CitadelCrowd.SPOTS["Train"][0][0], 12.0)
	await look("work", CitadelCrowd.SPOTS["Craft"][0][0], 12.0)
	await look("worn", main.crowd.position_of(h.hero_id), 11.0)
	s.mourning.clear()
	s.clock.hours += 1
	for o: HeroData in s.heroes:
		o.activity = "Talk"
	main.crowd.settle()
	for i: int in 10:
		main.crowd._process(0.02)
		await tree.process_frame
	var who: Dictionary = main.crowd.actors[h.hero_id]
	who["look"] = Vector2(0.2, 1)
	who["face"] = who["look"]
	await look("worn_alone", main.crowd.position_of(h.hero_id) + Vector3(0, 0, -3.5), 9.0)
	(main.crowd._wraps[h.hero_id] as MeshInstance3D).material_override.albedo_color = Color.RED
	(main.crowd._scarves[h.hero_id] as MeshInstance3D).material_override.albedo_color = Color.BLUE
	await look("rings", main.crowd.position_of(h.hero_id) + Vector3(0, 0, -3.5), 9.0)
	for one: String in main.crowd.actors:
		var at: Dictionary = main.crowd.actors[one]
		print("SHOTS at ", s.hero(one).given_name(), " pos=", at["pos"], " spot=", at["spot"], " do=", at["do"], " carried_by=", s.hero(one).carried_by, " goal=", at["goal"], " act=", s.hero(one).activity)


## The same page with every list on it run to its end.
func bottom(of: Node, name: String) -> void:
	for i: int in 5:
		await tree.process_frame
	for c: Node in of.find_children("*", "ScrollContainer", true, false):
		(c as ScrollContainer).scroll_vertical = 100000
	await shot(name)


func look(name: String, focus: Vector3, far: float) -> void:
	main.camera.goal_focus = focus
	main.camera.goal_distance = far
	main.camera.side_shift = 0.0
	main.camera.snap()
	for i: int in 10:
		main.crowd._process(0.02)
		await tree.process_frame
	await shot(name)


func shot(name: String) -> void:
	for i: int in 40:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("SHOTS saved ", name)
