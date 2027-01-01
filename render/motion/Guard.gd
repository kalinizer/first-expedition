class_name Guard extends RefCounted
## The shield arm on its way to a blow that can be parried. The clip goes on underneath; this takes the arm the rest of the way,
## and no joint of it changes its speed faster than those of the legs do. Nobody else is touched. The fight never reads any of this.

const READY: float = 0.50              # seconds of the fight before a heavy blow lands when the shield goes up
const THROWS: float = 0.16             # after it the shield goes on into the blow for so long
const LEAVES: float = 0.40             # and is back with the clip so long after that
const BENT: float = 0.72               # of an arm: how far out it waits for the blow
const OUT: float = 0.93                # and how far out it throws it


class Hold:
	var how: float = 0.0               # 0: the arm is where the clip has it, 1: at the blow
	var how_v: float = 0.0
	var far: float = BENT
	var at: Vector3 = Vector3.ZERO     # where the blow comes down, in the world
	var joints: Array = [[], [], []]   # upper arm, lower arm, hand: see Motion._soften


## How much of the way a shield is up, seconds before the blow, or after it when left is negative.
static func raised(left: float) -> float:
	if left >= 0.0:
		return smoothstep(READY, 0.12, left)
	return 1.0 - smoothstep(THROWS, THROWS + LEAVES, -left)


## out: from the space of the skeleton to the world. want: 0 to 1, see raised. throws: whether it goes into the blow by now.
## Answers false when the arm is with the clip again and this can be forgotten.
static func arm(h: Hold, bones: Skeleton3D, out: Transform3D, hand: int, want: float, throws: bool, delta: float) -> bool:
	var eased: Vector2 = Motion.ease_to(h.how, h.how_v, want, 60.0, delta)
	h.how = clampf(eased.x, 0.0, 1.0)
	h.how_v = eased.y
	h.far = move_toward(h.far, OUT if throws else BENT, delta * 2.0)
	var fore: int = bones.get_bone_parent(hand)
	var upper: int = bones.get_bone_parent(fore)
	var joints: Array[int] = [upper, fore, hand]
	var clip: Array[Quaternion] = [bones.get_bone_pose_rotation(upper), bones.get_bone_pose_rotation(fore), bones.get_bone_pose_rotation(hand)]
	if h.how > 0.001:
		var a: Vector3 = bones.get_bone_global_pose(upper).origin
		var b: Vector3 = bones.get_bone_global_pose(fore).origin
		var c: Vector3 = bones.get_bone_global_pose(hand).origin
		var long: float = a.distance_to(b) + b.distance_to(c)
		var way: Vector3 = out.affine_inverse() * h.at - a
		if way.length() > 0.05:
			var side: Vector3 = (c - a).cross(b - a)
			Motion.reach(bones, upper, fore, hand, a + way.normalized() * clampf(way.length(), long * 0.5, long * h.far), side.normalized() if side.length() > 0.001 else Vector3.RIGHT, 1.0)
	var near: float = 0.0
	for j: int in 3:
		var goal: Quaternion = clip[j].slerp(bones.get_bone_pose_rotation(joints[j]), h.how)
		var now: Quaternion = Motion._soften(h.joints[j], goal, delta)
		bones.set_bone_pose_rotation(joints[j], now)
		near = maxf(near, now.angle_to(clip[j]))
	return want > 0.0 or h.how > 0.001 or near > 0.01
