extends RefCounted
## The work of Batch.gd.

const ACROSS: int = 12
## "moves": what each of them does, from the front and then from behind. This is where a neck, a wrist or a waist comes open.
const MOVES: Array = [["walk", 0.8], ["weapon_swing", 0.30], ["pole_high", 0.25], ["sit", 0.8], ["kneel", 0.8], ["death", 1.5]]
## What makes two people look alike, and how much. Dyes count less than hair, skin and the kind of face.
const SEEN: Dictionary = {"body": 6.0, "hair": 3.0, "hair_color": 3.0, "skin": 2.5, "kind": 2.0, "top": 2.0, "main": 2.5, "tails": 1.0, "cape": 1.0, "shoulders": 1.0, "under": 1.0, "harness": 0.5, "second": 0.5, "patch": 1.5, "circlet": 0.7, "beard": 1.5, "years": 1.0, "skin_mark": 0.7}


static func go(tree: SceneTree) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	tree.root.get_node("GameState").autosave = false
	var many: int = maxi(int(a[1]), int(a[3]) if a.size() > 3 else 0)
	var people: Array[HeroData] = []
	for i: int in many:                    # out of many accounts, as they are called, and risen as people rise
		var s: GameSession = GameSession.create(9000 + i / 12, "Standard") if i % 12 == 0 else people[-1].get_meta("home")
		var h: HeroData = MoebiusSummoner.summon(9000 + i / 12, "Standard", "normal" if i % 3 > 0 else "advanced", 300 + i, s.atlas)
		s._welcome(h, false)
		h.set_meta("home", s)
		people.append(h)
	_compare(people)
	if a[2] == "moves":                    # those in long coats and capes first: theirs is the cloth that gets among legs
		var loose: Callable = func(h: HeroData) -> int: return int(StarLook.of(h.visual, h.star_rank)[StarLook.place("tails")] > 0) + int(StarLook.of(h.visual, h.star_rank)[StarLook.place("cape")] > 0)
		var order: Array = range(people.size())
		order.sort_custom(func(i: int, j: int) -> bool: return loose.call(people[i]) * 1000 - i > loose.call(people[j]) * 1000 - j)
		var sorted: Array[HeroData] = []
		sorted.assign(order.map(func(i: int) -> HeroData: return people[i]))
		people = sorted
	var room: StarRoom = StarRoom.new()
	room.size = Vector2i(200, 330) if a[2] in ["whole", "moves"] else Vector2i(220, 240)
	tree.root.add_child(room)
	await tree.process_frame
	room.set_process(false)
	room.msaa_3d = Viewport.MSAA_2X
	room.people.patient = false
	var shown: int = int(a[1]) if a[2] != "moves" else int(a[1]) * ACROSS
	var sheet: Image = Image.create_empty(room.size.x * ACROSS, room.size.y * ceili(shown / float(ACROSS)), false, Image.FORMAT_RGBA8)
	for i: int in shown:
		sheet.blit_rect(await _one(tree, room, people[i] if a[2] != "moves" else people[i / ACROSS], a[2], i % ACROSS), Rect2i(Vector2i.ZERO, room.size), Vector2i(i % ACROSS, i / ACROSS) * room.size)
	sheet.save_png(a[0].path_join("batch_%s.png" % a[2]))
	print("saved")
	tree.quit()


static func _one(tree: SceneTree, room: StarRoom, h: HeroData, view: String, step: int = 0) -> Image:
	var layers: Array[String] = ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, false)
	var look: PackedByteArray = StarLook.of(h.visual, h.star_rank)
	var opts: Dictionary = Carriage.opts(h).merged({"awake": true, "eyes": 0.0}, true)
	room.wear(look)
	var light: bool = view != "face"          # "near": the lighter copy from close by
	if view == "near":
		view = "face"
	var move: Array = ["idle", 0.0]
	if view == "moves":
		view = "whole"
		move = MOVES[step / 2]
	room.look_at_them(view, true)
	room.figure.armed = view == "whole" and StarLook.SWORDS.has(str(h.visual["main"]))
	room.figure.wear(look)
	room.turn = deg_to_rad(25.0 + 180.0 * (step % 2) * float(move[0] != "idle"))
	for m: int in 24:                      # cloth and hair need some moments to hang
		room.people.begin()
		room.people.add("star", layers, Palettes.hero_row(h.visual), Vector3.ZERO, move[0], 0.5 + m / 30.0 if move[0] == "idle" else float(move[1]) * m / 23.0, Vector2(sin(room.turn), cos(room.turn)), 1.0 / 30.0, 0.0, 0.0, 0.0, 1.0, opts)
		room.people.finish(1.0 / 30.0)
	var b: LiveFigures.Body = room.people._bodies["star"]
	b.mesh.visible = light
	room.figure.visible = not light
	room.figure.follow(b)
	var v: Array = room.VIEWS[view]
	room._sun.directional_shadow_max_distance = v[1] + 1.4
	room._camera.fov = v[2]
	room._camera.position = v[0] + Vector3(0, 0.1 * v[1], v[1])
	room._camera.look_at(v[0])
	room.figure.set_process(false)
	for k: int in 2:
		await tree.process_frame
	var shot: Image = room.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	room.people.begin()
	room.people.finish(0.0)
	return shot


static func _compare(people: Array[HeroData]) -> void:
	var looks: Array = people.map(func(h: HeroData) -> PackedByteArray: return StarLook.of(h.visual, h.star_rank))
	var near: Array = []
	for i: int in looks.size():
		for j: int in i:
			var far: float = 0.0
			for f: String in SEEN:
				far += float(SEEN[f]) * float(looks[i][StarLook.place(f)] != looks[j][StarLook.place(f)])
			near.append([far, j, i])
	near.sort()
	print("closest pairs: ", near.slice(0, 12), "   under 3: ", near.filter(func(n: Array) -> bool: return n[0] < 3.0).size(), " of ", near.size())
	for f: String in ["body", "hair", "hair_color", "skin", "kind", "top", "main"]:
		var n: Dictionary = {}
		for l: PackedByteArray in looks:
			n[l[StarLook.place(f)]] = n.get(l[StarLook.place(f)], 0) + 1
		print(f, " ", n)
