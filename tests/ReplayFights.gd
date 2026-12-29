extends RefCounted
## Thirty fixed fights with fixed orders and a fingerprint of each, to compare between machines:
##   <game> --headless -- --replay-proof > here.txt
## A server can only check a fight by fighting it again if every line is the same everywhere.
## It touches no save. Orders come at fixed ticks and from fixed points, as a server would be sent them.

const LONGEST: int = 12000               # ten minutes of fighting
const MARK: int = 200                    # ticks between fingerprints on the way: the first that differs says when it went wrong


func print_all() -> void:
	var all: String = ""
	for floor_num: int in range(1, 11):
		for seed_value: int in [101, 202, 303]:
			var line: String = fight(seed_value, floor_num)
			all += line
			print(line)
	print("%s %s, all together: %s" % [OS.get_name(), Engine.get_architecture_name(), all.sha256_text().left(16)])


func fight(seed_value: int, floor_num: int) -> String:
	var s: GameSession = TestCase.raid(seed_value, floor_num)
	if s.raid == null:
		return "seed %d floor %d did not start" % [seed_value, floor_num]
	var marks: PackedStringArray = []
	var obeyed: int = 0
	while s.raid.outcome == "" and s.raid.ticks < LONGEST:
		obeyed += _order(s.raid)
		s.raid.tick()
		if s.raid.ticks % MARK == 0:
			marks.append(_print_of(s.raid).left(6))
	return "seed %d floor %d %s ticks %d orders %d %s | %s" % [seed_value, floor_num, s.raid.outcome, s.raid.ticks, obeyed,
		_print_of(s.raid).left(16), " ".join(marks)]


func _order(raid: CombatSimulator) -> int:
	var at: Vector2 = raid.bp.size * Vector2(0.3, 0.5)
	match raid.ticks % 600:
		100:
			return int(raid.issue_tactical_arrow(at, raid.bp.size * Vector2(0.55, 0.37))["ok"])
		260:
			return int(raid.rally_flare(at)["ok"])
		430:
			return int(raid.issue_tactical_arrow(raid.bp.size * Vector2(0.55, 0.4), raid.bp.size * Vector2(0.41, 0.63))["ok"])
	return 0


func _print_of(raid: CombatSimulator) -> String:
	var h: HashingContext = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes(raid.to_dict()))
	return h.finish().hex_encode()
