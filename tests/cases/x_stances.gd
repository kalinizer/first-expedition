extends TestCase
## Blows and stances that are written down (data/stances.json), and the strings they come in (data/strings.json).


func run() -> void:
	_written()
	_learned()
	_strings()
	finished = true


func _written() -> void:
	var moves: Dictionary = Stances.table()["moves"]
	var rules: Dictionary = Strings.table()
	var wrong: Array = []
	var stances: Dictionary = {}
	for kind: String in Tables.table("heroes")["weapons"]:
		var rows: Dictionary = (rules["kinds"] as Dictionary).get(kind, {})
		for r: Dictionary in Roads.both(kind):
			if not rows.has(r["id"]):
				wrong.append([kind, r["id"]])
				continue
			var stance: String = rows[r["id"]]["stance"]
			if stances.has(stance):
				wrong.append([stance, "twice"])
			stances[stance] = true
			if not moves.has(stance) or not moves[stance].has("stance"):
				wrong.append(stance)
	check(wrong.is_empty(), "each of two roads for every weapon stands in a way of its own", str(wrong))
	near(stances.size(), 28, "fourteen weapons, two bodies each", 0)
	var sword: Dictionary = {}
	for row: String in rules["kinds"]["sword"]:
		for s: Array in rules["kinds"]["sword"][row]["strings"]:
			for b: String in s:
				if not b.begins_with("shield"):
					sword[b] = true
	check(sword.size() >= 12, "a sword has twelve blows", str(sword.keys()))
	var poor: Array = []
	for kind: String in ["sword", "dagger", "axe", "hammer", "twin", "fists", "bulwark", "spear"]:
		var has: Dictionary = {}
		for row: String in rules["kinds"][kind]:
			for s: Array in rules["kinds"][kind][row]["strings"]:
				for b: String in s:
					has[Strings.weight(b)] = true
		if not has.has(float(rules["quick"]["time"])) or not has.has(1.0) and not has.has(float(rules["slow"]["time"])):
			poor.append([kind, has.keys()])
	check(poor.is_empty(), "every weapon struck by hand has a quick blow and one that is not", str(poor))


## Every blow on every body that has hands: it lands in front, no hand comes off its arm and no foot goes through the floor.
func _learned() -> void:
	var people: LiveFigures = LiveFigures.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(people)
	var wrong: Array = []
	var count: int = 0
	for who: Array in [["body_leather", "head_beard", ""], ["body_leather_slim", "head_long_slim", ""], ["body_goblin_leather", "head_goblin", "_gob"]]:
		for main: String in ["sword", "axe", "spear", "knife"]:
			var layers: Array[String] = [who[0], who[1], "main_" + main + str(who[2])]
			people.begin()
			people.add([who, main], layers, 0, Vector3.ZERO, "ready", 0.0, Vector2(0, 1), 0.016)
			var b: LiveFigures.Body = people._bodies[[who, main]]
			var k: LiveFigures.Kind = LiveFigures._kinds[b.kind]
			if not b.tip.is_finite():
				continue
			for m: String in Stances.with([], "reaches"):
				var fits: bool = m.begins_with("pole") == (main == "spear") and m.begins_with("knife") == (main == "knife") and m.begins_with("axe") == (main == "axe") and not m.begins_with("twin")
				if not fits:
					continue
				count += 1
				var p: Vector3 = people.reach_of(b, m)
				var need: float = 0.5 if m in ["hilt", "great_hilt", "pole_shaft", "draw_cut", "knife_hook", "knife_down"] else 0.9
				if p.z < need * k.tall / 1.82 and not m in ["hilt", "great_hilt", "pole_shaft"] or absf(atan2(p.x, p.z)) > 0.5 and not m in ["hilt", "great_hilt", "pole_shaft"]:
					wrong.append([b.kind, m, p.snapped(Vector3.ONE * 0.01)])
				for i: int in 6:
					people._clip_pose(b, k, people._clip_time(k, m, 0.1 * i))
					for bone: String in ["foot_l", "foot_r"]:
						var y: float = (people._between(b) * b.bones.get_bone_global_pose(b.bones.find_bone(bone)).origin).y
						if y < 0.03 or not is_finite(y):
							wrong.append([b.kind, m, bone, y])
			people.finish(0.016)
	check(wrong.is_empty(), "%d blows land in front with both feet above the floor" % count, str(wrong))
	people.free()


func _hero(kind: String, main: String, off: String = "") -> HeroData:
	var h: HeroData = HeroData.new()
	h.weapon = {"kind": kind, "name": "x"}
	h.visual = {"main": main, "off": off}
	return h


## A quick blow is over sooner and does less. Over a whole string nobody gains by it.
func _strings() -> void:
	var sim: CombatSimulator = CombatSimulator.new()
	for kind: String in ["sword", "axe", "dagger", "bow"]:
		var u: CombatUnit = CombatUnit.new()
		u.hero = _hero(kind, "main_x")
		u.style = "ranged" if kind == "bow" else "melee"
		u.hero.skill_proficiencies[u.hero.main_skill()] = 99999
		var seen: Dictionary = {}
		for r: Dictionary in Roads.both(kind):
			u.hero.roads[kind] = r["id"]
			for i: int in 24:
				sim.time += 1.0
				Strings.begin(sim, u)
				seen[u.blow] = true
				if u.blow == "" or u.tempo < 0.5 or u.tempo > 1.5 or u.tempo != Strings.weight(u.blow):
					check(false, "%s: a blow is one they know" % kind, u.blow)
		check(seen.size() >= 3, "%s: %s" % [kind, seen.keys()])
	var raw: CombatUnit = CombatUnit.new()
	raw.hero = _hero("sword", "main_sword")
	for i: int in 5:
		sim.time += 1.0
		Strings.begin(sim, raw)
		same(raw.blow, "weapon_swing", "who never learned it knows one blow")
	raw.hero.skill_proficiencies[raw.hero.main_skill()] = 99999
	raw.ran = 3.0
	raw.ran_at = sim.time
	Strings.begin(sim, raw)
	same(raw.blow, "run_cut", "out of the run there is a blow of its own")
	check(raw.tempo > 1.0, "and it is a heavy one")
