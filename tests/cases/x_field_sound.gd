extends TestCase
## What the Tower sounds like besides blows: the air of every land, feet where the drawn feet are, breath, a woman's voice, and the quiet after a death.

const STEPS: Array[String] = ["step_stone", "step_earth", "step_water", "step_snow", "mail", "breath_w", "breath_m", "hurt_w"]


func title() -> String:
	return "The air of the Tower, feet, breath, and quiet after a death"


func run() -> void:
	_air()
	_feet()
	_voices()
	_cries()
	_quiet()
	_away()
	finished = true


func _air() -> void:
	var t: Dictionary = Tables.table("arena_looks")
	var wrong: Array = []
	for look: String in t["looks"]:
		var row: Array = t["sounds"].get(look, ["", ""])
		if not Sound.LOOPS.has(row[0]) or not ResourceLoader.exists("res://assets/audio/%s.ogg" % row[0]) or Sound.versions("step_" + str(row[1])).size() < 5:
			wrong.append(look)
	check(wrong.is_empty(), "every look has air that exists and a ground that can be heard", str(wrong))
	var s: GameSession = raid(4)
	var heard: Dictionary = {}
	for f: int in [1, 5, 12, 17, 22, 27]:
		s.raid.bp = TowerGenerator.blueprint(s.root, f, "Standard")
		var mix: Dictionary = Soundscape.tower_mix(s.raid, false)
		heard[ArenaLooks.air(s.raid.bp)] = true
		if not mix.has(ArenaLooks.air(s.raid.bp)) or not (mix.has("fight") or mix.has("boss")):
			wrong.append(f)
	same([wrong, heard.size()], [[], 6], "six floors of different lands have six different airs, under the music")
	check(Soundscape.tower_mix(s.raid, true).has(ArenaLooks.air(s.raid.bp)), "it goes on while the fight is paused")
	s.raid.outcome = "wipe"
	same(Soundscape.tower_mix(s.raid, false).keys(), [ArenaLooks.air(s.raid.bp)], "when nobody is left, only the air is")
	s.raid.outcome = ""
	s.raid.bp = TowerGenerator.blueprint(s.root, 12, "Standard")
	s.raid.bp.dry.clear()
	s.raid.bp.dry.append(Vector3(5, 5, 2))
	same([ArenaLooks.footing(s.raid.bp, Vector2(5, 5)), ArenaLooks.footing(s.raid.bp, Vector2(12, 5))], ["step_stone", "step_water"], "a dry slab sounds dry, and the street beside it wet")


func _feet() -> void:
	for n: String in STEPS:
		check(Sound.versions(n).size() >= 5, "%s has five versions or more" % n)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var figures: LiveFigures = LiveFigures.new()
	tree.root.add_child(figures)
	var came: Array[int] = [0]
	figures.on_step = func(_who: Variant, _at: Vector3) -> void: came[0] += 1
	var when: Array[int] = []
	for act: String in ["walk", "ready"]:
		came[0] = 0
		for i: int in 240:
			figures.begin()
			figures.add(act, MotionReportRun.MAN, 0, Vector3(0, 0, i / 60.0 * 2.4 if act == "walk" else 0.0), act, i / 60.0, Vector2.DOWN, 1.0 / 60.0)
			figures.finish(1.0 / 60.0)
		when.append(came[0])
	figures.free()
	check(when[0] >= 6 and when[0] <= 18, "ten metres are walked in %d steps that can be heard" % when[0])
	same(when[1], 0, "and somebody who stands makes none")


func _voices() -> void:
	var s: GameSession = raid(31)
	var u: CombatUnit = s.raid.units[0]
	u.hero.visual["head"] = "head_long"
	u.hero.visual["body"] = "body_leather"
	check(ArenaView.is_woman(u), "long hair on a narrow frame is a woman's voice, as it is her figure")
	same(LiveFigures.kind_of(ArenaView._layers(u)), "star_her", "and her figure is one of the finely made")
	u.hero.visual["head"] = "head_beard"
	check(not ArenaView.is_woman(u), "a beard is not")
	same(ArenaView.voice(u), ArenaView.voice(u), "everybody keeps their own pitch")
	check(ArenaView.voice(u) >= 0.93 and ArenaView.voice(u) <= 1.07, "and it is never a cartoon's")


func _quiet() -> void:
	check(not Sound.held(), "there is music")
	Sound.hold_music(0.15)
	check(Sound.held(), "until somebody dies")
	OS.delay_msec(170)
	check(not Sound.held(), "and it comes back")


## The phone rang in the middle of a fight.
func _away() -> void:
	var was: GameSession = GameState.session
	var keeps: bool = GameState.autosave
	var stood: bool = GameState.paused
	GameState.autosave = false
	GameState.session = raid(12)
	GameState.paused = false
	var asked: Array[int] = [0]
	var ear: Callable = func() -> void: asked[0] += 1
	GameState.came_back_to_fight.connect(ear)
	GameState.leave()
	GameState.come_back()
	same(asked[0], 1, "coming back to a fight, it waits for you")
	GameState.paused = true
	GameState.leave()
	GameState.come_back()
	same(asked[0], 1, "one that was paused stays as it was")
	GameState.paused = false
	GameState.session.raid = null
	GameState.leave()
	GameState.come_back()
	same(asked[0], 1, "and at home nothing stops")
	GameState.came_back_to_fight.disconnect(ear)
	GameState.session = was
	GameState.autosave = keeps
	GameState.paused = stood


func _cries() -> void:
	var c: ArenaView.Cries = ArenaView.Cries.new()
	same([c.out(1, 0.03, 0.9, 10.0), c.out(1, 0.2, 0.7, 11.0), c.out(1, 0.2, 0.6, 16.0), c.out(2, 0.2, 0.7, 12.0)], [false, true, false, false],
		"a scratch is borne in silence, a hard blow is not; nobody cries out twice in a row, nor two of them together")
	same([c.out(3, 0.02, 0.28, 12.5), c.out(3, 0.02, 0.26, 30.0), c.out(1, 0.2, 0.5, 40.0)], [true, false, true], "whoever is brought low is always heard, once")
