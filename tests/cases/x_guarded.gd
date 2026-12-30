extends TestCase
## Somebody protected cannot be used up on the Synthesis Pad.


func title() -> String:
	return "Protected from synthesis"


func run() -> void:
	var s: GameSession = account(8170, 4)
	var a: HeroData = s.heroes[0]
	var b: HeroData = s.heroes[1]
	same(s.synthesis_problem(a, b), "", "nobody is protected to begin with")
	check(s.set_guarded(b.hero_id, true)["ok"], "protecting somebody works")
	var before: Dictionary = a.to_dict()
	var many: int = s.heroes.size()
	check(not s.commit_synthesis(a.hero_id, b.hero_id)["ok"], "the Pad will not use them up")
	same([s.heroes.size(), s.hero(b.hero_id) == b, a.to_dict()], [many, true, before], "and nothing has changed for either of them")
	same(s.synthesis_problem(b, a), "", "they may still be the one who stays")
	same(HeroData.from_dict(b.to_dict()).guarded, true, "a save remembers it")
	var old: Dictionary = b.to_dict()
	old.erase("guarded")
	same(HeroData.from_dict(old).guarded, false, "an older save opens, with nobody protected")
	check(not s.set_guarded("nobody", true)["ok"], "somebody who is gone cannot be protected")
	s.set_guarded(b.hero_id, false)
	check(s.commit_synthesis(a.hero_id, b.hero_id)["ok"], "once lifted, it works as before")
	finished = true
