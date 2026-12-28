# Research: design pillars

Written 2026-12-29 against commit `a957128`. Six documents follow: game design, visual direction, pixel art, UI/UX, technical, competitive analysis. Intellectual property points are in `../PUBLIC_RELEASE.md`.

The pillars are a judgement drawn from the research. No study measured which of them produces attachment. The owner has confirmed the first.

| # | Pillar | What it rules out |
|---|---|---|
| 1 | **Attachment and loss come first.** Each recruit is recognisable within minutes, relationships change what people do, and a death leaves something behind in the lobby. | Any feature that makes people interchangeable: duplicates, revival, a protected core squad that never risks anything, growth you can buy faster than you can live it. |
| 2 | **Every death can be explained.** Threats are shown before commitment, leaving has a stated price, and the recap names the chain of causes. | Hidden dice that kill, unexplained refusal, reload scumming, and punishing rules added without warning. |
| 3 | **People have a will, and the reason shows.** Heroes may hesitate or refuse, predictably, and the screen says why. | Perfect remote control, random disobedience, and attributes or meters that never change behaviour. |
| 4 | **The lobby tells you who is hurting before you open a menu.** Pose, place and light carry state; panels explain it. | Ambient wandering that means nothing, progress shown only as numbers, and walking or tapping chores between the player and a routine action. |
| 5 | **Legible on a phone, proven on a phone.** 48 dp targets, readable text, faces in portraits, silhouettes in the world. | Detail that only exists when zoomed in on a desktop, and any performance claim taken from headless tests or a Mac. |
| 6 | **Depth comes from people and knowledge on three floors.** Conditions, compositions, scouting and history vary a run. | New floors, and variants that change only numbers. |
| 7 | **Borrow structures, own the expression.** The gacha-from-below idea is an influence; names, people, places, art and premise become ours before release. | Names, scenes, designs or lore from Pick Me Up or anyone else, and traced or panel-referenced art. |

## Do these first (opinion)

1. Re-pack or split `assets/sprites.png` (6144 x 5496) to fit 4096 px, then run a debug export on the weakest target device. See `technical_research.md`.
2. Give a death a longer life than a lantern: the named empty bed, a changed friend, a short dying beat in the fight. See `game_design_research.md`.
3. Fix the three phone-facing faults still in code: accidental flare on any tap, fight labels not corrected for the safe area, and Android Back quitting mid-fight. See `ui_ux_research.md`.

## How to read the evidence tags

- **[V]** a page was fetched and read, through a summarising tool, so wording is a paraphrase of a paraphrase.
- **[S]** seen only in a search-result summary. Not verified.
- **[C]** checked in this repository at `a957128`.
- **[A]** from an internal audit of `c705d6a` (art, UI, systems, QA). The audit files are outside the repository.
