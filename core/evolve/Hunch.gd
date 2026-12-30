class_name Hunch extends RefCounted
## A very small network that looks at the whole fight twice a second and leans the squad a little: earlier back, closer together,
## after the wounded. It only moves the numbers of Ways, inside their ends, and how much somebody listens is up to who they are.
## The weights are data (data/hunch.json), found offline by tools/dev/train_hunch.py. No weights: nobody has a hunch, and nothing changes.
## Written so that every device rounds alike as far as it can: no exp, no tanh, no chance, no clock.

const OUT: Array[String] = ["care", "guard", "chase", "finish", "together", "flank", "distance"]
const IN: int = 12
const HIDDEN: int = 5
const SIZE: int = (IN + 1) * HIDDEN + (HIDDEN + 1) * 7

static var trial: PackedFloat32Array = []        # for training only


static func weights() -> PackedFloat32Array:
	if not trial.is_empty():
		return trial
	if _own.is_empty() and not _looked:
		_looked = true
		var file: Dictionary = Tables.table("hunch")
		if bool(file.get("on", false)) and (file["weights"] as Array).size() == SIZE:
			_own = PackedFloat32Array(file["weights"])
	return _own if Habits.on() else PackedFloat32Array()


static var _own: PackedFloat32Array = []
static var _looked: bool = false


## What there is to see, each about -1 to 1.
static func see(sim: CombatSimulator, ours: Array[CombatUnit], theirs: Array[CombatUnit], edge: float) -> PackedFloat32Array:
	var health: float = 0.0
	var worst: float = 1.0
	var wind: float = 0.0
	var spread: float = 0.0
	var mid: Vector2 = Vector2.ZERO
	for u: CombatUnit in ours:
		health += u.ratio()
		worst = minf(worst, u.ratio())
		wind += u.wind
		mid += u.pos
	mid /= ours.size()
	for u: CombatUnit in ours:
		spread += u.pos.distance_to(mid)
	var shots: float = 0.0
	var brutes: float = 0.0
	var boss: float = 0.0
	var theirs_left: float = 0.0
	var near: float = INF
	for m: CombatUnit in theirs:
		match Ways.sort_of(m):
			Ways.SHOTS: shots += 1.0
			Ways.BRUTES: brutes += 1.0
			Ways.BOSS: boss = 1.0
		theirs_left += m.ratio()
		near = minf(near, m.pos.distance_to(mid))
	var n: float = ours.size()
	var k: float = theirs.size()
	return PackedFloat32Array([_soft(edge - 1.0), n / 5.0, 2.0 * health / n - 1.0, 2.0 * worst - 1.0, 2.0 * wind / n / 100.0 - 1.0, _soft(spread / n - 2.5),
		_soft(k / 4.0 - 1.0), 2.0 * shots / k - 1.0, 2.0 * brutes / k - 1.0, boss, 2.0 * theirs_left / k - 1.0, _soft(near / 4.0 - 1.0)])


static func lean(w: PackedFloat32Array, x: PackedFloat32Array) -> PackedFloat32Array:
	var mid: PackedFloat32Array = []
	var at: int = 0
	for i: int in HIDDEN:
		var v: float = w[at + IN]
		for j: int in IN:
			v += w[at + j] * x[j]
		at += IN + 1
		mid.append(_soft(v))
	var out: PackedFloat32Array = []
	for i: int in OUT.size():
		var v: float = w[at + HIDDEN]
		for j: int in HIDDEN:
			v += w[at + j] * mid[j]
		at += HIDDEN + 1
		out.append(snappedf(_soft(v), 0.01))
	return out


static func _soft(v: float) -> float:
	return v / (1.0 + absf(v))


## Called when the squad looks at the whole fight. What each of them goes by until the next look: CombatUnit.sway["now"].
static func feel(sim: CombatSimulator, ours: Array[CombatUnit], theirs: Array[CombatUnit], edge: float) -> void:
	var w: PackedFloat32Array = weights()
	if w.is_empty():
		return
	var to: PackedFloat32Array = lean(w, see(sim, ours, theirs, edge))
	for u: CombatUnit in ours:
		var heed: float = heeds(u.hero)
		var own: Dictionary = u.sway.get("ways", {})
		var now: Dictionary = {}
		for sort: String in Ways.SORTS:
			var mine: Dictionary = (own.get(sort, {}) as Dictionary).duplicate()
			for i: int in OUT.size():
				mine[OUT[i]] = Ways.clamped(OUT[i], float(mine.get(OUT[i], 0.0)) + to[i] * heed)
			now[sort] = mine
		u.sway["now"] = now


## How much somebody goes along with it.
static func heeds(h: HeroData) -> float:
	if h.has_trait("Reckless"):
		return 0.3
	if h.has_trait("Lone Wolf") or h.has_trait("Proud"):
		return 0.6
	return 1.0
