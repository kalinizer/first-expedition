class_name Footwork extends RefCounted
## What a body does with its weight: steps to every side without turning round, a shift from one foot to the other while it stands,
## the breath that never stops, and a free hand that finds a wall or a shoulder. Only ever seen; no rule reads any of it.

const ASIDE: float = 1.0               # how far hips and legs turn out of the way the chest looks, radians. Beyond it somebody walks backwards
const BACK_AT: float = 1.9             # from here on they go backwards, and not again forwards until
const FORTH_AT: float = 1.35
const TURNS: float = 70.0              # radians a second a second, hips
const SHIFT: float = 0.034             # metres the hips go over to the leg that carries
const DROP: float = 0.055              # and how far they hang on the other side, radians
const STAYS: Vector2 = Vector2(3.5, 8.0)       # seconds on one leg
const BREATH: float = 0.02             # how far the chest opens, radians
const ARM: float = 0.94                # of an arm's length: never quite straight
const TOUCHES: float = 3.2             # how fast a hand goes there, parts a second


class State:
	var aside: float = 0.0              # how far the legs are turned out of the chest's way
	var aside_v: float = 0.0
	var back: bool = false
	var weight: float = 0.0             # -1 on the right leg, 1 on the left
	var weight_v: float = 0.0
	var on: float = 1.0
	var left: float = 2.0
	var hip: int = -1
	var clav: Array[int] = [-1, -1]
	var hand: float = 0.0               # how much of it is there
	var where: Vector3 = Vector3.INF
	var airs: float = 0.0
	var count: int = 0
	var still: Array[int] = []          # what is turned here and not by any clip: put back first, or every frame would add to the last


static func begin(bones: Skeleton3D, m: Motion.State, turned: Array) -> State:
	var f: State = State.new()
	f.hip = bones.find_bone("pelvis")
	f.clav = [bones.find_bone("clavicle_l"), bones.find_bone("clavicle_r")]
	for bone: int in [f.hip, m.trunk, m.chest, m.neck] + f.clav + m.foot.map(func(l: Array) -> int: return l[0]):
		if bone >= 0 and not turned.any(func(r: Array) -> bool: return r[1] == bone):
			f.still.append(bone)
	return f


## Everybody begins somewhere else, and the same one always there.
static func own(f: State, who: int) -> void:
	f.count = absi(who) % 977
	f.on = 1.0 if f.count % 2 == 0 else -1.0
	f.left = 1.0 + float(f.count % 40) * 0.1


static func reset(f: State, bones: Skeleton3D) -> void:
	for bone: int in f.still:
		bones.set_bone_pose_rotation(bone, bones.get_bone_rest(bone).basis.get_rotation_quaternion())


## Which way the legs go, seen from where the body looks. Answers 1 to walk on, -1 to walk the same steps backwards.
static func way(f: State, m: Motion.State, yaw: float, walks: bool, delta: float) -> float:
	var to: float = 0.0
	if walks and m.going.length() > 0.35:
		var a: float = angle_difference(yaw, atan2(m.going.x, m.going.z))
		f.back = absf(a) > (FORTH_AT if f.back else BACK_AT)
		to = clampf(angle_difference(PI, a) if f.back else a, -ASIDE, ASIDE)
	elif not walks:
		f.back = false
	var goes: Vector2 = Motion.ease_to(f.aside, f.aside_v, to, TURNS, delta)
	f.aside = goes.x
	f.aside_v = goes.y
	return -1.0 if f.back else 1.0


## Turns hips and legs out from under the chest, which goes on looking where it did.
static func turn(f: State, m: Motion.State, bones: Skeleton3D, between: Transform3D) -> void:
	if f.hip < 0 or m.trunk < 0 or absf(f.aside) < 0.005:
		return
	var to: Quaternion = between.basis.get_rotation_quaternion()
	Motion._add(bones, f.hip, to, Quaternion(Vector3.UP, f.aside * 0.72))
	for l: Array in m.foot:
		Motion._add(bones, l[0], to, Quaternion(Vector3.UP, f.aside * 0.28))
	Motion._add(bones, m.trunk, to, Quaternion(Vector3.UP, -f.aside * 0.36))
	if m.chest >= 0:
		Motion._add(bones, m.chest, to, Quaternion(Vector3.UP, -f.aside * 0.36))


## much: 1 at ease, less on guard, 0 in a blow or on the way. moved: whether the clip puts the hips somewhere by itself.
static func stand(f: State, m: Motion.State, bones: Skeleton3D, between: Transform3D, much: float, moved: bool, delta: float) -> void:
	if f.hip < 0 or m.foot.size() != 2:
		return
	f.left -= delta
	if f.left <= 0.0:
		f.count = (f.count * 31 + 17) % 977
		f.left = lerpf(STAYS.x, STAYS.y, f.count / 977.0)
		f.on = -signf(f.on) * (0.55 + 0.45 * float(f.count % 7) / 6.0)
	var goes: Vector2 = Motion.ease_to(f.weight, f.weight_v, f.on * much, 5.0, delta)
	f.weight = goes.x
	f.weight_v = goes.y
	var to: Quaternion = between.basis.get_rotation_quaternion()
	if absf(f.weight) > 0.003:
		var up: int = bones.get_bone_parent(f.hip)
		var out: Basis = between.basis * (bones.get_bone_global_pose(up).basis if up >= 0 else Basis.IDENTITY)
		var at: Vector3 = bones.get_bone_pose_position(f.hip) if moved else bones.get_bone_rest(f.hip).origin
		bones.set_bone_pose_position(f.hip, at + out.inverse() * Vector3(SHIFT * f.weight, -0.006 * absf(f.weight), 0.0))
		Motion._add(bones, f.hip, to, Quaternion(Vector3.BACK, DROP * f.weight))
		if m.trunk >= 0:
			Motion._add(bones, m.trunk, to, Quaternion(Vector3.BACK, -DROP * 1.5 * f.weight))
		if m.neck >= 0:
			Motion._add(bones, m.neck, to, Quaternion(Vector3.BACK, DROP * 0.5 * f.weight))


## The chest opens and the shoulders rise, whatever else somebody is doing.
static func breathe(f: State, m: Motion.State, bones: Skeleton3D, between: Transform3D, shield: bool, eased: bool, delta: float) -> void:
	if m.chest < 0:
		return
	f.airs = move_toward(f.airs, 1.0 if eased else 0.0, delta * (1.5 if eased else 6.0))      # held in a blow, and found again after it
	var to: Quaternion = between.basis.get_rotation_quaternion()
	var air: float = (0.5 + 0.5 * sin(m.breath + f.count)) * (1.0 + m.spent) * f.airs * f.airs
	Motion._add(bones, m.chest, to, Quaternion(Vector3.RIGHT, -BREATH * air))
	if m.neck >= 0:
		Motion._add(bones, m.neck, to, Quaternion(Vector3.RIGHT, BREATH * 0.8 * air))
	for i: int in [1] if shield else [0, 1]:      # a shield hangs from that shoulder and is put in its place by itself
		if f.clav[i] >= 0:
			Motion._add(bones, f.clav[i], to, Quaternion(Vector3.BACK, BREATH * 1.2 * air * (1.0 if i == 0 else -1.0)))


## Puts the free hand on something in the world, or lets go of it. at: INF for nothing. Too far away is nothing as well.
static func touch(f: State, bones: Skeleton3D, out: Transform3D, hand: int, at: Vector3, delta: float) -> void:
	if hand < 0:
		return
	var fore: int = bones.get_bone_parent(hand)
	var upper: int = bones.get_bone_parent(fore)
	var from: Vector3 = out * bones.get_bone_global_pose(upper).origin
	var long: float = (bones.get_bone_global_pose(upper).origin.distance_to(bones.get_bone_global_pose(fore).origin) + bones.get_bone_global_pose(fore).origin.distance_to(bones.get_bone_global_pose(hand).origin)) * out.basis.get_scale().x
	var near: bool = at.is_finite() and from.distance_to(at) < long * (1.12 if f.hand > 0.3 else 1.02)
	if near:
		f.where = at if not f.where.is_finite() or f.hand <= 0.0 else f.where.lerp(at, 1.0 - exp(-delta * 9.0))
	f.hand = move_toward(f.hand, 1.0 if near else 0.0, TOUCHES * delta)
	if f.hand <= 0.0 or not f.where.is_finite():
		return
	var goal: Vector3 = from + (f.where - from).limit_length(long * ARM)
	var is_at: Vector3 = bones.get_bone_global_pose(hand).origin
	var to: Vector3 = is_at.lerp(out.affine_inverse() * goal, smoothstep(0.0, 1.0, f.hand))
	var a: Vector3 = bones.get_bone_global_pose(upper).origin
	var side: Vector3 = (is_at - a).cross(bones.get_bone_global_pose(fore).origin - a)
	if side.length() > 0.0001:
		Motion.reach(bones, upper, fore, hand, to, side.normalized(), 1.0)
		# An elbow hangs: turn the arm about the line from shoulder to hand until it does
		var line: Vector3 = (bones.get_bone_global_pose(hand).origin - a).normalized()
		var elbow: Vector3 = (bones.get_bone_global_pose(fore).origin - a).slide(line)
		var hangs: Vector3 = (out.basis.inverse() * Vector3(0.0, -1.0, -0.25)).slide(line)
		if elbow.length() > 0.01 and hangs.length() > 0.01:
			var up: int = bones.get_bone_parent(upper)
			var p: Quaternion = bones.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY
			var round_by: Quaternion = Quaternion(line, elbow.signed_angle_to(hangs, line) * smoothstep(0.0, 1.0, f.hand))
			bones.set_bone_pose_rotation(upper, (p.inverse() * round_by * p * bones.get_bone_pose_rotation(upper)).normalized())
