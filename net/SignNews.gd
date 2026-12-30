extends SceneTree
## Checks a news file, signs it and puts it where the server sends it from. See tools/server/news.sh:
##   godot --headless --path . --script res://net/SignNews.gd -- <data folder> <news.json>
## The first time it makes the key pair. The private half stays in <data folder>/keys, for the owner alone; the public half
## goes into data/server.json and so into the next build of the app. The private half is never printed.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() != 2:
		printerr("Usage: SignNews.gd -- <data folder> <news.json>")
		quit(2)
		return
	quit(0 if _sign(a[0], a[1]) else 1)


func _sign(folder: String, file: String) -> bool:
	var live: GDScript = load("res://net/LiveContent.gd")
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(file)
	var j: JSON = JSON.new()
	var why: String = "that is not JSON" if raw.is_empty() or j.parse(raw.get_string_from_utf8()) != OK else live.problem(j.data)
	if why == "" and raw.size() > live.LONGEST:
		why = "it is too long"
	if why != "":
		printerr("Not signed: ", why)
		return false
	var key: CryptoKey = _key(folder.path_join("keys"))
	if key == null:
		return false
	var public: CryptoKey = live.app_key()
	var signature: PackedByteArray = live.sign(raw, key)
	if live.read(raw, signature, public).is_empty():
		printerr("Not signed: the app holds the public half of another key, see news_key in data/server.json")
		return false
	var at: String = folder.path_join("news")
	DirAccess.make_dir_recursive_absolute(at)
	# The signature goes away first: between the two the server sends nothing instead of something that does not fit
	if FileAccess.file_exists(at.path_join(live.SIGNED)):
		DirAccess.remove_absolute(at.path_join(live.SIGNED))
	for part: Array in [[live.FILE, raw], [live.SIGNED, signature]]:
		var f: FileAccess = FileAccess.open(at.path_join(part[0]) + ".tmp", FileAccess.WRITE)
		if f == null:
			printerr("Cannot write to ", at)
			return false
		f.store_buffer(part[1])
		f.close()
		DirAccess.rename_absolute(at.path_join(part[0]) + ".tmp", at.path_join(part[0]))
	print("News %d is signed. Devices get it when they next connect." % int(j.data["version"]))
	return true


func _key(folder: String) -> CryptoKey:
	var path: String = folder.path_join("news_private.key")
	var key: CryptoKey = CryptoKey.new()
	if FileAccess.file_exists(path):
		if key.load(path) == OK:
			return key
		printerr("The key in %s cannot be read" % folder)
		return null
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/server.json"))
	if str(table.get("news_key", "")) != "":
		printerr("The app already believes a key, and its private half is not in %s. Put it back there. For a new key, empty news_key in data/server.json first; every app needs an update then." % folder)
		return null
	DirAccess.make_dir_recursive_absolute(folder)
	FileAccess.set_unix_permissions(folder, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER | FileAccess.UNIX_EXECUTE_OWNER)
	key = Crypto.new().generate_rsa(2048)
	var empty: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if empty == null:
		printerr("Cannot write to ", folder)
		return null
	empty.close()
	FileAccess.set_unix_permissions(path, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)       # before anything secret is in it
	if key.save(path) != OK:
		printerr("Cannot write to ", folder)
		return null
	table["news_key"] = key.save_to_string(true)
	table["port"] = int(table["port"])
	var f: FileAccess = FileAccess.open("res://data/server.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(table, "  ", false) + "\n")
	f.close()
	load("res://core/data/Tables.gd")._cache.erase("server")
	print("Made a key pair. The private half is in %s, the public half in data/server.json" % folder)
	return key
