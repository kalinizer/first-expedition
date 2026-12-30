class_name ServerOverlay extends Sheet
## The way to an account that lies on a server, from the title screen. The account on this device has nothing to do with it.

signal ready_to_play(link: ServerLink)

var _address: LineEdit
var _code: LineEdit
var _word: Label
var _foot: VBoxContainer
var _known: Dictionary
var _link: ServerLink = null
var _paste: bool = false                  # the place for a code is open


## first: what there is to say when it opens, for instance why the last visit ended.
static func make(first: String = "") -> ServerOverlay:
	var o: ServerOverlay = ServerOverlay.new()
	o.ready.connect(func() -> void:
		if first != "":
			o._say(first, true))
	return o


func _ready() -> void:
	setup("Play on a server", 0.62, 0.86, true, "chain")
	_known = ServerLink.remembered()
	body.add_child(UiKit.para("The account lies on the server and not on this device. Without the server there is no game. Your own account here stays as it is.", 15))
	_address = _line("Address", _known["address"], 60)
	body.add_child(UiKit.row([UiKit.label("Address", 15, UiKit.SOFT), UiKit.grow(_address)], 10))
	_word = UiKit.para("", 15, UiKit.TEXT)
	body.add_child(_word)
	body.add_child(UiKit.push())
	_foot = UiKit.col([], 8)
	body.add_child(_foot)
	closed.connect(_let_go)
	tree_exiting.connect(_let_go)
	_choices()


func _line(hint: String, text: String, most: int) -> LineEdit:
	var l: LineEdit = LineEdit.new()
	l.placeholder_text = hint
	l.text = text
	l.max_length = most
	l.custom_minimum_size.y = UiKit.TOUCH
	return l


func _choices() -> void:
	UiKit.clear(_foot)
	var known: bool = str(_known["code"]) != ""
	if _paste:
		_code = _line("Transfer code", "", 40)
		_foot.add_child(UiKit.row([UiKit.grow(_code), UiKit.button("Open", "main", func() -> void: _enter(_code.text), "check")], 8))
		_foot.add_child(UiKit.row([UiKit.button("Back", "", func() -> void:
			_paste = false
			_say("")
			_choices(), "back"), UiKit.grow(UiKit.button("New account", "", _register, "plus"))], 8))
		return
	if known:
		_foot.add_child(UiKit.button("Continue", "main", func() -> void: _enter(_known["code"]), "play"))
	var others: HBoxContainer = UiKit.row([UiKit.grow(UiKit.button("Another account" if known else "I have a code", "", func() -> void:
		_paste = true
		_say("This device remembers one code. Write yours down before you open another account." if known else "")
		_choices(), "person"))], 8)
	if known:
		others.add_child(UiKit.grow(UiKit.button("Show my code", "", _show_code, "eye")))
	else:
		others.add_child(UiKit.grow(UiKit.button("New account", "main", _register, "plus")))
	_foot.add_child(others)


func _say(words: String, bad: bool = false) -> void:
	_word.text = words
	_word.add_theme_color_override("font_color", UiKit.RED if bad else UiKit.TEXT)


func _show_code() -> void:
	_say("%s\nWhoever has this code has the account. Write it down: nobody can give you another one." % _known["code"])


func _register() -> void:
	_start(func(l: ServerLink) -> void: l.open_new(_address.text, ""))


func _enter(code: String) -> void:
	_start(func(l: ServerLink) -> void: l.open_with(_address.text, code))


func _start(how: Callable) -> void:
	if _link != null:
		return
	_link = ServerLink.new()
	_link.refused.connect(func(why: String) -> void:
		_link = null
		_say(why, true))
	_link.entered.connect(_entered)
	_say("Looking for the server.")
	how.call(_link)


func _process(_delta: float) -> void:
	if _link != null:
		_link.poll()


func _entered() -> void:
	var l: ServerLink = _link
	ServerLink.remember(_address.text, l.code)
	_known = ServerLink.remembered()
	if not l.fresh:
		_go()
		return
	# The one moment to see the code: the server does not know it any more
	_show_code()
	UiKit.clear(_foot)
	_foot.add_child(UiKit.row([UiKit.grow(UiKit.button("Copy the code", "", func() -> void: DisplayServer.clipboard_set(l.code), "archive")), UiKit.grow(UiKit.button("Start playing", "main", _go, "play"))], 8))


func _go() -> void:
	var l: ServerLink = _link
	if l == null:
		return
	if l.state != ServerLink.PLAYING:
		_link = null
		_choices()
		_say(ServerLink.WORDS["gone"], true)
		return
	_link = null
	ready_to_play.emit(l)


func _let_go() -> void:
	if _link != null:
		_link.close()
		_link = null
