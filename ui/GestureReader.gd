class_name GestureReader extends Node
## Turns raw touches into the document's gesture rules, once, for both the base and the Tower.
##   one finger, let go within 250 ms and 12 px  -> tapped
##   one finger, still for 250 ms                -> held (then dragged ... dropped)
##   one finger, moved past 12 px sooner         -> swiped (then dragged ... dropped). Whoever hears that may call look_around(),
##                                                  and the finger moves the view from there on: panned, and flung when it lets go
##   two fingers                                 -> panned and pinched; the one that stays down goes on panning
## On a computer the left button is one finger, the right or middle button pans, the wheel zooms.

signal tapped(at: Vector2)
signal held(at: Vector2)
signal swiped(from: Vector2, at: Vector2)
signal dragged(at: Vector2)
signal dropped(at: Vector2)
signal cancelled()
signal panned(delta: Vector2)
signal flung(speed: Vector2)                # in pixels a second, when a finger that moved the view lets go
signal pinched(factor: float)

const TAP_MS: int = 250                     # 180 lifted people whom a thumb on a tablet only meant to touch
const TAP_SLOP: float = 12.0
const REST_MS: int = 60                     # a finger that lay still this long before it let go throws nothing

enum Phase { NONE, DOWN, HOLDING, SWIPING, TWO, LOOKING }

var phase: Phase = Phase.NONE
var start: Vector2
var last: Vector2
var started_ms: int = 0
var _fingers: Dictionary = {}
var _panning: bool = false
var _speed: Vector2 = Vector2.ZERO
var _moved_ms: int = 0


func _process(_delta: float) -> void:
	if phase == Phase.DOWN and Time.get_ticks_msec() - started_ms >= TAP_MS:
		phase = Phase.HOLDING
		held.emit(last)


## This finger moves the view until it lets go.
func look_around() -> void:
	phase = Phase.LOOKING
	_speed = Vector2.ZERO
	_moved_ms = Time.get_ticks_msec()


func _look(by: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	_speed = _speed.lerp(by * 1000.0 / maxf(8.0, now - _moved_ms), 0.4)
	_moved_ms = now
	panned.emit(by)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_touch(e.index, e.position, e.pressed)
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position)
	elif e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				_touch(0, e.position, e.pressed)
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				_panning = e.pressed
			MOUSE_BUTTON_WHEEL_UP:
				pinched.emit(0.92)
			MOUSE_BUTTON_WHEEL_DOWN:
				pinched.emit(1.08)
	elif e is InputEventMouseMotion:
		if _panning:
			panned.emit(e.relative)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag(0, e.position)


func _touch(index: int, at: Vector2, down: bool) -> void:
	if down:
		_fingers[index] = at
		if _fingers.size() == 1:
			phase = Phase.DOWN
			start = at
			last = at
			started_ms = Time.get_ticks_msec()
		elif _fingers.size() == 2:
			if phase == Phase.HOLDING or phase == Phase.SWIPING:
				cancelled.emit()
			_speed = Vector2.ZERO
			phase = Phase.TWO
		return
	_fingers.erase(index)
	match phase:
		Phase.DOWN:
			tapped.emit(at)
		Phase.HOLDING, Phase.SWIPING:
			dropped.emit(at)
		Phase.LOOKING:
			if Time.get_ticks_msec() - _moved_ms < REST_MS:
				flung.emit(_speed)
		Phase.TWO:
			if _fingers.size() == 1:
				last = _fingers.values()[0]
				look_around()
				return
	if phase != Phase.TWO or _fingers.is_empty():
		phase = Phase.NONE


func _drag(index: int, at: Vector2) -> void:
	if not _fingers.has(index):
		return
	if phase == Phase.TWO and _fingers.size() >= 2:
		var keys: Array = _fingers.keys()
		var a0: Vector2 = _fingers[keys[0]]
		var b0: Vector2 = _fingers[keys[1]]
		_fingers[index] = at
		var a1: Vector2 = _fingers[keys[0]]
		var b1: Vector2 = _fingers[keys[1]]
		panned.emit((a1 + b1 - a0 - b0) / 2.0)
		var d1: float = a1.distance_to(b1)
		if d1 > 20.0:
			pinched.emit(a0.distance_to(b0) / d1)
		return
	_fingers[index] = at
	var by: Vector2 = at - last
	last = at
	match phase:
		Phase.LOOKING:
			_look(by)
		Phase.DOWN:
			if at.distance_to(start) > TAP_SLOP:
				phase = Phase.SWIPING
				swiped.emit(start, at)
		Phase.HOLDING, Phase.SWIPING:
			dragged.emit(at)
