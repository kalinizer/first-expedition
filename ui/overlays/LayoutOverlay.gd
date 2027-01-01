class_name LayoutOverlay extends Control
## Laying out the base: a finger on a building carries it, a finger on the ground moves the view, two fingers zoom. Under what is
## in hand the ground is green or red, and the words below say why. Nothing counts until "Done", every step can be taken back, and
## the light that runs from the chosen building shows the way people will walk from their beds.

signal closed
signal built(id: String)                   # a new one was put up, and this is it

const REACH: float = 1.6                   # metres round a small thing that still touch it

var citadel: ThreeTerraceCitadel
var camera: MasterCamera
var gestures: GestureReader
var placing: String = ""                   # a building that is not up yet, or ""
var laid: Dictionary = {}
var picked: String = ""
var _house: LiftedHouses
var _steps: Array[Dictionary] = []
var _grip: Vector2                         # where on the thing the finger is
var _hover: Dictionary = {}                # the place it has under the finger
var _why: String = ""
var _name: Label
var _words: Label
var _turners: Array[Button] = []
var _undo: Button
var _done: Button
var _kept: PanelContainer
var _bar: Control


static func make(of: ThreeTerraceCitadel, eye: MasterCamera, hands: GestureReader, coming: String = "") -> LayoutOverlay:
	var o: LayoutOverlay = LayoutOverlay.new()
	o.citadel = of
	o.camera = eye
	o.gestures = hands
	o.placing = coming
	return o


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	var c: CitadelState = GameState.session.citadel
	laid = c.laid.duplicate(true)
	var coming: Dictionary = {}
	if placing != "":
		picked = _ground_for(placing)
		coming = {"id": placing, "key": picked}
	_house = LiftedHouses.make(citadel, c, coming)
	_house.set_meta("coming", placing)
	_house.set_meta("on", picked)
	citadel.get_parent().add_child(_house)
	gestures.tapped.connect(_on_tap)
	gestures.swiped.connect(_on_swipe)
	gestures.held.connect(func(at: Vector2) -> void: _lift(at))
	gestures.dragged.connect(_on_drag)
	gestures.dropped.connect(_on_drop)
	gestures.cancelled.connect(_back_down)
	_build_bar()
	if picked != "":
		var it: Dictionary = Layout.spot(_plan(), picked)
		camera.goal_focus = Vector3(it["at"].x, ThreeTerraceCitadel.FLOOR[int(it["ward"])], it["at"].y)
	_show()


## Open ground that is large enough for it, the seed's first. Ground that went away comes back for it.
func _ground_for(id: String) -> String:
	var c: CitadelState = GameState.session.citadel
	var open: Array[String] = c.spots_for(id)
	if not open.is_empty():
		return open[0]
	var base: Dictionary = HomeDimension.row(c.dimension)["plan"]
	for key: String in base["plots"]:
		if Layout.building(c, key) == "" and HomePlan.fits(base, id, key):
			return key
	return ""


func _plan() -> Dictionary:
	return Layout.over(HomeDimension.row(GameState.session.citadel.dimension)["plan"], laid)


func _exit_tree() -> void:
	if is_instance_valid(_house):
		_house.let_go()


# ------------------------------------------------------------------ the bar

func _build_bar() -> void:
	_name = UiKit.fit("", 20, UiKit.TEXT, "title")
	_words = UiKit.fit("", 15, UiKit.SOFT)
	_words.custom_minimum_size.x = 300
	var left: VBoxContainer = UiKit.col([_name, _words], -3)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	_turners = [UiKit.sign_button("back", "Turn left", func() -> void: _turn(-3)), UiKit.sign_button("next", "Turn right", func() -> void: _turn(3))]
	_undo = UiKit.button("Undo", "", _step_back)
	var more: Button = UiKit.button("Layouts", "", _toggle_kept)
	var leave: Button = UiKit.button("Cancel", "", close)
	_done = UiKit.button("Build it here" if placing != "" else "Done", "main", _finish)
	_bar = UiKit.pad(UiKit.row([UiKit.grow(left), _turners[0], _turners[1], _undo, more, leave, _done], 10), 24, 6, 20, 8)
	more.visible = placing == ""
	_bar.anchor_right = 1.0
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_top = -64
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.draw.connect(func() -> void: PageGround.strip(_bar, Rect2(-30, 0, _bar.size.x + 60, _bar.size.y + 20), 0.86))
	add_child(_bar)


func _show() -> void:
	var c: CitadelState = GameState.session.citadel
	var plan: Dictionary = _plan()
	if picked != "" and not _hover.is_empty():
		var now: Dictionary = laid.duplicate()
		now[picked] = _hover
		plan = Layout.over(HomeDimension.row(c.dimension)["plan"], now)
	_house.show_plan(plan, picked, _why != "" and not _hover.is_empty(), not _hover.is_empty())
	for b: Button in _turners:
		b.visible = picked != ""
	_undo.disabled = _steps.is_empty()
	_done.disabled = placing == "" and laid == c.laid
	_name.text = ("Lay out the base" if picked == "" else str(CitadelState.rows()[placing]["name"]) if placing != "" and picked == str(_house.get_meta("on")) else _sentence(Layout.called(c, picked)))
	if _why != "":
		_words.text = _why + "."
		_words.add_theme_color_override("font_color", UiKit.RED)
		return
	_words.add_theme_color_override("font_color", UiKit.SOFT)
	_words.text = "Drag a building. Drag the ground to look around." if picked == "" else _about(c, plan)


static func _sentence(t: String) -> String:
	t = t.trim_prefix("the ")
	return t.left(1).to_upper() + t.substr(1)


## What is worth knowing about the chosen one where it stands: whom it helps, how far it is from the beds, and whether its door is seen.
func _about(c: CitadelState, plan: Dictionary) -> String:
	if not _hover.is_empty():
		return "Let go to put it here."
	var parts: PackedStringArray = []
	var id: String = placing if picked == str(_house.get_meta("on")) and placing != "" else Layout.building(c, picked)
	var spots: Dictionary = c.plots.duplicate()
	if placing != "":
		spots[placing] = str(_house.get_meta("on"))
	for p: Dictionary in Neighbours.pairs():
		if id in [p["a"], p["b"]] and [p["a"], p["b"]].all(func(o: String) -> bool: return c.built(o) or o == placing) and HomePlan.walk(plan, spots, p["a"], p["b"]) <= float(p["within"]):
			parts.append("Close to the %s: %s" % [CitadelState.rows()[p["b"] if p["a"] == id else p["a"]]["name"], (p["text"] as String).to_lower()])
	var there: CitadelState = CitadelState.new()          # the noise and the green, as they would be here
	there.dimension = c.dimension
	there.plots = spots
	there.levels = c.levels.duplicate()
	if placing != "":
		there.levels[placing] = 1
	there.wards = c.wards
	there.laid = laid
	there.garden = c.garden
	for f: Dictionary in Place._find(there):
		if (f["at"] as Array).has(id):
			parts.append(f["text"])
	if not _house._way.is_empty():
		var far: float = Layout.metres(_line(plan))
		parts.append("%d m from the beds, %d s on foot" % [roundi(far), roundi(far / Layout.PACE)])
	var hidden: String = Layout.remark(c, plan, picked)
	if hidden != "":
		parts.append(hidden)
	return ". ".join(parts) + "." if not parts.is_empty() else "It can stand here."


func _line(plan: Dictionary) -> Array[Vector3]:
	return Layout.way(plan, "0/barracks", picked) if picked not in ["", "0/barracks"] and not Layout.spot(plan, picked).is_empty() else [] as Array[Vector3]


func _settled() -> void:
	_hover = {}
	var plan: Dictionary = _plan()
	_house.show_way(plan, _line(plan))
	_show()


# ------------------------------------------------------------------ hands

func _ground(at: Vector2) -> Vector2:
	var plan: Dictionary = _plan()
	for t: int in [2, 1, 0]:
		var p: Vector3 = camera.ground_point(at, ThreeTerraceCitadel.FLOOR[t])
		if Layout.ward_at(plan, Vector2(p.x, p.z)) == t:
			return Vector2(p.x, p.z)
	var q: Vector3 = camera.ground_point(at, ThreeTerraceCitadel.FLOOR[int(Layout.spot(plan, picked)["ward"]) if picked != "" and not Layout.spot(plan, picked).is_empty() else 0])
	return Vector2(q.x, q.z)


## What a finger is on. A wall stands over the ground behind it, so the ground a little further down the screen counts as well.
func _thing_at(at: Vector2) -> String:
	var c: CitadelState = GameState.session.citadel
	var plan: Dictionary = _plan()
	var best: String = ""
	var least: float = INF
	for lower: float in [0.0, 1.2, 2.4]:
		var p: Vector2 = _ground(at) + Vector2(0, lower)
		for key: String in Layout.movable(c, plan):
			if placing != "" and key != picked and Layout.yields(c, key) and lower > 0.0:
				continue
			var q: PackedVector2Array = Layout.corners(Layout.spot(plan, key))
			var d: float = HomePlan._apart(q, p)
			if d <= (0.0 if lower > 0.0 else REACH if (Layout.spot(plan, key)["size"] as Vector2).length() < 5.0 else 0.3) and d + lower * 0.5 < least:
				least = d + lower * 0.5
				best = key
		if best != "":
			return best
	return best


func _on_tap(at: Vector2) -> void:
	picked = _thing_at(at)
	_why = ""
	Sound.play("tap")
	_settled()


func _on_swipe(from: Vector2, at: Vector2) -> void:
	if _lift(from):
		_on_drag(at)
	else:
		gestures.look_around()
		camera.pan_pixels(at - from, true)


func _lift(at: Vector2) -> bool:
	var key: String = _thing_at(at)
	if key == "":
		return false
	picked = key
	_why = ""
	var it: Dictionary = Layout.spot(_plan(), key)
	_grip = (it["at"] as Vector2) - _ground(at)
	_hover = Layout.rounded(it["ward"], it["at"], it["yaw"])
	_house.show_way({}, [] as Array[Vector3])
	Sound.play("tap")
	_show()
	return true


func _on_drag(at: Vector2) -> void:
	if _hover.is_empty():
		return
	var c: CitadelState = GameState.session.citadel
	var to: Vector2 = _ground(at) + _grip
	var base: Dictionary = HomeDimension.row(c.dimension)["plan"]
	var t: int = Layout.ward_at(base, to)
	_hover = Layout.rounded(t if t >= 0 else int(_hover["ward"]), to, float(_hover["yaw"]))
	var now: Dictionary = laid.duplicate()
	now[picked] = _hover
	var plan: Dictionary = Layout.over(base, now)
	_why = Layout.problem(c, plan, picked, Layout.movable(c, plan).filter(func(k: String) -> bool: return k != picked and Layout.yields(c, k)))
	if _why.begins_with("Too close") and _would_swap(c, to):
		_why = ""
	_show()


func _would_swap(c: CitadelState, to: Vector2) -> bool:
	var was: Dictionary = _plan()
	return Layout.movable(c, was).any(func(k: String) -> bool:
		return k != picked and not Layout.yields(c, k) and Geometry2D.is_point_in_polygon(to, Layout.corners(Layout.spot(was, k)))) and Layout.put(c, laid, picked, to, float(_hover["yaw"]))["problem"] == ""


func _on_drop(at: Vector2) -> void:
	if _hover.is_empty():
		return
	_on_drag(at)
	_put(_hover["at"], float(_hover["yaw"]))


## Says no by leaving everything as it was, with the reason under it.
func _put(at: Vector2, yaw: float) -> void:
	var r: Dictionary = Layout.put(GameState.session.citadel, laid, picked, at, yaw)
	_why = r["problem"]
	if _why == "":
		_steps.append(laid)
		laid = r["laid"]
		Sound.play("plant")
	else:
		Sound.play("refuse", -8.0)
	_settled()


func _turn(steps: int) -> void:
	var it: Dictionary = Layout.spot(_plan(), picked)
	var yaw: float = clampf(float(it["yaw"]) + steps * Layout.TURN_STEP, -HomePlan.TURN, HomePlan.TURN)
	if absf(yaw - float(it["yaw"])) > 0.01:
		_put(it["at"], yaw)


func _back_down() -> void:
	_why = ""
	_settled()


func _step_back() -> void:
	laid = _steps.pop_back()
	_why = ""
	_settled()


# ------------------------------------------------------------------ for good

func _finish() -> void:
	var r: Dictionary = GameState.lay_out(laid) if laid != GameState.session.citadel.laid else GameSession.OK
	if r["ok"] and placing != "":
		r = GameState.upgrade_facility(placing, str(_house.get_meta("on")))
	if not r["ok"]:
		_why = r["reason"]
		_show()
		return
	Sound.play("chime", -6.0)
	var new: String = placing
	close()
	if new != "":
		built.emit(new)


func close() -> void:
	closed.emit()
	queue_free()


## The layouts that are kept, and the one the seed made.
func _toggle_kept() -> void:
	if _kept != null:
		_kept.queue_free()
		_kept = null
		return
	var c: CitadelState = GameState.session.citadel
	var list: VBoxContainer = UiKit.col([UiKit.section("Layouts")], 6)
	var all: Array = [{"name": "As you found it", "laid": {}}]
	if c.laid != c.laid_before and not (c.laid_before.is_empty() and c.laid.is_empty()):
		all.append({"name": "As it was last", "laid": c.laid_before})
	for l: Dictionary in all + c.layouts:
		var b: Button = UiKit.button(l["name"], "on" if laid == l["laid"] else "", func() -> void:
			var bad: String = Layout.wrong(c, l["laid"])
			if bad == "":
				_steps.append(laid)
				laid = (l["laid"] as Dictionary).duplicate(true)
			_why = bad
			_toggle_kept()
			_settled())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(b)
	var typed: LineEdit = LineEdit.new()
	typed.placeholder_text = "Name this one"
	typed.max_length = 24
	typed.custom_minimum_size = Vector2(190, UiKit.TOUCH)
	var keep: Button = UiKit.button("Keep", "", func() -> void:
		var r: Dictionary = GameState.lay_out(laid) if laid != c.laid else GameSession.OK
		if r["ok"]:
			r = GameState.keep_layout(typed.text if typed.text.strip_edges() != "" else "Layout %d" % (c.layouts.size() + 1))
		_why = "" if r["ok"] else r["reason"]
		_toggle_kept()
		_show())
	list.add_child(UiKit.row([UiKit.grow(typed), keep], 6))
	_kept = UiKit.card(list, UiKit.SLATE)
	_kept.anchor_left = 1.0
	_kept.anchor_right = 1.0
	_kept.anchor_top = 1.0
	_kept.anchor_bottom = 1.0
	_kept.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_kept.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_kept.offset_right = -20
	_kept.offset_bottom = -72
	add_child(_kept)
