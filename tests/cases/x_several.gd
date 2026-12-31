extends TestCase
## Several people go into the Synthesis Pad at once: all of them or nobody, at the same price as one after the other.


func title() -> String:
	return "Several people on the Pad at once"


func run() -> void:
	_same_as_singles()
	_all_or_nobody()
	_forecast()
	_line()
	await _screen()
	finished = true


func _some(s: GameSession, from: int, to: int) -> Array[String]:
	var out: Array[String] = []
	for h: HeroData in s.heroes.slice(from, to):
		out.append(h.hero_id)
	return out


func _same_as_singles() -> void:
	var a: GameSession = account(8171, 8)
	var b: GameSession = GameSession.from_dict(a.to_dict())
	var host: String = a.heroes[0].hero_id
	var gone: Array[String] = _some(a, 1, 5)
	var before: float = a.citadel.lobby_panic
	var r: Dictionary = a.synthesize(host, gone)
	check(r["ok"], "four go in together", r["reason"])
	for id: String in gone:
		check(b.commit_synthesis(host, id)["ok"], "and here one after the other")
	same(a.heroes.size(), 4, "the other four are left")
	check(gone.all(func(id: String) -> bool: return a.hero(id) == null), "whoever went in is gone")
	same((r["each"] as Array).map(func(e: Dictionary) -> String: return e["id"]), gone, "in the order they were chosen")
	same(a.hero(host).to_dict(), b.hero(host).to_dict(), "whoever stays is the same person to the last number")
	same(a.heroes.map(func(h: HeroData) -> Array: return [h.stress, h.loyalty, h.sanity]), b.heroes.map(func(h: HeroData) -> Array: return [h.stress, h.loyalty, h.sanity]), "the others took it just as badly")
	same(a.citadel.lobby_panic, b.citadel.lobby_panic, "and the panic is no smaller")
	check(a.citadel.lobby_panic > before, "there is some")
	same(a.memorial.to_dict(), b.memorial.to_dict(), "the Archive has all of them")
	same(GameSession.from_dict(a.to_dict()).to_dict(), a.to_dict(), "a save keeps it")


func _all_or_nobody() -> void:
	var s: GameSession = account(8172, 8)
	var host: String = s.heroes[0].hero_id
	var before: Dictionary = s.to_dict()
	check(not s.synthesize(host, [] as Array[String])["ok"], "nobody chosen: no")
	check(not s.synthesize(host, _some(s, 0, 3))["ok"], "whoever stays cannot go in as well")
	check(not s.synthesize(host, [s.heroes[1].hero_id, s.heroes[1].hero_id] as Array[String])["ok"], "nobody twice")
	check(not s.synthesize(host, [s.heroes[1].hero_id, "nobody"] as Array[String])["ok"], "nobody who is not there")
	check(not s.synthesize(host, _some(s, 1, 7))["ok"], "six are too many")
	same(s.to_dict(), before, "none of that changed anything")
	s.set_guarded(s.heroes[3].hero_id, true)
	before = s.to_dict()
	var r: Dictionary = s.synthesize(host, _some(s, 1, 5))
	check(not r["ok"] and (r["reason"] as String).contains(s.heroes[3].given_name()), "one of them is protected: nobody goes, and it says who", r["reason"])
	same(s.to_dict(), before, "not even the first ones")
	check(s.synthesize(host, [s.heroes[1].hero_id, s.heroes[2].hero_id, s.heroes[4].hero_id, s.heroes[5].hero_id, s.heroes[6].hero_id] as Array[String])["ok"], "five others can")


func _forecast() -> void:
	var s: GameSession = account(8173, 8)
	var host: HeroData = s.heroes[0]
	var gone: Array[HeroData] = [s.heroes[1], s.heroes[2], s.heroes[3]]
	same(s.synthesize_forecast(host, [s.heroes[1]] as Array[HeroData]), s.synthesis_forecast(host, s.heroes[1]), "for one it says what it always said")
	var before: Dictionary = host.to_dict()
	var f: Dictionary = s.synthesize_forecast(host, gone)
	same(host.to_dict(), before, "asking changes nobody")
	var r: Dictionary = s.synthesize(host.hero_id, _some(s, 1, 4))
	for k: String in SynthesisEngine.STATS:
		check(r["stats"][k] >= f["stats"][k][0] - 0.001 and r["stats"][k] <= f["stats"][k][1] + 0.001, "%s lands inside the forecast" % k)
	same(r["xp"], f["xp"], "the experience is what was said")
	near(r["sanity"], f["sanity"], "so is the sanity", 0.001)
	near(r["panic"], f["panic"], "and the panic", 0.001)


## A server takes the same command, and nothing else under its name.
func _line() -> void:
	check(CommandGate.open("synthesize", ["a", ["b", "c"]])["why"] == "", "a server knows it")
	for bad: Array in [["a", "b"], ["a", ["1", "2", "3", "4", "5", "6"]], ["a", [1]], ["a"]]:
		check(CommandGate.open("synthesize", bad)["why"] != "", "but not like this: %s" % str(bad))


func _screen() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var g: Node = tree.root.get_node("GameState")
	var old: Array = [g.session, g.autosave]
	g.autosave = false
	g.session = account(8174, 8)
	var s: GameSession = g.session
	var pad: SynthesisOverlay = SynthesisOverlay.new()
	tree.root.add_child(pad)
	var all: Array[String] = _some(s, 0, 8)
	for id: String in all.slice(0, 7):
		pad._pick(id)
	same([pad.host_id, pad.gone_ids], [all[0], all.slice(1, 6)], "the first one stays, the next five go, and the sixth has no place")
	pad._pick(all[2])
	pad._pick(all[7])
	same(pad.gone_ids, [all[1], all[3], all[4], all[5], all[7]] as Array[String], "touching somebody again makes room for somebody else")
	pad._commit()
	same(_some(s, 0, 8), [all[0], all[2], all[6]] as Array[String], "holding the button uses up all five, and nobody else")
	pad.queue_free()
	await tree.process_frame
	g.session = old[0]
	g.autosave = old[1]
