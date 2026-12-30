class_name Pace extends Node
## Keeps a phone or tablet at sixty pictures a second: when the graphics chip cannot follow, the 3D picture gets a little coarser, and
## finer again when there is room. The interface stays sharp. Main adds it on handhelds only. It never changes a fight, only its looks.

const FRAME: float = 1000.0 / 60.0
const WATCH: float = 1.2                    # seconds looked at before anything changes
const PATIENCE: float = 9.0                 # and before it dares to be finer again
const LEAST: float = 0.6                    # of what the level gives

var _time: float = 0.0
var _frames: int = 0
var _card: float = 0.0
var _calm: float = 0.0
var _missed: int = 0


func _ready() -> void:
	Engine.max_fps = 60                     # a tablet turns its screen up to 120 when it is touched; following it only makes heat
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
	var to: float = step(Quality.eased, _time * 1000.0 / _frames, _card / _frames, _calm)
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


## What the share should be, from how long a picture took and how long the chip worked on it, both in milliseconds.
static func step(now: float, frame: float, card: float, calm: float) -> float:
	if card > FRAME * 0.8 and frame > FRAME * 1.08:
		return maxf(LEAST, now * 0.88)
	if now < 1.0 and card < FRAME * 0.55 and frame < FRAME * 1.05 and calm > PATIENCE:
		return minf(1.0, now * 1.06)
	return now
