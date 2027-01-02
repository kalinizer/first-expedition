class_name Soundscape extends Node
## Decides every frame which loops should be heard, from what is on screen. The rules are the list of
## triggers in Part XII of the document. Short sounds are played where things happen, except the few
## fight events below that no other part of the client draws.

const FIGHT_SOUNDS: Dictionary = {"part_break": "part_break", "scavenge": "scavenge", "shop": "shop", "barricade": "plant", "structure_down": "part_break"}

const HUSH: float = 0.5              # seconds of nothing before the heaviest blows
const LATE: float = 0.25             # a blow that has not come by then was stopped
## Each land of the Tower has one sound that is heard there and nowhere else in the game, see tools/sound/derived.py.
const LAND: Dictionary = {"Goblin Frontier": "land_frontier", "The Drowned Streets": "land_drowned", "The Nest": "land_nest",
	"The White Road": "land_white", "The Frozen Bastion": "land_bastion"}
const LAND_EVERY: Vector2 = Vector2(22.0, 45.0)      # seconds between two of it
const NEAR: float = 9.0              # metres from the eye at which cloth and breath are heard

var main: Node                       # Main.gd
var _ended: bool = false
var _coming: Dictionary = {}          # uid -> when its heavy blow lands, in the fight's seconds
var _land_in: float = 8.0             # seconds until the land is heard
var _step_in: float = 2.0             # until somebody crosses a floor at home
var _door_in: float = 7.0             # until a door is shut
var _room_in: float = 3.0             # until something is heard from a room
var _home_for: float = 0.0            # seconds at home, for the silences
var _steps: int = 0                   # how many more of that crossing
var _close_in: float = 1.0            # until the one close by breathes or moves
var _stirred: bool = false
var _song: String = ""                # which singing of the lullaby has been heard
var _songs_of: int = 0                # of which account
var _walks: HeroData                  # who is crossing that floor
var _soon: Array[Dictionary] = []     # sounds still to come: {at: seconds from now, name, db, pitch}
var _wood_in: float = 12.0            # until a beam works in the cold
var _pan_in: float = 160.0            # until somebody in the kitchen drops something
var _tune_in: float = 130.0           # until somebody has their tune on the lips
var _well_in: float = 40.0            # until somebody draws water
var _pot_in: float = 25.0             # until a pot boils over
var _storm_in: float = 30.0           # until it thunders above a floor that has no sky
var _stopped: float = 0.0             # everybody has stopped and looks
var _at_door: bool = false            # the land behind the door has been heard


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
	_play_soon(delta)
	Sound.room(Hearing.echo(main.arena.sim.bp) if in_tower else 0.0)
	if main.door == null:
		_at_door = false
	elif not _at_door and GameState.session != null and GameState.session.raid != null:      # one hears where one is going before one sees it
		_at_door = true
		if LAND.has(GameState.session.raid.bp.biome_type):
			_soon.append({"at": 0.9, "name": LAND[GameState.session.raid.bp.biome_type], "db": -9.0, "pitch": 1.0})
	if in_tower:
		wanted = tower_mix(main.arena.sim, GameState.paused)
		_stinger(main.arena.sim)
	elif not watching and GameState.session != null and main.citadel != null and main.hud != null:
		wanted = base_mix(GameState.session, main.camera.position, main.screen != null)
		_home_for += delta
		if quiet(_home_for):               # nobody plays all day: then there is the wind, and what people do
			for m: String in Sound.MUSIC:
				wanted.erase(m)
			wanted["air_open"] = -17.0
		if guests_gone(GameState.session):
			for id: String in Sound.MUSIC:
				wanted.erase(id)
			for id: String in wanted:
				wanted[id] = float(wanted[id]) - 7.0
		wanted.merge(_outside(GameState.session), true)
		var rain: float = main.citadel.raining()
		if rain > 0.05:
			wanted["rain"] = linear_to_db(rain) - (6.0 if main.screen != null else 0.0)
			var under: String = _by(main.camera.position)
			if under != "":                    # close to a house it is the roof one hears, and the open ground behind it
				wanted[Hearing.rain_on(GameState.session.citadel, under)] = float(wanted["rain"]) + minf(0.0, nearness(main.camera.position, under))
				wanted["rain"] = float(wanted["rain"]) - 7.0
	elif not watching and main.screen is TitleScreen:
		wanted = {"base_night": -3.0}
	if watching:
		pass                           # the chamber runs its own heartbeat and its own silence
	else:
		for id: String in Sound.LOOPS:
			Sound.loop(id, wanted.has(id), wanted.get(id, 0.0))
		if wanted.has("anvil_far") and GameState.session != null:
			var smith: HeroData = Hearing.smith(GameState.session)
			if smith != null:
				Sound.pace("anvil_far", Hearing.beat(smith))
	Sound.thin(fallen(main.arena.sim) if in_tower else 0.0)
	Sound.silence(in_tower and not GameState.paused and hushed(main.arena.sim, _coming, float(maxi(1, GameState.speed))))
	if in_tower and not GameState.paused and main.arena.sim.outcome == "":
		_land(main.arena.sim, delta)
	elif not in_tower and not watching and GameState.session != null and main.citadel != null and main.hud != null:
		_stopped = maxf(0.0, _stopped - delta)
		if _stopped <= 0.0:
			_house(GameState.session, delta)
			_rooms(GameState.session, delta)
			_now_and_then(GameState.session, delta)
		_lullaby(GameState.session)
		_close(GameState.session, delta)
	Sound.advance(delta)


static func tower_mix(sim: CombatSimulator, paused: bool) -> Dictionary:
	if sim.outcome == "wipe":
		return {ArenaLooks.air(sim.bp): -3.0}             # nobody is left, and the wind does not mind
	if sim.outcome != "":
		return {}
	var music: String = "boss" if sim.the_boss() != null else "fight"
	if BossWays.hushed(sim):                                                         # the last steps to it are without music
		return {ArenaLooks.air(sim.bp): -6.0 if paused else -2.0}
	var out: Dictionary = {ArenaLooks.air(sim.bp): -3.0 if paused else -6.0}        # the place goes on while the fight stands still
	if Wild.wet(sim):
		out["rain"] = -6.0
	if sim.ctl.slowmo and not paused:
		return {music: -20.0, "heartbeat_slow": 2.0}        # no air either: the world drops away and your own pulse is left
	out[music] = (-16.0 if paused else -5.0) - 6.0 * fallen(sim)       # and see Sound.thin: it loses its low end as well
	return out


func _land(sim: CombatSimulator, delta: float) -> void:
	_land_in -= delta
	if _land_in <= 0.0:
		_land_in = randf_range(LAND_EVERY.x, LAND_EVERY.y)
		if LAND.has(sim.bp.biome_type):
			Sound.play(LAND[sim.bp.biome_type], -6.0)
	_storm_in -= delta
	if _storm_in <= 0.0:
		_storm_in = randf_range(55.0, 120.0)
		if Hearing.ROOMS.has(ArenaLooks.air(sim.bp)):          # there is no sky here. It thunders all the same
			Sound.behind = true
			Sound.play("thunder_far", -4.0, randf_range(0.85, 1.0))
			Sound.behind = false


## How many seconds pass between two crossings of a floor, with this many at home. Fewer people, longer quiet.
static func household(at_home: int, night: bool) -> float:
	return INF if at_home <= 0 else clampf(30.0 / at_home, 1.6, 30.0) * (3.0 if night else 1.0)


## The house as it is heard: feet and doors, as many as there are people. Whoever is gone is a gap in it.
func _house(s: GameSession, delta: float) -> void:
	var hour: float = s.clock.smooth_hour()
	var every: float = household(s.heroes.size(), hour < 6.0 or hour >= 22.0)
	if is_inf(every):
		return
	_step_in -= delta
	_door_in -= delta
	var night: bool = hour < 6.0 or hour >= 22.0
	if _steps > 0 and _step_in <= 0.0 and _walks != null:
		_steps -= 1
		var g: Dictionary = Hearing.gait(_walks)
		_step_in = float(g["every"]) + (float(g["lame"]) if _steps % 2 == 1 else 0.0) if _steps > 0 else every * randf_range(0.7, 1.3)
		Sound.play("step_snow" if _snowed() > 0.4 else "step_earth" if randf() < 0.6 else "step_stone", -15.0, g["pitch"], true)
		if g["iron"] and _steps % 2 == 0:
			Sound.play("mail", -19.0, 1.0, true)
	elif _step_in <= 0.0:
		_walks = _up(s)
		_steps = randi_range(3, 5)
	if _door_in <= 0.0:                      # shut somewhere inside, so it comes through a wall
		_door_in = every * randf_range(2.4, 3.6)
		var who: HeroData = _up(s)
		var d: Dictionary = Hearing.door(who, night or s.heroes.any(func(h: HeroData) -> bool: return h.activity == "Sleep"))
		Sound.behind = true
		Sound.play("thud", d["db"], d["pitch"], true)
		Sound.behind = false


## Somebody who is on their feet, or anybody when all are in bed.
static func _up(s: GameSession) -> HeroData:
	var all: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return h.activity != "Sleep")
	return s.heroes.pick_random() if all.is_empty() else all.pick_random()


func _snowed() -> float:
	return float(main.citadel._now.get("snowed", 0.0)) if main.citadel != null else 0.0


## What is heard from outside at home. At night there are crickets, and they stop while somebody walks close by; none of them in the cold.
## A dormitory with nobody in it has the wind to itself.
func _outside(s: GameSession) -> Dictionary:
	var out: Dictionary = {}
	var hour: float = s.clock.smooth_hour()
	var cold: bool = _snowed() > 0.05 or float(main.citadel._season.z) > 0.5
	if (hour < 5.0 or hour >= 21.0) and not cold and main.citadel.raining() < 0.05:
		var h: HeroData = _near(s)
		if h == null or not main.crowd.walks(h.hero_id):
			out["air_night"] = -12.0 if quiet(_home_for) else -18.0
	if s.heroes.size() <= 3 and nearness(main.camera.position, "quarters") > 2.0:
		out["air_hall"] = -12.0
	return out


## What does not happen every hour: a beam that works in the cold, a pan on the floor, a tune that two people share.
func _now_and_then(s: GameSession, delta: float) -> void:
	var hour: float = s.clock.smooth_hour()
	var night: bool = hour < 6.0 or hour >= 21.0
	_wood_in -= delta
	if _wood_in <= 0.0:
		_wood_in = randf_range(18.0, 50.0)
		if night and (_snowed() > 0.05 or float(main.citadel._season.z) > 0.5):
			Sound.behind = true
			Sound.play("chair", -12.0, randf_range(0.5, 0.62), true)
			Sound.behind = false
	_pan_in -= delta
	if _pan_in <= 0.0:
		_pan_in = randf_range(240.0, 480.0)
		if s.heroes.size() > 2 and s.heroes.any(func(h: HeroData) -> bool: return h.activity == "Cook"):
			Sound.play("clink", 2.0, 0.62)
			_soon.append_array([{"at": 0.16, "name": "bowl", "db": 0.0, "pitch": 0.8}, {"at": 0.34, "name": "clink", "db": -4.0, "pitch": 0.72}, {"at": 0.9, "name": "clink", "db": -12.0, "pitch": 0.8}])
			_stopped = 3.4                      # and nobody takes a step until it lies still
			main.crowd.stop_and_look("mess", 2.6)
	_well_in -= delta
	if _well_in <= 0.0:
		_well_in = randf_range(80.0, 170.0)
		if not night and not s.heroes.is_empty() and _snowed() < 0.05:
			var season: Vector3 = main.citadel._season
			_soon.append_array(_bucket(Hearing.pulls(1.0 - season.x - season.y - season.z, float(main.citadel._now.get("wet", 0.0))), nearness(main.camera.position, "infirmary") - 8.0))
	_pot_in -= delta
	if _pot_in <= 0.0:
		_pot_in = randf_range(70.0, 150.0)
		if s.heroes.any(func(h: HeroData) -> bool: return h.activity == "Cook"):
			var near: float = nearness(main.camera.position, "mess") - 6.0
			_soon.append_array([{"at": 0.0, "name": "boil", "db": near, "pitch": 1.0}, {"at": 1.0, "name": "lid", "db": near, "pitch": 1.0}, {"at": 1.3, "name": "lid", "db": near - 6.0, "pitch": 1.1}])
	_tune_in -= delta
	if _tune_in <= 0.0:
		_tune_in = randf_range(210.0, 420.0)
		var glad: Array[HeroData] = s.heroes.filter(func(h: HeroData) -> bool: return h.stress < 35.0 and h.activity != "Sleep" and not s.mourning.has(h.hero_id))
		if not night and not short_of_one(s) and glad.size() >= 2 and main.screen == null:
			Sound.tune(Hearing.taken_up(glad.pick_random()), -17.0)


## Down it goes, pull by pull, and then there is water.
static func _bucket(pulls: int, db: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in pulls:
		out.append({"at": i * 0.52, "name": "well_chain", "db": db, "pitch": 1.04 - 0.025 * i})
	out.append({"at": pulls * 0.52 + 0.15, "name": "step_water", "db": db - 2.0, "pitch": 0.7})
	return out


## The building the eye is close to, or "".
static func _by(eye: Vector3) -> String:
	var best: String = ""
	var least: float = 34.0
	for id: String in ThreeTerraceCitadel.PADS:
		if Dress.parts(id).has("roof") and eye.distance_to(ThreeTerraceCitadel.PADS[id]["at"]) < least:
			least = eye.distance_to(ThreeTerraceCitadel.PADS[id]["at"])
			best = id
	return best


func _play_soon(delta: float) -> void:
	for n: Dictionary in _soon.duplicate():
		n["at"] = float(n["at"]) - delta
		if float(n["at"]) <= 0.0:
			_soon.erase(n)
			Sound.play(n["name"], n["db"], n["pitch"])


## The gate has opened for those who were out.
func came_home(back: Array[HeroData], missing: int) -> void:
	_soon = Hearing.homecoming(back, missing)
	if missing > 0:
		Sound.hold_music(7.0)


## When it is sung at home it is heard once. Opening the account again does not sing it again.
func _lullaby(s: GameSession) -> void:
	var now: String = "" if s.lullaby.is_empty() else "%d %s" % [int(s.lullaby["sung"]), s.lullaby["whole"]]
	if _songs_of != s.root:
		_songs_of = s.root
		_song = now
	elif now != _song:
		_song = now
		if now != "":
			Sound.tune(Lullaby.notes(s.lullaby), -8.0, 0.5)


## Who is close to the eye: the one whose page is open, or the nearest in the courtyard when the camera is down among them.
func _near(s: GameSession) -> HeroData:
	if main.dossier != null and main.dossier.hero_id != "":
		return s.hero(main.dossier.hero_id)
	if main.screen != null or main.crowd == null or main.camera == null:
		return null
	var best: HeroData = null
	var least: float = NEAR
	for h: HeroData in s.heroes:
		var far: float = main.camera.global_position.distance_to(main.crowd.position_of(h.hero_id)) if main.crowd.actors.has(h.hero_id) else INF
		if far < least:
			least = far
			best = h
	return best


func _close(s: GameSession, delta: float) -> void:
	_close_in -= delta
	if _close_in > 0.0:
		return
	var h: HeroData = _near(s)
	_close_in = randf_range(2.2, 3.8) if h != null else 0.5
	if h == null:
		return
	_stirred = not _stirred                  # a breath, then a movement
	if _stirred:
		var woman: bool = LiveFigures.kind_of(ModularSpriteAssembler.hero_layers(h.visual, h.star_rank, h.engraving_awake, h.weapon_broken())) in ["woman", "star_her"]
		Sound.play("breath_w" if woman else "breath_m", -17.0, 0.93 + 0.14 * float(absi(hash(h.hero_id)) % 100) / 99.0, true)
	else:
		Sound.play("cloth", -10.0, 1.0, true)
		if str(h.visual.get("body", "")) in ["body_mail", "body_plate"]:
			Sound.play("mail", -12.0, 1.0, true)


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
	var out: Dictionary = {"base_night" if night else "base_day_gone" if short_of_one(s) else "base_day": -9.0 if covered else -5.0}
	for h: HeroData in s.heroes:
		if h.activity == "Craft":
			out["anvil_far"] = nearness(eye, "smithy") - (6.0 if covered else 0.0)
	out["chimes"] = nearness(eye, "memorial") - (6.0 if covered else 0.0)
	return out


const PLAYS: float = 138.0             # two rounds of the day, and then a long rest
const RESTS: float = 95.0


static func quiet(seconds: float) -> bool:
	return fposmod(seconds, PLAYS + RESTS) > PLAYS


## For a week after somebody died the one with the flute does not play. The others leave the place for it.
static func short_of_one(s: GameSession) -> bool:
	return not s.memorial.fallen.is_empty() and s.clock.day() - int(s.memorial.fallen[-1]["day"]) < 7


## What can be heard from a room, by what people do there: [sound, pad] of each.
## The hour after the last cart has gone: then one hears how loud it was.
static func guests_gone(s: GameSession) -> bool:
	return Week.today(s) == "market" and s.clock.hour_of_day() == int(Week.rule("to"))


static func rooms(s: GameSession) -> Array:
	var out: Array = []
	for h: HeroData in s.heroes:
		match h.activity:
			"Eat":
				out.append_array([["bowl", "mess"], ["bowl", "mess"], ["chair", "mess"]])
			"Cook":
				out.append(["bowl", "mess"])
			"Study":
				out.append_array([["leaf", "tactics"], ["leaf", "tactics"], ["chair", "tactics"]])
			"Heal":
				out.append_array([["cough", "infirmary"], ["cloth", "infirmary"], ["bowl", "infirmary"]])
			"Sleep":
				if h.stress >= 70.0:                  # in bed, and no nearer to sleep: a page is turned
					out.append(["leaf", "quarters"])
	return out


func _rooms(s: GameSession, delta: float) -> void:
	_room_in -= delta
	if _room_in > 0.0:
		return
	var all: Array = rooms(s)
	_room_in = randf_range(1.2, 3.2) if all.size() > 6 else randf_range(2.5, 6.0)
	if all.is_empty():
		return
	var one: Array = all.pick_random()
	var far: float = nearness(main.camera.position, one[1])
	far += Hearing.under_snow(_snowed(), inverse_lerp(8.0, -12.0, far))
	Sound.play(one[0], far - 10.0, randf_range(0.94, 1.06), true)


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
