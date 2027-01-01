extends TestCase
## Which drawing of a blow is shown, and which way the dead go down.


func title() -> String:
	return "A blow is chosen by the body that strikes it"


func run() -> void:
	_blows()
	_falls()
	_shown()
	_known()
	await _heavy()
	finished = true


func _blows() -> void:
	var all: Dictionary = {"weapon_swing": 1, "back_cut": 1, "low_cut": 1, "attack": 1, "pole_sweep": 1, "pole_high": 1, "chop": 1}
	var at: Dictionary = {"weapon_swing": Vector3(-1, 1.4, 0), "back_cut": Vector3(1, 1.3, 0), "low_cut": Vector3(-1, 0.8, 0)}
	var coils: Callable = func(clip: String) -> Vector3: return at.get(clip, Vector3.ZERO)
	same(Blows.choose("weapon_swing", all, "body", Vector3(0.9, 1.2, 0.1), "weapon_swing", coils), "back_cut", "an arm that ended on the left comes back from the left")
	same(Blows.choose("weapon_swing", all, "body", Vector3(-0.9, 1.3, 0.1), "back_cut", coils), "weapon_swing", "and the other way round")
	same(Blows.choose("weapon_swing", all, "leg_l", Vector3(-0.7, 1.1, 0.1), "", coils), "low_cut", "a blow at the leg goes low")
	check(Blows.choose("weapon_swing", all, "head", Vector3(-1, 0.8, 0), "", coils) != "low_cut", "and never at the head")
	same(Blows.choose("weapon_swing", {"weapon_swing": 1}, "leg_l", Vector3.ZERO, "weapon_swing", coils), "weapon_swing", "a body with one drawing shows that")
	same(Blows.choose("shoot", all, "head", Vector3.ZERO, "", coils), "shoot", "an archer has nothing to choose")
	same(Blows.choose("attack", all, "head", Vector3.ZERO, "", coils), "pole_high", "a spear goes high for a head")
	var wrong: Array = []
	for act: String in Blows.ALSO:
		for clip: String in Blows.ALSO[act]:
			if not (Blows.SUITS.has(clip) and LiveFigures.REACHES.has(clip) and LiveFigures.STRIKES.has(clip)):
				wrong.append(clip)
	check(wrong.is_empty(), "every drawing is known wherever it has to be", str(wrong))


func _falls() -> void:
	var all: Dictionary = {"death": 1, "death_front": 1, "death_side_l": 1, "death_side_r": 1, "death_knees": 1}
	same(Blows.fall(all, 0.2, false)[0], "death_front", "struck from behind, on the face")
	same(Blows.fall(all, 3.0, false)[0], "death", "from the front, on the back")
	same(Blows.fall(all, 1.5, false)[0], "death_side_l", "from their right, to the left")
	same(Blows.fall(all, -1.5, true)[0], "death_side_r", "and the other way round")
	same(Blows.fall(all, 0.2, true)[0], "death_knees", "some only sink down")
	same(Blows.fall({"death": 1}, 0.2, true)[0], "death", "a body with one drawing falls on its back")


## Whatever somebody's weapon does, the body that holds it has a drawing for it.
func _known() -> void:
	var wrong: Array = []
	for k: String in Tables.table("floors_1_20")["monsters"]:
		var row: Dictionary = Tables.table("floors_1_20")["monsters"][k]
		var layers: Array[String] = ["body_leather", "head_beard"]
		if not (row.get("layers", []) as Array).is_empty():
			layers.assign(row["layers"])
		if str(row.get("anim", "")) != "" and LiveFigures.act_of(LiveFigures.kind_of(layers), row["anim"], layers) == "idle":
			wrong.append([k, row["anim"]])
	check(wrong.is_empty(), "nobody stands idle while they strike", str(wrong))


## The blade, not the nose, ends up at whoever is struck, whichever drawing it is.
func _shown() -> void:
	var wrong: Array = []
	var people: LiveFigures = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(people)
	var layers: Array[String] = ["body_leather", "head_beard", "main_sword"]
	var seen: Dictionary = {}
	for part: String in ["body", "leg_l", "body", "head", "arm_r", "leg_r"]:
		people.begin()
		people.add("one", layers, 0, Vector3.ZERO, "ready", 0.0, Vector2(0, 1), 0.016)
		people.begin_blow("one", "weapon_swing", layers, part)
		var b: LiveFigures.Body = people._bodies["one"]
		seen[b.blow[1]] = true
		var p: Vector3 = people.reach("one", "weapon_swing", layers)
		if p.z < 1.0 or absf(atan2(p.x, p.z)) > 0.5:
			wrong.append([b.blow[1], p])
		for i: int in 30:
			people.add("one", layers, 0, Vector3.ZERO, "weapon_swing", i * 0.02, Vector2(0, 1), 0.016)
		if b.act != b.blow[1]:
			wrong.append([b.act, b.blow[1]])
		people.finish(0.016)
	check(wrong.is_empty(), "what was chosen is shown, and lands in front", str(wrong))
	check(seen.size() >= 2, "more than one drawing in six blows: %s" % [seen.keys()])
	people.free()


## A heavy blow is announced for a second and a half. The weapon comes down when it hurts, not at the beginning of that.
func _heavy() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var s: GameSession = TheftTrialRun.begun(6, 11, false, [] as Array[String])
	var sim: CombatSimulator = s.raid
	tree.root.get_node("GameState").session = s
	var view: ArenaView = ArenaView.new()
	var eye: MasterCamera = MasterCamera.new()
	tree.root.add_child(eye)
	tree.root.add_child(view)
	view.set_process(false)
	view.open(sim, eye, TacticalSwipeOverlay.new())
	await tree.process_frame
	for kind: String in ["hobgoblin", "overlord", "frosttusk"]:
		for knocked: bool in [false, true]:
			var at: CombatUnit = sim.in_it(0)[0]
			sim._spawn(kind, at.pos + Vector2(1.6, 0))
			var u: CombatUnit = sim.units.back()
			u.set_state("weapon_swing", true)
			sim.telegraphs.clear()
			sim.events.clear()
			sim._telegraph({"uid": u.uid, "shape": "circle", "at": at.pos, "radius": 1.5, "left": 1.5, "total": 1.5, "power": 0.0}, [] as Array[CombatUnit])
			view._on_tick(sim)
			var up: float = 0.0           # how far into the drawing it is a tenth of a second before, and when it lands
			var lands: float = 0.0
			var early: float = 0.0
			var left: float = 1.5
			for i: int in 120:
				left -= 1.0 / 60.0
				u.state_time += 1.0 / 60.0
				if u.state_time > 0.45 and u.state == "weapon_swing":
					u.set_state("idle")
				if knocked and i == 30:
					sim.telegraphs.clear()
				for t: Dictionary in sim.telegraphs.duplicate():
					t["left"] = left
					if left <= 0.0:
						sim.telegraphs.erase(t)
				view._since_tick = 0.0
				var t: float = view._heavy_time(u, false, 1.0 / 60.0)
				if left > 0.2:
					early = maxf(early, t)
				elif left > 0.0:
					up = t
				elif lands == 0.0:
					lands = t
			if knocked:
				check(up < 0.0 and lands < 0.0 and not view._heavy.has(u.uid), "%s, knocked out of it, lets go of the blow" % kind)
			else:
				check(early < ArenaView.LANDS * 0.8, "%s holds the weapon up while the ground is marked (%.2f s in)" % [kind, early])
				check(absf(lands - ArenaView.LANDS) < 0.03, "and it comes down when it hurts (%.2f s in)" % lands)
			u.gone = true
			u.dead = true
	view.free()
	eye.free()
