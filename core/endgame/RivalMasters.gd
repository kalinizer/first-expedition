class_name RivalMasters extends RefCounted
## 24 other Masters. Nothing about them is simulated or saved: who they are comes from Stream 5, and
## their renown is a function of the day, so the board is the same however often it is opened.

const COUNT: int = 24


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
			"shape": float(d["shape"]), "good_week": rng.range_i(3, 9),
		})
	return out


## Never goes down. Every few days each of them has a good one.
static func renown_on(rival: Dictionary, day: int) -> int:
	var d: float = maxf(0.0, day - 1.0)
	return roundi(float(rival["base"]) + float(rival["rate"]) * pow(d, float(rival["shape"]))
		+ floorf(d / float(rival["good_week"])) * float(rival["rate"]))


## Gold a day for standing at this place on the board. The last place pays nothing.
static func stipend(rank: int) -> int:
	return maxi(0, COUNT + 1 - rank) * int(Tables.economy("stipend_per_place"))


## Gems a week for standing there. Even the last place gets something for turning up.
static func prize(rank: int) -> int:
	return (int(Tables.economy("prize_per_place")) * maxi(1, COUNT + 2 - rank))


## What one of them will pay for an Attribute Stone today.
static func stone_price(root: int, day: int) -> int:
	return DeterministicStream.derive(root, "RIVALS", 1000 + day).range_i(22, 38) * 10


static func board(root: int, day: int, my_name: String, my_renown: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [{"name": my_name, "doctrine": "You", "line": "", "guild": "", "emblem": -1, "renown": my_renown, "you": true}]
	for r: Dictionary in roster(root):
		rows.append({"name": r["name"], "doctrine": r["doctrine"], "line": r["line"], "guild": r["guild"], "emblem": r["emblem"],
			"renown": renown_on(r, day), "you": false})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["renown"] > b["renown"] if a["renown"] != b["renown"] else a["name"] < b["name"])
	for i: int in rows.size():
		rows[i]["rank"] = i + 1
	return rows
