class_name ToldBoss extends RefCounted
## Stage 9: a boss made of what the survivors say.


static func lay(_s: GameSession) -> void:
	pass


static func tick(_sim: CombatSimulator, _dt: float) -> void:
	pass


static func misses(_sim: CombatSimulator, _u: CombatUnit, _t: CombatUnit) -> bool:
	return false


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass

