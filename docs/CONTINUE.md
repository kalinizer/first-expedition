# Continue here

For whoever carries on: another Claude session, or somebody else's Claude. This page is kept current after every round. If it and an older note disagree, this page wins.

## To the person starting it
1. Clone the repository, switch to the branch `lobby-rings`, and install **Godot 4.8 stable** (standard version, godotengine.org).
2. Start Claude Code in that folder and paste this:

> Read docs/CONTINUE.md, then AGENTS.md and docs/ROADMAP.md. Take the first round in ROADMAP.md that is not ticked and is not marked as needing the owner. Build it, add a check for every new rule, look at it in the real client, run the whole suite, write the log, tick the round, update docs/CONTINUE.md and commit locally. Then take the next one. Do not push, publish, download or create accounts without my yes. Stop when only rounds that need the owner are left.

Only one of you works on this branch at a time. Pull before you start, and hand it back with a push that its owner has agreed to.

## Where it stands, 2 January 2027
- **Build 30** (2 January 2027) has the 500 ideas and the peoples. After it the owner asked for a stop: nothing runs by itself.
- **Build 29** (2 January 2027) has everything on `main` up to its commit: see the end of `docs/BUILD_LIST.md`.
- Build 28 has the tag `build-28`. There is no build 27: the owner's number was taken. It holds build 26 (never published), far fewer cries in a fight, and the one list of everything to build, `docs/BUILD_LIST.md`.
- On 2 January the owner asked for all 317 items of that list, pushed batch by batch.
- **How far that is:** `docs/TRACKER.md` has a row for each of the 317 items: state, evidence, files, test. Change it in the same commit as the code.
- **New since build 28, all in build 29:** sections A, B, F, G, H, I, K and O of the list for the most part, blows with weight (D), sound (J). One line each in `docs/MECHANICS.md`. The lord of Floor 10 fights by `core/combat/BossMoves.gd`, from what `docs/research/fight_vault.md` measured. On phones a fight can be held upright (Settings, `CombatHUD._stand`). Of the 317 what is left needs the owner or people: see the tracker. Next: peoples and cultures for each world, on the branch `cultures`.
- **Peoples** (after build 29): `GameSession.peopled` is set for new accounts only. each world belongs to one of ten ways of building and fighting, with a neighbour and something of its own (`core/world/Peoples.gd`, `data/peoples.json`; none is ever named as a real place). It decides pillars put together from thirty carved parts, what carved things are made of, and which weapons are common. `data/fighting.json` says how a people does the same blow: **for the eye only**, chosen in `Wielding.drawn`, so no fight changes; the new blows are in `data/stances.json`. Written out fully for courts, gates and pulo; the others have a few each. Test `x_peoples`. Houses from before keep their weapons. Clothes come next.
- Chance has its own stream for each system (`core/rng/SeedManager.gd`): the next free number is 129. Never reuse or renumber one, or every world changes.
- Still things are carved as text with Sculta (`tools/world/carved/*.sculta`, then `python3 tools/world/carve.py`, see its head): strong outline and large edges there, and grain, wear, moss, dirt, rain and snow from the world shader. Whoever has bones (people, monsters) and what is baked stays with Blender. Look at a piece with `tests/PieceSheet.gd`, at a landmark in the game with `landmark 1` in a `tests/Drive.gd` plan.
- On `joined` and not in build 25: everybody who is called gets the new kind of figure and a look of their own (`StarLook.born()`), credits in Settings, captions for sounds, a lid that can turn up after Floor 1, and a World page that waits for Floor 10 but for what somebody asked or told.
- Since then, also on `joined`: promotion that can be prepared for, writs and the hard climb (`core/citadel/StarRoad.gd`, `data/star_road.json`, test `x_star_road`); hands that close round what they hold and shields that go round bodies (`render/motion/Hands.gd`, test `x_hands`, close-ups with `tools/dev/HandsRun.gd`); a base with forty people that costs less; people at home walk round tables and anvils (`ROOMS`, "things", in `ThreeTerraceCitadel.gd`). Hands and ways change the picture only, never a fight.
- **New people:** `HEROES_HANDOFF.md` section 6, step 5. The sheets are in `docs/heroes/` (10 to 12) and come from `tools/hero/Batch.gd`. The owner has to see them before step 6. Beards, lines of age, freckles and burns are masks painted by `tools/hero/signs.py`. There are twelve haircuts for each body; `"cuts": 2` in `HeroData.visual` marks who was called since, so that nobody older changes. The heel through a long coat and the lining at the armpit are mended.
- 164 cases, more than 8,300 checks. What is built and what comes next: `docs/BUILD_LIST.md`. Not run on a real phone yet.

## Where it stood, 30 December 2026
- Branch `lobby-rings`, joined with the owner's `visual-overhaul` and then put on `main`: the living lobby, the new look of home, world and fights, the recorded sounds, rounds 10 to 17, and the whole cast in 3D.
- Two people work on this now: read `docs/SPLIT.md` for who owns what. **Figures and their data (`tools/figures`, `assets/live`, `render/hero/LiveFigures.gd`) belong to the owner's side: ask before touching them.**
- 99 cases, more than 5,300 checks. Build 17 is older than the living worlds; build 18 is not made yet.
- **Living worlds are in** (`docs/LIVING_WORLD.md`): every new account has a history that decides its floors, enemies, keepers, bosses and errands. Do not change the acts in `data/history.json` without a version for accounts that already play: the history is made again from the seed each time.
- **Three systems on top of that** (`docs/THREE_SYSTEMS.md`): the sides act by themselves (`Moves.gd`), people expect things of the Master and act on it (`Reading.gd`), and survivors tell a fight otherwise than it was (`Accounts.gd`).
- Checklist (`docs/NOVEL_CHECKLIST.md`, 40 items): 21 done, 7 partly, 12 open. The order is in `docs/ROADMAP.md`.
- **Next: nothing is free to take.** Rounds 1 to 24, 28, 29 and the living worlds are done, and Floors 21 to 30 of round 25. Everything is joined on `lobby-rings`. Floors 31 to 100 are on hold by the owner's decision, the ending (26) needs the owner's story, and the moving base (27) needs a yes from the owner. The next build number is 18: server and app now speak version 2, so build 17 cannot use the server.
- Joined with the owner's newest `visual-overhaul` on 30 December 2026: speed on a tablet, one-finger touch, and minds that learn (`docs/EVOLUTION.md`).
- **New on `visual-overhaul`, 30 December 2026:** floors to explore (`docs/EXPLORING.md`), people who grab what lies there, promotion as a walk through somebody's own past, and a tool that films teasers out of real fights (`tools/teaser`). The logs are at the end of `docs/ROADMAP.md`.
- For the look read `docs/visual-style.md` and `docs/visual/`; for where the sounds come from, `docs/licenses.md`.
- Partly done by later work, so read the code first: house rules (`House.gd`), enemies who come back (`Nemesis.gd`), stories from the past (`past_*` in `data/events.json`), hometowns, five and six stars.

## Commands
```
export GODOT=/path/to/godot            # on a Mac: .../Godot.app/Contents/MacOS/Godot
tools/dev/cases.sh                     # the whole suite, three cases at a time
tools/dev/cases.sh -j 2 x_house        # one case
tools/dev/shot.sh plan.txt out 1280x720   # pictures of the real client, see tests/Drive.gd
"$GODOT" --headless --path . --script res://tests/Climb.gd -- 4 Standard 1   # whole accounts, for balance
```
On 8 GB of memory run at most three Godot processes at once.

## What the owner wants
- Attachment and loss first. Depth in what exists before more buttons. Little micromanagement.
- Adult and drawn: ink lines, hard shadow. Not doll-like. No AI images. For people the style approved on 1 January 2027 counts: `HEROES_HANDOFF.md`.
- Straight answers, criticism where it is deserved, nothing claimed that was not tested. English or Taglish.
- "Infinite" means every seed is its own world and its own base. One seed is one world for everybody in it.

## Not in the repository
- The films themselves. The tool for the teaser out of real fights is `tools/teaser`; the earlier trailer in drawn panels and its tools are elsewhere.
- Builds and export templates. Release files are made on the owner's computer.

## Only with the owner's yes
Pushing, publishing, downloads, accounts with any service, anything reachable from the internet, money, final names.

## The 500 ideas (2 January 2027)

`docs/IDEAS_500.md` is the list, built in the order at its end. What carries most of them:

- **Small moments at home**: `core/ai/Scenes.gd`, `data/scenes.json`. A scene says whom it needs, what is said, and what follows days later with the same people; when one of them dies the rest of it breaks off and is said so. Seen through `HomeLife` (kind "scene"), places in `HouseholdView.PLACES`, read again in `ui/overlays/HouseBook.gd` (Archive, Log). Stream SCENE (128). Look at one: `scene <key>` in a Drive plan.
- **Met on the way up, and no fight**: `data/met.json` beside the three old ones, `core/combat/Surprise.gd`. "shows" puts pieces there, "or" lets a way turn out differently. Look at one: `met <key>` in a Drive plan.
- **What a people puts up at home**: `Peoples.at_home`, pieces `ho_<people>_<gate|lamp|water|shrine>` from `tools/world/carved/homes.sculta`, placed by `HouseholdView`.
- **Worn pieces** `tools/figures/worn/worn.sculta`: modelled, not in the game yet.

## Hats, plates and ornaments from home

`tools/figures/worn/worn.sculta` is the source, `tools/figures/worn.py` bakes it into `assets/star/worn.glb` and `worn.json`, `render/star/Worn.gd` hangs each piece on one bone,
on the copy that fights and on the detailed one. `worn.json` holds how far the inside of each hat is in every direction, and hair is pressed to that. Who has what: `adorns` and
`adorned` in `data/peoples.json`, decided once when somebody comes (`GameSession._welcome`), kept in their `visual`. Plates of a people replace the plain ones only where rank has given
plates, so rank can still be read. Masks that hide a face were carved and are left out on purpose. Pictures: `tests/ClothesSheet.gd` and `tools/hero/Shots.gd`. Tests: `x_worn`, `x_folk`.

## What came with the second part of the 500 ideas (2 January 2027)

- `core/combat/Styles.gd` (data/styles.json): what a way of fighting does besides hurting. `core/combat/Theirs.gd` (data/theirs.json): one of them who is somebody. Both keep their notes in `sim.mind`, **never in `sim.tour`**: a tour that is not empty makes an open land out of a saved fight.
- `core/ai/Finds.gd` (data/finds.json, events `find_*`): what a squad brings home that is no loot, and what stays in the house. Any choice in data/events.json can leave something there: `"keep": id`, with a row under `kept` in data/finds.json. `"tale"` is a deed that is told of you. What everything together does a day is capped (`most`).
- `core/tower/Oddities.gd` (data/oddities.json): small things in the Tower that are not right, once each, collected in the house book.
- `core/ai/Needs.gd`: the tab Soon among the people (what cannot wait, soonest first), and the search that understands "the cook".
- `Worn.ready()` reads the hats **on the main thread, before anybody sews**. A mesh asked for in a worker waits for the main thread; with a lock round it the game stood still for ever. No lock around a call to the engine.

## Lists, weather on people, and the last one standing (2 January 2027)

- **An ordinary wind-up is let go of before the blow lands** (`ArenaView._winds_up`, `LETS_GO`). Until build 29 every ordinary enemy struck with the arm still up. `x_motion` holds the miss under 30 cm now.
- `core/ai/Since.gd`: what is new about somebody since their page was last read (`hearth["looked"]`); `Since.waits` is the wet ink in the list, and it does not dry by asking.
- `ui/parts/HeldName.gd`: hold a row, see who they are close to. Any button: `HeldName.on(button, makes_the_words)`. Letting go is no press.
- `ui/overlays/OnlyTheYard.gd` (settings): no words, time goes on, a tap ends it. `Main._looking()` is true there and in the photo mode: one looks around and touches nothing.
- `ui/ReadAloud.gd`: the device's own voice, off unless switched on. The game brings no voice.
- Snow on shoulders: instance uniform `snow` (index 13) of `star_fight.gdshader`, `CitadelCrowd._snowed_on`, on snow floors `ArenaView`. Melts at the oven, the forge and in bed.
- `ArenaView.last_one()`: when one of several is left, the camera stays with them and the way home begins 1.8 s later.
- `core/ai/Customs.gd` (`ways` in data/peoples.json): greeting, colour of mourning, a stance that was shown, planted trees. A scene leaves something behind with `"does": "greet" | "teach" | "plant"`. Greetings are the moves `greet_*` in data/stances.json; `CitadelCrowd.greet` plays them once a day for two who begin to talk.

## The last stretch of the 500 ideas (2 January 2027)

- **What a small scene goes on doing for days**: `core/ai/Lasting.gd` (the barred gate, straw, a bargain, a feast, a lamp), and what it leaves behind: `Scenes._leaves`.
- **Somebody goes out for a year and comes back another**: `core/ai/Wanderer.gd`, event `wander`.
- **At hand**: a page pinned to the edge (`ui/hud/PinnedPage.gd`), underlined numbers (`HandLine.gd`), a torn page over a lost floor (`LastPage.gd`).
- **The album**: every tenth evening at 17h the wall draws the house (`ui/HousePicture.gd`), seen in `ui/overlays/HouseBook.gd`.
- **Light through a roof that is gone**: `render/arena/Beams.gd`, only in great stone houses on a clear day, in the three rooms nearest to where the squad comes in.
- **Hold and draw**: a face held shows its card; drawn onto another it hands on the work (`ui/parts/HeldName.gd`). It reads the finger out of the events, never the system's pointer. The day so far is a strip under the name of the place (`ui/hud/DayStrip.gd`), gear can be seen on somebody before it is given (`ui/parts/GearTry.gd`), and the house has a crest out of signs that have to be found (`core/citadel/Crest.gd`). In a Drive plan `carry x y x y` holds, draws and keeps the finger down.
- **All 500 are in.** Theirs (`core/combat/Theirs.gd`): a friend dragged off, a guard who pretends to sleep, getting under a tree in the rain, leeches, whoever went first is not seen. Look only: people in puddles (`GroundMesh.mirror`, uniforms `walker_*` of `world_ground.gdshader`), black shapes before a fire in the last seconds of a dim fight (`render/arena/Silhouettes.gd`; `black` in ArenaShots shows it), the hands that got a present (`ui/parts/GivenHands.gd`). Sound: rain by the roof one is near to, the well chain, chalk, a pot and its lid, thunder where there is no sky. All loops together have to stay under 4 MB (`s1_fight_screens`), and there are 15 KB left.
