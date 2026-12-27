class_name RiftRaidManager extends RefCounted
## Interface only. Later work fills in the bodies; callers and saves will not need to change.
## Planned contract:
##   rivals(root)            -> Array of {name, doctrine, renown}, from Stream 5 ("RIVALS")
##   open_rift(session, idx) -> FloorBlueprint, so CombatSimulator can run a rift without knowing it is one


static func rivals(_root: int) -> Dictionary:
	return FeatureGates.locked("crack_of_time_and_space")


static func open_rift(_session: GameSession, _rival_index: int) -> Dictionary:
	return FeatureGates.locked("crack_of_time_and_space")
