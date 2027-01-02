class_name Silhouettes extends RefCounted
## Once in a while, when a fight in the dark comes down to its last few blows, whatever grows behind it has caught fire, and for some seconds
## one only sees black shapes before it. It burns nobody and decides nothing.

const SHARE: float = 0.3               # of the fights in which it could be
const STAYS: float = 7.0
const TO_DARK: float = 0.9             # seconds until the light has gone over
const LOW_SUN: float = 0.55            # so dim has the day to be
const FIRE: Color = Color("ff7a24")

var amount: float = 0.0
var left: float = -1.0                 # seconds to go, below 0: not begun
var _may: bool
var _was: Dictionary = {}              # light -> its energy
var _ambient: float = 0.0
var _age: float = 0.0


static func fits(sim: CombatSimulator, sun: float) -> bool:
	return sun < LOW_SUN and not Wild.wet(sim) and sim.bp.water <= 0.0 and sim.the_boss() == null and sim.twist.is_empty() \
		and absi(hash([sim.body_seed, "black before fire"])) % 1000 < int(SHARE * 1000.0)


func _init(sim: CombatSimulator, sun: float) -> void:
	_may = fits(sim, sun)


## Few of theirs are left and ours stand close to them.
static func moment(sim: CombatSimulator) -> bool:
	var theirs: Array[CombatUnit] = sim.in_it(1)
	if sim.outcome != "" or sim.time < 6.0 or theirs.is_empty() or theirs.size() > 2 or sim.in_it(0).size() < 2:
		return false
	return sim.in_it(0).any(func(u: CombatUnit) -> bool: return u.pos.distance_to(theirs[0].pos) < 2.2)


func draw(a: ArenaView, delta: float) -> void:
	if not _may:
		return
	if left < 0.0:
		if not moment(a.sim):
			return
		begin(a)
	left -= delta
	_age += delta
	amount = move_toward(amount, 1.0 if left > 0.0 else 0.0, delta / TO_DARK)
	for l: Light3D in _was:
		if is_instance_valid(l):
			l.light_energy = float(_was[l]) * lerpf(1.0, 0.03 if l.light_cull_mask == 2 else 0.22, amount)
	a.place.env.ambient_light_energy = _ambient * lerpf(1.0, 0.10, amount)
	if left <= 0.0 and amount <= 0.0:
		_may = false
		return
	_burn(a)


func begin(a: ArenaView) -> void:
	_may = true
	left = STAYS
	_ambient = a.place.env.ambient_light_energy
	for l: Node in a.get_children():
		if l is Light3D:
			_was[l] = (l as Light3D).light_energy


## A wall of it behind them, across the whole picture.
func _burn(a: ArenaView) -> void:
	var away: Vector3 = -a.camera.global_basis.z
	away.y = 0.0
	away = away.normalized()
	var side: Vector3 = a.camera.global_basis.x
	var at: Vector3 = a.camera.focus + away * 4.6
	at.y = 0.0
	var beat: float = 1.0 + 0.10 * sin(_age * 7.0) + 0.06 * sin(_age * 17.0)
	a.fx.hold(Fx.GLOW, at + away * 1.2 + Vector3(0, 1.6, 0), Vector2(26.0, 11.0) * beat, Color(FIRE, 0.75 * amount), 0.0)
	a.fx.hold(Fx.GLOW, at - away * 1.0 + Vector3(0, 0.07, 0), Vector2(22.0, 8.0), Color(FIRE, 0.34 * amount * beat), 0.0, 0.0, "flat")
	for i: int in 26:                       # two rows, the far one lower and redder, so close that they are one
		var far: bool = i % 2 == 0
		var x: float = (i - 12.5) * 0.66 + 0.5 * sin(i * 12.9)
		var high: float = (1.5 + 1.5 * absf(sin(i * 4.7)) * absf(sin(i * 1.9 + 1.0))) * amount * (1.0 + 0.16 * sin(_age * (6.0 + i % 4) + i * 2.1))
		a.fx.hold(Fx.FLAME, at + side * x + away * (1.1 if far else 0.3 * sin(i * 7.7)) + Vector3(0, high * 0.38, 0), Vector2(2.9 if far else 2.2, high), Color("e2400c") if far else Color("ff7a1c"), 0.0, 1.0, "up", 0.0, fmod(i * 0.37, 1.0))


## What is left of a colour.
func blackens(c: Color) -> Color:
	return c.lerp(Color(0.035, 0.03, 0.045), amount * 0.97)
