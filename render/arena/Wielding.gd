class_name Wielding extends RefCounted
## How everybody in a fight carries what they fight with: the stance of their weapon and their road, out with it when somebody comes and away
## again when it is over, what a heavy head does to whoever misses, how a crossbow is loaded, and how it ends between two when nobody else is
## near. Nothing of it is in the fight: whoever the rules send somewhere else drops it at once.

const SEES: float = 9.0                # how near somebody has to be before steel comes out
const DRAWS: float = 7.0 / 12.0
const GRIPS: float = 3.0 / 12.0        # when the hand closes on it
const MISSED: float = 0.9
const ENDS: float = 1.15
const ENDS_AT: float = 7.6 / 12.0      # when the last blow lands
const FALLS_TO: float = 0.2            # when in that fall somebody is on their knees
const ALONE: float = 6.5               # nobody else of theirs so near
const ROOM: float = 1.7                # and none of ours
const CLOSE: float = 2.9
const FOES: Dictionary = {"greatsword": "st_great", "axe": "st_reaper", "club": "st_anvil", "hammer": "st_breaker", "knife": "st_shadow", "cleaver": "st_hip"}
const FLIES: Array[String] = ["banner", "standard"]
const ENDINGS: Dictionary = {"sword": "end_sword", "spear": "end_spear", "banner": "end_spear", "dagger": "end_knife", "axe": "end_axe", "hammer": "end_axe", "twin": "end_twin", "fists": "end_fists", "bulwark": "end_shield",
	"bow": "end_far", "crossbow": "end_far", "staff": "end_far", "wand": "end_far", "satchel": "end_far"}
const RESTS: Dictionary = {"sword": "rest_tip", "dagger": "rest_loose", "axe": "rest_shoulder", "hammer": "rest_shoulder", "twin": "rest_cross", "fists": "rest_loose", "bulwark": "rest_loose", "staff": "rest_lean", "crossbow": "rest_loose", "wand": "rest_loose"}

var view: ArenaView
var _ways: Dictionary = {}             # uid -> [what they held when it was looked up, stance, whether the blade points back, rest, blows their people do another way]
var _put: Dictionary = {}              # uid -> how far the weapon is out: 0 stowed, DRAWS in the hand
var _missed: Dictionary = {}           # uid -> seconds since
var _last: Dictionary = {}             # uid -> [who was beaten, seconds since, where they stood]
var _knelt: Dictionary = {}            # who was beaten -> by whom
var _late: Dictionary = {}             # who was beaten -> seconds their fall came later than the rules have it


func _init(of: ArenaView) -> void:
	view = of


static func held(u: CombatUnit) -> String:
	return CombatSimulator.hand_kind(u) if u.hero != null else ""


func _way(u: CombatUnit, main: String) -> Array:
	var key: String = main + u.scavenged + (str(u.hero.roads.get(u.hero.weapon["kind"], "")) if u.hero != null else "")
	if _ways.has(u.uid) and _ways[u.uid][0] == key:
		return _ways[u.uid]
	var out: Array = [key, "", false, "", {}]
	if u.hero == null:
		out[1] = FOES.get(main, "")
	elif u.scavenged == "" and main != "stub":
		var kind: String = held(u)
		var way: Dictionary = Strings.way(u.hero, kind, u.hero.visual)
		out[1] = way.get("stance", "")
		out[2] = bool(way.get("back", false))
		out[3] = "rest_shoulder" if main == "greatsword" else RESTS.get(kind, "")
		if Strings.raw(u.hero) and kind != "bow" and kind != "crossbow":
			out[1] = "st_raw_pole" if kind in ["spear", "banner", "staff"] else "st_raw_low" if kind in ["fists", "satchel", "wand"] else "st_raw"
			out[2] = false
		elif GameState.session != null:            # what nobody taught has no people in it
			var school: Dictionary = Peoples.school(Peoples.raised(GameState.session.root, GameState.session.one_world, u.hero), kind, u.hero.visual)
			out[1] = (school.get("stance", {}) as Dictionary).get(out[1], out[1])
			out[4] = school.get("blows", {})
	_ways[u.uid] = out
	return out


## The same blow the way their people do it. See data/fighting.json.
func drawn(u: CombatUnit, layers: Array[String]) -> String:
	return (_way(u, Blows.held(layers))[4] as Dictionary).get(u.blow, u.blow) if u.hero != null else u.blow


## Somebody's weapon can be on its way out or back in. Answers 0 to DRAWS, or DRAWS for whoever never puts theirs away.
func _out(u: CombatUnit, main: String, delta: float) -> float:
	if u.hero == null or u.scavenged != "" or Stances.carried(main) == "" or u.dead:
		return DRAWS
	if not _put.has(u.uid):                     # somebody who is looked at in the middle of it has it out already
		_put[u.uid] = 0.0 if view.sim.time < 1.0 and not NightWatch.quiet(view.sim) else DRAWS
	var wants: bool = u.active() and view.sim.outcome == ""
	if wants and float(_put[u.uid]) == 0.0:
		var foe: CombatUnit = view._closest_foe(u)
		wants = foe != null and not foe.hidden and foe.pos.distance_to(u.pos) < SEES or not u.state in ["idle", "walk"]
	if u.windup >= 0.0 or u.state in ["block", "hit"]:
		_put[u.uid] = DRAWS                      # no time for it
	_put[u.uid] = move_toward(float(_put[u.uid]), DRAWS if wants else 0.0, delta)
	return _put[u.uid]


## Changes what somebody is shown doing. act and t as the fight has them; answers the two it should be.
func show(u: CombatUnit, layers: Array[String], act: String, t: float, opts: Dictionary, delta: float) -> Array:
	if not Motion.on or u.boss:
		return [act, t]
	var main: String = Blows.held(layers)
	var way: Array = _way(u, main)
	var out: float = _out(u, main, delta)
	if way[1] != "" and not opts.has("guard"):      # a shield that goes to a blow goes there from behind a guard
		opts["stance"] = way[1]
	if way[2]:
		opts["wields"] = "back"
	elif way[1] == "st_near":
		opts["wields"] = "teeth"
	if out < GRIPS:
		opts["wields"] = "stow"
	if u.dead:
		return _falls(u, act, t, delta)
	if act == "walk" or act == "limp_walk":
		var foe: CombatUnit = view._closest_foe(u) if u.hero != null else null
		if foe != null and view.sim.outcome == "" and foe.pos.distance_to(u.pos) < SEES and (main == "bow" or layers.any(func(l: String) -> bool: return l.begins_with("off_") and not l.begins_with("off_s") and not l.begins_with("off_w"))):
			opts["behind"] = true
	if main in FLIES:                            # a flag is never let down, whatever its bearer is doing
		opts["behind"] = true
		opts["flies"] = true
		if act == "idle":
			act = "ready"
	if _last.has(u.uid):
		var l: Array = _last[u.uid]
		l[1] = float(l[1]) + delta
		if float(l[1]) >= ENDS or not act in ["ready", "idle"] and float(l[1]) > 0.35 and act != u.swing or u.windup >= 0.0 or not u.active() or u.pos.distance_to(l[2]) > 0.7:
			_last.erase(u.uid)
		elif float(l[1]) > 0.0:
			return [l[3], l[1]]
	if _missed.has(u.uid):
		_missed[u.uid] = float(_missed[u.uid]) + delta
		if float(_missed[u.uid]) >= MISSED or u.windup >= 0.0 or not act in ["ready", "idle", u.swing]:
			_missed.erase(u.uid)
		else:
			opts.erase("lurch")
			return ["axe_missed", _missed[u.uid]]
	if act == "idle" or act == "ready":
		if out > 0.0 and out < DRAWS:
			return ["draw_back" if Stances.carried(main) == "back" else "draw_hip", out]
		if out == 0.0:
			opts["stance"] = "rest_loose"
			return ["idle", t]
		if act == "idle" and way[3] != "":
			opts["stance"] = way[3]
		if u.hero != null and act == "ready" and main == "crossbow" and u.cooldown > 0.15 and u.interval - u.cooldown > 0.4:
			return ["load_cross", clampf((u.interval * u.tempo - u.cooldown - 0.4) / maxf(0.5, u.interval * u.tempo - 0.55), 0.0, 1.0) * 0.999]
	return [act, t]


## A heavy head goes on by itself when it hits nothing.
func missed(u: CombatUnit) -> void:
	if u.hero != null and held(u) in ["axe", "hammer"] and not Strings.raw(u.hero):
		_missed[u.uid] = 0.0


## u was beaten by somebody. When the two are by themselves it does not end with the blow that did it.
func beaten(u: CombatUnit, by: CombatUnit) -> void:
	if not Motion.on or by == null or by.hero == null or not by.active() or u.boss or u.team == by.team or by.pos.distance_to(u.pos) > CLOSE + u.radius or by.style != "melee" or not u.style in ["melee", "ranged", "magic"]:
		return
	if by.scavenged != "" or by.special_cd.has("bare") or by.hero.weapon_broken() or not LiveFigures.can("death_knees", view._wears(u)):
		return
	for o: CombatUnit in view.sim.units:
		if o == u or o == by or not o.active():
			continue
		if o.team == u.team and not o.hidden and o.pos.distance_to(by.pos) < ALONE or o.team == by.team and (o.pos.distance_to(by.pos) < ROOM or o.pos.distance_to(u.pos) < ROOM):
			return
	_last[by.uid] = [u.uid, -0.12, by.pos, "end_great" if Blows.held(view._wears(by)) == "greatsword" else ENDINGS.get(held(by), "end_sword")]
	_knelt[u.uid] = by.uid


## On their knees until the last blow comes, or until it is clear that it will not.
func _falls(u: CombatUnit, act: String, t: float, delta: float) -> Array:
	if not _knelt.has(u.uid):
		return [act, maxf(0.0, t - float(_late.get(u.uid, 0.0)))]
	var l: Array = _last.get(_knelt[u.uid], [])
	if l.is_empty() or int(l[0]) != u.uid or float(l[1]) >= ENDS_AT:
		_knelt.erase(u.uid)
		_late[u.uid] = t
		if not l.is_empty():
			view.ends(u)
		return [act, 0.0]
	return ["death_knees", minf(t, FALLS_TO)]


func late(uid: int) -> float:
	return float(_late.get(uid, 99.0 if _knelt.has(uid) else 0.0))
