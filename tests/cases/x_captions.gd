extends TestCase
## Captions for the sounds that matter in a fight: off until asked, words not colours, and clear of the thumb row.


func title() -> String:
	return "Captions for pain, death, a horn and something coming"


func run() -> void:
	_words()
	await _switch()
	await _fight()
	finished = true


func _words() -> void:
	same(Captions.on, false, "captions start off")
	same(Captions.word({"t": "hurt"}), "Pain", "a voice of pain")
	same(Captions.word({"t": "hero_die"}), "Death", "a death")
	same(Captions.word({"t": "horn"}), "Horn", "a horn")
	same(Captions.word({"t": "ambush"}), "Coming", "something coming")
	same(Captions.word({"t": "whiff"}), "", "a miss is not captioned")


func _switch() -> void:
	var path: String = Sound.settings_path
	Sound.settings_path = "user://suite_captions_%d.cfg" % OS.get_process_id()
	Captions.on = false
	var settings: SettingsOverlay = SettingsOverlay.new()
	suite.root.add_child(settings)
	await suite.process_frame
	var row: Array[Node] = settings.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).text == "Captions")
	same(row.size(), 1, "Settings offers captions")
	(row[0].get_parent().get_child(1) as Button).pressed.emit()
	same(Captions.on, true, "one press turns them on")
	Captions.on = false
	SettingsOverlay.load_client()
	same(Captions.on, true, "and the choice is kept with the other settings")
	settings.queue_free()
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = path
	Captions.on = false
	await suite.process_frame


func _fight() -> void:
	var g: Node = suite.root.get_node("GameState")
	var s: GameSession = raid(77)
	g.session = s
	for at: Vector2i in [Vector2i(1280, 720), Vector2i(640, 360)]:
		var port: SubViewport = SubViewport.new()
		port.size = at
		suite.root.add_child(port)
		var hud: CombatHUD = CombatHUD.new()
		port.add_child(hud)
		var view: ArenaView = ArenaView.new()
		view.place = ArenaSet.new()
		hud.open(s.raid, view)
		await suite.process_frame
		hud.caption("Pain")
		hud.caption("Horn")
		await suite.process_frame
		same(hud._captions.get_child_count(), 2, "%dx%d: captions can be shown" % [at.x, at.y])
		Captions.on = false
		hud._hear_fight(s.raid)
		same(hud._captions.get_child_count(), 2, "%dx%d: with the switch off a fight does not add more" % [at.x, at.y])
		Captions.on = true
		s.raid.events.append({"t": "hurt", "uid": s.raid.units[0].uid, "amount": 4, "heavy": false, "from": Vector2.RIGHT, "part": "chest", "by": 0})
		hud._hear_fight(s.raid)
		await suite.process_frame
		var words: Array[String] = []
		for c: Node in hud._captions.get_children():
			words.append(str((c.get_child(0) as Label).text))
		check(words.has("Pain"), "%dx%d: with the switch on a hurt is captioned" % [at.x, at.y], str(words))
		var cap: Rect2 = hud._captions.get_global_rect()
		var thumb: Rect2 = hud._right.get_global_rect()
		check(cap.has_area() and not cap.intersects(thumb), "%dx%d: captions stay off the thumb row" % [at.x, at.y], "%s vs %s" % [cap, thumb])
		check(cap.position.x <= 16.0, "%dx%d: and sit at the left edge" % [at.x, at.y], str(cap))
		check(cap.end.y < hud._cards.get_global_rect().position.y or not cap.intersects(hud._cards.get_global_rect()),
			"%dx%d: and do not cover the cards" % [at.x, at.y], str(cap))
		view.free()
		port.queue_free()
		Captions.on = false
		await suite.process_frame
