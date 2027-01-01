class_name Looks extends RefCounted
## Kinds of faces, from data/looks.json. Nature rolls a face first and this pulls it towards one of them, some people further than
## others. HeroData.visual["look"] holds "grade/kind". Without one nothing changes, so people from older saves keep their face.


static func choose(slight: bool, rng: DeterministicStream) -> String:
	var t: Dictionary = Tables.table("looks")
	var roll: float = rng.randf01()
	var grade: String = "plain"
	for g: String in t["grades"]:
		roll -= float(t["grades"][g]["share"])
		if roll < 0.0:
			grade = g
			break
	return "%s/%s" % [grade, rng.pick((t["woman" if slight else "man"] as Dictionary).keys())]


## Which cut of that kind of hair, for new people. "" when there is only one.
static func cut(head: String, rng: DeterministicStream) -> String:
	var all: Array = Tables.table("looks")["cuts"].get(head.trim_prefix("head_"), [])
	return "" if all.is_empty() else str(rng.pick(all))


## Told apart from above: the colour of hair, the cut and the colour of cloth that the others at home wear least. Somebody keeps what
## they rolled as long as nobody has it, and then takes what is common where they come from before anything else. White and violet
## hair stay rare: whoever has it is known by it. Changes only what is seen.
static func apart(visual: Dictionary, others: Array[Dictionary], common: Dictionary, rng: DeterministicStream) -> void:
	for what: Array in [["hair", "hairs", 6, {4: 2.6, 5: 2.6}], ["cloth", "cloths", (Tables.table("worlds")["cloths"] as Array).size(), {}]]:
		var key: String = what[0]
		var best: int = int(visual.get(key, 0))
		var least: float = INF
		var from: int = rng.range_i(0, int(what[2]) - 1)
		for i: int in int(what[2]) + 1:
			var v: int = int(visual.get(key, 0)) if i == 0 else (from + i) % int(what[2])
			var dear: float = (0.0 if i == 0 else 0.4 if (common.get(what[1], []) as Array).has(v) else 1.2) + float((what[3] as Dictionary).get(v, 0.0)) * float(i > 0)
			for o: Dictionary in others:
				if int(o.get(key, -1)) == v:
					dear += 1.5 if (what[3] as Dictionary).has(v) else 0.0
					dear += 1.5 if str(o.get("head", "")) == str(visual.get("head", "")) else 1.0
					dear += 2.0 if key == "cloth" and int(o.get("hair", -1)) == int(visual.get("hair", 0)) else 0.0
			if dear < least - 0.001:
				least = dear
				best = v
		visual[key] = best


## The cut of these that fewest of the others have on a head of this kind.
static func cut_apart(visual: Dictionary, others: Array[Dictionary], rng: DeterministicStream) -> String:
	var all: Array = Tables.table("looks")["cuts"].get(str(visual.get("head", "")).trim_prefix("head_"), [])
	var out: String = cut(str(visual.get("head", "")), rng)
	var worn: Callable = func(c: String) -> int: return others.filter(func(o: Dictionary) -> bool: return str(o.get("cut", "")) == c).size()
	for c: String in rng.shuffled(all):
		if worn.call(c) < worn.call(out):
			out = c
	return out


static func shape(d: PackedByteArray, look: String, slight: bool, elder: bool, rng: DeterministicStream) -> void:
	var t: Dictionary = Tables.table("looks")
	var grade: Dictionary = t["grades"].get(look.get_slice("/", 0), {})
	var kind: Dictionary = (t["woman" if slight else "man"] as Dictionary).get(look.get_slice("/", 1), {})
	if grade.is_empty() or kind.is_empty():
		return
	var hold: float = grade["hold"]
	for g: String in kind["genes"]:
		var own: float = Dna.slide(d, g) / Dna.BORN
		Dna.put_slide(d, g, (lerpf(own, float(kind["genes"][g]), hold) + FaceGenes._bell(rng) * float(grade["drift"])) * Dna.BORN)
	Dna.put_slide(d, "heavy", lerpf(Dna.slide(d, "heavy"), float(kind["heavy"]), hold))
	Dna.put_much(d, "man", lerpf(Dna.much(d, "man"), rng.range_f(kind["man"][0], kind["man"][1]), hold))
	Dna.put_much(d, "strong", lerpf(Dna.much(d, "strong"), float(kind["strong"]), hold))
	Dna.put_much(d, "grace", rng.range_f(grade["grace"][0], grade["grace"][1]))
	Dna.put_pick(d, "frame", rng.pick(kind["frame"]))
	Dna.put_much(d, "frame_much", rng.range_f(0.2, 0.55))
	Dna.put_pick(d, "brow_kind", rng.pick(kind["brow_kind"]))
	Dna.put_pick(d, "lash", rng.pick(kind["lash"]))
	if not elder:                        # how old somebody is belongs to their life, but few are worn out on the first day
		Dna.put_much(d, "age", minf(Dna.much(d, "age"), float(grade["oldest"])))
		Dna.put_pick(d, "beard", rng.pick(kind["beard"]))
