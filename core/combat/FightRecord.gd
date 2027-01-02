class_name FightRecord extends RefCounted
## Fights a fight again from what the Master did in it. GameSession writes every order down as [tick, name, ...]; given back
## on the same ticks to the same squad, seed and floor they lead to the same last number. That is how a server checks a fight.

const LONGEST: int = 12000               # ticks, ten minutes: nobody is left alone in the Tower for longer than that

## name -> how many numbers and words follow it
const ORDERS: Dictionary = {"arrow": "nnnnw", "flare": "nn", "duel": "w", "shift": "w", "evac": "", "aim": "", "slow": "", "fast": "", "buy": "wnn", "hold": "n", "lead": "n", "reserve": "", "point": "nn", "camp": "", "leave": "w", "ground": "n", "salin": "wn", "surprise": "n", "parley": "w", "wayback": "n"}


static func give(s: GameSession, o: Array) -> void:
	match o[1]:
		"arrow":
			s.issue_tactical_arrow(Vector2(o[2], o[3]), Vector2(o[4], o[5]), o[6])
		"flare":
			s.rally_flare(Vector2(o[2], o[3]))
		"shift":
			s.shift_formation(o[2])
		"hold":
			s.hold_back(int(o[2]) == 1)
		"lead":
			s.give_command(int(o[2]) == 1)
		"point":
			s.point_way(Vector2(o[2], o[3]))
		"surprise":
			s.answer_surprise(int(o[2]))
		"wayback":
			s.choose_way_back(int(o[2]))
		"ground":
			s.use_ground(int(o[2]))
		"salin":
			s.shout_word(o[2], int(o[3]) == 1)
		"duel":
			s.answer_duel(o[2])
		"parley":
			s.answer_band(o[2])
		"leave":
			s.leave_here(o[2])
		"camp":
			s.make_camp()
		"reserve":
			s.send_reserve()
		"evac":
			s.emergency_evacuate()
		"aim":
			s.begin_aim()
		"slow":
			s.start_slow()
		"fast":
			s.stop_slow()
		"buy":
			s.buy_in_raid(o[2], Vector2(o[3], o[4]))


## Fights on until a tick, with the orders from number next on. Returns the number of the first one not given yet.
static func play(s: GameSession, orders: Array, next: int, until: int) -> int:
	while s.raid != null and s.raid.outcome == "":
		while next < orders.size() and int(orders[next][0]) <= s.raid.ticks:
			give(s, orders[next])
			next += 1
		if s.raid.ticks >= until or s.raid.outcome != "":
			break
		s.raid.tick()
	return next


## Nobody gives orders any more: the fight goes on by itself, at most so many ticks of it now. True when it is over.
static func alone(s: GameSession, ticks: int) -> bool:
	if s.raid.outcome == "":
		s.stop_slow()
		play(s, [], 0, s.raid.ticks + ticks)
		if s.raid.outcome == "" and s.raid.ticks >= LONGEST:
			s.raid.outcome = "evacuated"         # nothing moves any more. Whoever stands walks home without a reward
	return s.raid.outcome != ""
