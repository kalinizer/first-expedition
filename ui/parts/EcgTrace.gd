class_name EcgTrace extends Control
## A heart monitor. set_vitals() feeds it; it draws the last six seconds.

var bpm: float = 80.0
var strength: float = 1.0
var color: Color = UiKit.GREEN
var wave: Callable = _heart
var _samples: PackedFloat32Array = []
var _phase: float = 0.0

const SAMPLES: int = 720


static func make(c: Color) -> EcgTrace:
	var e: EcgTrace = EcgTrace.new()
	e.color = c
	e.custom_minimum_size = Vector2(200, 60)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


func _ready() -> void:
	_samples.resize(SAMPLES)


func _heart(p: float) -> float:
	var v: float = 0.10 * exp(-pow((p - 0.18) / 0.03, 2.0))
	v -= 0.16 * exp(-pow((p - 0.275) / 0.018, 2.0))
	v += 1.0 * exp(-pow((p - 0.32) / 0.022, 2.0))
	v -= 0.28 * exp(-pow((p - 0.375) / 0.020, 2.0))
	v += 0.22 * exp(-pow((p - 0.55) / 0.045, 2.0))
	return v


func _process(delta: float) -> void:
	var n: int = maxi(1, roundi(delta * SAMPLES / 6.0))
	_samples = _samples.slice(mini(n, SAMPLES))
	for i: int in mini(n, SAMPLES):
		_phase = fmod(_phase + bpm / 60.0 * delta / n, 1.0)
		_samples.append(wave.call(_phase) * strength)
	queue_redraw()


func _draw() -> void:
	for i: int in 5:
		draw_line(Vector2(0, size.y * i / 4.0), Vector2(size.x, size.y * i / 4.0), Color(UiKit.LINE, 0.5))
	var pts: PackedVector2Array = []
	for i: int in SAMPLES:
		pts.append(Vector2(size.x * i / (SAMPLES - 1.0), size.y * (0.68 - _samples[i] * 0.56)))
	draw_polyline(pts, color, 2.0)
	draw_circle(pts[SAMPLES - 1], 2.6, color)
