class_name Search extends RefCounted
## "Who pulled out Isot?": looks through what really happened (Deeds) for the words asked. Reads only.
## A name after the verb is who it was done to; a name before it is who did it. Words in data/search.json.

const MOST: int = 40


## The deeds that answer, newest first. Nothing asked: the latest of them.
static func find(s: GameSession, query: String) -> Array[Dictionary]:
	var table: Dictionary = Tables.table("search")
	var all: Array = Deeds.all(s)
	var names: Array = []
	for d: Dictionary in all:
		for n: Variant in (d["names"] as Dictionary).values():
			if not names.has(str(n).to_lower()):
				names.append(str(n).to_lower())
	var who: Array = []                       # names asked about, and whether a verb came before them
	var verbs: Array[String] = []
	for token: String in _words(query):
		var named: Array = names.filter(func(n: String) -> bool: return n.begins_with(token)) if token.length() >= 3 else []
		if not named.is_empty() and not table["skip"].has(token):
			who.append({"names": named, "object": not verbs.is_empty()})
		elif not table["skip"].has(token):
			verbs.append(token)
	var out: Array[Dictionary] = []
	for i: int in range(all.size() - 1, -1, -1):
		if _answers(all[i], who, verbs, table):
			out.append(all[i])
			if out.size() >= MOST:
				break
	return out


static func _answers(d: Dictionary, who: Array, verbs: Array[String], table: Dictionary) -> bool:
	var hay: PackedStringArray = _words("%s %s" % [Deeds.line(d), table["also"].get(d["kind"], "")])
	for verb: String in verbs:
		var met: bool = false
		for word: String in hay:
			if word == verb or (verb.length() >= 3 and word.begins_with(verb)):
				met = true
				break
		if not met:
			return false
	for asked: Dictionary in who:
		var side: Array = d["who"] + d["to"]
		if not (d["to"] as Array).is_empty() and not verbs.is_empty():       # the deed has a doer and somebody it was done to
			side = d["to"] if asked["object"] else d["who"]
		var here: Array = side.map(func(id: String) -> String: return str(d["names"].get(id, "")).to_lower())
		here.append_array([str(d["by"]).to_lower(), str(d["what"]).to_lower()])
		if not (asked["names"] as Array).any(func(n: String) -> bool: return here.has(n)):
			return false
	return true


static func _words(text: String) -> PackedStringArray:
	var clean: String = text.to_lower()
	for mark: String in ["?", "!", ".", ",", ";", ":", "'", "\""]:
		clean = clean.replace(mark, " ")
	return clean.split(" ", false)
