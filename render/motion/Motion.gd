class_name Motion extends RefCounted
## Apex Motion: what happens to a pose between the clip and the picture. LiveFigures samples the clip, this makes a body of it:
##   carry   a new movement takes over the speed of every joint from the old one, and what is left of the old one fades (inertialization)
##   stride  legs go as fast as the ground passes under them, whatever the clock says
##   feet    a foot that stands stays where it stands, and the leg reaches for it
##   weight  the trunk leans into a start, against a stop and into a bend
##   gaze    the head goes first when somebody turns, the body follows
##   state   somebody out of breath hangs forward and heaves, somebody hurt bends over the wound
##   blow    a hit throws the trunk the way it was struck, as hard as it was struck, and springs back
## It only shows. Nothing in core/ reads anything from here, so no blow lands earlier, later or harder because of it.
## All of it is worked out in "body space": metres of an upright body on flat ground, before LiveFigures leans it towards the camera.

const SAMPLES: int = 24
const LOW: float = 0.035              # a foot this close to its lowest point stands
const LET_GO: float = 0.24            # a foot this far from where the body needs it is lifted
const FADES: float = 13.0
const GAITS: Array[String] = ["walk", "limp_walk", "panicked"]
const SPINE: Array[String] = ["spine_01", "waist"]
const CHEST: Array[String] = ["spine_03", "chest"]
const NECK: Array[String] = ["neck_01", "neck"]

static var on: bool = true
static var _steps: Dictionary = {}    # kind|act -> {speed, down: [left, right], each SAMPLES long}


## What a body has to remember from one frame to the next.
class State:
	var ready: bool = false
	var shown: Array[Quaternion] = []     # the last two poses, for the speed of every joint
	var before: Array[Quaternion] = []
	var dt: float = 0.016
	var left: PackedVector3Array = []     # what is left of the old movement, and how fast it was changing
	var speed: PackedVector3Array = []
	var since: float = 9.0
	var lasts: float = 0.2
	var at: Vector3 = Vector3.INF
	var going: Vector3 = Vector3.ZERO     # metres a second over the ground, smoothed
	var pull: Vector3 = Vector3.ZERO      # how that changes
	var phase: float = 0.0
	var lean: Vector2 = Vector2.ZERO      # forward, to the side
	var knock: Vector2 = Vector2.ZERO     # the same two, thrown by a blow
	var knock_v: Vector2 = Vector2.ZERO
	var gaze: float = 0.0
	var spent: float = 0.0                # out of breath, 0 to 1
	var hurt: float = 0.0                 # how much of their health is gone, 0 to 1
	var breath: float = 0.0
	var foot: Array = []                  # [thigh, shin, foot, held (bool), where, what is left of it]
	var trunk: int = -1
	var chest: int = -1
	var neck: int = -1


static func begin(bones: Skeleton3D) -> State:
	var m: State = State.new()
	for side: String in ["l", "r"]:
		var shin: int = maxi(bones.find_bone("calf_" + side), bones.find_bone("shank_" + side))
		if shin >= 0 and bones.find_bone("foot_" + side) >= 0:
			m.foot.append([bones.find_bone("thigh_" + side), shin, bones.find_bone("foot_" + side), false, Vector3.ZERO, Vector3.ZERO])
	m.trunk = _first(bones, SPINE)
	m.chest = _first(bones, CHEST)
	m.neck = _first(bones, NECK)
	return m


static func _first(bones: Skeleton3D, called: Array[String]) -> int:
	for c: String in called:
		if bones.find_bone(c) >= 0:
			return bones.find_bone(c)
	return -1


# ------------------------------------------------------------------ over the ground

## Called once a frame with where the body is. real: seconds since the last time, however many frames that were.
static func travel(m: State, at: Vector3, real: float) -> void:
	if real <= 0.0:
		return
	if not m.at.is_finite() or m.at.distance_to(at) > 2.0:
		m.at = at                                  # put somewhere else, not walked there
		m.going = Vector3.ZERO
		for f: Array in m.foot:
			f[3] = false
			f[5] = Vector3.ZERO
	var now: Vector3 = (at - m.at) / real
	now.y = 0.0
	var was: Vector3 = m.going
	m.going = m.going.lerp(now, 1.0 - exp(-real * 14.0))
	m.pull = m.pull.lerp((m.going - was) / real, 1.0 - exp(-real * 10.0))
	m.at = at


## Where in a walk somebody is: driven by the ground, not by the clock.
static func stride(m: State, act: String, t: float, about: Dictionary, delta: float) -> float:
	var own: float = float(about.get("speed", 0.0))
	if not GAITS.has(act) or own < 0.3:
		m.phase = t
		return t
	m.phase += delta * clampf(m.going.length() / own, 0.35, 2.2) * float(about["way"])
	return m.phase


## How fast a gait covers the ground, and when each foot stands. Read off the clip once for each kind of body.
static func steps_of(kind: String, act: String, long: float, bones: Skeleton3D, m: State, between: Transform3D, pose_at: Callable) -> Dictionary:
	var key: String = kind + "|" + act
	if _steps.has(key):
		return _steps[key]
	var out: Dictionary = {"speed": 0.0, "down": [], "way": 1.0}
	var paths: Array = m.foot.map(func(_f: Array) -> PackedVector3Array: return PackedVector3Array())
	for i: int in SAMPLES:
		pose_at.call(long * i / SAMPLES)
		for f: int in m.foot.size():
			paths[f].append(between * bones.get_bone_global_pose(m.foot[f][2]).origin)
	var gait: bool = GAITS.has(act) and paths.size() == 2
	var step: float = 2.0 * long / SAMPLES
	var went: Array[float] = []                      # how the lower foot moves: back, when somebody walks forward
	for i: int in SAMPLES if gait else 0:
		var low: PackedVector3Array = paths[0] if paths[0][i].y < paths[1][i].y else paths[1]
		went.append((low[(i + 1) % SAMPLES].z - low[(i + SAMPLES - 1) % SAMPLES].z) / step)
	if gait:
		went.sort()
		var usual: float = went[SAMPLES / 2]
		out["speed"] = absf(usual)
		out["way"] = -1.0 if usual > 0.0 else 1.0    # a clip that walks backwards is played from its end
	for f: int in paths.size():
		var path: PackedVector3Array = paths[f]
		var lowest: float = INF
		for p: Vector3 in path:
			lowest = minf(lowest, p.y)
		var down: Array[bool] = []
		for i: int in SAMPLES:
			var over: float = path[i].y - (paths[1 - f][i].y if paths.size() == 2 else INF)
			var z: float = (path[(i + 1) % SAMPLES].z - path[(i + SAMPLES - 1) % SAMPLES].z) / step * float(out["way"])
			down.append(over < 0.01 and z < -0.3 * float(out["speed"]) if gait else path[i].y < lowest + LOW)
		out["down"].append(down)
	_steps[key] = out
	return out


# ------------------------------------------------------------------ from one movement into the next

## m.shown is what was in the picture last, new what the new movement would show now.
static func hand_over(m: State, new: Array[Quaternion], seconds: float) -> void:
	m.left.resize(new.size())
	m.speed.resize(new.size())
	m.lasts = maxf(0.04, seconds * 1.35)
	for i: int in new.size():
		m.left[i] = _turn_of(m.shown[i] * new[i].inverse())
		var v: Vector3 = _turn_of(m.shown[i] * m.before[i].inverse()) / m.dt
		m.speed[i] = v.limit_length(9.0)
	m.since = 0.0


## The new movement with what is left of the old one on top.
static func carry(m: State, new: Array[Quaternion], delta: float) -> void:
	m.since += delta
	var part: float = m.since / m.lasts
	if part >= 1.0:
		return
	var a: float = 1.0 - smoothstep(0.0, 1.0, part)
	var b: float = m.since * pow(1.0 - part, 3.0)
	for i: int in new.size():
		var r: Vector3 = m.left[i] * a + m.speed[i] * b
		var far: float = r.length()
		if far > 0.0005:
			new[i] = Quaternion(r / far, far) * new[i]


static func remember(m: State, new: Array[Quaternion], delta: float) -> void:
	var old: Array[Quaternion] = m.before
	m.before = m.shown if m.ready else new.duplicate()
	if old.size() != new.size():
		old = new.duplicate()
	for i: int in new.size():
		old[i] = new[i]
	m.shown = old
	m.dt = maxf(delta, 0.004)
	m.ready = true


## A turn as a vector: its axis, as long as its angle, the short way round.
static func _turn_of(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v: Vector3 = Vector3(q.x, q.y, q.z)
	var s: float = v.length()
	return v * 2.0 if s < 0.0001 else v / s * 2.0 * atan2(s, q.w)


# ------------------------------------------------------------------ the trunk

## A blow. way: over the ground, from whoever struck. hard: 0 to 1. yaw: how the body stands.
static func struck(m: State, way: Vector2, hard: float, yaw: float) -> void:
	var w: Vector2 = way.normalized().rotated(yaw)        # x to its left, y forward
	m.knock_v += Vector2(w.y, w.x) * lerpf(2.2, 7.5, clampf(hard, 0.0, 1.0))


static func trunk(m: State, bones: Skeleton3D, between: Transform3D, yaw: float, spin: float, goal: float, looks: bool, delta: float) -> void:
	var into: Basis = Basis(Vector3.UP, -yaw)
	var pull: Vector3 = into * m.pull
	var fast: float = m.going.length()
	var want: Vector2 = Vector2(clampf(pull.z * 0.022 + fast * 0.02, -0.16, 0.2), clampf(pull.x * 0.022 + spin * fast * 0.022, -0.2, 0.2))
	m.lean = m.lean.lerp(want if looks else Vector2.ZERO, 1.0 - exp(-delta * 9.0))
	m.breath = fmod(m.breath + delta * lerpf(1.6, 6.5, m.spent), TAU)
	m.knock_v += (-m.knock * 210.0 - m.knock_v * 17.0) * delta
	m.knock = (m.knock + m.knock_v * delta).limit_length(0.6)
	m.gaze = lerpf(m.gaze, clampf(angle_difference(yaw, goal) * 0.55, -0.85, 0.85) if looks else 0.0, 1.0 - exp(-delta * 16.0))
	var to: Quaternion = between.basis.get_rotation_quaternion()
	# Whoever is spent hangs forward and heaves; whoever is hurt bends over it, a little to one side
	var bent: Vector2 = Vector2(m.spent * (0.13 + 0.045 * sin(m.breath)) + m.hurt * 0.1, m.hurt * 0.06) if looks else Vector2.ZERO
	var tip: Vector2 = m.lean + m.knock + bent
	if m.trunk >= 0 and tip.length_squared() > 0.00001:
		_add(bones, m.trunk, to, Quaternion(Vector3.RIGHT, tip.x * 0.6) * Quaternion(Vector3.BACK, -tip.y * 0.6))
	if m.chest >= 0 and tip.length_squared() > 0.00001:
		_add(bones, m.chest, to, Quaternion(Vector3.RIGHT, tip.x * 0.4) * Quaternion(Vector3.BACK, -tip.y * 0.4))
	if m.neck >= 0 and absf(m.gaze) + m.knock.length_squared() > 0.001:      # the head stays behind when the chest is thrown
		_add(bones, m.neck, to, Quaternion(Vector3.UP, m.gaze) * Quaternion(Vector3.RIGHT, -m.knock.x * 0.7) * Quaternion(Vector3.BACK, m.knock.y * 0.7))


## Turns one joint, and all that hangs on it, by a turn given in body space.
static func _add(bones: Skeleton3D, bone: int, to: Quaternion, turn: Quaternion) -> void:
	var up: int = bones.get_bone_parent(bone)
	var p: Quaternion = to * (bones.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY)
	bones.set_bone_pose_rotation(bone, (p.inverse() * turn * p * bones.get_bone_pose_rotation(bone)).normalized())


# ------------------------------------------------------------------ the feet

## down: for each foot whether it stands now. stand: from body space to the ground it stands on.
static func feet(m: State, bones: Skeleton3D, between: Transform3D, stand: Transform3D, down: Array, delta: float) -> void:
	var out: Transform3D = stand * between
	var back: Transform3D = out.affine_inverse()
	for i: int in m.foot.size():
		var f: Array = m.foot[i]
		var is_at: Vector3 = out * bones.get_bone_global_pose(f[2]).origin
		if down[i]:
			if not f[3]:
				f[3] = true
				f[4] = is_at + (f[5] as Vector3)
			var off: Vector3 = (f[4] as Vector3) - is_at
			off.y = 0.0
			if off.length() > LET_GO:
				f[3] = false
				off = off.limit_length(LET_GO)
			f[5] = off
		else:
			f[3] = false
		if not f[3]:
			f[5] = (f[5] as Vector3) * exp(-FADES * delta)
		if (f[5] as Vector3).length_squared() > 0.000004:
			reach(bones, f[0], f[1], f[2], back * (is_at + (f[5] as Vector3)))


## Bends hip and knee so that the foot is at goal, in the space of the skeleton. The foot keeps its angle to the ground.
static func reach(bones: Skeleton3D, hip: int, knee: int, foot: int, goal: Vector3) -> void:
	var h: Transform3D = bones.get_bone_global_pose(hip)
	var k: Transform3D = bones.get_bone_global_pose(knee)
	var f: Transform3D = bones.get_bone_global_pose(foot)
	var a: float = h.origin.distance_to(k.origin)
	var b: float = k.origin.distance_to(f.origin)
	var is_far: float = h.origin.distance_to(f.origin)
	var far: float = clampf(h.origin.distance_to(goal), absf(a - b) + 0.01, a + b - 0.002)
	if a < 0.01 or b < 0.01 or is_far < 0.01:
		return
	var axis: Vector3 = (f.origin - h.origin).cross(k.origin - h.origin)
	if axis.length_squared() < 0.0000001:
		return
	axis = axis.normalized()
	var at_hip: Quaternion = Quaternion(axis, _corner(a, far, b) - _corner(a, is_far, b))
	var at_knee: Quaternion = Quaternion(axis, _corner(a, b, far) - _corner(a, b, is_far))
	var aim: Quaternion = Quaternion((f.origin - h.origin).normalized(), (goal - h.origin).normalized())
	var hip_q: Quaternion = aim * at_hip * h.basis.get_rotation_quaternion()
	var knee_q: Quaternion = aim * at_hip * at_knee * k.basis.get_rotation_quaternion()
	var up: int = bones.get_bone_parent(hip)
	var p: Quaternion = bones.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY
	bones.set_bone_pose_rotation(hip, (p.inverse() * hip_q).normalized())
	bones.set_bone_pose_rotation(knee, (hip_q.inverse() * knee_q).normalized())
	bones.set_bone_pose_rotation(foot, (knee_q.inverse() * f.basis.get_rotation_quaternion()).normalized())


## The corner between two sides of a triangle, across from the third.
static func _corner(a: float, b: float, across: float) -> float:
	return acos(clampf((a * a + b * b - across * across) / (2.0 * a * b), -1.0, 1.0))
