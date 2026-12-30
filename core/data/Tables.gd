class_name Tables extends RefCounted
## Loads the JSON balance tables once and hands them out read-only.
## Nothing in core/ hard-codes a cost, a rate or a name.

static var _cache: Dictionary = {}


static func table(file: String) -> Dictionary:
	if not _cache.has(file):
		var path: String = "res://data/%s.json" % file
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			push_error("Could not read %s" % path)
			return {}
		(parsed as Dictionary).make_read_only()
		_cache[file] = parsed
	return _cache[file]


## Lays a newer copy over the one in the app, until the app is closed. Only for what LiveContent has checked.
static func lay_over(file: String, newer: Dictionary) -> void:
	newer.make_read_only()
	_cache[file] = newer


static func word(key: String) -> String:
	return str(table("names").get(key, key))


## "a sword", "an axe".
static func a_or_an(noun: String) -> String:
	return ("an " if noun.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + noun


static func economy(key: String) -> float:
	return float(table("facilities")["economy"][key])
