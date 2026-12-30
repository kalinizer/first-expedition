class_name DepthsPlay extends Control
## The way through the dark, and the Master's part in it: the only light. In every room one thing was really there. Find it and hold
## the light on it before they have to go on. Shades come for the light and put it out for a moment. The rules of what that is worth
## are in core/hero/Depths.gd, and the trial was worked out before the doors closed.

signal finished

const ROOM: float = 8.0                     # seconds in a room, once they are in it
const LAST: float = 8.5
const HOLD: float = 0.8                     # seconds the light has to stay on what was real
const SEES: float = 1.9                     # metres from the light at which it begins to show
const ON_IT: float = 0.65
const LIGHT_SPEED: float = 7.0
const SHADE_SPEED: float = 0.85
const TOUCH: float = 0.55
const OUT_FOR: float = 1.3
const FLOOR: Rect2 = Rect2(-3.7, -2.4, 8.0, 3.7)        # where in a room the light can go

var trial: Dictionary = {}
var view: DepthsView

var _room: int = -1
var _in: float = 0.0                        # seconds in this room
var _wanted: Vector3 = Vector3.ZERO
var _held: float = 0.0
var _out: float = 0.0
var _done: bool = false                     # with this room
var _leave: float = 0.0
var _to_beat: float = 0.0
var _to_blow: float = 1.2
var _blows: int = 0
var _over: bool = false
var _line: Label
var _hint: Label
var _bpm: Label
var _ecg: EcgTrace
var _marks: HBoxContainer
var _words: HBoxContainer
var _dark: ColorRect


static func make(t: Dictionary) -> DepthsPlay:
	var p: DepthsPlay = DepthsPlay.new()
	p.trial = t
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	view = DepthsView.make(trial)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	_line = UiKit.label("", 23, UiKit.IVORY, "title")
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = UiKit.label("", 15, UiKit.SOFT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l: Label in [_line, _hint]:
		l.add_theme_color_override("font_outline_color", Color(0.01, 0.01, 0.02, 0.9))
		l.add_theme_constant_override("outline_size", 6)
	_words = UiKit.row([], 12)
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	var foot: VBoxContainer = UiKit.col([_line, _hint, _words], 8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	foot.offset_left = 40.0
	foot.offset_right = -40.0
	foot.offset_bottom = -26.0
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	_bpm = UiKit.label("88", 30, UiKit.GREEN, "mono")
	_ecg = EcgTrace.make(UiKit.GREEN)
	_ecg.custom_minimum_size = Vector2(150, 34)
	_marks = UiKit.row([], 7)
	var top: HBoxContainer = UiKit.row([_bpm, _ecg, UiKit.spacer(), _marks], 10)
	_ecg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 20.0
	top.offset_right = -20.0
	top.offset_top = 14.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_dark = ColorRect.new()
	_dark.color = Color.BLACK
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	create_tween().tween_property(_dark, "color:a", 0.0, 1.4)
	_enter(mini(Depths.next_room(trial), _last()))


func _last() -> int:
	return (trial["rooms"] as Array).size() - 1


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventScreenDrag or e is InputEventScreenTouch:
		_wanted = view.floor_at(e.position)


func _enter(i: int) -> void:
	_room = i
	_in = 0.0
	_held = 0.0
	_done = false
	_leave = 0.0
	view.enter(i)
	view.found = 0.0
	view.shades.clear()
	var r: Dictionary = trial["rooms"][i]
	_say(str(r["text"]))
	_hint.text = "" if i > 0 else "Move the light. One thing in here was real."
	_wanted = view.middle() + Vector3(-1.2, 0, 0.9)
	view.keepsake = view.middle() + _hidden(i)
	_show_marks()
	if i == _last():
		_offer_words()


## The same life, the same dark: what was real always lies in the same place, and never where the light begins.
func _hidden(i: int) -> Vector3:
	var h: int = absi(hash("%s/%d/%s" % [trial["hero_id"], i, trial["rooms"][i]["text"]]))
	return Vector3(0.6 + float(h % 100) / 100.0 * 3.2, 0, -2.0 + float(h / 100 % 100) / 100.0 * 2.9)


func _say(text: String) -> void:
	_line.text = text
	UiKit.fade_in(_line, 0.6)


func _show_marks() -> void:
	UiKit.clear(_marks)
	for i: int in _last():
		var on: bool = (trial.get("faced", []) as Array).has(i)
		var m: Panel = Panel.new()
		m.custom_minimum_size = Vector2(12, 12)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		m.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD if on else Color(0, 0, 0, 0), UiKit.GOLD if on else UiKit.SOFT if i == _room else UiKit.FAINT, 6))
		_marks.add_child(m)


# ------------------------------------------------------------------ the last room

func _offer_words() -> void:
	UiKit.clear(_words)
	if trial.has("word"):
		return
	_hint.text = "They can hear one thing from you."
	for id: String in Depths.table()["words"]:
		if id.begins_with("_"):
			continue
		var row: Dictionary = Depths.table()["words"][id]
		var b: Button = UiKit.button(str(row["say"]), "", func() -> void: _speak(id))
		b.custom_minimum_size = Vector2(170, 52)
		_words.add_child(b)


func _speak(id: String) -> void:
	if not GameState.speak_in_chamber(id)["ok"]:
		return
	UiKit.clear(_words)
	_hint.text = ""
	_say("\"%s\"" % Depths.table()["words"][id]["say"])
	Sound.play("chime", -6.0)
	view.beat(1.4)


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if _over:
		return
	_vitals(delta)
	if not view.there():
		view.light_at = view.light_at.move_toward(view.middle() + Vector3(-1.2, 0, 0.9), LIGHT_SPEED * 1.4 * delta)
		return
	_in += delta
	if _room == _last():
		_face_themselves(delta)
		return
	_carry_light(delta)
	_shades(delta)
	_look(delta)
	if _done:
		_leave += delta
	if _leave > 2.0 or _in > ROOM + (2.0 if _done else 0.0):
		_enter(_room + 1)
	elif not _done and _in > ROOM - 1.8:
		_done = true                         # too late: they are going on without it
		GameState.face_room(_room, false)
		_say(str(trial["rooms"][_room]["badly"]))
		Sound.play("muffled_2", -4.0)
		view.blow(false)
		view.shades.clear()
		_in = ROOM


func _carry_light(delta: float) -> void:
	var mid: Vector3 = view.middle()
	var to: Vector3 = Vector3(clampf(_wanted.x, mid.x + FLOOR.position.x, mid.x + FLOOR.end.x), 0, clampf(_wanted.z, FLOOR.position.y, FLOOR.end.y))
	view.light_at = view.light_at.move_toward(to, LIGHT_SPEED * delta)
	_out = maxf(0.0, _out - delta)
	view.lit = move_toward(view.lit, 0.0 if _out > 0.0 else 1.0, delta * (9.0 if _out > 0.0 else 2.5))


## One in the first room and one more in each after it. They drift to the light and never quite straight.
func _shades(delta: float) -> void:
	if _done:
		return
	var many: int = mini(_room + 1 + int(view.hurt > 0.6), 5)
	while view.shades.size() < many and _in > 0.8 + view.shades.size() * 0.5:
		var n: int = view.shades.size()
		view.shades.append(view.middle() + Vector3(4.6 if n % 2 == 0 else -4.0, 0, -2.2 + n * 0.8))
	for i: int in view.shades.size():
		var to: Vector3 = view.light_at - view.shades[i]
		var side: Vector3 = Vector3(-to.z, 0, to.x).normalized() * sin(_in * 1.9 + i * 2.0) * 0.6
		if _out > 0.0:
			view.shades[i] -= to.normalized() * 1.6 * delta
		else:
			view.shades[i] += (to.normalized() + side) * (SHADE_SPEED + 0.12 * _room) * delta
			if to.length() < TOUCH:
				_out = OUT_FOR
				_held = 0.0
				Sound.play("muffled_%d" % (1 + i % 3), -2.0)
				view.beat(1.2)


func _look(delta: float) -> void:
	if _done:
		view.found = minf(1.0, view.found + delta) if _held >= HOLD else maxf(0.0, view.found - delta * 2.0)
		return
	var off: float = view.light_at.distance_to(view.keepsake)
	var sees: float = clampf(1.0 - (off - ON_IT) / (SEES - ON_IT), 0.0, 1.0) * view.lit
	view.found = move_toward(view.found, sees * 0.6, delta * 3.0)
	_held = minf(HOLD, _held + delta) if off < ON_IT and view.lit > 0.5 else maxf(0.0, _held - delta)
	if _held >= HOLD:
		_done = true
		view.shades.clear()
		if GameState.face_room(_room, true)["ok"]:
			_say(str(trial["rooms"][_room]["well"]))
			_hint.text = ""
			Sound.play("chime", -2.0)
			view.beat(1.6)
			view.blow(true)
			_show_marks()


## The last beats of the trial as they were: who strikes and who is struck.
func _face_themselves(delta: float) -> void:
	view.lit = maxf(0.0, view.lit - delta)
	view.light_at = view.middle() + Vector3(-0.2, 0, 0.6)
	_to_blow -= delta
	var beats: Array = trial["beats"]
	if _to_blow <= 0.0 and _in < LAST - 1.2:
		_to_blow = 0.95
		var b: Dictionary = beats[maxi(0, beats.size() - 3) + mini(_blows, 2)]
		var before: int = maxi(0, beats.size() - 4) + mini(_blows, 2)
		var well: bool = float(beats[before]["will"]) - float(b["will"]) < 9.0
		_blows += 1
		view.blow(well)
		Sound.play("muffled_%d" % (1 + _blows % 3), -3.0 if well else 1.0)
	if _in > LAST:
		_over = true
		_words.visible = false
		Sound.hush()                          # nothing at all, until the latch
		var t: Tween = create_tween()
		t.tween_property(_dark, "color:a", 1.0, 0.5)
		t.tween_interval(1.3)
		t.tween_callback(func() -> void: finished.emit())


## The heart you hear beats at the rate on the screen, and louder as the will goes.
func _vitals(delta: float) -> void:
	var beats: Array = trial["beats"]
	var now: int = clampi(int((float(_room) + clampf(_in / ROOM, 0.0, 0.99)) / float(_last() + 1) * beats.size()), 0, beats.size() - 1)
	var b: Dictionary = beats[now]
	if _room < _last() or now < beats.size() - 1:     # the last reading would say how it ends
		view.hurt = lerpf(view.hurt, 1.0 - float(b["will"]) / 100.0, delta)
		var tint: Color = UiKit.RED if float(b["will"]) < 30.0 else UiKit.GOLD if float(b["will"]) < 60.0 else UiKit.GREEN
		_bpm.text = str(b["bpm"])
		_bpm.add_theme_color_override("font_color", tint)
		_ecg.color = tint
		_ecg.bpm = float(b["bpm"])
	_to_beat -= delta
	if _to_beat <= 0.0:
		_to_beat = 60.0 / maxf(40.0, float(b["bpm"]))
		Sound.play("heart", lerpf(-3.0, -14.0, 1.0 - view.hurt))
		view.beat(0.5 + view.hurt * 0.5)
