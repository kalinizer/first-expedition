class_name FloorMap extends Sheet
## The Tower cut open: every floor, who died on it, and what is known about the chosen one.
## Opened from the name of the floor on the expedition page, and it leads back there.

signal picked(floor_num: int)

const TALL: float = 48.0
const NARROWER: float = 6.0               # each floor is this much narrower than the one under it

var at: int = 1
var _left: VBoxContainer
var _tower: VBoxContainer
var _scroll: ScrollContainer
var _beside: VBoxContainer                # the side doors of the day, under the stairs


static func make(floor_num: int) -> FloorMap:
	var m: FloorMap = FloorMap.new()
	m.at = floor_num
	return m


func _ready() -> void:
	setup("How far up are you?", 1.0, 1.0, true, "tower")
	_left = UiKit.col([], 8)
	_tower = UiKit.col([], 3)
	_scroll = UiKit.scroll(_tower)
	_beside = UiKit.col([], 3)
	var cols: HBoxContainer = UiKit.row([UiKit.grow(_left, 0.9), UiKit.hairline(true), UiKit.grow(UiKit.col([_scroll, _beside], 6))], 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	_show()
	if not SideDoors.is_door(at):
		_find.call_deferred()


## Brings the chosen floor to the middle of what can be seen.
func _find() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		_scroll.scroll_vertical = roundi((TowerGenerator.top_floor() - at) * (TALL + 3.0) - _scroll.size.y / 2.0 + TALL / 2.0)


func _show() -> void:
	var s: GameSession = GameState.session
	UiKit.clear(_tower)
	for f: int in range(TowerGenerator.top_floor(), 0, -1):
		_tower.add_child(_floor(s, f))
	UiKit.clear(_beside)
	if SideDoors.unlocked(s):
		_doors(s)
	UiKit.clear(_left)
	if SideDoors.is_door(at):
		_about_door(s)
	else:
		_about(s)


## Under the Tower: what stands open beside the stairs until the next dawn. A tap shows it, and the week with it.
func _doors(s: GameSession) -> void:
	_beside.add_child(UiKit.section("Beside the stairs", "until dawn"))
	var line: HBoxContainer = UiKit.row([], 6)
	for id: String in SideDoors.today(s):
		var f: int = SideDoors.number(s, id)
		var been: bool = SideDoors.used(s, id)
		line.add_child(UiKit.grow(UiKit.button(SideDoors.doors()[id]["short"], "on" if at == f else "", func() -> void:
			at = f
			_show(), "check" if been else "door")))
	_beside.add_child(line)


## A side door: what it asks, what it gives, who stayed, and which day has which.
func _about_door(s: GameSession) -> void:
	var row: Dictionary = SideDoors.row(at)
	var c: VBoxContainer = UiKit.col([], 8)
	c.add_child(UiKit.col([UiKit.fit(str(row["name"]), 30, UiKit.TEXT, "title"), UiKit.fit("Gives %s" % row["gives"], 15, UiKit.SOFT)], -2))
	c.add_child(UiKit.para(str(row["rule"]), 15, UiKit.MARK))
	c.add_child(UiKit.para(str(row["intro"]), 15))
	for id: String in Saga.running(s):
		if Saga.task(s, id) != "" and Saga.open(s, id)["goal"] in ["climb", "pair", "whole", "kills"]:
			c.add_child(UiKit.para("%s: %s" % [Saga.of(s)["stories"][id]["title"], Saga.task(s, id)], 15, UiKit.GOLD))
	c.add_child(ExpeditionOverlay.door_pays(at))
	var dead: Array[Dictionary] = lost_on(s, SideDoors.place_of(at))
	if not dead.is_empty():
		var names: Array[String] = []
		for d: Dictionary in dead.slice(-6):
			names.append(str(d["name"]).get_slice(" ", 0))
		c.add_child(UiKit.section("Never came out"))
		c.add_child(UiKit.para(", ".join(names) + ".", 17, UiKit.PAPER))
	c.add_child(UiKit.section("The week"))
	for i: int in SideDoors.DAYS:
		var d: int = SideDoors.day(s) + i
		var those: Array[String] = []
		for id: String in SideDoors.on_day(d):
			those.append(str(SideDoors.doors()[id]["short"]))
		var when: Label = UiKit.label("Today" if i == 0 else "Day %d" % d, 15, UiKit.MARK if i == 0 else UiKit.FAINT)
		when.custom_minimum_size.x = 58
		c.add_child(UiKit.row([when, UiKit.para(", ".join(those), 15, UiKit.TEXT if i == 0 else UiKit.SOFT)], 8))
	_left.add_child(UiKit.scroll(c))
	var why: String = SideDoors.problem(s, at)
	var go: Button = UiKit.button("Choose who goes" if why == "" else "Been through today", "main", func() -> void:
		picked.emit(at)
		close(), "next")
	go.disabled = why != ""
	go.custom_minimum_size.y = 54
	go.add_theme_font_size_override("font_size", 20)
	_left.add_child(go)


static func lost_on(s: GameSession, f: int) -> Array[Dictionary]:
	return s.memorial.fallen.filter(func(row: Dictionary) -> bool: return int(row.get("floor", 0)) == f)


func _floor(s: GameSession, f: int) -> Control:
	var row: Dictionary = Tables.table("floors_1_20")["floors"][str(f)]
	var open: bool = f <= s.highest_open_floor()
	var ink: Color = UiKit.TEXT if open else UiKit.FAINT
	var number: Label = UiKit.label(str(f), 20, UiKit.MARK if f == at else ink, "mono")
	number.custom_minimum_size.x = 28
	var line: HBoxContainer = UiKit.row([number, UiKit.fit(str(row["name"]) if open else "Nobody has seen it", 17, ink, "strong")], 8)
	if s.lived and not Errands.on(s, f).is_empty():             # somebody asked for something up there
		line.add_child(UiKit.glyph("hand", 17, UiKit.GOLD))
	if Moves.line(s, f) != "":                                   # and somebody has plans for it
		line.add_child(UiKit.glyph("eye", 17, UiKit.EMBER))
	if not Echo.at(s, f).is_empty():                             # one they have beaten stands there again
		line.add_child(UiKit.glyph("again", 17, UiKit.VIOLET))
	if not ToldBoss.at(s, f, "").is_empty():                     # and what is told about one of them
		line.add_child(UiKit.glyph("crown", 17, UiKit.VIOLET))
	if not TestRooms.at(s, f).is_empty():
		line.add_child(UiKit.glyph("door", 17, UiKit.VIOLET))
	if row["mode"] == "Boss":
		line.add_child(UiKit.glyph("crown", 17, UiKit.GOLD if open else UiKit.FAINT))
	var dead: int = lost_on(s, f).size()
	if dead > 0:
		line.add_child(UiKit.glyph("skull", 17, UiKit.PAPER))
		line.add_child(UiKit.label(str(dead), 15, UiKit.PAPER, "mono"))
	elif f <= s.floors_cleared:
		line.add_child(UiKit.glyph("check", 17, UiKit.SOFT))
	for c: Control in line.get_children():
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var b: Button = UiKit.line_button(line, f == at, func() -> void:
		at = f
		_show(), TALL)
	b.disabled = not open
	for state: String in ["normal", "hover", "disabled"]:          # a storey is a block, not a line in a list
		b.add_theme_stylebox_override(state, UiKit.box(Color(UiKit.MARK, 0.16) if f == at else UiKit.RAISED if state == "hover" else UiKit.CARD if open else UiKit.SLATE,
			UiKit.MARK if f == at else UiKit.LINE, 1, 10.0, 0))
	return UiKit.pad(b, (f - 1) * NARROWER, 0, (f - 1) * NARROWER, 0)


## What is known: the ground, what was met there, what it pays, and who stayed.
func _about(s: GameSession) -> void:
	var row: Dictionary = Tables.table("floors_1_20")["floors"][str(at)]
	var c: VBoxContainer = UiKit.col([], 8)
	var level: String = ", level %d" % int(row["level"]) if row.has("level") else ""
	c.add_child(UiKit.col([UiKit.fit(str(row["name"]), 30, UiKit.TEXT, "title"), UiKit.fit("Floor %d. %s%s" % [at, row["mode"], level], 15, UiKit.SOFT)], -2))
	c.add_child(UiKit.para(str(row["intro"]), 15))
	var asked: Dictionary = Errands.on(s, at) if s.lived else {}
	if not asked.is_empty():
		c.add_child(UiKit.section(Annals.words("asked")))
		c.add_child(UiKit.para(Errands.task(s, asked), 15, UiKit.GOLD))
	var was: Array[String] = Lore.lines(s, at)
	if not was.is_empty():
		c.add_child(UiKit.section("Before the Tower"))
		c.add_child(UiKit.para(" ".join(was), 15, UiKit.PAPER))
	if Moves.line(s, at) != "":
		c.add_child(UiKit.para(Moves.line(s, at), 15, UiKit.EMBER))
	if TestRooms.line(s, at) != "":
		c.add_child(UiKit.para(TestRooms.line(s, at), 15, UiKit.VIOLET))
	for sign: Array in Echo.signs(s, at) + ToldBoss.signs(s, at, []):
		c.add_child(UiKit.para(sign[1], 15, UiKit.EMBER if sign[2] == "bad" else UiKit.GREEN if sign[2] == "good" else UiKit.VIOLET))
	var dead: Array[Dictionary] = lost_on(s, at)
	if at <= s.floors_cleared or not dead.is_empty():
		c.add_child(UiKit.section("Seen there"))
		c.add_child(UiKit.para(", ".join(seen(at)) + ".", 15, UiKit.TEXT))
	if not dead.is_empty():
		c.add_child(UiKit.section("Never came down"))
		var names: Array[String] = []
		for d: Dictionary in dead.slice(-6):
			names.append(str(d["name"]).get_slice(" ", 0))
		c.add_child(UiKit.para(", ".join(names) + (" and %d more." % (dead.size() - 6) if dead.size() > 6 else "."), 17, UiKit.PAPER))
	if at <= s.floors_cleared:
		c.add_child(UiKit.section("Lying there", "%d of %d" % [s.traces.size(), (Trace.table()["floors"] as Dictionary).size()]))
		c.add_child(UiKit.para(WhyUs.text_of(s, str(at)) if s.traces.has(str(at)) else "Something was lying off the path here. Nobody went to look.", 15, UiKit.PAPER if s.traces.has(str(at)) else UiKit.FAINT))
	for p: Dictionary in WhyUs.pages(s, at):
		c.add_child(UiKit.section(str(WhyUs.table()["lid"]["title"])))
		c.add_child(UiKit.para(str(p["text"]), 15, UiKit.PAPER))
	_left.add_child(UiKit.scroll(c))
	var go: Button = UiKit.button("Choose who goes", "main", func() -> void:
		picked.emit(at)
		close(), "next")
	go.custom_minimum_size.y = 54
	go.add_theme_font_size_override("font_size", 20)
	_left.add_child(go)


## The kinds of enemy a floor can send, by name, in the order they come.
static func seen(f: int) -> Array[String]:
	var t: Dictionary = Tables.table("floors_1_20")
	var out: Array[String] = []
	for w: Dictionary in t["floors"][str(f)]["waves"]:
		var groups: Array = (w.get("any", []) as Array).duplicate()
		if w.has("spawn"):
			groups.append(w["spawn"])
		for g: Array in groups:
			for one: Array in g:
				var name_of: String = t["monsters"][one[0]]["name"]
				if not out.has(name_of):
					out.append(name_of)
	return out
