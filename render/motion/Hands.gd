class_name Hands extends RefCounted
## Fists that hold what is in them. The fingers of the clips know three poses, made for no weapon in particular, so here every finger is
## closed on the shaft it holds, joint by joint, until it touches. Measured once for every kind of body; nothing of it is in the fight.

const KNUCKLES: float = 0.0746         # metres from the first knuckle to the last of the hand that all of this was measured on
const SHAFT: float = 0.019             # how thick what they hold is, from its middle
const FINGER: float = 0.0095           # and a finger
const LOW: float = 0.0254              # the smiths put every shaft this far under the knuckles, in the middle of the hand and not before the palm
const WRIST: float = 1.35              # how far a hand turns to get at the handle of a shield; the shield does the rest
const LEANS: float = 0.10              # the elbow is at least this much behind the plate, as part of the forearm
const TALL: float = 0.42               # a plate that reaches this far over the fist can stand in front of its owner's face
const CHIN: Vector3 = Vector3(0, -0.07, 0.08)         # from the bone of the head
const LOWERS: float = 0.5              # the most an arm comes down for that
const CLOSES: float = 9.0              # fingers: all the way in a ninth of a second


class Palm:
	var row: Vector3                   # the middle of the knuckles, in the space of the hand like all of these
	var along: Vector3                 # from the little finger to the first one: how a shaft lies
	var out: Vector3                   # the way the fingers go
	var face: Vector3                  # out of the palm
	var big: float                     # against the hand of KNUCKLES
	var at: Vector3                    # the middle of what it holds
	var hold: Array = []               # [bone, turn] of every finger joint round a shaft
	var fist: Array = []               # and round nothing


static func palm(bones: Skeleton3D, side: String) -> Palm:
	var hand: int = bones.find_bone("hand_" + side)
	if hand < 0 or bones.find_bone("index_03_" + side) < 0 or bones.find_bone("thumb_03_" + side) < 0:
		return null
	var h: Palm = Palm.new()
	var into: Transform3D = bones.get_bone_global_rest(hand).affine_inverse()
	var first: Vector3 = into * bones.get_bone_global_rest(bones.find_bone("index_01_" + side)).origin
	var last: Vector3 = into * bones.get_bone_global_rest(bones.find_bone("pinky_01_" + side)).origin
	h.row = (first + last) * 0.5
	h.along = (first - last).normalized()
	h.big = first.distance_to(last) / KNUCKLES
	h.out = (h.row - h.along * h.along.dot(h.row)).normalized()
	h.face = h.out.cross(h.along) * (-1.0 if side == "r" else 1.0)
	h.at = _middle(h, SHAFT)
	h.hold = _closed(bones, side, into, h, h.at, SHAFT)
	h.fist = _closed(bones, side, into, h, _middle(h, 0.006), 0.006)
	return h


static func _middle(h: Palm, thick: float) -> Vector3:
	return h.row + (h.face * 0.86 - h.out * 0.5) * (thick + FINGER * h.big + 0.002)


## Where the smiths have the middle of a shaft in this hand.
static func forged(h: Palm) -> Vector3:
	return h.row - h.out * LOW * h.big


static func _closed(bones: Skeleton3D, side: String, into: Transform3D, h: Palm, mid: Vector3, thick: float) -> Array:
	var out: Array = []
	var far: float = thick + FINGER * h.big
	var about: Vector3 = h.out.cross(h.face).normalized()
	for f: String in ["index", "middle", "ring", "pinky"]:
		var joints: Array[Transform3D] = []
		var ids: Array[int] = []
		for j: int in 3:
			ids.append(bones.find_bone("%s_0%d_%s" % [f, j + 1, side]))
			joints.append(into * bones.get_bone_global_rest(ids[j]))
		var tip: Vector3 = joints[2].origin + (joints[2].origin - joints[1].origin) * 0.85
		for j: int in 3:
			var turn: float = 0.0
			while turn < [1.65, 1.9, 1.35][j]:
				var q: Basis = Basis(about, turn + 0.03)
				var end: Vector3 = joints[j].origin + q * ((joints[j + 1].origin if j < 2 else tip) - joints[j].origin)
				if _near(joints[j].origin, end, mid, h.along) < far and turn > 0.0:
					break
				turn += 0.03
			var by: Transform3D = Transform3D(Basis(), joints[j].origin) * Transform3D(Basis(about, turn), Vector3.ZERO) * Transform3D(Basis(), -joints[j].origin)
			for l: int in range(j, 3):
				joints[l] = by * joints[l]
			tip = by * tip
		_told(out, ids, joints)
	# The thumb comes from the other side and lies over the first two fingers
	var ids: Array[int] = []
	var joints: Array[Transform3D] = []
	for j: int in 3:
		ids.append(bones.find_bone("thumb_0%d_%s" % [j + 1, side]))
		joints.append(into * bones.get_bone_global_rest(ids[j]))
	var tip: Vector3 = joints[2].origin + (joints[2].origin - joints[1].origin) * 0.8
	var wide: float = far + FINGER * h.big * 0.6
	var ways: Array[Vector3] = [mid + h.along * 0.040 * h.big + (h.face * 0.35 - h.out * 0.95) * wide, mid + h.along * 0.030 * h.big + (h.face * 1.15 - h.out * 0.35) * (wide + 0.003), mid + h.along * 0.016 * h.big + (h.face * 1.2 + h.out * 0.5) * (wide + 0.006)]
	for j: int in 3:
		var end: Vector3 = joints[j + 1].origin if j < 2 else tip
		var q: Basis = Basis(Quaternion((end - joints[j].origin).normalized(), (ways[j] - joints[j].origin).normalized()))
		var by: Transform3D = Transform3D(Basis(), joints[j].origin) * Transform3D(q, Vector3.ZERO) * Transform3D(Basis(), -joints[j].origin)
		for l: int in range(j, 3):
			joints[l] = by * joints[l]
		tip = by * tip
	_told(out, ids, joints)
	return out


static func _told(out: Array, ids: Array[int], joints: Array[Transform3D]) -> void:
	for j: int in 3:
		var up: Basis = joints[j - 1].basis if j > 0 else Basis.IDENTITY
		out.append([ids[j], (up.orthonormalized().inverse() * joints[j].basis.orthonormalized()).get_rotation_quaternion()])


static func _near(a: Vector3, b: Vector3, mid: Vector3, along: Vector3) -> float:
	var best: float = INF
	for i: int in range(1, 6):
		var off: Vector3 = a.lerp(b, i / 5.0) - mid
		best = minf(best, (off - along * along.dot(off)).length())
	return best


## Brings a thing whose shaft goes through `from` along `way` into this fist, in the space of the hand.
static func into_fist(h: Palm, from: Vector3, way: Vector3) -> Transform3D:
	var q: Basis = Basis(Quaternion(way.normalized(), h.along * (1.0 if way.dot(h.along) >= 0.0 else -1.0)))
	return Transform3D(q, h.at - q * from)


## What a shield is to the bone that carries it: x across, y to the enemy, z up. tools/figures/moves.py keeps every shield upright and
## facing ahead while somebody blocks, so there it can be read off.
static func shield_of(bone: Basis) -> Basis:
	return bone.orthonormalized().inverse() * facing(0.0)


## The shield stays upright and faces where the clip has it, except that an arm is never in front of it: then it lies along the forearm.
## The hand turns until it holds the grip behind the plate, and the plate sits on that fist.
## plate: how large it is, in its own space. trunk: [bone, how far round it the body goes], for what the plate must not cut through.
## sight: from the skeleton to where it is drawn, down: which way that is for the skeleton, head: its bone, so that a tall plate can be carried under the chin as the camera sees it.
static func shield(bones: Skeleton3D, hand: int, bone: int, is_a: Basis, h: Palm, plate: AABB, trunk: Array, faces: Basis, eased: Dictionary, delta: float,
		sight: Transform3D = Transform3D(), down: Vector3 = Vector3.DOWN, head: int = -1) -> void:
	var has: Basis = _lies_on(bones, hand, faces)
	var fore: int = bones.get_bone_parent(hand)
	var upper: int = bones.get_bone_parent(fore)
	var clip: Dictionary = {}
	for b: int in [upper, fore, hand]:
		clip[b] = bones.get_bone_pose_rotation(b)
	var tall: bool = head >= 0 and plate.end.z > TALL          # tall enough to stand in front of a face
	for again: int in (4 if tall else 2):               # an arm that goes out turns its plate a little, so look again
		if tall:                                       # down goes the arm and the fist with it, so the grip stays where it is
			var over: float = _over_face(bones, hand, head, h, plate, has, sight, down)
			if over >= 0.005:
				_arm_to(bones, hand, bones.get_bone_global_pose(hand).origin + down * minf(over, LOWERS))
				has = _lies_on(bones, hand, has)
		var on: Vector3 = bones.get_bone_global_pose(hand) * h.at
		var deep: float = 0.0
		if not trunk.is_empty() and (has.inverse() * (bones.get_bone_global_pose(trunk[trunk.size() / 2 - 1][0]).origin - on)).y > plate.get_center().y:
			break                                      # swung behind their back
		for b: Array in trunk:
			var mid: Vector3 = has.inverse() * (bones.get_bone_global_pose(b[0]) * (b[1] as Vector3) - on)
			if mid.x > plate.position.x - b[2] * 0.5 and mid.x < plate.end.x + b[2] * 0.5 and mid.z > plate.position.z - b[2] * 0.5 and mid.z < plate.end.z + b[2] * 0.5 and mid.y > -0.45 and mid.y < plate.end.y + b[2]:
				deep = maxf(deep, mid.y + b[2] - plate.position.y)
		if deep < 0.005:
			break
		_arm_to(bones, hand, bones.get_bone_global_pose(hand).origin + has.y * minf(deep, 0.4))
		has = _lies_on(bones, hand, has)
	var at: Transform3D = bones.get_bone_global_pose(hand)
	# A grip lies flat behind the plate, and the plate is on the side of the knuckles or of the back of the hand
	var now: Basis = at.basis.orthonormalized()
	var along: Vector3 = now * h.along
	now = _onto(along, along - has.y * along.dot(has.y), WRIST) * now
	var side: float = atan2(-has.y.dot(now * h.face), has.y.dot(now * h.out))
	var past: float = side - clampf(side, -0.25, 1.75)
	if past != 0.0:
		now = Basis((now * h.along).normalized(), clampf(past, -WRIST, WRIST) * signf(h.out.cross(-h.face).dot(h.along))) * now
	bones.set_bone_pose_rotation(hand, (bones.get_bone_global_pose(fore).basis.orthonormalized().inverse() * now).get_rotation_quaternion())
	softly(bones, eased, clip, delta)
	if not eased.has("plate"):
		eased["plate"] = []
	var held: Basis = bones.get_bone_global_pose(hand).basis.orthonormalized()          # it turns in the fist, not by itself
	has = held * Basis(Motion._soften(eased["plate"], (held.inverse() * has).get_rotation_quaternion(), delta))
	bones.set_bone_global_pose(bone, Transform3D(has * is_a.inverse(), bones.get_bone_global_pose(hand) * h.at + has.y * 0.012))


static func _arm_to(bones: Skeleton3D, hand: int, to: Vector3) -> void:
	var fore: int = bones.get_bone_parent(hand)
	var upper: int = bones.get_bone_parent(fore)
	var a: Vector3 = bones.get_bone_global_pose(upper).origin
	var side: Vector3 = (bones.get_bone_global_pose(hand).origin - a).cross(bones.get_bone_global_pose(fore).origin - a)
	Motion.reach(bones, upper, fore, hand, to, side.normalized() if side.length() > 0.001 else Vector3.RIGHT, 1.0)


## How far down a plate has to go for its top to be no higher than the chin, in the picture of the camera that looks down at them. 0 when
## it is beside the head or behind it.
static func _over_face(bones: Skeleton3D, hand: int, head: int, h: Palm, plate: AABB, has: Basis, sight: Transform3D, down: Vector3) -> float:
	var a: float = deg_to_rad(MasterCamera.PITCH)
	var up: Vector3 = Vector3(0, cos(a), -sin(a))          # of the picture
	var near: Vector3 = Vector3(0, sin(a), cos(a))         # and towards the camera
	var chin: Vector3 = sight * (bones.get_bone_global_pose(head) * CHIN)
	var grip: Vector3 = bones.get_bone_global_pose(hand) * h.at
	var left: float = INF
	var right: float = -INF
	var top: float = -INF
	var front: float = -INF
	for i: int in 8:          # every corner: which end of the plate's own z is the upper one depends on how it is turned
		var corner: Vector3 = sight * (grip + has * plate.get_endpoint(i))
		left = minf(left, corner.x)
		right = maxf(right, corner.x)
		top = maxf(top, corner.dot(up))
		front = maxf(front, corner.dot(near))
	if right < chin.x - 0.10 or left > chin.x + 0.10 or front < chin.dot(near):
		return 0.0
	return maxf(0.0, top - chin.dot(up)) / maxf(0.3, -(sight.basis * down).dot(up))


## Whatever was done here to an arm, no joint of it changes its speed faster than any other may. clip: bone -> how it was before.
static func softly(bones: Skeleton3D, eased: Dictionary, clip: Dictionary, delta: float) -> void:
	for b: int in clip:
		if not eased.has(b):
			eased[b] = [clip[b], Vector3.ZERO, clip[b]]
		bones.set_bone_pose_rotation(b, Motion._soften(eased[b], bones.get_bone_pose_rotation(b), delta))


## Which way a plate faces on a body that looks along +z: ahead, or while nobody fights (side 1) outward. The clips have this too, but
## between two of their drawings the hand turns faster than the plate, and it faced backward in the middle of every blow.
static func facing(side: float) -> Basis:
	var n: Vector3 = Vector3(0.28, 0.05, 0.95).lerp(Vector3(0.88, 0.04, 0.47), side).normalized()
	var x: Vector3 = Vector3.UP.cross(n).normalized()
	return Basis(x, n, x.cross(n))


## As the clip has it: for somebody who falls.
static func fallen(bones: Skeleton3D, bone: int, is_a: Basis) -> Basis:
	return (bones.get_bone_global_pose(bone).basis.orthonormalized() * is_a).orthonormalized()


## An arm flung back carries it along the forearm, away from the body.
static func _lies_on(bones: Skeleton3D, hand: int, has: Basis) -> Basis:
	var fore: int = bones.get_bone_parent(hand)
	var elbow: Vector3 = (bones.get_bone_global_pose(fore).origin - bones.get_bone_global_pose(hand).origin).normalized()
	var ahead: float = elbow.dot(has.y) + LEANS
	if ahead <= 0.0:
		return has
	var left: Vector3 = (bones.get_bone_global_pose(bones.get_bone_parent(fore)).origin - bones.get_bone_global_pose(bones.get_bone_parent(bones.get_bone_parent(bones.get_bone_parent(fore)))).origin).normalized()
	var to: Vector3 = has.y - elbow * elbow.dot(has.y)
	to += (left - elbow * elbow.dot(left)) * maxf(0.0, 0.5 - to.length())          # straight back: nothing of ahead is left
	return _onto(has.y, to.normalized() - elbow * LEANS) * has


## Their own blade does not go through their own shield: what would come out in front stays behind it.
static func behind(bones: Skeleton3D, hand: int, tip: Vector3, bone: int, is_a: Basis, plate: AABB, eased: Dictionary, delta: float) -> void:
	var clip: Dictionary = {hand: bones.get_bone_pose_rotation(hand)}
	_behind(bones, hand, tip, bone, is_a, plate)
	softly(bones, eased, clip, delta)


static func _behind(bones: Skeleton3D, hand: int, tip: Vector3, bone: int, is_a: Basis, plate: AABB) -> void:
	var on: Transform3D = bones.get_bone_global_pose(bone)
	on.basis = (on.basis.orthonormalized() * is_a).orthonormalized()
	var has: Transform3D = bones.get_bone_global_pose(hand)
	var into: Transform3D = on.affine_inverse()
	var a: Vector3 = into * has.origin
	var b: Vector3 = into * (has * tip)
	var back: float = plate.position.y - 0.03
	if a.y >= back or b.y <= back:
		return
	var hits: Vector3 = a.lerp(b, (back - a.y) / (b.y - a.y))
	var inside: float = minf(minf(hits.x - plate.position.x, plate.end.x - hits.x), minf(hits.z - plate.position.z, plate.end.z - hits.z))
	if inside <= -0.02:
		return
	var long: float = a.distance_to(b)
	var flat: Vector2 = Vector2(b.x - a.x, b.z - a.z)
	var deep: float = clampf((back - a.y) / long, -0.95, 0.95)
	flat = (flat.normalized() if flat.length() > 0.01 else Vector2(0, 1)) * sqrt(1.0 - deep * deep)
	var turn: Basis = _onto(on.basis * (b - a), on.basis * Vector3(flat.x, deep, flat.y), smoothstep(-0.02, 0.08, inside) * WRIST)
	var up: Basis = bones.get_bone_global_pose(bones.get_bone_parent(hand)).basis.orthonormalized()
	bones.set_bone_pose_rotation(hand, (up.inverse() * turn * has.basis.orthonormalized()).get_rotation_quaternion())


static func _onto(from: Vector3, to: Vector3, most: float = PI) -> Basis:
	if to.length_squared() < 0.0001:
		return Basis.IDENTITY
	var q: Quaternion = Quaternion(from.normalized(), to.normalized())
	var much: float = q.get_angle()
	return Basis(q if much <= most else Quaternion.IDENTITY.slerp(q, most / much))


## A bent strip or a bar for the hand, as corners in its space: [[corner, normal], ..] and what joins them.
static func bar(h: Palm) -> Array:
	var rings: Array = []
	for i: int in 5:
		var x: float = lerpf(-0.075, 0.075, i / 4.0) * h.big
		rings.append([h.at + h.along * x + (h.out - h.face).normalized() * (0.022 if i in [0, 4] else 0.0), h.out * 0.011, h.face * 0.011])
	return _tube(rings, 7)


static func linen(h: Palm) -> Array:
	var out: Array = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
	for i: int in 3:
		var mid: Vector3 = h.row - h.out * (0.016 + 0.019 * i) * h.big + h.along * 0.002
		var skew: Vector3 = h.out * (0.006 if i % 2 == 0 else -0.005)
		var band: Array = []
		for w: float in [-0.0115, -0.009, 0.009, 0.0115]:
			var fat: float = (1.0 if absf(w) < 0.01 else 0.88) * (1.0 - 0.06 * i)
			band.append([mid + h.out * w, (h.along * 0.049 + skew) * h.big * fat, h.face * 0.021 * h.big * fat])
		var one: Array = _tube(band, 12, false)
		var n: int = out[0].size()
		out[0].append_array(one[0])
		out[1].append_array(one[1])
		for j: int in one[2]:
			out[2].append(j + n)
	return out


static func _tube(rings: Array, sides: int, shut: bool = true) -> Array:
	var at: PackedVector3Array = []
	var normal: PackedVector3Array = []
	var tris: PackedInt32Array = []
	for r: Array in rings:
		for i: int in sides:
			var a: float = TAU * i / sides
			at.append(r[0] + r[1] * cos(a) + r[2] * sin(a))
			normal.append((r[1] / r[1].length_squared() * cos(a) + r[2] / r[2].length_squared() * sin(a)).normalized())
	for j: int in rings.size() - 1:
		for i: int in sides:
			var a: int = j * sides + i
			var b: int = j * sides + (i + 1) % sides
			tris.append_array([a, b, a + sides, b, b + sides, a + sides])
	if shut:
		for i: int in range(1, sides - 1):
			tris.append_array([0, i + 1, i, (rings.size() - 1) * sides, (rings.size() - 1) * sides + i, (rings.size() - 1) * sides + i + 1])
	var a: Vector3 = at[tris[0]]                        # whichever way the axes lie, the outside is out
	if (at[tris[1]] - a).cross(at[tris[2]] - a).dot(normal[tris[0]]) > 0.0:
		for i: int in range(0, tris.size(), 3):
			var t: int = tris[i]
			tris[i] = tris[i + 1]
			tris[i + 1] = t
	return [at, normal, tris]
