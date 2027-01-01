extends TestCase
## A copy of the save: what goes out comes in again, and it never turns back time.


func run() -> void:
	var slot: String = "user://copies_slot_%d.sav" % OS.get_process_id()
	var other: String = "user://copies_out_%d.sav" % OS.get_process_id()
	IronmanSerializer.erase(slot)
	check(SaveCopy.make(slot, other) != "", "without an account there is nothing to copy")
	IronmanSerializer.keep(slot, {"root": 7, "what": "first"}, true)
	same(SaveCopy.make(slot, other), "", "a copy is written")
	same(IronmanSerializer.read(other)["data"]["what"], "first", "and is a whole save")
	IronmanSerializer.keep(slot, {"root": 7, "what": "second"}, true)
	check(SaveCopy.take(other, slot).contains("older"), "an older copy does not undo what happened")
	same(IronmanSerializer.newest(slot)["data"]["what"], "second", "and changes nothing")
	# Both files damaged
	for p: String in [slot, slot + IronmanSerializer.SEAL]:
		var b: PackedByteArray = FileAccess.get_file_as_bytes(p)
		b[60] = b[60] ^ 255
		var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(b)
		f.close()
	same(IronmanSerializer.newest(slot)["status"], IronmanSerializer.Status.DAMAGED, "both files broken")
	check(SaveCopy.said(IronmanSerializer.Status.DAMAGED).contains("copy"), "the words for it say what one can do")
	same(SaveCopy.take(other, slot), "", "then the copy opens")
	var back: Dictionary = IronmanSerializer.newest(slot)
	check(back["data"]["what"] == "first" and not back["put_back"], "and counts as the account", str(back))
	same(SaveCopy.take(other, slot), "", "the same one twice does no harm")
	# Another account, and something that is no save
	IronmanSerializer.write(other, {"root": 8}, 99)
	check(SaveCopy.take(other, slot).contains("another account"), "another account does not replace this one")
	IronmanSerializer.erase(slot)
	same(SaveCopy.take(other, slot), "", "but moves in where there is none")
	var junk: FileAccess = FileAccess.open(other, FileAccess.WRITE)
	junk.store_string("a letter and not a save, long enough to be looked at")
	junk.close()
	check(SaveCopy.take(other, slot).contains("Nothing was changed"), "a file that is no save is turned away")
	same(IronmanSerializer.newest(slot)["data"]["root"], 8, "and the account stays")
	check(not FileAccess.file_exists(SaveCopy.ARRIVES), "nothing is left lying about")
	for p: String in [slot, other]:
		IronmanSerializer.erase(p)
	finished = true
