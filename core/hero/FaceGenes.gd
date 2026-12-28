class_name FaceGenes extends RefCounted
## What somebody looks like, as numbers. The pixel figure decides hair, colours and build; the face seed decides everything it is
## too small to show. Most features stay near the middle and two are pushed far: those are what you would know them by.

const FEATURES: Array[String] = ["long", "jaw", "chin", "cheek", "nose", "nose_wide", "mouth", "lips", "eyes", "gap", "tilt", "brow", "brow_thick", "wide", "fore"]
const LOUD: Array[String] = ["long", "jaw", "nose", "cheek", "eyes", "brow_thick", "chin", "wide"]
const FRINGES: Array[String] = ["open", "curtain", "side", "blunt", "choppy", "strand"]
const SLIGHT: Array[String] = ["long", "pony", "bun", "braid", "bob"]
const ENOUGH: float = 4.0            # two people nearer than this look like relatives at the size of a card
const TRIES: int = 24


## The seed kept in a save. People from before there was one get theirs from what the save does hold.
static func seed_of(visual: Dictionary) -> int:
	if visual.has("face"):
		return int(visual["face"])
	return DeterministicStream._shr(DeterministicStream.hash_text("%s/%s/%s/%s/%s" % [visual.get("head", ""), visual.get("skin", 0), visual.get("hair", 0),
		visual.get("cloth", 0), visual.get("trim", 0)]), 34)


static func of(visual: Dictionary) -> Dictionary:
	var number: int = seed_of(visual)
	var rng: DeterministicStream = DeterministicStream.derive(number, "FACE", 0)
	var head: String = str(visual.get("head", "head_crop")).trim_prefix("head_")
	var slight: bool = SLIGHT.has(head)
	var g: Dictionary = {"seed": number, "head": head, "slight": slight}
	for f: String in FEATURES:
		g[f] = _bell(rng) * 0.5
	g["jaw"] += -0.25 if slight else 0.40
	g["nose_wide"] += -0.15 if slight else 0.2
	g["brow_thick"] += -0.25 if slight else 0.40
	g["eyes"] += 0.10 if slight else -0.35
	g["lips"] += 0.1 if slight else -0.35
	g["build"] = _bell(rng) * 0.5 + (-0.35 if slight else 0.3)
	g["age"] = 0.0
	var years: float = rng.randf01()
	if years > 0.52:
		g["age"] = 0.35 if years < 0.74 else 0.6 if years < 0.90 else 1.0
	if head in ["beard", "bald"]:
		g["age"] = maxf(g["age"], 0.6)
	g["turn"] = rng.range_f(-0.36, 0.10)                  # which way they face, in radians from the usual three quarters
	g["flip"] = rng.chance(0.42)
	g["lean"] = _bell(rng) * 4.0
	g["nod"] = _bell(rng) * 0.5
	g["part"] = rng.pick([-1.0, -0.8, -0.4, 0.15, 0.45])
	g["fringe"] = rng.pick(FRINGES)
	g["fringe_long"] = rng.randf01()
	g["wave"] = rng.randf01()
	g["length"] = rng.randf01()
	g["thick"] = rng.range_f(0.8, 1.2)
	g["iris"] = rng.range_i(0, 7)
	g["tint"] = rng.range_f(-0.10, 0.10)
	g["beard"] = "full" if head == "beard" else "" if slight else str(rng.pick(["", "", "", "stubble", "stubble", "goatee", "tache", "short"]))
	g["mole"] = rng.range_i(0, 4) if rng.chance(0.22) else -1
	g["rest_brow"] = _bell(rng) * 9.0 - 1.0                # the face they make when they make none
	g["rest_curve"] = _bell(rng) * 0.8
	g["rest_open"] = _bell(rng) * 0.16
	g["earring"] = rng.chance(0.2)
	g["wear"] = rng.pick(["collar", "collar", "scarf", "open", "wrap"])
	g["strap"] = rng.chance(0.45)
	var loud: Array = rng.shuffled(LOUD)
	for i: int in 2:
		var way: float = -1.0 if float(g[loud[i]]) < 0.0 else 1.0
		g[loud[i]] = way * rng.range_f(0.75, 1.0)
	for f: String in FEATURES:
		g[f] = clampf(g[f], -1.0, 1.0)
	return g


## About -1 to 1, mostly near 0.
static func _bell(rng: DeterministicStream) -> float:
	return (rng.randf01() + rng.randf01() + rng.randf01()) / 1.5 - 1.0


## How different two people look. The figure counts as much as the face.
static func apart(a: Dictionary, b: Dictionary) -> float:
	var x: Dictionary = of(a)
	var y: Dictionary = of(b)
	var d: float = 0.0
	d += 1.5 * float(a.get("head") != b.get("head")) + 1.5 * float(a.get("hair") != b.get("hair")) + 1.0 * float(a.get("skin") != b.get("skin"))
	for k: String in ["beard", "age", "fringe", "flip"]:
		d += 0.5 * float(x[k] != y[k])
	for f: String in LOUD:
		d += clampf(absf(float(x[f]) - float(y[f])) - 0.4, 0.0, 1.0)
	return d


## The mark they came with. Old saves have none written down and keep the one the sprites gave them.
static func mark_for(number: int) -> String:
	var rng: DeterministicStream = DeterministicStream.derive(number, "FACE", 9)
	return str(rng.pick(["mark_scar", "mark_freckles", "mark_freckles", "mark_paint", "mark_patch", "mark_burn", "mark_ink"])) if rng.chance(0.45) else ""


## A face for somebody new that nobody already here is wearing. The same people in the house always give the same answer.
static func settle(visual: Dictionary, first: int, others: Array[Dictionary]) -> int:
	var best: int = first
	var best_far: float = -1.0
	var trial: Dictionary = visual.duplicate()
	for i: int in TRIES:
		var number: int = DeterministicStream._shr(DeterministicStream.mix(first + i * DeterministicStream.GAMMA), 34)
		trial["face"] = number
		var near: float = 99.0
		for o: Dictionary in others:
			near = minf(near, apart(trial, o))
		if near > best_far:
			best = number
			best_far = near
		if near >= ENOUGH:
			break
	return best
