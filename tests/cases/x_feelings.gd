extends TestCase
## Faces in a fight have a reason, heads and eyes turn to it, and the picture the shader reads is the same as the shapes of the models.


func run() -> void:
	_reasons()
	_deaths()
	_heads()
	_map()
	_turned()
	finished = true


func _mood(f: Feelings, act: String, hp: float = 1.0, wind: float = 1.0, panic: bool = false, won: bool = false, dead: bool = false) -> Dictionary:
	var o: Dictionary = {}
	f.face(1, act, Vector2.ZERO, hp, wind, panic, won, dead, o)
	return o


func _reasons() -> void:
	var f: Feelings = Feelings.new()
	same(_mood(f, "idle").get("mood", ""), "", "nothing going on: a calm face")
	same(_mood(f, "chop")["mood"], "angry", "a blow is struck with anger")
	same(_mood(f, "shoot")["mood"], "grim", "and an arrow let go with set teeth")
	same(_mood(f, "ready", 0.3)["mood"], "worried", "somebody badly hurt is afraid")
	same(_mood(f, "ready", 1.0, 0.1)["mood"], "tired", "somebody out of breath looks it")
	same(_mood(f, "walk", 1.0, 1.0, true)["mood"], "shocked", "panic goes before everything")
	f.hurt(1)
	same(_mood(f, "ready")["mood"], "hurt", "pain shows")
	f.pass_time(Feelings.PAIN + 0.01, false)
	same(_mood(f, "ready")["mood"], "grim", "and goes again")
	f.ordered()
	check(float(_mood(f, "ready")["up"]) > 0.3 and not _mood(f, "chop").has("up"), "an order makes them look up, but nobody in the middle of a blow")
	same(_mood(f, "idle", 1.0, 1.0, false, true, false)["mood"], "glad", "a win without a loss is a good one")
	same(_mood(f, "idle", 1.0, 1.0, false, true, true)["mood"], "sad", "nobody cheers when somebody lies there")


func _deaths() -> void:
	var f: Feelings = Feelings.new()
	same(f.lost(Vector2(4, 0), [[1, Vector2.ZERO, false], [2, Vector2(50, 0), false]]), -1, "nobody was close to them: no name is called")
	check(not _mood(f, "ready").has("eyes"), "it takes a moment to see it")
	f.pass_time(0.5, false)
	f.pass_time(0.01, false)
	var o: Dictionary = _mood(f, "ready")
	check(absf(float(o["eyes"]) - PI / 2.0) < 0.01 and o["mood"] == "shocked", "then they look at the one who fell", str(o))
	check(not f._fell.has(2), "who is fifty metres off sees nothing")
	f.pass_time(Feelings.LOOKS, false)
	o = _mood(f, "ready")
	check(o["mood"] == "grim" and not o.has("eyes"), "and go on", str(o))
	same(f.lost(Vector2.ZERO, [[1, Vector2(3, 0), true], [2, Vector2(1, 0), true], [3, Vector2(0.5, 0), false]]), 2, "the nearest friend calls the name")
	for i: int in 40:
		f.pass_time(0.1, false)
	same(_mood(f, "ready")["mood"], "sad", "a friend carries it longer")
	for i: int in 600:
		f.pass_time(0.1, false)
	check(f._fell.is_empty(), "nothing is kept for ever")


## The eyes are there first, the head comes after, and neither turns further than a neck can.
func _heads() -> void:
	var people: LiveFigures = LiveFigures.new()
	suite.root.add_child(people)
	people.patient = false
	var layers: Array[String] = ["star", "body_coat"]
	var early: Vector2 = Vector2.ZERO
	var far: float = 0.0
	for i: int in 90:
		people.begin()
		people.add("a", layers, 0, Vector3.ZERO, "idle", i / 60.0, Vector2(0, 1), 1.0 / 60.0, 0.0, 0.0, 0.0, 1.0, {"eyes": 0.9, "up": 0.5, "mood": "angry"})
		people.finish(1.0 / 60.0)
		var m: Motion.State = people._bodies["a"].motion
		if i == 3:
			early = Vector2(m.glance.x, m.gaze)
		far = maxf(far, m.raised)
	var b: LiveFigures.Body = people._bodies["a"]
	check(early.x > 0.8 and early.y < 0.45, "the eyes go first", str(early))
	check(b.motion.gaze > 0.8 and absf(b.motion.glance.x) < 0.15, "then the head has turned and they look straight again", "%s %s" % [b.motion.gaze, b.motion.glance])
	check(absf(b.motion.raised - 0.5) < 0.05 and far < 0.6, "the head goes up, and not past it", str(far))
	check(b.feels[0] > 0.85, "and the face is angry", str(b.feels))
	people.free()


func _map() -> void:
	for called: String in ["star", "star_her"]:
		var k: LiveFigures.Kind = LiveFigures._kind(called)
		check(k.feels != null and k.feel_rows > 0, "%s: there is a picture of the faces" % called)
		var map: Image = k.feels.get_image()
		var worst: float = 0.0
		for p: String in k.shapes:
			if (k.pieces[p] as Array)[Mesh.ARRAY_CUSTOM1] == null:
				continue
			var which: PackedFloat32Array = k.pieces[p][Mesh.ARRAY_CUSTOM1]
			for f: int in LiveFigures.FACE_SHAPES.size():
				var to: PackedVector3Array = (k.shapes[p] as Dictionary).get(LiveFigures.FACE_SHAPES[f], PackedVector3Array())
				for i: int in range(0, to.size(), 7):
					var at: int = int(absf(which[i])) - 1
					var c: Color = map.get_pixel(at % 1024, at / 1024 + f * k.feel_rows)
					worst = maxf(worst, Vector3(c.r, c.g, c.b).distance_to(to[i]))
		check(worst < 0.0002, "%s: and it says what the models say, to a fifth of a millimetre" % called, str(worst))
	for mood: String in LiveFigures.FACES:
		same((LiveFigures.FACES[mood] as Array).size(), LiveFigures.FACE_SHAPES.size() + 1, "%s is complete" % mood)


## A finger that goes sideways over a card turns the person, a tap does not, and whoever was turned stays so when the card is made anew.
func _turned() -> void:
	var s: GameSession = GameSession.create(4812, "Standard")
	s.summon("normal")
	var h: HeroData = s.heroes[0]
	check(TurnedHero.can(h), "somebody finely made can be turned")
	var plate: HeroPlate = HeroPlate.make(h, Vector2(300, 400)).let_turn()
	suite.root.add_child(plate)
	plate.size = Vector2(300, 400)
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	plate._gui_input(down)
	var go: InputEventMouseMotion = InputEventMouseMotion.new()
	go.relative = Vector2(4, 0)
	plate._gui_input(go)
	check(plate.live == null, "a tap leaves the picture as it is")
	for i: int in 10:
		plate._gui_input(go)
	check(plate.live != null, "a drag brings them to life")
	var way: float = plate.live.room.turn
	plate._gui_input(go)
	check(absf(plate.live.room.turn - way) > 0.03, "and turns them")
	var kept: TurnedHero = plate.give_live()
	var next: HeroPlate = HeroPlate.make(h, Vector2(300, 400)).let_turn(kept)
	suite.root.add_child(next)
	check(next.live == kept and absf(next.live.room.turn - way) > 0.03, "a card made anew keeps them as they were turned")
	plate.free()
	next.free()
