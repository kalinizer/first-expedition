class_name IronmanSerializer extends RefCounted
## One slot, written whole and swapped in with a rename. A kill at any moment leaves either the old
## file or the new one, never half of one.
##
## The checksum catches damage and casual editing. It is not real protection: the salt ships with the
## game, and anyone determined can recompute it. For a single-player game that is the right amount.
## The binary form matters: JSON would turn 64-bit random states into floats and lose their low bits.

const MAGIC: String = "PMU1"
const SALT: String = "first-expedition"
const VERSION: int = 1

enum Status { OK, MISSING, DAMAGED }


static func _digest(body: PackedByteArray) -> PackedByteArray:
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(SALT.to_utf8_buffer())
	ctx.update(body)
	return ctx.finish()


static func write(path: String, data: Dictionary) -> Error:
	var body: PackedByteArray = var_to_bytes({"version": VERSION, "data": data})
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


## Returns {status, data}.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": Status.MISSING, "data": {}}
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if raw.size() < 40 or raw.slice(0, 4).get_string_from_ascii() != MAGIC:
		return {"status": Status.DAMAGED, "data": {}}
	var body: PackedByteArray = raw.slice(36)
	if _digest(body) != raw.slice(4, 36):
		return {"status": Status.DAMAGED, "data": {}}
	var parsed: Variant = bytes_to_var(body)
	if not parsed is Dictionary or int(parsed.get("version", 0)) != VERSION:
		return {"status": Status.DAMAGED, "data": {}}
	return {"status": Status.OK, "data": parsed["data"]}


static func erase(path: String) -> void:
	for p: String in [path, path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
