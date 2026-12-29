class_name FarewellOverlay extends Sheet
## One page for each person who did not come home, then the wall with everybody who ever died here, and the
## question of a funeral. It comes before the numbers of the debrief, and it comes again if the app is
## closed before the question is answered. What it says was written when they died and is never changed.

signal done

const NIGHT: Color = Color("090c11")
const GREY_AFTER: float = 0.9          # seconds the light stays on them
const GREY_OVER: float = 2.6

var lost: Array[Dictionary] = []       # rows of the Memorial Archive
var at: int = 0
var _stage: HBoxContainer


## True when this report still owes somebody a goodbye.
static func owed(report: Dictionary) -> bool:
	return not (report.get("dead", []) as Array).is_empty() and not report.has("funeral") and not report.get("mock", false)


static func make(report: Dictionary) -> FarewellOverlay:
	var f: FarewellOverlay = FarewellOverlay.new()
	for d: Dictionary in report["dead"]:
		var row: Dictionary = GameState.session.memorial.of(d["id"])
		if not row.is_empty():
			f.lost.append(row)
	return f


func _ready() -> void:
	setup("", 1.0, 1.0, false)
	backdrop.color = NIGHT
	panel.add_theme_stylebox_override("panel", UiKit.box(NIGHT, NIGHT, 0, 0.0, 0))
	body.get_child(0).visible = false
	body.add_theme_constant_override("separation", 0)
	_stage = UiKit.row([], 0)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_stage)
	if lost.is_empty():
		_wall()
	else:
		_person()


# ------------------------------------------------------------------ one of them

func _person() -> void:
	UiKit.clear(_stage)
	var f: Dictionary = lost[at]
	_stage.add_child(UiKit.grow(_light_goes_out(f), 0.50))
	var told: VBoxContainer = UiKit.col([], 0)
	told.alignment = BoxContainer.ALIGNMENT_CENTER
	told.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var name_of: Label = UiKit.fit(f["name"], 40, UiKit.TEXT, "title")
	var parts: Array[Control] = [
		UiKit.fit(_where(f), 15, UiKit.FAINT, "strong"),
		name_of,
		UiKit.row([UiKit.stars(int(f["star"]), 15), UiKit.fit(who(f), 17, UiKit.SOFT)], 9),
		UiKit.pad(UiKit.para(str(f.get("how", "")) if str(f.get("how", "")) != "" else str(f["cause"]) + ".", 17, UiKit.TEXT), 0, 11, 0, 0),
	]
	if str(f.get("last_words", "")) != "":
		parts.append(UiKit.pad(_said(str(f["last_words"])), 0, 11, 0, 0))
	parts.append(UiKit.pad(_numbers(f), 0, 13, 0, 0))
	var left: Control = _left_behind(f)
	if left != null:
		parts.append(UiKit.pad(left, 0, 13, 0, 0))
	for i: int in parts.size():
		told.add_child(parts[i])
		UiKit.fade_in(parts[i], 0.7, 0.25 + 0.42 * i)
	var last: bool = at == lost.size() - 1
	var next: Button = UiKit.button("To the wall" if last else "Next", "", func() -> void:
		at += 1
		if at < lost.size():
			_person()
		else:
			_wall(), "next")
	next.custom_minimum_size.x = 132
	var foot: HBoxContainer = UiKit.row([UiKit.fit("%d of %d" % [at + 1, lost.size()] if lost.size() > 1 else "", 15, UiKit.FAINT, "mono"), next], 10)
	_stage.add_child(UiKit.grow(UiKit.pad(UiKit.col([UiKit.scroll(told), foot], 6), 26, 14, 20, 14)))


## Their picture, with the light of their rank going out behind them.
func _light_goes_out(f: Dictionary) -> Control:
	var c: Control = Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.clip_contents = true
	var grey: HeroPlate = HeroPlate.of(f["visual"], int(f["star"]), null, Vector2.ZERO, null, true)
	var lit: HeroPlate = HeroPlate.of(f["visual"], int(f["star"]), null, Vector2.ZERO)
	for p: HeroPlate in [grey, lit]:
		p.shade = 0.18
		p.set("whole", true)
		p.lean = 0.56
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.add_child(p)
	if UiKit.motion:
		var t: Tween = lit.create_tween()
		t.tween_property(lit, "modulate:a", 0.0, GREY_OVER).set_delay(GREY_AFTER).set_trans(Tween.TRANS_SINE)
		t.tween_callback(lit.hide)
	else:
		lit.hide()
	return c


static func _where(f: Dictionary) -> String:
	return "Day %d, Floor %d" % [int(f["day"]), int(f["floor"])] if int(f["floor"]) > 0 else "Day %d" % int(f["day"])


static func who(f: Dictionary) -> String:
	var age: int = int(f.get("age", 0))
	return "%s of %s%s" % [f["profession"], f["world"], ", %d years old" % age if age > 0 else ""]


## What they said, set apart by one upright line.
static func _said(text: String) -> Control:
	var bar: ColorRect = UiKit.hairline(true)
	bar.color = UiKit.FAINT
	bar.custom_minimum_size.x = 2
	var l: Label = UiKit.para("\u201c%s\u201d" % text, 20, UiKit.TEXT)
	return UiKit.row([bar, l], 12)


static func _numbers(f: Dictionary) -> Control:
	var line: HBoxContainer = UiKit.row([], 30)
	var days: int = int(f.get("days", 0))
	for n: Array in [["Day with us" if days == 1 else "Days with us", days], ["Times in the Tower", int(f.get("expeditions", 0))], ["Kills", int(f["kills"])]]:
		if int(n[1]) > 0 or n[0] == "Kills":
			line.add_child(UiKit.col([UiKit.label(str(n[1]), 24, UiKit.TEXT, "mono"), UiKit.label(n[0], 14, UiKit.FAINT)], -5))
	return line


## The two or three who take it hardest, and how.
static func _left_behind(f: Dictionary) -> Control:
	var rows: Array = f.get("mourners", [])
	if rows.is_empty():
		return null
	var c: VBoxContainer = UiKit.col([], 5)
	for i: int in mini(rows.size(), 2):
		var m: Dictionary = rows[i]
		var line: Label = UiKit.para(m["line"], 15, UiKit.SOFT)
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.add_child(UiKit.row([HeroPlate.face_of(m["visual"], int(m["star"]), null, Vector2(44, 38)), line], 10))
	return c


# ------------------------------------------------------------------ all of them

func _wall() -> void:
	UiKit.clear(_stage)
	var s: GameSession = GameState.session
	var today: Array = lost.map(func(f: Dictionary) -> String: return f["id"])
	var names: HFlowContainer = HFlowContainer.new()
	names.add_theme_constant_override("h_separation", 6)
	names.add_theme_constant_override("v_separation", 6)
	var n: int = 0
	var many: int = s.memorial.fallen.size()
	var card: Vector2 = Vector2(122, 164) if many <= 6 else Vector2(92, 128) if many <= 12 else Vector2(74, 106)      # few names get more room
	for i: int in range(s.memorial.fallen.size() - 1, -1, -1):
		var f: Dictionary = s.memorial.fallen[i]
		var new: bool = today.has(f["id"])
		var words: VBoxContainer = UiKit.col([UiKit.fit(str(f["name"]).get_slice(" ", 0), 16, UiKit.TEXT if new else UiKit.SOFT, "title"), UiKit.fit("Day %d" % int(f["day"]), 13, UiKit.FAINT)], -4)
		var p: HeroPlate = HeroPlate.of(f["visual"], int(f["star"]), null, card, words, true)
		names.add_child(p)
		if new:
			var candle: ColorRect = ColorRect.new()
			candle.color = UiKit.GOLD
			candle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			candle.offset_top = -2
			p.add_child(candle)
		UiKit.fade_in(p, 0.5, minf(0.08 * n, 1.2))
		n += 1
	var count: String = "One name on the wall" if n == 1 else "%s names on the wall" % _count(n)
	_stage.add_child(UiKit.grow(UiKit.pad(UiKit.col([UiKit.label("Everyone we have lost", 28, UiKit.TEXT, "title"), UiKit.label(count, 16, UiKit.FAINT), UiKit.pad(UiKit.scroll(names), 0, 8, 0, 0)], -1), 20, 14, 18, 14), 1.25))
	((_stage.get_child(0).get_child(0) as Control).get_child(2) as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var given: Array = lost.map(func(f: Dictionary) -> String: return str(f["name"]).get_slice(" ", 0))
	var c: VBoxContainer = UiKit.col([], 8)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if s.heroes.is_empty():
		c.add_child(_title("Nobody is left"))
		c.add_child(UiKit.para("There is no one to stand at the wall with you.", 16))
		c.add_child(_choice("none", "Close the gate", ""))
	else:
		c.add_child(_title("What do we do for %s?" % listed(given)))
		c.add_child(UiKit.para("%s waiting in the courtyard." % ("One person is" if s.heroes.size() == 1 else "%s people are" % _count(s.heroes.size())), 16))
		for kind: String in Grief.rules()["funeral"]:
			var row: Dictionary = Grief.funeral_row(kind)
			c.add_child(_choice(kind, row["label"], "Needs %d rations" % int(row["rations"]) if s.citadel.rations < float(row["rations"]) else str(row["hint"])))
	var shelf: PanelContainer = PanelContainer.new()
	shelf.add_theme_stylebox_override("panel", UiKit.box(UiKit.SLATE, UiKit.SLATE, 0, 20.0, 0))
	shelf.add_child(c)
	shelf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.add_child(UiKit.grow(shelf))


static func _count(n: int) -> String:
	return ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"][n] if n <= 12 else str(n)


static func _title(text: String) -> Label:
	var l: Label = UiKit.para(text, 26, UiKit.TEXT)
	l.add_theme_font_override("font", UiKit.font("title"))
	l.add_theme_constant_override("line_spacing", -5)
	return l


## "Ama", "Ama and Bo", "Ama, Bo and Cy". Four or more are "the four of them".
static func listed(names: Array) -> String:
	match names.size():
		0:
			return "them"
		1:
			return names[0]
		2, 3:
			return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, -1))), names[-1]]
	return "the %s of them" % (["four", "five"][names.size() - 4] if names.size() < 6 else str(names.size()))


func _choice(kind: String, text: String, hint: String) -> Button:
	var b: Button = UiKit.button("", "", func() -> void:
		if GameState.hold_funeral(kind)["ok"]:
			if kind == "honours":
				Sound.play("chime", -6.0)
			done.emit()
			close())
	b.custom_minimum_size.y = 56
	b.disabled = hint.begins_with("Needs")
	var line: VBoxContainer = UiKit.col([UiKit.fit(text, 19, UiKit.FAINT if b.disabled else UiKit.TEXT, "title")], -4)
	if hint != "":
		line.add_child(UiKit.fit(hint, 14, UiKit.FAINT))
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 14
	line.offset_right = -14
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(line)
	return b
