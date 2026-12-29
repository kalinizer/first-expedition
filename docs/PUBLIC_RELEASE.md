# Before a public release: intellectual property points

Factual risk notes, not legal advice. Line numbers are at commit `a957128`; the code moves, so search again before acting. For anything with money or a store listing attached, ask a lawyer.

**Since this was written:** the names players see are placeholders. Code, tests and the design document still hold the old ones.

## The short version

The project states that its names come from someone else's novel (`HANDOFF.md`, `GUIDE.md:133`, `data/names.json` `_note`). Renaming is necessary and probably not sufficient: the premise and several setting elements also follow Pick Me Up, Infinite Gacha (픽 미 업!), credited on Tapas to Hermod, WASAK BASAK and nicesun, copyright A.Tempo Media (https://tapas.io/series/pick-me-up/info, accessed 2026-12-29).

## Names and title wording shown to players

| Item | Where |
|---|---|
| "Pick Me Up" as game title | `data/names.json:3`; drawn large on the title screen, `ui/overlays/TitleScreen.gd:59` |
| App name "Pick Me Up - Prototype 0.1" | `project.godot:6` |
| "Moebius" (company, "Moebius client") | `data/names.json:4`; `ui/overlays/TitleScreen.gd:57`; fairy line `data/home.json:257` |
| "Iselle" (guide fairy) | `data/names.json:5`; `Main.gd:152` and event text through `Tables.word("fairy")` |
| "Townia" (the settlement) | `data/names.json:6`; `ui/hud/MasterCommandHUD.gd:87`, `ui/overlays/ArchiveOverlay.gd:178`, `core/world/HomeWorld.gd:13` |
| "Unmeasurable" difficulty | `data/names.json:7`, `data/banners.json:7`, `ui/overlays/TitleScreen.gd:10`. Whether the novel uses this term was not verified |

`data/names.json` covers the first five, but two things bypass it: `project.godot:6` and `data/home.json:257`.

## Names in code, tests and documents

Not shown to players, but they ship in an exported project or are visible in the repository.

- `MoebiusSummoner`: class in `core/gacha/MoebiusSummoner.gd:1`, used in `core/GameSession.gd:139,157,807`, `ui/overlays/SummonOverlay.gd:39`, `ui/overlays/TitleScreen.gd:148` and several tests.
- `ui/UiKit.gd:2` ("the Moebius client").
- Tests: `tests/cases/s1_base_screens.gd:96` ("Iselle"); `tests/cases/node0_seeds.gd:45` (seed word "townia", tied to a golden value).
- `docs/ART_STYLE.md:31` names the novel in a rule that forbids copying it.

`docs/DESIGN_DOCUMENT.md` is the heaviest item. It summarises the source's characters, lore and late-story events. Lines found:

| Term | Lines |
|---|---|
| Pick Me Up | 1, 3, 7, 16, 727, 823 (Korean title: 3) |
| Creators and studio | 9 |
| Moebius / Mobius | 4, 11, 16, 17, 85, 87, 89, 94, 130, 134, 209, 210, 398, 510, 525, 538, 556, 614, 762, 791, 792, 795, 803, 805, 836, 855, 860, 866 |
| Iselle | 10, 19, 89, 211, 237, 456, 795, 805 |
| Townia | 10, 83, 85, 89, 192, 269 |
| Niflheim(r) | 10, 77, 84, 85, 90, 555 |
| Loki / Han | 10, 19, 41, 77, 83, 85, 89, 90, 131 |
| Other character names | 83 |
| Isratte, Taonere, Friacis, Valhalla | 10, 85, 89, 94 |
| Book of Reverse Heaven | 41, 85, 94, 398, 525, 556, 563, 647, 748, 881 |

The repository has a GitHub remote. Its visibility was not checked. If it is public or becomes public, this document is already published.

## Premise and setting elements close to the source

| Element | In this project | Note |
|---|---|---|
| A phone gacha whose heroes are real people from dying worlds | design document line 17; the "client" framing, `TitleScreen.gd:57`; dimension numbers, `SummonOverlay.gd:170`, `HeroDossierPanel.gd:156` | The most distinctive borrowing |
| Player is "the Master"; a manager fairy guides | `data/home.json:33,261`, `MasterCommandHUD.gd:329`, `Onboarding.gd` | "Master" alone is generic; with fairy and client it adds up |
| Self-aware one-star who has done this before and can see the Master's screen | `MoebiusSummoner.gd:133`, `TitleScreen.gd:10`, `HeroDossierPanel.gd:158`, `core/ai/Appraisal.gd` | Mirrors the source protagonist. Highest priority after names |
| Synthesis, promotion behind a sealed chamber, attribute stones, engravings | `data/facilities.json:9,10`, `HeroDossierPanel.gd:148` | Unit merging and star promotion are genre-common; the sealed-trial presentation is closer |
| Three terraces as a caste; a tower climbed floor by floor | `data/facilities.json` `terraces` | Ranked housing is attributed to the source by wiki summaries (not verified) |
| Named skills and fusions such as Berserk, Indomitability, Exceed | `data/skills.json:33,36,39` | "Exceed" and the fusion structure follow the design document's account of the source; the other two are common words |

Probably the project's own: funerals, lanterns, relic niches, most event text and the generated art. Searches not finding them does not prove absence from the source, and the design document attributes a restaurant and a gifting interface to it while the research notes found no such source for them. The two disagree; treat those as unresolved.

## Legal background, as read on 2026-12-29

- Philippines, RA 8293: original works are protected automatically (sec. 172), including derivative works (sec. 173); ideas, procedures, systems and methods are not (sec. 175). https://lawphil.net/statutes/repacts/ra1997/ra_8293_1997.html
- US Copyright Office Circular 33: names, titles and short phrases are not protected by copyright; trademark may still apply. https://www.copyright.gov/circs/circ33.pdf
- Korea, Supreme Court 2017Da212095: a game's selection and arrangement of elements was protected against a similar game. https://www.scourt.go.kr/eng/supreme/decisions/NewDecisionsView.work?pageIndex=1&seq=389

**Not researched:** trademark registrations for any of these names, Philippine case law on games, Korean protection of characters, app store impersonation policies, and fan-work permissions from the rights holder.

## Before release, settle these

1. New title, client, fairy and settlement names, checked against trademark registers and app stores.
2. Rename `MoebiusSummoner` and the project name; keep old saves loading and update the golden seed test deliberately.
3. Replace the premise wording and rework the self-aware recruit so the source cannot be recognised from it.
4. Remove the source summary from `docs/DESIGN_DOCUMENT.md` in the released repository (git history keeps it).
5. Keep "inspired by" claims out of the store listing unless a lawyer approves.
6. Keep dated sketches and notes showing independent work. Do not trace or feed source panels into image tools.
7. Font licences are in `assets/fonts/`; confirm they ship with the build.

A test for each asset (opinion): could a reader name the source character or scene from it alone? If yes, change it.
