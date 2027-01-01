class_name InterferenceController extends RefCounted
## Command Energy and the orders it buys. Costs come straight from the design document, except the way home: that has a
## charge of its own, see can_retreat().

const MAX_CE: float = 100.0
const REGEN: float = 2.4              # per second of real time, paused during slow-mo
const ARROW_COST: float = 25.0
const OFFICER: float = 3.0               # what a five star leader takes off an arrow
const OFFICER_STAR: int = 5
const FLARE_COST: float = 40.0
const FLARE_COOLDOWN: float = 15.0
const FLARE_RADIUS: float = 4.0
const FLARE_TIME: float = 6.0
const PORTAL_TIME: float = 4.0
const SLOWMO_ACTIVATION: float = 5.0
const SLOWMO_DRAIN: float = 8.0
const SLOWMO_SCALE: float = 0.25
const RELAY_SHARE: float = 0.72       # of the price of an arrow, when the Self-Aware Anomaly passes it on
const RELAY_CALM: float = 18.0        # danger people overlook when the Anomaly gives the order unasked
const RELAY_COOLDOWN: float = 12.0    # between orders the Anomaly gives when there is no energy at all
## What each level of the Tactical Post above the first takes off.
const POST_ARROW: float = 1.5
const POST_FLARE: float = 1.0
const ARROW_REACH: float = 3.0        # heroes this close to the arrow's tail are the ones addressed

var ce: float = MAX_CE
var flare_cd: float = 0.0
var relay_cd: float = 0.0
var slowmo: bool = false
var reserve: float = 0.0             # while an arrow is aimed: the energy slow-mo may not touch, see start_aim()
var portal: Vector2
var portal_left: float = 0.0
var evac_called: bool = false
var tactics_level: int = 0            # of the Tactical Post, on the day the squad left


## 25, or as little as 19 with the best Tactical Post.
func arrow_price() -> float:
	return ARROW_COST - POST_ARROW * maxi(0, tactics_level - 1)


func flare_rest() -> float:
	return FLARE_COOLDOWN - POST_FLARE * maxi(0, tactics_level - 1)


## One way home a fight. It costs no Command Energy and no order touches it: only an open door has used it.
func can_retreat() -> bool:
	return not evac_called


## real_dt is unscaled time. Returns the factor to run the battlefield at.
func tick_real(real_dt: float) -> float:
	if slowmo:
		var left: float = ce - SLOWMO_DRAIN * real_dt
		if left <= reserve:
			ce = minf(ce, reserve)       # never below what the arrow itself needs
			stop_slowmo()
		else:
			ce = left
	else:
		ce = minf(MAX_CE, ce + REGEN * real_dt)
	return SLOWMO_SCALE if slowmo else 1.0


func start_slowmo() -> bool:
	if slowmo:
		return true
	if ce < SLOWMO_ACTIVATION + 1.0:
		return false
	ce -= SLOWMO_ACTIVATION
	slowmo = true
	return true


## Slow-mo for aiming an order that costs `price`: it ends by itself before it eats into that. False when
## there is not enough spare energy to slow anything down; the order can still be aimed at full speed.
func start_aim(price: float) -> bool:
	if not slowmo and ce - SLOWMO_ACTIVATION <= price:
		return false
	start_slowmo()
	reserve = price
	return true


func stop_slowmo() -> void:
	slowmo = false
	reserve = 0.0


func spend(cost: float) -> bool:
	if ce < cost:
		return false
	ce -= cost
	return true


func to_dict() -> Dictionary:
	return {"ce": ce, "flare_cd": flare_cd, "portal": portal, "portal_left": portal_left, "evac": evac_called, "relay_cd": relay_cd, "tactics_level": tactics_level}


func from_dict(d: Dictionary) -> void:
	ce = d["ce"]
	flare_cd = d["flare_cd"]
	portal = d["portal"]
	portal_left = d["portal_left"]
	evac_called = d["evac"]
	relay_cd = d.get("relay_cd", 0.0)
	tactics_level = d.get("tactics_level", 0)
