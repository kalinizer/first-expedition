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
