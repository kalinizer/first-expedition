class_name WordsWall extends RefCounted
## The words nobody answers to any more, in the memorial, each beside whoever knew it last. Only reads.


static func make(m: MemorialArchive) -> VBoxContainer:
	var out: VBoxContainer = UiKit.col([UiKit.section(SalinMoments.table()["page"]["wall"], str(m.words.size()))], 6)
	for i: int in range(m.words.size() - 1, -1, -1):
		var w: Dictionary = m.words[i]
		var text: VBoxContainer = UiKit.col([UiKit.fit(str(w["word"]), 20, UiKit.FAINT, "title"), UiKit.para("%s Day %d." % [w["line"], int(w["day"])], 15, UiKit.SOFT)], 0)
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		var line: HBoxContainer = UiKit.row([UiKit.grow(text)], 12)
		var f: Dictionary = m.of(str(w["last"]))
		if not f.is_empty():
			line.add_child(ArchiveOverlay._drawing(f))
			line.move_child(line.get_child(-1), 0)
		out.add_child(line)
	return out
