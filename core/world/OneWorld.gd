class_name OneWorld extends RefCounted
## One seed is one whole world, and everybody an account ever summons comes out of it. Its languages, lands, towns,
## customs, sides and ending are put together here from the seed, so there is no list of worlds to run out of.
## Rebuilt on load, never saved. A town is a DimensionData: whoever comes from the same town is a compatriot, as people
## from the same dying world were before. The towns fall one after another, land by land.

const LANDS_MIN: int = 4
const LANDS_MAX: int = 6
const TOWNS_MIN: int = 34
const TOWNS_MAX: int = 60
const FIRST_DAY: int = 20            # when the first town goes, and the last
const LAST_DAY: int = 400


static func _table() -> Dictionary:
	return Tables.table("one_world")


## What can be said about a world without building it: {name, number, end}. Rival Masters each have one.
static func glimpse(root: int) -> Dictionary:
	var tongue: Dictionary = _tongue(DeterministicStream.derive(root, "ONE_WORLD", 1))
	var rng: DeterministicStream = DeterministicStream.derive(root, "ONE_WORLD", 0)
	return {"name": _name(tongue, rng, rng.range_i(1, 2)), "number": rng.range_i(104, 9999999), "end": rng.pick((_table()["ends"] as Dictionary).keys())}


## {name, number, end, end_text, blame, magic, price, greeting, dead, never, crown, risen, arms, ways, capital, lands: [{name, word, towns}], towns: Array[DimensionData]}
static func generate(root: int) -> Dictionary:
	var t: Dictionary = _table()
	var w: Dictionary = glimpse(root)
	var tongue: Dictionary = _tongue(DeterministicStream.derive(root, "ONE_WORLD", 1))
	var rng: DeterministicStream = DeterministicStream.derive(root, "ONE_WORLD", 2)
	for k: String in ["blame", "magic", "price", "greeting", "dead"]:
		w[k] = rng.pick(t[k])
	w["never"] = rng.pick(t["never_done"])
	w["crown"] = rng.pick(t["crowns"])
	w["risen"] = rng.pick(t["risen"])
	w["arms"] = rng.shuffled(Tables.table("heroes")["weapons"].keys()).slice(0, 2)
	w["people"] = Peoples.of(root)       # and what its builders and fighters were like
	w["arms"] = w["people"]["arms"]
	w["ways"] = rng.shuffled(Traits.common()).slice(0, 3)

	# How its people look: neighbouring colours, so lands differ and still belong together
	var middle: int = rng.range_i(1, 4)
	var hairs: Array = rng.shuffled([0, 0, 1, 1, 2, 3, 4, 5]).slice(0, 4)
	var cloths: Array = rng.shuffled(range((Tables.table("worlds")["cloths"] as Array).size())).slice(0, 5)

	var used: Dictionary = {w["name"]: true}
	var lands: Array[Dictionary] = []
	var towns: Array[DimensionData] = []
	var kinds: Array = rng.shuffled(t["lands"]).slice(0, rng.range_i(LANDS_MIN, LANDS_MAX))
	var many: int = rng.range_i(TOWNS_MIN, TOWNS_MAX)
	var known: Array = rng.shuffled(t["known"])
	for i: int in kinds.size():
		var row: Dictionary = kinds[i]
		var speech: Dictionary = _speech(tongue, rng)
		speech["skins"] = [middle, clampi(middle + rng.range_i(-1, 1), 0, 5), clampi(middle + rng.range_i(-1, 1), 0, 5)]
		speech["hairs"] = [rng.pick(hairs), rng.pick(hairs), hairs[0]]
		speech["cloths"] = rng.shuffled(cloths).slice(0, 3)
		var land: Dictionary = {"kind": row["kind"], "name": "%s %s" % [_fresh(tongue, rng, used, 1), row["kind"]], "word": "%s, known %s" % [row["word"], known[i]], "towns": []}
		lands.append(land)
		# Each land has its stretch of days, so the end walks across the map
		var from: float = lerpf(FIRST_DAY, LAST_DAY, float(i) / kinds.size())
		var to: float = lerpf(FIRST_DAY, LAST_DAY, float(i + 1) / kinds.size())
		var count: int = many / kinds.size() + int(i < many % kinds.size())
		for n: int in count:
			var d: DimensionData = DimensionData.new()
			d.dimension_id = int(w["number"]) * 100 + towns.size() + 1
			d.world_name = _fresh(tongue, rng, used, rng.range_i(1, 2), str(rng.pick(speech["w2"])))
			d.land = "the " + str(land["name"])
			d.speech = speech
			d.jobs = row["jobs"]
			d.collapse_clock_ticks = roundi(rng.range_f(from, to) * 24.0)
			(land["towns"] as Array).append(d)
			towns.append(d)
	w["capital"] = ((lands[0]["towns"] as Array)[0] as DimensionData).world_name
	w["lands"] = lands
	w["towns"] = towns
	w["end_text"] = str(t["ends"][w["end"]]).format({"capital": w["capital"], "years": rng.pick(t["years"]), "land": lands[0]["name"]})
	var then: String = str(rng.pick(t["then"])).format({"capital": w["capital"], "land": lands[0]["name"], "world": w["name"]})
	w["then"] = then.left(1).to_upper() + then.substr(1) + "."
	for d: DimensionData in towns:
		_belong(d, w, rng)
	return w


static func _belong(d: DimensionData, w: Dictionary, rng: DeterministicStream) -> void:
	d.whole = w["name"]
	d.number = w["number"]
	d.culture = "own"
	d.magic_system = w["magic"]
	d.catastrophe_type = w["end"]
	d.catastrophe_text = w["end_text"]
	d.naming_phonemes = PackedStringArray(d.speech["a"])
	d.arms = w["arms"]
	d.ways = w["ways"]
	d.palette_lut_seed = rng.next_u64()


## The settlement's own ground: what is left of the capital. Those who slept under it are from there.
static func ground(root: int, w: Dictionary) -> Dictionary:
	var home: Dictionary = HomeWorld.generate(root, {})
	var d: DimensionData = home["world"]
	d.dimension_id = w["number"]
	d.world_name = w["capital"]
	d.land = "the " + str(w["lands"][0]["name"])
	d.speech = ((w["towns"] as Array)[0] as DimensionData).speech
	_belong(d, w, DeterministicStream.derive(root, "ONE_WORLD", 3))
	home["dimension"] = w["number"]
	return home


## How many of its lands still have a town in them.
static func standing(s: GameSession) -> int:
	var n: int = 0
	for l: Dictionary in s.world["lands"]:
		n += int((l["towns"] as Array).any(func(d: DimensionData) -> bool: return not s.collapsed.has(d.dimension_id)))
	return n


## Said once to a new account: where everybody here will be from.
static func begin(s: GameSession) -> void:
	if s.one_world:
		s.say(str(WhyUs.table()["begin"]).format({"world": s.world["name"]}))


## Which side of its last quarrel somebody stood on.
static func side(w: Dictionary, polarity: String) -> String:
	match polarity:
		"Loyalist":
			return "Stood by %s" % w["crown"]
		"Rebel":
			return "Rose with %s" % w["risen"]
	return "Sent away before the end"


# ------------------------------------------------------------------ language

## The sounds a whole world uses.
static func _tongue(rng: DeterministicStream) -> Dictionary:
	var s: Dictionary = _table()["sounds"]
	var plain: Array = rng.shuffled(rng.shuffled(s["common"]).slice(0, rng.range_i(6, 8)) + rng.shuffled(s["seldom"]).slice(0, rng.range_i(1, 2)))
	return {
		"plain": plain,
		"starts": plain + rng.shuffled(s["joined"]).slice(0, rng.range_i(0, 3)) + rng.shuffled(s["rare"]).slice(0, rng.range_i(0, 2)),
		"vowels": rng.shuffled(s["vowels"]).slice(0, rng.range_i(3, 4)) + rng.shuffled(s["long"]).slice(0, rng.range_i(0, 2)),
		"soft": rng.shuffled(s["soft_ends"]).slice(0, rng.range_i(2, 3)),
		"ends": rng.shuffled(s["soft_ends"]).slice(0, 2) + rng.shuffled(s["hard_ends"]).slice(0, rng.range_i(1, 3)),
		"closed": rng.range_f(0.15, 0.6),
		"bare": rng.range_f(0.05, 0.3),
		"family": rng.pick(_table()["family"]),
		"of": rng.pick(_table()["of"]), "tail": "%s%s" % [rng.pick(plain), rng.pick(s["vowels"])],
	}


## One of a list, the front of it far more often. Every real language has sounds it cannot leave alone.
static func _often(list: Array, rng: DeterministicStream) -> String:
	return str(list[mini(list.size() - 1, int(pow(rng.randf01(), 1.5) * list.size()))])


static func _first(l: Dictionary, rng: DeterministicStream) -> String:
	return ("" if rng.chance(l["bare"]) else _often(l["starts"], rng)) + _often(l["vowels"], rng) + (_often(l["soft"], rng) if rng.chance(l["closed"]) else "")


static func _middle(l: Dictionary, rng: DeterministicStream) -> String:
	return _often(l["plain"], rng) + _often(l["vowels"], rng)


static func _last(l: Dictionary, rng: DeterministicStream) -> String:
	return _middle(l, rng) + (_often(l["ends"], rng) if rng.chance(0.6) else "")


## Can be said, and does not say something else.
static func clean(text: String) -> bool:
	var low: String = text.to_lower().replace(" ", "").replace("-", "")
	for bad: String in _table()["never"]:
		if low.contains(bad):
			return false
	var vowels: int = 0
	var others: int = 0
	for i: int in low.length():
		if "aeiouy".contains(low[i]):
			vowels += 1
			others = 0
		else:
			others += 1
			vowels = 0
		if vowels > 2 or others > 3 or (i > 1 and low[i] == low[i - 1] and low[i] == low[i - 2]):
			return false
	var half: int = low.length() / 2
	return low.length() >= 3 and not (low.length() % 2 == 0 and low.left(half) == low.right(half))      # and is no baby talk


## Never gives up: after a while it drops the ending it was asked for, and at last its standards.
static func _name(l: Dictionary, rng: DeterministicStream, middle: int, ending: String = "") -> String:
	var out: String = ""
	for i: int in 300:
		out = _first(l, rng)
		for k: int in middle - 1:
			out += _middle(l, rng)
		out += ending if ending != "" and i < 60 else _last(l, rng)
		if clean(out) and out.length() >= 4 and out.length() <= 8 + middle * 2:
			break
	return out.capitalize()


static func _fresh(l: Dictionary, rng: DeterministicStream, used: Dictionary, middle: int, ending: String = "") -> String:
	var out: String = ""
	var tries: int = 0
	while out == "" or used.has(out):
		out = _name(l, rng, middle + tries / 40, ending if tries < 30 else "")
		tries += 1
	used[out] = true
	return out


static func _some(count: int, make: Callable) -> Array:
	var out: Array = []
	var tries: int = 0
	while out.size() < count and tries < 400:
		tries += 1
		var one: String = make.call()
		if not out.has(one):
			out.append(one)
	return out


## How one land speaks it: its own favourites among the same sounds.
static func _speech(l: Dictionary, rng: DeterministicStream) -> Dictionary:
	var a: Array = _some(14, func() -> String: return _first(l, rng).capitalize())
	var b: Array = _some(10, func() -> String: return _last(l, rng))
	var f1: Array = _some(12, func() -> String: return _first(l, rng).capitalize())
	var f2: Array = _some(9, func() -> String: return _last(l, rng))
	if l["family"] == "of":
		f1 = f1.map(func(x: String) -> String: return str(l["of"]) + x)
	elif l["family"] == "son":
		f2 = f2.map(func(x: String) -> String: return x + "-" + str(l["tail"]))
	var middle: Array = ["", ""] + _some(4, func() -> String: return _middle(l, rng))
	return {"id": "own", "a": a, "m": middle, "b": b, "f1": f1, "f2": f2, "w1": a, "w2": _some(4, func() -> String: return _last(l, rng))}
