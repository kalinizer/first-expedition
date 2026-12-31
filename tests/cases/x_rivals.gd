extends TestCase
## The other Masters feel what happens between you and them, and it is always told.


func title() -> String:
	return "The other Masters and what you do to them"


func run() -> void:
	var s: GameSession = account(733, 6)
	calm(s)
	var all: Array[Dictionary] = RivalMasters.roster(s.root)
	var first: String = str(s.rankings())
	var a: Dictionary = all[1]
	check(s.rivals.is_empty() and str(RivalMasters.board(s.root, s.clock.day(), "You", s.renown)) == first, "nothing has happened, and the board is the one of the seed")
	RivalLife.rift(s, a["name"], true, 2)
	var lost: int = RivalLife.more(s, a["name"])
	check(lost < 0 and _on_board(s, a["name"]) == RivalMasters.renown_on(a, s.clock.day()) + lost, "a rift lost to you costs them their place", str(lost))
	check(str(s.rival_news(1)[0]["text"]).contains("2 of their people") and int(s.rival_news(1)[0]["gained"]) == lost, "the news says so, with the same number")
	RivalLife.rift(s, a["name"], false, 0)
	check(RivalLife.more(s, a["name"]) > lost, "one they hold gives some of it back")
	for i: int in 200:
		RivalLife.rift(s, a["name"], true, 5)
	check(_on_board(s, a["name"]) == 0 and (s.rivals["news"] as Array).size() == RivalLife.KEEP, "nobody falls below nothing, and the list stays short")
	_people(s)
	_passed()
	_kept(s)
	finished = true


func _on_board(s: GameSession, called: String) -> int:
	return int(s.rankings().filter(func(r: Dictionary) -> bool: return r["name"] == called)[0]["renown"])


func _people(s: GameSession) -> void:
	var to: String = KnownMasters.three(s.root)[0]["name"]
	var h: HeroData = s.heroes[2]
	var was: int = _on_board(s, to)
	s.send_away(h, to, KnownMasters.three(s.root)[0]["doctrine"])
	var with_them: int = _on_board(s, to)
	check(with_them > was and str(s.rival_news(1)).contains("has %s now" % h.given_name()), "whoever you send away makes them stronger")
	KnownMasters.come_home(s, KnownMasters.gone(s, h.hero_id))
	same(_on_board(s, to), was, "and is missed there when they come home")


## Passing somebody, through the dawn as it is played.
func _passed() -> void:
	var told: Dictionary = {}
	for n: int in 12:
		var s: GameSession = account(740 + n, 6)
		calm(s)
		s._board_moved()
		var rows: Array[Dictionary] = s.rankings()
		s.renown = int(rows[clampi(s.my_rank() - 2 - n, 0, 23)]["renown"]) + 1
		s._board_moved()
		check(not s.rivals.has("news") and s.my_rank() == s.last_rank, "whoever was passed is behind that day")
		s.clock.hours += 24
		RivalLife.dawn(s)
		var news: Array = s.rivals.get("news", [])
		check(news.size() == 1, "one name, once")
		var kind: String = news[0]["doctrine"]
		told[kind] = int(news[0]["gained"])
		RivalLife.passed(s, news[0]["name"])
		s.clock.hours += 24
		RivalLife.dawn(s)
		check((s.rivals["news"] as Array).size() == 1, "and not again the next day")
	for kind: String in told:
		check((told[kind] == 0) == (kind == "One-star Purist"), "%s does what somebody like them does" % kind, str(told[kind]))
	check(told.size() >= 3, "several kinds were passed", str(told.keys()))


func _kept(s: GameSession) -> void:
	var back: GameSession = GameSession.from_dict(bytes_to_var(var_to_bytes(s.to_dict())))
	check(str(back.rankings()) == str(s.rankings()) and str(back.rival_news(5)) == str(s.rival_news(5)), "it is saved")
	var old: Dictionary = s.to_dict()
	old.erase("rivals")
	check(GameSession.from_dict(old).rankings().size() == 25, "a save from before has a board as before")
