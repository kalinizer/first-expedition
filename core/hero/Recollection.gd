class_name Recollection extends RefCounted
## What somebody remembers of the life before the summons. The seal is origin_memory, and each step of it gives back one thing:
## the place, then a person, then the side they were on. Nothing is stored: the same person always remembers the same.

const PARTS: Array[String] = ["home", "family", "crown"]


## How many of the three have come back.
static func open_count(h: HeroData) -> int:
	var n: int = 0
	for at: float in Tables.table("recollections")["at"]:
		n += int(h.origin_memory + 0.0001 >= at)
	return n


static func known(h: HeroData, world: DimensionData) -> Array[String]:
	var out: Array[String] = []
	for i: int in open_count(h):
		out.append(line(h, world, i))
	return out


static func line(h: HeroData, world: DimensionData, part: int) -> String:
	var t: Dictionary = Tables.table("recollections")
	var key: String = [world.catastrophe_type, h.trauma, h.faction_polarity][part]
	var ways: Array = (t[PARTS[part]] as Dictionary).get(key, (Tables.table("one_world")["home"] as Dictionary).get(key, t[PARTS[part] + "_other"]))
	var rng: DeterministicStream = DeterministicStream.derive(DeterministicStream.hash_text(h.hero_id), "RECALL", part)
	return str(rng.pick(ways)).format({"who": MultiverseGenerator.person_name(world, rng).get_slice(" ", 0), "given": h.given_name(),
		"world": world.of_world(), "work": h.profession.to_lower()})


## A secret is kept until they trust you with it, or until they have remembered everything anyway.
static func ready_to_tell(h: HeroData) -> bool:
	return h.artisan_lineage_hook != "" and not h.feats.has("secret_told") and (h.loyalty >= 70.0 or open_count(h) == PARTS.size())


static func secret_effect(h: HeroData) -> String:
	for s: Dictionary in Tables.table("heroes")["secrets"]:
		if s["id"] == h.artisan_lineage_hook:
			return str(s.get("does", ""))
	return ""
