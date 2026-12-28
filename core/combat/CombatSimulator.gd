class_name CombatSimulator extends RefCounted
## The whole expedition on a flat plane, in fixed steps, with no scene and no node.
## The arena scene only draws what is in here. Same blueprint + squad + stream + orders = same fight.

const DT: float = 0.05
const MOVE_ORDER_TIME: float = 7.0
const HOLD_TIME: float = 1.6

var bp: FloorBlueprint
var difficulty: String = "Standard"
var rng: DeterministicStream
var ctl: InterferenceController = InterferenceController.new()
var bonds: SocialBondManager
var grief: float = 1.0

var units: Array[CombatUnit] = []
var shots: Array[Dictionary] = []        # arrows and firebolts in the air
var telegraphs: Array[Dictionary] = []   # boss attacks about to land
var drops: Array[Dictionary] = []        # weapons of the dead, on the ground
var time: float = 0.0
var ticks: int = 0
var next_uid: int = 0
var next_wave: int = 0
var quiet: float = 0.0                   # seconds since the last monster died
var reinforce_in: float = 0.0
var outcome: String = ""                 # "", "clear", "wipe", "evacuated"
var timeline: Array[Dictionary] = []     # what the debrief is built from
var events: Array[Dictionary] = []       # this tick's happenings for the view; cleared every tick
var plan: Dictionary = {}                # what the Master drew before the door opened
var mock: bool = false                   # a wargame in the Tactical Post, on copies
var mock_side: String = ""               # "heroes" or "monsters": whom the Master commands in it
var structures: Array[Dictionary] = []   # {id, kind, pos, hp, max_hp, radius}
var ground_weapons: Array[Dictionary] = []   # {kind, look, pos}
var boss_parts: Array[Dictionary] = []   # {id, name, hp, max_hp, broken, effect}
var bought: Array[String] = []           # Combat Shop items already used in this raid
var _told: int = 0                       # how many of them the last tick already announced


func setup(blueprint: FloorBlueprint, squad: Array[HeroData], leader_id: String, bond_manager: SocialBondManager,
		diff: String, stream: DeterministicStream, grief_factor: float, battle_plan: Dictionary = {}, side: String = "") -> void:
	bp = blueprint
	difficulty = diff
	rng = stream
	bonds = bond_manager
	grief = grief_factor
	plan = battle_plan.duplicate(true)
	mock = side != ""
	mock_side = side
	var front: int = 0
	var back: int = 0
	var start: Vector2 = bp.spawn_point()
	for h: HeroData in squad:
		var u: CombatUnit = CombatUnit.new()
		u.uid = next_uid
		next_uid += 1
		u.team = 0
		u.hero = h
		u.label = h.given_name()
		u.leader = h.hero_id == leader_id
		var w: Dictionary = h.weapon_row()
		u.style = w["style"]
		u.swing = w["anim"]
		u.reach = float(w["range"])
		if u.style == "melee":
			# Zigzag, not a straight file: seen from above and in front, a file hides everyone but the first
			u.pos = start + Vector2([1.9, 0.9, 0.9, 1.9, 1.9][front], [0.0, 1.6, -1.6, 3.0, -3.0][front])
			front += 1
		else:
			u.pos = start + Vector2(-0.8, [0.9, -0.9, 2.5, -2.5, 0.0][back])
			back += 1
		u.last_pos = u.pos
		_refresh(u)
		u.hp = u.max_hp
		units.append(u)
	_spawn_due_waves()


## Recomputed whenever something about the hero changes mid-fight.
func _refresh(u: CombatUnit) -> void:
	var h: HeroData = u.hero
	var w: Dictionary = h.weapon_row()
	var broken: bool = h.weapon_broken()
	u.max_hp = h.max_hp()
	u.power = (float(w["atk"]) * float(h.weapon["quality"]) + float(h.get(w["stat"]))) \
		* (1.0 + h.skill_level(w["skill"]) * 0.04) * (1.0 + h.effect("power")) * (0.45 if broken else 1.0)
	u.armor = h.star_rank * 1.2 + (1.5 if bool(w.get("shield", false)) else 0.0)
	u.interval = float(w["interval"]) / (1.0 + h.dexterity * 0.010)
	u.speed = (2.7 + h.dexterity * 0.02) * (1.0 + h.effect("speed"))
	u.crit = 0.04 + h.dexterity * 0.004 + h.effect("crit")
	u.dodge = 0.02 + h.dexterity * 0.004 + h.skill_level("combat_instinct") * 0.008 + h.effect("dodge") + (0.05 if h.has_trait("Cautious") else 0.0)
	u.block = 0.20 + h.skill_level("basic_shield") * 0.015 if bool(w.get("shield", false)) and not broken else 0.0


# ------------------------------------------------------------------ queries

func unit(uid: int) -> CombatUnit:
	for u: CombatUnit in units:
		if u.uid == uid:
			return u
	return null


func living(team: int) -> Array[CombatUnit]:
	var out: Array[CombatUnit] = []
	for u: CombatUnit in units:
		if u.team == team and u.active():
			out.append(u)
	return out


func the_boss() -> CombatUnit:
	for u: CombatUnit in units:
		if u.boss:
			return u
	return null


func _nearest(to: Vector2, list: Array[CombatUnit]) -> CombatUnit:
	var best: CombatUnit = null
	for u: CombatUnit in list:
		if best == null or u.pos.distance_squared_to(to) < best.pos.distance_squared_to(to):
			best = u
	return best


func _leader_calm() -> float:
	for u: CombatUnit in units:
		if u.leader and u.active():
			return float(u.hero.artisan_aptitudes.get("tactics", 0)) * 0.08 + (6.0 if u.hero.is_anomaly else 0.0)
	return 0.0


## 0 to 100: how bad it looks to walk to that spot.
func danger_at(p: Vector2) -> float:
	var d: float = 0.0
	for m: CombatUnit in living(1):
		var away: float = m.pos.distance_to(p)
		if away < 5.0:
			d += float(MonsterFactory.row(m.kind)["threat"]) * 9.0 * (1.0 - away / 10.0)
	for t: Dictionary in telegraphs:
		if _inside(t, p):
			d += 35.0
	return clampf(d, 0.0, 100.0)


# ------------------------------------------------------------------ orders

## Returns {ok, reason, obeyed: [uid], refused: {uid: tag}}.
func issue_tactical_arrow(from: Vector2, to: Vector2) -> Dictionary:
	if outcome != "" or ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if not ctl.spend(InterferenceController.ARROW_COST):
		return {"ok": false, "reason": "Not enough Command Energy"}
	var goal: Vector2 = to.clamp(Vector2(1, 1), bp.size - Vector2(1, 1))
	var called: Array[CombatUnit] = []
	for u: CombatUnit in living(0):
		if u.pos.distance_to(from) <= InterferenceController.ARROW_REACH:
			called.append(u)
	if called.is_empty():
		var n: CombatUnit = _nearest(from, living(0))
		if n != null:
			called.append(n)
	var out: Dictionary = {"ok": true, "reason": "", "obeyed": [], "refused": {}}
	var there: float = maxf(0.0, danger_at(goal) - _leader_calm())
	for u: CombatUnit in called:
		# Nobody argues about being sent somewhere safer than where they stand
		var danger: float = there if there > danger_at(u.pos) else there * 0.3
		var tag: String = Psyche.PANICKED if u.panic > 0.0 else Psyche.judge_order(
			u.hero, u.fear, danger, _ally_in_need(u, goal, false), _ally_in_need(u, goal, true))
		if tag == "":
			var spread: Vector2 = (u.pos - from).limit_length(1.6)
			u.order_pos = (goal + spread).clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
			u.order_left = MOVE_ORDER_TIME
			u.order_was_scary = u.fear > 40.0 and u.hero.composure < 50.0
			u.target = -1
			u.windup = -1.0
			u.dodge_left = 0.0
			out["obeyed"].append(u.uid)
		else:
			out["refused"][u.uid] = tag
			_refuse(u, tag)
	events.append({"t": "arrow", "from": from, "to": goal, "ok": not (out["obeyed"] as Array).is_empty()})
	return out


func _ally_in_need(u: CombatUnit, goal: Vector2, bonded_only: bool) -> bool:
	var partners: Array[String] = bonds.bonded_partners(u.hero.hero_id)
	for a: CombatUnit in living(0):
		if a == u or (bonded_only and not partners.has(a.hero.hero_id)):
			continue
		if a.ratio() < 0.4 and a.pos.distance_to(u.pos) < 5.0 and a.pos.distance_to(goal) > 3.5:
			return true
	return false


func _refuse(u: CombatUnit, tag: String) -> void:
	u.tag = tag
	u.tag_left = 2.6
	events.append({"t": "refuse", "uid": u.uid, "tag": tag})
	timeline.append({"at": time, "kind": "refusal", "hero": u.hero.hero_id, "name": u.label, "tag": tag})
	EventBus.order_refused.emit(u.hero, tag)


func rally_flare(at: Vector2) -> Dictionary:
	if outcome != "" or ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if ctl.flare_cd > 0.0:
		return {"ok": false, "reason": "Flare ready in %d s" % ceili(ctl.flare_cd)}
	if not ctl.spend(InterferenceController.FLARE_COST):
		return {"ok": false, "reason": "Not enough Command Energy"}
	ctl.flare_cd = InterferenceController.FLARE_COOLDOWN
	var freed: int = 0
	for u: CombatUnit in living(0):
		if u.pos.distance_to(at) <= InterferenceController.FLARE_RADIUS:
			freed += int(u.panic > 0.0)
			u.panic = 0.0
			u.flare = InterferenceController.FLARE_TIME
			u.hero.add_stress(-5.0)
	events.append({"t": "flare", "at": at})
	timeline.append({"at": time, "kind": "flare", "freed": freed})
	return {"ok": true, "reason": "", "freed": freed}


func emergency_evacuate() -> Dictionary:
	if outcome != "" or ctl.evac_called:
		return {"ok": false, "reason": "Too late for that"}
	if not ctl.spend(InterferenceController.EVAC_COST):
		return {"ok": false, "reason": "Not enough Command Energy"}
	var mid: Vector2 = Vector2.ZERO
	var squad: Array[CombatUnit] = living(0)
	for u: CombatUnit in squad:
		mid += u.pos / squad.size()
	# Behind the squad, on their own side of any wall, so nobody has to run through the enemy
	var room: int = bp.room_of(mid.x)
	var left_edge: float = 1.4 if room == 0 else float(bp.walls[room - 1]["x"]) + 1.4
	ctl.portal = Vector2(maxf(mid.x - 4.5, left_edge), clampf(mid.y, 1.5, bp.size.y - 1.5))
	ctl.portal_left = InterferenceController.PORTAL_TIME
	ctl.evac_called = true
	events.append({"t": "portal", "at": ctl.portal})
	timeline.append({"at": time, "kind": "evac"})
	return {"ok": true, "reason": ""}


# ------------------------------------------------------------------ the step

## One twentieth of a second of the player's time. During slow-mo the field moves a quarter as far.
func tick() -> void:
	# Orders arrive between ticks. Keep what they announced, or the view never hears of a flare.
	events.assign(events.slice(_told))
	_told = 0
	if outcome != "":
		return
	ticks += 1
	var dt: float = DT * ctl.tick_real(DT)
	time += dt
	ctl.flare_cd = maxf(0.0, ctl.flare_cd - dt)
	_spawn_due_waves()
	_reinforce(dt)
	_tick_telegraphs(dt)
	var calm: float = _leader_calm()
	for u: CombatUnit in units.duplicate():
		if not u.active():
			u.state_time += dt
			continue
		u.last_pos = u.pos
		_tick_timers(u, dt)
		if u.team == 0:
			_tick_mind(u, dt, calm)
			_think_hero(u, dt)
		else:
			_think_monster(u, dt)
	_tick_shots(dt)
	_push_apart()
	_tick_portal(dt)
	_check_end(dt)
	_told = events.size()


func _spawn_due_waves() -> void:
	while next_wave < bp.enemy_squad_definitions.size():
		var w: Dictionary = bp.enemy_squad_definitions[next_wave]
		if w["after_clear"]:
			if not living(1).is_empty() or quiet < 1.8:
				return
		else:
			var lead: float = 0.0
			for u: CombatUnit in living(0):
				lead = maxf(lead, u.pos.x)
			if lead < float(w["at_x"]):
				return
		for s: Dictionary in w["units"]:
			_spawn(s["kind"], s["at"])
		if w["ambush"]:
			events.append({"t": "ambush"})
			timeline.append({"at": time, "kind": "ambush"})
			for u: CombatUnit in living(0):
				u.hero.add_stress(5.0)
		next_wave += 1
		quiet = 0.0


func _spawn(kind: String, at: Vector2) -> CombatUnit:
	var m: CombatUnit = MonsterFactory.create(kind, next_uid, at, bp.floor_number, difficulty, bp)
	next_uid += 1
	units.append(m)
	events.append({"t": "spawn", "uid": m.uid})
	return m


## Past the time limit the portals open and do not close again.
func _reinforce(dt: float) -> void:
	if time < bp.time_limit_sec or (next_wave >= bp.enemy_squad_definitions.size() and living(1).is_empty()):
		return                           # nobody walks into a fight that is already won
	reinforce_in -= dt
	if reinforce_in <= 0.0:
		reinforce_in = 8.0
		events.append({"t": "overrun"})
		for i: int in 2 + int((time - bp.time_limit_sec) / 24.0):
			_spawn("goblin", Vector2(bp.size.x - 1.5, rng.range_f(2.0, bp.size.y - 2.0)))


func _tick_timers(u: CombatUnit, dt: float) -> void:
	u.cooldown = maxf(0.0, u.cooldown - dt)
	u.stagger = maxf(0.0, u.stagger - dt)
	u.flare = maxf(0.0, u.flare - dt)
	u.order_left = maxf(0.0, u.order_left - dt)
	u.dodge_left = maxf(0.0, u.dodge_left - dt)
	u.tag_left = maxf(0.0, u.tag_left - dt)
	u.state_time += dt
	if u.tag_left <= 0.0:
		u.tag = ""
	for k: String in u.special_cd:
		u.special_cd[k] = maxf(0.0, float(u.special_cd[k]) - dt)


func _tick_mind(u: CombatUnit, dt: float, calm: float) -> void:
	var h: HeroData = u.hero
	var menace: float = -calm
	var boss: CombatUnit = the_boss()
	if boss != null and boss.active():
		menace += 12.0 if boss.pos.distance_to(u.pos) < 6.0 else 6.0
	menace += float(u.special_cd.get("dread", 0.0)) * 3.4
	if u.flare > 0.0:
		menace -= 28.0
	for a: CombatUnit in living(0):
		if a != u and a.hero.effect("steady_aura") > 0.0 and a.pos.distance_to(u.pos) < 5.0:
			menace -= a.hero.effect("steady_aura")
	u.fear = Psyche.fear(h, u.ratio(), u.deaths_seen, menace)
	if u.panic > 0.0:
		u.panic = maxf(0.0, u.panic - dt)
		u.tag = Psyche.PANICKED
		u.tag_left = 0.2
		return
	if float(u.special_cd.get("nerve", 0.0)) > 0.0:
		return
	u.special_cd["nerve"] = 1.0
	if u.fear > 45.0:
		_practise(u, "focus", 3)      # holding while afraid is how composure is trained
	if u.fear > 64.0 and rng.chance((u.fear - 58.0) / 140.0):
		u.panic = rng.range_f(2.4, 4.2)
		u.flees = h.has_trait("Timid") or rng.chance(0.4)
		u.windup = -1.0
		u.order_left = 0.0
		events.append({"t": "panic", "uid": u.uid})
		timeline.append({"at": time, "kind": "panic", "hero": h.hero_id, "name": u.label})


func _think_hero(u: CombatUnit, dt: float) -> void:
	if u.panic > 0.0:
		var threat: CombatUnit = _nearest(u.pos, living(1))
		if u.flees and threat != null:
			_walk(u, u.pos + (u.pos - threat.pos).normalized() * 3.0, dt, 1.1)
		else:
			u.set_state("hit")
		return
	if ctl.portal_left > 0.0:
		u.windup = -1.0
		_walk(u, ctl.portal, dt, 1.35)
		return
	if u.stagger > 0.0:
		u.set_state("hit")
		return
	if u.windup >= 0.0:
		u.windup -= dt
		if u.windup < 0.0:
			_land(u)
		return
	if u.dodge_left > 0.0 and u.pos.distance_to(u.dodge_plan) > 0.3:
		_walk(u, u.dodge_plan, dt, 1.25)
		return
	if u.order_left > 0.0:
		if u.pos.distance_to(u.order_pos) > 0.7:
			_walk(u, u.order_pos, dt, 1.15)
			return
		if u.order_left > HOLD_TIME and _nearest(u.order_pos, living(1)) != null and _nearest(u.order_pos, living(1)).pos.distance_to(u.order_pos) > 4.5:
			u.order_left = HOLD_TIME     # arrived and nothing to fight here: wait a moment, then use their own judgement
		if u.order_was_scary:
			u.order_was_scary = false
			u.hero.add_stress(8.0)       # obeyed while afraid: the bill comes afterwards
	var foes: Array[CombatUnit] = living(1)
	if foes.is_empty():
		_advance(u, dt)
		return
	var t: CombatUnit = _choose_for_hero(u, foes)
	u.target = t.uid
	var gap: float = u.pos.distance_to(t.pos) - t.radius
	# Step back from a blade, but only while there is time to: otherwise a chase never ends
	if u.style != "melee" and gap < 2.4 and u.cooldown > u.interval * 0.55:
		_walk(u, u.pos + (u.pos - t.pos).normalized() * 2.0, dt, 0.9)
		return
	if gap <= u.reach and bp.room_of(u.pos.x) == bp.room_of(t.pos.x) or (u.style != "melee" and gap <= u.reach):
		_face(u, t.pos)
		if u.cooldown <= 0.0:
			_swing(u)
		else:
			u.set_state("idle" if u.state_time > 0.45 or not u.state in ["attack", "weapon_swing", "block", "hit"] else u.state)
		return
	if u.order_left > 0.0 and t.pos.distance_to(u.order_pos) > 4.5:
		u.set_state("idle")              # told to hold here, so hold
		return
	_walk(u, t.pos, dt, 1.0)


func _choose_for_hero(u: CombatUnit, foes: Array[CombatUnit]) -> CombatUnit:
	var best: CombatUnit = foes[0]
	var top: float = INF
	var partners: Array[String] = bonds.bonded_partners(u.hero.hero_id)
	for m: CombatUnit in foes:
		var s: float = u.pos.distance_to(m.pos)
		if bp.room_of(u.pos.x) != bp.room_of(m.pos.x):
			s += 5.0
		if m.uid == u.target:
			s -= 1.6
		if u.style != "melee" and m.style != "melee":
			s -= 2.5
		if u.hero.has_trait("Reckless") and m.boss:
			s -= 3.0
		var victim: CombatUnit = unit(m.target)
		if victim != null and victim.team == 0 and victim != u:
			if partners.has(victim.hero.hero_id):
				s -= 2.5
			elif u.hero.has_trait("Protective") and victim.ratio() < 0.5:
				s -= 2.0
		if u.order_left > 0.0:
			s += m.pos.distance_to(u.order_pos) * 1.5
		if s < top:
			top = s
			best = m
	return best


func _advance(u: CombatUnit, dt: float) -> void:
	var last: bool = next_wave >= bp.enemy_squad_definitions.size()
	var slot: float = (u.uid - 2) * 1.5
	var goal: Vector2 = bp.objective_point() + Vector2((0.6 if u.uid % 2 == 0 else -0.6) + (0.0 if u.style == "melee" else -2.4), slot)
	# Do not leave the slow ones behind
	var rear: float = INF
	for a: CombatUnit in living(0):
		rear = minf(rear, a.pos.x)
	if last or u.pos.x > rear + 4.5 or u.pos.distance_to(goal) < 0.6:
		u.set_state("idle")
		return
	_walk(u, goal, dt, 1.0)


func _think_monster(u: CombatUnit, dt: float) -> void:
	if u.stagger > 0.0:
		u.set_state("hit")
		return
	for t: Dictionary in telegraphs:
		if t["uid"] == u.uid:
			return                       # committed to the big swing
	if u.windup >= 0.0:
		u.windup -= dt
		if u.windup < 0.0:
			_land(u)
		return
	var foes: Array[CombatUnit] = living(0)
	if foes.is_empty():
		u.set_state("idle")
		return
	if u.boss and _boss_special(u, foes):
		return
	if u.kind == "shaman" and float(u.special_cd.get("mend", 0.0)) <= 0.0:
		for a: CombatUnit in living(1):
			if a != u and a.ratio() < 0.6 and a.pos.distance_to(u.pos) < 7.0:
				u.special_cd["mend"] = 6.0
				a.hp = minf(a.max_hp, a.hp + float(MonsterFactory.row("shaman")["heals"]))
				u.set_state("weapon_swing", true)
				u.cooldown = 1.2
				events.append({"t": "heal", "uid": a.uid, "from": u.uid})
				return
	var best: CombatUnit = null
	var top: float = INF
	for h: CombatUnit in foes:
		var s: float = u.pos.distance_to(h.pos) - (1.4 if h.uid == u.target else 0.0) - (1.6 if h.block > 0.0 else 0.0)
		if bp.room_of(u.pos.x) != bp.room_of(h.pos.x):
			s += 4.0
		if u.style == "ranged":
			s += h.armor * 0.5
		if s < top:
			top = s
			best = h
	u.target = best.uid
	var gap: float = u.pos.distance_to(best.pos) - best.radius
	if gap <= u.reach and (u.style != "melee" or bp.room_of(u.pos.x) == bp.room_of(best.pos.x)):
		_face(u, best.pos)
		if u.cooldown <= 0.0:
			_swing(u)
		elif u.state_time > 0.45 or not u.state in ["attack", "weapon_swing", "hit"]:
			u.set_state("idle")
		return
	if u.style != "melee" and bp.room_of(u.pos.x) != bp.room_of(best.pos.x):
		u.set_state("idle")              # archers keep behind their wall until someone comes through it
		return
	_walk(u, best.pos, dt, 1.0)


func _boss_special(u: CombatUnit, foes: Array[CombatUnit]) -> bool:
	var m: Dictionary = MonsterFactory.row(u.kind)
	if not u.enraged and u.ratio() <= float(m["phase2_at"]):
		u.enraged = true
		u.power *= float(m["phase2_power"])
		u.speed *= float(m["phase2_speed"])
		u.special_cd["roar"] = 0.0
		events.append({"t": "phase", "uid": u.uid})
		timeline.append({"at": time, "kind": "phase", "name": u.label})
		for i: int in (m["adds"] as Array).size():
			_spawn(m["adds"][i], Vector2(bp.size.x - 1.5, 3.0 + i * (bp.size.y - 6.0) / 2.0))
	if time < 5.0 or u.cooldown > 0.0:
		return false
	var near: CombatUnit = _nearest(u.pos, foes)
	var d: float = near.pos.distance_to(u.pos)
	if u.enraged and float(u.special_cd.get("roar", 0.0)) <= 0.0:
		u.special_cd["roar"] = float(m["roar"]["cooldown"])
		u.cooldown = 1.2
		u.set_state("block", true)
		events.append({"t": "roar", "uid": u.uid})
		timeline.append({"at": time, "kind": "roar", "name": u.label})
		for h: CombatUnit in foes:
			if h.pos.distance_to(u.pos) < float(m["roar"]["radius"]):
				h.hero.add_stress(float(m["roar"]["stress"]))
				h.special_cd["dread"] = float(m["roar"]["fear"]) / 3.4 * float(bp.boss_affix.get("fear", 1.0))
				h.special_cd["nerve"] = 0.0
		return true
	if d < 3.2 and float(u.special_cd.get("slam", 0.0)) <= 0.0:
		var s: Dictionary = m["slam"]
		u.special_cd["slam"] = float(s["cooldown"]) * (0.75 if u.enraged else 1.0)
		_face(u, near.pos)
		_telegraph({"uid": u.uid, "shape": "circle", "at": near.pos, "radius": s["radius"], "left": s["windup"],
			"total": s["windup"], "power": s["power"]}, foes)
		u.set_state("weapon_swing", true)
		return true
	if d > 4.0 and float(u.special_cd.get("charge", 0.0)) <= 0.0:
		var c: Dictionary = m["charge"]
		var prey: CombatUnit = foes[rng.range_i(0, foes.size() - 1)]
		u.special_cd["charge"] = float(c["cooldown"])
		_face(u, prey.pos)
		_telegraph({"uid": u.uid, "shape": "line", "at": u.pos, "dir": u.facing, "length": c["length"], "width": c["width"],
			"left": c["windup"], "total": c["windup"], "power": c["power"]}, foes)
		u.set_state("block", true)
		return true
	return false


func _inside(t: Dictionary, p: Vector2) -> bool:
	if t["shape"] == "circle":
		return p.distance_to(t["at"]) <= float(t["radius"]) + 0.3
	var rel: Vector2 = p - (t["at"] as Vector2)
	var along: float = rel.dot(t["dir"])
	return along > -0.5 and along < float(t["length"]) + 0.5 and absf(rel.cross(t["dir"])) < float(t["width"]) / 2.0 + 0.35


## Some heroes read the wind-up and step out by themselves. The rest need an arrow.
func _telegraph(t: Dictionary, foes: Array[CombatUnit]) -> void:
	telegraphs.append(t)
	events.append({"t": "telegraph"})
	for u: CombatUnit in foes:
		if not _inside(t, u.pos) or u.panic > 0.0:
			continue
		var p: float = 0.10 + u.hero.composure * 0.0030 + u.hero.skill_level("combat_instinct") * 0.03 - u.fear * 0.003
		if not rng.chance(p):
			continue
		var out: Vector2
		if t["shape"] == "circle":
			var dir: Vector2 = (u.pos - (t["at"] as Vector2)).normalized()
			out = (t["at"] as Vector2) + (dir if dir != Vector2.ZERO else Vector2.LEFT) * (float(t["radius"]) + 1.0)
		else:
			var side: Vector2 = (t["dir"] as Vector2).orthogonal()
			out = u.pos + side * (1.0 if (u.pos - (t["at"] as Vector2)).dot(side) >= 0.0 else -1.0) * (float(t["width"]) + 0.4)
		u.dodge_plan = out.clamp(Vector2(0.8, 0.8), bp.size - Vector2(0.8, 0.8))
		u.dodge_left = float(t["left"]) + 0.2
		u.windup = -1.0
		_practise(u, "combat_instinct", 5)


func _tick_telegraphs(dt: float) -> void:
	for t: Dictionary in telegraphs.duplicate():
		var u: CombatUnit = unit(t["uid"])
		t["left"] = float(t["left"]) - dt
		if not u.active() or u.stagger > 0.0:
			telegraphs.erase(t)
			continue
		if float(t["left"]) > 0.0:
			continue
		telegraphs.erase(t)
		for h: CombatUnit in living(0):
			if _inside(t, h.pos):
				_hurt(h, u.power * float(t["power"]), u, true)
				if h.active():
					h.stagger = 0.7
		if t["shape"] == "line":
			u.pos = ((t["at"] as Vector2) + (t["dir"] as Vector2) * float(t["length"])).clamp(Vector2(1, 1), bp.size - Vector2(1, 1))
			u.set_state("weapon_swing", true)
		u.cooldown = 1.1
		events.append({"t": "impact", "at": u.pos if t["shape"] == "line" else t["at"], "shape": t["shape"]})


# ------------------------------------------------------------------ hitting things

func _swing(u: CombatUnit) -> void:
	u.windup = u.interval * 0.26
	u.cooldown = u.interval
	u.set_state(u.swing, true)


func _land(u: CombatUnit) -> void:
	var t: CombatUnit = unit(u.target)
	if t == null or not t.active():
		return
	if u.style == "melee":
		if u.pos.distance_to(t.pos) - t.radius > u.reach + 0.7:
			return
		_strike(u, t, 1.0)
		if u.hero != null and u.hero.effect("cleave") > 0.0:
			for m: CombatUnit in living(1):
				if m != t and m.pos.distance_to(u.pos) < u.reach + m.radius and u.facing.dot(m.pos - u.pos) > 0.0:
					_strike(u, m, 0.7)
	else:
		var v: Vector2 = (t.pos - u.pos).normalized()
		shots.append({"from": u.uid, "to": t.uid, "at": u.pos + v * 0.5, "start": u.pos, "kind": "bolt" if u.style == "magic" else "arrow",
			"speed": 9.0 if u.style == "magic" else 14.0, "pierce": int(u.hero.effect("pierce_shots")) if u.hero != null else 0})
		events.append({"t": "shoot", "uid": u.uid, "kind": u.style})
	if u.hero != null:
		_wear(u, 0.22)


func _tick_shots(dt: float) -> void:
	for s: Dictionary in shots.duplicate():
		var from: CombatUnit = unit(s["from"])
		var t: CombatUnit = unit(s["to"])
		if not t.active():
			shots.erase(s)
			continue
		var v: Vector2 = t.pos - (s["at"] as Vector2)
		var step: float = float(s["speed"]) * dt
		if v.length() > step + 0.25:
			s["at"] = (s["at"] as Vector2) + v.normalized() * step
			continue
		shots.erase(s)
		if s["kind"] == "bolt" and from.team == 0:
			var r: float = 1.3 + from.hero.effect("burst_radius")
			events.append({"t": "burst", "at": t.pos, "radius": r})
			from.hero.add_feat("casts")
			for m: CombatUnit in living(1):
				if m.pos.distance_to(t.pos) <= r + m.radius:
					_strike(from, m, 1.0 if m == t else 0.6)
			continue
		if from.team == 0 and (s["start"] as Vector2).distance_to(t.pos) > 5.0:
			from.hero.add_feat("long_shots")
		_strike(from, t, 1.0)
		if from.kind == "shaman" and t.active():
			t.hero.add_stress(float(MonsterFactory.row("shaman")["fear"]))
		if int(s["pierce"]) > 0:
			for m: CombatUnit in living(1):
				if m != t and m.pos.distance_to(t.pos) < 3.0:
					var n: Dictionary = s.duplicate()
					n["to"] = m.uid
					n["pierce"] = 0
					shots.append(n)
					break


## u hits t. Works both ways round.
func _strike(u: CombatUnit, t: CombatUnit, factor: float) -> void:
	if u.team == 0:
		_refresh(u)
	var dmg: float = u.power * factor * rng.range_f(0.85, 1.15)
	if u.team == 1:
		_hurt(t, dmg, u, u.boss)
		return
	var h: HeroData = u.hero
	if u.ratio() < 0.5:
		dmg *= 1.0 + h.effect("low_hp_power")
	var crit: bool = rng.chance(u.crit)
	if crit:
		dmg *= 1.7
	var front: bool = t.facing.dot((u.pos - t.pos).normalized()) > 0.25
	if t.guard > 0.0 and front and u.style != "magic":
		t.guard -= dmg * 0.8
		dmg *= 0.25
		events.append({"t": "guard", "uid": t.uid})
		if t.guard <= 0.0:
			t.guard = 0.0
			t.armor = 0.0
			t.stagger = 2.6
			t.windup = -1.0
			events.append({"t": "guard_break", "uid": t.uid})
			timeline.append({"at": time, "kind": "guard", "hero": h.hero_id, "name": u.label})
	elif t.boss and h.weapon["kind"] == bp.boss_weak_point:
		dmg *= 1.35
	dmg = maxf(1.0, dmg - t.armor * (1.0 - h.effect("armor_pierce")))
	t.hp -= dmg
	u.damage_dealt += dmg
	events.append({"t": "hit", "uid": t.uid, "by": u.uid, "amount": roundi(dmg), "crit": crit})
	if not t.boss and t.windup < 0.0:
		t.set_state("hit", true)
	_practise(u, h.main_skill(), 4)
	if t.hp <= 0.0:
		_kill_monster(t, u)


func _kill_monster(t: CombatUnit, by: CombatUnit) -> void:
	t.dead = true
	t.set_state("death", true)
	by.hero.kills += 1
	by.hero.add_feat("kills")
	by.hero.add_stress(-1.5)
	events.append({"t": "die", "uid": t.uid})
	if by.hero.effect("kill_heal") > 0.0:
		by.hp = minf(by.max_hp, by.hp + by.max_hp * by.hero.effect("kill_heal"))
	if t.boss:
		by.hero.weapon["bosses"] = int(by.hero.weapon.get("bosses", 0)) + 1
		by.hero.weapon["history"] = "Killed %s" % t.label
		by.hero.weapon["quality"] = float(by.hero.weapon["quality"]) + 0.05
		timeline.append({"at": time, "kind": "boss_kill", "hero": by.hero.hero_id, "name": by.label, "target": t.label})
		# The rest have seen enough
		for m: CombatUnit in living(1):
			m.dead = true
			m.set_state("death", true)
			events.append({"t": "die", "uid": m.uid})
	elif living(1).is_empty() and next_wave >= bp.enemy_squad_definitions.size():
		timeline.append({"at": time, "kind": "last_kill", "hero": by.hero.hero_id, "name": by.label, "target": t.label})


func _hurt(t: CombatUnit, raw: float, by: CombatUnit, heavy: bool) -> void:
	var h: HeroData = t.hero
	if not heavy and t.panic <= 0.0 and rng.chance(t.dodge):
		events.append({"t": "dodge", "uid": t.uid})
		_practise(t, "combat_instinct", 5)
		return
	var dmg: float = maxf(1.0, raw - t.armor)
	var front: bool = t.facing.dot((by.pos - t.pos).normalized()) > 0.0
	if t.block > 0.0 and front and t.panic <= 0.0 and t.stagger <= 0.0 and rng.chance(t.block * (0.7 if heavy else 1.0)):
		dmg *= 0.3
		h.add_feat("blocks")
		_practise(t, "basic_shield", 7)
		_wear(t, 9.0 if by.boss else 0.8)
		if t.windup < 0.0:
			t.set_state("block", true)
		events.append({"t": "block", "uid": t.uid})
		if h.effect("counter_chance") > 0.0 and by.style == "melee" and rng.chance(h.effect("counter_chance")):
			_strike(t, by, 0.8)
	elif t.windup < 0.0:
		t.set_state("hit", true)
	dmg *= 1.0 + h.effect("damage_taken") - h.skill_level("pain_tolerance") * 0.015 + (0.12 if h.has_trait("Reckless") else 0.0)
	if t.flare > 0.0:
		dmg *= 0.7
	t.hp -= dmg
	events.append({"t": "hurt", "uid": t.uid, "amount": roundi(dmg)})
	h.add_stress(dmg / t.max_hp * 15.0)
	_practise(t, "pain_tolerance", 2)
	t.lowest = minf(t.lowest, maxf(t.ratio(), 0.0))
	_maybe_awaken(t)
	if t.hp <= 0.0:
		_kill_hero(t, by.label)


## Engravings answer once an expedition, at the edge.
func _maybe_awaken(t: CombatUnit) -> void:
	var h: HeroData = t.hero
	var rule: Dictionary = Tables.table("engravings")["awaken"]
	if t.awaken_rolled or h.engraving_awake or h.dormant_engraving == "" or t.ratio() > float(rule["hp_below"]) or h.stress < float(rule["stress_above"]):
		return
	t.awaken_rolled = true
	if not rng.chance(float(rule["chance"])):
		return
	h.engraving_awake = true
	_refresh(t)
	t.hp = maxf(t.hp, 0.0) + t.max_hp * float(rule["heal"])
	t.panic = 0.0
	var e: EngravingData = EngravingData.find(h.dormant_engraving)
	events.append({"t": "awaken", "uid": t.uid, "name": e.display_name})
	timeline.append({"at": time, "kind": "awaken", "hero": h.hero_id, "name": t.label, "what": e.display_name})
	EventBus.engraving_awakened.emit(h, e.display_name)


func _kill_hero(t: CombatUnit, killer: String) -> void:
	t.dead = true
	t.hp = 0.0
	t.set_state("death", true)
	events.append({"t": "hero_die", "uid": t.uid})
	timeline.append({"at": time, "kind": "death", "hero": t.hero.hero_id, "name": t.label, "killer": killer})
	drops.append({"hero": t.hero.hero_id, "at": t.pos, "taken": false})
	var partners: Array[String] = bonds.bonded_partners(t.hero.hero_id)
	for a: CombatUnit in living(0):
		a.deaths_seen += 1
		var close: bool = partners.has(a.hero.hero_id)
		a.hero.add_stress((26.0 if close else 9.0) * grief)
		a.hero.add_sanity((-8.0 if close else -3.0) * grief)


func _wear(u: CombatUnit, amount: float) -> void:
	var h: HeroData = u.hero
	if h.weapon_broken():
		return
	h.equipped_weapon_durability = maxf(0.0, h.equipped_weapon_durability - amount)
	if h.weapon_broken():
		h.add_stress(12.0)
		_refresh(u)
		events.append({"t": "shatter", "uid": u.uid})
		timeline.append({"at": time, "kind": "shatter", "hero": h.hero_id, "name": u.label, "what": h.weapon["name"]})


func _practise(u: CombatUnit, skill: String, points: int) -> void:
	var r: Dictionary = SkillFusionGraph.practise(u.hero, skill, points)
	if r["leveled"] != "":
		timeline.append({"at": time, "kind": "skill", "hero": u.hero.hero_id, "name": u.label,
			"what": SkillFusionGraph.skill_name(skill), "level": u.hero.skill_level(skill)})
	if r["fused"] != "":
		var n: String = SkillFusionGraph.skill_name(r["fused"])
		events.append({"t": "fusion", "uid": u.uid, "name": n})
		timeline.append({"at": time, "kind": "fusion", "hero": u.hero.hero_id, "name": u.label, "what": n})


# ------------------------------------------------------------------ moving

func _face(u: CombatUnit, p: Vector2) -> void:
	if p.distance_squared_to(u.pos) > 0.0001:
		u.facing = (p - u.pos).normalized()


func _walk(u: CombatUnit, goal: Vector2, dt: float, pace: float) -> void:
	var path: Array[Vector2] = bp.route(u.pos, goal)
	var next: Vector2 = path[0] if not path.is_empty() else goal
	if path.size() > 1:
		next.x += 0.8 * signf(next.x - u.pos.x if absf(next.x - u.pos.x) > 0.01 else goal.x - u.pos.x)
		if absf(u.pos.x - path[0].x) > 1.6:
			next = path[0]
	var step: float = u.speed * pace * dt
	for m: Vector3 in bp.mud:
		if u.pos.distance_to(Vector2(m.x, m.y)) < m.z and not u.boss:
			step *= 0.62
			break
	var v: Vector2 = next - u.pos
	if v.length() < 0.02:
		return
	_face(u, next)
	var before: Vector2 = u.pos
	u.pos += v.limit_length(step)
	_keep_inside(u, before)
	u.set_state("walk")


func _keep_inside(u: CombatUnit, before: Vector2) -> void:
	u.pos = u.pos.clamp(Vector2(u.radius, u.radius), bp.size - Vector2(u.radius, u.radius))
	for w: Dictionary in bp.walls:
		var x: float = w["x"]
		var open: bool = u.pos.y > float(w["gap_from"]) + 0.2 and u.pos.y < float(w["gap_to"]) - 0.2
		if not open and absf(u.pos.x - x) < 0.35 + u.radius * 0.5:
			u.pos.x = x + (0.36 + u.radius * 0.5) * (1.0 if before.x > x else -1.0)


func _push_apart() -> void:
	for i: int in units.size():
		var a: CombatUnit = units[i]
		if not a.active():
			continue
		for j: int in range(i + 1, units.size()):
			var b: CombatUnit = units[j]
			if not b.active():
				continue
			var v: Vector2 = b.pos - a.pos
			var need: float = (a.radius + b.radius) * (0.85 if a.team == b.team else 1.0)
			if a.team == b.team:
				v.y *= 0.62              # friends keep more room in depth, where sprites cover each other
			var d: float = v.length()
			if d >= need:
				continue
			var push: Vector2 = (v / d if d > 0.001 else Vector2(0, 1)) * (need - d) * 0.35
			var pa: Vector2 = a.pos
			var pb: Vector2 = b.pos
			a.pos -= push * (0.15 if a.boss else 1.0)
			b.pos += push * (0.15 if b.boss else 1.0)
			_keep_inside(a, pa)
			_keep_inside(b, pb)


# ------------------------------------------------------------------ endings

func _tick_portal(dt: float) -> void:
	if ctl.portal_left <= 0.0:
		return
	for u: CombatUnit in living(0):
		for d: Dictionary in drops:
			if not d["taken"] and u.pos.distance_to(d["at"]) < 2.2:
				d["taken"] = true
				events.append({"t": "pickup", "uid": u.uid})
		if u.pos.distance_to(ctl.portal) < 0.8:
			u.gone = true
			events.append({"t": "escape", "uid": u.uid})
	ctl.portal_left -= dt
	if ctl.portal_left <= 0.0 or living(0).is_empty():
		ctl.portal_left = 0.0
		for u: CombatUnit in living(0):
			_kill_hero(u, "the closing portal")
		outcome = "wipe"
		for u: CombatUnit in units:
			if u.gone:
				outcome = "evacuated"


func _check_end(dt: float) -> void:
	if outcome != "":
		return
	if living(0).is_empty():
		outcome = "wipe"
		return
	if living(1).is_empty():
		quiet += dt
		if next_wave >= bp.enemy_squad_definitions.size() and quiet > 1.6:
			outcome = "clear"
			for d: Dictionary in drops:
				d["taken"] = true
	else:
		quiet = 0.0


# ------------------------------------------------------------------ save

func to_dict() -> Dictionary:
	var list: Array[Dictionary] = []
	for u: CombatUnit in units:
		list.append(u.to_dict())
	return {
		"floor": bp.floor_number, "rng": rng.state, "ctl": ctl.to_dict(), "units": list, "shots": shots.duplicate(true),
		"telegraphs": telegraphs.duplicate(true), "drops": drops.duplicate(true), "time": time, "ticks": ticks, "next_uid": next_uid,
		"next_wave": next_wave, "quiet": quiet, "reinforce_in": reinforce_in, "outcome": outcome, "timeline": timeline.duplicate(true),
		"grief": grief, "patrol": bp.patrol, "plan": plan.duplicate(true), "mock": mock, "mock_side": mock_side,
		"structures": structures.duplicate(true), "ground_weapons": ground_weapons.duplicate(true), "boss_parts": boss_parts.duplicate(true),
		"bought": bought.duplicate(),
	}


static func from_dict(d: Dictionary, blueprint: FloorBlueprint, heroes: Dictionary, bond_manager: SocialBondManager, diff: String) -> CombatSimulator:
	var s: CombatSimulator = CombatSimulator.new()
	s.bp = blueprint
	s.difficulty = diff
	s.bonds = bond_manager
	s.rng = DeterministicStream.new(d["rng"])
	s.ctl.from_dict(d["ctl"])
	for row: Dictionary in d["units"]:
		s.units.append(CombatUnit.from_dict(row, heroes))
	s.shots.assign((d["shots"] as Array).duplicate(true))
	s.telegraphs.assign((d["telegraphs"] as Array).duplicate(true))
	s.drops.assign((d["drops"] as Array).duplicate(true))
	s.timeline.assign((d["timeline"] as Array).duplicate(true))
	for k: String in ["time", "ticks", "next_uid", "next_wave", "quiet", "reinforce_in", "outcome", "grief"]:
		s.set(k, d[k])
	# Added after 0.1. An older save simply has none of them.
	for k: String in ["plan", "mock", "mock_side"]:
		s.set(k, d.get(k, s.get(k)))
	for k: String in ["structures", "ground_weapons", "boss_parts", "bought"]:
		(s.get(k) as Array).assign((d.get(k, []) as Array).duplicate(true))
	return s
