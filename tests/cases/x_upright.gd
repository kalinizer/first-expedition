extends TestCase
## Item 36: a fight held upright in one hand. Everything a thumb needs is at the bottom and nothing covers anything else. And the plate of a hint is
## never taller than its words.


func title() -> String:
	return "a fight held upright, and a hint that does not grow"


func run() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var root: Window = tree.root
	var was: Vector2i = root.size
	var kept: GameSession = GameState.session
	var scale: float = root.content_scale_factor
	root.content_scale_factor = 1.0
	for shape: Vector2i in [Vector2i(400, 866), Vector2i(890, 420)]:
		root.size = shape
		var s: GameSession = account(91)
		calm(s)
		s.floors_cleared = 9
		s.start_expedition(10, ids(s), s.heroes[0].hero_id)
		GameState.session = s
		var view: ArenaView = ArenaView.new()
		var hud: CombatHUD = CombatHUD.new()
		root.add_child(hud)
		view.sim = s.raid
		hud.open(s.raid, view)
		for i: int in 4:
			await tree.process_frame
		var screen: Rect2 = Rect2(Vector2.ZERO, hud.size)
		var all: Array[Control] = [hud._cards, hud._right, hud._boss, hud._pause, hud._evac, hud._speed, hud._clock]
		for c: Control in all:
			check(screen.grow(1.0).encloses(c.get_rect()), "%s: %s is on the screen" % [shape, c.get_rect()])
		for i: int in all.size():
			for j: int in range(i + 1, all.size()):
				if all[i].visible and all[j].visible:
					check(not all[i].get_rect().grow(-2.0).intersects(all[j].get_rect().grow(-2.0)), "%s: %s and %s stand beside each other" % [shape, all[i].get_rect(), all[j].get_rect()])
		if shape.y > shape.x:
			check(hud._right.position.y > hud.size.y * 0.72, "the orders are where a thumb is")
		hud.flash_reason("short")
		await tree.process_frame
		hud.flash_reason("A long line that says at some length why this cannot be done now, and what would have to happen first before anybody could even think of it again, Master.")
		for i: int in 3:
			await tree.process_frame
		check(hud._hint.size.y < 110.0, "a long line is a few lines high and not the whole screen (%.0f)" % hud._hint.size.y)
		hud.queue_free()
		view.free()
		await tree.process_frame
	GameState.session = kept
	root.size = was
	root.content_scale_factor = scale
	finished = true
