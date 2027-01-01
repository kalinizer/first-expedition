class_name Buzz extends RefCounted
## The phone in the hand. Four things are worth it: an order taken, a heavy blow on one of yours, a death, and somebody
## arriving. Nothing else. Switched off in Settings; a computer has nothing to shake and does nothing.

const MS: Dictionary = {"order": 20, "blow": 45, "arrival": 80, "death": 300}
const HEAVY: float = 0.2              # of full health in one blow is a heavy one, whatever struck it
const APART: int = 400                # ms. Blows closer than this to the last buzz are left out, or a melee hums

static var on: bool = true
static var felt: String = ""          # the last one, for whoever checks
static var _until: int = 0


static func feel(what: String) -> void:
	var now: int = Time.get_ticks_msec()
	if not on or what == "blow" and now < _until:
		return
	_until = maxi(_until, now + int(MS[what]) + APART)
	felt = what
	Input.vibrate_handheld(int(MS[what]))
