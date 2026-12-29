class_name EngravingData extends RefCounted
## What is cut into somebody: data/engravings.json. A grade, what it gives, and from grade B on what it takes for as long as they live.
## effects are read through HeroData.effect(), life through Traits.sum() and Traits.times(), both only while it is awake.

const GRADES: Array[String] = ["C", "B", "A", "S"]

var id: String
var display_name: String
var grade: String
var text: String
var price: String                    # what it takes, "" when it asks for nothing
var effects: Dictionary              # what it gives in a fight. The price is not in here, see adds()


static func table() -> Dictionary:
	return Tables.table("engravings")


static func find(engraving_id: String) -> EngravingData:
	var row: Dictionary = table()["engravings"].get(engraving_id, {})
	if row.is_empty():
		return null
	var e: EngravingData = EngravingData.new()
	e.id = engraving_id
	e.display_name = row["name"]
	e.grade = row["grade"]
	e.text = row["text"]
	e.price = str((row.get("price", {}) as Dictionary).get("text", ""))
	e.effects = row.get("effects", {})
	return e


## What an awake one adds to an effect, gift and price together.
static func adds(h: HeroData, key: String) -> float:
	if not h.engraving_awake:
		return 0.0
	var both: Array[float] = _read(h, "effects", key, 0.0)
	return both[0] + both[1]


## The same for the daily numbers that are added up, and for those that are multiplied.
static func life_sum(h: HeroData, key: String) -> float:
	if not h.engraving_awake:
		return 0.0
	var both: Array[float] = _read(h, "life", key, 0.0)
	return both[0] + both[1]


static func life_times(h: HeroData, key: String) -> float:
	if not h.engraving_awake:
		return 1.0
	var both: Array[float] = _read(h, "life", key, 1.0)
	return both[0] * both[1]


## At six stars it has taken all it is going to take.
static func paid(h: HeroData) -> bool:
	return h.star_rank >= int(table()["paid_at"])


static func price_of(h: HeroData) -> String:
	return "" if paid(h) or h.dormant_engraving == "" else find(h.dormant_engraving).price


## [from the gift, from the price]
static func _read(h: HeroData, part: String, key: String, none: float) -> Array[float]:
	var row: Dictionary = table()["engravings"].get(h.dormant_engraving, {})
	return [float((row.get(part, {}) as Dictionary).get(key, none)),
		none if paid(h) else float(((row.get("price", {}) as Dictionary).get(part, {}) as Dictionary).get(key, none))]


## How many things about them make this one likely.
static func fit(h: HeroData, engraving_id: String) -> int:
	var fits: Dictionary = table()["engravings"][engraving_id].get("fits", {})
	var hand: String = ""
	for trade: String in h.artisan_aptitudes:
		if hand == "" or int(h.artisan_aptitudes[trade]) > int(h.artisan_aptitudes[hand]):
			hand = trade
	return int((fits.get("trauma", []) as Array).has(h.trauma)) + int((fits.get("weapon", []) as Array).has(h.weapon.get("kind", ""))) \
		+ int((fits.get("trade", []) as Array).has(hand)) + h.personality_traits.filter(func(t: String) -> bool: return (fits.get("trait", []) as Array).has(t)).size()


## {engraving id: chance, adding up to 1}. grades says how much of it goes to each grade, who they are decides inside a grade.
static func chances(h: HeroData, grades: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var whole: float = 0.0
	for g: String in grades:
		whole += float(grades[g])
	for g: String in grades:
		var weights: Dictionary = {}
		var sum: float = 0.0
		for e: String in table()["engravings"]:
			if table()["engravings"][e]["grade"] == g:
				weights[e] = pow(float(table()["lean"]), fit(h, e))
				sum += float(weights[e])
		for e: String in weights:
			out[e] = float(weights[e]) / sum * float(grades[g]) / whole
	return out


## One of them, for this person. Always exactly one draw.
static func choose(h: HeroData, grades: Dictionary, rng: DeterministicStream) -> String:
	var odds: Dictionary = chances(h, grades)
	var at: float = rng.randf01()
	for e: String in odds:
		at -= float(odds[e])
		if at < 0.0:
			return e
	return odds.keys()[-1]


## What may be asleep in anybody who arrives.
static func dormant_shares() -> Dictionary:
	var out: Dictionary = {}
	for g: String in GRADES:
		out[g] = float(table()["grades"][g]["share"])
	return out


static func stronger_or_same(a: String, b: String) -> bool:
	return GRADES.find(a) >= GRADES.find(b)
