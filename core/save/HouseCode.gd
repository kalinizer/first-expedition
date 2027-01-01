class_name HouseCode extends RefCounted
## A house in a line of letters that somebody can send to somebody else: who lives there, who died where, how far they got, what they are
## called, and how the floor of the week went. Nothing of the device or its owner is in it. It cannot be played on, only looked at, and what
## comes out of a stranger's code is read piece by piece: whatever is not of the right kind and size makes the whole code no code.

const MARK: String = "FE1-"
const LONGEST: int = 6000                # letters
const WHOLE: int = 24000                  # bytes, unpacked
const PEOPLE: int = 30
const WALL: int = 20


static func make(s: GameSession) -> String:
	var stands: Dictionary = {}
	for id: String in s.citadel.levels:
		if int(s.citadel.levels[id]) > 0:
			stands[id] = int(s.citadel.levels[id])
	var w: Dictionary = Weekly.mine(s)
	var d: Dictionary = {"r": str(s.root), "h": s.difficulty, "d": s.clock.day(), "f": s.floors_cleared, "n": str(s.home.get("name", "")), "w": str(s.world.get("name", "")), "t": HouseName.now(s),
		"p": s.heroes.slice(0, PEOPLE).map(func(h: HeroData) -> Array: return [h.hero_name, h.star_rank, h.profession, h.arrived_day]), "all": s.heroes.size(),
		"x": s.memorial.fallen.slice(-WALL).map(func(f: Dictionary) -> Array: return [f["name"], int(f["floor"]), int(f["day"])]), "dead": s.memorial.fallen.size(), "s": stands,
		"k": [int(w["week"]), str(w["outcome"]), int(w["seconds"]), int(w["stood"])] if not w.is_empty() else []}
	var body: PackedByteArray = JSON.stringify(d).to_utf8_buffer()
	var small: PackedByteArray = body.compress(FileAccess.COMPRESSION_DEFLATE)
	var packed: PackedByteArray = _sum(small) + small
	return MARK + Marshalls.raw_to_base64(packed).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


static func _sum(of: PackedByteArray) -> PackedByteArray:
	var h: HashingContext = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(of)
	return h.finish().slice(0, 4)


## {} and nothing else when it is not a whole code.
static func read(typed: String) -> Dictionary:
	var code: String = ""
	for c: String in typed.left(LONGEST * 2):           # a chat breaks long lines
		if not c in [" ", "\n", "\r", "\t"]:
			code += c
	if not code.begins_with(MARK) or code.length() > LONGEST:
		return {}
	code = code.trim_prefix(MARK)
	for c: String in code:
		if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "-" or c == "_"):
			return {}
	if code.length() % 4 == 1:
		return {}
	code = code.replace("-", "+").replace("_", "/") + "=".repeat((4 - code.length() % 4) % 4)
	var raw: PackedByteArray = Marshalls.base64_to_raw(code)
	if raw.size() < 12:
		return {}
	if _sum(raw.slice(4)) != raw.slice(0, 4):           # before anything is unpacked
		return {}
	var body: PackedByteArray = raw.slice(4).decompress_dynamic(WHOLE, FileAccess.COMPRESSION_DEFLATE)
	if body.is_empty():
		return {}
	var j: JSON = JSON.new()
	if j.parse(body.get_string_from_utf8()) != OK or not j.data is Dictionary:
		return {}
	return _sound(j.data)


static func _whole(v: Variant, most: int) -> bool:
	return CommandGate.whole(v, 0, most)


## What strangers may put on this screen: one short line without signs that turn the writing round. "" when nothing readable is left.
static func _line(v: Variant) -> String:
	return PublicBoard.shown_name(v) if v is String and (v as String).length() <= 60 else ""


static func _sound(d: Dictionary) -> Dictionary:
	if not (d.get("r") is String and (d["r"] as String).length() <= 20 and (d["r"] as String).is_valid_int() and _whole(d.get("d"), 1000000) and _whole(d.get("f"), 100)
			and _whole(d.get("dead"), 1000000) and _whole(d.get("all"), 10000) and d.get("p") is Array and d.get("x") is Array and d.get("s") is Dictionary and d.get("k") is Array
			and (d["p"] as Array).size() <= PEOPLE and (d["x"] as Array).size() <= WALL):
		return {}
	var people: Array = []
	for p: Variant in d["p"]:
		if not p is Array or (p as Array).size() != 4 or not _whole(p[1], 7) or not _whole(p[3], 1000000) or _line(p[0]) == "":
			return {}
		people.append({"name": _line(p[0]), "star": int(p[1]), "profession": _line(p[2]), "day": int(p[3])})
	var wall: Array = []
	for x: Variant in d["x"]:
		if not x is Array or (x as Array).size() != 3 or not _whole(x[1], 1000000) or not _whole(x[2], 1000000) or _line(x[0]) == "":
			return {}
		wall.append({"name": _line(x[0]), "floor": int(x[1]), "day": int(x[2])})
	var stands: Dictionary = {}
	for id: Variant in d["s"]:
		if CitadelState.rows().has(id) and _whole(d["s"][id], 20):
			stands[id] = int(d["s"][id])
	var week: Dictionary = {}
	var k: Array = d["k"]
	if k.size() == 4 and _whole(k[0], 1000000) and k[1] is String and _whole(k[2], 100000) and _whole(k[3], 5):
		week = {"week": int(k[0]), "outcome": str(k[1]), "seconds": int(k[2]), "stood": int(k[3])}
	var title: String = d["t"] if d.get("t") is String and HouseName.table().has(d["t"]) and d["t"] != "_order" else "quiet"
	return {"root": (d["r"] as String).to_int(), "day": int(d["d"]), "floor": int(d["f"]), "name": _line(d.get("n")), "world": _line(d.get("w")), "title": title, "people": int(d["all"]), "who": people,
		"dead": int(d["dead"]), "wall": wall, "stands": stands, "kept": 0, "weekly": week}


## The same seed has the same people behind the door. {name, here, there}: what became of whoever both houses have called.
static func compare(s: GameSession, other: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if int(other["root"]) != s.root:
		return out
	var fell: Dictionary = {}
	for x: Dictionary in other["wall"]:
		fell[x["name"]] = "Fell on %s, Day %d" % [SideDoors.name_of(int(x["floor"])), x["day"]] if int(x["floor"]) > 0 else "Died at home, Day %d" % int(x["day"])
	var there: Dictionary = {}
	for p: Dictionary in other["who"]:
		there[p["name"]] = "Alive, %d star%s" % [p["star"], "" if int(p["star"]) == 1 else "s"]
	there.merge(fell)
	for h: HeroData in s.heroes:
		if there.has(_line(h.hero_name)):
			out.append({"name": h.hero_name, "here": "Alive, %d star%s" % [h.star_rank, "" if h.star_rank == 1 else "s"], "there": there[_line(h.hero_name)]})
	for f: Dictionary in s.memorial.fallen:
		if there.has(_line(f["name"])):
			out.append({"name": f["name"], "here": "Fell on %s, Day %d" % [SideDoors.name_of(int(f["floor"])), f["day"]] if int(f["floor"]) > 0 else "Died at home, Day %d" % int(f["day"]), "there": there[_line(f["name"])]})
	return out
