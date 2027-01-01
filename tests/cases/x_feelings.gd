extends TestCase
## Faces in a fight have a reason, heads and eyes turn to it, and the picture the shader reads is the same as the shapes of the models.


func run() -> void:
	_reasons()
	_deaths()
	_heads()
	_map()
	_turned()
	_home()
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


## At home every face has its reason in what happened to that person.
func _home() -> void:
	var f: HomeFeelings = HomeFeelings.new()
	var h: HeroData = HeroData.new()
	h.hero_id = "a"
	h.loyalty = 80.0
	h.hunger = 0.0
	h.fatigue = 0.0
	h.stress = 10.0
	var all: Dictionary = {"a": {"pos": Vector3.ZERO, "path": [], "do": "stand"}, "b": {"pos": Vector3(2, 0, 0), "path": [Vector3.ONE], "do": "walk"}, "c": {"pos": Vector3(0, 1, 2), "path": [], "do": "talk"}}
	var see: Callable = func(more: Dictionary = {}) -> Dictionary:
		var o: Dictionary = {}
		f.face(h, all, {"doing": "stand", "state": "idle"}.merged(more, true), o)
		return o
	check(see.call().is_empty(), "nothing happened: a calm face, looking ahead")
	same(see.call({"doing": "hammer"})["mood"], "grim", "hard work shows")
	same(see.call({"doing": "sleep"}), {}, "who sleeps looks at nobody")
	same(see.call({"sorrow": true})["mood"], "sad", "grief goes about with them")
	h.stress = 80.0
	same(see.call()["mood"], "worried", "and so does too much of everything")
	h.stress = 10.0
	h.persistent_injuries.assign(["cut"])
	h.injury_grade = {"cut": Wounds.GRAVE}
	var winces: int = 0
	for i: int in 110:
		f.now = i * 0.1
		winces += int(see.call().get("mood", "") == "hurt")
	check(winces > 4 and winces < 16, "a grave wound is felt now and then", str(winces))
	h.injury_care = {"cut": true}
	check(not HomeFeelings.hurts(h), "and no longer once somebody has seen to it")
	# The hand from above
	f.now = 100.0
	f.lay_hand("a")
	check(not see.call().has("up"), "a touch takes a moment")
	f.now = 100.5
	var o: Dictionary = see.call()
	check(float(o["up"]) > 0.5 and o["eyes"] == 0.0 and o["mood"] == "warm", "then they look up, and know the hand", str(o))
	check(not see.call({"state": "chop"}).has("up"), "but not in the middle of a blow")
	h.loyalty = 10.0
	same(see.call()["mood"], "angry", "who has learned to hate it shows that")
	f.now = 104.0
	check(not see.call().has("up"), "and turns away again")
	var ups: int = 0
	for i: int in 300:
		f.now = 110.0 + i * 0.1
		ups += int(see.call({"selected": true}).has("up"))
	check(ups > 40 and ups < 150, "while the page is open they look up now and then, and do not stare", str(ups))
	same(see.call({"lifted": true})["mood"], "shocked", "carried off: fright")
	# Each other
	f.now = 200.0
	h.loyalty = 50.0
	o = see.call({"speaker": "c", "talks": true})
	check(absf(float(o["eyes"])) < 0.01 and float(o["up"]) > 0.2 and o["mood"] == "warm", "one looks at whoever speaks, up a step too", str(o))
	check(see.call({"speaker": "b"}).has("eyes") and not see.call({"speaker": "a"}).has("eyes"), "others near by look as well, the speaker not at themselves")
	f.look_about(all, [{"type": "bonded", "a": "a", "b": "b"}])
	o = see.call()
	check(o["mood"] == "glad" and absf(float(o["eyes"]) - PI / 2.0) < 0.01, "a friend goes by: eyes after them, and a smile", str(o))
	f.look_about(all, [{"type": "sworn_enemies", "a": "b", "b": "a"}])
	o = see.call()
	check(o["mood"] == "angry" and absf(float(o["eyes"]) + PI / 2.0) < 0.01, "a foe: the other way", str(o))
	f.look_about(all, [{"type": "sworn_enemies", "a": "b", "b": "a", "settled": true}])
	check(see.call().is_empty(), "until it is settled")
	all["b"]["pos"] = Vector3(20, 0, 0)
	f.look_about(all, [{"type": "bonded", "a": "a", "b": "b"}])
	check(see.call().is_empty(), "twenty metres off is not near")
	for m: String in ["sad", "glad", "warm", "angry", "hurt", "worried", "tired", "grim", "shocked"]:
		check(LiveFigures.FACES.has(m), "a face for " + m)
