class_name Soundscape extends Node
## Decides every frame which loops should be heard, from what is on screen. The rules are the list of
## triggers in Part XII of the document. Short sounds are played where things happen, except the few
## fight events below that no other part of the client draws.

const FIGHT_SOUNDS: Dictionary = {"part_break": "part_break", "scavenge": "scavenge", "shop": "shop", "barricade": "plant", "structure_down": "part_break"}

const HUSH: float = 0.5              # seconds of nothing before the heaviest blows
const LATE: float = 0.25             # a blow that has not come by then was stopped

var main: Node                       # Main.gd
var _ended: bool = false
var _coming: Dictionary = {}          # uid -> when its heavy blow lands, in the fight's seconds


func _ready() -> void:
	GameState.raid_ticked.connect(_on_tick)


func _on_tick(s: CombatSimulator) -> void:
	for e: Dictionary in s.events:
		if FIGHT_SOUNDS.has(e["t"]):
			around(s, e)
			Sound.play(FIGHT_SOUNDS[e["t"]])
			Sound.behind = false
		elif e["t"] == "heavy_windup_telegraph" and bool(e.get("blow", false)) and heaviest(s.unit(int(e["uid"]))):
			_coming[int(e["uid"])] = s.time + float(e["remaining_time"])
		elif e["t"] == "impact":
			_coming.erase(int(e.get("by", -1)))


func _process(delta: float) -> void:
	var in_tower: bool = main.arena != null
	var watching: bool = main.screen is PromotionOverlay and (main.screen as PromotionOverlay)._watching
	var wanted: Dictionary = {}        # loop name -> decibels
	if in_tower:
		wanted = tower_mix(main.arena.sim, GameState.paused)
		_stinger(main.arena.sim)
	elif not watching and GameState.session != null and main.citadel != null and main.hud != null:
		wanted = base_mix(GameState.session, main.camera.position, main.screen != null)
		var rain: float = main.citadel.raining()
		if rain > 0.05:
			wanted["rain"] = linear_to_db(rain) - (6.0 if main.screen != null else 0.0)
	elif not watching and main.screen is TitleScreen:
		wanted = {"base_night": -3.0}
	if watching:
		pass                           # the chamber runs its own heartbeat and its own silence
	else:
		for id: String in Sound.LOOPS:
			Sound.loop(id, wanted.has(id), wanted.get(id, 0.0))
	Sound.thin(fallen(main.arena.sim) if in_tower else 0.0)
	Sound.silence(in_tower and not GameState.paused and hushed(main.arena.sim, _coming, float(maxi(1, GameState.speed))))
	Sound.advance(delta)


static func tower_mix(sim: CombatSimulator, paused: bool) -> Dictionary:
	if sim.outcome == "wipe":
		return {ArenaLooks.air(sim.bp): -3.0}             # nobody is left, and the wind does not mind
	if sim.outcome != "":
		return {}
	var music: String = "boss" if sim.the_boss() != null else "fight"
	var out: Dictionary = {ArenaLooks.air(sim.bp): -3.0 if paused else -6.0}        # the place goes on while the fight stands still
	if Wild.wet(sim):
		out["rain"] = -6.0
	if sim.ctl.slowmo and not paused:
		return {music: -20.0, "heartbeat_slow": 2.0}        # no air either: the world drops away and your own pulse is left
	out[music] = (-16.0 if paused else -5.0) - 6.0 * fallen(sim)       # and see Sound.thin: it loses its low end as well
	return out


## The blows that are worth a held breath: a boss's, or something as big as one.
static func heaviest(u: CombatUnit) -> bool:
	return u != null and u.team != 0 and (u.boss or u.radius > 0.7)


## Whether the last half second before one of them lands has begun. Blows that are over, or were stopped, are forgotten.
static func hushed(sim: CombatSimulator, coming: Dictionary, speed: float) -> bool:
	var still: bool = false
	for uid: int in coming.keys():
		var u: CombatUnit = sim.unit(uid)
		var left: float = (float(coming[uid]) - sim.time) / speed
		if u == null or u.dead or u.stagger > 0.0 or left < -LATE or sim.outcome != "":
			coming.erase(uid)
		elif left <= HUSH:
			still = true
	return still


## Whether there is a wall between this place and every one of ours who is still standing.
static func walled(sim: CombatSimulator, at: Vector2) -> bool:
	var any: bool = false
	for u: CombatUnit in sim.units:
		if u.hero == null or u.team != 0 or u.dead or u.gone:
			continue
		any = true
		var open: bool = not sim.bp.walls.any(func(w: Dictionary) -> bool: return (u.pos.x - float(w["x"])) * (at.x - float(w["x"])) < 0.0)
		if open and sim.bp.land != null:
			open = not sim.bp.land.walls.any(func(w: Dictionary) -> bool: return Geometry2D.segment_intersects_segment(u.pos, at, w["a"], w["b"]) != null)
		if open:
			return false
	return any


## Sets how what an event sounds like is heard: dulled when it happens behind a wall. Whoever calls it sets Sound.behind back.
static func around(sim: CombatSimulator, e: Dictionary) -> void:
	var at: Variant = e.get("at")
	var u: CombatUnit = sim.unit(int(e["uid"])) if e.has("uid") else null
	Sound.behind = walled(sim, u.pos) if u != null else walled(sim, at) if at is Vector2 else false


## What was struck, by what it wears or what it is made of.
static func surface(u: CombatUnit) -> String:
	var worn: String = str(u.hero.visual.get("body", "")) if u.hero != null else ""
	if u.hero == null:
		var layers: Array = MonsterFactory.row(u.kind).get("layers", [])
		worn = str(layers[0]) if not layers.is_empty() else ""
	if worn == "body_statue":
		return "smash"
	if worn in ["body_plate", "body_castellan"]:
		return "block"
	if worn == "body_mail":
		return "mail"
	if worn in ["body_drake", "body_dragon", "body_egg"]:
		return "snap"
	return "punch"


## The rest of a blow, under the weapon's own sound: what it landed on, and the weight of it when what it landed on is big.
static func under(u: CombatUnit) -> void:
	Sound.play(surface(u), -9.0, 1.0, true)
	if u.boss or u.radius > 0.7:
		Sound.play("thud", -7.0, 0.7, true)


## The share of the squad that is not standing any more.
static func fallen(sim: CombatSimulator) -> float:
	var ours: int = 0
	var gone: int = 0
	for u: CombatUnit in sim.units:
		if u.hero != null and u.team == 0:
			ours += 1
			gone += int(u.dead)
	return 0.0 if ours == 0 else float(gone) / ours


## The anvil only rings while somebody is forging, and both it and the Memorial's chimes get nearer
## as the camera does.
static func base_mix(s: GameSession, eye: Vector3, covered: bool) -> Dictionary:
	var hour: float = s.clock.smooth_hour()
	var night: bool = hour < 6.0 or hour >= 20.0
	var out: Dictionary = {"base_night" if night else "base_day": -9.0 if covered else -5.0}
	for h: HeroData in s.heroes:
		if h.activity == "Craft":
			out["anvil_far"] = nearness(eye, "smithy") - (6.0 if covered else 0.0)
	out["chimes"] = nearness(eye, "memorial") - (6.0 if covered else 0.0)
	return out


## Decibels for something at a pad: full close up, about a sixteenth from the wide view.
static func nearness(eye: Vector3, pad: String) -> float:
	if not ThreeTerraceCitadel.PADS.has(pad):
		return -18.0
	return remap(clampf(eye.distance_to(ThreeTerraceCitadel.PADS[pad]["at"]), 14.0, 50.0), 14.0, 50.0, 8.0, -12.0)


func _stinger(sim: CombatSimulator) -> void:
	if sim.outcome == "":
		_ended = false
	elif not _ended:
		_ended = true
		Sound.play({"clear": "victory", "wipe": "defeat"}.get(sim.outcome, "portal"))
