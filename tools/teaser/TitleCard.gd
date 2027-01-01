extends Control
## The name of the game as its own title screen writes it, in the middle and with nothing beside it. No date, no platform, no promise.

var lasts: float = 3.0
var under: String = ""                 # words under the name instead of its motto
var _t: float = 0.0
var _layers: Array[Array] = []           # [picture, how far it moves]
var _words: Control
var _cover: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	for l: Array in [["sky", 5.0], ["far", 12.0]]:
		var r: TextureRect = TextureRect.new()
		r.texture = load("res://assets/title/%s.webp" % l[0])
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = -20.0
		r.offset_right = 20.0
		add_child(r)
		_layers.append([r, l[1]])
	add_child(_rect(Color(UiKit.NIGHT.darkened(0.45), 0.72)))
	var words: VBoxContainer = UiKit.col([UiKit.label(Tables.word("game_title"), 58, UiKit.IVORY, "title")], 4)
	words.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rule: Control = Control.new()
	rule.custom_minimum_size = Vector2(0, 18)
	rule.draw.connect(func() -> void:
		var m: Vector2 = Vector2(rule.size.x * 0.5, 9.0)
		var none: Color = Color(UiKit.GILT, 0.0)
		rule.draw_polyline_colors(PackedVector2Array([m - Vector2(150, 0), m, m + Vector2(150, 0)]), PackedColorArray([none, UiKit.GILT, none]), 1.0, true)
		rule.draw_colored_polygon(PackedVector2Array([m - Vector2(4, 0), m - Vector2(0, 4), m + Vector2(4, 0), m + Vector2(0, 4)]), UiKit.GILT))
	words.add_child(rule)
	var door: TitleScreen = TitleScreen.new()
	var motto: Label = UiKit.label(door._motto() if under.is_empty() else under, 19, Color(UiKit.IVORY, 0.82), "quote")
	door.free()
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(motto)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(words)
	_words = words
	_cover = _rect(Color.BLACK)
	add_child(_cover)
	_process(0.0)


func _rect(c: Color) -> ColorRect:
	var r: ColorRect = ColorRect.new()
	r.color = c
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


func _process(delta: float) -> void:
	_t += delta
	for l: Array in _layers:
		(l[0] as Control).position.x = -20.0 + float(l[1]) * (_t / lasts - 0.5)
	_words.modulate.a = smoothstep(0.25, 0.9, _t)
	_cover.color.a = maxf(1.0 - smoothstep(0.0, 0.5, _t), smoothstep(lasts - 0.6, lasts - 0.05, _t))
