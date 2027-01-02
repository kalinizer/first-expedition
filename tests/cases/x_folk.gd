extends TestCase
## What people wear where they come from: core/world/Peoples.gd (wears), data/peoples.json, the field "folk" of render/star/StarLook.gd.


func title() -> String:
	return "Clothes from home: a lean and no rule, older saves keep what they wear, and a fight that does not care"


func run() -> void:
	_table()
	_lean()
	_sewn()
	_welcomed()
	finished = true


func _table() -> void:
	var t: Dictionary = Peoples.table()["peoples"]
	var worn: Dictionary = {}
	for p: String in t:
		if (t[p] as Dictionary).has("wears"):
			var row: Array = t[p]["wears"]
			check(StarLook.list_of("folk").find(row[0]) > 0 and float(row[1]) > 0.5 and float(row[1]) < 1.0, "what %s wear was made, and is likely and not certain" % p)
			worn[row[0]] = p
	same(worn.size(), StarLook.list_of("folk").size() - 1, "everything that was made belongs to somebody, and to one people only")
	same(worn.size(), t.size(), "every people has something of its own")
	same([StarLook.FOLK.keys(), StarLook.FOLK_PARTS.keys()], [StarLook.list_of("folk").slice(1), StarLook.list_of("folk").slice(1)], "and is written down whole")
	same(StarLook.FIELDS.slice(-4).map(func(f: Array) -> String: return f[0]), ["folk", "headgear", "plates", "token"], "the new fields come last and in the order they were made, so that looks written down before still read")


func _lean() -> void:
	var t: Dictionary = Peoples.table()["peoples"]
	for p: String in t:
		var in_it: int = 0
		for i: int in 400:
			var h: HeroData = HeroData.new()
			h.hero_id = "h_%d" % i
			h.visual = {"body": "body_tunic"}
			var what: String = Peoples.wears(p, h)
			if what != Peoples.wears(p, h) or what != "" and what != str(t[p].get("wears", [""])[0]):
				check(false, "always the same, and never what another people wears", p)
			in_it += int(what != "")
			h.visual["body"] = "body_plate"
			if Peoples.wears(p, h) != "":
				check(false, "who comes in plate stays in plate", p)
		check(in_it > 220 and in_it < 300, "%s: about two in three of them" % p, str(in_it))


## Each of them hangs on both bodies, detailed and light, and has weight on bones that are there.
func _sewn() -> void:
	for her: bool in [false, true]:
		var k: LiveFigures.Kind = LiveFigures._kind("star_her" if her else "star")
		var fine: Node = (load(StarLook.folk_file(her, false)) as PackedScene).instantiate()
		var own: Node = (load((StarLook.AT + "her/" if her else StarLook.AT) + "man.glb") as PackedScene).instantiate()          # bare arms are those of the body itself
		for what: String in StarLook.FOLK_PARTS:
			for p: String in StarLook.FOLK_PARTS[what]:
				check(k.pieces.has(p) and (fine.find_child(p, true, false) != null or p == "skin_arms" and own.find_child(p, true, false) != null), "%s is there%s" % [p, " for her" if her else ""])
				if not k.pieces.has(p):
					continue
				var bones: PackedInt32Array = k.pieces[p][Mesh.ARRAY_BONES]
				check(Array(bones).max() < k.skin.get_bind_count(), "%s hangs on bones that are there" % p)
				if not p.begins_with("skin_"):
					check((k.pieces[p][Mesh.ARRAY_TEX_UV] as PackedVector2Array)[0].x >= 1.0, "%s is painted from its own picture" % p)
		fine.free()
		own.free()


func _welcomed() -> void:
	var seen: Dictionary = {}
	var wrong: Array = []
	var s: GameSession = null
	for i: int in 24:
		var one: GameSession = account(5200 + i, 6)
		for h: HeroData in one.heroes:
			var due: String = Peoples.wears(Peoples.raised(one.root, one.one_world, h), h)
			var has: String = StarLook.pick(StarLook.of(h.visual, h.star_rank), "folk")
			seen[has] = int(seen.get(has, 0)) + 1
			if str(h.visual.get("folk", "")) != due or has != ("none" if due == "" else due):
				wrong.append([h.hero_id, due, has])
			elif has != "none":
				s = one
	same(wrong, [], "whoever comes wears what their people would")
	check(seen.size() == StarLook.list_of("folk").size(), "all of it is seen on somebody", str(seen))
	if s == null:
		return

	# a save from before there was any of it
	var old: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	for h: Dictionary in old["heroes"]:
		(h["visual"] as Dictionary).erase("folk")
	var opened: GameSession = GameSession.from_dict(old)
	check(opened.heroes.all(func(h: HeroData) -> bool: return not h.visual.has("folk") and StarLook.pick(StarLook.of(h.visual, h.star_rank), "folk") == "none"), "who was there before keeps what they wear")
	var again: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	same(again.heroes.map(func(h: HeroData) -> String: return str(h.visual.get("folk", ""))), s.heroes.map(func(h: HeroData) -> String: return str(h.visual.get("folk", ""))), "a save keeps it")
	# the same people dressed otherwise: the same fight, blow for blow
	var wardrobe: GDScript = load("res://tests/cases/x_wardrobe.gd")
	var squad: GameSession = account(4812, 8)
	for h: HeroData in squad.heroes:
		h.visual.erase("folk")
	var fight: String = wardrobe._fight(squad, squad.heroes[0])
	check(fight.contains("|"), "there was a fight", fight.left(60))
	for what: String in StarLook.FOLK:
		for h: HeroData in squad.heroes:
			h.visual["folk"] = what
		same(wardrobe._fight(squad, squad.heroes[0]), fight, "and it ends the same with everybody in %s" % what)
