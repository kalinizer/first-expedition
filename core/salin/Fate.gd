class_name Fate extends RefCounted
## Stage 8: would they have died without the order?


static func lay(_s: GameSession) -> void:
	pass


static func luck(_sim: CombatSimulator, _u: CombatUnit) -> DeterministicStream:
	return null


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass



## Their luck after this step, written down so that a saved fight goes on with it.
static func keep(_sim: CombatSimulator, _u: CombatUnit, _luck: DeterministicStream) -> void:
	pass
