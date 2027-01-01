class_name Feelings extends RefCounted
## What shows in the faces of the squad during a fight, and where they look. Every face has a reason in the fight itself; nothing here
## changes it. ArenaView asks face() for each of them in every picture.

const SEES: float = 11.0            # metres within which a death is seen
const LOOKS: float = 1.8            # seconds somebody looks at the one who fell
const MOURNS: float = 25.0          # and how long it stays in the face
const PAIN: float = 0.45
const HEARS: float = 1.1            # an order of the Master: a look up
const BLOWS: Array[String] = ["attack", "weapon_swing", "stab", "chop", "back_cut", "low_cut", "pole_sweep", "pole_high"]
const AIMS: Array[String] = ["shoot", "shoot_cross", "cast", "block"]

var _pain: Dictionary = {}          # uid -> seconds left
var _fell: Dictionary = {}          # uid -> [where, seconds until they look, seconds of looking left, seconds of sorrow left, a friend]
var _order: float = 0.0
var _over: float = 0.0


func hurt(uid: int) -> void:
	_pain[uid] = PAIN


func ordered() -> void:
	_order = HEARS


## Somebody of the squad fell. living: [uid, where they are, whether they were close] for each of the others. Answers who calls the name, or -1.
func lost(at: Vector2, living: Array) -> int:
	var calls: int = -1
	var near: float = INF
	for l: Array in living:
		var far: float = (l[1] as Vector2).distance_to(at)
		if far > SEES and not l[2]:
			continue
		_fell[int(l[0])] = [at, 0.08 + far * 0.05, LOOKS * (1.5 if l[2] else 1.0), MOURNS * (2.0 if l[2] else 1.0), l[2]]          # it goes through them one after the other
		if l[2] and far < near:
			near = far
			calls = int(l[0])
	return calls


## Once for each picture, before the faces.
func pass_time(delta: float, over: bool) -> void:
	_order = maxf(0.0, _order - delta)
	_over = _over + delta if over else 0.0
	for uid: int in _pain.keys():
		_pain[uid] -= delta
		if _pain[uid] <= 0.0:
			_pain.erase(uid)
	for uid: int in _fell.keys():
		var f: Array = _fell[uid]
		if f[1] > 0.0:
			f[1] -= delta
			continue
		f[2] = maxf(0.0, f[2] - delta)
		f[3] -= delta
		if f[3] <= 0.0:
			_fell.erase(uid)


## Writes "mood", and "eyes" and "up" when there is something to look at, into opts. hp and wind: 0 to 1. dead: whether anybody was lost.
func face(uid: int, act: String, at: Vector2, hp: float, wind: float, panic: bool, won: bool, dead: bool, opts: Dictionary) -> void:
	var f: Array = _fell.get(uid, [])
	var looks: bool = not f.is_empty() and f[1] <= 0.0 and f[2] > 0.0
	if looks:
		_toward(opts, (f[0] as Vector2) - at)
		opts["up"] = -0.35 if (f[0] as Vector2).distance_to(at) < 3.0 else -0.12
	elif _order > 0.0 and not act in BLOWS and not panic:
		opts["eyes"] = 0.0                # the Master is where the picture is seen from
		opts["up"] = 0.55
	if panic:
		opts["mood"] = "shocked"
	elif _pain.has(uid) or act == "hit":
		opts["mood"] = "hurt"
	elif looks:
		opts["mood"] = "shocked" if f[2] > LOOKS * 0.5 else "sad"
	elif won and not dead:
		opts["mood"] = "glad" if hp > 0.5 else "tired"
		if _over > 0.5 + uid % 5 * 0.35 and _over < 3.2 + uid % 3 * 0.5:
			opts["eyes"] = 0.0
			opts["up"] = 0.5
	elif won:
		opts["mood"] = "sad"              # nobody cheers
		opts["up"] = -0.3
		if not f.is_empty():
			_toward(opts, (f[0] as Vector2) - at)
	elif act in BLOWS:
		opts["mood"] = "angry"
	elif act in AIMS:
		opts["mood"] = "grim"
	elif hp < 0.4:
		opts["mood"] = "worried"
	elif not f.is_empty() and f[1] <= 0.0:
		opts["mood"] = "sad" if f[4] else "grim"
	elif wind < 0.3:
		opts["mood"] = "tired"
	elif act in ["ready", "walk"]:
		opts["mood"] = "grim"


static func _toward(opts: Dictionary, way: Vector2) -> void:
	if way.length_squared() > 0.01:
		opts["eyes"] = atan2(way.x, way.y)
