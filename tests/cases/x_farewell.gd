extends TestCase
## The page of the dead names the blow, what went before it, and who was near. Only what the fight wrote down.


func title() -> String:
	return "The page of the dead"


func run() -> void:
	_from_the_fight()
	_old_save()
	await _on_the_page()
	finished = true


func _kill(seed_value: int) -> GameSession:
	var s: GameSession = raid(seed_value, 1)
	calm(s)
	var sim: CombatSimulator = s.raid
	var victim: CombatUnit = sim.living(0)[0]
	var foe: CombatUnit = sim.living(1)[0]
	for u: CombatUnit in sim.living(0):
		u.hero.personality_traits.assign(["Stoic"])
	victim.pos = Vector2(8.0, 6.0)
	victim.last_pos = victim.pos
	victim.hp = minf(victim.hp, victim.max_hp * 0.35)
	victim.winded = true
	victim.order_left = 3.0
	victim.order_pos = victim.pos
	for u: CombatUnit in sim.living(0):
		if u != victim:
			u.pos = Vector2(2.0, 11.0)
			u.last_pos = u.pos
	foe.pos = victim.pos + Vector2(1.1, 0.0)
	foe.last_pos = foe.pos
	sim.timeline.append({"at": sim.time, "kind": "refusal", "hero": victim.hero.hero_id, "name": victim.label, "tag": "afraid"})
	for i: int in 8:
		sim.tick()
	sim._hurt(victim, 80.0, foe, true)
	check(victim.dead, "the staged blow kills")
	sim.outcome = "wipe"
	s.finish_expedition()
	return s


func _from_the_fight() -> void:
	var s: GameSession = _kill(41)
	check(s != null and not s.memorial.fallen.is_empty(), "somebody is on the wall")
	if s == null or s.memorial.fallen.is_empty():
		return
	var row: Dictionary = s.memorial.fallen[0]
	var lines: Array = row.get("page", [])
	check(lines.size() >= 1 and lines.size() <= 3, "at most three short lines", str(lines))
	var text: String = " ".join(lines)
	check(str(row["killer"]) != "" and text.contains(str(row["killer"])), "the blow names who struck", text)
	var parts: Array[String] = ["head", "body", "arm", "leg"]
	check(parts.any(func(p: String) -> bool: return text.contains(p)), "and where on the body", text)
	check(text.contains("breath") or text.contains("Alone") or text.contains("hurt") or text.contains("refus") or text.contains("ordered"),
		"what went before is named when it was recorded", text)
	check(text.contains("near") or text.to_lower().contains("was"), "who was near is named when somebody was", text)


func _old_save() -> void:
	var s: GameSession = account(42, 3)
	s.memorial.record_death(s.heroes[0], "Ashfall", 2, "Killed by Goblin, Floor 1", 1, {"how": "A goblin killed them.", "killer": "Goblin"})
	var row: Dictionary = s.memorial.of(s.heroes[0].hero_id)
	check(not row.has("page") or (row.get("page", []) as Array).is_empty(), "an old row has no page lines")
	same(str(row.get("how", "")), "A goblin killed them.", "and still has the old sentence")


func _on_the_page() -> void:
	var g: Node = suite.root.get_node("GameState")
	var before: Variant = g.session
	var s: GameSession = _kill(43)
	g.session = s
	var dead: Array = []
	for row: Dictionary in s.memorial.fallen:
		dead.append({"id": row["id"], "name": row["name"], "visual": row["visual"], "star": row["star"], "killer": row["killer"]})
	var paper: FarewellPage = FarewellPage.make(dead)
	suite.root.add_child(paper)
	await suite.process_frame
	await suite.process_frame
	var words: Array[String] = []
	for n: Node in paper.find_children("*", "Label", true, false):
		words.append((n as Label).text)
	var all: String = " ".join(words)
	s.memorial.fallen.append({"id": "old1", "name": "Old", "star": 1, "visual": s.memorial.fallen[0]["visual"], "how": "A goblin killed them.", "killer": "Goblin", "floor": 1, "cause": "Killed"})
	var old_paper: FarewellPage = FarewellPage.make([{"id": "old1", "name": "Old", "visual": s.memorial.fallen[0]["visual"], "star": 1, "killer": "Goblin"}])
	suite.root.add_child(old_paper)
	await suite.process_frame
	await suite.process_frame
	var old_words: Array[String] = []
	for n: Node in old_paper.find_children("*", "Label", true, false):
		old_words.append((n as Label).text)
	check(" ".join(old_words).contains("A goblin killed them."), "an old save still shows its page", " ".join(old_words))
	var lines: Array = s.memorial.fallen[0].get("page", [])
	check(lines.size() > 0 and lines.all(func(l: String) -> bool: return all.contains(str(l))), "the paper shows the lines the fight wrote", all)
	paper.queue_free()
	old_paper.queue_free()
	await suite.process_frame
	g.session = before
