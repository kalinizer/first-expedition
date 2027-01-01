class_name Pace extends Node
## Keeps a phone or tablet at sixty pictures a second: when the graphics chip cannot follow, the 3D picture gets a little coarser, and
## finer again when there is room. The interface stays sharp. On a computer it only keeps the cap. It never changes a fight, only its looks.
## With "saver" on there are thirty pictures a second, on any device, and hardly any while the game is not the window in front.

const FRAME: float = 1000.0 / 60.0
const WATCH: float = 1.2                    # seconds looked at before anything changes
const PATIENCE: float = 9.0                 # and before it dares to be finer again
const LEAST: float = 0.6                    # of what the level gives
const SAVED: int = 30
const BEHIND: int = 10                      # while another window is in front

static var saver: bool = false

var _time: float = 0.0
var _frames: int = 0
var _card: float = 0.0
var _calm: float = 0.0
var _missed: int = 0


func _ready() -> void:
	set_cap()
	if not OS.has_feature("mobile"):
		set_process(false)
		return
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	if delta > 0.25:                        # something was loaded; that says nothing about the chip
		_restart()
		return
	_time += delta
	_frames += 1
	_card += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _time < WATCH:
		return
	_calm += _time
	var to: float = step(Quality.eased, _time * 1000.0 / _frames, _card / _frames, _calm, 1000.0 / SAVED if saver else FRAME)
	_missed = _missed + 1 if to < Quality.eased else 0
	if to < Quality.eased and _missed < 2:      # one bad second is a hiccup, two are a habit
		to = Quality.eased
	if to != Quality.eased:
		_calm = 0.0
		Quality.ease_to(to)
	_restart()


func _restart() -> void:
	_time = 0.0
	_frames = 0
	_card = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_cap(what == NOTIFICATION_APPLICATION_FOCUS_IN)
		_restart()


static func set_saver(on: bool) -> void:
	saver = on
	set_cap()


static func set_cap(in_front: bool = true) -> void:
	Engine.max_fps = cap(OS.has_feature("mobile"), saver, in_front)


## The most pictures a second, 0 for as many as the screen shows. A tablet turns its screen up to 120 when it is touched; following it only makes heat.
static func cap(handheld: bool, saves: bool, in_front: bool) -> int:
	if saves:
		return SAVED if in_front else BEHIND
	return 60 if handheld else 0


## What the share should be, from how long a picture took and how long the chip worked on it, both in milliseconds.
static func step(now: float, frame: float, card: float, calm: float, full: float = FRAME) -> float:
	if card > full * 0.8 and frame > full * 1.08:
		return maxf(LEAST, now * 0.88)
	if now < 1.0 and card < full * 0.55 and frame < full * 1.05 and calm > PATIENCE:
		return minf(1.0, now * 1.06)
	return now
