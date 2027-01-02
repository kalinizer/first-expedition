class_name LifeFilm extends Control
## Somebody's life in this house in about a minute: the camera goes from place to place, they stand at the left as they were then,
## and one line says what happened. At the end the place is there and they are not. A tap goes on, Close ends it. See LifeStory.

signal closed()

const STAYS: float = 5.2              # seconds of one scene, and a little more for a long line
const WISHES: Dictionary = {"yard": "Train", "smithy": "Craft", "mess": "Cook", "workshop": "Build", "altar": "Compose", "tactics": "Study", "arena": "Spar",
	"graves": "Mourn", "barracks": "Lounge", "bed": "Lounge", "plaza": "Talk", "gate": "Talk"}
const PAPER: Color = Color("efe3cf")

var who: Dictionary = {}
var _scenes: Array = []
var _n: int = -1
var _left: float = 0.0
var _face: Portrait
var _line: Label
var _day: Label
var _home: ThreeTerraceCitadel
var _eye: MasterCamera
var _was: Array = []
var _crowd: CitadelCrowd
var _them: HeroData


static func make(f: Dictionary, home: ThreeTerraceCitadel, eye: MasterCamera, crowd: CitadelCrowd = null) -> LifeFilm:
	var l: LifeFilm = LifeFilm.new()
	l.who = f
	l._home = home
	l._eye = eye
	l._crowd = crowd
	return l


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scenes = LifeStory.film(who)
	if _home == null or _eye == null:
		var dark: ColorRect = ColorRect.new()
		dark.color = UiKit.SLATE
		dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dark)
	else:
		_them = HeroData.new()
		_them.hero_id = "shade"
		_them.visual = who["visual"]
		_them.star_rank = int(who["star"])
		_was = [_eye.goal_focus, _eye.goal_distance, _eye.side_shift]
	for top: bool in [true, false]:          # the bars of a film. The words stand on the lower one
		var bar: ColorRect = ColorRect.new()
		bar.color = Color("0b0a0c")
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 46
		else:
			bar.offset_top = -112
		add_child(bar)
	_day = UiKit.label("", 15, UiKit.SOFT, "strong")
	_line = UiKit.para("", 21, PAPER)
	_line.add_theme_font_override("font", UiKit.font("quote"))
	var words: VBoxContainer = UiKit.col([_day, _line], 0)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_left = 220
	words.offset_right = -120
	words.offset_top = -102
	words.offset_bottom = -8
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(words)
	var shut: Button = UiKit.button("Close", "", _end)
	shut.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	shut.offset_left = -92
	shut.offset_bottom = 46
	add_child(shut)
	Sound.hold_music(4.0)
	_next()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_next()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_next()


func _next() -> void:
	_n += 1
	if _n >= _scenes.size():
		_end()
		return
	var c: Dictionary = _scenes[_n]
	_left = STAYS + str(c["line"]).length() * 0.022
	_day.text = "Day %d" % int(c["day"])
	_line.text = c["line"]
	UiKit.slide_in(_line, Vector2(0, 8), 0.5, 0.0)
	_show(c)
	if _home != null and _eye != null:
		_go_to(str(c["where"]), c["face"] != "")


## The camera goes to the place, and they stand there as they did. Where the Tower had them, the place stays and they are gone from it.
func _go_to(where: String, there: bool) -> void:
	if _crowd != null:
		_crowd.shade = {}
	if where == "":
		return
	var place: Dictionary = _crowd.shade_place(WISHES.get(where, "Talk")) if _crowd != null else {}
	if where == "plaza":                      # on the stones they came out of
		var ring: Vector3 = ThreeTerraceCitadel.PADS["plaza"]["at"]
		place = {"at": Vector3(ring.x, ThreeTerraceCitadel.height_at(ring.x, ring.z) + 0.12, ring.z), "face": Vector2(0.5, 1.0), "doing": "stand"}
	_eye.goal_focus = (place["at"] if not place.is_empty() else _place(where)) + Vector3(0, 0.9, 0)
	_eye.goal_distance = 11.0
	_eye.side_shift = -0.5
	if there and not place.is_empty():
		place["h"] = _them
		_crowd.shade = place


func _show(c: Dictionary) -> void:
	if _face != null:
		var old: Portrait = _face
		_face = null
		var t: Tween = create_tween()
		t.tween_property(old, "modulate:a", 0.0, 0.6)
		t.tween_callback(old.queue_free)
	if c["face"] == "":
		return                        # the place, and nobody in it
	var tall: float = clampf(size.y * 0.46, 150.0, 330.0)
	_face = Portrait.make(who["visual"], int(who["star"]), false, maxi(2, roundi(tall / 26.0)), true, false, c["face"])
	_face.worn = {"scars": (who.get("marks", []) as Array).size() if float(c["toll"]) > 0.5 else 0, "years": int(who.get("age", 0)), "toll": snappedf(float(c["toll"]), 0.25)}
	_face.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_face.offset_left = 14
	_face.offset_right = 14 + _face.custom_minimum_size.x
	_face.offset_top = -_face.custom_minimum_size.y - 8
	_face.offset_bottom = -8
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.modulate.a = 0.0
	add_child(_face)
	create_tween().tween_property(_face, "modulate:a", 1.0, 0.7)


func _place(where: String) -> Vector3:
	if where == "":
		return Vector3.INF
	var id: String = {"graves": "plaza", "gate": "plaza", "bed": "barracks"}.get(where, where)
	if not ThreeTerraceCitadel.PADS.has(id) or id != "plaza" and GameState.session.citadel.level(id) <= 0:
		id = "barracks"
	return (ThreeTerraceCitadel.PADS[id]["at"] as Vector3) + Vector3(0, 0.8, 0)


func _end() -> void:
	if is_queued_for_deletion():
		return
	if _crowd != null:
		_crowd.shade = {}
	if not _was.is_empty():
		_eye.goal_focus = _was[0]
		_eye.goal_distance = _was[1]
		_eye.side_shift = _was[2]
	closed.emit()
	queue_free()
