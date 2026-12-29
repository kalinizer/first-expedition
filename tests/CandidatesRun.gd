class_name CandidatesRun extends RefCounted
## The body of tests/Candidates.gd, apart because it names project classes.

const W: float = 747.0
const H: float = 420.0
const FLOORS: Array[String] = ["The Meadow", "The Palisade", "The Chieftain", "The Toll Gate", "The Night Camp", "The Gorge", "The Long Trench", "The Second Palisade", "The Warlord's Gate", "The Hall of Stolen Crowns"]

var s: GameSession
var page: Control


func run(tree: SceneTree, out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	tree.root.content_scale_factor = 1280.0 / W
	UiKit.motion = false
	_people()
	for id: String in ["title_a", "title_b", "loading_a", "loading_b", "synthesis_a", "synthesis_b", "after_a", "after_b", "map_a", "map_b", "person_a", "person_b"]:
		page = Control.new()
		page.theme = UiKit.theme()
		page.size = Vector2(W, H)
		page.draw.connect(func() -> void: page.draw_rect(Rect2(0, 0, W, H), UiKit.SLATE))
		tree.root.add_child(page)
		call(id)
		for i: int in 40:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png(out.path_join(id + ".png"))
		page.queue_free()
		await tree.process_frame


## Five living and three dead, from a fixed seed.
func _people() -> void:
	s = TestCase.account(SeedManager.seed_from_text("audit"), 8)
	GameState.session = s
	TestCase.calm(s)
	s.floors_cleared = 5
	for h: HeroData in s.heroes:
		TestCase.raise_to(h, 9)
		h.kills = 3 + h.summon_index * 4 % 17
		h.expeditions = 4 + h.summon_index % 3
		h.arrived_day = 2
	var how: Array = [[5, "Harruk Horn-Father", 6], [3, "Goblin Raider", 4], [2, "Goblin Bowman", 3]]
	for row: Array in how:
		var h: HeroData = s.heroes[-1]
		s.memorial.record_death(h, "Stillwater", row[2], row[1], row[0], {"killer": row[1], "last_words": Grief.last_words(h)})
		s.heroes.erase(h)


# ------------------------------------------------------------------ parts

func put(c: Control, x: float, y: float, w: float = 0.0, h: float = 0.0) -> Control:
	page.add_child(c)
	c.position = Vector2(x, y)
	if w > 0.0:
		c.custom_minimum_size.x = w
		c.size = Vector2(w, h)
	return c


func ink(draw_it: Callable) -> Control:
	var c: Control = Control.new()
	c.size = Vector2(W, H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: draw_it.call(c))
	page.add_child(c)
	return c


func bust(h: HeroData, tall: float, x: float, y: float, tone: Color = Color.WHITE, mirror: bool = false) -> Portrait:
	var p: Portrait = Portrait.make(h.visual, h.star_rank, false, 4, true)
	p.cut_out = true
	p.custom_minimum_size = Vector2(tall, tall)
	p.size = p.custom_minimum_size
	p.clip_contents = false
	p.position = Vector2(x - tall / 2.0, y - tall).round()
	p.modulate = tone
	if mirror:
		p.pivot_offset = p.size / 2.0
		p.scale.x = -1.0
	page.add_child(p)
	return p


func pencil(row: Dictionary, tall: float) -> Portrait:
	var p: Portrait = Portrait.make(row["visual"], int(row["star"]), false, 2, true)
	p.on_paper = true
	p.custom_minimum_size = Vector2(tall * 0.9, tall)
	return p


func given(row: Dictionary) -> String:
	return str(row["name"]).get_slice(" ", 0)


func words(text: String, size: int, c: Color = UiKit.TEXT, face: String = "title") -> Label:
	return UiKit.label(text, size, c, face)


func hold(text: String, share: float) -> Control:
	var b: Control = Control.new()
	b.custom_minimum_size.y = 50
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), UiKit.RAISED)
		b.draw_rect(Rect2(0, 0, b.size.x * share, b.size.y), UiKit.EMBER)
		b.draw_rect(Rect2(Vector2.ZERO, b.size), UiKit.LINE, false, 1.0))
	var l: Label = words(text, 20)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b


# ------------------------------------------------------------------ title

## Whoever is alive stands there. It changes when somebody dies.
func title_a() -> void:
	var xs: Array[float] = [700.0, 420.0, 610.0, 515.0]
	for i: int in 4:
		bust(s.heroes[i + 1], 215.0, xs[i], H + 6, Color("5d5257"))
	bust(s.heroes[0], 330.0, 565.0, H + 22)
	ink(func(c: Control) -> void:
		c.draw_rect(Rect2(0, 0, 300, H), UiKit.SLATE)
		c.draw_line(Vector2(36, 176), Vector2(262, 176), UiKit.LINE, 1.0))
	put(words("First", 40), 36, 58)
	put(words("Expedition", 60), 36, 92)
	put(UiKit.button("Continue", "main", Callable(), "play"), 36, 196, 226, 56)
	put(words("Day 9. Five are left. Floor 6 is open.", 15, UiKit.SOFT, "body"), 36, 258)
	put(UiKit.button("New account"), 36, 300, 140, 48)
	put(UiKit.button("Settings"), 184, 300, 78, 48)


## Nearly nothing, and a page that gets longer.
func title_b() -> void:
	ink(func(c: Control) -> void:
		c.draw_polygon(PackedVector2Array([Vector2(470, -10), Vector2(720, -10), Vector2(706, 372), Vector2(478, 380)]), PackedColorArray([UiKit.PAPER])))
	put(words("They went up", 24, UiKit.SEPIA, "quote"), 504, 22)
	var y: float = 64
	for row: Dictionary in s.memorial.fallen:
		put(words(str(row["name"]), 20, UiKit.SEPIA), 504, y)
		put(words("Floor %d, day %d" % [int(row["floor"]), int(row["day"])], 13, Color("6b5548"), "body"), 504, y + 24)
		y += 56
	ink(func(c: Control) -> void:
		for i: int in 3:
			c.draw_line(Vector2(504, 262 + i * 34), Vector2(690, 261 + i * 34), Color(UiKit.SEPIA, 0.25), 1.0))
	put(words("First Expedition", 60), 40, 120)
	put(UiKit.button("Continue", "main", Callable(), "play"), 40, 214, 210, 56)
	put(UiKit.button("New account"), 40, 284, 130, 48)
	put(UiKit.button("Settings"), 178, 284, 72, 48)


# ------------------------------------------------------------------ loading

func loading_a() -> void:
	var h: HeroData = s.heroes[1]
	bust(h, 440.0, 540.0, H + 40)
	ink(func(c: Control) -> void:
		c.draw_rect(Rect2(0, 0, 330, H), UiKit.SLATE)
		c.draw_rect(Rect2(40, 372, 250, 2), UiKit.LINE)
		c.draw_rect(Rect2(40, 372, 160, 2), UiKit.MARK))
	put(words(h.given_name(), 40), 40, 206)
	var l: Label = UiKit.para("Came through the door on day %d. Has gone up %d times and come back %d times." % [h.arrived_day, h.expeditions, h.expeditions], 17, UiKit.SOFT)
	put(l, 40, 262, 270, 80)
	put(words("Floor 6, The Gorge", 15, UiKit.FAINT, "strong"), 40, 382)


func loading_b() -> void:
	ink(func(c: Control) -> void:
		for i: int in 10:
			var y: float = 376.0 - i * 36.0
			var here: bool = i == 5
			var x: float = 420.0 + i * 9.0
			var wide: float = 280.0 - i * 18.0
			c.draw_rect(Rect2(x, y, wide, 28), UiKit.EMBER if here else UiKit.RAISED if i < 5 else UiKit.SLATE)
			c.draw_rect(Rect2(x, y, wide, 28), UiKit.LINE, false, 1.0)
			c.draw_rect(Rect2(x + 14 + (i * 53) % 90, y + 6, 12, 22), UiKit.SLATE if i <= 5 else UiKit.LINE))
	for row: Dictionary in s.memorial.fallen:
		put(UiKit.glyph("skull", 16, UiKit.TEXT), 640.0 - int(row["floor"]) * 9.0, 382.0 - (int(row["floor"]) - 1) * 36.0)
	put(words("Floor 6", 60), 40, 130)
	put(words("The Gorge", 30, UiKit.SOFT), 40, 194)
	put(UiKit.para("Wargs leap. A shield in the way stops one.", 17, UiKit.SOFT), 40, 246, 280, 60)


# ------------------------------------------------------------------ synthesis

## Two people look at each other. What it costs stands between them.
func synthesis_a() -> void:
	var host: HeroData = s.heroes[0]
	var gone: HeroData = s.heroes[2]
	bust(gone, 350.0, 118.0, H - 40)
	bust(host, 330.0, 608.0, H - 40, Color.WHITE, true)
	ink(func(c: Control) -> void:
		c.draw_rect(Rect2(250, 0, 247, H), Color(UiKit.SLATE, 0.96))
		c.draw_rect(Rect2(0, 346, W, 74), UiKit.SLATE)
		c.draw_line(Vector2(0, 346), Vector2(W, 346), UiKit.LINE, 1.0))
	put(words(gone.given_name(), 30), 24, 352)
	put(words("will not exist any more", 15, UiKit.RED, "strong"), 24, 390)
	var r: Label = words(host.given_name(), 30)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put(r, 520, 352, 203, 36)
	var r2: Label = words("remembers doing it", 15, UiKit.VIOLET, "strong")
	r2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put(r2, 520, 390, 203, 20)
	var f: Dictionary = s.synthesis_forecast(host, gone)
	var c: VBoxContainer = UiKit.col([UiKit.section("Between them"),
		UiKit.para("Went up together %d times. Ate at the same table for a week." % gone.expeditions, 15, UiKit.TEXT),
		UiKit.section("%s gains" % host.given_name()),
		UiKit.row([UiKit.figure("Strength", "+%.1f" % f["stats"]["strength"][0], 20, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Stamina", "+%.1f" % f["stats"]["stamina"][0], 20, UiKit.GREEN), UiKit.spacer(), UiKit.figure("Exp.", "+%d" % int(f["xp"]), 20, UiKit.GREEN)]),
		UiKit.section("%s pays" % host.given_name()),
		UiKit.row([UiKit.figure("Sanity", "-%d" % roundi(f["sanity"]), 20, UiKit.VIOLET), UiKit.spacer(), UiKit.figure("Panic in the base", "+%d" % roundi(f["panic"]), 20, UiKit.RED)])], 9)
	put(c, 266, 20, 215, 300)
	put(hold("Hold to close the door", 0.35), 266, 358, 215, 50)


## Everything one person is, on one sheet. The lines that pass on, and the ones that do not.
func synthesis_b() -> void:
	var host: HeroData = s.heroes[0]
	var gone: HeroData = s.heroes[2]
	bust(gone, 400.0, 140.0, H + 14)
	ink(func(c: Control) -> void:
		c.draw_rect(Rect2(292, 0, W - 292, H), UiKit.SLATE)
		c.draw_line(Vector2(292, 0), Vector2(292, H), UiKit.LINE, 1.0))
	put(words("What %s is" % gone.given_name(), 30), 316, 14)
	var f: Dictionary = s.synthesis_forecast(host, gone)
	var rows: Array = [["Strength %d" % roundi(gone.strength), "+%.1f to %s" % [f["stats"]["strength"][0], host.given_name()], true],
		["What they learned", "+%d experience" % int(f["xp"]), true],
		["%d enemies stopped" % gone.kills, "", false], ["%s, from %s" % [gone.profession, "far away"], "", false],
		["The one who sleeps by the window", "", false], ["Their name", "", false]]
	var y: float = 64
	for row: Array in rows:
		var l: Label = words(row[0], 17, UiKit.TEXT if row[2] else UiKit.FAINT, "body")
		put(l, 316, y)
		if row[2]:
			var to: Label = words(row[1], 17, UiKit.GREEN, "strong")
			to.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			put(to, 540, y, 183, 22)
		else:
			var at: float = y + 13
			ink(func(c: Control) -> void: c.draw_line(Vector2(312, at), Vector2(322 + UiKit.font("body").get_string_size(row[0], 0, -1, 17).x, at - 2), UiKit.RED, 2.0))
		y += 34
	put(UiKit.hairline(), 316, 278, 407, 1)
	put(HeroPlate.face(host, Vector2(56, 60)), 316, 288, 56, 60)
	put(words("%s takes the first two lines." % host.given_name(), 17, UiKit.TEXT, "strong"), 384, 292)
	put(words("The rest goes nowhere. Sanity -%d, panic +%d." % [roundi(f["sanity"]), roundi(f["panic"])], 15, UiKit.VIOLET, "body"), 384, 318)
	put(hold("Hold to use %s up" % gone.given_name(), 0.35), 316, 358, 407, 50)


# ------------------------------------------------------------------ after the expedition

## One page for each of the dead, before any number.
func after_a() -> void:
	var row: Dictionary = s.memorial.fallen[0]
	ink(func(c: Control) -> void: c.draw_rect(Rect2(0, 0, W, H), UiKit.PAPER))
	put(pencil(row, 330), 40, 44, 297, 330)
	put(words(str(row["name"]), 40, UiKit.SEPIA), 372, 70)
	put(words("Floor %d. %s." % [int(row["floor"]), row["killer"]], 17, Color("6b5548"), "body"), 372, 122)
	var said: Label = UiKit.para("\u201c%s\u201d" % row["last_words"], 24, UiKit.SEPIA)
	said.add_theme_font_override("font", UiKit.font("quote"))
	put(said, 372, 164, 330, 90)
	put(words("%d days here. %d enemies stopped." % [int(row["days"]), int(row["kills"])], 15, Color("6b5548"), "body"), 372, 272)
	put(words("1 of 2", 15, Color("6b5548"), "strong"), 372, 372)
	var go: Label = words("Turn the page", 20, UiKit.SEPIA)
	put(go, 590, 366)
	ink(func(c: Control) -> void: c.draw_line(Vector2(590, 393), Vector2(706, 393), UiKit.SEPIA, 1.0))


## Everybody on one page. The dead are the paper in it.
func after_b() -> void:
	put(words("Floor 5 cleared", 30), 28, 10)
	put(words("The Night Camp, 2:22", 15, UiKit.FAINT, "body"), 250, 24)
	var rows: Array = []
	for h: HeroData in s.heroes.slice(0, 3):
		rows.append(h)
	rows.append(s.memorial.fallen[0])
	rows.append(s.memorial.fallen[1])
	var said: Array[String] = ["Bound her own wound. Level 10", "Deep gash, 14 hours on the cots", "Two last blows. Stress 10 to 34"]
	for i: int in 5:
		var y: float = 58.0 + i * 62.0
		if rows[i] is HeroData:
			var h: HeroData = rows[i]
			put(HeroPlate.face(h, Vector2(54, 56)), 28, y, 54, 56)
			put(words(h.given_name(), 20), 96, y + 4)
			put(words(["Level 10", "Deep gash, 14 hours on the cots", "Stress 10 to 34"][i], 15, [UiKit.GREEN, UiKit.RED, UiKit.SOFT][i], "body"), 96, y + 30)
			put(words(["612", "948", "377"][i], 24, UiKit.TEXT, "mono"), 400, y + 12)
		else:
			var at: float = y
			ink(func(c: Control) -> void: c.draw_rect(Rect2(28, at, 432, 56), UiKit.PAPER))
			put(pencil(rows[i], 54), 32, y + 1, 48, 54)
			put(words(str(rows[i]["name"]), 20, UiKit.SEPIA), 96, y + 4)
			put(words(str(rows[i]["killer"]), 15, Color("6b5548"), "body"), 96, y + 30)
	put(UiKit.hairline(true), 484, 58, 1, 306)
	put(UiKit.section("Brought back"), 506, 58, 214, 20)
	var g: Array = [["gold", "Gold", "+3,200"], ["gem", "Gems", "+200"], ["stone", "Stones", "+6"]]
	for i: int in 3:
		put(UiKit.row([UiKit.icon(g[i][0], 18), words(g[i][1], 15, UiKit.SOFT, "label"), UiKit.spacer(), words(g[i][2], 20, UiKit.TEXT, "mono")]), 506, 88 + i * 34, 214, 30)
	put(UiKit.section("What went wrong"), 506, 204, 214, 20)
	put(UiKit.para("Both fell in the first minute, with nobody fresher near them.", 15, UiKit.TEXT), 506, 230, 214, 60)
	put(UiKit.button("Go home", "main", Callable(), "next"), 506, 352, 214, 56)


# ------------------------------------------------------------------ the floors

func _detail_words(x: float, y: float, w: float) -> void:
	put(words("The Gorge", 30), x, y)
	put(words("Floor 6. Annihilation, level 13", 15, UiKit.SOFT, "body"), x, y + 40)
	put(UiKit.para("One road, and too many places to stand above it.", 15, UiKit.SOFT), x, y + 64, w, 40)


## The Tower cut open, on the right. The whole height is always there.
func map_a() -> void:
	_detail_words(36, 30, 300)
	put(UiKit.section("Seen there"), 36, 148, 300, 20)
	put(UiKit.row([words("Wargs", 17, UiKit.TEXT, "strong"), words("Riders", 17, UiKit.TEXT, "strong"), words("Bowmen on both cliffs", 17, UiKit.TEXT, "strong")], 18), 36, 174)
	put(UiKit.section("First clear pays"), 36, 214, 300, 20)
	put(UiKit.row([UiKit.icon("gold", 18), words("3,800", 17, UiKit.TEXT, "mono"), UiKit.icon("gem", 18), words("200", 17, UiKit.TEXT, "mono"), UiKit.icon("stone", 18), words("4", 17, UiKit.TEXT, "mono")], 8), 36, 240)
	put(UiKit.button("Choose who goes", "main", Callable(), "next"), 36, 344, 240, 56)
	for i: int in 10:
		var y: float = 372.0 - i * 40.0
		var open: bool = i <= 5
		var here: bool = i == 5
		ink(func(c: Control) -> void:
			c.draw_rect(Rect2(400 + i * 5, y, 322 - i * 10, 36), UiKit.MARK if here else UiKit.CARD if open else UiKit.SLATE)
			c.draw_rect(Rect2(400 + i * 5, y, 322 - i * 10, 36), UiKit.LINE, false, 1.0))
		put(words(str(i + 1), 20, UiKit.SLATE if here else UiKit.TEXT if open else UiKit.LINE, "mono"), 412 + i * 5, y + 5)
		put(words(FLOORS[i] if open else "Nobody has seen it", 17, UiKit.SLATE if here else UiKit.TEXT if open else UiKit.LINE, "strong"), 446 + i * 5, y + 7)
		if [2, 4, 9].has(i):
			put(UiKit.glyph("crown", 18, UiKit.SLATE if here else UiKit.GOLD if open else UiKit.LINE), 640, y + 9)
		for row: Dictionary in s.memorial.fallen:
			if int(row["floor"]) == i + 1:
				put(UiKit.glyph("skull", 18, UiKit.PAPER), 668, y + 9)


## One road from left to right. Whoever died on a floor stays written there.
func map_b() -> void:
	var at: Array[Vector2] = []
	for i: int in 10:
		at.append(Vector2(52 + i * 71.0, 128 + [22, -18, 6, 30, -10, 8, 34, -14, 16, -20][i]))
	ink(func(c: Control) -> void:
		for i: int in 9:
			c.draw_line(at[i], at[i + 1], UiKit.TEXT if i < 5 else UiKit.LINE, 3.0 if i < 5 else 1.0)
		for i: int in 10:
			var r: float = 26.0 if i == 5 else 20.0 if [2, 4, 9].has(i) else 15.0
			c.draw_circle(at[i], r, UiKit.EMBER if i == 5 else UiKit.RAISED if i < 5 else UiKit.SLATE)
			c.draw_arc(at[i], r, 0, TAU, 40, UiKit.TEXT if i <= 5 else UiKit.LINE, 1.5, true)
		c.draw_rect(Rect2(0, 262, W, 158), UiKit.CARD)
		c.draw_line(Vector2(0, 262), Vector2(W, 262), UiKit.LINE, 1.0))
	put(words("The road up", 24), 28, 12)
	for i: int in 10:
		var n: Label = words(str(i + 1), 17, UiKit.TEXT if i <= 5 else UiKit.LINE, "mono")
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		put(n, at[i].x - 15, at[i].y - 12, 30, 24)
	for row: Dictionary in s.memorial.fallen:
		var p: Vector2 = at[int(row["floor"]) - 1]
		var l: Label = words(given(row), 13, UiKit.PAPER, "strong")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		put(UiKit.glyph("skull", 14, UiKit.PAPER), p.x - 7, p.y + 28)
		put(l, p.x - 34, p.y + 43, 68, 18)
	_detail_words(28, 276, 340)
	put(UiKit.row([UiKit.icon("gold", 18), words("3,800", 17, UiKit.TEXT, "mono"), UiKit.icon("gem", 18), words("200", 17, UiKit.TEXT, "mono"), UiKit.icon("stone", 18), words("4", 17, UiKit.TEXT, "mono")], 8), 400, 290)
	put(words("Wargs, riders, bowmen on both cliffs", 15, UiKit.SOFT, "body"), 400, 318)
	put(UiKit.button("Choose who goes", "main", Callable(), "next"), 480, 350, 240, 56)


# ------------------------------------------------------------------ one person

## To manage: the person fixed on the left, what can be done on the right.
func person_a() -> void:
	var h: HeroData = s.heroes[1]
	put(HeroPlate.make(h, Vector2(250, 420), UiKit.col([UiKit.stars(h.star_rank, 16), words(h.given_name(), 30), words("Level %d %s" % [h.level, h.profession.to_lower()], 15, UiKit.SOFT, "body")], 0)), 0, 0, 250, 420)
	put(UiKit.row([UiKit.tab("Now", true, Callable()), UiKit.tab("Skills", false, Callable()), UiKit.tab("Gear", false, Callable()), UiKit.tab("Story", false, Callable())], 0), 270, 4)
	put(UiKit.sign_button("close", "Close", Callable()), 692, 4)
	put(Meter.make("Health", 100, 100, UiKit.TEXT, "whole"), 270, 72, 210, 40)
	put(Meter.make("Tired", 42, 100, UiKit.BLUE, "42"), 510, 72, 210, 40)
	put(Meter.make("Stress", 31, 100, UiKit.RED, "31"), 270, 122, 210, 40)
	put(Meter.make("Loyalty", 60, 100, UiKit.GOLD, "60"), 510, 122, 210, 40)
	put(UiKit.section("Close to"), 270, 178, 450, 20)
	put(UiKit.row([HeroPlate.face(s.heroes[0], Vector2(48, 50)), UiKit.grow(UiKit.para("%s. Carried them out of Floor 3." % s.heroes[0].given_name(), 15, UiKit.TEXT))], 10), 270, 202, 450, 50)
	put(UiKit.section("Send them to"), 270, 268, 450, 20)
	var line: HBoxContainer = UiKit.row([], 6)
	for t: Array in [["yard", "Train", "on"], ["bed", "Rest", ""], ["pot", "Cook", ""], ["anvil", "Smithy", ""], ["gift", "Gift", ""]]:
		line.add_child(UiKit.grow(UiKit.tile(t[0], t[1], t[2], Callable(), 60)))
	put(line, 270, 294, 450, 50)
	put(UiKit.button("Previous", "", Callable(), "back"), 270, 362, 110, 46)
	put(UiKit.button("Next", "", Callable(), "next"), 388, 362, 90, 46)


## To care: their life on a line, with everything else hung on it.
func person_b() -> void:
	var h: HeroData = s.heroes[1]
	bust(h, 340.0, 600.0, 330)
	ink(func(c: Control) -> void:
		c.draw_rect(Rect2(0, 0, 420, H), UiKit.SLATE)
		c.draw_rect(Rect2(0, 262, W, 158), UiKit.SLATE)
		c.draw_line(Vector2(36, 306), Vector2(712, 306), UiKit.LINE, 2.0)
		for i: int in 5:
			c.draw_circle(Vector2(56 + i * 146, 306), 6, [UiKit.TEXT, UiKit.TEXT, UiKit.RED, UiKit.GOLD, UiKit.MARK][i]))
	put(words(h.given_name(), 60), 36, 24)
	put(UiKit.row([UiKit.stars(h.star_rank, 16), words("Level %d %s" % [h.level, h.profession.to_lower()], 17, UiKit.SOFT, "body")], 10), 36, 98)
	put(UiKit.para("Tired, but steady. Sleeps badly since %s." % given(s.memorial.fallen[1]), 17, UiKit.TEXT), 36, 134, 330, 50)
	put(UiKit.row([UiKit.tile("yard", "Train", "on", Callable(), 60), UiKit.tile("bed", "Rest", "", Callable(), 60), UiKit.tile("gift", "Gift", "", Callable(), 60), UiKit.tile("log", "Skills", "", Callable(), 60)], 6), 36, 196)
	put(UiKit.sign_button("close", "Close", Callable()), 692, 4)
	var told: Array = [["Day 2", "Came through the door"], ["Day 3", "Floor 1. First blood"], ["Day 4", "%s died beside them" % given(s.memorial.fallen[1])], ["Day 6", "Ended the Horn-Father"], ["Now", "In the yard"]]
	for i: int in 5:
		put(words(told[i][0], 13, UiKit.FAINT, "strong"), 44 + i * 146, 320)
		put(UiKit.para(told[i][1], 15, UiKit.TEXT), 44 + i * 146, 338, 128, 60)
