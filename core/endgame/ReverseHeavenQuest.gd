class_name ReverseHeavenQuest extends RefCounted
## Interface only. Planned contract: stage(session) reads codex entries from Stream 6 ("CODEX"), and
## advance(session, proof) moves the quest on and, at the end, lets one hero pass six stars.


static func stage(_session: GameSession) -> Dictionary:
	return FeatureGates.locked("book_of_reverse_heaven")


static func advance(_session: GameSession, _proof: String) -> Dictionary:
	return FeatureGates.locked("book_of_reverse_heaven")
