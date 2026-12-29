# UI design system

The code is the source: `ui/UiKit.gd` (tokens and builders), `ui/parts/Frame.gd` (metalwork), `ui/parts/`. One unit is one dp. The smallest supported screen is 640 x 360.

## The idea
The document asks for a clean, minimal, dark client and not for ornate fantasy. The owner's reference has framed character cards. Both hold with one rule:

**Metalwork belongs to people and to what cannot be undone. Everything pressed all day is plain.**

If frames spread to ordinary panels, they stop meaning anything. Noted in `../DEPARTURES.md`.

## Colour
| Token | Value | Use |
|---|---|---|
| SLATE / CARD / RAISED | 0b090c / 151114 / 1f191c | page / something on it / hovered |
| LINE | 43363a | hairlines and idle borders |
| TEXT / SOFT / FAINT | ede2cb / bdae95 / 998b76 | read this / supporting / notes and disabled |
| MARK | f6e3b4 | the client's own voice, and what is selected |
| EMBER | cf4429 | the slab under the one main action |
| GOLD | dfb050 | value, stars, the leader |
| GREEN / RED / VIOLET / BLUE | a3bd8a / ff6a50 / a893ea / 86b4cc | health and gain / danger and cost you cannot pay / fear, magic, synthesis / breath, frost, water |
| PAPER / SEPIA | ece0c8 / 2b1c18 | only for the dead |
| NIGHT / DUSK / IVORY / GILT | 121829 / 8a90ab / f1e8d4 / cda566 | the title screen only: panels / hairlines / words and the way in / what is lit |

Contrast, computed on SLATE, CARD and RAISED: every text token is 5.2 : 1 or better.
Colour is never the only sign: red text also says what is wrong, a low bar also has its number. One ember-filled button on a screen, at most.

## Type
Barlow for sentences, Barlow Condensed for labels and names, its tabular figures for numbers.

| 13 | 15 | 17 | 20 | 24 | 30 | 40 |
|---|---|---|---|---|---|---|
| note | reading text | name in a list | name on a card, main button | page title | headline | a figure to read at a glance |

Nothing below 13. The title screen's name (44 or 49) and the heartbeat number at a promotion (54) are the only exceptions.
Names shorten with an ellipsis; a reason or a consequence never does, it wraps.

## Space
Gaps are 4, 8, 12 or 16. Groups are told apart by space and one hairline with a small heading, not by boxes in boxes. A page keeps 16 at the sides plus the notch.

## Parts
| Part | Builder | Rules |
|---|---|---|
| Button | `button` | 48 high or more, hairline and one cut corner. The cut corner means "you can press this" and appears nowhere else |
| Main button | `button(.., "main")` | ember slab, one on a screen, says what will happen: "Open the door", not "OK" |
| Row in a list | `line_button` | hairline below; chosen has a lit left edge. Hands drags on to the list |
| Tab | `tab` | words on a hairline, the chosen one underlined |
| Page | `Sheet` | covers the base; title, tabs, close at the top right |
| Side panel | `SidePanel` | when the place it talks about should stay visible |
| Character card | `HeroPlate`, tall or bust | metal by star rank, round ward wall behind, one lit stone per star, name on a rule |
| Fight card | `SquadCard` | same frame, gold for the leader; health, breath, fear, five marks of weapon |
| Wide header | `HeroPlate`, wide | no frame: it is a heading, and one blade of light per star is enough |
| Notice | `Notice.tell` | one sentence about something that cannot be undone. Not for news or errors |
| Title choice | `Pennant.button` | title screen only. The light one is the way in; lit means under the pointer or chosen with the arrow keys |
| Sign on a place | `PlacePins` | 48 to touch, 19 to see. No plate, and no words that stay unless they are red |
| Ink | `assets/ink`, painted by `tools/art/ink.py` | the base only: what hangs from the top, behind a face, behind a place's name. Never behind reading text on a page |
| Fairy caption | HUD | news and advice, three lines; the goal stays readable below it |

There are no tooltips: a phone has no hover. A disabled button says why, in the button or right beside it.

## States
Idle, hover (desktop only), pressed (darker, springs back), chosen (lit edge or underline), disabled (faint, with its reason), and empty (one sentence and the
action that fills it). A price you cannot pay is red and says how much is missing.

## Movement
Pages slide 22 dp and fade in 0.2 s, side panels and the dossier take 0.18 s, numbers count up in 0.5 s. No loops on idle controls. "Moving menus" off removes all of it.

## Getting around
- Base, then a page, then at most one choice inside it. A page opens the next only after it has gone (`Main._next`).
- Android's back: settings, page, dossier, whole island, then "press back again to leave". In a fight it pauses and resumes.
- One finger never moves the camera while it is ordering a fight. Two fingers always do.
- Dismissing, synthesis and evacuation ask twice, on the same button, in the same place.

## Sizes
Measured at 800 x 360 and 1280 x 720 in the test suite, pictures at 740 x 360 and 640 x 360. More than three quarters of the base and of a fight stay free of interface.
A list may scroll, a decision may not: whatever has to be weighed together is visible together.
What is drawn over a fight covers the full screen even when the controls keep clear of a notch.

## Not done
- Nothing here has been seen on a real phone. Touch is synthetic events on a computer.
- No setting for larger text.
