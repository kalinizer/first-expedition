class_name GiftEngine extends RefCounted
## What a gift is worth to one person. Taste is one of four tags. The nearest other taste likes the
## same things half as much, and everything else is a polite thank you.


static func table() -> Dictionary:
	return Tables.table("gifts")


static func row(gift_id: String) -> Dictionary:
	for g: Dictionary in table()["gifts"]:
		if g["id"] == gift_id:
			return g
	return {}


static func reaction(h: HeroData, gift: Dictionary) -> String:
	if gift["tag"] == h.taste:
		return "loved"
	return "liked" if table()["likes"][h.taste] == gift["tag"] else "cold"


## Changes the hero and says what came of it: {reaction, loyalty, unlocked, line}.
static func give(h: HeroData, gift: Dictionary, day: int, rng: DeterministicStream) -> Dictionary:
	var how: String = reaction(h, gift)
	var worth: float = float(gift["loyalty"]) * {"loved": 1.0, "liked": 0.5, "cold": 0.1}[how]
	var before: float = h.favorability
	h.last_gift_day = day
	h.add_loyalty(worth)
	h.add_stress(-worth * 0.5)
	h.favorability = minf(100.0, h.favorability + worth * 1.5)
	var unlocked: String = ""
	if how == "loved" and not h.taste_known:
		h.taste_known = true
		unlocked = "Taste: %s" % h.taste
	var opens: float = float(table()["reveal_trait_at"])
	if before < opens and h.favorability >= opens:
		var others: Array = Traits.common().filter(func(t: String) -> bool: return Traits.fits(h, t))
		var found: String = rng.pick(others)
		h.personality_traits.append(found)
		h.trait_known = true
		unlocked = "Trait: %s" % found
	var devoted: float = float(table()["devoted_at"])
	if before < devoted and h.favorability >= devoted and not h.has_trait("Loyal"):
		h.personality_traits.erase("Disillusioned")
		h.personality_traits.append("Loyal")
		unlocked = "Trait: Loyal"
	var ways: Array = table()["lines"][how]
	h.add_feat("gifts")
	var line: String = str(ways[(int(h.feats["gifts"]) + h.summon_index) % ways.size()]) % h.given_name()
	return {"reaction": how, "loyalty": worth, "unlocked": unlocked, "line": line}
