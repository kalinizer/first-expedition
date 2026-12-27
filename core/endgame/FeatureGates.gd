class_name FeatureGates extends RefCounted
## The single switchboard for everything after Prototype 0.1.


static func open(feature: String) -> bool:
	return bool(Tables.table("feature_gates").get(feature, false))


static func locked(feature: String) -> Dictionary:
	return {"ok": false, "reason": "Not in this prototype", "feature": feature}
