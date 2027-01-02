class_name Stances extends RefCounted
## Blows and stances that are written down and not drawn: data/stances.json says for a few moments of each where hands, feet, hips and the weapon are,
## and here every kind of body is bent until it stands like that. So one line there is the same blow for a man, a woman and a goblin,
## and no model has to be made anew for it. Nothing of this is in the fight.
##
## A pose is measured on somebody of 1.82 m: x to their left, y up, z forward. Turns in degrees: to their left is more.

const FPS: float = 30.0
const LONG: float = 7.0 / 12.0         # a blow is as long as the drawn ones are, so that everything that times them holds
const MAN: float = 1.82
const SPINES: Array = [["spine_01", 0.3], ["spine_02", 0.65], ["spine_03", 1.0]]
const KNOWN: Array[String] = ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]


## One body to try the poses on: its joints, written down, as a skeleton nobody sees does not keep count of itself.
class Body:
	var clip: Animation
	var spans: Dictionary
	var start: float
	var tracks: Array = []             # [track, bone, whether it turns]
	var still: Array = []              # the tracks of the figure as a whole
	var up: PackedInt32Array           # bone -> the one it hangs on
	var turns: Array[Quaternion] = []
	var places: PackedVector3Array
	var sizes: PackedVector3Array
	var own: Array[Transform3D] = []   # at rest, each from the one it hangs on
	var at: Dictionary = {}            # name -> bone
	var rest: Dictionary = {}          # name -> where it is when nobody moves it
	var like: Dictionary = {}          # and in the stance that was drawn, which has elbows and knees the right way round
	var palms: Dictionary
	var big: float
	var ground: float                  # how high an ankle is over the floor
	var missing: Dictionary = {}       # moves that have a place in the clip and nothing in it yet


const OVER_BOW: Array[String] = ["shoot_kneel", "shoot_wide", "shoot_half"]
const NOT_STRUCK: Array[String] = ["end_", "draw_hip", "draw_back", "load_", "axe_missed", "do_", "greet_"]      # moves that hit nobody, or only somebody who is beaten already
const FAR: Array[String] = ["shoot_", "call_", "wand_", "lob"]


static func table() -> Dictionary:
	return Tables.table("stances")


## Makes room in the clip of a kind of body for everything it could do. Each is only worked out when somebody does it, see learn. Null for a body
## that none of this fits.
static func teach(clip: Animation, spans: Dictionary, start: float, bones: Skeleton3D, palms: Dictionary, tall: float) -> Body:
	var beast: String = _beast(bones)
	if beast == "" and (palms.is_empty() or bones.find_bone("spine_03") < 0 or not spans.has("ready") or not spans.has("stab")):
		return null
	var b: Body = Body.new()
	b.clip = clip.duplicate()          # the one that came with the model stays as it is
	b.spans = spans
	b.start = start
	b.palms = palms
	b.big = tall / MAN
	for i: int in bones.get_bone_count():
		var rest: Transform3D = bones.get_bone_rest(i)
		b.up.append(bones.get_bone_parent(i))
		b.own.append(rest)
		b.turns.append(rest.basis.get_rotation_quaternion())
		b.places.append(rest.origin)
		b.sizes.append(rest.basis.get_scale())
		b.at[bones.get_bone_name(i)] = i
	for n: String in b.at:
		b.rest[n] = _now(b, b.at[n])
	for i: int in clip.get_track_count():
		if clip.track_get_path(i).get_subname_count() > 0 and clip.track_get_type(i) != Animation.TYPE_SCALE_3D:
			b.tracks.append([i, bones.find_bone(clip.track_get_path(i).get_subname(0)), clip.track_get_type(i) == Animation.TYPE_ROTATION_3D])
		elif clip.track_get_key_count(i) > 1:
			b.still.append(i)
	if beast == "":
		b.ground = (b.rest["foot_l"] as Transform3D).origin.y
	var all: Dictionary = table()["moves"] if beast == "" else table()["beasts"][beast]
	var now: float = b.clip.length + 1.0
	for called: String in all:
		var loop: bool = (all[called] as Dictionary).has("stance") or called.begins_with("do_")
		var long: float = float(all[called].get("long", 1.0 if loop else LONG))
		spans[called] = [now - start, long, loop]
		b.missing[called] = all[called]
		now += long + 0.5
	b.clip.length = now
	return b


static func knows(called: String) -> bool:
	return (table()["moves"] as Dictionary).has(called)


## Blows in which somebody turns their back for a moment, see look.
static func goes_round(called: String) -> bool:
	return called in ["heel_turn", "sword_spin"]


## Which of them stand still, strike, reach somebody by hand, hold on with both hands or leave a trace in the air, added to those that were drawn.
static func with(drawn: Array, what: String) -> Dictionary:
	var out: Dictionary = {}
	for d: String in drawn:
		out[d] = true
	var all: Dictionary = table()["moves"]
	for m: String in all:
		var stands: bool = (all[m] as Dictionary).has("stance") or m.begins_with("do_")
		var strikes: bool = not stands and not NOT_STRUCK.any(func(n: String) -> bool: return m.begins_with(n))
		var near: bool = strikes and not FAR.any(func(n: String) -> bool: return m.begins_with(n))
		var is_it: bool = false
		match what:
			"still": is_it = stands
			"strikes": is_it = strikes
			"reaches": is_it = near and _has_blade(all[m])
			"cuts": is_it = near and _has_blade(all[m]) and _sweep(all[m]) != 0.4
			"holds": is_it = bool(all[m].get("two", false)) or stands and float(all[m].get("stance", {}).get("gap", 0.0)) != 0.0 or m.begins_with("end_great") or m.begins_with("end_spear")
		if is_it:
			out[m] = true
	if what == "strikes":
		for b: String in ["beast_claw", "beast_jump", "beast_shake"]:
			out[b] = true
	return out


static func _has_blade(move: Dictionary) -> bool:
	return (move["keys"] as Array).all(func(k: Array) -> bool: return k[1].has("blade") or float(k[0]) > 4.0) and not move.get("shield", false)


## Which way a blow takes the shoulders: 1 to their left, -1 to their right, little for a thrust.
static func sweeps(drawn: Dictionary) -> Dictionary:
	var out: Dictionary = drawn.duplicate()
	for m: String in with([], "reaches"):
		out[m] = _sweep(table()["moves"][m])
	return out


static func _sweep(move: Dictionary) -> float:
	var from: float = 0.0
	var to: float = 0.0
	for k: Array in move["keys"]:
		if k[1].has("blade"):
			if float(k[0]) < 3.6 and float(k[0]) > 2.8:
				from = float(k[1]["blade"][0])
			elif float(k[0]) > 4.0 and to == 0.0:
				to = float(k[1]["blade"][0])
	return clampf(signf(to - from), -1.0, 1.0) if absf(to - from) > 0.5 else 0.4


# ------------------------------------------------------------------ where a weapon is when it is not held the usual way

static func _bind(k: LiveFigures.Kind, bone: String) -> int:
	return LiveMarks._bone(k, bone)


## Everything of a piece that hangs on one bone, moved and hung on another.
static func _rehung(k: LiveFigures.Kind, a: Array, from: String, by: Transform3D, to: String) -> Array:
	a = a.duplicate()
	var at: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normal: PackedVector3Array = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var bones: PackedInt32Array = (a[Mesh.ARRAY_BONES] as PackedInt32Array).duplicate()
	var each: int = bones.size() / at.size()
	var old: int = _bind(k, from)
	var new: int = _bind(k, to)
	for i: int in at.size():
		if from == "" or bones[i * each] == old:
			at[i] = by * at[i]
			normal[i] = (by.basis * normal[i]).normalized()
			for j: int in each:
				bones[i * each + j] = new
	a[Mesh.ARRAY_VERTEX] = at
	a[Mesh.ARRAY_NORMAL] = normal
	a[Mesh.ARRAY_BONES] = bones
	return a


## The blade comes out on the side of the little finger.
static func turned_over(k: LiveFigures.Kind, a: Array) -> Array:
	var h: Hands.Palm = k.palms.get("r")
	if h == null:
		return a
	var rest: Transform3D = k.skin.get_bind_pose(_bind(k, "hand_r")).affine_inverse()
	var over: Transform3D = Transform3D(Basis(), h.at) * Transform3D(Basis(h.out, PI), Vector3.ZERO) * Transform3D(Basis(), -h.at)
	return _rehung(k, a, "hand_r", rest * over * rest.affine_inverse(), "hand_r")


const ON_BACK: Array[String] = ["great", "axe", "hammer", "club", "pick", "maul", "mace", "cleaver", "crossbow"]
const IN_HAND: Array[String] = ["spear", "fork", "staff", "crook", "standard", "banner", "main_bow", ":main_bow", "flask", "stub"]


## Where it is carried: "hip", "back", or "" for what nobody puts away.
static func carried(called: String) -> String:
	if called == "" or called.contains("bow") and not called.contains("crossbow") or IN_HAND.any(func(n: String) -> bool: return called.contains(n)):
		return ""
	return "back" if ON_BACK.any(func(n: String) -> bool: return called.contains(n)) else "hip"


static func stowed(k: LiveFigures.Kind, a: Array, called: String) -> Array:
	var where: String = carried(called)
	var left: bool = called.ends_with("off_sabre")
	var h: Hands.Palm = k.palms.get("l" if left else "r")
	if where == "" or h == null:
		return a
	var big: float = k.tall / MAN
	var hand: String = "hand_l" if left else "hand_r"
	var rest: Transform3D = k.skin.get_bind_pose(_bind(k, hand)).affine_inverse()
	var side: float = -1.0 if left else 1.0                    # drawn across the body
	var goes: Vector3 = Vector3(0.10 * side, -0.80, -0.58) if where == "hip" else Vector3(0.50, -0.86, 0.02)
	var edge: Vector3 = Vector3(0.0, -0.5, 0.8) if where == "hip" else Vector3(0.86, 0.50, 0.0)
	var at: Vector3 = Vector3(0.185 * side, 1.02, 0.09) if where == "hip" else Vector3(-0.17, 1.52, -0.175)
	var to: Transform3D = Transform3D(_frame(goes, edge) * _frame(h.along, h.out).transposed(), at * big)
	return _rehung(k, a, hand, to * Transform3D(Basis(), -h.at) * rest.affine_inverse(), "pelvis" if where == "hip" else "spine_03")


## The next arrow, held between the teeth.
static func between_teeth(k: LiveFigures.Kind, a: Array) -> Array:
	var head: int = _bind(k, "head")
	if head < 0:
		return []
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var middle: Vector3 = Vector3.ZERO
	for v: Vector3 in at:
		middle += v / at.size()
	var far: Vector3 = at[0]
	for v: Vector3 in at:
		if v.distance_squared_to(middle) > far.distance_squared_to(middle):
			far = v
	var along: Vector3 = (far - middle).normalized()
	var from: Vector3 = (far + middle) * 0.5
	var turn: Quaternion = Quaternion(along, Vector3.LEFT)
	var mouth: Vector3 = k.skin.get_bind_pose(head).affine_inverse().origin + Vector3(0.0, 0.045, 0.108) * (k.tall / MAN)
	var extra: Array = _rehung(k, a, "", Transform3D(Basis(turn), mouth) * Transform3D(Basis(), -from), "head")
	var c: PackedColorArray = (extra[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	for i: int in c.size():
		c[i].b = 0.0                                           # the one on the string is only there while it is drawn; this one is always
	extra[Mesh.ARRAY_COLOR] = c
	return LiveFace.joined(a, extra)


static func _beast(bones: Skeleton3D) -> String:
	for kind: Array in [["paws", "paw_l"], ["worm", "s4"], ["wings", "wingtip_l"], ["toad", "fore_l"]]:
		if bones.find_bone(kind[1]) >= 0:
			return kind[0]
	return ""


## Works a move out, if that was not done yet.
static func learn(b: Body, called: String) -> void:
	if b == null or not b.missing.has(called):
		return
	var move: Dictionary = b.missing[called]
	b.missing.erase(called)
	if b.palms.is_empty():
		_learn_beast(b, called, move)
		return
	var from: String = move.get("from", "ready")
	if not b.spans.has(from):
		from = "ready"
	var loop: bool = move.has("stance")
	var long: float = b.spans[called][1]
	var now: float = b.start + float(b.spans[called][0])
	var over: bool = bool(move.get("over", false))              # what is not said goes on as it was drawn
	var first: float = b.start + float(b.spans[from][0])
	_stand(b, first)
	var base: Array = [b.turns.duplicate(), b.places.duplicate()]
	_know(b)
	if called.begins_with("do_"):
		_learn_hands(b, move, first, now, long)
		return
	var keys: Array = _keys(move, table()["moves"])
	var steps: int = 8 if loop else ceili(long * FPS)
	for i: int in steps + 1:
		var t: float = long * i / steps
		if over:
			_stand(b, first + t * float(b.spans[from][1]) / long * 0.999)
			if move.has("much"):                                  # the arms go only so far of the way
				for r: int in b.turns.size():
					b.turns[r] = (base[0][r] as Quaternion).slerp(b.turns[r], float(move["much"]))
			_know(b)
		else:
			b.turns.assign(base[0])
			b.places = (base[1] as PackedVector3Array).duplicate()
		_pose(b, _between(keys, t * 12.0) if not loop else _breathes(keys[0][1], t / long), over, bool(move.get("back", false)))
		_write(b, now + t)
	_upright(b, first, now, long)


## Something done with the hands by somebody who sits, kneels or stands as that was drawn: eating, mending, washing. Where the hands go is said
## as for somebody upright, and comes down with the head of whoever is not.
static func _learn_hands(b: Body, move: Dictionary, first: float, now: float, long: float) -> void:
	var keys: Array = []
	var was: Dictionary = {}
	for k: Array in move["keys"]:
		was = _full(k[1], was, {})
		keys.append([float(k[0]), was])
	var whole: float = float(b.spans[move["from"]][1])
	var steps: int = ceili(long * FPS * 0.5)
	for i: int in steps + 1:
		var t: float = long * i / steps
		_stand(b, first + fposmod(t, whole) * 0.999 if whole > 0.01 and i < steps else first)
		var p: Dictionary = _between(keys, t * 12.0)
		var nod: float = float(p.get("nod", 0.0))
		_turn(b, "neck_01", _turned(0.0, nod * 0.5, 0.0) * _now(b, b.at["neck_01"]).basis)
		_turn(b, "head", _turned(0.0, nod * 0.5, 0.0) * _now(b, b.at["head"]).basis)
		var low: Vector3 = _now(b, b.at["spine_03"]).origin - (b.rest["spine_03"] as Transform3D).origin
		_arm(b, "r", (p["hand"] as Vector3) * b.big + low, (p["blade"] as Vector3).normalized() if p.has("blade") else Vector3.ZERO, Vector3(-0.8, -0.7, -0.2))
		_arm(b, "l", (p["off"] as Vector3) * b.big + low, Vector3.ZERO, Vector3(0.8, -0.7, -0.2))
		_write(b, now + t)
	_upright(b, first, now, long)


static func _write(b: Body, time: float) -> void:
	for r: Array in b.tracks:
		if r[2]:
			b.clip.rotation_track_insert_key(r[0], time, b.turns[r[1]])
		else:
			b.clip.position_track_insert_key(r[0], time, b.places[r[1]])


static func _upright(b: Body, first: float, now: float, long: float) -> void:
	for r: int in b.still:
		for t: float in [0.0, long]:
			if b.clip.track_get_type(r) == Animation.TYPE_ROTATION_3D:
				b.clip.rotation_track_insert_key(r, now + t, b.clip.rotation_track_interpolate(r, first))
			elif b.clip.track_get_type(r) == Animation.TYPE_POSITION_3D:
				b.clip.position_track_insert_key(r, now + t, b.clip.position_track_interpolate(r, first))


## A beast does what was drawn for it, and more with some of its joints: [drawing, {bone: [nods, turns, tips], "at": [x, y, z]}].
static func _learn_beast(b: Body, called: String, move: Dictionary) -> void:
	var long: float = b.spans[called][1]
	var now: float = b.start + float(b.spans[called][0])
	var from: Array = b.spans[move.get("from", "attack")]
	var first: float = b.start + float(from[0])
	var much: float = float(move.get("much", 1.0))              # how much of what was drawn is left
	var keys: Array = [[0.0, {}]]
	var named: Dictionary = {}
	for k: Array in move["keys"]:
		for n: String in k[1]:
			named[n] = true
	for k: Array in move["keys"]:
		keys.append([float(k[0]), k[1]])
	for k: Array in keys:
		var full: Dictionary = {}
		for n: String in named:
			var v: Array = (k[1] as Dictionary).get(n, [0, 0, 0])
			full[n] = Vector3(v[0], v[1], v[2])
		k[1] = full
	var root: int = 0
	for i: int in ceili(long * FPS) + 1:
		var t: float = minf(long, i / FPS)
		_stand(b, b.start + float(b.spans["ready"][0]))
		var calm: Array[Quaternion] = b.turns.duplicate()
		var calm_at: PackedVector3Array = b.places.duplicate()
		_stand(b, first + t * float(from[1]) / long * 0.999)
		for r: int in b.turns.size():
			b.turns[r] = calm[r].slerp(b.turns[r], much)
			b.places[r] = calm_at[r].lerp(b.places[r], much)
		var p: Dictionary = _between(keys, t * 12.0)
		for n: String in p:
			if n == "at":
				b.places[root] += (_now(b, b.up[root]).basis.inverse() if b.up[root] >= 0 else Basis.IDENTITY) * (p[n] as Vector3)
			elif b.at.has(n):
				var a: Vector3 = p[n]
				_turn(b, n, _turned(a.y, a.x, a.z) * _now(b, b.at[n]).basis)
		_write(b, now + t)
	_upright(b, first, now, long)


static func _stand(b: Body, time: float) -> void:
	for r: Array in b.tracks:
		if r[2]:
			b.turns[r[1]] = b.clip.rotation_track_interpolate(r[0], time)
		else:
			b.places[r[1]] = b.clip.position_track_interpolate(r[0], time)


static func _know(b: Body) -> void:
	for n: String in KNOWN:
		if b.at.has(n):
			b.like[n] = _now(b, b.at[n])


## Where the hand with this weapon goes first in a move, without working all of it out. long: from the hand to most of the way to its point.
static func coil(called: String, long: float) -> Vector3:
	for k: Array in (table()["moves"][called] as Dictionary).get("keys", []):
		if float(k[0]) >= 1.5 and (k[1] as Dictionary).has("hand") and k[1].has("blade"):
			var h: Array = k[1]["hand"]
			var b: Array = k[1]["blade"]
			return Vector3(h[0], h[1], h[2]) + Vector3(b[0], b[1], b[2]).normalized() * long
	return Vector3(-0.4, 1.3, 0.0)


# ------------------------------------------------------------------ what is written down

## [[drawing, pose]...] of a move, each with every number: what a moment does not say is as in the one before, and the first as in the stance.
static func _keys(move: Dictionary, all: Dictionary) -> Array:
	var feet: Dictionary = table()["feet"]
	var was: Dictionary = {}
	var base: Dictionary = move
	if move.has("out_of"):
		base = all[move["out_of"]]
	was = _full(base.get("stance", table()["ready"]), {}, feet)
	var out: Array = []
	if move.has("stance"):
		return [[0.0, was]]
	if float(move["keys"][0][0]) > 0.0:
		out.append([0.0, was])
	for k: Array in move["keys"]:
		was = _full(k[1], was, feet)
		out.append([float(k[0]), was])
	return out


static func _full(said: Dictionary, was: Dictionary, feet: Dictionary) -> Dictionary:
	var out: Dictionary = was.duplicate()
	var told: Dictionary = said
	if said.has("feet"):
		told = (feet[said["feet"]] as Dictionary).merged(said, true)
	for n: String in told:
		var v: Variant = told[n]
		if v is Array:
			out[n] = Vector3(v[0], v[1], v[2]) if (v as Array).size() == 3 else Vector3(v[0], 0.0, v[1])
		elif v is float or v is int:
			out[n] = float(v)
	return out


## Where everything is between two moments: along a curve through all of them, so that a hand goes in an arc and does not stop at each.
static func _between(keys: Array, at: float) -> Dictionary:
	var i: int = 0
	while i < keys.size() - 2 and at > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var far: float = float(b[0]) - float(a[0])
	var u: float = clampf((at - float(a[0])) / far, 0.0, 1.0)
	var out: Dictionary = {}
	for n: String in b[1]:
		var q: Variant = b[1][n]
		var p: Variant = a[1].get(n, q)
		if n in ["fl", "fr"]:                                 # a foot stands or it steps, and then it is off the floor
			var w: float = smoothstep(0.1, 0.9, u)
			var s: Vector3 = (p as Vector3).lerp(q, w)
			if (p as Vector3).distance_to(q) > 0.08:
				s.y += 0.09 * sin(PI * w)
			out[n] = s
			continue
		if i == 0 or n in ["toes", "gap"]:
			out[n] = lerp(p, q, u if i > 0 else smoothstep(0.0, 1.0, u))
			continue
		var before: Array = keys[i - 1]
		var after: Array = keys[mini(i + 2, keys.size() - 1)]
		var m0: Variant = (q - before[1].get(n, p)) * (far / (float(b[0]) - float(before[0])))
		var m1: Variant = (after[1].get(n, q) - p) * (far / maxf(far, float(after[0]) - float(a[0]))) if after != b else (q - p) * 0.0
		var u2: float = u * u
		var u3: float = u2 * u
		out[n] = p * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * (u3 - 2.0 * u2 + u) + q * (-2.0 * u3 + 3.0 * u2) + m1 * (u3 - u2)
	return out


static func _breathes(pose: Dictionary, u: float) -> Dictionary:
	var out: Dictionary = pose.duplicate()
	var s: float = sin(u * TAU)
	out["hips"] = (pose["hips"] as Vector3) + Vector3(0, 0.008 * s, 0)
	out["hand"] = (pose["hand"] as Vector3) + Vector3(0, 0.012 * s, 0.006 * cos(u * TAU))
	out["off"] = (pose["off"] as Vector3) + Vector3(0, 0.012 * s, 0)
	out["lean"] = float(pose["lean"]) + 0.8 * s
	return out


# ------------------------------------------------------------------ bending a body

static func _turned(yaw: float, lean: float, side: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(lean)) * Basis(Vector3.BACK, deg_to_rad(-side))


## over: only hips and legs, and what is above goes with them. back: the weapon points out of the little finger's side of the fist.
static func _pose(b: Body, p: Dictionary, over: bool, back: bool = false) -> void:
	var k: float = b.big
	var turn: float = p["turn"]
	var hips: Transform3D = b.rest["pelvis"]
	_put(b, "pelvis", Transform3D(_turned(turn, float(p["lean"]) * 0.15, float(p["tilt"])) * hips.basis, hips.origin + (p["hips"] as Vector3) * k))
	if not over:
		var twist: float = float(p["chest"]) - turn
		for r: Array in SPINES:
			_turn(b, r[0], _turned(turn + twist * float(r[1]), float(p["lean"]) * float(r[1]), lerpf(float(p["tilt"]), float(p["side"]), float(r[1]))) * (b.rest[r[0]] as Transform3D).basis)
		for side: String in ["clavicle_l", "clavicle_r"]:
			b.turns[b.at[side]] = b.own[b.at[side]].basis.get_rotation_quaternion()
		_turn(b, "neck_01", _turned(float(p.get("look", float(p["chest"]) * 0.65)), float(p["lean"]) * 0.55 + float(p.get("nod", 0.0)) * 0.5, float(p["side"]) * 0.4) * (b.rest["neck_01"] as Transform3D).basis)
		_turn(b, "head", _turned(0.0, float(p["lean"]) * 0.2 + float(p.get("nod", 0.0)), 0.0) * (b.rest["head"] as Transform3D).basis)
	for side: String in ["l", "r"]:
		var at: Vector3 = p["fl" if side == "l" else "fr"] as Vector3
		var yaw: float = (p["toes"] as Vector3).x if side == "l" else (p["toes"] as Vector3).z
		var foot: Vector3 = Vector3(at.x * k, b.ground + at.y * k, at.z * k)
		var knee: float = lerpf(turn, yaw, 0.7)
		_limb(b, "thigh_" + side, "calf_" + side, "foot_" + side, foot, Basis(Vector3.UP, deg_to_rad(knee)) * Vector3(0.0, 0.15, 1.0))
		_turn(b, "foot_" + side, Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, clampf(at.y * 4.0, 0.0, 0.6)) * (b.rest["foot_" + side] as Transform3D).basis)
		if b.at.has("ball_" + side):
			b.turns[b.at["ball_" + side]] = b.own[b.at["ball_" + side]].basis.get_rotation_quaternion()
	if over:
		return
	var blade: Vector3 = (p["blade"] as Vector3).normalized()
	var right: Vector3 = (p["hand"] as Vector3) * k
	var away: Basis = _turned(float(p["chest"]) * (1.0 if p.has("look") else 0.7), 0.0, 0.0)      # who goes all the way round looks where they want to
	_arm(b, "r", right, -blade if back else blade, away * (p.get("el", Vector3(-0.85, -0.55, -0.35)) as Vector3))
	var out_l: Vector3 = away * (p.get("el_l", Vector3(0.85, -0.55, -0.35)) as Vector3)
	if float(p.get("gap", 0.0)) == 0.0:
		_arm(b, "l", (p["off"] as Vector3) * k, (p["blade_l"] as Vector3).normalized() if p.has("blade_l") else Vector3.ZERO, out_l)
		return
	var fist: Vector3 = _now(b, b.at["hand_r"]) * (b.palms["r"] as Hands.Palm).at      # the other one is on the same shaft
	var on: Vector3 = fist + blade * float(p["gap"]) * k
	var goal: Vector3 = on
	for i: int in 4:
		_arm(b, "l", goal, blade, out_l)
		goal += on - _now(b, b.at["hand_l"]) * (b.palms["l"] as Hands.Palm).at


## An arm with what it holds. Without a weapon the hand goes on from the forearm.
static func _arm(b: Body, side: String, wrist: Vector3, blade: Vector3, elbow: Vector3) -> void:
	var hand: String = "hand_" + side
	var fore: String = "lowerarm_" + side
	_limb(b, "upperarm_" + side, fore, hand, wrist, elbow)
	if blade == Vector3.ZERO:
		return
	var h: Hands.Palm = b.palms[side]
	var elbow_at: Transform3D = _now(b, b.at[fore])
	var is_at: Transform3D = _now(b, b.at[hand])
	var goes: Vector3 = (is_at.origin - elbow_at.origin).normalized()
	var out: Vector3 = goes - blade * goes.dot(blade)
	for other: Vector3 in [Vector3.DOWN, Vector3.BACK]:       # the weapon goes on from the arm: then the knuckles go down
		if out.length() < 0.45:
			out += (other - blade * other.dot(blade)) * (0.45 - out.length()) * 2.0
	var want: Basis = _frame(blade, out) * _frame(h.along, h.out).transposed()
	# Half of the turn of a wrist is in the forearm
	var turn: Quaternion = (want * is_at.basis.transposed()).get_rotation_quaternion()
	var about: Vector3 = Vector3(turn.x, turn.y, turn.z)
	var roll: float = wrapf(2.0 * atan2(about.dot(goes), turn.w), -PI, PI)
	_turn(b, fore, Basis(goes, roll * 0.5) * elbow_at.basis)
	_turn(b, hand, want)


## Where a bone is now.
static func _now(b: Body, bone: int) -> Transform3D:
	var out: Transform3D = Transform3D.IDENTITY
	while bone >= 0:
		out = Transform3D(Basis(b.turns[bone]).scaled_local(b.sizes[bone]), b.places[bone]) * out
		bone = b.up[bone]
	return out


static func _frame(a: Vector3, b: Vector3) -> Basis:
	a = a.normalized()
	b = (b - a * b.dot(a)).normalized()
	return Basis(a, b, a.cross(b))


## Two bones and where the end of the second has to be. They keep the roll they have in the drawn stance, against the plane they bend in.
static func _limb(b: Body, upper: String, lower: String, end: String, goal: Vector3, pole: Vector3) -> void:
	var from: Vector3 = _now(b, b.at[upper]).origin
	var was: Array[Transform3D] = [b.like[upper], b.like[lower], b.like[end]]
	var one: float = was[0].origin.distance_to(was[1].origin)
	var two: float = was[1].origin.distance_to(was[2].origin)
	var to: Vector3 = goal - from
	var far: float = clampf(to.length(), absf(one - two) + 0.02, (one + two) * 0.985)
	var way: Vector3 = to.normalized()
	var bend: Vector3 = (pole - way * pole.dot(way)).normalized()
	var along: float = (one * one - two * two + far * far) / (2.0 * far)
	var mid: Vector3 = from + way * along + bend * sqrt(maxf(0.0, one * one - along * along))
	var last: Vector3 = from + way * far
	var d0: Vector3 = was[1].origin - was[0].origin
	var d1: Vector3 = was[2].origin - was[1].origin
	var old: Vector3 = d0.cross(d1)                         # the axis they bend round
	var new: Vector3 = (mid - from).cross(last - mid)
	_turn(b, upper, _frame(mid - from, new) * _frame(d0, old).transposed() * was[0].basis)
	_turn(b, lower, _frame(last - mid, new) * _frame(d1, old).transposed() * was[1].basis)
	var hangs: Basis = was[1].basis.transposed() * was[2].basis
	_turn(b, end, _now(b, b.at[lower]).basis * hangs)


static func _turn(b: Body, bone: String, to: Basis) -> void:
	var i: int = b.at[bone]
	b.turns[i] = ((_now(b, b.up[i]).basis.inverse() if b.up[i] >= 0 else Basis.IDENTITY) * to).get_rotation_quaternion()


static func _put(b: Body, bone: String, to: Transform3D) -> void:
	var i: int = b.at[bone]
	var local: Transform3D = (_now(b, b.up[i]) if b.up[i] >= 0 else Transform3D.IDENTITY).affine_inverse() * to
	b.turns[i] = local.basis.get_rotation_quaternion()
	b.places[i] = local.origin
