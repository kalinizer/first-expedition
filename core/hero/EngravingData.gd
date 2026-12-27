class_name EngravingData extends RefCounted
## Read-only view of one row of engravings.json.

var id: String
var display_name: String
var grade: String
var text: String
var effects: Dictionary


static func find(engraving_id: String) -> EngravingData:
	var rows: Dictionary = Tables.table("engravings")["engravings"]
	if not rows.has(engraving_id):
		return null
	var e: EngravingData = EngravingData.new()
	e.id = engraving_id
	e.display_name = rows[engraving_id]["name"]
	e.grade = rows[engraving_id]["grade"]
	e.text = rows[engraving_id]["text"]
	e.effects = rows[engraving_id]["effects"]
	return e
