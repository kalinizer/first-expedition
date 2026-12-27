class_name Sound extends RefCounted
## Short synthesised sounds from tools/gen_audio.py. A small pool of players, so a busy fight does not
## cut itself off, and the same sound cannot stack more than once every 40 ms.

static var muted: bool = false
static var _pool: Array[AudioStreamPlayer] = []
static var _last: Dictionary = {}
static var _next: int = 0
static var _heart: AudioStreamPlayer


static func setup(host: Node) -> void:
	_pool.clear()
	for i: int in 10:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		host.add_child(p)
		_pool.append(p)
	_heart = AudioStreamPlayer.new()
	host.add_child(_heart)


static func play(sound: String, volume_db: float = 0.0) -> void:
	if muted or _pool.is_empty() or not is_instance_valid(_pool[0]):
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last.get(sound, -1000)) < 40:
		return
	_last[sound] = now
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = load("res://assets/audio/%s.wav" % sound)
	p.volume_db = volume_db - 5.0
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()


## The heartbeat under slow-mo and outside the Promotion Chamber.
static func heartbeat(on: bool) -> void:
	if _heart == null or not is_instance_valid(_heart):
		return
	if on and not muted and not _heart.playing:
		_heart.stream = load("res://assets/audio/heart.wav")
		_heart.play()
	elif not on:
		_heart.stop()
