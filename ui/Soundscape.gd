class_name Soundscape extends Node
## Decides every frame which loops should be heard, from what is on screen. The rules are the list of
## triggers in Part XII of the document. Short sounds are played where things happen, except the few
## fight events below that no other part of the client draws.

const FIGHT_SOUNDS: Dictionary = {"part_break": "part_break", "scavenge": "scavenge", "shop": "shop", "barricade": "plant", "structure_down": "part_break"}

var main: Node                       # Main.gd
var _ended: bool = false


func _ready() -> void:
	GameState.raid_ticked.connect(_on_tick)


func _on_tick(s: CombatSimulator) -> void:
	for e: Dictionary in s.events:
		if FIGHT_SOUNDS.has(e["t"]):
			Sound.play(FIGHT_SOUNDS[e["t"]])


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
