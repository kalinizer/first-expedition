extends TestCase
## Hats, plates and ornaments from home: render/star/Worn.gd, tools/figures/worn.py, adorns in data/peoples.json.


func title() -> String:
	return "Carved things people wear: every people has its own, no hair comes through a hat, and no fight knows of them"


func run() -> void:
	_table()
	_sewn()
	_hair()
	_look()
	_welcomed()
	finished = true


func _table() -> void:
	var t: Dictionary = Peoples.table()
	for p: String in t["peoples"]:
		var has: Dictionary = t["peoples"][p].get("adorns", {})
		check(has.has("headgear"), "%s have something for the head" % p)
		for what: String in has:
			for one: String in has[what]:
				check(StarLook.list_of(what).find(one) > 0 and one.begins_with(p + "_"), "%s was carved, and is theirs" % one)
		var some: int = 0
		for i: int in 400:
			var h: HeroData = HeroData.new()
			h.hero_id = "h_%d" % i
			some += int(Peoples.adorns(p, h).has("headgear"))
			if Peoples.adorns(p, h) != Peoples.adorns(p, h):
				check(false, "the same person always has the same")
		check(some > 90 and some < 190, "about one in three of %s covers their head: faces are what one remembers" % p, str(some))


func _sewn() -> void:
	for her: bool in [false, true]:
		var k: LiveFigures.Kind = LiveFigures._kind("star_her" if her else "star")
		var names: Array[String] = ["face:x:", "wear_coat", "wear_belt"]
		var wrong: Array = []
		for one: String in Worn.HEADS.slice(1) + Worn.TOKENS.slice(1) + Worn.PLATES.slice(1).map(func(p: String) -> String: return p + ":l") + Worn.PLATES.slice(1).map(func(p: String) -> String: return p + ":r"):
			var a: Array = Worn.sewn(k, "worn:" + one, Worn.under(k, names, "worn:" + one))
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var box: AABB = AABB(at[0], Vector3.ZERO)
			for v: Vector3 in at:
				box = box.expand(v)
			var bone: String = Worn.bone_of("worn:" + one)
			if k.skin.get_bind_name(a[Mesh.ARRAY_BONES][0]) != StringName(bone) or at.size() * 4 != (a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size():
				wrong.append([one, "bone"])
			if box.grow(0.02).has_point(Worn.rest_of(k, bone).origin) == false and not Worn.LIES.has(one) and bone != "head" or box.size.length() > 0.8:
				wrong.append([one, "place", box])
			if Worn.LIES.has(one) and (box.position.z < 0.04 or box.end.z > 0.26):
				wrong.append([one, "not on the cloth", box])
			if one.ends_with(":r") and box.get_center().x > 0.0 or one.ends_with(":l") and box.get_center().x < 0.0:
				wrong.append([one, "side", box])
			# a mirrored plate must not be inside out: its sides look the way its corners do
			var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var agree: int = 0
			for i: int in range(0, tris.size(), 3):
				var n: Vector3 = (at[tris[i + 2]] - at[tris[i]]).cross(at[tris[i + 1]] - at[tris[i]])
				agree += int(n.dot(a[Mesh.ARRAY_NORMAL][tris[i]]) >= 0.0)
			if agree < tris.size() / 3 * 0.9:
				wrong.append([one, "inside out", agree, tris.size() / 3])
		same(wrong, [], "all of it hangs where it belongs%s" % (", on her" if her else ""))


func _hair() -> void:
	for her: bool in [false, true]:
		var k: LiveFigures.Kind = LiveFigures._kind("star_her" if her else "star")
		var through: Array = []
		for hat: String in Worn.HEADS.slice(1):
			if hat in Worn.BANDS:
				continue
			Worn.carved(hat)
			var back: Transform3D = Worn.head_of(k, hat).affine_inverse()
			for cut: String in StarLook.list_of("hair"):
				var before: PackedVector3Array = k.pieces["hair_" + cut][Mesh.ARRAY_VERTEX]
				var at: PackedVector3Array = Worn.pressed(k, k.pieces["hair_" + cut], hat)[Mesh.ARRAY_VERTEX]
				if at.size() != before.size():
					through.append([hat, cut, "corners"])
				for v: Vector3 in at:
					var l: Vector3 = back * v
					if l.length() > 0.05 and l.y > 0.11 and l.length() > Worn.room(Worn._room[hat], l.normalized()) + 0.001:
						through.append([hat, cut, l])
						break
		same(through, [], "no hair comes through the top of a hat%s" % (", nor hers" if her else ""))


func _look() -> void:
	var d: PackedByteArray = StarLook.plain()
	check(not StarLook.pieces(d).any(func(p: String) -> bool: return p.begins_with("worn:")), "who has nothing from home wears nothing of it")
	StarLook.put(d, "shoulders", 1)
	StarLook.put(d, "plates", 1)
	StarLook.put(d, "headgear", 3)
	StarLook.put(d, "circlet", 1)
	var on: Array[String] = StarLook.pieces(d)
	check(on.has("worn:courts_plate:l") and not on.has("worn:courts_plate:r") and not on.has("wear_shoulder_l"), "their plates go where rank has put plates, and instead of them")
	check(on.has("worn:gates_helmet") and not on.has("wear_circlet"), "one thing on a head")
	same(StarLook.pieces(StarLook.read(StarLook.text(d))), on, "a look written down keeps it")
	StarLook.put(d, "shoulders", 0)
	check(not StarLook.pieces(d).any(func(p: String) -> bool: return p.begins_with("worn:courts_plate")), "no plates for who has earned none")


func _welcomed() -> void:
	var wrong: Array = []
	var hats: int = 0
	for i: int in 8:
		var one: GameSession = account(6100 + i, 6)
		for h: HeroData in one.heroes:
			var due: Dictionary = Peoples.adorns(Peoples.raised(one.root, one.one_world, h), h)
			var d: PackedByteArray = StarLook.of(h.visual, h.star_rank)
			for what: String in ["headgear", "plates", "token"]:
				if StarLook.pick(d, what) != due.get(what, "none"):
					wrong.append([h.hero_id, what])
			hats += int(due.has("headgear"))
	same(wrong, [], "whoever comes has on what they came with")
	check(hats > 4, "and some have covered their heads", str(hats))
	var wardrobe: GDScript = load("res://tests/cases/x_wardrobe.gd")
	var squad: GameSession = account(4812, 8)
	var fight: String = wardrobe._fight(squad, squad.heroes[0])
	check(fight.contains("|"), "there was a fight")
	for h: HeroData in squad.heroes:
		h.visual.merge({"headgear": "forum_helm", "plates": "forum_plate", "token": "forum_buckle"}, true)
	same(wardrobe._fight(squad, squad.heroes[0]), fight, "and a helmet changes nothing in it")
