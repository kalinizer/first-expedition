class_name SalinMoments extends RefCounted
## Stage 3: moments worth a word, and how they are handed on and lost.


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func offers(_s: GameSession) -> Array[Dictionary]:
	return []


static func name_it(_s: GameSession, _i: int, _word: String) -> Dictionary:
	return GameSession.no("There is nothing to name")


static func lost(_s: GameSession, _mark: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass

