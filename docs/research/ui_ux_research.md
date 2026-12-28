# UI and UX research

Tags: [V] page read through a summarising tool, [S] search summary only, [C] checked in code at `a957128`, [A] internal UI audit of `c705d6a` (screenshots and code reading; no phone).

## Sources

All accessed 2026-12-29.

- Android accessibility: https://developer.android.com/design/ui/mobile/guides/foundations/accessibility
- Android gesture navigation: https://developer.android.com/develop/ui/views/touch-and-input/gestures/gesturenav
- Android display cutouts: https://developer.android.com/develop/ui/views/layout/display-cutout
- Apple, designing for games: https://developer.apple.com/design/human-interface-guidelines/designing-for-games
- Xbox Accessibility Guideline 101: https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101
- Game Accessibility Guidelines: https://gameaccessibilityguidelines.com/full-list/
- Godot quit requests: https://docs.godotengine.org/en/stable/tutorials/inputs/handling_quit_requests.html
- Godot DisplayServer: https://docs.godotengine.org/en/stable/classes/class_displayserver.html

## Findings

Verified only. Godot and Android gesture and cutout pages were fetched for this document. The other numbers come from earlier notes read through a summarising tool or summaries; check the page before hard-coding one.

**Platform guidance**
- Touch targets at least 48 dp; body text no smaller than 12 sp; do not rely on gestures for every action. [V, Android]
- Apple lists a 44 pt default button and 17 pt default text, 11 pt minimum. Its table also shows a 28 pt minimum while the prose says 44, an inconsistency on Apple's page. [V]
- Android's back gesture is an inward swipe from the left or right edge. Games may exclude areas from it, only when needed. Home and quick-switch gestures at the bottom cannot be excluded; immersive mode is the offered route. [V]
- Keep critical text and controls out of the cutout; touch sensitivity there may be lower. [V]
- Godot: Back quits the app when Application > Config > Quit On Go Back is on, which is the default. It also sends `NOTIFICATION_WM_GO_BACK_REQUEST`. [V]
- `DisplayServer.get_display_safe_area()` gives the unobscured rectangle relative to the physical screen. [V]
- Apple's layout page did not render in the fetch; its safe-area wording is not verified here.

**This build [C]**
- `Main._fit_window` uses dpi/160 on mobile (x1.35 for large screens), clamped to at least 740 x 360 logical, and insets `root_control` to the safe area.
- `TacticalSwipeOverlay.gd` and `SummonOverlay.gd` position things with `unproject_position` and never subtract that inset. On a notched phone, fight labels should sit offset. Not run on a device.
- No script handles the go-back request and `project.godot` does not disable quit on go back. So Back quits, including mid-fight.
- Any tap in a fight calls `rally_flare`. The Flare button's `flare_armed` signal has no listener.
- `Main._begin_arrow` blocks on the flat `ARROW_COST` (25), ignoring the Tactical Post discount and the anomaly relay that `CombatSimulator.arrow_cost()` allows.
- The lobby now has a ward map, ward-level taps at far zoom, touchable lanterns, and person picking with a 34 unit radius.

**From the audit [A]**
- Sound base: a real component set in `UiKit.gd`, `TOUCH = 48`, nearly all text 13 or larger, main actions within thumb reach.
- Problems: damage numbers cover names; the dossier's job buttons are cut off; Summon footer and a Build label clip; the goal line hides whenever the fairy speaks; Command Energy costs and squad card bars are not explained.

## Relevant examples

- RimWorld shows mood against break thresholds, built from named causes. [V, https://www.rimworldwiki.com/wiki/Mood] The useful pattern: state, then top causes, then one action that fixes the worst.
- Arknights later added quick-rest and preset controls to its base [S], evidence that routine upkeep needs shortcuts.

## Design implications

- Far zoom selects places and near zoom selects people. The build does this; keep it.
- An unwanted 40-energy flare is worse than one extra press, because it can cost the evacuation that saves someone.
- Back should close the top layer: overlay, then dossier, then pause in a fight, then a confirm on the lobby.
- Every refusal and failed action needs its reason on screen. This is part of fair death.
- Arrow drags that start near the left or right edge can trigger system Back; a drag from a hero standing at the arena edge is exposed to this.

## Technical considerations

- Fix overlay positions by converting viewport coordinates through the overlay's global transform, not by adding the inset by hand in several places.
- Sheet backdrops are children of the inset root, so the world may show in the notch strip [A]; let backdrops fill the screen and inset only content.
- Gesture exclusion rectangles are an Android API; whether Godot 4.8 exposes it without a plugin is not verified.
- Lists made of buttons may not drag-scroll under touch [A, suspected]; test on a device.
- Godot pixel fonts are not used here; Barlow scales freely, so a text size setting is cheap.

## Recommendations

Opinion, in order.

1. **Handle Back** in `Main.gd`: set `quit_on_go_back=false` and respond to the notification.
2. **Arm the flare first,** or remove the button and keep tap. I prefer arming; the doubt is speed in a panic, and `GUIDE.md` documents tap-to-flare as intended, so this is the owner's choice.
3. **Correct overlay coordinates for the safe area** and test with Android's simulated cutout developer option.
4. **Use `order_problem()` for arrows** and reserve the shown price when aiming starts.
5. **Readability in the melee:** one number per target, numbers yield to names, fewer stacked sparks (`TacticalSwipeOverlay.gd`, `ArenaView.gd`).
6. **Teach energy and card bars once,** in the first fight's pause card, and keep the goal line visible under the fairy.
7. **Aim for about 16 sp body text** with a size setting. Xbox's mobile minimum works out near 29 dp of glyph body, well above Android's 12 sp floor; 16 is my compromise and needs a test on the phone.

## Potential risks

- Without a phone test, touch comfort, legibility and gesture conflicts are all unproven.
- Where the scale clamp lowers the factor, 48 logical units can be slightly under 48 dp [A, computed].
- Immersive mode reduces accidental home swipes and also hides clock and battery.
- Confirm prompts on every risky action become reflex taps; reserve them for irreversible ones.
