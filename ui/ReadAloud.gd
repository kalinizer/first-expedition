class_name ReadAloud extends RefCounted
## Reads what is said to the Master, in the voice the device itself has. Off unless somebody asks for it; the game brings no voice.

static var on: bool = false
static var _voice: String = ""


## A device without a voice has no switch for it.
static func can() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and _find() != ""


static func _find() -> String:
	if _voice == "":
		var all: PackedStringArray = DisplayServer.tts_get_voices_for_language("en")
		_voice = all[0] if not all.is_empty() else ""
	return _voice


## over: what was being read is broken off. Otherwise it waits its turn.
static func say(text: String, over: bool = true) -> void:
	if on and text != "" and can():
		DisplayServer.tts_speak(text, _find(), 60, 1.0, 1.0, 0, over)


static func hush() -> void:
	if on and can():
		DisplayServer.tts_stop()
