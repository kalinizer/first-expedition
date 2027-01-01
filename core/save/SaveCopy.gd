class_name SaveCopy extends RefCounted
## A copy of the account that somebody can carry to another device or put away. It is the same kind of file as the slot, so the checksum
## holds for it as well. A copy never turns back time: it is only taken in where there is no account that can be opened, or when it is
## the same account and at least as far along as the one here.

const ENDING: String = "sav"
const FOLDER: String = "user://copies"
const ARRIVES: String = "user://arrives.sav"          # what was picked lies here first: on Android it may come from another app


static func name_for(s: GameSession) -> String:
	return "first-expedition-day-%d.%s" % [s.clock.day(), ENDING]


## Writes what counts of a slot to a file. "" or what went wrong.
static func make(slot: String, to: String) -> String:
	var r: Dictionary = IronmanSerializer.newest(slot)
	if r["status"] != IronmanSerializer.Status.OK:
		return said(r["status"])
	IronmanSerializer.write(ARRIVES, r["data"], int(r["number"]))
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ARRIVES)
	IronmanSerializer.erase(ARRIVES)
	var f: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	if f == null:
		return "The copy could not be written there."
	f.store_buffer(bytes)
	f.close()
	if FileAccess.get_file_as_bytes(to) != bytes:
		return "The copy could not be written whole. Is the disk full?"
	return ""


## Puts a copy in the slot. "" or why not.
static func take(from: String, slot: String) -> String:
	var f: FileAccess = FileAccess.open(from, FileAccess.READ)
	if f == null:
		return "That file cannot be read."
	var bytes: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	f = FileAccess.open(ARRIVES, FileAccess.WRITE)
	if f == null:
		return "There is no room on the disk."
	f.store_buffer(bytes)
	f.close()
	var r: Dictionary = IronmanSerializer.read(ARRIVES)
	IronmanSerializer.erase(ARRIVES)
	if r["status"] != IronmanSerializer.Status.OK:
		return "Not a save, or a damaged one. Nothing was changed." if r["status"] == IronmanSerializer.Status.DAMAGED else said(r["status"])
	var here: Dictionary = IronmanSerializer.newest(slot)
	if here["status"] == IronmanSerializer.Status.NEWER:
		return said(here["status"])
	if here["status"] == IronmanSerializer.Status.OK:
		if int(here["data"].get("root", 0)) != int(r["data"].get("root", 0)):
			return "That is another account. The one on this device would be lost, so nothing was changed."
		if int(r["number"]) < int(here["number"]):
			return "That copy is older than what has happened here since. What happened has happened."
	for path: String in [slot, slot + IronmanSerializer.SEAL]:
		if IronmanSerializer.write(path, r["data"], int(r["number"])) != OK:
			return "The save could not be written. Is the disk full?"
	IronmanSerializer.newest(slot)
	return ""


## What a state of the save means, for people.
static func said(status: IronmanSerializer.Status) -> String:
	return {
		IronmanSerializer.Status.OK: "",
		IronmanSerializer.Status.MISSING: "There is no saved account.",
		IronmanSerializer.Status.DAMAGED: "The save is damaged: both the file and the second copy beside it cannot be read. This happens when a disk is full or fails. If you put a copy away, open it here.",
		IronmanSerializer.Status.NEWER: "The saved account was last played in a newer version of the game. Nothing is wrong with it. Update the game and it opens.",
	}[status]
