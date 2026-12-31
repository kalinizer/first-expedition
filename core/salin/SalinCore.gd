class_name SalinCore extends RefCounted
## The heart of Salin, on plain dictionaries only: no floors, no people of this game, no art, so that it can be used elsewhere.
## A book: {moments: id -> moment, versions: id -> version, carriers: person -> {moment id -> carrier}, marks: [mark]}
## moment:  {id, word, day, place, roles: [..], fits, beats: [{who, does, to, side, when}]}
## version: {id, moment, parent: version id or "", change: {} or {kind: "side"|"order"|"role"|"missing", beat: int}}. Never edited once made.
##          The change is always measured from what really happened, so a version has one mistake at most, however often it was passed on.
## carrier: {version, how: "did"|"saw"|"heard", from: person or "", trust: 0..1, day}
## mark:    {moment, word, last: person, name, day}. What stays when nobody knows it any more.


static func empty() -> Dictionary:
	return {"moments": {}, "versions": {}, "carriers": {}, "marks": []}


## Puts a moment in, with the version that is right. Returns the id of that version.
static func add(book: Dictionary, moment: Dictionary) -> String:
	book["moments"][moment["id"]] = moment.duplicate(true)
	var id: String = true_version(moment["id"])
	if not book["versions"].has(id):
		book["versions"][id] = {"id": id, "moment": moment["id"], "parent": "", "change": {}}
	return id


static func true_version(moment_id: String) -> String:
	return moment_id + ":0"


static func right(book: Dictionary, version_id: String) -> bool:
	return (book["versions"][version_id]["change"] as Dictionary).is_empty()


## What a version says is to be done, in order.
static func beats(book: Dictionary, version_id: String) -> Array:
	var v: Dictionary = book["versions"][version_id]
	return changed(book["moments"][v["moment"]], v["change"])


static func changed(moment: Dictionary, change: Dictionary) -> Array:
	var out: Array = (moment["beats"] as Array).duplicate(true)
	if change.is_empty():
		return out
	var i: int = int(change["beat"])
	match change["kind"]:
		"side":
			out[i]["side"] = {"front": "behind", "behind": "front", "left": "right", "right": "left"}[out[i]["side"]]
		"order":                          # this step and the one that comes after it change places
			var early: int = int(out[i]["when"])
			for b: Dictionary in out:
				if int(b["when"]) == early:
					b["when"] = early + 1
				elif int(b["when"]) == early + 1:
					b["when"] = early
		"role":                           # everybody does what somebody else did
			var roles: Array = moment["roles"]
			for b: Dictionary in out:
				b["who"] = roles[(roles.find(b["who"]) + 1) % roles.size()]
		"missing":
			out.remove_at(i)
	return out


## Every way in which this can be told wrongly, one part each.
static func mistakes(moment: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Array = moment["beats"]
	var last: int = 0
	for b: Dictionary in all:
		last = maxi(last, int(b["when"]))
	var seen: Array[int] = []
	for i: int in all.size():
		if str(all[i]["side"]) != "":
			out.append({"kind": "side", "beat": i})
		if int(all[i]["when"]) < last and not seen.has(int(all[i]["when"])):
			seen.append(int(all[i]["when"]))
			out.append({"kind": "order", "beat": i})
		if all.size() > 1:
			out.append({"kind": "missing", "beat": i})
	if (moment["roles"] as Array).size() > 1:
		out.append({"kind": "role", "beat": 0})
	var truth: Array = _sense(all)
	return out.filter(func(c: Dictionary) -> bool: return _sense(changed(moment, c)) != truth)


## What is done in which step, whatever order it is written in: two alike that change places are no mistake.
static func _sense(all: Array) -> Array:
	var out: Array = all.map(func(b: Dictionary) -> String: return "%d %s %s %s %s" % [int(b["when"]), b["who"], b["does"], b["to"], b["side"]])
	out.sort()
	return out


## The version somebody has who was only told. roll: any number from a seeded stream. The one it comes from is left as it is.
static func misheard(book: Dictionary, parent: String, roll: int) -> String:
	var v: Dictionary = book["versions"][parent]
	var all: Array[Dictionary] = mistakes(book["moments"][v["moment"]])
	var n: int = posmod(roll, all.size())
	var had: Dictionary = v["change"]         # out of a JSON file its number is a float, so not ==
	if not had.is_empty() and all[n]["kind"] == had["kind"] and int(all[n]["beat"]) == int(had["beat"]):
		n = (n + 1) % all.size()
	var id: String = "%s:%s>%d" % [v["moment"], parent.get_slice(":", 1).replace(">", "-"), n + 1]
	if id.length() > 40:                  # told on and on: the line of tellers is cut, the mistake is not
		id = "%s:x>%d" % [v["moment"], n + 1]
	if not book["versions"].has(id):
		book["versions"][id] = {"id": id, "moment": v["moment"], "parent": parent, "change": all[n]}
	return id


static func give(book: Dictionary, person: String, version_id: String, how: String, from: String, trust: float, day: int) -> void:
	if not book["carriers"].has(person):
		book["carriers"][person] = {}
	book["carriers"][person][book["versions"][version_id]["moment"]] = {"version": version_id, "how": how, "from": from, "trust": trust, "day": day}


## What this person has of it, or {} for a stranger.
static func of(book: Dictionary, person: String, moment_id: String) -> Dictionary:
	return (book["carriers"].get(person, {}) as Dictionary).get(moment_id, {})


static func holders(book: Dictionary, moment_id: String) -> Array:
	return (book["carriers"] as Dictionary).keys().filter(func(p: String) -> bool: return book["carriers"][p].has(moment_id))


static func lost(book: Dictionary, moment_id: String) -> bool:
	return holders(book, moment_id).is_empty()


## Somebody is gone for good, and with them all they knew. Returns the marks this leaves.
static func forget(book: Dictionary, person: String, name: String, day: int) -> Array[Dictionary]:
	var left: Array[Dictionary] = []
	var had: Array = (book["carriers"].get(person, {}) as Dictionary).keys()
	book["carriers"].erase(person)
	for m: String in had:
		if lost(book, m):
			left.append({"moment": m, "word": book["moments"][m]["word"], "last": person, "name": name, "day": day})
	book["marks"].append_array(left)
	return left
