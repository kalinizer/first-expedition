extends TestCase
## See CrowdTrial.


func run_with(a: PackedStringArray) -> void:
	for n: String in a:
		var s: GameSession = account(9100, 5)
		s.citadel.gems = 900000
		s.citadel.levels["barracks"] = 4
		while s.heroes.size() < int(n):
			s.citadel.gold = 900000
			s.citadel.extra_beds = 9999
			s.decision = {}
			if not s.summon("normal")["ok"]:
				print("TRIAL stopped at ", s.heroes.size(), " ", s.can_summon("normal"))
				break
		s.citadel.rations = 99999.0
		var longest: int = 0
		var from: int = Time.get_ticks_usec()
		for i: int in 72:
			s.decision = {}
			var one: int = Time.get_ticks_usec()
			s.advance_hour()
			longest = maxi(longest, Time.get_ticks_usec() - one)
		print("TRIAL %d people: %.1f ms an hour, longest %.1f ms, %d ties, save %d KB" % [s.heroes.size(), (Time.get_ticks_usec() - from) / 72000.0, longest / 1000.0, s.bonds.ties.size(), var_to_bytes(s.to_dict()).size() / 1024])
