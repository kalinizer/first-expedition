class_name LayoutsRun extends CandidatesRun
## Ten ways the menus could work. The same day and the same people in all of them: first the base, then the synthesis pad.
## <out dir>/../back holds pictures of the base without its interface.

const NAMES: Array[String] = ["rooms", "pins", "feed", "roster", "table", "poster", "board", "columns", "ring", "day"]
const DOES: Array[String] = ["Trains", "Rests", "Cooks", "Smithy", "Nothing to do"]

var back_dir: String
var host: HeroData
var gone: HeroData
var f: Dictionary


func run(tree: SceneTree, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	back_dir = out.path_join("../back")
	tree.root.content_scale_factor = 1280.0 / W
	UiKit.motion = false
	_people()
	host = s.heroes[0]
	gone = s.heroes[2]
	f = s.synthesis_forecast(host, gone)
	var only: String = OS.get_environment("ONLY")
	for id: String in NAMES:
		for part: String in ["base", "pad"]:
			if only != "" and not only.contains(id):
				continue
			page = Control.new()
			page.theme = UiKit.theme()
			page.size = Vector2(W, H)
			page.clip_contents = true
			tree.root.add_child(page)
			fill(0, 0, W, H, UiKit.SLATE)
			call(id + "_" + part)
			for i: int in 30:
				await tree.process_frame
			await RenderingServer.frame_post_draw
			tree.root.get_texture().get_image().save_png(out.path_join(id + "_" + part + ".png"))
			page.queue_free()
			await tree.process_frame


# ------------------------------------------------------------------ parts

func fill(x: float, y: float, w: float, h: float, c: Color) -> void:
	ink(func(o: Control) -> void: o.draw_rect(Rect2(x, y, w, h), c))


func shape(points: Array, c: Color) -> void:
	ink(func(o: Control) -> void: o.draw_polygon(PackedVector2Array(points), PackedColorArray([c])))


func line(a: Vector2, b: Vector2, c: Color, w: float = 1.0) -> void:
	ink(func(o: Control) -> void: o.draw_line(a, b, c, w, true))


func frame(x: float, y: float, w: float, h: float, c: Color = UiKit.CARD, edge: Color = UiKit.LINE) -> void:
	fill(x, y, w, h, c)
	ink(func(o: Control) -> void: o.draw_rect(Rect2(x, y, w, h), edge, false, 1.0))


## Part of a picture of the base. from is in shares of the picture.
func world(shot: String, x: float, y: float, w: float, h: float, from: Rect2, tone: Color = Color.WHITE) -> void:
	var t: ImageTexture = ImageTexture.create_from_image(Image.load_from_file(back_dir.path_join(shot + ".png")))
	ink(func(o: Control) -> void: o.draw_texture_rect_region(t, Rect2(x, y, w, h), Rect2(from.position * t.get_size(), from.size * t.get_size()), tone))


func say(text: String, x: float, y: float, size: int = 15, c: Color = UiKit.TEXT, face: String = "body", w: float = 0.0, right: bool = false) -> Label:
	var l: Label = words(text, size, c, face)
	if w > 0.0:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	put(l, x, y, w, l.get_minimum_size().y)
	return l


func body(h: HeroData, x: float, feet: float, zoom: int = 2, mirror: bool = false) -> void:
	var p: Portrait = Portrait.make(h.visual, h.star_rank, false, zoom, false)
	p.size = p.custom_minimum_size
	p.position = Vector2(x - p.size.x / 2.0, feet - p.size.y).round()
	if mirror:
		p.pivot_offset = p.size / 2.0
		p.scale.x = -1.0
	page.add_child(p)


func face(h: HeroData, x: float, y: float, w: float, tall: float) -> void:
	put(HeroPlate.face(h, Vector2(w, tall)), x, y, w, tall)


func stock(x: float, y: float) -> void:
	put(UiKit.row([UiKit.icon("gold", 16), words("3,200", 15, UiKit.TEXT, "mono"), UiKit.icon("gem", 16), words("200", 15, UiKit.TEXT, "mono"), UiKit.icon("ham", 16), words("21", 15, UiKit.TEXT, "mono")], 7), x, y)


func gain(stat: String) -> String:
	return "+%.1f" % f["stats"][stat][0]


# ------------------------------------------------------------------ 1. the base cut open, every room is its own menu

const ROOMS: Array = [["Barracks", "bed"], ["Mess Hall", "pot"], ["Smithy", "anvil"], ["Training Yard", "yard"], ["Synthesis", "flask"], ["Summoning Plaza", "summon"]]

func _room(i: int, x: float, y: float, w: float, h: float, lit: Color) -> void:
	fill(x, y, w, h, lit)
	shape([Vector2(x + w * 0.5 - 12, y), Vector2(x + w * 0.5 + 12, y), Vector2(x + w * 0.86, y + h), Vector2(x + w * 0.14, y + h)], Color(1.0, 0.8, 0.5, 0.07))
	ink(func(o: Control) -> void:
		for k: int in 7:
			o.draw_line(Vector2(x + w * k / 7.0, y), Vector2(x + w * k / 7.0, y + h), Color(0, 0, 0, 0.18), 1.0)
		o.draw_rect(Rect2(x, y + h - 9, w, 9), Color("120c0c"))
		o.draw_line(Vector2(x, y + h - 9), Vector2(x + w, y + h - 9), Color("6b4a35"), 1.0)
		o.draw_rect(Rect2(x, y, w, h), UiKit.SLATE, false, 5.0))


func rooms_base() -> void:
	var lit: Array[Color] = [Color("2b1d1c"), Color("3a2418"), Color("40201a"), Color("2a2320"), Color("2a2140"), Color("17303a")]
	for i: int in 6:
		var x: float = 118.0 + (i % 3) * 207.0
		var y: float = 52.0 + (i / 3) * 158.0
		_room(i, x, y, 205, 156, lit[i])
		put(UiKit.glyph(ROOMS[i][1], 54, Color(UiKit.TEXT, 0.13)), x + 136, y + 84)
		put(UiKit.glyph(ROOMS[i][1], 18, UiKit.TEXT), x + 12, y + 10)
		say(ROOMS[i][0], x + 36, y + 8, 17, UiKit.TEXT, "title")
	for i: int in 5:
		var at: Array = [[3, 60], [0, 90], [1, 70], [2, 70], [3, 122]][i]
		body(s.heroes[i], 118.0 + (at[0] % 3) * 207.0 + at[1], 52.0 + (at[0] / 3) * 158.0 + 151.0, 2)
	fill(0, 0, W, 46, UiKit.SLATE)
	say("Day 9", 24, 9, 20, UiKit.TEXT, "title")
	stock(118, 14)
	fill(22, 52, 90, 314, Color("1d1310"))
	ink(func(o: Control) -> void:
		for k: int in 13:
			o.draw_line(Vector2(34, 356 - k * 24), Vector2(100, 356 - k * 24), Color("7a5338"), 4.0))
	put(UiKit.glyph("tower", 34, UiKit.MARK), 50, 64)
	put(UiKit.button("Go up", "main", Callable(), ""), 20, 110, 94, 50)
	say("Floor 6", 42, 164, 15, UiKit.TEXT, "strong")
	put(UiKit.row([UiKit.button("Everyone", "", Callable(), "hand"), UiKit.button("Build", "", Callable(), "build"), UiKit.button("Archive", "", Callable(), "archive")], 6), 118, 372)


func rooms_pad() -> void:
	_room(4, 70, 30, 607, 322, Color("241c38"))
	_room(3, -140, 30, 205, 322, Color("2a2320"))
	_room(5, 682, 30, 205, 322, Color("17303a"))
	ink(func(o: Control) -> void:
		o.draw_set_transform(Vector2(373, 340), 0.0, Vector2(1.0, 0.17))
		o.draw_circle(Vector2.ZERO, 210, Color(UiKit.VIOLET, 0.28))
		o.draw_arc(Vector2.ZERO, 200, 0, TAU, 60, UiKit.VIOLET, 5.0, true))
	body(gone, 260, 348, 4)
	body(host, 486, 348, 4, true)
	say("Synthesis", 92, 42, 24, UiKit.TEXT, "title")
	put(UiKit.sign_button("close", "Close", Callable()), 624, 38)
	line(Vector2(300, 210), Vector2(444, 210), UiKit.VIOLET, 2.0)
	say("%s strength" % gain("strength"), 312, 150, 20, UiKit.GREEN, "strong", 122)
	say("+%d exp." % int(f["xp"]), 312, 178, 17, UiKit.GREEN, "strong")
	say("Sanity -%d" % roundi(f["sanity"]), 312, 218, 17, UiKit.VIOLET, "strong")
	say(gone.given_name(), 92, 366, 24, UiKit.TEXT, "title")
	say("is gone afterwards", 92, 396, 13, UiKit.RED)
	say(host.given_name(), 520, 366, 24, UiKit.TEXT, "title", 155, true)
	say("stays", 520, 396, 13, UiKit.SOFT, "body", 155, true)
	put(hold("Hold to begin", 0.35), 270, 362, 206, 50)


# ------------------------------------------------------------------ 2. no menu bar, every action is pinned to its place

func _pin(x: float, y: float, to: Vector2, sign: String, title: String, under: String, tint: Color = UiKit.LINE, w: float = 142.0) -> void:
	line(Vector2(x + w / 2.0, y + 24), to, Color(UiKit.TEXT, 0.55), 1.0)
	ink(func(o: Control) -> void: o.draw_circle(to, 3.5, UiKit.TEXT))
	frame(x, y, w, 48, Color(UiKit.SLATE, 0.93), tint)
	fill(x, y, 3, 48, tint)
	put(UiKit.glyph(sign, 20, UiKit.TEXT), x + 12, y + 14)
	say(title, x + 40, y + 5, 15, UiKit.TEXT, "strong")
	say(under, x + 40, y + 25, 13, UiKit.SOFT)


func pins_base() -> void:
	world("base", 0, 0, W, H, Rect2(0, 0, 1, 1))
	_pin(20, 96, Vector2(158, 176), "summon", "Summon", "200 gems", UiKit.BLUE)
	_pin(232, 60, Vector2(262, 132), "pot", "Mess Hall", "%s cooks" % s.heroes[2].given_name(), UiKit.GREEN)
	_pin(412, 104, Vector2(456, 178), "yard", "Training Yard", "1 of 4 places", UiKit.GOLD)
	_pin(588, 72, Vector2(626, 176), "bed", "Barracks", "8 beds, 5 used")
	_pin(560, 250, Vector2(500, 236), "build", "Empty plot", "Build here")
	_pin(196, 252, Vector2(286, 206), "hand", "At the fire", "Order all five", UiKit.MARK)
	line(Vector2(373, 372), Vector2(373, 332), UiKit.EMBER, 2.0)
	put(UiKit.button("Open Floor 6", "main", Callable(), "tower"), 270, 356, 210, 54)
	say("Day 9", 20, 12, 20, UiKit.TEXT, "title")
	stock(84, 17)


func pins_pad() -> void:
	world("synthesis", 0, 0, W, H, Rect2(0, 0, 1, 1))
	fill(0, 0, W, H, Color(UiKit.SLATE, 0.18))
	for side: int in 2:
		var h: HeroData = [gone, host][side]
		var x: float = [26.0, 527.0][side]
		line(Vector2([220, 527][side], 190), Vector2([322, 424][side], 178), UiKit.VIOLET, 1.5)
		frame(x, 92, 194, 176, Color(UiKit.SLATE, 0.94), [UiKit.RED, UiKit.VIOLET][side])
		put(HeroPlate.make(h, Vector2(76, 96), UiKit.col([], 0)), x + 10, 102, 76, 96)
		say(h.given_name(), x + 96, 102, 20, UiKit.TEXT, "title")
		say("Level %d" % h.level, x + 96, 130, 15, UiKit.SOFT)
		say(["Is gone", "Stays"][side], x + 96, 152, 15, [UiKit.RED, UiKit.VIOLET][side], "strong")
		put(UiKit.button("Someone else", "", Callable(), "again"), x + 10, 210, 174, 48)
	frame(224, 292, 300, 118, Color(UiKit.SLATE, 0.94), UiKit.VIOLET)
	put(UiKit.row([UiKit.figure("Strength", gain("strength"), 17, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Stamina", gain("stamina"), 17, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Exp.", "+%d" % int(f["xp"]), 17, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Sanity", "-%d" % roundi(f["sanity"]), 17, UiKit.VIOLET)]), 238, 300, 272, 44)
	put(hold("Hold to begin", 0.35), 238, 350, 272, 50)
	put(UiKit.button("Back to the base", "", Callable(), "back"), 20, 16, 160, 48)


# ------------------------------------------------------------------ 3. one column of talk, everything is said and answered there

func _talk(rows: Array, y: float) -> float:
	for row: Array in rows:
		if row[0] is HeroData:
			face(row[0], 470, y + 2, 34, 36)
		elif row[0] == "wick":
			put(UiKit.glyph("eye", 26, UiKit.MARK), 474, y + 6)
		say(row[1], 514, y, 13, row[3], "strong")
		var l: Label = UiKit.para(row[2], 15, UiKit.TEXT)
		put(l, 514, y + 17, 214, 10)
		y += float(row[4])
	return y


func _answers(list: Array, y: float) -> void:
	for i: int in list.size():
		frame(466, y, 266, 46, UiKit.RAISED if list[i][1] != "main" else UiKit.EMBER)
		say(str(i + 1), 478, y + 11, 17, UiKit.MARK, "mono")
		say(list[i][0], 500, y + 12, 15, UiKit.TEXT, "strong")
		y += 50.0


func feed_base() -> void:
	world("base", 0, 0, 456, H, Rect2(0.12, 0, 0.61, 1))
	fill(456, 0, 291, H, UiKit.SLATE)
	line(Vector2(456, 0), Vector2(456, H), UiKit.LINE)
	say("Day 9", 16, 12, 20, UiKit.TEXT, "title")
	stock(82, 17)
	_talk([[s.heroes[1], s.heroes[1].given_name(), "I can go up again. I would rather not go first.", UiKit.GOLD, 64],
		[s.heroes[2], s.heroes[2].given_name(), "There is food for four days. Three if you feed them well.", UiKit.GREEN, 64],
		["wick", "Wick", "%s has nothing to do. What should the day be for?" % s.heroes[4].given_name(), UiKit.MARK, 60]], 14)
	_answers([["Everyone trains", ""], ["Everyone rests", ""], ["Build something", ""], ["Open the door to Floor 6", "main"]], 214)


func feed_pad() -> void:
	world("synthesis", 0, 0, 456, H, Rect2(0.2, 0, 0.61, 1))
	bust(gone, 210.0, 112, H + 4)
	bust(host, 210.0, 344, H + 4, Color.WHITE, true)
	fill(456, 0, 291, H, UiKit.SLATE)
	line(Vector2(456, 0), Vector2(456, H), UiKit.LINE)
	_talk([["wick", "Wick", "%s would gain %s strength and %d experience." % [host.given_name(), gain("strength"), int(f["xp"])], UiKit.MARK, 62],
		[gone, gone.given_name(), "You called me here for something. Is it this?", UiKit.RED, 62],
		[host, host.given_name(), "Not them. Please.", UiKit.VIOLET, 46],
		["wick", "Wick", "It costs %d of their sanity. There is no undoing it." % roundi(f["sanity"]), UiKit.MARK, 60]], 14)
	_answers([["Tell %s why" % gone.given_name(), ""], ["Choose somebody else", ""]], 262)
	put(hold("Hold to say yes", 0.35), 466, 364, 266, 48)


# ------------------------------------------------------------------ 4. the people never leave the right edge, they are dragged into places

func _rail(lifted: Array) -> void:
	fill(577, 0, 170, H, UiKit.SLATE)
	line(Vector2(577, 0), Vector2(577, H), UiKit.LINE)
	say("The living", 590, 10, 17, UiKit.TEXT, "title")
	say("5 of 8", 690, 13, 13, UiKit.FAINT, "strong")
	for i: int in 5:
		var y: float = 40.0 + i * 64.0
		var h: HeroData = s.heroes[i]
		if lifted.has(i):
			ink(func(o: Control) -> void: o.draw_rect(Rect2(586, y, 152, 58), UiKit.LINE, false, 1.0))
			say("On the pad", 626, y + 19, 15, UiKit.FAINT)
			continue
		frame(586, y, 152, 58)
		face(h, 586, y, 52, 58)
		say(h.given_name(), 646, y + 3, 15, UiKit.TEXT, "title")
		say(DOES[i], 646, y + 22, 13, UiKit.RED if i == 4 else UiKit.SOFT)
		fill(646, y + 45, 82, 3, UiKit.LINE)
		fill(646, y + 45, [80, 52, 74, 66, 80][i], 3, UiKit.TEXT)
		fill(646, y + 50, [20, 50, 26, 34, 12][i], 3, UiKit.VIOLET)
	put(UiKit.button("Go up", "main", Callable(), "tower"), 586, 364, 152, 50)


func roster_base() -> void:
	world("base", 0, 0, 577, H, Rect2(0.1, 0, 0.773, 1))
	say("Day 9", 16, 10, 20, UiKit.TEXT, "title")
	stock(82, 15)
	frame(16, 246, 545, 158, Color(UiKit.SLATE, 0.95))
	put(UiKit.glyph("yard", 24, UiKit.GOLD), 30, 258)
	say("Training Yard", 62, 254, 20, UiKit.TEXT, "title")
	say("Level 2. Drop people here.", 62, 280, 13, UiKit.SOFT)
	put(UiKit.button("Everyone trains", "", Callable(), "hand"), 392, 254, 156, 48)
	for i: int in 4:
		var x: float = 30.0 + i * 131.0
		frame(x, 314, 124, 76, UiKit.RAISED)
		if i == 0:
			face(host, x, 314, 66, 76)
			say(host.given_name(), x + 72, 320, 15, UiKit.TEXT, "title")
			say("+18", x + 72, 346, 17, UiKit.GREEN, "mono")
		else:
			put(UiKit.glyph("plus", 22, UiKit.LINE), x + 51, 340)
	_rail([])


func roster_pad() -> void:
	world("synthesis", 0, 0, 577, H, Rect2(0.1, 0, 0.773, 1), Color(0.75, 0.75, 0.8))
	say("Synthesis", 16, 10, 24, UiKit.TEXT, "title")
	for side: int in 2:
		var h: HeroData = [gone, host][side]
		put(HeroPlate.make(h, Vector2(150, 214), UiKit.col([words(h.given_name(), 20), words(["Is gone", "Stays"][side], 15, [UiKit.RED, UiKit.VIOLET][side], "strong")], 0)), 30 + side * 366, 62, 150, 214)
	frame(16, 296, 545, 110, Color(UiKit.SLATE, 0.95), UiKit.VIOLET)
	put(UiKit.row([UiKit.figure("Strength", gain("strength"), 20, UiKit.GREEN), UiKit.figure("Stamina", gain("stamina"), 20, UiKit.GREEN), UiKit.figure("Exp.", "+%d" % int(f["xp"]), 20, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Sanity", "-%d" % roundi(f["sanity"]), 20, UiKit.VIOLET), UiKit.figure("Panic", "+%d" % roundi(f["panic"]), 20, UiKit.RED)], 22), 30, 300, 517, 44)
	put(hold("Hold to begin", 0.35), 30, 350, 517, 48)
	_rail([0, 2])


# ------------------------------------------------------------------ 5. a table from above, people are cards that lie on it

func _table() -> void:
	fill(0, 0, W, H, Color("20130f"))
	ink(func(o: Control) -> void:
		for k: int in 8:
			o.draw_rect(Rect2(0, k * 56, W, 54), Color("2a1913") if k % 2 == 0 else Color("271711"))
			for j: int in 5:
				var y: float = k * 56 + 8 + j * 10
				o.draw_line(Vector2((k * 131 + j * 67) % 300, y), Vector2((k * 131 + j * 67) % 300 + 330, y + 1), Color(0, 0, 0, 0.14), 1.0)
		for r: int in 12:
			o.draw_circle(Vector2(373, 190), 130 + r * 34, Color(0, 0, 0, 0)))
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(1.0, 0.62, 0.28, 0.20))
	g.set_color(1, Color(0, 0, 0, 0.72))
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.42)
	t.fill_to = Vector2(1.08, 0.9)
	ink(func(o: Control) -> void: o.draw_texture_rect(t, Rect2(0, 0, W, H), false))


func _lying(h: HeroData, x: float, y: float, w: float, tall: float, turn: float, under: String, c: Color = UiKit.SOFT) -> void:
	var p: HeroPlate = HeroPlate.make(h, Vector2(w, tall), UiKit.col([words(h.given_name(), 17), words(under, 13, c, "strong")], 0))
	var shade: Panel = Panel.new()
	shade.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0.55), Color.TRANSPARENT, 0, 0, 0))
	for c2: Control in [shade, p]:
		put(c2, x, y, w, tall)
		c2.pivot_offset = Vector2(w, tall) / 2.0
		c2.rotation_degrees = turn
	shade.position += Vector2(5, 7)


func table_base() -> void:
	_table()
	shape([Vector2(36, 34), Vector2(236, 24), Vector2(246, 200), Vector2(44, 212)], Color("120e10"))
	world("island", 50, 40, 184, 154, Rect2(0.05, 0.05, 0.7, 0.95))
	say("The base", 56, 168, 17, UiKit.TEXT, "title")
	shape([Vector2(504, 26), Vector2(706, 36), Vector2(698, 210), Vector2(498, 200)], Color("120e10"))
	put(UiKit.glyph("tower", 70, UiKit.EMBER), 566, 52)
	say("Floor 6", 560, 128, 24, UiKit.TEXT, "title")
	say("The Gorge", 562, 160, 15, UiKit.SOFT)
	for i: int in 3:
		var at: Vector2 = Vector2(300 + i * 74, 70 + (i % 2) * 14)
		ink(func(o: Control) -> void:
			o.draw_circle(at + Vector2(3, 5), 30, Color(0, 0, 0, 0.5))
			o.draw_circle(at, 30, UiKit.RAISED)
			o.draw_arc(at, 30, 0, TAU, 40, [UiKit.GOLD, UiKit.BLUE, UiKit.GREEN][i], 2.0, true))
		put(UiKit.icon(["gold", "gem", "ham"][i], 22), at.x - 11, at.y - 20)
		var l: Label = say(["3,200", "200", "21"][i], at.x - 30, at.y + 4, 13, UiKit.TEXT, "mono", 60)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	say("Day 9", 350, 134, 20, UiKit.TEXT, "title")
	say("Lay a card on the base or on the tower", 264, 166, 13, UiKit.SOFT)
	for i: int in 5:
		_lying(s.heroes[i], 60 + i * 127, 236 + absf(i - 2) * 7, 118, 166, (i - 2) * 3.0, DOES[i], UiKit.RED if i == 4 else UiKit.SOFT)


func table_pad() -> void:
	_table()
	ink(func(o: Control) -> void:
		o.draw_circle(Vector2(373, 176), 168, Color("16111f"))
		o.draw_arc(Vector2(373, 176), 164, 0, TAU, 80, UiKit.VIOLET, 3.0, true)
		o.draw_arc(Vector2(373, 176), 148, 0, TAU, 80, Color(UiKit.VIOLET, 0.4), 1.0, true)
		for k: int in 24:
			var a: Vector2 = Vector2.from_angle(TAU * k / 24.0)
			o.draw_line(Vector2(373, 176) + a * 150, Vector2(373, 176) + a * 162, UiKit.VIOLET, 1.0))
	_lying(gone, 248, 82, 126, 184, -5, "Is gone", UiKit.RED)
	_lying(host, 374, 82, 126, 184, 4, "Stays", UiKit.VIOLET)
	_lying(s.heroes[1], 20, 250, 96, 136, -9, "Not chosen", UiKit.FAINT)
	_lying(s.heroes[3], 92, 280, 96, 136, 3, "Not chosen", UiKit.FAINT)
	say("What passes on", 566, 74, 17, UiKit.TEXT, "title")
	say("Strength %s" % gain("strength"), 566, 104, 17, UiKit.GREEN, "strong")
	say("Stamina %s" % gain("stamina"), 566, 128, 17, UiKit.GREEN, "strong")
	say("Experience +%d" % int(f["xp"]), 566, 152, 17, UiKit.GREEN, "strong")
	say("What it costs", 566, 194, 17, UiKit.TEXT, "title")
	say("Sanity -%d" % roundi(f["sanity"]), 566, 224, 17, UiKit.VIOLET, "strong")
	say("Panic +%d" % roundi(f["panic"]), 566, 248, 17, UiKit.RED, "strong")
	put(hold("Hold to turn the card over", 0.35), 254, 360, 240, 50)
	put(UiKit.sign_button("close", "Close", Callable()), 692, 6)


# ------------------------------------------------------------------ 6. words as large as the screen, no panels

func _slant(text: String, x: float, y: float, size: int, c: Color, turn: float = -7.0) -> Label:
	var l: Label = say(text, x, y, size, c, "title")
	l.rotation_degrees = turn
	return l


func poster_base() -> void:
	shape([Vector2(430, 0), Vector2(W, 0), Vector2(W, H), Vector2(300, H)], UiKit.EMBER)
	bust(s.heroes[3], 330.0, 690, H + 20, Color("4a2a26"))
	bust(s.heroes[1], 380.0, 600, H + 26, Color("8a5f55"))
	bust(s.heroes[0], 430.0, 480, H + 30)
	shape([Vector2(0, 0), Vector2(330, 0), Vector2(214, H), Vector2(0, H)], UiKit.SLATE)
	var list: Array = [["People", 34], ["Orders", 34], ["Build", 34], ["Synthesis", 34], ["Archive", 34]]
	shape([Vector2(-4, 84), Vector2(330, 38), Vector2(322, 106), Vector2(-4, 148)], UiKit.TEXT)
	_slant("Go up", 24, 76, 48, UiKit.SLATE)
	for i: int in 5:
		_slant(list[i][0], 30 + i * 2, 168 + i * 46, 32, UiKit.TEXT)
	_slant("Floor 6", 206, 72, 24, UiKit.EMBER)
	say("Day 9", 24, 12, 20, UiKit.TEXT, "title")
	stock(90, 17)


func poster_pad() -> void:
	shape([Vector2(0, 0), Vector2(450, 0), Vector2(290, H), Vector2(0, H)], UiKit.EMBER)
	shape([Vector2(450, 0), Vector2(W, 0), Vector2(W, H), Vector2(290, H)], Color("2b2348"))
	bust(gone, 400.0, 150, H + 10)
	bust(host, 400.0, 606, H + 10, Color.WHITE, true)
	shape([Vector2(441, 0), Vector2(459, 0), Vector2(299, H), Vector2(281, H)], UiKit.SLATE)
	shape([Vector2(0, 30), Vector2(236, 1), Vector2(222, 62), Vector2(0, 90)], UiKit.SLATE)
	_slant(gone.given_name(), 14, 24, 40, UiKit.TEXT)
	_slant("is gone", 18, 94, 24, UiKit.SLATE)
	shape([Vector2(290, 176), Vector2(500, 150), Vector2(494, 262), Vector2(284, 286)], UiKit.SLATE)
	_slant("%s strength" % gain("strength"), 304, 184, 24, UiKit.GREEN)
	_slant("+%d experience" % int(f["xp"]), 306, 214, 20, UiKit.GREEN)
	_slant("-%d sanity" % roundi(f["sanity"]), 308, 243, 20, UiKit.VIOLET)
	shape([Vector2(560, 23), Vector2(W, 0), Vector2(W, 58), Vector2(552, 82)], UiKit.SLATE)
	_slant(host.given_name(), 584, 17, 40, UiKit.TEXT)
	put(hold("Hold", 0.35), 556, 358, 172, 50)


# ------------------------------------------------------------------ 7. the morning on one board, a tile opens where it is

func _tile(x: float, y: float, w: float, h: float, title: String, tint: Color = UiKit.LINE) -> void:
	frame(x, y, w, h, UiKit.CARD, tint)
	if title != "":
		say(title, x + 12, y + 8, 13, UiKit.SOFT, "strong")


func board_base() -> void:
	say("Day 9", 20, 12, 24, UiKit.TEXT, "title")
	stock(100, 20)
	put(UiKit.sign_button("world", "The base", Callable()), 696, 4)
	fill(20, 56, 330, 206, UiKit.EMBER)
	world("island", 20, 56, 330, 120, Rect2(0.05, 0.1, 0.9, 0.6))
	say("Floor 6 is open", 34, 184, 24, UiKit.TEXT, "title")
	say("The Gorge. Four are fit to go.", 34, 218, 15, UiKit.TEXT)
	put(UiKit.glyph("next", 26, UiKit.TEXT), 312, 200)
	_tile(358, 56, 180, 99, "Nothing to do", UiKit.RED)
	face(s.heroes[4], 370, 84, 56, 60)
	say(s.heroes[4].given_name(), 436, 86, 17, UiKit.TEXT, "title")
	say("Give a post", 436, 114, 15, UiKit.MARK, "strong")
	_tile(358, 163, 180, 99, "Food")
	say("4 days", 370, 190, 24, UiKit.TEXT, "title")
	fill(370, 232, 156, 5, UiKit.LINE)
	fill(370, 232, 72, 5, UiKit.GREEN)
	_tile(546, 56, 181, 206, "Everyone")
	for i: int in 4:
		var o: Array = [["yard", "Train"], ["bed", "Rest"], ["pot", "Eat"], ["hand", "Work"]][i]
		put(UiKit.tile(o[0], o[1], "", Callable(), 74), 558 + (i % 2) * 82, 84 + (i / 2) * 84, 74, 74)
	_tile(20, 270, 330, 134, "The living")
	for i: int in 5:
		face(s.heroes[i], 32 + i * 62, 296, 56, 70)
		var l: Label = say(s.heroes[i].given_name(), 28 + i * 62, 370, 13, UiKit.TEXT, "strong", 64)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tile(358, 270, 180, 134, "Smithy")
	put(UiKit.glyph("anvil", 34, UiKit.GOLD), 370, 300)
	say("Spear, 2 hours", 370, 342, 17, UiKit.TEXT, "title")
	fill(370, 380, 156, 5, UiKit.LINE)
	fill(370, 380, 104, 5, UiKit.GOLD)
	fill(546, 270, 181, 134, UiKit.PAPER)
	say("Three died here", 558, 280, 17, UiKit.SEPIA, "title")
	var y: float = 310.0
	for row: Dictionary in s.memorial.fallen:
		say(given(row), 558, y, 15, UiKit.SEPIA)
		y += 25.0


func board_pad() -> void:
	board_base()
	fill(0, 48, W, H, Color(UiKit.SLATE, 0.72))
	frame(20, 56, 518, 348, UiKit.CARD, UiKit.VIOLET)
	say("Synthesis", 34, 64, 24, UiKit.TEXT, "title")
	put(UiKit.sign_button("close", "Close", Callable()), 488, 60)
	for side: int in 2:
		var h: HeroData = [gone, host][side]
		put(HeroPlate.make(h, Vector2(140, 190), UiKit.col([words(h.given_name(), 20), words(["Is gone", "Stays"][side], 15, [UiKit.RED, UiKit.VIOLET][side], "strong")], 0)), 34 + side * 350, 106, 140, 190)
	for i: int in 4:
		var row: Array = [["Strength", gain("strength"), UiKit.GREEN], ["Stamina", gain("stamina"), UiKit.GREEN], ["Experience", "+%d" % int(f["xp"]), UiKit.GREEN], ["Sanity", "-%d" % roundi(f["sanity"]), UiKit.VIOLET]][i]
		say(row[0], 190, 120 + i * 40, 15, UiKit.SOFT)
		say(row[1], 270, 116 + i * 40, 20, row[2], "mono", 98, true)
	put(hold("Hold to begin", 0.35), 34, 340, 490, 50)


# ------------------------------------------------------------------ 8. each press opens the next column, nothing is covered

func _column(x: float, w: float, title: String) -> void:
	fill(x, 44, w, H, Color(UiKit.CARD, 0.97))
	line(Vector2(x + w, 44), Vector2(x + w, H), UiKit.LINE)
	say(title, x + 12, 52, 13, UiKit.FAINT, "strong")


func _entry(x: float, y: float, w: float, text: String, on: bool, sign: String = "", h: HeroData = null, under: String = "") -> void:
	if on:
		fill(x, y, w, 50, UiKit.MARK)
	var c: Color = UiKit.SLATE if on else UiKit.TEXT
	if h != null:
		face(h, x + 4, y + 2, 44, 46)
	elif sign != "":
		put(UiKit.glyph(sign, 20, c), x + 12, y + 15)
	say(text, x + (56 if h != null else 42), y + (6 if under != "" else 14), 17, c, "title")
	if under != "":
		say(under, x + 56, y + 28, 13, Color(c, 0.75))


func _way(path: Array) -> void:
	fill(0, 0, W, 44, UiKit.SLATE)
	put(UiKit.row(path.map(func(t: String) -> Control: return words(t, 15, UiKit.TEXT if t == path[-1] else UiKit.FAINT, "strong")), 10), 14, 12)
	stock(560, 14)


func columns_base() -> void:
	world("base", 0, 0, W, H, Rect2(0, 0, 1, 1))
	_way(["Base", "/", "People", "/", s.heroes[1].given_name()])
	_column(0, 128, "")
	for i: int in 6:
		_entry(0, 52 + i * 52, 128, ["Go up", "People", "Orders", "Build", "Pad", "Archive"][i], i == 1, ["tower", "person", "hand", "build", "flask", "archive"][i])
	_column(129, 168, "Five people")
	for i: int in 5:
		_entry(129, 74 + i * 54, 168, s.heroes[i].given_name(), i == 1, "", s.heroes[i], DOES[i])
	_column(298, 196, "")
	var h: HeroData = s.heroes[1]
	put(HeroPlate.make(h, Vector2(196, 196), UiKit.col([words(h.given_name(), 24), words("Level %d %s" % [h.level, h.profession.to_lower()], 13, UiKit.SOFT, "body")], 0)), 298, 44, 196, 196)
	put(Meter.make("Tired", 42, 100, UiKit.BLUE, "42"), 310, 246, 172, 30)
	put(Meter.make("Stress", 31, 100, UiKit.RED, "31"), 310, 280, 172, 30)
	put(UiKit.button("Send to work", "", Callable(), "hand"), 310, 318, 172, 46)
	put(UiKit.button("Gear and skills", "", Callable(), "gear"), 310, 368, 172, 46)


func columns_pad() -> void:
	world("synthesis", 0, 0, W, H, Rect2(-0.32, 0, 1, 1))
	_way(["Base", "/", "Pad", "/", host.given_name(), "/", gone.given_name()])
	_column(0, 156, "Who stays")
	_column(157, 156, "Who is used up")
	for i: int in 5:
		_entry(0, 74 + i * 54, 156, s.heroes[i].given_name(), i == 0, "", s.heroes[i], "Level %d" % s.heroes[i].level)
		if i > 0:
			_entry(157, 74 + (i - 1) * 54, 156, s.heroes[i].given_name(), i == 2, "", s.heroes[i], "Level %d" % s.heroes[i].level)
	_column(314, 190, "What happens")
	for i: int in 5:
		var row: Array = [["Strength", gain("strength"), UiKit.GREEN], ["Stamina", gain("stamina"), UiKit.GREEN], ["Experience", "+%d" % int(f["xp"]), UiKit.GREEN], ["Sanity", "-%d" % roundi(f["sanity"]), UiKit.VIOLET], ["Panic", "+%d" % roundi(f["panic"]), UiKit.RED]][i]
		say(row[0], 326, 82 + i * 34, 15, UiKit.SOFT)
		say(row[1], 400, 78 + i * 34, 20, row[2], "mono", 92, true)
	put(UiKit.para("%s is gone for good." % gone.given_name(), 15, UiKit.RED), 326, 262, 166, 40)
	put(hold("Hold to begin", 0.35), 326, 354, 166, 50)


# ------------------------------------------------------------------ 9. press a person, and what they can do stands around them

func _ring(mid: Vector2, r: float, list: Array, chosen: int) -> void:
	ink(func(o: Control) -> void:
		o.draw_arc(mid, r, 0, TAU, 90, Color(UiKit.SLATE, 0.88), 62.0, true)
		o.draw_arc(mid, r + 31, 0, TAU, 90, UiKit.LINE, 1.0, true)
		o.draw_arc(mid, r - 31, 0, TAU, 90, UiKit.LINE, 1.0, true)
		if chosen >= 0:
			var a: float = -PI / 2.0 + TAU * chosen / list.size()
			var half: float = PI / list.size()
			o.draw_arc(mid, r, a - half, a + half, 30, UiKit.MARK, 62.0, true))
	for i: int in list.size():
		var at: Vector2 = mid + Vector2.from_angle(-PI / 2.0 + TAU * i / list.size()) * r
		var c: Color = UiKit.SLATE if i == chosen else UiKit.TEXT
		put(UiKit.glyph(list[i][0], 22, c), at.x - 11, at.y - 20)
		var l: Label = say(list[i][1], at.x - 36, at.y + 3, 13, c, "strong", 72)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func ring_base() -> void:
	world("base", 0, 0, W, H, Rect2(0.40, 0.22, 0.5, 0.5))
	fill(0, 0, W, H, Color(UiKit.SLATE, 0.35))
	var mid: Vector2 = Vector2(373, 214)
	_ring(mid, 140, [["yard", "Train"], ["pot", "Eat"], ["bed", "Rest"], ["gift", "Gift"], ["log", "Story"], ["gear", "Gear"], ["flask", "Pad"], ["anvil", "Work"]], 0)
	body(s.heroes[1], mid.x, mid.y + 58, 2)
	var l: Label = say(s.heroes[1].given_name(), mid.x - 70, mid.y + 60, 20, UiKit.TEXT, "title", 140)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	say("Day 9", 20, 12, 20, UiKit.TEXT, "title")
	stock(86, 17)
	frame(20, 200, 150, 62, Color(UiKit.SLATE, 0.92))
	say("Trains 4 hours", 32, 206, 15, UiKit.TEXT, "strong")
	say("+12 skill, tired +8", 32, 230, 13, UiKit.GREEN)
	say("Press the fire for everyone.", 556, 384, 13, UiKit.TEXT)
	say("Press the door to go up.", 556, 362, 13, UiKit.TEXT)


func ring_pad() -> void:
	world("synthesis", 0, 0, W, H, Rect2(0.16, 0.14, 0.68, 0.68))
	fill(0, 0, W, H, Color(UiKit.SLATE, 0.45))
	var mid: Vector2 = Vector2(373, 206)
	ink(func(o: Control) -> void:
		o.draw_circle(mid, 168, Color(UiKit.SLATE, 0.72))
		o.draw_arc(mid, 176, 0, TAU, 90, UiKit.LINE, 14.0, true)
		o.draw_arc(mid, 176, -PI / 2.0, PI * 0.2, 60, UiKit.EMBER, 14.0, true))
	body(gone, mid.x - 62, mid.y + 60, 3)
	body(host, mid.x + 62, mid.y + 60, 3, true)
	say(gone.given_name(), mid.x - 126, mid.y + 62, 20, UiKit.RED, "title", 110, true)
	say(host.given_name(), mid.x + 22, mid.y + 62, 20, UiKit.TEXT, "title")
	say("Keep holding. The ring closes.", mid.x - 92, mid.y + 100, 15, UiKit.TEXT)
	for i: int in 3:
		say([["%s strength" % gain("strength")], ["%s stamina" % gain("stamina")], ["+%d experience" % int(f["xp"])]][i][0], 580, 164 + i * 28, 17, UiKit.GREEN, "strong")
	say("Sanity -%d" % roundi(f["sanity"]), 20, 176, 17, UiKit.VIOLET, "strong", 160, true)
	say("Panic +%d" % roundi(f["panic"]), 20, 204, 17, UiKit.RED, "strong", 160, true)


# ------------------------------------------------------------------ 10. the day as a chart: a row for each person, painted with work

const WORK: Dictionary = {"S": ["Sleep", "2a3a48"], "T": ["Train", "7d5a22"], "E": ["Eat", "4c6138"], "W": ["Work", "6b3a2a"], "F": ["Free", "2a2326"], "U": ["Go up", "cf4429"], "P": ["Pad", "5b4a96"]}

func _chart(rows: Array[String], top: float) -> void:
	for k: int in 7:
		say("%02d" % (k * 4), 136 + k * 97 - 8, top - 20, 13, UiKit.FAINT, "mono")
	for i: int in rows.size():
		var y: float = top + i * 51.0
		face(s.heroes[i], 14, y, 42, 46)
		say(s.heroes[i].given_name(), 62, y + 11, 15, UiKit.TEXT, "title")
		var from: int = 0
		for k: int in 25:
			if k == 24 or rows[i][k] != rows[i][from]:
				var x: float = 136.0 + from * 24.25
				var w: float = (k - from) * 24.25 - 2.0
				fill(x, y, w, 46, Color(WORK[rows[i][from]][1]))
				if w > 40:
					say(WORK[rows[i][from]][0], x + 8, y + 12, 15, UiKit.TEXT, "strong")
				from = k
	line(Vector2(135 + 6 * 24.25, top - 6), Vector2(135 + 6 * 24.25, top + rows.size() * 51 - 3), UiKit.MARK, 2.0)


func day_base() -> void:
	say("Day 9", 14, 10, 24, UiKit.TEXT, "title")
	stock(96, 17)
	put(UiKit.button("Let it run", "main", Callable(), "play"), 596, 2, 138, 48)
	_chart(["SSSSSSEETTTTTTEEUUUUUFSS", "SSSSSSSSEEFFFFEEUUUUUFSS", "SSSSSEEWWWWWWEEWWWWEEFSS", "SSSSSSEEWWWWWWEEUUUUUFSS", "SSSSSSEEFFFFFFEEFFFFFFSS"], 86)
	say("Paint with", 14, 368, 15, UiKit.SOFT, "strong")
	var x: float = 136.0
	for k: String in ["T", "S", "E", "W", "U", "P"]:
		fill(x, 354, 82, 48, Color(WORK[k][1]))
		if k == "T":
			ink(func(o: Control) -> void: o.draw_rect(Rect2(136, 354, 82, 48), UiKit.MARK, false, 3.0))
		say(WORK[k][0], x + 12, 367, 17, UiKit.TEXT, "title")
		x += 88.0
	put(UiKit.button("All", "", Callable()), 670, 354, 64, 48)


func day_pad() -> void:
	say("Day 9", 14, 10, 24, UiKit.TEXT, "title")
	stock(96, 17)
	_chart(["SSSSSSEETTTTTTEEEFPPPPSS", "SSSSSSSSEEFFFFEEUUUUUFSS", "SSSSSEEWWWWWWEEWWWPPPPPP"], 86)
	fill(136 + 22 * 24.25, 188, 48, 46, UiKit.SLATE)
	ink(func(o: Control) -> void: o.draw_rect(Rect2(136 + 18 * 24.25, 84, 97, 152), UiKit.MARK, false, 2.0))
	frame(14, 252, 720, 154, UiKit.CARD, UiKit.VIOLET)
	say("18:00, synthesis", 28, 260, 20, UiKit.TEXT, "title")
	put(UiKit.para("%s's row ends here. They have the whole day before it, and they do not know." % gone.given_name(), 15, UiKit.TEXT), 28, 292, 330, 44)
	put(UiKit.row([UiKit.figure("Strength", gain("strength"), 20, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Stamina", gain("stamina"), 20, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Exp.", "+%d" % int(f["xp"]), 20, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Sanity", "-%d" % roundi(f["sanity"]), 20, UiKit.VIOLET), UiKit.spacer(), UiKit.figure("Panic", "+%d" % roundi(f["panic"]), 20, UiKit.RED)]), 392, 268, 328, 48)
	put(hold("Hold to plan it", 0.35), 392, 342, 328, 50)
	put(UiKit.button("Take it off the day", "", Callable(), "close"), 28, 342, 200, 50)
