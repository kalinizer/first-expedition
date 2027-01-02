class_name Sound extends RefCounted
## Everything you hear. All of it is cut from recordings of real things and real instruments: tools/sound/effects.py and
## tools/sound/music.py, and docs/licenses.md for who recorded what. Short sounds share a small pool of players, so a
## busy fight does not cut itself off, and the same sound cannot stack more than once every 40 ms.
## A sound that is heard often has versions, name_1 and up. They are played in a shuffled order, never one twice running.
## Loops (music and ambience) keep a player each and fade in and out.
## No more than AT_ONCE short sounds at a time, and the ones that matter come first, see RANK.
## Volumes live in user://settings.cfg, apart from the save, so a new account keeps them.

const LOOPS: Array[String] = ["base_day", "base_day_gone", "base_night", "anvil_far", "chimes", "fight", "boss", "heartbeat_slow", "rain",
	"rain_tile", "rain_wood", "rain_straw", "rain_tin", "rain_cloth",
	"air_open", "air_night", "air_hall", "air_water", "air_nest", "air_snow"]
const MUSIC: Array[String] = ["base_day", "base_day_gone", "base_night", "fight", "boss"]
const SETTINGS: String = "user://settings.cfg"
const FADE_DB: float = 48.0            # decibels a second, so a loop takes about a second to leave
const SILENT: float = -60.0
const VOICES: int = 16
const AT_ONCE: int = 8                 # more than this is noise, and none of it is heard
## 3 must be heard, 2 is news, 0 is the sound of people being about. Anything not named is 1: blows and the rest of a fight.
const RANK: Dictionary = {"death": 3, "ambush": 3, "roar": 3, "fusion": 3, "victory": 3, "defeat": 3, "summon": 3, "unseal": 3, "doors": 3,
	"hurt": 2, "hurt_w": 2, "flare": 2, "portal": 2, "shatter": 2, "part_break": 2, "refuse": 2, "heal": 2, "sting": 2, "chime": 2, "heart": 2,
	"step_stone": 0, "step_earth": 0, "step_water": 0, "step_snow": 0, "mail": 0, "breath_w": 0, "breath_m": 0, "whiff": 0, "draw": 0,
	"well_chain": 0, "boil": 0, "lid": 0, "thunder_far": 0, "bowl": 0, "chair": 0, "leaf": 0, "cough": 0, "laugh": 1}
const WALL_HZ: float = 750.0           # and this is all that comes through a wall
const THIN_HZ: float = 900.0           # with nobody left standing, nothing under this is left of the music
const STEADY: Array[String] = ["fusion", "chime", "victory", "defeat", "refuse", "death", "heal"]      # bells, chords and voices on the radio keep their pitch
const GAPS: Dictionary = {"heal": 700, "squeal": 130, "whiff": 90,
	"draw": 220, "step_stone": 85, "step_earth": 85, "step_water": 85, "step_snow": 85, "mail": 140, "breath_w": 420, "breath_m": 420}      # milliseconds between two of a kind, where 40 is too few
const ROOM_FOR: Dictionary = {"death": 1600, "fusion": 700, "ambush": 500, "refuse": 300}      # for so long everything smaller steps back
const STEP_BACK: float = -9.0
const RETURNS: int = 4000               # milliseconds the music takes to be itself again after it was held

static var muted: bool = false         # switched on by tests and scripts, never saved
static var levels: Dictionary = {"music": 0.7, "effects": 0.8, "voices": 0.8, "around": 0.8}   # 0 to 1, as the sliders show them
static var mute: bool = false          # the player's own switch
static var settings_path: String = SETTINGS
static var thinned: float = 0.0        # see thin()
static var roomy: float = 0.0          # see room()
const FROM_MOUTHS: Array[String] = ["breath_m", "breath_w", "laugh", "cough", "hurt", "hurt_w", "roar"]
static var behind: bool = false        # what is played now comes from the other side of a wall
static var silent: bool = false        # see silence()
static var _pool: Array[AudioStreamPlayer] = []
static var _last: Dictionary = {}
static var _versions: Dictionary = {}  # name -> the files it has
static var _bags: Dictionary = {}      # name -> versions not played yet this time round
static var _said: Dictionary = {}      # name -> the version played last
static var _until: int = 0             # something that matters is sounding until then
static var _held: int = -RETURNS              # there is no music until then
static var _tune: Array[Dictionary] = []      # notes still to come: {n, at: milliseconds, db}
static var _loops: Dictionary = {}     # name -> {player, goal, on}


static func setup(host: Node) -> void:
	_buses()
	load_settings()
	_pool.clear()
	_loops.clear()
	_tune.clear()
	for i: int in VOICES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Effects"
		host.add_child(p)
		_pool.append(p)
	for name: String in LOOPS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Music" if MUSIC.has(name) else "Around"
		p.volume_db = SILENT
		host.add_child(p)
		_loops[name] = {"player": p, "goal": 0.0, "on": false}


static func _buses() -> void:
	for name: String in ["Music", "Effects", "Voices", "Around", "Behind"]:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
	var dull: int = AudioServer.get_bus_index("Behind")        # what comes through a wall: after Effects, so it can send to it
	if AudioServer.get_bus_effect_count(dull) == 0:
		var low: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
		low.cutoff_hz = WALL_HZ
		AudioServer.add_bus_effect(dull, low)
		AudioServer.set_bus_send(dull, "Effects")
	var near: int = AudioServer.get_bus_index("Effects")
	if AudioServer.get_bus_effect_count(near) == 0:             # the answer of a large dark room, see room()
		var back: AudioEffectReverb = AudioEffectReverb.new()
		back.hipass = 0.25
		back.dry = 1.0
		AudioServer.add_bus_effect(near, back)
		AudioServer.set_bus_effect_enabled(near, 0, false)
	var music: int = AudioServer.get_bus_index("Music")
	if AudioServer.get_bus_effect_count(music) == 0:
		var high: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
		high.cutoff_hz = 20.0
		AudioServer.add_bus_effect(music, high)
		AudioServer.set_bus_effect_enabled(music, 0, false)
	# Twelve people hitting things at once must not clip the phone's speaker
	if AudioServer.get_bus_effect_count(0) == 0:
		var l: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		l.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, l)


static func load_settings() -> void:
	var c: ConfigFile = ConfigFile.new()
	if c.load(settings_path) == OK:
		for k: String in levels:
			levels[k] = clampf(float(c.get_value("sound", k, levels[k])), 0.0, 1.0)
		mute = bool(c.get_value("sound", "mute", false))
	_apply()


static func set_level(which: String, value: float) -> void:
	levels[which] = clampf(value, 0.0, 1.0)
	_apply()


static func set_mute(on: bool) -> void:
	mute = on
	_apply()
	save_settings()


static func save_settings() -> void:
	var c: ConfigFile = ConfigFile.new()
	c.load(settings_path)              # other settings in the same file stay as they are
	for k: String in levels:
		c.set_value("sound", k, levels[k])
	c.set_value("sound", "mute", mute)
	c.save(settings_path)


## Nothing at all, for the breath before a heavy blow lands. What is sounding goes on unheard and is there again after.
static func silence(on: bool) -> void:
	if on != silent:
		silent = on
		_apply()


## The sliders are squared: half way sounds about half as loud.
static func _apply() -> void:
	for pair: Array in [["Music", "music"], ["Effects", "effects"], ["Voices", "voices"], ["Around", "around"]]:
		var i: int = AudioServer.get_bus_index(pair[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, pow(float(levels[pair[1]]), 2.0))))
			AudioServer.set_bus_mute(i, silent or mute or float(levels[pair[1]]) <= 0.001)


## How large the room around the fight is, 0 to 1: what is struck there comes back from its walls. 0 is the open sky.
static func room(size: float) -> void:
	if is_equal_approx(size, roomy):
		return
	roomy = size
	var near: int = AudioServer.get_bus_index("Effects")
	if near < 0 or AudioServer.get_bus_effect_count(near) == 0:
		return
	var back: AudioEffectReverb = AudioServer.get_bus_effect(near, 0)
	back.room_size = lerpf(0.35, 0.92, size)
	back.damping = lerpf(0.7, 0.35, size)
	back.predelay_msec = lerpf(20.0, 110.0, size)
	back.wet = lerpf(0.06, 0.17, size)
	AudioServer.set_bus_effect_enabled(near, 0, size > 0.0)


## How fast a loop runs. For a hammer that is the hand that holds it.
static func pace(name: String, speed: float) -> void:
	if _loops.has(name) and is_instance_valid(_loops[name]["player"]):
		(_loops[name]["player"] as AudioStreamPlayer).pitch_scale = speed


static func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0, least: bool = false) -> void:
	if muted or mute or _pool.is_empty() or not is_instance_valid(_pool[0]):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last.get(sound, -10000)) < int(GAPS.get(sound, 40)):
		return
	_last[sound] = now
	if ROOM_FOR.has(sound):
		_until = maxi(_until, now + int(ROOM_FOR[sound]))
	elif now < _until:
		volume_db += STEP_BACK
	var mine: int = 0 if least else rank(sound)       # a layer under another sound is the first to be left out
	var p: AudioStreamPlayer = _voice(mine)
	if p == null:
		return                                # everything sounding matters more
	p.set_meta("rank", mine)
	p.bus = "Behind" if behind else "Voices" if FROM_MOUTHS.has(sound) else "Effects"
	p.stream = load("res://assets/audio/%s.wav" % pick(sound))
	p.volume_db = volume_db - 4.0
	p.pitch_scale = pitch * (1.0 if sound.begins_with("star_") or sound.begins_with("tune_") or STEADY.has(sound) else randf_range(0.96, 1.04))
	p.play()


## A page is opened: a stroke of pencil on paper, under the wooden tap of the button that asked for it.
static func page() -> void:
	play("draw", -9.0)


## Somebody's own few notes, see Tune.gd. Another tune takes the place of one that is not over.
static func tune(notes: Array[Dictionary], volume_db: float = 0.0, wait: float = 0.0) -> void:
	_tune.clear()
	if muted or mute:
		return
	for n: Dictionary in notes:
		_tune.append({"n": n["n"], "at": Time.get_ticks_msec() + int((wait + float(n["at"])) * 1000.0), "db": volume_db})


## The page was turned before it was over.
static func hush_tune() -> void:
	_tune.clear()


static func rank(sound: String) -> int:
	if sound.begins_with("star_"):
		return 3
	return 2 if sound.begins_with("tune_") else int(RANK.get(sound, 1))


## Which of those sounding gives way to one of this rank: the least of them, and of those the nearest to its end.
## -1 while there is room, -2 when all of them matter more.
static func gives_way(sounding: Array[Dictionary], mine: int) -> int:
	if sounding.size() < AT_ONCE:
		return -1
	var best: int = 0
	for i: int in range(1, sounding.size()):
		if sounding[i]["rank"] < sounding[best]["rank"] or sounding[i]["rank"] == sounding[best]["rank"] and sounding[i]["left"] < sounding[best]["left"]:
			best = i
	return best if int(sounding[best]["rank"]) <= mine else -2


## A player for a sound of this rank, or null: it goes unheard.
static func _voice(mine: int) -> AudioStreamPlayer:
	var busy: Array[AudioStreamPlayer] = []
	var sounding: Array[Dictionary] = []
	var free: AudioStreamPlayer = null
	for p: AudioStreamPlayer in _pool:
		if p.playing and p.stream != null:
			busy.append(p)
			sounding.append({"rank": int(p.get_meta("rank", 1)), "left": p.stream.get_length() - p.get_playback_position()})
		else:
			free = p
	var who: int = gives_way(sounding, mine)
	if who == -1:
		return free
	return null if who < 0 else busy[who]


## How much of the music has gone with those who have fallen, 0 to 1: its low end goes first, until it is a thin thing.
static func thin(share: float) -> void:
	if is_equal_approx(share, thinned):
		return
	thinned = share
	var music: int = AudioServer.get_bus_index("Music")
	if music < 0 or AudioServer.get_bus_effect_count(music) == 0:
		return
	(AudioServer.get_bus_effect(music, 0) as AudioEffectHighPassFilter).cutoff_hz = lerpf(20.0, THIN_HZ, share)
	AudioServer.set_bus_effect_enabled(music, 0, share > 0.0)


## The files a sound has: itself, or name_1, name_2 and so on.
static func versions(sound: String) -> Array[String]:
	if not _versions.has(sound):
		var found: Array[String] = []
		if ResourceLoader.exists("res://assets/audio/%s.wav" % sound):
			found.append(sound)
		else:
			while ResourceLoader.exists("res://assets/audio/%s_%d.wav" % [sound, found.size() + 1]):
				found.append("%s_%d" % [sound, found.size() + 1])
		_versions[sound] = found
	return _versions[sound]


## Starts every round of versions anew. The test suite runs all cases in one process and needs it between them.
static func forget() -> void:
	_bags.clear()
	_said.clear()


## Every version once before any comes back, and never the same one across the seam.
static func pick(sound: String) -> String:
	var all: Array[String] = versions(sound)
	if all.size() < 2:
		return sound
	var bag: Array = _bags.get(sound, [])
	if bag.is_empty():
		bag = all.duplicate()
		bag.shuffle()
		if bag[-1] == _said.get(sound, ""):
			bag.push_front(bag.pop_back())
		_bags[sound] = bag
	_said[sound] = bag.pop_back()
	return _said[sound]


## Starts or stops a loop. Call it as often as you like: it only acts when something changes.
## volume_db may change while the loop plays, which is how the far anvil gets nearer.
static func loop(name: String, on: bool, volume_db: float = 0.0) -> void:
	if not _loops.has(name):
		return
	var l: Dictionary = _loops[name]
	l["on"] = on and not muted
	l["goal"] = volume_db


static func looping(name: String) -> bool:
	return _loops.has(name) and bool(_loops[name]["on"])


## Fades. Soundscape calls it once a frame.
static func advance(delta: float) -> void:
	while not _tune.is_empty() and Time.get_ticks_msec() >= int(_tune[0]["at"]):
		var n: Dictionary = _tune.pop_front()
		play("tune_%d" % n["n"], n["db"])
	for name: String in _loops:
		var l: Dictionary = _loops[name]
		var p: AudioStreamPlayer = l["player"]
		if not is_instance_valid(p):
			continue
		var back: int = Time.get_ticks_msec() - _held if MUSIC.has(name) else RETURNS
		if back < 0:                       # cut, not faded: what is left is the wind
			p.volume_db = move_toward(p.volume_db, SILENT, 200.0 * delta)
		elif bool(l["on"]) and not muted:
			if not p.playing:
				var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % name)
				s.loop = true
				p.stream = s
				p.volume_db = SILENT * 0.6
				p.play()
			p.volume_db = move_toward(p.volume_db, float(l["goal"]), (FADE_DB if back >= RETURNS else 14.0) * delta)
		elif p.playing:
			p.volume_db = move_toward(p.volume_db, SILENT, FADE_DB * delta)
			if p.volume_db <= SILENT + 1.0 or muted:
				p.stop()


## At once, with no fade: the silence before the Promotion doors open.
static func hush() -> void:
	for name: String in _loops:
		_loops[name]["on"] = false
		if is_instance_valid(_loops[name]["player"]):
			(_loops[name]["player"] as AudioStreamPlayer).stop()


## Somebody has died: no music for so long, and then it comes back slowly.
static func hold_music(seconds: float) -> void:
	_held = Time.get_ticks_msec() + int(seconds * 1000.0)
	_until = maxi(_until, Time.get_ticks_msec() + 1400)      # and the blows that go on step back at once


static func held() -> bool:
	return Time.get_ticks_msec() < _held


## Kept for older callers: the heartbeat under slow-mo and outside the Promotion Chamber.
static func heartbeat(on: bool) -> void:
	loop("heartbeat_slow", on)
