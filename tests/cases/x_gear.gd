extends TestCase
## Quality told by shape and material: GearPlate.


func title() -> String:
	return "Gear: how good it is can be seen"


func run() -> void:
	var fine: Callable = func(w: Dictionary) -> int: return GearPlate.finish_of(w)
	same([fine.call({"quality": 0.85}), fine.call({"quality": 1.0}), fine.call({"quality": 1.2}), fine.call({"quality": 1.4}), fine.call({"quality": 1.4, "masterwork": true})],
		[GearPlate.WORN, GearPlate.PLAIN, GearPlate.GOOD, GearPlate.FINE, GearPlate.MASTER], "a better blade is on a better plate")
	same(fine.call({"quality": 1.5, "masterwork": true, "broken": true}), GearPlate.WORN, "a broken one is worn, however fine it was")
	same(fine.call({"quality": 1.1, "blueprint": true}), GearPlate.FINE, "one from a found plan is fine")
	same(fine.call({}), GearPlate.PLAIN, "something without a quality is plain, as in old saves")
	var shapes: Dictionary = {}
	var stuff: Dictionary = {}
	for f: int in GearPlate.NAMES.size():
		var s: PackedVector2Array = GearPlate.shape_of(f)
		shapes[s] = true
		stuff[GearPlate.STUFF[f][0]] = true
		check(not Geometry2D.triangulate_polygon(s).is_empty(), "%s can be drawn" % GearPlate.NAMES[f])
	same([shapes.size(), stuff.size()], [5, 5], "no two finishes share an outline or a material")
	var smith: HeroData = raid(93).heroes[0]
	var w: Dictionary = smith.weapon.duplicate(true)
	var p: GearPlate = GearPlate.make(smith.weapon, str(smith.weapon["kind"]), 36)
	same(smith.weapon, w, "looking at a weapon does not change it")
	p.free()
	same(LobbyLife.reason({"why": "nature", "who": "Night Owl"}), "In their nature: Night Owl.", "a reason that is a trait names the trait")
	same(LobbyLife.reason({"why": "nature", "who": ""}), "That is how they are.", "older saves, which did not write it down, still say something")
	var told: int = 0
	var bare: int = 0
	var s: GameSession = account(8161, 6)
	for i: int in 48:
		s.advance_hour()
		s.decision = {}
		for h: HeroData in s.heroes:
			if h.lately[-1]["why"] == "nature":
				told += 1
				bare += int(str(h.lately[-1]["who"]) == "" and not Nature.apart(h))
	check(told > 0 and bare == 0, "and at home it is always written down", "%d told, %d without a name" % [told, bare])
	finished = true
