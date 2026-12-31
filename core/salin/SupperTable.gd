class_name SupperTable extends RefCounted
## Stage 4: who sits beside whom tonight.


static func tonight(_s: GameSession) -> Array[String]:
	return []


static func result(_s: GameSession, _seats: Array[String]) -> Array[Dictionary]:
	return []


static func seat(_s: GameSession, _seats: Array[String]) -> Dictionary:
	return GameSession.no("Nobody is at the table")


static func dawn(_s: GameSession) -> void:
	pass

