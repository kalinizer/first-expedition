class_name Oath extends RefCounted
## Stage 6: the Master swears only to what was on the screen.


static func watched(_s: GameSession, _spans: Array[String]) -> Dictionary:
	return GameSession.no("There was nothing to see")


static func swear(_s: GameSession, _id: String) -> Dictionary:
	return GameSession.no("There is nothing to swear to")


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass

