class_name Theft extends RefCounted
## Stage 7, for this game only and with a switch of its own: enemies who heard a word.


static func lay(_s: GameSession) -> void:
	pass


static func heard(_sim: CombatSimulator, _id: String, _bluff: bool) -> void:
	pass


static func tick(_sim: CombatSimulator, _dt: float) -> void:
	pass


static func turn(_sim: CombatSimulator, _u: CombatUnit, _dt: float) -> bool:
	return false


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass

