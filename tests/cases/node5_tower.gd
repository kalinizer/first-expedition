extends TestCase


func title() -> String:
	return "Node 5: Floors 1 to 3"


func run() -> void:
	var paths: bool = true
	var straight: bool = true
	var inside: bool = true
	var paid: bool = true
	var foes: bool = true
	var kinds: Dictionary = Tables.table("floors_1_20")["monsters"]
	var gaps: Dictionary = {}
	for root: int in 400:
		for f: int in range(1, TowerGenerator.top_floor() + 1):
			var b: FloorBlueprint = TowerGenerator.blueprint(root * 104729, f, MoebiusSummoner.DIFFICULTIES[root % 3])
			var way: Array[Vector2] = b.route(b.spawn_point(), b.objective_point())
			paths = paths and not way.is_empty() and way[-1] == b.objective_point()
			for i: int in b.walls.size():
				var w: Dictionary = b.walls[i]
				gaps[snappedf(w["gap_from"], 0.1)] = true
				var mid: float = (float(w["gap_from"]) + float(w["gap_to"])) / 2.0
				straight = straight and way.size() == b.walls.size() + 1 and absf(way[i].y - mid) < 0.01 and float(w["gap_to"]) - float(w["gap_from"]) > 1.5 and mid > 1.0 and mid < b.size.y - 1.0
			for wave: Dictionary in b.enemy_squad_definitions:
				foes = foes and not (wave["units"] as Array).is_empty()
				for u: Dictionary in wave["units"]:
					foes = foes and kinds.has(u["kind"])
					inside = inside and Rect2(0.4, 0.4, b.size.x - 0.8, b.size.y - 0.8).has_point(u["at"]) and not b.route(u["at"], b.spawn_point()).is_empty()
			for k: String in ["gold", "gems", "stones", "scrap", "rations", "xp"]:
				paid = paid and b.reward.has(k) and float(b.reward[k]) >= 0.0
			paid = paid and float(b.reward["gold"]) > 0.0
	check(paths, "4,000 floors: always a way from the door to the objective")
	check(straight, "the way goes through the middle of every gap, and every gap is wide enough")
	check(gaps.size() > 10, "and the gap is not in the same place for every account")
	check(foes, "every wave has monsters, and only ones that exist")
	check(inside, "every monster starts inside the walls and can reach the squad")
	check(paid, "every floor pays a complete reward")
	var boss: FloorBlueprint = TowerGenerator.blueprint(3, 3, "Standard")
	check(boss.mission_mode == "Boss" and boss.boss_title != "" and boss.boss_weak_point != "" and boss.time_limit_sec == 300.0, "Floor 3 is a named boss with a weak point and five minutes")
	check(TowerGenerator.blueprint(3, 1, "Standard").time_limit_sec == 180.0 and TowerGenerator.blueprint(3, 1, "Standard").mission_mode == "Annihilation", "Floor 1 is a three-minute Annihilation")
	check(TowerGenerator.blueprint(3, 3, "Standard").boss_affix.is_empty() and not TowerGenerator.blueprint(3, 3, "Hardcore").boss_affix.is_empty(), "the boss gains one twist on Hardcore")
	near(MonsterFactory.create("goblin", 1, Vector2.ZERO, 1, "Hardcore", boss).max_hp / MonsterFactory.create("goblin", 1, Vector2.ZERO, 1, "Standard", boss).max_hp, 1.25, "Hardcore monsters are 1.25 times as strong")
	var above: bool = true
	for f: int in [0, -1, 11, 20, 100]:
		above = above and TowerGenerator.blueprint(3, f, "Standard") == null
	check(above, "there is no Floor 0, 11, 20 or 100")
	finished = true
