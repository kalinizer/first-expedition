class_name AccountStore extends RefCounted
## Accounts on the server's disk, one file each, written whole beside the old one and swapped in with a rename. The number of
## the state, the state, the orders of a running fight and the last answers lie in the same file, so they can never disagree.
##   accounts/<id>.sav     the account
##   older/<id>/<n>.sav    how it was before, at most one every OLDER_EVERY seconds, the newest OLDER_KEPT of them
##   daily/<date>/<id>.sav every account once a day, for DAILY_KEPT days
## A transfer code is the id and a secret. Only the salted hash of the secret is kept. The secret has 80 random bits, so
## there is nothing to guess and a slow hash would add nothing.

const LETTERS: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"          # no I, L, O or U: they are misread
const ID: int = 8
const SECRET: int = 16
const OLDER_KEPT: int = 12
const OLDER_EVERY: int = 600
const DAILY_KEPT: int = 14

var folder: String
var _crypto: Crypto = Crypto.new()


func _init(where: String) -> void:
	folder = where
	for sub: String in ["accounts", "older", "daily", "news"]:
		DirAccess.make_dir_recursive_absolute(folder.path_join(sub))


# ------------------------------------------------------------------ codes

func _letters(count: int) -> String:
	var out: String = ""
	for b: int in _crypto.generate_random_bytes(count):
		out += LETTERS[b % 32]
	return out


## Capitals without dashes, and the letters people take for one another put right. "" when it cannot be a code.
static func clean(code: Variant) -> String:
	if not code is String or (code as String).length() > 64:
		return ""
	var t: String = (code as String).to_upper().replace("-", "").replace(" ", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if t.length() != ID + SECRET:
		return ""
	for c: String in t:
		if not LETTERS.contains(c):
			return ""
	return t


static func show(code: String) -> String:
	var parts: PackedStringArray = []
	for i: int in range(0, code.length(), 4):
		parts.append(code.substr(i, 4))
	return "-".join(parts)


func _hash(secret: String, salt: PackedByteArray) -> PackedByteArray:
	return _crypto.hmac_digest(HashingContext.HASH_SHA256, salt, secret.to_utf8_buffer())


## A new account without a state yet: {record, code}. The code is told once, to whoever asked, and kept nowhere.
func make() -> Dictionary:
	var id: String = _letters(ID)
	while FileAccess.file_exists(path(id)):
		id = _letters(ID)
	var secret: String = _letters(SECRET)
	var salt: PackedByteArray = _crypto.generate_random_bytes(16)
	return {"code": show(id + secret), "record": {"id": id, "salt": salt, "hash": _hash(secret, salt), "made": Time.get_unix_time_from_system(),
		"seen": 0.0, "n": 0, "seat": "", "state": {}, "orders": [], "upto": 0, "done": []}}


## The id a code belongs to, or "": no such account and a wrong secret are not told apart.
func whose(code: Variant) -> String:
	var t: String = clean(code)
	if t == "":
		return ""
	var r: Dictionary = read(t.left(ID))
	var salt: PackedByteArray = r.get("salt", PackedByteArray([0]))
	var right: bool = _crypto.constant_time_compare(_hash(t.substr(ID), salt), r.get("hash", _hash("nobody", salt)))
	return t.left(ID) if right and not r.is_empty() else ""


func seat() -> String:
	return _letters(16)


# ------------------------------------------------------------------ the disk

func path(id: String) -> String:
	return folder.path_join("accounts/%s.sav" % id)


func all() -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(folder.path_join("accounts")):
		if f.ends_with(".sav"):
			out.append(f.get_basename())
	return out


## The record, or {}. A damaged file is put aside and the newest older copy that can be read takes its place.
func read(id: String) -> Dictionary:
	var r: Dictionary = IronmanSerializer.read(path(id))
	if r["status"] == IronmanSerializer.Status.OK:
		return r["data"]
	var olds: Array[String] = _olds(id)
	olds.reverse()
	for f: String in olds:
		var o: Dictionary = IronmanSerializer.read(folder.path_join("older/%s/%s" % [id, f]))
		if o["status"] == IronmanSerializer.Status.OK:
			if r["status"] == IronmanSerializer.Status.DAMAGED:
				DirAccess.rename_absolute(path(id), path(id) + ".damaged")
			(o["data"] as Dictionary)["seat"] = ""             # nobody may go on from what was lost
			print("%s was damaged, an older copy took its place" % id)
			write(o["data"])
			return o["data"]
	return {}


func write(record: Dictionary) -> Error:
	return IronmanSerializer.write(path(record["id"]), record, int(record["n"]))


func _olds(id: String) -> Array[String]:
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(folder.path_join("older/" + id)):
		return out
	for f: String in DirAccess.get_files_at(folder.path_join("older/" + id)):
		if f.ends_with(".sav"):
			out.append(f)
	out.sort()
	return out


## Puts a copy of the account as it is on disk now beside it, if the last copy is old enough.
func keep_older(id: String) -> void:
	var at: String = folder.path_join("older/" + id)
	var now: int = int(Time.get_unix_time_from_system())
	var olds: Array[String] = _olds(id)
	if not FileAccess.file_exists(path(id)) or not olds.is_empty() and now - olds[-1].to_int() < OLDER_EVERY:
		return
	DirAccess.make_dir_recursive_absolute(at)
	_copy(path(id), at.path_join("%012d.sav" % now))
	for f: String in olds.slice(0, maxi(0, olds.size() + 1 - OLDER_KEPT)):
		DirAccess.remove_absolute(at.path_join(f))


## Every account, once a day. Returns how many, or -1 when today's copy is there already.
func keep_day(day: String) -> int:
	var at: String = folder.path_join("daily/" + day)
	if DirAccess.dir_exists_absolute(at):
		return -1
	var part: String = at + ".part"
	DirAccess.make_dir_recursive_absolute(part)
	var n: int = 0
	for id: String in all():
		n += int(_copy(path(id), part.path_join(id + ".sav")) == OK)
	DirAccess.rename_absolute(part, at)
	var days: Array = Array(DirAccess.get_directories_at(folder.path_join("daily"))).filter(func(d: String) -> bool: return not d.ends_with(".part"))
	days.sort()
	for old: String in days.slice(0, maxi(0, days.size() - DAILY_KEPT)):
		for f: String in DirAccess.get_files_at(folder.path_join("daily/" + old)):
			DirAccess.remove_absolute(folder.path_join("daily/%s/%s" % [old, f]))
		DirAccess.remove_absolute(folder.path_join("daily/" + old))
	return n


func _copy(from: String, to: String) -> Error:
	var err: Error = DirAccess.copy_absolute(from, to + ".tmp")
	return err if err != OK else DirAccess.rename_absolute(to + ".tmp", to)
