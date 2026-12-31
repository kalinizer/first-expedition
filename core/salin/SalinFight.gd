class_name SalinFight extends RefCounted
## Stage 1: a word shouted in a fight.


static func begin(_s: GameSession) -> void:
	pass


static func lay(_s: GameSession) -> void:
	pass


static func words(_sim: CombatSimulator) -> Array[Dictionary]:
	return []


static func order(_sim: CombatSimulator, _id: String, _bluff: bool) -> Dictionary:
	return GameSession.no("Nobody knows that word")


static func tick(_sim: CombatSimulator, _dt: float) -> void:
	pass


static func turn(_sim: CombatSimulator, _u: CombatUnit, _dt: float) -> bool:
	return false


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass

