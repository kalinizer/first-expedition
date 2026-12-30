class_name LiveContent extends RefCounted
## News that arrives without a new app. Data only, signed with a key that never leaves the computer it was made on: the app
## holds the public half (data/server.json), so whoever gets hold of the address still cannot say anything in our name.
## Only the News page can be changed this way. Numbers of the game stay with the app, or a fight would differ between two sides.
##
## A piece of news is a JSON file: {"version": 3, "min_app": 17, "items": [{"id", "kind", "title", "text"}]}

const KEPT: String = "user://live_news.json"
const FILE: String = "news.json"
const SIGNED: String = "news.sig"
const LONGEST: int = 40000                # bytes
const LINES: Dictionary = {"id": 40, "kind": 20, "title": 80, "text": 600}
const SIGNATURE: int = 256                # RSA, 2048 bits

static var version: int = 0               # of what lies over the app's own news, 0 for nothing


static func _digest(raw: PackedByteArray) -> PackedByteArray:
	var h: HashingContext = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(raw)
	return h.finish()


static func sign(raw: PackedByteArray, key: CryptoKey) -> PackedByteArray:
	return Crypto.new().sign(HashingContext.HASH_SHA256, _digest(raw), key)


## The key the app believes, or null.
static func app_key() -> CryptoKey:
	var k: CryptoKey = CryptoKey.new()
	var text: String = str(Tables.table("server").get("news_key", ""))
	return k if text != "" and k.load_from_string(text, true) == OK else null


## The news if it is signed, well made and meant for this app, otherwise {}.
static func read(raw: PackedByteArray, signature: PackedByteArray, key: CryptoKey) -> Dictionary:
	if key == null or raw.is_empty() or raw.size() > LONGEST or signature.size() != SIGNATURE:
		return {}
	if not Crypto.new().verify(HashingContext.HASH_SHA256, _digest(raw), signature, key):
		return {}
	var j: JSON = JSON.new()
	return j.data if Wire._is_text(raw) and j.parse(raw.get_string_from_utf8()) == OK and problem(j.data) == "" else {}


## "" when it has the form the News page can show.
static func problem(d: Variant) -> String:
	if not d is Dictionary or not CommandGate.whole(d.get("version"), 1, CommandGate.MOST):
		return "version is missing"
	if not CommandGate.whole(d.get("min_app"), 0, Wire.app()):
		return "min_app is missing, or newer than this app"
	if not d.get("items") is Array or (d["items"] as Array).is_empty() or (d["items"] as Array).size() > 20:
		return "items: 1 to 20 are needed"
	for n: Variant in d["items"]:
		if not n is Dictionary:
			return "an item is not an object"
		for k: String in LINES:
			if not n.get(k) is String or (n[k] as String).is_empty() or (n[k] as String).length() > int(LINES[k]):
				return "%s: 1 to %d letters are needed" % [k, LINES[k]]
	return ""


## Takes news up if they are good and newer than what is there, and keeps them for the next time. True when something changed.
static func take(m: Dictionary, key: CryptoKey, keep: String = KEPT) -> bool:
	if not m.get("news") is String or not m.get("sign") is String or (m["news"] as String).length() > LONGEST * 2 or (m["sign"] as String).length() > SIGNATURE * 2:
		return false
	var d: Dictionary = read(Marshalls.base64_to_raw(m["news"]), Marshalls.base64_to_raw(m["sign"]), key)
	if d.is_empty() or int(d["version"]) <= version:
		return false
	version = int(d["version"])
	Tables.lay_over("news", d)
	if keep != "":
		var f: FileAccess = FileAccess.open(keep + ".tmp", FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify({"news": m["news"], "sign": m["sign"]}))
			f.close()
			DirAccess.rename_absolute(ProjectSettings.globalize_path(keep + ".tmp"), ProjectSettings.globalize_path(keep))
	return true


## The last good copy, checked again: a file on a device can be changed by anybody. On a device that never met a server there is none.
static func wake() -> void:
	if version > 0 or not FileAccess.file_exists(KEPT):
		return
	var j: JSON = JSON.new()
	if j.parse(FileAccess.get_file_as_string(KEPT)) == OK and j.data is Dictionary:
		take(j.data, app_key(), "")


## For a server: what a device that has version `has` should get, or {}. The files were checked and signed by tools/server/news.sh.
static func to_send(folder: String, has: int) -> Dictionary:
	if not FileAccess.file_exists(folder.path_join(FILE)) or not FileAccess.file_exists(folder.path_join(SIGNED)):
		return {}
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(folder.path_join(FILE))
	var j: JSON = JSON.new()
	if raw.size() > LONGEST or j.parse(raw.get_string_from_utf8()) != OK or problem(j.data) != "" or int(j.data["version"]) <= has:
		return {}
	return {"news": Marshalls.raw_to_base64(raw), "sign": Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(folder.path_join(SIGNED)))}
