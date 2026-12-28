extends TestCase
## Painted portraits: everybody can be drawn in every mood, nobody new looks like somebody already here, the same person always
## comes out the same, and the face follows real state.


func title() -> String:
	return "Portraits: every head, outfit and mood, no lookalikes, the same person twice, expressions from state"


func run() -> void:
	var bad: Array[String] = []
	var i: int = 0
	for head: String in Tables.table("heroes")["heads"]:
		for body: String in ["tunic", "coat", "leather", "robe", "mail", "plate", "dress"]:
			i += 1
			var v: Dictionary = {"head": "head_" + head, "body": "body_" + body, "skin": i % 6, "hair": i % 6, "cloth": i % 8, "trim": i % 4, "main": "main_sword", "off": "", "face": i * 7919}
			var s: FaceSketch = FaceSketch.make(v, 1 + i % 5, Portrait.EXPRESSIONS[i % 8], {"scars": i % 5, "bandage": i % 9 == 0})
			if not _sound(s):
				bad.append("%s in %s" % [head, body])
	same(bad, [] as Array[String], "every head in every outfit is drawn whole")
	var strange: Dictionary = {"head": "head_nobody_drew", "body": "body_nothing", "skin": 99, "hair": -3, "cloth": 40, "trim": 9, "main": "main_sword", "off": ""}
	check(_sound(FaceSketch.make(strange, 1, "no such mood")), "unknown looks still give a whole person")
	var s1: GameSession = account(4812, 12)
	var one: Dictionary = s1.heroes[0].visual
	same(FaceSketch.make(one, 2, "sad").paint_points, FaceSketch.make(one.duplicate(), 2, "sad").paint_points, "the same person is drawn the same way twice")
	check(FaceSketch.make(one, 2, "sad").paint_points != FaceSketch.make(one, 2, "happy").paint_points, "and moods differ")
	var closest: float = 99.0
	for a: int in s1.heroes.size():
		for b: int in a:
			closest = minf(closest, FaceGenes.apart(s1.heroes[a].visual, s1.heroes[b].visual))
	check(closest >= FaceGenes.ENOUGH * 0.75, "twelve recruits, and no two could be taken for each other", str(closest))
	var again: GameSession = account(4812, 12)
	same(again.heroes[7].visual, s1.heroes[7].visual, "the same account gives the same faces")
	var old: Dictionary = one.duplicate()
	old.erase("face")
	old.erase("mark")
	check(FaceGenes.seed_of(old) == FaceGenes.seed_of(old.duplicate()) and _sound(FaceSketch.make(old, 1, "neutral")), "a save from before faces were written down still has one")
	var plain: int = FaceSketch.make(one, 1, "neutral").paint_points.size()
	check(FaceSketch.make(one, 1, "neutral", {"scars": 2}).paint_points.size() > plain, "wounds that closed badly show")
	var h: HeroData = account(4812, 1).heroes[0]
	h.loyalty = 60.0
	h.stress = 10.0
	h.composure = 50.0
	h.sanity = 100.0
	h.fatigue = 10.0
	same(Portrait.expression_of(h), "neutral", "somebody rested and unhurt looks neutral")
	h.fatigue = 90.0
	same(Portrait.expression_of(h), "exhausted", "tired shows")
	h.fatigue = 10.0
	h.loyalty = 10.0
	same(Portrait.expression_of(h), "angry", "resentment shows")
	h.loyalty = 90.0
	same(Portrait.expression_of(h), "happy", "trust and calm show")
	h.stress = 95.0
	same(Portrait.expression_of(h), "afraid", "near breaking shows")
	h.add_injury("fractured_rib", Wounds.GRAVE)
	same(Portrait.expression_of(h), "hurt", "a bad wound shows first")
	check(not Portrait.worn_by(h)["bandage"], "nobody has dressed it")
	h.see_to_wounds()
	check(Portrait.worn_by(h)["bandage"], "now somebody has")
	finished = true


func _sound(s: FaceSketch) -> bool:
	if s.paint_points.size() < 2000 or s.paint_points.size() != s.paint_colors.size() or s.ink_points.size() != s.ink_colors.size():
		return false
	for p: Vector2 in s.paint_points:
		if not p.is_finite() or absf(p.x) > 700.0 or absf(p.y) > 900.0:
			return false
	for k: int in s.paint_index:
		if k < 0 or k >= s.paint_points.size():
			return false
	return s.paint_index.size() % 3 == 0 and s.ink_index.size() % 3 == 0
