extends "res://tests/cases/TestCase.gd"
## The phone buzzes for four things and no others, and both switches in Settings are obeyed and kept.


func title() -> String:
	return "Vibration and camera shake"


func run() -> void:
	var g: Node = suite.root.get_node("GameState")
	var old: String = g.slot
	var was: GameSession = g.session
	var path: String = Sound.settings_path
	g.slot = "user://suite_buzz_%d.sav" % OS.get_process_id()
	Sound.settings_path = "user://suite_buzz_%d.cfg" % OS.get_process_id()
	IronmanSerializer.erase(g.slot)
	g.session = null
	same([Buzz.on, MasterCamera.shaking], [true, true], "both are on until somebody says otherwise")
	var main: Node = (load("res://Main.tscn") as PackedScene).instantiate()
	suite.root.add_child(main)
	await _wait()
	_find(main, "Begin").pressed.emit()
	await _wait()

	Buzz.felt = ""
	g.summon("normal")
	same(Buzz.felt, "arrival", "somebody arriving is felt")
	for i: int in 4:
		g.summon("normal")
	calm(g.session)
	await _fight(main, g)
	await _switches(main)

	main.queue_free()
	await _wait()
	Buzz.on = true
	MasterCamera.shaking = true
	g.paused = false
	g.session = was
	IronmanSerializer.erase(g.slot)
	DirAccess.remove_absolute(Sound.settings_path)
	g.slot = old
	Sound.settings_path = path
	finished = true


func _wait(frames: int = 5) -> void:
	for i: int in frames:
		await suite.process_frame


func _find(n: Node, text: String) -> Button:
	for b: Node in n.find_children("*", "Button", true, false):
		if (b as Button).text == text:
			return b
	return null


## What is felt when this happens, with nothing felt just before.
func _after(what: Callable) -> String:
	Buzz._until = 0
	Buzz.felt = ""
	what.call()
	return Buzz.felt


func _fight(main: Node, g: Node) -> void:
	main.open_screen("expedition")
	await _wait()
	_find(main, "Open the door").pressed.emit()
	await _wait()
	var sim: CombatSimulator = main.arena.sim
	var mine: CombatUnit = sim.living(0)[0]
	var foe: CombatUnit = sim.living(1)[0]
	g.paused = false
	sim.ctl.ce = 100.0
	same(_after(func() -> void: g.rally_flare(mine.pos)), "order", "an order that is taken is felt")
	same(_after(func() -> void: g.rally_flare(mine.pos)), "", "a refused one is not")
	g.session.citadel.gems = 500
	same(_after(func() -> void: g.buy_in_raid("nerve_draught", mine.pos)), "", "and buying something is not an order")
	g.paused = true                                      # nothing else happens while the rest is tried

	var blow: Dictionary = {"t": "hurt", "uid": mine.uid, "by": foe.uid, "amount": 1, "part": "torso", "from": Vector2.RIGHT, "heavy": false}
	same(_after(func() -> void: main.arena._react(blow)), "", "a scratch is not felt")
	same(_after(func() -> void: main.arena._react(blow.merged({"heavy": true}, true))), "blow", "a heavy blow is")
	same(_after(func() -> void: main.arena._react(blow.merged({"amount": ceili(mine.max_hp * Buzz.HEAVY)}, true))), "blow", "and so is a fifth of their health at once")
	Buzz.felt = ""
	main.arena._react(blow.merged({"heavy": true}, true))
	same(Buzz.felt, "", "a second one right after is left out")
	main.arena._react({"t": "hero_die", "uid": mine.uid})
	same(Buzz.felt, "death", "but a death never is")
	same(_after(func() -> void: main.arena._react({"t": "hit", "uid": foe.uid, "by": mine.uid, "amount": 999, "from": Vector2.RIGHT, "crit": true})), "", "what yours do to others is not felt")
	sim.replaying = true
	same(_after(func() -> void: main.arena._react({"t": "hero_die", "uid": mine.uid})), "", "nor a death watched again")
	sim.replaying = false
	Buzz.on = false
	same(_after(func() -> void: main.arena._react({"t": "hero_die", "uid": mine.uid})), "", "and switched off nothing is")
	Buzz.on = true


## How far a full shake and a blow's kick move the camera.
func _moved(main: Node) -> Array[bool]:
	var camera: MasterCamera = main.camera
	camera.shake = 0.0
	camera._place()
	var still: Vector3 = camera.position
	await suite.process_frame
	camera.shake = 1.0
	camera._place()
	var shook: bool = not camera.position.is_equal_approx(still)
	camera.shake = 0.0
	var focus: Vector3 = camera.focus
	main.arena._kick(Vector2.RIGHT, 0.5)
	var kicked: bool = not camera.focus.is_equal_approx(focus)
	camera.focus = focus
	return [shook, kicked]


func _switches(main: Node) -> void:
	main.camera.set_process(false)
	same(await _moved(main), [true, true] as Array[bool], "the camera shakes and is kicked by blows")
	var settings: SettingsOverlay = SettingsOverlay.new()
	main.root_control.add_child(settings)
	await _wait()
	for name: String in ["Camera shake", "Vibration"]:
		var row: Array[Node] = settings.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).text == name)
		same(row.size(), 1, "Settings offers %s" % name.to_lower())
		(row[0].get_parent().get_child(1) as Button).pressed.emit()
	same([MasterCamera.shaking, Buzz.on], [false, false], "one press turns each off")
	same(await _moved(main), [false, false] as Array[bool], "then neither moves it")
	MasterCamera.shaking = true
	Buzz.on = true
	SettingsOverlay.load_client()
	same([MasterCamera.shaking, Buzz.on], [false, false], "and the choice is kept with the other settings")
	settings.queue_free()
	await _wait()
	var presets: ConfigFile = ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var android: Array = Array(presets.get_sections()).filter(func(id: String) -> bool: return str(presets.get_value(id, "platform", "")) == "Android")
	check(android.size() == 2 and android.all(func(id: String) -> bool: return bool(presets.get_value(id + ".options", "permissions/vibrate", false))), "Android is asked for leave to vibrate")
