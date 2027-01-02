class_name CrestPage extends Sheet
## Where the crest of the house is put together. What has not been found yet says what it takes.

signal sewn

var _now: Dictionary = {"shape": 0, "cloth": 0, "sign": "door"}
var _all: HBoxContainer
var _said: Label


func _ready() -> void:
	setup("What stands on your cloth?", 0.78, 0.94)
	if not GameState.session.crest.is_empty():
		_now = GameState.session.crest.duplicate()
	_all = UiKit.row([], 18)
	_all.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_all)
	_said = UiKit.para("", 15, UiKit.SOFT)
	body.add_child(_said)
	_show()


func _show() -> void:
	UiKit.clear(_all)
	var left: VBoxContainer = UiKit.col([CrestView.make(_now, 150.0), UiKit.button("Sew it on", "main", func() -> void:
		var r: Dictionary = GameState.set_crest(int(_now["shape"]), int(_now["cloth"]), str(_now["sign"]))
		if not r["ok"]:
			_said.text = str(r["reason"]) + "."
			return
		sewn.emit()
		close())], 14)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	_all.add_child(left)
	var c: VBoxContainer = UiKit.col([], 8)
	c.add_child(UiKit.section("Sign"))
	var signs: HFlowContainer = HFlowContainer.new()
	signs.add_theme_constant_override("h_separation", 6)
	signs.add_theme_constant_override("v_separation", 6)
	for id: String in Crest.SIGNS:
		var has: bool = Crest.found(GameState.session, id) or _now["sign"] == id
		var b: Button = _cell(_now["sign"] == id, func() -> void:
			if not has:
				_said.text = "%s: %s." % [Crest.SIGNS[id][1], str(Crest.SIGNS[id][2]).to_lower()]
				return
			_now["sign"] = id
			_said.text = str(Crest.SIGNS[id][1])
			_show())
		var g: TextureRect = UiKit.glyph(str(Crest.SIGNS[id][0]), 26, UiKit.TEXT if has else Color(UiKit.FAINT, 0.4))
		_in(b, g)
		b.accessibility_name = "%s%s" % [Crest.SIGNS[id][1], "" if has else ", not found yet: " + str(Crest.SIGNS[id][2])]
		signs.add_child(b)
	c.add_child(signs)
	c.add_child(UiKit.section("Shape"))
	c.add_child(_line(Crest.SHAPES, "shape"))
	c.add_child(UiKit.section("Cloth"))
	c.add_child(_line(Crest.CLOTHS, "cloth"))
	var down: ScrollContainer = UiKit.scroll(c)
	down.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	down.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_all.add_child(down)


func _line(many: int, part: String) -> HFlowContainer:
	var f: HFlowContainer = HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	for i: int in many:
		var b: Button = _cell(int(_now[part]) == i, func() -> void:
			_now[part] = i
			_show())
		var c: Dictionary = _now.duplicate()
		c[part] = i
		_in(b, CrestView.make(c, 38.0))
		b.accessibility_name = "%s %d" % [part.capitalize(), i + 1]
		f.add_child(b)
	return f


func _cell(on: bool, press: Callable) -> Button:
	var b: Button = UiKit.button("", "on" if on else "", press)
	b.custom_minimum_size = Vector2(52, 52)
	return b


func _in(b: Button, what: Control) -> void:
	var mid: CenterContainer = CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(what)
	b.add_child(mid)
