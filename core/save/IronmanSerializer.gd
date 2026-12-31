class_name IronmanSerializer extends RefCounted
## One slot, written whole and swapped in with a rename. A kill at any moment leaves either the old
## file or the new one, never half of one.
##
## The checksum catches damage and casual editing. It is not real protection: the salt ships with the
## game, and anyone determined can recompute it. For a single-player game that is the right amount.
## The binary form matters: JSON would turn 64-bit random states into floats and lose their low bits.

##
## Beside the slot lies a second copy, the seal, written at every moment that cannot be taken back: a death,
## a pull, an order, a purchase. Every save carries a number that only goes up. If the slot is older than the
## seal, somebody put an old file back, and the seal is what counts. A phone backup that restores the whole
## folder cannot be told from an honest one, and is not fought.

const MAGIC: String = "PMU1"
const SALT: String = "first-expedition"
const VERSION: int = 1

const SEAL: String = ".seal"

enum Status { OK, MISSING, DAMAGED, NEWER }      # NEWER: whole, and written by a later version than this one


static var _number: Dictionary = {}      # path -> number of the newest save written or read


static func _digest(body: PackedByteArray) -> PackedByteArray:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(SALT.to_utf8_buffer())
	ctx.update(body)
	return ctx.finish()


static func write(path: String, data: Dictionary, number: int = 0) -> Error:
	var body: PackedByteArray = var_to_bytes({"version": VERSION, "data": data, "number": number})
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(MAGIC.to_ascii_buffer())
	f.store_buffer(_digest(body))
	f.store_buffer(body)
	f.flush()
	var err: Error = f.get_error()
	f.close()
	if err != OK:
		return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


## The next save of a slot. sealed: this moment is final, so the seal gets it too. The slot goes first; a kill
## between the two leaves the slot newer, which newest() reads correctly.
static func keep(path: String, data: Dictionary, sealed: bool) -> Error:
	if not _number.has(path):
		newest(path)
	_number[path] = int(_number[path]) + 1
	var err: Error = write(path, data, _number[path])
	if err == OK and sealed:
		err = write(path + SEAL, data, _number[path])
	return err


## The state that counts, from whichever of the two files is newer: {status, data, number, put_back}.
## put_back is true when the slot held an older save than the one that was really the last.
static func newest(path: String) -> Dictionary:
	var slot: Dictionary = read(path)
	var seal: Dictionary = read(path + SEAL)
	var use_seal: bool = seal["status"] == Status.OK and (slot["status"] != Status.OK or int(seal["number"]) > int(slot["number"]))
	var out: Dictionary = seal if use_seal else slot
	if slot["status"] == Status.NEWER or seal["status"] == Status.NEWER:      # an older copy beside it must not be opened and kept over it
		out = slot if slot["status"] == Status.NEWER else seal
		use_seal = false
	out["put_back"] = use_seal and slot["status"] == Status.OK
	_number[path] = maxi(int(_number.get(path, 0)), int(out["number"]))
	return out


## Returns {status, data, number}.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": Status.MISSING, "data": {}, "number": 0}
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if raw.size() < 40 or raw.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {"status": Status.DAMAGED, "data": {}, "number": 0}
	var body: PackedByteArray = raw.slice(36)
	if _digest(body) != raw.slice(4, 36):
		return {"status": Status.DAMAGED, "data": {}, "number": 0}
	var parsed: Variant = bytes_to_var(body)
	if parsed is Dictionary and int(parsed.get("version", 0)) > VERSION:
		return {"status": Status.NEWER, "data": {}, "number": int(parsed.get("number", 0))}
	if not parsed is Dictionary or int(parsed.get("version", 0)) != VERSION:
		return {"status": Status.DAMAGED, "data": {}, "number": 0}
	return {"status": Status.OK, "data": parsed["data"], "number": int(parsed.get("number", 0))}


static func erase(path: String) -> void:
	_number.erase(path)
	for p: String in [path, path + ".tmp", path + SEAL, path + SEAL + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
