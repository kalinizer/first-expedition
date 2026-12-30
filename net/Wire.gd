class_name Wire extends RefCounted
## One line between a device and a server: messages are JSON objects, each with its length in four bytes in front.
## Nothing that comes in is ever turned into an object or a script, and a message over the limit is not read at all.
## The limit is what keeps a stranger from filling the memory: at most one message and one read wait at any time.

const PROTOCOL: int = 2                   # 2: the board of a server and a look at another base
const UP: int = 65536                     # the longest message a device may send
const DOWN: int = 16777216                # and a server: a whole account is in it
const AT_ONCE: int = 32                   # messages taken in one go
const STATE_LIMIT: int = 67108864         # an account, unpacked

var peer: StreamPeerTCP
var limit: int
var broken: String = ""                   # why the line is not used any more, or ""
var _in: PackedByteArray = []
var _out: PackedByteArray = []


func _init(on: StreamPeerTCP, longest: int) -> void:
	peer = on
	limit = longest


func send(message: Dictionary) -> void:
	if broken != "":
		return
	var body: PackedByteArray = JSON.stringify(message, "", true, true).to_utf8_buffer()
	var head: PackedByteArray = []
	head.resize(4)
	head.encode_u32(0, body.size())
	_out.append_array(head)
	_out.append_array(body)
	if _out.size() > DOWN * 2:
		broken = "Nobody is listening"      # and what waits for them is not kept for ever
	_push()


func _push() -> void:
	if broken == "" and not _out.is_empty() and peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		var r: Array = peer.put_partial_data(_out)
		if r[0] != OK:
			broken = "The line is gone"
		elif int(r[1]) > 0:
			_out = _out.slice(int(r[1]))


## What has come in since the last time.
func poll() -> Array[Dictionary]:
	var got: Array[Dictionary] = []
	if broken != "":
		return got
	peer.poll()
	var status: StreamPeerTCP.Status = peer.get_status()
	if status == StreamPeerTCP.STATUS_CONNECTING:
		return got
	if status == StreamPeerTCP.STATUS_CONNECTED:
		_push()
		var waiting: int = mini(peer.get_available_bytes(), limit + 4 - _in.size())
		if waiting > 0:
			var r: Array = peer.get_partial_data(waiting)
			if r[0] == OK:
				_in.append_array(r[1])
	elif _in.size() < 4:
		broken = "The line is gone"
		return got
	while got.size() < AT_ONCE and _in.size() >= 4:
		var size: int = _in.decode_u32(0)
		if size > limit:
			broken = "That was too long"
			_in.clear()
			return got
		if _in.size() < 4 + size:
			break
		var text: String = _in.slice(4, 4 + size).get_string_from_utf8() if _is_text(_in.slice(4, 4 + size)) else ""
		_in = _in.slice(4 + size)
		var j: JSON = JSON.new()
		if text == "" or j.parse(text) != OK or not j.data is Dictionary:
			broken = "That was not understood"
			return got
		got.append(j.data)
	if status != StreamPeerTCP.STATUS_CONNECTED and got.is_empty():
		broken = "The line is gone"
	return got


## Plain text without control signs, so that the engine has nothing to complain about while it reads it.
static func _is_text(b: PackedByteArray) -> bool:
	return not b.has(0) and b.get_string_from_utf8().to_utf8_buffer() == b


func close() -> void:
	_push()
	peer.disconnect_from_host()
	if broken == "":
		broken = "Closed"


# ------------------------------------------------------------------ what both sides have to agree on

static func app() -> int:
	return str(ProjectSettings.get_setting("application/config/version", "0")).to_int()


static var _rules: String = ""


## One short name for all numbers and words in data/. News and where the server is do not change a fight.
static func rules() -> String:
	if _rules == "":
		var all: String = ""
		var files: Array = Array(DirAccess.get_files_at("res://data"))
		files.sort()
		for f: String in files:
			if f.ends_with(".json") and not f in ["news.json", "server.json"]:
				all += f + FileAccess.get_file_as_string("res://data/" + f).sha256_text()
		_rules = all.sha256_text().left(16)
	return _rules


## One short name for everything an account holds. The same on both sides, or one of them is wrong.
static func digest(s: GameSession) -> String:
	var d: Dictionary = s.to_dict()
	(d["clock"] as Dictionary).erase("seen")         # each side looks at its own watch
	return JSON.stringify(d, "", true, true).sha256_text().left(32)


## An account for the way down. Binary, because JSON would lose the low bits of 64-bit numbers.
static func pack_state(d: Dictionary) -> Dictionary:
	var raw: PackedByteArray = var_to_bytes(d)
	var small: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
	return {"size": raw.size(), "data": Marshalls.raw_to_base64(small), "sum": _sum(small)}


## {} when it did not arrive whole. bytes_to_var never makes objects.
static func unpack_state(m: Dictionary) -> Dictionary:
	if not CommandGate.whole(m.get("size"), 1, STATE_LIMIT) or not m.get("data") is String:
		return {}
	var small: PackedByteArray = Marshalls.base64_to_raw(m["data"])
	if small.is_empty() or _sum(small) != str(m.get("sum")):
		return {}
	var d: Variant = bytes_to_var(small.decompress(int(m["size"]), FileAccess.COMPRESSION_ZSTD))
	return d if d is Dictionary else {}


static func _sum(b: PackedByteArray) -> String:
	var h: HashingContext = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()
