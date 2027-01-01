class_name MasterCamera extends Camera3D
## The tilted bird's-eye camera: 38 degrees down, 30 degree lens. It looks at a point on the ground and
## keeps that point inside limits. The ground stays under the finger that moves it.

const PITCH: float = 38.0                   # 50 until 2 January 2027: people were drawn as if seen from almost level, the ground was not
const SHORTER: float = 0.833                 # how tall people stand now (LiveFigures.fit_to_pitch) against the heights measured at 50
const FOLLOWS: float = 7.0                  # how fast it goes where it should be

static var shaking: bool = true             # "Camera shake" in Settings

@export var limits: Rect2 = Rect2(-12, -9, 24, 20)
@export var min_distance: float = 14.0
@export var max_distance: float = 46.0

var pitch: float = PITCH                     # only PhotoMode changes it
var focus: Vector3 = Vector3.ZERO
var distance: float = 34.0
var goal_focus: Vector3 = Vector3.ZERO
var goal_distance: float = 34.0
var shake: float = 0.0
## Shifts the picture sideways so a panel on the right does not cover what is in focus. 0 to 1.
var side_shift: float = 0.0


func _ready() -> void:
	fov = 30.0
	keep_aspect = Camera3D.KEEP_HEIGHT
	near = 1.0
	far = 520.0
	Ink.lines(self)
	snap()


func snap() -> void:
	focus = goal_focus
	distance = goal_distance
	h_offset = side_shift * distance * 0.17       # there means there: a rest that still glides kept the pins waiting
	_place()


func _process(delta: float) -> void:
	var k: float = 1.0 - exp(-delta * FOLLOWS)
	focus = focus.lerp(goal_focus, k)
	distance = lerpf(distance, goal_distance, k)
	h_offset = lerpf(h_offset, side_shift * distance * 0.17, k)
	shake = maxf(0.0, shake - delta * 1.8)
	_place()


func _place() -> void:
	var a: float = deg_to_rad(pitch)
	var jolt: Vector3 = Vector3(sin(Time.get_ticks_msec() * 0.071), cos(Time.get_ticks_msec() * 0.053), 0) * shake * shake * (0.35 if shaking else 0.0)
	position = focus + Vector3(0, sin(a), cos(a)) * distance + jolt
	rotation = Vector3(-a, 0, 0)


## How far the ground goes by under a finger that moves this much.
func on_ground(screen_delta: Vector2) -> Vector3:
	var per_pixel: float = 2.0 * distance * tan(deg_to_rad(fov / 2.0)) / get_viewport().get_visible_rect().size.y
	return Vector3(screen_delta.x, 0.0, screen_delta.y / sin(deg_to_rad(pitch))) * per_pixel


## at_once: the picture goes with the finger, instead of coming after it. Returns how far it really went.
func pan_pixels(screen_delta: Vector2, at_once: bool = false) -> Vector3:
	var was: Vector3 = goal_focus
	var by: Vector3 = on_ground(screen_delta)
	goal_focus.x = clampf(goal_focus.x - by.x, limits.position.x, limits.end.x)
	goal_focus.z = clampf(goal_focus.z - by.z, limits.position.y, limits.end.y)
	if at_once:
		focus += goal_focus - was
	return goal_focus - was


## Lets the view run on after a finger has thrown it. _process slows it down.
func fling(speed: Vector2) -> void:
	pan_pixels(speed.limit_length(4000.0) / FOLLOWS)


func zoom_by(factor: float) -> void:
	goal_distance = clampf(goal_distance * factor, min_distance, max_distance)


## Where a screen point meets the plane at height y.
func ground_point(screen: Vector2, y: float = 0.0) -> Vector3:
	var o: Vector3 = project_ray_origin(screen)
	var d: Vector3 = project_ray_normal(screen)
	if absf(d.y) < 0.001:
		return o
	return o + d * ((y - o.y) / d.y)
