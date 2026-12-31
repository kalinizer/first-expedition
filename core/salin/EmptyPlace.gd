class_name EmptyPlace extends RefCounted
## Stage 2: the place of somebody who died.


static func lay(_s: GameSession) -> void:
	pass


static func tick(_sim: CombatSimulator, _dt: float) -> void:
	pass


static func turn(_sim: CombatSimulator, _u: CombatUnit, _dt: float) -> bool:
	return false


static func foe_turn(_sim: CombatSimulator, _u: CombatUnit, _dt: float) -> bool:
	return false


static func fell(_sim: CombatSimulator, _u: CombatUnit) -> void:
	pass


static func after(_s: GameSession, _r: Dictionary) -> void:
	pass


static func dawn(_s: GameSession) -> void:
	pass

