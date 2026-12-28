class_name Sound extends RefCounted
## Everything you hear, from tools/gen_audio.py. Short sounds share a small pool of players, so a busy
## fight does not cut itself off, and the same sound cannot stack more than once every 40 ms.
## Loops (music and ambience) keep a player each and fade in and out.
## Volumes live in user://settings.cfg, apart from the save, so a new account keeps them.

const LOOPS: Array[String] = ["base_day", "base_night", "anvil_far", "chimes", "fight", "boss", "heartbeat_slow"]
const MUSIC: Array[String] = ["base_day", "base_night", "fight", "boss"]
const SETTINGS: String = "user://settings.cfg"
const FADE_DB: float = 48.0            # decibels a second, so a loop takes about a second to leave
const SILENT: float = -60.0

static var muted: bool = false         # switched on by tests and scripts, never saved
static var levels: Dictionary = {"music": 0.7, "effects": 0.8}   # 0 to 1, as the sliders show them
static var mute: bool = false          # the player's own switch
static var settings_path: String = SETTINGS
static var _pool: Array[AudioStreamPlayer] = []
static var _last: Dictionary = {}
static var _next: int = 0
static var _loops: Dictionary = {}     # name -> {player, goal, on}


static func setup(host: Node) -> void:
	_buses()
	load_settings()
	_pool.clear()
	_loops.clear()
	for i: int in 12:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Effects"
		host.add_child(p)
		_pool.append(p)
	for name: String in LOOPS:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Music" if MUSIC.has(name) else "Effects"
		p.volume_db = SILENT
		host.add_child(p)
		_loops[name] = {"player": p, "goal": 0.0, "on": false}


static func _buses() -> void:
	for name: String in ["Music", "Effects"]:
		if AudioServer.get_bus_index(name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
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


## The sliders are squared: half way sounds about half as loud.
static func _apply() -> void:
	for pair: Array in [["Music", "music"], ["Effects", "effects"]]:
		var i: int = AudioServer.get_bus_index(pair[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, pow(float(levels[pair[1]]), 2.0))))
			AudioServer.set_bus_mute(i, mute or float(levels[pair[1]]) <= 0.001)


static func play(sound: String, volume_db: float = 0.0) -> void:
	if muted or mute or _pool.is_empty() or not is_instance_valid(_pool[0]):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last.get(sound, -1000)) < 40:
		return
	_last[sound] = now
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = load("res://assets/audio/%s.wav" % sound)
	p.volume_db = volume_db - 4.0
	# Bells and chords keep their pitch, blows vary a little
	p.pitch_scale = 1.0 if sound.begins_with("star_") or sound in ["fusion", "chime", "victory", "defeat", "refuse"] else randf_range(0.94, 1.06)
	p.play()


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
	for name: String in _loops:
		var l: Dictionary = _loops[name]
		var p: AudioStreamPlayer = l["player"]
		if not is_instance_valid(p):
			continue
		if bool(l["on"]) and not muted:
			if not p.playing:
				var s: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % name)
				s.loop = true
				p.stream = s
				p.volume_db = SILENT * 0.6
				p.play()
			p.volume_db = move_toward(p.volume_db, float(l["goal"]), FADE_DB * delta)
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


## Kept for older callers: the heartbeat under slow-mo and outside the Promotion Chamber.
static func heartbeat(on: bool) -> void:
	loop("heartbeat_slow", on)
