class_name GardenOverlay extends Control
## Laying out the ground between the buildings. Choose a thing below; a line is drawn with the finger, anything else is put down
## with a touch. Two fingers move the view at any time, one finger does while nothing is chosen. Nothing is paid until "Done".

signal closed

const TAKE: String = "take"

var citadel: ThreeTerraceCitadel
var camera: MasterCamera
var gestures: GestureReader
var kind: String = ""                       # of Garden.kinds(), TAKE, or "" to look around
var hue: String = ""
var now: Array[Dictionary] = []
var _steps: Array[Array] = []
var _drawn: PackedVector2Array = []
var _ward: int = -1
var _last: int = -1                         # the thing put down last, which can still be turned
var _why: String = ""
var _does: String = ""                      # what the last thing does for people, if anything
var _plan: Dictionary
var _node: MeshInstance3D
var _lines: MeshInstance3D
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _name: Label
var _words: Label
var _shelf: HBoxContainer
var _hues: HBoxContainer
var _turn: Button
var _undo: Button
var _done: Button


static func make(of: ThreeTerraceCitadel, eye: MasterCamera, hands: GestureReader) -> GardenOverlay:
	var o: GardenOverlay = GardenOverlay.new()
	o.citadel = of
	o.camera = eye
	o.gestures = hands
	return o


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var c: CitadelState = GameState.session.citadel
	now.assign(c.garden.duplicate(true))
	_plan = c.plan()
	_lines = MeshInstance3D.new()
	_lines.mesh = _mesh
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.material_override = LiftedHouses._paint(true)
	citadel.get_parent().add_child(_lines)
	citadel.show_garden(false)
	gestures.tapped.connect(_on_tap)
	gestures.swiped.connect(_on_swipe)
	gestures.held.connect(_on_tap)
	gestures.dragged.connect(_on_drag)
	gestures.dropped.connect(_on_drop)
	gestures.cancelled.connect(func() -> void:
		_drawn.clear()
		_show())
	_build_bar()
	_grown()


func _exit_tree() -> void:
	for n: Node in [_node, _lines]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(citadel):
		citadel.show_garden(true)


# ------------------------------------------------------------------ the bar

func _build_bar() -> void:
	_name = UiKit.fit("", 20, UiKit.TEXT, "title")
	_words = UiKit.fit("", 15, UiKit.SOFT)
	_words.custom_minimum_size.x = 300
	var left: VBoxContainer = UiKit.col([_name, _words], -3)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	_turn = UiKit.sign_button("next", "Turn it", _turn_last)
	_undo = UiKit.button("Undo", "", _step_back)
	_done = UiKit.button("Done", "main", _finish)
	_hues = UiKit.row([], 4)
	_shelf = UiKit.row([], 0)
	var shelf: ScrollContainer = ScrollContainer.new()
	shelf.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	shelf.custom_minimum_size.y = UiKit.TOUCH
	shelf.add_child(_shelf)
	var bar: Control = UiKit.pad(UiKit.col([shelf, UiKit.row([UiKit.grow(left), _turn, _undo, UiKit.button("Cancel", "", close), _done], 10)], 4), 24, 4, 20, 8)
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.draw.connect(func() -> void: PageGround.strip(bar, Rect2(-30, 0, bar.size.x + 60, bar.size.y + 20), 0.86))
	add_child(bar)
	_hues.anchor_left = 1.0                      # over the bar, so that the bar keeps its height and its buttons their place
	_hues.anchor_right = 1.0
	_hues.anchor_top = 1.0
	_hues.anchor_bottom = 1.0
	_hues.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hues.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hues.offset_right = -20
	add_child(_hues)
	var over: Callable = func() -> void:
		_hues.offset_bottom = -bar.size.y - 6
		_hues.offset_top = _hues.offset_bottom
	bar.resized.connect(over)
	over.call_deferred()


func _fill() -> void:
	UiKit.clear(_shelf)
	var won: Array = Garden.trophies(GameState.session.floors_cleared, now)
	if kind == "trophy" and not won.has(hue):
		hue = won[0] if not won.is_empty() else ""
		kind = "" if won.is_empty() else kind
	if kind != "trophy" and (Garden.table()["trophies"] as Dictionary).has(hue):
		hue = ""
	for id: String in ["", TAKE] + (["trophy"] if not won.is_empty() else []) + Garden.kinds().keys().filter(func(k: String) -> bool: return not k in ["trophy", "bare"]):
		var b: Button = UiKit.tab("Look" if id == "" else "Take away" if id == TAKE else str(Garden.kinds()[id]["name"]), id == kind, func() -> void:
			kind = id
			_why = ""
			_last = -1
			_show())
		_shelf.add_child(b)
	UiKit.clear(_hues)
	if kind == "trophy":
		if won.size() > 1:
			_hues.add_child(UiKit.button("Another one", "", func() -> void:
				hue = won[(won.find(hue) + 1) % won.size()]
				_show(), "next"))
	if kind in ["", TAKE] or not Garden.kinds()[kind].has("hue"):
		return
	for id: String in [""] + Dress.offers(GameState.session.citadel.dimension, "colour"):
		var tint: Color = Color(Dress.rows("colour")[id]["tint"]) if id != "" else UiKit.SLATE
		var b: Button = UiKit.sign_button("close", str(Dress.rows("colour")[id]["name"]) if id != "" else "As it comes", func() -> void:
			hue = id
			_show())
		b.custom_minimum_size = Vector2(UiKit.TOUCH, UiKit.TOUCH)
		(b.get_child(0) as Control).visible = id == ""
		b.draw.connect(func() -> void:
			b.draw_rect(Rect2(6, 6, b.size.x - 12, b.size.y - 12), tint)
			if id == hue:
				b.draw_rect(Rect2(4, 4, b.size.x - 8, b.size.y - 8), UiKit.MARK, false, 3.0))
		_hues.add_child(b)


func _show() -> void:
	_fill()
	var c: CitadelState = GameState.session.citadel
	var due: int = Garden.cost(c.garden, now)
	_turn.visible = _last >= 0 and _last < now.size()
	_undo.disabled = _steps.is_empty()
	_done.disabled = now == c.garden
	_name.text = "Lay out the ground" if kind == "" else "Take away" if kind == TAKE else str(Garden.kinds()[kind]["name"])
	_words.add_theme_color_override("font_color", UiKit.RED if _why != "" else UiKit.SOFT)
	if _why != "":
		_words.text = _why + "."
	elif _does != "":
		_words.text = _does + "."
		_words.add_theme_color_override("font_color", UiKit.GOLD)
	elif due > 0:
		_words.text = "%s Gold for what is new. You have %s." % [UiKit.commas(due), UiKit.commas(c.gold)]
	elif kind == "":
		_words.text = "Choose something above, then draw it or put it down."
	elif kind == TAKE:
		_words.text = "Touch what is to go."
	elif Garden.kinds()[kind].has("draw"):
		_words.text = "Draw it with a finger. %d Gold a metre." % int(Garden.kinds()[kind]["gold"])
	elif kind == "trophy":
		_words.text = "%s. Touch the ground to put it up." % Garden.table()["trophies"][hue]["name"]
	else:
		_words.text = "Touch the ground to put it down. %d Gold." % int(Garden.kinds()[kind]["gold"])
	_draw_lines()


## Everything built again as it would be. It is little enough.
func _grown() -> void:
	if _node != null:
		_node.queue_free()
		_node = null
	if not now.is_empty():
		var k: CitadelKit = CitadelKit.new()
		var row: Dictionary = HomeDimension.row(ThreeTerraceCitadel.dimension)
		GardenBuilder.build(k, now, row["look"], Color(row["lamps"][0]))
		if k._points.size() > 0:
			_node = k.node()
			citadel.get_parent().add_child(_node)
	_show()


func _draw_lines() -> void:
	_mesh.clear_surfaces()
	var some: Array = now.filter(func(i: Dictionary) -> bool: return i["kind"] == "way")
	if _drawn.size() > 1:
		some.append(Garden.thing(kind, _ward, _drawn))
	if some.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for item: Dictionary in some:
		var at: PackedVector2Array = Garden.points(item)
		var y: float = ThreeTerraceCitadel.FLOOR[int(item["ward"])] + 0.1
		var both: Array[PackedVector2Array] = GardenBuilder.sides(at, maxf(0.15, float(Garden.kinds()[item["kind"]]["wide"])))
		for i: int in range(1, at.size()):
			for p: Vector2 in [both[0][i - 1], both[1][i - 1], both[1][i], both[0][i - 1], both[1][i], both[0][i]]:
				_mesh.surface_set_color(Color(LiftedHouses.STILL, 0.4))
				_mesh.surface_add_vertex(Vector3(p.x, y, p.y))
	_mesh.surface_end()


# ------------------------------------------------------------------ hands

func _ground(at: Vector2) -> Vector3:
	for t: int in [2, 1, 0]:
		var p: Vector3 = camera.ground_point(at, ThreeTerraceCitadel.FLOOR[t])
		if Layout.ward_at(_plan, Vector2(p.x, p.z)) == t:
			return Vector3(p.x, p.z, t)
	var q: Vector3 = camera.ground_point(at, ThreeTerraceCitadel.FLOOR[0])
	return Vector3(q.x, q.z, -1)


func _fault(p: Vector2, ward: int) -> String:
	var bad: String = Garden.at_fault(GameState.session.citadel, _plan, kind, ward, p)
	if bad == "" and not Garden.kinds()[kind].has("surface") and kind != "way":
		for home: Array in GroundBuilder.homes:
			if int(home[0]) == ward and Vector2(home[1].x, home[1].z).distance_to(p) < 2.2:
				return "Somebody's house stands there"
	return bad


func _on_tap(at: Vector2) -> void:
	var g: Vector3 = _ground(at)
	var p: Vector2 = Vector2(g.x, g.y)
	_why = ""
	if kind == TAKE:
		_take_away(p, int(g.z))
	elif kind != "" and not Garden.kinds()[kind].has("draw"):
		_put(Garden.thing(kind, int(g.z), [p], 0, hue))
		return
	_show()


func _take_away(p: Vector2, ward: int) -> void:
	var best: int = -1
	var least: float = 1.3
	for i: int in now.size():
		if int(now[i]["ward"]) != ward:
			continue
		for q: Vector2 in Garden._along(Garden.points(now[i]), 0.5):
			if q.distance_to(p) < least:
				least = q.distance_to(p)
				best = i
	if best >= 0:
		_steps.append(now.duplicate(true))
		now.remove_at(best)
		_last = -1
		Sound.play("tap")
		_grown()


func _on_swipe(from: Vector2, at: Vector2) -> void:
	var g: Vector3 = _ground(from)
	if kind in ["", TAKE] or not Garden.kinds()[kind].has("draw"):
		gestures.look_around()
		camera.pan_pixels(at - from, true)
		return
	_ward = int(g.z)
	_drawn.clear()
	_why = _fault(Vector2(g.x, g.y), _ward)
	if _why == "":
		_drawn.append(Vector2(g.x, g.y))
		_on_drag(at)
	else:
		_show()


## Follows the finger while it can, and waits at the last good place while it cannot.
func _on_drag(at: Vector2) -> void:
	if _drawn.is_empty():
		return
	var g: Vector3 = camera.ground_point(at, ThreeTerraceCitadel.FLOOR[_ward])
	var to: Vector2 = Vector2(g.x, g.z)
	var room: float = float(Garden.table()["longest"]) - Garden.long(Garden.thing(kind, _ward, _drawn))
	_why = ""
	while _drawn[-1].distance_to(to) > 0.35 and room > 0.35:
		var next: Vector2 = _drawn[-1].move_toward(to, 0.35)
		_why = _fault(next, _ward)
		if _why != "":
			break
		_drawn.append(next)
		room -= 0.35
	_show()


func _on_drop(at: Vector2) -> void:
	if _drawn.is_empty():
		return
	_on_drag(at)
	var item: Dictionary = Garden.tidied(now, kind, _ward, _drawn)
	_drawn.clear()
	if item.is_empty():
		_show()
		return
	_put(item)


func _put(item: Dictionary) -> void:
	var c: CitadelState = GameState.session.citadel
	_why = "That is over the edge" if int(item["ward"]) < 0 else Garden.problem(c, _plan, item)
	if _why == "" and not Garden.kinds()[kind].has("draw"):
		_why = _fault(Garden.points(item)[0], item["ward"])
	var next: Array[Dictionary] = now.duplicate(true)
	next.append(item)
	if _why == "":
		_why = Garden.wrong(c, next, GameState.session.floors_cleared)
	if _why != "":
		Sound.play("refuse", -8.0)
		_show()
		return
	_does = _gained(now, next)
	_steps.append(now)
	now = next
	_last = now.size() - 1 if not Garden.kinds()[kind].has("draw") else -1
	Sound.play("plant")
	_grown()


## The first thing that counts with it and did not without it, see Place. Or the noise it ends.
func _gained(was: Array, next: Array) -> String:
	var c: CitadelState = GameState.session.citadel
	var there: CitadelState = CitadelState.new()
	for k: String in ["dimension", "plots", "levels", "wards", "laid"]:
		there.set(k, c.get(k))
	var found: Array = []
	for list: Array in [was, next]:
		var all: Array[Dictionary] = []
		all.assign(list)
		there.garden = all
		found.append(Place._find(there).map(func(f: Dictionary) -> String: return f["text"]))
	for t: String in found[1]:
		if not (found[0] as Array).has(t):
			return t
	return "It is quieter behind that" if (found[1] as Array).size() < (found[0] as Array).size() else ""


func _turn_last() -> void:
	_steps.append(now.duplicate(true))
	now[_last]["deg"] = posmod(int(now[_last]["deg"]) + 45, 360)
	_grown()


func _step_back() -> void:
	now.assign(_steps.pop_back())
	_why = ""
	_last = -1
	_grown()


func _finish() -> void:
	var r: Dictionary = GameState.lay_garden(now)
	if not r["ok"]:
		_why = r["reason"]
		_show()
		return
	Sound.play("chime", -6.0)
	close()


func close() -> void:
	closed.emit()
	queue_free()
