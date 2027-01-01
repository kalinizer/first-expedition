extends RefCounted
var tree: SceneTree
var eye: Camera3D
var show: LiveFigures

## items: [layers, palette row, options, size, looking which way]
func _sheet(items: Array, columns: int, wide: float, high: float, size: float, path: String, state: String = "idle") -> void:
	eye.size = size
	var up: Vector3 = Vector3.FORWARD / sin(-eye.rotation.x)
	var rows: int = ceili(items.size() / float(columns))
	for i: int in 30:
		show.begin()
		for n: int in items.size():
			var one: Array = items[n]
			var at: Vector3 = Vector3((n % columns - (columns - 1) * 0.5) * wide, 0, 0) - up * ((n / columns - (rows - 1) * 0.5) * high)
			show.add([path, n], one[0], one[1], at, state, i / 60.0, one[4], 1.0 / 60.0, 0.0, 0.0, 0.0, one[3], one[2])
		show.finish(1.0 / 60.0)
		eye.position = eye.basis.y * 0.75 + eye.basis.z * 40.0
		await tree.process_frame
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(path)

## Everything a life can leave on somebody, one thing at a time, and a dead friend's weapon.
func _marked(man: HeroData, woman: HeroData, out: String) -> void:
	var items: Array = []
	for h: HeroData in [man, woman]:
		for mark: String in ["old_scar", "weak_grip", "burn_scars", "short_breath", "limp"]:
			h.lasting_marks.assign([mark])
			items.append([ModularSpriteAssembler.hero_layers(h.visual, 1, false, false), Palettes.hero_row(h.visual), Carriage.opts(h), 1.0, Vector2(0.15, 1).normalized()])
		h.lasting_marks.clear()
		h.weapon.merge({"owner": "Somebody Gone", "owner_id": "gone", "worn_by": {"trim": 1 if h == man else 3}}, true)
		items.append([ModularSpriteAssembler.hero_layers(h.visual, 1, false, false), Palettes.hero_row(h.visual), Carriage.opts(h), 1.0, Vector2(0.15, 1).normalized()])
	await _sheet(items, 6, 1.5, 2.5, 5.0, out + "/marked.png")

func run(t: SceneTree, out: String) -> void:
	tree = t
	eye = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.rotation.x = -deg_to_rad(MasterCamera.PITCH)
	eye.far = 200.0
	tree.root.add_child(eye)
	eye.current = true
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("aeb6c2")
	tree.root.add_child(env)
	show = LiveFigures.new()
	tree.root.add_child(show)
	var s: GameSession = TheftTrialRun.begun(6, 11, false, [] as Array[String])
	s.citadel.gold = 90000
	for i: int in 12:
		s.summon("normal")
	var people: Array = []
	var round: Array = []
	var women: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.visual["body"] == "slim")
	var men: Array = s.heroes.filter(func(h: HeroData) -> bool: return h.visual["body"] != "slim")
	print("FOE bodies ", s.heroes.map(func(h: HeroData) -> String: return str(h.visual["body"])))
	for h: HeroData in men.slice(0, 5) + women.slice(0, 5):
		var one: Array = [ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false, false), Palettes.hero_row(h.visual), Carriage.opts(h), 1.0]
		if people.size() < 10:
			people.append(one + [Vector2(0.35, 1).normalized()])
		if round.size() < 8 and (h == men[0] or (not women.is_empty() and h == women[0])):
			for way: Vector2 in [Vector2.DOWN, Vector2(1, 1).normalized(), Vector2.RIGHT, Vector2.UP]:
				round.append(one + [way])
	await _sheet(people, 5, 1.6, 2.5, 5.0, out + "/heroes.png")
	await _sheet(round, 4, 1.9, 2.5, 5.0, out + "/heroes_round.png")
	await _marked((men + women)[0], (women + men)[0], out)
	var atlas: Array = s.atlas
	var ready: Array = []
	var tempers: Array = Carriage.STANDS.keys()
	for i: int in 10:
		var h: HeroData = MoebiusSummoner.summon(9100, "Standard", "normal", 3 + i * 7, atlas)
		h.personality_traits.assign([tempers[i % tempers.size()]] if tempers[i % tempers.size()] != "" else [])
		ready.append([ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false, false), Palettes.hero_row(h.visual), Carriage.opts(h), 1.0, Vector2(0.9, 0.35).normalized()])
	await _sheet(ready, 5, 1.55, 2.5, 5.0, out + "/heroes_ready.png", "ready")
	# Everything there is to wear, on a man and on a woman
	for state: String in ["idle", "ready"]:
		var worn: Array = []
		for slim: String in ["", "_slim"]:
			for c: String in ["robe", "dress", "tunic", "coat", "rags", "leather"]:
				var who: HeroData = s.heroes[worn.size() % s.heroes.size()]
				var main: String = {"robe": "main_staff", "dress": "main_wand", "tunic": "main_spear", "coat": "main_sword"}.get(c, "")
				worn.append([["body_" + c + slim, "head_long"] + ([main] if main != "" else []), Palettes.hero_row(who.visual.merged({"cloth": (worn.size() * 2 + 2) % 8}, true)), {"cut": Carriage.cut(who)}, 1.0, Vector2(0.45, 1).normalized()])
				worn[-1][0] = Array(worn[-1][0], TYPE_STRING, "", null)
		await _sheet(worn, 6, 1.32, 2.5, 5.0, out + "/clothes_%s.png" % state, state)
	if OS.get_cmdline_user_args().has("people"):
		return
	var foes: Array = []
	var seen: Dictionary = {}
	for kind: String in Tables.table("floors_1_20")["monsters"]:
		var parts: Array[String] = ModularSpriteAssembler.monster_layers(ModularSpriteAssembler.looks_of(kind, 1))
		if parts.is_empty() or seen.has(str(parts)):
			continue
		seen[str(parts)] = true
		print("FOE ", kind, " ", parts, " size ", MonsterFactory.row(kind).get("size", 1.0))
		foes.append([parts, Palettes.foe_row(kind, 1), {}, 1.0, Vector2(0.35, 1).normalized(), kind])
	print("FOES ", foes.size())
	for part: int in ceili(foes.size() / 15.0):
		await _sheet(foes.slice(part * 15, part * 15 + 15), 5, 2.6, 2.8, 8.8, out + "/monsters_%d.png" % (part + 1))
