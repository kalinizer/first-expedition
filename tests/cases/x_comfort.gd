extends TestCase
## Clear and comfortable, section K of docs/BUILD_LIST.md: the thumbs' side, less movement, and the rest of it.

const SMALL: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(740, 360)]


func title() -> String:
	return "Comfort: left hand, less movement, larger text, words, search, side by side, undo, tips"


func run() -> void:
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_comfort_%d.cfg" % OS.get_process_id()
	var g: Node = suite.root.get_node("GameState")
	var was: GameSession = g.session
	await _left_hand(g)
	await _less_movement()
	g.session = was
	UiKit.set_left_handed(false)
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	finished = true


func _wait(frames: int = 3) -> void:
	for i: int in frames:
		await suite.process_frame


func _port(at: Vector2i) -> SubViewport:
	var port: SubViewport = SubViewport.new()
	port.size = at
	suite.root.add_child(port)
	return port


## The row of Settings that says this, and its button.
func _row(page: Node, called: String) -> Button:
	for n: Node in page.find_children("*", "Label", true, false):
		if (n as Label).text == called:
			return n.get_parent().get_child(1) as Button
	return null


func _left_hand(g: Node) -> void:
	var s: GameSession = account(91)
	s.floors_cleared = 2
	g.session = s
	for at: Vector2i in SMALL:
		var port: SubViewport = _port(at)
		var hud: MasterCommandHUD = MasterCommandHUD.new()
		port.add_child(hud)
		await _wait()
		var right: Rect2 = hud._roster.get_global_rect()
		var map_right: Rect2 = hud._map.get_global_rect()
		var tower_right: float = hud._tower.get_global_rect().get_center().x - hud._orders.get_global_rect().get_center().x
		check(right.position.x > at.x / 2.0 and map_right.position.x < at.x / 2.0, "%dx%d: for the right hand the living stand right and the map left" % [at.x, at.y], "%s %s" % [right, map_right])
		UiKit.set_left_handed(true)
		await _wait()
		var left: Rect2 = hud._roster.get_global_rect()
		var map_left: Rect2 = hud._map.get_global_rect()
		near(left.position.x, at.x - right.end.x, "%dx%d: the living change sides, mirrored" % [at.x, at.y], 1.0)
		near(map_left.end.x, at.x - map_right.position.x, "%dx%d: so does the map" % [at.x, at.y], 1.0)
		check(hud._orb.position.x > at.x / 2.0, "%dx%d: and the fairy gives them the room" % [at.x, at.y], str(hud._orb.position))
		check(hud._tower.get_global_rect().get_center().x - hud._orders.get_global_rect().get_center().x < 0.0 and tower_right > 0.0, "%dx%d: the tray reads the other way round" % [at.x, at.y])
		hud.say("Floor 1 is goblins. Mostly. Drag from your people to where you want them.")
		await _wait()
		var said: Rect2 = hud._fairy_card.get_global_rect()
		check(said.end.x <= hud._orb.get_global_rect().position.x + 8.0 and said.position.x > left.end.x, "%dx%d: what she says stands beside her, clear of the living" % [at.x, at.y], str(said))
		for c: Control in hud._roster._rows.values().map(func(r: Array) -> Control: return r[1]):
			var face: Control = c.get_child(0)
			check(face.position.x < 10.0, "%dx%d: faces stand by the edge" % [at.x, at.y], str(face.position))
			break
		UiKit.set_left_handed(false)
		await _wait()
		same(hud._roster.get_global_rect(), right, "%dx%d: and back again exactly" % [at.x, at.y])
		port.queue_free()
		await _wait()
	var fight: GameSession = raid(91)
	g.session = fight
	var port: SubViewport = _port(Vector2i(1280, 720))
	UiKit.set_left_handed(true)
	var hud: CombatHUD = CombatHUD.new()
	port.add_child(hud)
	var view: ArenaView = ArenaView.new()
	view.place = ArenaSet.new()
	hud.open(fight.raid, view)
	await _wait()
	check(hud._right.get_global_rect().end.x < 640.0 and hud._cards.get_global_rect().position.x > 400.0, "in a fight the buttons stand under the left thumb and the cards to the right",
		"%s %s" % [hud._right.get_global_rect(), hud._cards.get_global_rect()])
	view.free()
	port.queue_free()
	UiKit.set_left_handed(false)
	await _wait()
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await _wait()
	check(_row(settings, "Left-handed") != null, "Settings offers the left hand")
	_row(settings, "Left-handed").pressed.emit()
	same(UiKit.left_handed, true, "one press changes sides")
	UiKit.left_handed = false
	SettingsOverlay.load_client()
	same(UiKit.left_handed, true, "and the choice is kept with the other settings")
	settings.queue_free()
	UiKit.set_left_handed(false)
	await _wait()


func _less_movement() -> void:
	var moving: bool = UiKit.motion
	var shaking: bool = MasterCamera.shaking
	UiKit.motion = true
	MasterCamera.shaking = true
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await _wait()
	var less: Button = _row(settings, "Less movement")
	check(less != null and less.text == "Off", "Settings offers less movement, off until asked")
	less.pressed.emit()
	same([UiKit.motion, MasterCamera.shaking], [false, false], "one press stills the panels and the camera")
	same([less.text, _row(settings, "Camera shake").text], ["On", "Off"], "and both rows say so")
	var panel: Control = Control.new()
	suite.root.add_child(panel)
	UiKit.slide_in(panel, Vector2(-40, 0))
	same([panel.offset_transform_enabled, panel.modulate.a], [false, 1.0], "a panel does not slide in, it is there")
	panel.queue_free()
	UiKit.motion = true
	MasterCamera.shaking = true
	SettingsOverlay.load_client()
	same([UiKit.motion, MasterCamera.shaking], [false, false], "and it is kept")
	settings.queue_free()
	UiKit.motion = moving
	MasterCamera.shaking = shaking
	await _wait()
