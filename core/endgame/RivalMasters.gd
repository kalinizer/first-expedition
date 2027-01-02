class_name RivalMasters extends RefCounted
## 24 other Masters. Who they are comes from Stream 5, and what they reach by themselves is a function of the day, so the board is the same
## however often it is opened. What has happened between them and you comes on top and is saved, see RivalLife.

const COUNT: int = 24
const BOARD_FROM: int = 10               # floors cleared before a Master is told anything of the others


static func roster(root: int) -> Array[Dictionary]:
	var t: Dictionary = Tables.table("rivals")
	var kinds: Array = (t["doctrines"] as Dictionary).keys()
	var names: Dictionary = {}
	var out: Array[Dictionary] = []
	for i: int in COUNT:
		var rng: DeterministicStream = DeterministicStream.derive(root, "RIVALS", i)
		var kind: String = kinds[i % kinds.size()]
		var d: Dictionary = t["doctrines"][kind]
		var called: String = ""
		while called == "" or names.has(called):
			called = "%s%s" % [rng.pick(t["first"]), rng.pick(t["last"])]
		names[called] = true
		out.append({
			"index": i, "name": called, "doctrine": kind, "line": d["line"], "guild": rng.pick(t["guilds"]), "emblem": rng.range_i(0, 7),
			"base": rng.range_f(float(d["base"][0]), float(d["base"][1])), "rate": rng.range_f(float(d["rate"][0]), float(d["rate"][1])),
			"shape": float(d["shape"]), "good_week": rng.range_i(3, 9), "acts": d["acts"],
		})
	return out


## Never goes down. Every few days each of them has a good one.
static func renown_on(rival: Dictionary, day: int) -> int:
	var d: float = maxf(0.0, day - 1.0)
	return roundi(float(rival["base"]) + float(rival["rate"]) * pow(d, float(rival["shape"]))
		+ floorf(d / float(rival["good_week"])) * float(rival["rate"]))


## Gold a day for standing at this place on the board. The last place pays nothing, and from the middle
## up it stays the same: twice that paid for the whole base every morning without anybody going into the Tower (docs/research/economy_75.md).
static func stipend(rank: int) -> int:
	return mini(maxi(0, COUNT + 1 - rank) * int(Tables.economy("stipend_per_place")), int(Tables.economy("stipend_most")))


## Gems a week for standing there. Even the last place gets something for turning up.
static func prize(rank: int) -> int:
	return (int(Tables.economy("prize_per_place")) * maxi(1, COUNT + 2 - rank))


## What one of them will pay for an Attribute Stone today.
static func stone_price(root: int, day: int) -> int:
	return DeterministicStream.derive(root, "RIVALS", 1000 + day).range_i(22, 38) * 10


static func board(root: int, day: int, my_name: String, my_renown: int, more: Dictionary = {}) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [{"name": my_name, "doctrine": "You", "line": "", "guild": "", "emblem": -1, "renown": my_renown, "you": true}]
	for r: Dictionary in roster(root):
		rows.append({"name": r["name"], "doctrine": r["doctrine"], "line": r["line"], "guild": r["guild"], "emblem": r["emblem"],
			"renown": renown_on(r, day) + int(more.get(r["name"], 0)), "you": false})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["renown"] > b["renown"] if a["renown"] != b["renown"] else a["name"] < b["name"])
	for i: int in rows.size():
		rows[i]["rank"] = i + 1
	return rows


## What the others have been doing, newest first: {day, name, doctrine, text, gained}. A rival does something
## worth telling on the days their renown jumps, so the news and the board never disagree.
static func news(root: int, from_day: int, to_day: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all: Array[Dictionary] = roster(root)
	for day: int in range(to_day, maxi(1, from_day - 1), -1):
		for r: Dictionary in all:
			if (day - 1) % int(r["good_week"]) == 0:
				var nth: int = (day - 1) / int(r["good_week"]) + int(r["index"])
				out.append({"day": day, "name": r["name"], "doctrine": r["doctrine"], "text": r["acts"][nth % (r["acts"] as Array).size()],
					"gained": renown_on(r, day) - renown_on(r, day - 1)})
	return out


## One of a doctrine, the same one all week, so that a Master who writes twice is the same person.
## Of three doctrines it is somebody you know.
static func one_of(root: int, doctrine: String, day: int) -> Dictionary:
	for r: Dictionary in KnownMasters.three(root):
		if r["doctrine"] == doctrine:
			return r
	var fits: Array = roster(root).filter(func(r: Dictionary) -> bool: return r["doctrine"] == doctrine)
	return fits[DeterministicStream.derive(root, "RIVALS", 3000 + day / 7).range_i(0, fits.size() - 1)]
