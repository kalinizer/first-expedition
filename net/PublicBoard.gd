class_name PublicBoard extends RefCounted
## What other people on a server get to know about an account, and nothing else: the name over its gate if its Master has put one up,
## and a handful of numbers. All of it is read off the state the server itself worked out. No id, no seed, no code, nothing about the
## device and nothing about when somebody plays. A device is told rows and places, and what it asks for later it asks for by place.

const MOST: int = 40                      # rows in one answer from the top, and
const NEAR: int = 3                       # so many above and below whoever asks
const FROM_FLOOR: int = 1                 # an account that has cleared nothing is not on it
const FRESH: int = 1000                   # ms. The list is put in order again at most this often, however many ask
const NAME: int = 18
const LIMITS: Dictionary = {"renown": 100000000, "floor": 100, "day": 1000000, "people": 10000, "dead": 1000000, "kept": 10000}
const WALL: int = 3                       # names from the wall in a picture

var facts: Dictionary = {}                # id -> what of() says. Ids stay on this side
var _order: Array[String] = []
var _stale: bool = true
var _at: int = -FRESH


# ------------------------------------------------------------------ what is told

static func of(state: Dictionary) -> Dictionary:
	return {
		"name": shown_name(str(state.get("base_name", ""))), "renown": int(state.get("renown", 0)), "floor": int(state.get("floors_cleared", 0)),
		"day": int((state["clock"] as Dictionary)["hours"]) / 24 + 1, "people": (state["heroes"] as Array).size(),
		"dead": ((state["memorial"] as Dictionary).get("fallen", []) as Array).size(),
		"kept": ((state.get("season", {}) as Dictionary).get("done", []) as Array).filter(func(d: Dictionary) -> bool: return d["how"] == "kept").size(),
	}


## A name as strangers may see it. What a player types is theirs, but on somebody else's screen it must stay one short line: no signs
## that turn the writing round, pile up on a letter or cannot be seen. "" when nothing readable is left.
static func shown_name(typed: String) -> String:
	var out: String = ""
	for i: int in mini(typed.length(), NAME * 2):
		var c: int = typed.unicode_at(i)
		var fine: bool = c >= 32 and c < 0x7F or c >= 0xA1 and c < 0x300 and c != 0xAD or c >= 0x370 and c < 0x2000 and not _mark(c) or c >= 0x3041 and c < 0xD7A4 or c in [0x2018, 0x2019, 0x2013]
		if fine:
			out += typed[i]
	out = " ".join(out.split(" ", false)).left(NAME).strip_edges()
	return out if out.length() >= 2 else ""


## Marks that are written over the letter before them, in the scripts between Greek and Georgian.
static func _mark(c: int) -> bool:
	return c >= 0x483 and c <= 0x489 or c >= 0x591 and c <= 0x5C7 or c >= 0x600 and c <= 0x61F or c >= 0x64B and c <= 0x65F or c >= 0x6D6 and c <= 0x6ED or c >= 0x700 and c < 0x10A0 or c >= 0x1AB0


## A small picture of a base for whoever looks over the edge: what stands there and how high, how many live there, the last names on
## the wall. People are counted and not named, unless they are dead.
static func picture(state: Dictionary) -> Dictionary:
	var out: Dictionary = of(state)
	var stands: Dictionary = {}
	var levels: Dictionary = (state["citadel"] as Dictionary).get("levels", {})
	for id: String in CitadelState.rows():
		if int(levels.get(id, 0)) > 0:
			stands[id] = int(levels[id])
	out["stands"] = stands
	var wall: Array = (state["memorial"] as Dictionary).get("fallen", [])
	out["wall"] = wall.slice(-WALL).map(func(f: Dictionary) -> Dictionary: return {"name": str(f["name"]).get_slice(" ", 0).left(NAME), "day": int(f["day"])})
	return out


# ------------------------------------------------------------------ the server's list

func put(id: String, state: Dictionary) -> void:
	if state.is_empty() or int(state.get("floors_cleared", 0)) < FROM_FLOOR:
		_stale = facts.erase(id) or _stale
		return
	var now: Dictionary = of(state)
	if facts.get(id, {}) != now:
		facts[id] = now
		_stale = true


func _sorted() -> Array[String]:
	if _stale and Time.get_ticks_msec() - _at >= FRESH:
		_stale = false
		_at = Time.get_ticks_msec()
		_order.assign(facts.keys())
		_order.sort_custom(func(a: String, b: String) -> bool:
			var x: Dictionary = facts[a]
			var y: Dictionary = facts[b]
			return x["renown"] > y["renown"] if x["renown"] != y["renown"] else x["day"] < y["day"] if x["day"] != y["day"] else a < b)
	return _order


## {rows, of, ids}: the top, and whoever is near the one who asks. ids stays with the server: place -> id. The one who asks is not in it,
## a device knows itself.
func answer(asking: String) -> Dictionary:
	var order: Array[String] = _sorted()
	var me: int = order.find(asking)
	var rows: Array[Dictionary] = []
	var ids: Dictionary = {}
	for i: int in order.size():
		if i != me and (i < MOST or me >= 0 and absi(i - me) <= NEAR):
			var r: Dictionary = (facts[order[i]] as Dictionary).duplicate()
			r["place"] = i + 1
			rows.append(r)
			ids[i + 1] = order[i]
	return {"rows": rows, "of": order.size(), "ids": ids}


# ------------------------------------------------------------------ the device's side: nothing is believed that has another form

static func _facts(v: Variant) -> Dictionary:
	if not v is Dictionary or not v.get("name") is String or (v["name"] as String).length() > NAME:
		return {}
	var out: Dictionary = {"name": shown_name(v["name"])}
	for k: String in LIMITS:
		if not CommandGate.whole(v.get(k), 0, int(LIMITS[k])):
			return {}
		out[k] = int(v[k])
	return out


## The rows of an answer, or [] when one of them is not what it should be.
static func read(m: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not m.get("rows") is Array or (m["rows"] as Array).size() > MOST + 2 * NEAR + 1:
		return out
	for v: Variant in m["rows"]:
		var r: Dictionary = _facts(v)
		if r.is_empty() or not CommandGate.whole(v.get("place"), 1, GameServer.ACCOUNTS):
			return [] as Array[Dictionary]
		r["place"] = int(v["place"])
		out.append(r)
	return out


static func read_picture(v: Variant) -> Dictionary:
	var out: Dictionary = _facts(v)
	if out.is_empty() or not v.get("stands") is Dictionary or not v.get("wall") is Array or (v["wall"] as Array).size() > WALL:
		return {}
	out["stands"] = {}
	for id: String in CitadelState.rows():
		if (v["stands"] as Dictionary).has(id):
			if not CommandGate.whole(v["stands"][id], 1, 99):
				return {}
			out["stands"][id] = int(v["stands"][id])
	out["wall"] = []
	for w: Variant in v["wall"]:
		if not w is Dictionary or not w.get("name") is String or not CommandGate.whole(w.get("day"), 0, int(LIMITS["day"])):
			return {}
		out["wall"].append({"name": shown_name(w["name"]), "day": int(w["day"])})
	return out


## The board of this account with the real ones put in where they belong. ranks count everybody. Invented ones keep all they had.
static func merged(board: Array[Dictionary], real: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in board:
		out.append(b.duplicate())
	for r: Dictionary in real:
		var row: Dictionary = r.duplicate()
		row.merge({"real": true, "you": false})
		out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["renown"] != b["renown"]:
			return a["renown"] > b["renown"]
		return a["you"] if a["you"] != b["you"] else int(a.get("place", 0)) < int(b.get("place", 0)) if a.has("real") and b.has("real") else not a.has("real") if a.has("real") != b.has("real") else a["name"] < b["name"])
	for i: int in out.size():
		out[i]["rank"] = i + 1
	return out
