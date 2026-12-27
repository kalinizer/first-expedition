class_name ForgeEngine extends RefCounted
## Weapons. The Master's timing sets the bonus, the smith's hands set the floor.

const THOUSAND_HAND: float = 0.85        # smiths this good make a masterwork far more often

const NAMES: Dictionary = {
	"sword": ["sword", "Iron Longsword"], "spear": ["spear", "Leaf Spear"], "axe": ["axe", "Bearded Axe"],
	"bow": ["bow", "Yew Bow"], "staff": ["staff", "Ember Staff"],
}


## heat: where the strike landed, 0 (edge of the bar) to 1 (dead centre). Below 0.35 misses the zone.
static func strike_bonus(heat: float) -> float:
	return 0.0 if heat < 0.35 else lerpf(0.10, 0.25, (heat - 0.35) / 0.65)


static func forge(kind: String, smith: HeroData, heat: float, shop_power: float, rng: DeterministicStream, blueprint: bool = false) -> Dictionary:
	var skill: float = float(smith.artisan_aptitudes.get("blacksmithing", 0)) / 100.0
	var quality: float = 1.10 + skill * 0.25 * shop_power + strike_bonus(heat)
	var gifted: bool = skill >= THOUSAND_HAND
	var masterwork: bool = rng.chance(0.05 + skill * 0.15 + smith.effect("forge_crit") + (0.15 if gifted else 0.0))
	if masterwork:
		quality += 0.15
	var plate: Dictionary = RuinEngine.table()["blueprints"][kind] if blueprint else {}
	if blueprint:
		quality += 0.10
	return {
		"name": ("Fine " if masterwork else "") + str(plate.get("name", NAMES[kind][1])), "kind": kind, "look": NAMES[kind][0],
		"mark": "Forged by " + smith.given_name(), "masterwork": masterwork, "blueprint": blueprint,
		"effects": (plate.get("effects", {}) as Dictionary).duplicate(),
		"quality": quality, "maker": smith.hero_name, "history": "", "bosses": 0, "durability": 100.0,
	}
