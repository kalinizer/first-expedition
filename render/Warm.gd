class_name Warm extends RefCounted
## Gets ready beside the title what would otherwise be read in the middle of the game, where a third of a second is a stutter: the bodies
## of people and the commonest enemies, and the fine people of the portraits. The files are read on other threads. Only then are the bodies
## made of them, one at a time and not on a thread: that asks the renderer, which may be waiting for somebody who waits for the body.

const BODIES: Array[String] = ["star", "star_her", "man", "woman", "goblin", "hob"]
const PICTURES: Array[String] = ["wear", "wear_n", "skin", "skin_n", "face", "face_n", "brow", "iris", "small_wear", "small_face"]

static var _kept: Array[Resource] = []          # or they would be let go again before anybody asked
static var _asked: PackedStringArray = []
static var _bodies: Array[String] = []
static var _begun: bool = false
static var _rest: int = 0                       # pictures until the next body


static func begin() -> void:
	if _begun or DisplayServer.get_name() == "headless":
		return
	_begun = true
	for her: String in ["", "her/"]:
		for p: String in PICTURES:
			_ask(StarLook.AT + her + p + ".png")
		_ask(StarLook.AT + her + "man.glb")
	for p: String in ["hair", "cap", "signs", "signs2"]:
		_ask(StarLook.AT + p + ".png")
	for k: String in BODIES:
		_ask(LiveFigures.file_of(k))
		_bodies.append(k)


static func _ask(path: String) -> void:
	if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
		_asked.append(path)


## Takes in what has come, a little in each picture. True when all of it is there.
static func take() -> bool:
	for path: String in _asked.duplicate():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var r: Resource = ResourceLoader.load_threaded_get(path)
			if r != null:
				_kept.append(r)
			_asked.remove_at(_asked.find(path))
			return false
	if not _asked.is_empty():
		return false
	_rest -= 1
	if not _bodies.is_empty() and _rest <= 0:
		_rest = 8
		LiveFigures._kind(_bodies.pop_front())
	return _bodies.is_empty()


## Nothing may still be at work when the game closes.
static func finish() -> void:
	for path: String in _asked:
		ResourceLoader.load_threaded_get(path)
	_asked.clear()
	_bodies.clear()
	_kept.clear()
