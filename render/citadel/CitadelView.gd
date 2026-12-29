class_name CitadelView extends Node
## How the base is looked at. One finger drags the map and lets it glide, limits close in as the camera backs
## away so that nobody ever sees past the edge of the country, and haze and shadows follow the distance.
## Holding still still picks a person up; that is decided by GestureReader before a drag begins.

const FRICTION: float = 4.2              # how fast a flung map comes to rest
## Room left for the point of view at the near and the far end of the zoom.
const NEAR_ROOM: Rect2 = ThreeTerraceCitadel.CAMERA_LIMITS
const FAR_ROOM: Rect2 = Rect2(-5, 3, 10, 9)

var citadel: ThreeTerraceCitadel
var _last: Vector2 = Vector2.INF
var _speed: Vector2 = Vector2.ZERO
var _stamp: float = 0.0


func _ready() -> void:
	citadel = get_parent() as ThreeTerraceCitadel
	process_priority = -5
	var host: Node = citadel.get_parent()
	for c: Node in host.get_children():
		if c is GestureReader:
			(c as GestureReader).swiped.connect(_grab)
			(c as GestureReader).dragged.connect(_pull)
			(c as GestureReader).dropped.connect(_let_go)
			(c as GestureReader).cancelled.connect(_let_go.bind(Vector2.ZERO))
			(c as GestureReader).pinched.connect(func(_f: float) -> void: _speed = Vector2.ZERO)


func _camera() -> MasterCamera:
	return get_viewport().get_camera_3d() as MasterCamera if is_inside_tree() else null


## Only while nothing covers the base. The host knows; without one, as in a test stage, the map is free.
func _open() -> bool:
	var host: Node = citadel.get_parent()
	return not host.has_method("_in_base") or bool(host.call("_in_base"))


func _grab(from: Vector2, at: Vector2) -> void:
	if not _open():
		return
	_last = from
	_speed = Vector2.ZERO
	_stamp = Time.get_ticks_msec() / 1000.0
	_pull(at)


func _pull(at: Vector2) -> void:
	var cam: MasterCamera = _camera()
	if _last == Vector2.INF or cam == null:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var d: Vector2 = at - _last
	_speed = _speed.lerp(d / maxf(0.008, now - _stamp), 0.35)
	_stamp = now
	_last = at
	cam.grip = 26.0                      # in the hand the ground stays under the finger
	cam.pan_pixels(d)


func _let_go(_at: Vector2) -> void:
	if _last == Vector2.INF:
		return
	_last = Vector2.INF
	if Time.get_ticks_msec() / 1000.0 - _stamp > 0.09:
		_speed = Vector2.ZERO            # held still before letting go
	_speed = _speed.limit_length(3200.0)


static func room_at(distance: float) -> Rect2:
	var t: float = smoothstep(ThreeTerraceCitadel.CAMERA_NEAR + 9.0, ThreeTerraceCitadel.CAMERA_FAR, distance)
	return Rect2(NEAR_ROOM.position.lerp(FAR_ROOM.position, t), NEAR_ROOM.size.lerp(FAR_ROOM.size, t))


func _process(delta: float) -> void:
	var cam: MasterCamera = _camera()
	if cam == null:
		return
	if _last == Vector2.INF:
		if _speed.length() > 12.0:
			cam.pan_pixels(_speed * delta)
			_speed *= exp(-FRICTION * delta)
		else:
			_speed = Vector2.ZERO
			cam.grip = move_toward(cam.grip, MasterCamera.GRIP, delta * 40.0)
	var room: Rect2 = room_at(cam.goal_distance)
	cam.goal_focus.x = clampf(cam.goal_focus.x, room.position.x, room.end.x)
	cam.goal_focus.z = clampf(cam.goal_focus.z, room.position.y, room.end.y)
	if citadel.env != null:
		citadel.env.fog_depth_begin = cam.distance * 1.12 + 14.0
		citadel.env.fog_depth_end = cam.distance * 1.7 + 52.0
		citadel.sun.directional_shadow_max_distance = cam.distance * 1.35 + 12.0


func _exit_tree() -> void:
	var cam: MasterCamera = _camera()
	if cam != null:
		cam.grip = MasterCamera.GRIP
