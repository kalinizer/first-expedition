class_name FaceDesigner extends Sheet
## A tool for us, not a part of the game: only reachable when the project runs from the Godot editor (see here()).
## Where a face is made. Every line is one gene of Dna, the person on the left follows at once, and the whole of it fits in a short
## text that can be copied and pasted. Nothing is kept until Keep is pressed.

const PAGES: Array[Array] = [["Build", "Body"], ["Head", "Head"], ["Eyes", "Eyes"], ["Nose", "Nose"], ["Mouth", "Mouth"], ["Hair", "Hair"], ["Pose", "Pose"]]
const WITH: Dictionary = {"Jaw": "Head"}          # pages that share a tab
const FACES: Array[String] = ["neutral", "happy", "angry", "sad", "hurt"]
const SWATCH: Dictionary = {"skin": "skins", "hair_color": "hairs"}
const HIDDEN: Array[String] = ["seed"]
const STEPS: int = 40                      # how many changes can be taken back

var hero_id: String = ""
var genes: PackedByteArray = []
var mood: String = "neutral"
var _was: PackedByteArray = []
var _back: Array[PackedByteArray] = []
var _page: String = "Head"
var _stage: PersonStage
var _picture: ColorRect
var _tabs: HBoxContainer
var _list: ScrollContainer
var _said: Label
var _moods: HBoxContainer
var _undo: Button
var _spin: float = 0.0
var _stale: bool = true
var _task: int = -1
var _made: Array = [null, null]
var _dice: int = 0


## False in every exported game, so players never see it.
static func here() -> bool:
	return OS.has_feature("editor") and PersonParts.get_one() != null


static func make(id: String) -> FaceDesigner:
	var d: FaceDesigner = FaceDesigner.new()
	d.hero_id = id
	return d


func _ready() -> void:
	setup("Whose face is this?", 1.0, 1.0, true, "person")
	var h: HeroData = _hero()
	if h == null or PersonParts.get_one() == null:
		body.add_child(UiKit.para("Faces cannot be changed here: the parts they are made of are missing."))
		return
	genes = Dna.of(h.visual)
	_was = genes.duplicate()
	head(UiKit.label(h.given_name(), 17, UiKit.SOFT))
	_undo = UiKit.button("Undo", "", _take_back)
	for b: Button in [UiKit.button("Keep", "main", _keep), UiKit.button("Paste DNA", "", _paste), UiKit.button("Copy DNA", "", _copy)]:
		head(b, true)

	_stage = PersonStage.new()
	add_child(_stage)
	_picture = ColorRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_STOP
	_picture.gui_input.connect(_on_drag)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = preload("res://render/shaders/person_finish.gdshader")
	m.set_shader_parameter("person", _stage.get_texture())
	m.set_shader_parameter("size", Vector2(PortraitStudio.SIZE))
	m.set_shader_parameter("solid", 1.0)
	_picture.material = m
	var frame: AspectRatioContainer = AspectRatioContainer.new()
	frame.ratio = float(PortraitStudio.SIZE.x) / PortraitStudio.SIZE.y
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_picture)
	_moods = UiKit.row([], 0)
	_said = UiKit.fit("Drag the face to turn it.", 13, UiKit.SOFT)
	var left: VBoxContainer = UiKit.col([frame, _moods, _said], 4)

	_tabs = UiKit.row([], 0)
	_list = UiKit.scroll(Control.new())
	var tools: HBoxContainer = UiKit.row([_undo, UiKit.grow(UiKit.button("Similar", "", func() -> void: _shake(0.16))), UiKit.grow(UiKit.button("New face", "", func() -> void: _shake(1.0)))], 6)
	var right: VBoxContainer = UiKit.col([_tabs, _list, tools], 8)
	var cols: HBoxContainer = UiKit.row([UiKit.grow(left, 0.66), UiKit.grow(right)], 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	_show_moods()
	_show_page()


func _hero() -> HeroData:
	return GameState.session.hero(hero_id) if GameState.session != null else null


func _show_moods() -> void:
	UiKit.clear(_moods)
	for f: String in FACES:
		_moods.add_child(UiKit.grow(_tab({"neutral": "Calm"}.get(f, f.capitalize()), f == mood, func() -> void:
			mood = f
			_stale = true
			_show_moods())))


func _show_page() -> void:
	UiKit.clear(_tabs)
	for p: Array in PAGES:
		_tabs.add_child(UiKit.grow(_tab(p[1], p[0] == _page, func() -> void:
			_page = p[0]
			_list.scroll_vertical = 0
			_show_page())))
	var lines: VBoxContainer = UiKit.col([], 2)
	for g: Array in Dna.GENES:
		if WITH.get(g[1], g[1]) == _page and not HIDDEN.has(g[0]):
			lines.add_child(_choice(g) if g[3] == "pick" else _line(g))
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_list.add_child(UiKit.grow(UiKit.pad(lines, 0, 0, 10, 0)))
	_undo.disabled = _back.is_empty()


## Seven of them share half a screen, so they stand closer than tabs elsewhere.
func _tab(text: String, on: bool, on_press: Callable) -> Button:
	var b: Button = UiKit.tab(text, on, on_press)
	for state: String in ["normal", "hover", "pressed"]:
		var tight: StyleBox = b.get_theme_stylebox(state).duplicate()
		tight.content_margin_left = 5.0
		tight.content_margin_right = 5.0
		b.add_theme_stylebox_override(state, tight)
	return b


func _name(text: String) -> Label:
	var l: Label = UiKit.fit(text, 15, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_FILL
	l.custom_minimum_size.x = 118
	return l


func _line(g: Array) -> Control:
	var s: HSlider = SettingsOverlay.slide(0.0 if g[3] == "much" else 1.0, 255.0, 1.0, float(genes[Dna.place(g[0])]))
	var first: Array = [true]
	s.value_changed.connect(func(v: float) -> void:
		if first[0]:                         # one step back for a whole drag, not for every pixel of it
			_remember()
			first[0] = false
		genes[Dna.place(g[0])] = int(v)
		_stale = true)
	s.drag_ended.connect(func(_moved: bool) -> void: first[0] = true)
	return UiKit.row([_name(g[2]), s], 10)


func _choice(g: Array) -> Control:
	var gene: String = g[0]
	var all: Array = Dna.PICKS[gene]
	var now: int = int(genes[Dna.place(gene)]) % all.size()
	if SWATCH.has(gene) or gene == "iris":
		var patches: HBoxContainer = UiKit.row([], 4)
		for i: int in all.size():
			var c: Color = PersonLook.IRIS[i] if gene == "iris" else Color(str(Tables.table("worlds")[SWATCH[gene]][i][3 if gene == "skin" else 2]))
			var b: Button = Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.tooltip_text = str(all[i])
			b.custom_minimum_size = Vector2(24, UiKit.TOUCH)
			for state: String in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(state, UiKit.box(c, UiKit.TEXT if i == now else UiKit.LINE, 0, 2.0, 3 if i == now else 1))
			b.pressed.connect(func() -> void: _set_pick(gene, i))
			patches.add_child(UiKit.grow(b))
		return UiKit.row([_name(g[2]), UiKit.grow(patches)], 10)
	var word: Label = UiKit.fit(str(all[now]).capitalize(), 15, UiKit.TEXT, "strong")
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return UiKit.row([_name(g[2]), UiKit.button("<", "", func() -> void: _set_pick(gene, posmod(now - 1, all.size()))), word,
		UiKit.button(">", "", func() -> void: _set_pick(gene, (now + 1) % all.size()))], 10)


func _set_pick(gene: String, i: int) -> void:
	_remember()
	genes[Dna.place(gene)] = i
	_stale = true
	_show_page()


func _remember() -> void:
	_back.append(genes.duplicate())
	if _back.size() > STEPS:
		_back.pop_front()
	_undo.disabled = false


func _take_back() -> void:
	if _back.is_empty():
		return
	genes = _back.pop_back()
	_stale = true
	_show_page()


## amount 1: anybody at all. Less: somebody who could be their sister or brother.
func _shake(amount: float) -> void:
	_remember()
	_dice += 1
	var rng: DeterministicStream = DeterministicStream.derive(Time.get_ticks_usec(), "FACE", _dice)          # only a suggestion on a screen, no part of the game's own chance
	if amount >= 1.0:
		var v: Dictionary = _hero().visual.duplicate()
		v.erase("dna")
		v["face"] = rng.next_u64() & 0x3fffffff
		v["skin"] = rng.range_i(0, 5)
		v["hair"] = rng.range_i(0, 5)
		v["head"] = "head_" + str(rng.pick(Dna.PICKS["hair"]))
		genes = Dna.born(v)
	else:
		genes = Dna.near(genes, amount, rng)
	_stale = true
	_show_page()


func _copy() -> void:
	DisplayServer.clipboard_set(Dna.text(genes))
	_said.text = "Copied. Anyone can paste it here and get this face."


func _paste() -> void:
	var d: PackedByteArray = Dna.read(DisplayServer.clipboard_get())
	if d.is_empty():
		_said.text = "What was copied is not DNA, or part of it is missing."
		return
	_remember()
	genes = d
	_stale = true
	_said.text = "Pasted."
	_show_page()


func _keep() -> void:
	if genes != _was:
		var r: Dictionary = GameState.restyle(hero_id, Dna.text(genes))
		if not r["ok"]:
			_said.text = r["reason"]
			return
	close()


func _on_drag(e: InputEvent) -> void:
	var by: float = 0.0
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		by = (e as InputEventMouseMotion).relative.x
	if by != 0.0:
		_spin = clampf(_spin + by * 0.009, -1.5, 1.5)
		_stage.spin(_spin)
		_picture.accept_event()


## One face at a time is worked out off the main thread; whatever changed meanwhile is the next one.
func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_stage.seat(_made[0], _made[1])
		_stage.spin(_spin)
		(_picture.material as ShaderMaterial).set_shader_parameter("seed", (_made[0] as PersonLook).seed)
	if _stale and _task < 0 and not genes.is_empty() and _hero() != null:
		_stale = false
		var v: Dictionary = _hero().visual.duplicate()
		Dna.give(v, genes)
		var hand: Array = _made
		var now: String = mood
		_task = WorkerThreadPool.add_task(func() -> void:
			hand[0] = PersonLook.of(v, 1, now)
			hand[1] = (hand[0] as PersonLook).made())


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
