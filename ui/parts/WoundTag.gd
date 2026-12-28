class_name WoundTag extends RefCounted
## How the client shows that somebody is hurt: a red tag with the time that is left. What a wound is and
## how long it takes is up to core: see Wounds.gd and GameSession.recovery_hours().


static func hurt(h: HeroData) -> bool:
	return not h.persistent_injuries.is_empty()


## How long until they are well, in a few words: "9 hours", "2 days".
static func left(h: HeroData) -> String:
	return Wounds.span(GameState.session.recovery_hours(h))


## A small red tag for the corner of a card, or null for somebody who is well.
static func tag(h: HeroData) -> Control:
	if not hurt(h):
		return null
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = UiKit.cut(Color("7f1530"), Color(UiKit.RED, 0.0), 6.0, 5)
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(UiKit.row([UiKit.glyph("cross", 13, Color("ffd9df")), UiKit.label(left(h), 13, Color("ffe9ec"), "mono")], 4))
	return p
