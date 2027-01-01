class_name DressPicker extends VBoxContainer
## What one building is made of, part by part, as pieces of the thing itself. The first of each row is how it always was. A touch
## changes the building behind the panel at once, and touching another changes it again, so nothing has to be confirmed.

signal refused(why: String)

const PIECE: Vector2 = Vector2(48, 48)

var id: String
var _everywhere: bool = false


static func make(building: String) -> DressPicker:
	var p: DressPicker = DressPicker.new()
	p.id = building
	return p


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fill()


func _fill() -> void:
	UiKit.clear(self)
	var c: CitadelState = GameState.session.citadel
	var mine: Dictionary = c.dress.get(id, {})
	for part: String in Dress.parts(id):
		var now: String = mine.get(part, "")
		add_child(UiKit.section(Dress.WORDS[part], str(Dress.rows(part)[now]["name"]) if now != "" else "As it was"))
		var line: HFlowContainer = HFlowContainer.new()
		line.add_theme_constant_override("h_separation", 6)
		line.add_theme_constant_override("v_separation", 6)
		line.add_child(_piece(part, "", now == ""))
		for choice: String in Dress.offers(c.dimension, part):
			line.add_child(_piece(part, choice, now == choice))
		add_child(line)
	var wide: CheckButton = CheckButton.new()
	wide.text = "Change every building that has it"
	wide.button_pressed = _everywhere
	wide.custom_minimum_size.y = UiKit.TOUCH
	wide.toggled.connect(func(on: bool) -> void: _everywhere = on)
	add_child(wide)


func _piece(part: String, choice: String, on: bool) -> Button:
	var called: String = str(Dress.rows(part)[choice]["name"]) if choice != "" else "As it was"
	var b: Button = UiKit.button("", "", func() -> void: _choose(part, choice))
	b.custom_minimum_size = PIECE
	b.tooltip_text = called
	b.accessibility_name = "%s: %s" % [Dress.WORDS[part], called]
	b.toggle_mode = false
	if choice == "":
		var g: TextureRect = UiKit.glyph("close", 20, UiKit.SOFT)
		g.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		b.add_child(g)
	else:
		var shown: ColorRect = ColorRect.new()
		shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		shown.material = _paint("linen" if part == "colour" else Dress.rows(part)[choice]["show"], Color(Dress.rows(part)[choice]["tint"]) if part == "colour" else Color.TRANSPARENT)
		b.add_child(shown)
	var frame: Control = Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.draw.connect(func() -> void: frame.draw_rect(Rect2(Vector2.ONE, frame.size - Vector2.ONE * 2.0), UiKit.MARK if on else UiKit.LINE, false, 3.0 if on else 1.0))
	b.add_child(frame)
	return b


static func _paint(surface: String, colour: Color) -> ShaderMaterial:
	var p: SurfacePreset = Surfaces.preset(surface)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/swatch.gdshader")
	m.set_shader_parameter("colors", load("res://assets/world/world_color.png"))
	m.set_shader_parameter("layer", float(Surfaces.LAYERS.find(p.layer)))
	var mixed: Color = p.tint if colour.a == 0.0 else colour
	m.set_shader_parameter("tint", Vector3(mixed.r, mixed.g, mixed.b))
	m.set_shader_parameter("picture", p.picture)
	m.set_shader_parameter("shown", clampf(1.3 / p.metres, 0.4, 1.0))
	return m


func _choose(part: String, choice: String) -> void:
	var r: Dictionary = GameState.dress_building(Dress.ALL if _everywhere else id, part, choice)
	if not r["ok"]:
		refused.emit(r["reason"])
		return
	Sound.play("plant", -8.0)
	_fill()
