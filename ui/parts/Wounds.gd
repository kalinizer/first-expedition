class_name Wounds extends RefCounted
## How the client shows that somebody is hurt: a red tag with the time that is left. What a wound is and
## how long it takes is up to core. It may offer recovery_text(hero) and wounds_of(hero).


static func hurt(h: HeroData) -> bool:
	var s: GameSession = GameState.session
	if s != null and s.has_method("wounds_of"):
		return not (s.call("wounds_of", h) as Array).is_empty()
	return not h.persistent_injuries.is_empty()


## How long until they are well, in a few words: "18 h", "2 days".
static func left(h: HeroData) -> String:
	var s: GameSession = GameState.session
	if s != null and s.has_method("recovery_text"):
		var said: String = str(s.call("recovery_text", h))
		if said != "":
			return said
	var most: float = 0.0
	for i: String in h.persistent_injuries:
		most = maxf(most, float(h.injury_hours.get(i, 0.0)))
	return "%d h" % ceili(most) if most < 48.0 else "%d days" % ceili(most / 24.0)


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
