class_name WorldRank extends RefCounted
## How hard a world is. It hangs on the seed and nothing else. An account that let the world decide does not get to
## know until its first floor is cleared.


static func rows() -> Dictionary:
	return Tables.table("base")["ranks"]


static func of(root: int) -> String:
	var roll: int = DeterministicStream.derive(root, "RANK", 0).range_i(0, 99)
	for d: String in MoebiusSummoner.DIFFICULTIES:
		roll -= int(rows()[d]["weight"])
		if roll < 0:
			return d
	return "Standard"


## A new seed whose world is an ordinary one, for the first account on a device.
static func gentle_seed() -> int:
	var root: int = SeedManager.fresh_seed()
	while of(root) != "Standard":
		root = SeedManager.fresh_seed()
	return root


static func pay(difficulty: String) -> float:
	return float(rows()[difficulty]["pay"])


## What the screens may call it.
static func shown(s: GameSession) -> String:
	if not s.rank_known():
		return "???"
	return Tables.word("unmeasurable_label") if s.difficulty == "Unmeasurable" else s.difficulty
