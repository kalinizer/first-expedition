class_name Motion extends RefCounted
## Apex Motion: one body that keeps moving. A clip is never shown; it only says where the joints want to be. What is in the picture is
## one unbroken movement towards that, from wherever the body is and however fast it is going there:
##   stream  no joint can change its speed faster than its weight allows, so nothing can start, stop or turn round at once
##   stride  legs go as fast as the ground passes under them, and a walk begins with the step that is nearest to how the legs stand
##   feet    a foot that stands stays where it stands, and the leg reaches for it
##   weight  the trunk leans into a start, against a stop and into a bend; a heavy weapon gathers speed slowly
##   order   eyes and head go first, then the chest, then the hips, then the feet
##   state   somebody out of breath hangs forward and heaves, somebody hurt bends over the wound
##   blow    a hit is a push into the movement that is going on, the way it came and as hard as it was, never a movement of its own
## It only shows. Nothing in core/ reads anything from here, so no blow lands earlier, later or harder because of it.
## All of it is worked out in "body space": metres of an upright body on flat ground, before LiveFigures leans it towards the camera.

const SAMPLES: int = 24
const BIG: float = 1.34               # and never longer than this: beyond it the back leg goes up behind them like a dancer's
const SPRINGY: float = 0.35           # how bent a runner's knee is while it carries, radians for a stride twice as long
const FOLDS: float = 2.0              # how much further it folds while the leg swings through
const LIFTS: float = 0.65            # and how far the thigh comes up for that
const AHEAD: float = 0.6             # a runner's legs work in front of the hips, a walker's under them
const LOW: float = 0.035              # a foot this close to its lowest point stands
const ANKLE: float = 0.06              # metres from the ball of a foot that stands up to its ankle
const LET_GO: float = 0.24            # a foot this far from where the body needs it is lifted
const CLOSES: float = 0.09             # and this far when they have come to rest: nobody stays standing crooked
const STEP: float = 0.16               # seconds a foot is in the air when the body goes on without it, on guard or in a blow
const SWINGS: float = 24.0             # how fast a foot in the air comes along, or it lands behind a body that runs and has to step again
const TURNS_ON: float = 0.6            # radians a second: from here on they turn round, and the foot on that side goes first
const SHORT: float = 0.18              # and how far that is, striking; otherwise LET_GO
const FRAME: float = 60.0 * 60.0      # degrees a frame a frame, in degrees a second a second
## How fast a joint may change its speed, in degrees a frame a frame at 60 frames. The nearer to the middle, the heavier.
const HEAVY: float = 2.0
const LIMB: float = 3.2
const LIGHT: float = 4.2
const LEGS: float = 4.8               # the ground is hard, and stops a leg sooner than muscles do
const MOST: float = 5.6 * 62.8318      # and no joint ever more than this, in radians a second a second
const KEEN: float = 22.0              # how eagerly a joint goes for its goal
const PLACE: float = 80.0             # the same for the whole body over the ground, metres a second a second
const STROLL: float = 12.0            # at home: they take a step or so to get going, and go round a corner instead of over it
const ARMS: Array[String] = ["clavicle", "upperarm", "lowerarm", "arm_", "fore_", "calf", "shank", "neck", "head", "jaw", "tail"]
const ENDS: Array[String] = ["hand", "paw", "foot", "ball", "shield", "nock"]
const GAITS: Array[String] = ["walk", "limp_walk", "panicked"]
const SPINE: Array[String] = ["spine_01", "waist"]
const CHEST: Array[String] = ["spine_03", "chest"]
const NECK: Array[String] = ["neck_01", "neck"]

static var on: bool = true
static var _steps: Dictionary = {}    # kind|act -> {speed, down: [left, right], each SAMPLES long}


## What a body has to remember from one frame to the next.
class State:
	var ready: bool = false
	var shown: Array[Quaternion] = []     # how every joint is, how fast it turns, and where it wanted to be last
	var speed: PackedVector3Array = []
	var wanted: Array[Quaternion] = []
	var most: PackedFloat32Array = []     # how fast each may change its speed, radians a second a second
	var arm: Array[int] = []              # which of them carry the weapon
	var place: Array = []                 # the same for whatever moves instead of turning: [where, speed, wanted]
	var stands: Vector3 = Vector3.INF     # the body itself over the ground
	var over: Array = []
	var at: Vector3 = Vector3.INF
	var going: Vector3 = Vector3.ZERO     # metres a second over the ground, smoothed
	var pull: Vector3 = Vector3.ZERO      # how that changes
	var phase: float = 0.0
	var way: float = 1.0                  # -1: the same steps backwards, see Footwork
	var led: bool = false                 # the foot on the side they turn to has gone first
	var rests: float = 0.0                # how long they have stood still
	var calm: bool = false                # goes about their day, and does not break into a run
	var big: float = 1.0                  # how much longer their strides are than in the clip: 1 walks, above it they run
	var lean: Vector2 = Vector2.ZERO      # forward, to the side
	var knock: Vector2 = Vector2.ZERO     # the same two, thrown by a blow
	var knock_v: Vector2 = Vector2.ZERO
	var lean_v: Vector2 = Vector2.ZERO
	var long: float = 0.9                 # a leg, from hip to ankle
	var above: float = 0.0                # how far the lower foot stays off the ground at the lowest, lately
	var toes: Array[int] = []
	var sink: float = 0.0                 # how far the body has gone down for it
	var sink_v: float = 0.0
	var gaze: float = 0.0                 # how far the head is turned ahead of the hips, and the chest
	var gaze_v: float = 0.0
	var up: float = 0.0                   # how far up they want to look, and how far up the head is
	var raised: float = 0.0
	var raised_v: float = 0.0
	var glance: Vector2 = Vector2.ZERO    # where the eyes are in the head, -1 to 1 across and up: they get there first, the head comes after
	var turned: float = 0.0
	var turned_v: float = 0.0
	var aims: float = 0.0                 # how much lower than in the clip the weapon goes, radians, and how fast that changes
	var aims_v: float = 0.0
	var snap: Vector2 = Vector2.ZERO      # the head, thrown back (x) and aside (y) by a blow of its own
	var snap_v: Vector2 = Vector2.ZERO
	var flung: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]      # right arm, left arm: forward (x) and to their left (y)
	var flung_v: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var buckle: float = 0.0               # metres a knee has given way
	var buckle_v: float = 0.0
	var harm: Dictionary = {}             # part -> 0 to 1, how much they spare it; see favours
	var grips: float = 0.0                # how firmly the second hand has the shaft
	var push: Vector2 = Vector2.ZERO      # what of a blow has not gone into the body yet
	var nods: Vector2 = Vector2.ZERO      # the same for the head
	var braked: Array = [[], [], [], []]      # the arm on the shaft, from the shoulder to the hand, and the other shoulder: see soften_arms
	var flings: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]      # and for the arms
	var rise: float = 0.0                 # seconds left of getting up
	var spent: float = 0.0                # out of breath, 0 to 1
	var hurt: float = 0.0                 # how much of their health is gone, 0 to 1
	var breath: float = 0.0
	var foot: Array = []                  # [thigh, shin, foot, let go of (bool), where it is, how far off the clip that is, how much weight it carries, which way the knee bends, and how hip, knee and foot turn: [how, speed, wanted] each, how far through a step of its own, where that began, from the ankle to the ball]
	var own: Dictionary = {}              # how this one carries themselves, see Carriage.STANDS
	var holds: float = 0.0                # how much of it shows now
	var carry: Vector2 = Vector2.ZERO     # how much further than the drawing a blow of theirs takes them: round, and forward
	var lowers: float = 0.0               # and how much of it the weapon arm does
	var trunk: int = -1
	var upper: Array[int] = [-1, -1]      # right and left upper arm
	var chest: int = -1
	var neck: int = -1


static func begin(bones: Skeleton3D) -> State:
	var m: State = State.new()
	for side: String in ["l", "r"]:
		var shin: int = maxi(bones.find_bone("calf_" + side), bones.find_bone("shank_" + side))
		if shin >= 0 and bones.find_bone("foot_" + side) >= 0:
			m.foot.append([bones.find_bone("thigh_" + side), shin, bones.find_bone("foot_" + side), false, Vector3.INF, Vector3.ZERO, 0.0, 0.0, [], [], [], 1.0, Vector3.ZERO, Vector3.ZERO])
	for side: String in ["l", "r"]:                    # whoever goes on four has two more
		if bones.find_bone("paw_" + side) >= 0:
			m.foot.append([bones.find_bone("arm_" + side), bones.find_bone("fore_" + side), bones.find_bone("paw_" + side), false, Vector3.INF, Vector3.ZERO, 0.0, 0.0, [], [], [], 1.0, Vector3.ZERO, Vector3.ZERO])
	for t: String in ["ball_l", "ball_r"]:
		if bones.find_bone(t) >= 0:
			m.toes.append(bones.find_bone(t))
	if not m.foot.is_empty():
		m.long = bones.get_bone_global_rest(m.foot[0][0]).origin.distance_to(bones.get_bone_global_rest(m.foot[0][2]).origin)
	m.trunk = _first(bones, SPINE)
	m.upper = [bones.find_bone("upperarm_r"), bones.find_bone("upperarm_l")]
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
			f[4] = Vector3.INF
			f[5] = Vector3.ZERO
			f[6] = 0.0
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
		m.big = lerpf(m.big, 1.0, 1.0 - exp(-delta * 7.0))
		return t
	# Twice as fast is not twice as many steps: the strides get longer just as much as they get quicker
	var fast: float = maxf(0.35, m.going.length() / own)
	m.big = lerpf(m.big, clampf(sqrt(fast) * 0.72, 0.72, 0.95) if m.calm else clampf(sqrt(fast), 1.0, BIG), 1.0 - exp(-delta * 7.0))
	m.phase += delta * minf(fast / m.big, 2.0) * float(about["way"]) * m.way
	return m.phase


## How fast a gait covers the ground, and when each foot stands. Read off the clip once for each kind of body.
static func steps_of(kind: String, act: String, long: float, bones: Skeleton3D, m: State, between: Transform3D, pose_at: Callable) -> Dictionary:
	var key: String = kind + "|" + act
	if _steps.has(key):
		return _steps[key]
	var out: Dictionary = {"speed": 0.0, "down": [], "way": 1.0, "base": {}, "hinge": {}, "swings": {}, "level": INF}
	var paths: Array = m.foot.map(func(_f: Array) -> PackedVector3Array: return PackedVector3Array())
	var straight: Dictionary = {}
	for i: int in SAMPLES:
		pose_at.call(long * i / SAMPLES)
		for f: int in m.foot.size():
			paths[f].append(between * bones.get_bone_global_pose(m.foot[f][2]).origin)
			var hip: Quaternion = bones.get_bone_pose_rotation(m.foot[f][0])
			var sum: Quaternion = out["base"].get(m.foot[f][0], hip)
			out["base"][m.foot[f][0]] = sum.slerp(hip, 1.0 / (i + 1.0))
			var reaches: float = bones.get_bone_global_pose(m.foot[f][0]).origin.distance_to(bones.get_bone_global_pose(m.foot[f][2]).origin)
			if reaches > float(straight.get(f, 0.0)):        # hips swing about their middle, knees bend from straight
				straight[f] = reaches
				out["base"][m.foot[f][1]] = bones.get_bone_pose_rotation(m.foot[f][1])
	var front: Dictionary = {}
	for i: int in SAMPLES:                          # which way every knee goes when it bends
		pose_at.call(long * i / SAMPLES)
		for f: Array in m.foot:
			var v: Vector3 = _turn_of(bones.get_bone_pose_rotation(f[1]) * (out["base"][f[1]] as Quaternion).inverse())
			if v.length() > (out["hinge"].get(f[1], Vector3.ZERO) as Vector3).length():
				out["hinge"][f[1]] = v
		for f: int in m.foot.size():                # and which way every thigh goes forward
			var z: float = paths[f][i].z
			if z > float(front.get(f, -INF)):
				front[f] = z
				out["hinge"][m.foot[f][0]] = _turn_of(bones.get_bone_pose_rotation(m.foot[f][0]) * (out["base"][m.foot[f][0]] as Quaternion).inverse())
	for f: int in out["hinge"]:
		out["hinge"][f] = (out["hinge"][f] as Vector3).normalized()
	var gait: bool = GAITS.has(act) and paths.size() >= 2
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
		out["level"] = minf(out["level"], lowest)
		var down: Array[bool] = []
		for i: int in SAMPLES:
			var over: float = path[i].y - (paths[f ^ 1][i].y if paths.size() >= 2 else INF)
			var z: float = (path[(i + 1) % SAMPLES].z - path[(i + SAMPLES - 1) % SAMPLES].z) / step * float(out["way"])
			down.append(over < 0.01 and z < -0.3 * float(out["speed"]) if gait else path[i].y < lowest + LOW)
		out["down"].append(down)
		var swings: PackedFloat32Array = []                  # the same as a soft curve: 1 in the middle of the way through the air
		for i: int in SAMPLES:
			var sum: float = 0.0
			for j: int in range(-3, 4):
				sum += 0.0 if down[(i + j + SAMPLES) % SAMPLES] else 1.0 / 7.0
			swings.append(sum)
		out["swings"][m.foot[f][0]] = swings
		out["swings"][m.foot[f][1]] = swings
	_steps[key] = out
	return out


# ------------------------------------------------------------------ one stream

## A joint of the leg in a longer stride than the clip has. bend: how much further round its hinge, radians.
static func bigger(q: Quaternion, base: Quaternion, by: float, hinge: Vector3, bend: float) -> Quaternion:
	var v: Vector3 = _turn_of(q * base.inverse()) * by + hinge * bend
	var a: float = v.length()
	return base if a < 0.0005 else Quaternion(v / a, a) * base


## The speed to have, a certain way from the goal, to be able to stop there.
static func _pace(far: float, most: float) -> float:
	return minf(KEEN * far, sqrt(1.3 * most * far))


## Moves every joint one frame on towards where the clip wants it. fresh: the clip is another one than before, so what lies between the
## two is no speed. heft: how heavy the weapon is, 1 for a sword, less while they strike.
static func stream(m: State, bones: Skeleton3D, which: Array, goal: Array[Quaternion], fresh: bool, heft: float, delta: float, whirl: float = 1.0) -> void:
	if m.shown.size() != goal.size():
		m.shown = goal.duplicate()
		m.wanted = goal.duplicate()
		m.speed.resize(goal.size())
		m.speed.fill(Vector3.ZERO)
		m.most.resize(goal.size())
		m.arm.clear()
		for i: int in goal.size():
			var called: String = bones.get_bone_name(which[i][1]) if which[i][1] >= 0 else "root"
			m.most[i] = deg_to_rad(FRAME * (LIGHT if ENDS.any(func(e: String) -> bool: return called.begins_with(e)) else LIMB if ARMS.any(func(e: String) -> bool: return called.begins_with(e)) else HEAVY))
			if called in ["upperarm_r", "lowerarm_r", "hand_r"]:
				m.arm.append(i)
		return
	delta = maxf(delta, 0.001)
	var per: float = 1.0 / delta
	var half: float = delta * 0.5
	var slow: float = 1.0 / heft
	var shown: Array[Quaternion] = m.shown
	var wanted: Array[Quaternion] = m.wanted
	var speed: PackedVector3Array = m.speed
	var mosts: PackedFloat32Array = m.most
	# This runs for every joint of everybody, so turns are taken for what they are when they are small: twice the first three numbers
	for i: int in goal.size():
		var g: Quaternion = goal[i]
		var goes: Vector3 = Vector3.ZERO
		if not fresh:
			var d: Quaternion = g * wanted[i].inverse()
			goes = (Vector3(d.x, d.y, d.z) * (2.0 * per if d.w > 0.0 else -2.0 * per)).limit_length(24.0)
		wanted[i] = g
		var q: Quaternion = g * shown[i].inverse()
		var off: Vector3 = (Vector3(q.x, q.y, q.z) * 2.0 if q.w > 0.97 else _turn_of(q)) - goes * delta
		var far: float = off.length()
		var most: float = mosts[i] * whirl
		var want: Vector3 = goes
		if i in m.arm:
			most = minf(most * slow, MOST)
		if far > 0.0001:
			want += off * (minf(KEEN * far, sqrt(1.3 * most * far)) / far)
		var v: Vector3 = speed[i]
		v += (want - v).limit_length(most * delta)
		speed[i] = v
		shown[i] = (Quaternion(v.x * half, v.y * half, v.z * half, 1.0) * shown[i]).normalized()
	m.speed = speed


## One joint of a leg the same way. s: [how it is, how fast it turns, how it wanted to be].
static func _soften(s: Array, goal: Quaternion, delta: float) -> Quaternion:
	if s.is_empty():
		s.append_array([goal, Vector3.ZERO, goal])
		return goal
	delta = maxf(delta, 0.001)
	var goes: Vector3 = (_turn_of(goal * (s[2] as Quaternion).inverse()) / delta).limit_length(24.0)
	s[2] = goal
	var off: Vector3 = _turn_of(goal * (s[0] as Quaternion).inverse()) - goes * delta
	var far: float = off.length()
	var most: float = deg_to_rad(FRAME * LEGS)
	var want: Vector3 = goes + (off / far * _pace(far, most) if far > 0.0001 else Vector3.ZERO)
	s[1] = (s[1] as Vector3) + (want - (s[1] as Vector3)).limit_length(most * delta)
	var turn: float = (s[1] as Vector3).length() * delta
	if turn > 0.00001:
		s[0] = (Quaternion((s[1] as Vector3) * (delta / turn), turn) * (s[0] as Quaternion)).normalized()
	return s[0]


## The same for something that moves. s: [where, speed, wanted]. Answers where it is now.
static func glide(s: Array, goal: Vector3, fresh: bool, most: float, delta: float) -> Vector3:
	if s.is_empty():
		s.append_array([goal, Vector3.ZERO, goal])
		return goal
	delta = maxf(delta, 0.001)
	var goes: Vector3 = Vector3.ZERO if fresh else ((goal - (s[2] as Vector3)) / delta).limit_length(9.0)
	s[2] = goal
	var off: Vector3 = goal - (s[0] as Vector3) - goes * delta
	var far: float = off.length()
	var want: Vector3 = goes + (off / far * _pace(far, most) if far > 0.00001 else Vector3.ZERO)
	s[1] = (s[1] as Vector3) + (want - (s[1] as Vector3)).limit_length(most * delta)
	s[0] = (s[0] as Vector3) + (s[1] as Vector3) * delta
	return s[0]


## A single number the same way, and its speed.
static func ease_to(x: float, v: float, goal: float, most: float, delta: float) -> Vector2:
	var off: float = goal - x
	v = move_toward(v, signf(off) * _pace(absf(off), most), most * delta)
	return Vector2(x + v * delta, v)


## Where in a walk the legs are nearest to how they are now, so that the first step grows out of the way somebody stands.
static func first_step(m: State, legs: Dictionary, which: Array, long: float, pose_of: Callable) -> float:
	var best: float = INF
	var out: float = 0.0
	for i: int in 12:
		var sum: float = 0.0
		for j: int in which.size():
			if legs.has(which[j][1]) and j < m.shown.size():
				sum += (pose_of.call(which[j][0], long * i / 12.0) as Quaternion).angle_to(m.shown[j])
		if sum < best:
			best = sum
			out = long * i / 12.0
	return out


## A turn as a vector: its axis, as long as its angle, the short way round.
static func _turn_of(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v: Vector3 = Vector3(q.x, q.y, q.z)
	var s: float = v.length()
	return v * 2.0 if s < 0.0001 else v / s * 2.0 * atan2(s, q.w)


# ------------------------------------------------------------------ the trunk

## A blow. way: over the ground, from whoever struck. hard: 0 to 1. yaw: how the body stands. part: where it landed, see Anatomy.
## Every part answers with its own joints, and the rest of the body only as much as it is pulled along.
static func struck(m: State, way: Vector2, hard: float, yaw: float, part: String = "") -> void:
	var w: Vector2 = way.normalized().rotated(yaw)        # x to its left, y forward
	var p: Vector2 = Vector2(w.y, w.x) * lerpf(2.5, 9.0, clampf(hard, 0.0, 1.0))
	match part:
		"head":
			m.nods = (m.nods + p * 0.9).limit_length(12.0)
			p *= 0.55
		"arm_r", "arm_l":
			var i: int = int(part == "arm_l")
			m.flings[i] = (m.flings[i] + p * 1.2).limit_length(11.0)
			m.turned_v += (1.0 if i == 0 else -1.0) * p.x * 0.35      # the shoulder goes with it
			p *= 0.5
		"leg_r", "leg_l":
			m.buckle_v += p.length() * 0.115
			p = Vector2(p.x * 0.25, p.y * 0.4 + (-1.0 if part == "leg_r" else 1.0) * p.length() * 0.35)      # over the knee that gives
		"body":
			if p.x < 0.0:
				p.x *= -0.55              # from the front it folds them over it
	m.push = (m.push + p * 0.78).limit_length(12.0)


## Something thrown that comes back to rest: [where, how fast]. Worked out exactly and not step by step, or a blow would throw somebody a third
## as far on a phone that draws twenty pictures a second. firm has to be more than a quarter of drag times drag.
static func _spring(x: Vector2, v: Vector2, firm: float, drag: float, most: float, delta: float) -> Array[Vector2]:
	var y: float = drag * 0.5
	var w: float = sqrt(firm - y * y)
	var c: float = cos(w * delta)
	var s: float = sin(w * delta) / w
	var fades: float = exp(-y * delta)
	return [((x * c + (v + x * y) * s) * fades).limit_length(most), (v * c - (x * firm + v * y) * s) * fades]


## The arms: thrown by a blow, and what somebody does about one that hurts. After the trunk.
static func arms(m: State, bones: Skeleton3D, between: Transform3D, rests: bool, delta: float) -> void:
	var to: Quaternion = Quaternion.IDENTITY
	for i: int in 2:
		var sore: float = float(m.harm.get("arm_r" if i == 0 else "arm_l", 0.0)) * (1.0 if rests else 0.25) if not m.harm.is_empty() else 0.0
		var goes_in: Vector2 = m.flings[i] * (1.0 - exp(-delta * 22.0))      # as in the trunk: a limb takes a moment to be thrown too
		m.flings[i] -= goes_in
		m.flung_v[i] += goes_in
		if m.upper[i] < 0 or sore == 0.0 and m.flung_v[i].length_squared() + m.flung[i].length_squared() < 0.0004:
			continue
		var s: Array[Vector2] = _spring(m.flung[i], m.flung_v[i], 150.0, 16.0, 0.8, delta)
		m.flung[i] = s[0]
		m.flung_v[i] = s[1]
		if i == 0 or to == Quaternion.IDENTITY:
			to = between.basis.get_rotation_quaternion()
		var f: Vector2 = s[0]
		if f.length_squared() + sore > 0.0001:                # an arm that hangs: down, and close to the ribs
			_add(bones, m.upper[i], to, Quaternion(Vector3.RIGHT, -f.x + sore * 0.42) * Quaternion(Vector3.BACK, -f.y + (0.16 if i == 0 else -0.16) * sore))


## Tips the arm with the weapon, and a little of the chest, so that it goes where it is meant to. more: radians down.
static func aim(m: State, bones: Skeleton3D, between: Transform3D, hand: int, more: float, delta: float) -> void:
	var s: Vector2 = ease_to(m.aims, m.aims_v, more, 70.0, delta)
	m.aims = s.x
	m.aims_v = s.y
	if absf(m.aims) < 0.002 or hand < 0:
		return
	var to: Quaternion = between.basis.get_rotation_quaternion()
	if m.chest >= 0:
		_add(bones, m.chest, to, Quaternion(Vector3.RIGHT, m.aims * 0.3))
		if m.neck >= 0:
			_add(bones, m.neck, to, Quaternion(Vector3.RIGHT, m.aims * -0.15))
	var upper: int = bones.get_bone_parent(bones.get_bone_parent(hand))
	if upper >= 0:
		_add(bones, upper, to, Quaternion(Vector3.RIGHT, m.aims * 0.7))


const ANSWER: float = 0.9             # seconds a nod or a shake of the head takes


## Yes is said with two nods, no with the head from side to side. Big enough to be seen from above.
static func answered(m: State, bones: Skeleton3D, between: Transform3D, yes: bool, time: float) -> void:
	if m.neck < 0 or time >= ANSWER:
		return
	var to: Quaternion = between.basis.get_rotation_quaternion()
	var much: float = sin(PI * time / ANSWER)
	var turn: float = sin(TAU * 2.0 * time / ANSWER) * much
	if yes:
		_add(bones, m.neck, to, Quaternion(Vector3.RIGHT, absf(turn) * 0.55))
		if m.trunk >= 0:
			_add(bones, m.trunk, to, Quaternion(Vector3.RIGHT, absf(turn) * 0.12))
	else:
		_add(bones, m.neck, to, Quaternion(Vector3.UP, turn * 0.85))


## The outline a kind of enemy winds up with, see data/windups.json. far: 0 to 1, how far they are into it.
static func tell(m: State, bones: Skeleton3D, between: Transform3D, hand: int, other: int, shape: Dictionary, far: float) -> void:
	var to: Quaternion = between.basis.get_rotation_quaternion()
	if m.trunk >= 0:
		_add(bones, m.trunk, to, Quaternion(Vector3.UP, float(shape.get("twist", 0.0)) * far) * Quaternion(Vector3.RIGHT, float(shape.get("lean", 0.0)) * far))
	var i: int = 0
	for h: int in [hand, other]:
		var fore: int = bones.get_bone_parent(h) if h >= 0 else -1
		var upper: int = bones.get_bone_parent(fore) if fore >= 0 else -1
		if upper >= 0:
			var up: float = float(shape.get("right" if i == 0 else "left", 0.0))
			var wide: float = float(shape.get("wide", 0.0)) * (-1.0 if i == 0 else 1.0)
			_add(bones, upper, to, Quaternion(Vector3.BACK, wide * far) * Quaternion(Vector3.RIGHT, -up * far))
		i += 1


## Gone further than they meant to: the trunk carries on forward and the arms come out to catch it.
static func lurched(m: State, bones: Skeleton3D, between: Transform3D, hand: int, other: int, far: float) -> void:
	var to: Quaternion = between.basis.get_rotation_quaternion()
	if m.trunk >= 0:
		_add(bones, m.trunk, to, Quaternion(Vector3.RIGHT, 0.55 * far))
	var i: int = 0
	for h: int in [hand, other]:
		var fore: int = bones.get_bone_parent(h) if h >= 0 else -1
		var upper: int = bones.get_bone_parent(fore) if fore >= 0 else -1
		if upper >= 0:
			_add(bones, upper, to, Quaternion(Vector3.BACK, (-0.9 if i == 0 else 0.9) * far) * Quaternion(Vector3.RIGHT, -0.4 * far))
		i += 1


## Pulling at a blade that will not come: the weapon arm stays out in front and everything else goes back from it.
static func wrenched(m: State, bones: Skeleton3D, between: Transform3D, hand: int, pull: float) -> void:
	var to: Quaternion = between.basis.get_rotation_quaternion()
	if m.trunk >= 0:
		_add(bones, m.trunk, to, Quaternion(Vector3.RIGHT, -0.28 * absf(pull)) * Quaternion(Vector3.UP, 0.25 * pull))
	var fore: int = bones.get_bone_parent(hand) if hand >= 0 else -1
	var upper: int = bones.get_bone_parent(fore) if fore >= 0 else -1
	if upper >= 0:
		_add(bones, upper, to, Quaternion(Vector3.RIGHT, -0.7 * absf(pull)))


## Bent over a wound and not steady on it. time: seconds.
static func hunched(m: State, bones: Skeleton3D, between: Transform3D, much: float, time: float) -> void:
	if m.trunk < 0:
		return
	var to: Quaternion = between.basis.get_rotation_quaternion()
	_add(bones, m.trunk, to, Quaternion(Vector3.RIGHT, 0.42 * much) * Quaternion(Vector3.BACK, sin(time * 3.1) * 0.11 * much))


## Weary arms: both forearms come down with what they hold, and hands that will not be still after a bad time. time: seconds.
static func worn_out(bones: Skeleton3D, between: Transform3D, hand: int, other: int, droop: float, shakes: float, time: float) -> void:
	var to: Quaternion = between.basis.get_rotation_quaternion()
	var i: int = 0
	for h: int in [hand, other]:
		if h < 0:
			continue
		var fore: int = bones.get_bone_parent(h)
		var upper: int = bones.get_bone_parent(fore)
		var shiver: float = (sin(time * 57.0 + i * 2.1) + 0.6 * sin(time * 91.0 + i)) * 0.09 * shakes
		if fore >= 0:
			_add(bones, fore, to, Quaternion(Vector3.RIGHT, droop * 0.5 + shiver))
		if upper >= 0:
			_add(bones, upper, to, Quaternion(Vector3.RIGHT, droop * 0.22))
		_add(bones, h, to, Quaternion(Vector3.RIGHT, droop * 0.2 + shiver * 1.4) * Quaternion(Vector3.BACK, shiver))
		i += 1


## The second hand on the shaft. along: the shaft in the space of the right hand, [a point on it, its direction]. fist: where in the left
## hand a shaft goes through. It slides along the shaft as the clip has it, but is always on it.
static func grip(m: State, bones: Skeleton3D, hand: int, other: int, along: Array, fist: Vector3, holds: bool, delta: float) -> void:
	var has: Transform3D = bones.get_bone_global_pose(hand)
	var is_at: Transform3D = bones.get_bone_global_pose(other)
	var palm: Vector3 = is_at * fist
	var from: Vector3 = has * (along[0] as Vector3)
	var dir: Vector3 = (has.basis * (along[1] as Vector3)).normalized()
	var on: Vector3 = from + dir * dir.dot(palm - from)
	var off: Vector3 = on - palm
	m.grips = move_toward(m.grips, 1.0 if holds and off.length() < 0.45 else 0.0, delta * 6.0)
	if m.grips <= 0.0 or off.length() < 0.003:
		return
	var fore: int = bones.get_bone_parent(other)
	var upper: int = bones.get_bone_parent(fore)
	var a: Vector3 = bones.get_bone_global_pose(upper).origin
	var side: Vector3 = (is_at.origin - a).cross(bones.get_bone_global_pose(fore).origin - a)
	if side.length() > 0.001:
		reach(bones, upper, fore, other, is_at.origin + off * smoothstep(0.0, 1.0, m.grips), side.normalized(), 1.0)


## The same brake as the legs have, last of all: whatever a shaft, a friend or a blow asks of an arm, it moves like the rest of the body.
static func soften_arms(m: State, bones: Skeleton3D, hand: int, other: int, delta: float) -> void:
	var joint: int = other
	for j: int in 3:
		if joint < 0:
			break
		bones.set_bone_pose_rotation(joint, _soften(m.braked[2 - j], bones.get_bone_pose_rotation(joint), delta))
		joint = bones.get_bone_parent(joint)
	var upper: int = bones.get_bone_parent(bones.get_bone_parent(hand)) if hand >= 0 else -1
	if upper >= 0:
		bones.set_bone_pose_rotation(upper, _soften(m.braked[3], bones.get_bone_pose_rotation(upper), delta))


## After a blow has landed, when in the drawing somebody is: some hang at the far end of it.
static func lingers(own: Dictionary, time: float, lands: float, long: float) -> float:
	if own.is_empty() or time <= lands or time >= long:
		return time
	var u: float = (time - lands) / (long - lands)
	return lands + (long - lands) * (u + float(own["hangs"]) * 0.9 * sin(TAU * u) / TAU)


## How much of somebody is behind their guard again, 0 to 1. The sooner they want to be, the sooner it begins to count.
static func home(own: Dictionary, time: float, lands: float, long: float) -> float:
	if own.is_empty() or time <= lands:
		return 0.0
	return float(own["home"]) * smoothstep(0.0, 1.15 - 0.45 * float(own["home"]), (time - lands) / (long - lands))


## And how much further than the drawing it takes them. Nothing at the moment it lands, so that it lands where it should.
static func carries(m: State, round_to: float, time: float, lands: float, long: float, delta: float) -> void:
	var to: Vector2 = Vector2.ZERO
	if round_to != 0.0 and not m.own.is_empty() and time > 0.0 and time < long:
		var u: float = sin(PI * (time / lands if time < lands else (time - lands) / (long - lands)))
		to = Vector2(float(m.own["carry"]) * signf(round_to) * minf(1.0, absf(round_to)), float(m.own["falls"])) * u * u
		if time < lands:                                    # whoever means to go far comes from far
			to = Vector2(-maxf(0.0, to.x * signf(round_to)) * signf(round_to) * 0.5, -maxf(0.0, to.y) * 0.2)
	m.carry = m.carry.move_toward(to, 4.0 * delta)


## goal: where the body turns to. eyes: where the eyes are, which may be somewhere else.
static func trunk(m: State, bones: Skeleton3D, between: Transform3D, yaw: float, spin: float, goal: float, eyes: float, looks: bool, delta: float) -> void:
	var into: Basis = Basis(Vector3.UP, -yaw)
	var pull: Vector3 = into * m.pull
	var fast: float = m.going.length()
	var want: Vector2 = Vector2(clampf(pull.z * 0.022 + fast * 0.02, -0.16, 0.2), clampf(pull.x * 0.022 + spin * fast * 0.022, -0.2, 0.2))
	if not looks:
		want = Vector2.ZERO
	var lx: Vector2 = ease_to(m.lean.x, m.lean_v.x, want.x, 22.0, delta)
	var ly: Vector2 = ease_to(m.lean.y, m.lean_v.y, want.y, 22.0, delta)
	m.lean = Vector2(lx.x, ly.x)
	m.lean_v = Vector2(lx.y, ly.y)
	var goes_in: Vector2 = m.push * (1.0 - exp(-delta * 22.0))      # a push takes a moment to go through a body
	m.push -= goes_in
	m.knock_v += goes_in
	m.breath = fmod(m.breath + delta * lerpf(1.6, 6.5, m.spent), TAU)
	var thrown: Array[Vector2] = _spring(m.knock, m.knock_v, 210.0, 17.0, 0.6, delta)
	m.knock = thrown[0]
	m.knock_v = thrown[1]
	goes_in = m.nods * (1.0 - exp(-delta * 22.0))
	m.nods -= goes_in
	m.snap_v += goes_in
	var head: Array[Vector2] = _spring(m.snap, m.snap_v, 190.0, 15.0, 0.7, delta)
	m.snap = head[0]
	m.snap_v = head[1]
	var sinks: Array[Vector2] = _spring(Vector2(m.buckle, 0.0), Vector2(m.buckle_v, 0.0), 130.0, 15.0, 0.14, delta)
	m.buckle = maxf(-0.02, sinks[0].x)
	m.buckle_v = sinks[1].x
	# The head is where the eyes go, the chest comes after it, the hips (yaw) last of all
	var g: Vector2 = ease_to(m.gaze, m.gaze_v, clampf(angle_difference(yaw, eyes), -1.15, 1.15) if looks else 0.0, 110.0, delta)
	m.gaze = g.x
	m.gaze_v = g.y
	g = ease_to(m.raised, m.raised_v, clampf(m.up, -0.5, 0.75) if looks else 0.0, 70.0, delta)
	m.raised = g.x
	m.raised_v = g.y
	m.glance = Vector2(clampf((angle_difference(yaw, eyes) - m.gaze) * 1.8, -1.0, 1.0), clampf((m.up - m.raised) * 2.5, -1.0, 1.0)) if looks else Vector2.ZERO
	g = ease_to(m.turned, m.turned_v, clampf(angle_difference(yaw, goal) * 0.4 + (angle_difference(yaw, eyes) * 0.12), -0.5, 0.5) if looks else 0.0, 90.0, delta)
	m.turned = g.x
	m.turned_v = g.y
	var to: Quaternion = between.basis.get_rotation_quaternion()
	# Whoever is spent hangs forward and heaves; whoever is hurt bends over it, a little to one side
	var bent: Vector2 = Vector2(m.spent * (0.13 + 0.045 * sin(m.breath)) + m.hurt * 0.1, m.hurt * 0.06) if looks else Vector2.ZERO
	if looks and not m.harm.is_empty():                   # the weight goes to the leg that carries, and the head hangs when it rings
		bent += Vector2(0.05 * float(m.harm.get("body", 0.0)), 0.10 * (float(m.harm.get("leg_r", 0.0)) - float(m.harm.get("leg_l", 0.0))))
	var h: float = m.holds if looks and not m.own.is_empty() else 0.0
	var tip: Vector2 = m.lean + m.knock + bent + Vector2(m.carry.y, 0) + (Vector2(float(m.own["lean"]), float(m.own["side"])) * h if h > 0.0 else Vector2.ZERO)
	var about: float = m.turned + m.carry.x + (float(m.own["turn"]) * h if h > 0.0 else 0.0)
	var nod: float = ((float(m.own["chin"]) - float(m.own["lean"]) * 0.85) * h if h > 0.0 else 0.0) + (0.22 * float(m.harm.get("head", 0.0)) if looks else 0.0) - m.raised
	if m.trunk >= 0 and tip.length_squared() > 0.00001:
		_add(bones, m.trunk, to, Quaternion(Vector3.RIGHT, tip.x * 0.6) * Quaternion(Vector3.BACK, -tip.y * 0.6))
	if m.chest >= 0 and tip.length_squared() + absf(about) > 0.00001:
		_add(bones, m.chest, to, Quaternion(Vector3.UP, about) * Quaternion(Vector3.RIGHT, tip.x * 0.4) * Quaternion(Vector3.BACK, -tip.y * 0.4))
	if m.neck >= 0 and absf(m.gaze) + absf(about) + absf(nod) + m.knock.length_squared() + m.snap.length_squared() > 0.001:      # the head stays behind when the chest is thrown
		_add(bones, m.neck, to, Quaternion(Vector3.UP, m.gaze - about) * Quaternion(Vector3.RIGHT, nod - m.knock.x * 0.7 + m.snap.x) * Quaternion(Vector3.BACK, m.knock.y * 0.7 - m.snap.y))


## The arm with the weapon, lower or higher than the clip has it.
static func lower_arm(m: State, bones: Skeleton3D, between: Transform3D, hand: int) -> void:
	var upper: int = bones.get_bone_parent(bones.get_bone_parent(hand))
	if upper >= 0:
		_add(bones, upper, between.basis.get_rotation_quaternion(), Quaternion(Vector3.RIGHT, float(m.own["arm"]) * m.lowers))


## Turns one joint, and all that hangs on it, by a turn given in body space.
static func _add(bones: Skeleton3D, bone: int, to: Quaternion, turn: Quaternion) -> void:
	var up: int = bones.get_bone_parent(bone)
	var p: Quaternion = to * (bones.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY)
	bones.set_bone_pose_rotation(bone, (p.inverse() * turn * p * bones.get_bone_pose_rotation(bone)).normalized())


# ------------------------------------------------------------------ the feet

## Bent knees bring the body down, not the feet up. Answers how far.
static func settle(m: State, bones: Skeleton3D, between: Transform3D, level: float, delta: float) -> float:
	var low: float = INF
	for f: Array in m.foot:
		low = minf(low, (between * bones.get_bone_global_pose(f[2]).origin).y - level)
	for b: int in m.toes:
		low = minf(low, (between * bones.get_bone_global_pose(b).origin).y - 0.015)
	low = clampf(low, 0.0, 0.4 * m.long)
	m.above = lerpf(m.above, low, 1.0 - exp(-delta * (30.0 if low < m.above else 2.5)))
	var s: Vector2 = ease_to(m.sink, m.sink_v, m.above if m.big > 1.02 else 0.0, 18.0, delta)
	m.sink = s.x
	m.sink_v = s.y
	return m.sink

## down: for each foot whether it stands now. stand: from body space to the ground it stands on. floor_at: how high an ankle is over a foot that stands.
static func feet(m: State, bones: Skeleton3D, between: Transform3D, stand: Transform3D, down: Array, delta: float, walks: bool = true, strikes: bool = false, spin: float = 0.0, floor_at: float = -INF, settle_legs: bool = true) -> void:
	var out: Transform3D = stand * between
	var back: Transform3D = out.affine_inverse()
	var given: Vector3 = Vector3.UP * m.buckle if absf(m.buckle) > 0.002 else Vector3.ZERO
	for i: int in m.foot.size():
		var f: Array = m.foot[i]
		var is_at: Vector3 = out * bones.get_bone_global_pose(f[2]).origin
		var own: Vector3 = Vector3.ZERO
		if i < 2 and not m.own.is_empty() and m.holds > 0.36:
			var side: float = 1.0 if i == 0 else -1.0
			var much: float = (m.holds - 0.35) / 0.65
			own = (stand.basis * Vector3(float(m.own["wide"]), 0, float(m.own["step"])) * side + Vector3.UP * float(m.own["low"])) * much      # the body goes down, the foot does not
		own += given
		# The more weight a foot carries, the less it goes along with the body; without any it swings back under it
		var off: Vector3 = f[5]
		var ball: Vector3 = out * bones.get_bone_global_pose(m.toes[i]).origin - is_at if m.toes.size() == 2 and i < 2 else Vector3.ZERO
		if f[11] >= 1.0:                                  # a foot turns on its ball: that stays, and the heel goes round it
			f[4] += Vector3(f[13].x - ball.x, 0, f[13].z - ball.z) if not walks and (f[4] as Vector3).is_finite() else Vector3.ZERO
		f[13] = ball
		if not walks and i < 2 and (f[4] as Vector3).is_finite():
			own.y += maxf(0.0, maxf(floor_at - is_at.y, floor_at - ANKLE - is_at.y - ball.y if ball != Vector3.ZERO else 0.0) - own.y)        # between two poses the joints would swing it through the floor
			_step(m, f, m.foot[i ^ 1], is_at, down[i], (SHORT if strikes else CLOSES if m.rests > 0.3 else LET_GO) * (1.0 if absf(spin) < TURNS_ON else 0.5 if (spin > 0.0) == (i == 0) else 1.2 if m.led else 2.4), STEP * 0.75 if strikes else STEP, m.going + Vector3.UP.cross(is_at - stand.origin) * spin, delta)
			if absf(spin) < TURNS_ON:
				m.led = false
			elif f[11] < 1.0 and (spin > 0.0) == (i == 0):
				m.led = true
			if f[11] < 1.0:
				own += Vector3.UP * sin(PI * sqrt(float(f[11]))) * clampf((f[12] as Vector3).length() * 0.4, 0.03, 0.11)
			if (f[5] as Vector3).length_squared() > 0.000004 or own != Vector3.ZERO:
				f[7] = reach(bones, f[0], f[1], f[2], back * (is_at + own + (f[5] as Vector3)), (between.basis.inverse() * Vector3.RIGHT).normalized(), f[7])
			if settle_legs:
				for j: int in 3:
					bones.set_bone_pose_rotation(f[j], _soften(f[8 + j], bones.get_bone_pose_rotation(f[j]), delta))
			continue
		f[11] = 1.0
		if off.length() > LET_GO:
			f[3] = true
		elif off.length() < LET_GO * 0.4:
			f[3] = false
		# Running, a foot is down only while it is under the body, and between two steps nobody touches the ground
		var ahead: float = absf((stand.affine_inverse() * is_at).z - (between * bones.get_bone_global_pose(f[0]).origin).z)
		var stays: bool = down[i] and not f[3] and (m.big < 1.12 or ahead < 0.30 * m.long)
		f[6] = move_toward(f[6], 1.0 if stays else 0.0, delta * (12.0 if m.big < 1.12 else 20.0))
		var w: float = smoothstep(0.0, 1.0, f[6])
		if (f[4] as Vector3).is_finite():
			off = (is_at + off).lerp(f[4], w) - is_at
			off.y = 0.0
		off *= exp(-10.0 * (1.0 - w) * delta)
		f[5] = off
		f[4] = is_at + off
		if (f[5] as Vector3).length_squared() > 0.000004 or own != Vector3.ZERO:
			f[7] = reach(bones, f[0], f[1], f[2], back * (is_at + own + (f[5] as Vector3)), (between.basis.inverse() * Vector3.RIGHT).normalized(), f[7])
		if settle_legs:
			for j: int in 3:                                      # whatever the ground asks for, a leg moves like the rest of the body
				bones.set_bone_pose_rotation(f[j], _soften(f[8 + j], bones.get_bone_pose_rotation(f[j]), delta))


## After something else has moved a leg, as the ground does, the same brake as in feet.
static func soften_legs(m: State, bones: Skeleton3D, delta: float) -> void:
	for f: Array in m.foot:
		for j: int in 3:
			bones.set_bone_pose_rotation(f[j], _soften(f[8 + j], bones.get_bone_pose_rotation(f[j]), delta))


## A foot of somebody who does not walk, but whose body goes somewhere: into a blow, or thrown back by one. It stays where it stands until the body
## is too far away, and then takes a real step: up, and down where the body will be. goes: how fast the place for this foot moves. One foot at a time.
static func _step(m: State, f: Array, other: Array, is_at: Vector3, down: bool, far: float, takes: float, goes: Vector3, delta: float) -> void:
	var off: Vector3 = (f[4] as Vector3) - is_at
	off.y = 0.0
	if f[11] < 1.0:
		f[11] = minf(1.0, float(f[11]) + delta / takes)
		var ahead: Vector3 = (goes * (1.0 - float(f[11])) * takes).limit_length(0.3)
		off = (f[12] as Vector3).lerp(ahead, smoothstep(0.18, 0.9, f[11]))
		f[3] = false
		f[6] = 1.0
	elif not down:                                        # the drawing has it in the air by itself
		f[6] = move_toward(f[6], 0.0, delta * 20.0)
		off *= exp(-SWINGS * (1.0 - float(f[6])) * delta)
	else:
		f[6] = move_toward(f[6], 1.0, delta * 12.0)
		if off.length() > far and (other[11] >= 1.0 or off.length() > 0.55):
			f[11] = 0.0
			f[12] = off
	f[5] = off
	f[4] = is_at + off


## Bends hip and knee so that the foot is at goal, in the space of the skeleton. The foot keeps its angle to the ground.
## side: the way across the body. bends: 1 or -1, the way round it this knee bends, 0 when not known yet; answers what it is.
static func reach(bones: Skeleton3D, hip: int, knee: int, foot: int, goal: Vector3, side: Vector3, bends: float) -> float:
	var h: Transform3D = bones.get_bone_global_pose(hip)
	var k: Transform3D = bones.get_bone_global_pose(knee)
	var f: Transform3D = bones.get_bone_global_pose(foot)
	var a: float = h.origin.distance_to(k.origin)
	var b: float = k.origin.distance_to(f.origin)
	var is_far: float = h.origin.distance_to(f.origin)
	var far: float = maxf(h.origin.distance_to(goal), absf(a - b) + 0.01)
	if a < 0.01 or b < 0.01 or is_far < 0.01:
		return bends
	# A leg gives way the more, the straighter it gets, and never snaps straight
	var firm: float = maxf(is_far, (a + b) * 0.95)
	var give: float = (a + b) * 0.998 - firm
	if far > firm:
		far = firm + give * (1.0 - exp(-(far - firm) / give)) if give > 0.001 else firm
	var axis: Vector3 = (f.origin - h.origin).cross(k.origin - h.origin)
	var bent: float = axis.length() / (a * b)
	if bends == 0.0:
		if bent < 0.2:
			return 0.0
		bends = signf(axis.dot(side))
	var along: Vector3 = (f.origin - h.origin) / is_far
	var across: Vector3 = (side - along * side.dot(along)).normalized() * bends
	axis = across.lerp(axis.normalized(), smoothstep(0.05, 0.35, bent) if axis.dot(across) > 0.0 else 0.0).normalized()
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
	return bends


## The corner between two sides of a triangle, across from the third.
static func _corner(a: float, b: float, across: float) -> float:
	return acos(clampf((a * a + b * b - across * across) / (2.0 * a * b), -1.0, 1.0))
