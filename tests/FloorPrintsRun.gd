class_name FloorPrintsRun extends RefCounted
## The body of tests/FloorPrints.gd, apart because it names project classes.

## What came later than the builds that are compared. Left out of the number, or everything would differ by its name alone.
const LATER: Array[String] = ["cold", "weather", "hearths", "ice", "winter"]


func run(a: PackedStringArray) -> void:
	var floors: int = int(a[0]) if a.size() > 0 else 20
	var seeds: int = int(a[1]) if a.size() > 1 else 4
	for f: int in range(1, floors + 1):
		var ground: String = ""
		for root: int in range(1, 41):
			for diff: String in ["Standard", "Hardcore", "Unmeasurable"]:
				for airs: bool in [false, true]:
					ground += _of(TowerGenerator.blueprint(root, f, diff, airs, "", airs))
			ground += str(TowerWorld.row(root, f))
		for id: String in TowerGenerator.missions_of(f):
			ground += _of(TowerGenerator.blueprint(7, f, "Standard", true, id))
		print("GROUND %d %s" % [f, ground.sha256_text().left(16)])
	for f: int in range(1, floors + 1):
		for n: int in seeds:
			var s: GameSession = TestCase.account(900 + n)
			TestCase.calm(s)
			s.floors_cleared = f - 1
			for h: HeroData in s.heroes:
				TestCase.raise_to(h, int(Tables.table("floors_1_20")["floors"][str(f)].get("level", 6)))
				h.stress = 10.0
			s.start_expedition(f, TestCase.ids(s), s.heroes[0].hero_id)
			while s.raid.outcome == "" and s.raid.ticks < 9000:
				s.raid.tick()
			print("FIGHT %d %d %s %d %s" % [f, n, s.raid.outcome, s.raid.ticks, str(_without(s.raid.to_dict())).sha256_text().left(16)])


func _of(b: FloorBlueprint) -> String:
	var out: String = ""
	for p: Dictionary in b.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not LATER.has(p["name"]):
			out += "%s=%s;" % [p["name"], b.get(p["name"])]
	return out


static func _without(v: Variant) -> Variant:
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _without(x))
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in v:
			if not LATER.has(str(k)):
				out[k] = _without(v[k])
		return out
	return v
