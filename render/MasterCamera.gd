class_name MasterCamera extends Camera3D
## The tilted bird's-eye camera: 50 degrees down, 30 degree lens. It looks at a point on the ground and
## keeps that point inside limits. Two fingers pan and pinch. In the base one finger drags too (CitadelView);
## in a fight one finger draws arrows and never moves it.

const PITCH: float = 50.0
const GRIP: float = 7.0                 # how closely the picture follows what was asked for

@export var limits: Rect2 = Rect2(-12, -9, 24, 20)
@export var min_distance: float = 14.0
@export var max_distance: float = 46.0

var focus: Vector3 = Vector3.ZERO
var distance: float = 34.0
var goal_focus: Vector3 = Vector3.ZERO
var goal_distance: float = 34.0
var shake: float = 0.0
var grip: float = GRIP                  # raised while the map is in the hand
## Shifts the picture sideways so a panel on the right does not cover what is in focus. 0 to 1.
var side_shift: float = 0.0


func _ready() -> void:
	fov = 30.0
	keep_aspect = Camera3D.KEEP_HEIGHT
	near = 1.0
	far = 210.0
	snap()


func snap() -> void:
	focus = goal_focus
	distance = goal_distance
	_place()


func _process(delta: float) -> void:
	var k: float = 1.0 - exp(-delta * 7.0)
	focus = focus.lerp(goal_focus, 1.0 - exp(-delta * grip))
	distance = lerpf(distance, goal_distance, k)
	h_offset = lerpf(h_offset, side_shift * distance * 0.17, k)
	shake = maxf(0.0, shake - delta * 1.8)
	_place()


func _place() -> void:
	var a: float = deg_to_rad(PITCH)
	var jolt: Vector3 = Vector3(sin(Time.get_ticks_msec() * 0.071), cos(Time.get_ticks_msec() * 0.053), 0) * shake * shake * 0.35
	position = focus + Vector3(0, sin(a), cos(a)) * distance + jolt
	rotation = Vector3(-a, 0, 0)


func pan_pixels(screen_delta: Vector2) -> void:
	var per_pixel: float = 2.0 * distance * tan(deg_to_rad(fov / 2.0)) / get_viewport().get_visible_rect().size.y
	goal_focus.x = clampf(goal_focus.x - screen_delta.x * per_pixel, limits.position.x, limits.end.x)
	goal_focus.z = clampf(goal_focus.z - screen_delta.y * per_pixel / sin(deg_to_rad(PITCH)), limits.position.y, limits.end.y)


func zoom_by(factor: float) -> void:
	goal_distance = clampf(goal_distance * factor, min_distance, max_distance)


## Where a screen point meets the plane at height y.
func ground_point(screen: Vector2, y: float = 0.0) -> Vector3:
	var o: Vector3 = project_ray_origin(screen)
	var d: Vector3 = project_ray_normal(screen)
	if absf(d.y) < 0.001:
		return o
	return o + d * ((y - o.y) / d.y)
