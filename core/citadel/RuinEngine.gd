class_name RuinEngine extends RefCounted
## Three seeded ruins under the terraces. state holds only what has changed, so an untouched account
## saves nothing: {site id: {state, labour, uses, rested_until}}.

const BURIED: String = "buried"
const DIGGING: String = "digging"
const OPEN: String = "open"


static func table() -> Dictionary:
	return Tables.table("ruins")


static func row(id: String) -> Dictionary:
	for r: Dictionary in table()["sites"]:
		if r["id"] == id:
			return r
	return {}


static func fresh() -> Dictionary:
	return {"state": BURIED, "labour": 0.0, "uses": 0, "rested_until": 0}


## Hours of digging one hour of this person is worth.
static func labour_of(h: HeroData, able: float) -> float:
	return able * (0.6 + h.strength * 0.02 + float(h.artisan_aptitudes.get("carpentry", 0)) * 0.004
		+ (0.4 if h.profession in ["Miner", "Siege Engineer"] else 0.0))


## Which weapon kinds the forge's plates teach, in the order this account finds them.
static func plate_order(root: int) -> Array:
	return DeterministicStream.derive(root, "DIG", 1).shuffled((table()["blueprints"] as Dictionary).keys())
