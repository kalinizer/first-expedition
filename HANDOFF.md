# HANDOFF

**Working on how heroes look? Read `HEROES_HANDOFF.md`: the approved style, how the models are built, and what is left.**

**Carrying on? Start with `docs/CONTINUE.md`: the current state, the next step and the commands. The branch notes below are history.**

A Godot 4.8 game, written in typed GDScript. You are the Master behind a phone client: you summon people who cannot be replaced, house and
train them in a three-terrace settlement, and send five of them into a tower. You give orders, they decide whether to obey, and the dead stay
dead. The design is the owner's own document: `docs/DESIGN_DOCUMENT.md`. Prototype 0.1 (its Part XVI gate) is finished. We are improving it.

## What the owner has decided, in order
1. Build Prototype 0.1 from the document, using subagents. Done, on `main`.
2. "looks fine ig but keep on improve it according to the specs", then "improve everything".
3. Twenty floors are built (`floors` in `data/floors_1_20.json`). Floors 1 to 3 stay as they are. The owner adds more during the alpha: a new row is a new floor.
4. **Sprites and UI come first**, mechanics beside them.
5. The next build must come with old and new pictures side by side, a playable zip and a short video.
6. The owner prefers this build over another agent's attempt (`moebius-first-expedition`). A piece of it may be reused if it is clearly better.
7. Sprites should look like anime: readable faces and eyes, distinct hair, clean lines, cel shading. This wins over the document's art rules.
   Original designs only, nothing traced from the novel, the webtoon or another artist. The style is shown to the owner on one hero and one
   enemy before every sprite is redone.

They want direct answers, criticism when it is deserved, tested claims only, and nothing that looks generically AI-made.
Where you disagree with the document, keep the document's rule and note it in `docs/DEPARTURES.md`.

## Branches
| Branch | State |
|---|---|
| `main` | Prototype 0.1, playable. 384 checks pass. Plus this file and the contract |
| `work` | Everything below merged together. This is where to continue. See "State of `work`" |
| `s1-systems` | Done. Gifts, stone composition, workshop, ruins, terraces, sparring, rankings, morning and night events, home world. 510 checks pass |
| `s1-combat` | Half done. Setup with plan and mock side, places around a target, shop, barricades, ground weapons and boss parts started. 388 pass |
| `s1-sprites` | Art done to a first good state: 64 px people, new monsters, lighting on sprites, outline and see-through options. 384 pass |
| `s1-arena` | Mostly done: lighting, ground, effects, eight looks. Not merged with the new sprites. 384 pass |
| `s1-base` | Mostly done: three terraces, day and night, facilities in three states, ruins, crowd. 507 pass |
| `s1-uibase` | Screens built, tests unfinished. 572 pass, 4 fail |
| `s1-uifight` | Screens and sound built: tactics table, mock battle, shop tray, boss parts, music. 563 pass |

The `s1-*` branches are kept as history. Do not build on them.

## State of `lobby-rings` (newest, not merged, not pushed)
Built on `work`: the round base, black, bone and red screens, painted portraits (`render/portrait/`, why in `docs/research/engine_direction.md`), and nearly every missing rule of
the document. `docs/GAPS.md` lists what is left. New cases: `x_people`, `x_craft`, `x_portal`, `x_portraits`. A new case must be added to the list in `tests/HeadlessSuite.gd`.

## State of `work`
All seven parts are merged and the suite passes (643 checks). Split now, each on its own branch from `work`:
- `w-anime`: the anime sprites (`tools/sprites/`, `tools/gen_sprites.py`, `render/hero/`, `ui/parts/Portrait.gd`).
- `w-combat`: finishing the mechanics in fights (`core/combat/`, `tests/Overlap*.gd`, `tests/Soak.gd`, `tests/Bot.gd`).
- `w-screens`: every screen, the fight controls, icons, type and motion (`ui/`, `Main.gd`, `tools/gen_icons.py`).
- `w-world`: base and arena drawing, draw calls, frame cost (`render/` except `render/hero/`).

## Next steps, in order
1. Merge those four when they are green. 2. Old and new pictures side by side. 3. A playable build with a video.
4. Go through `docs/STAGE1_CONTRACT.md` again for whatever is still thin.

## Set up
- **Godot 4.8 stable**, standard version, from godotengine.org. No add-ons. `godot` must be on the PATH for the scripts.
- Open: `godot --path . --import` once, then `godot --path .`
- Check, in this order, after every change (exit code 0 needed, and any engine warning fails the suite):
  ```
  godot --headless --path . --import
  godot --headless --path . --script res://tests/HeadlessSuite.gd
  ```
- Pictures of the real client, driven by real touch events: `tools/dev/shot.sh plan.txt out_dir [WxH]`. `tests/Drive.gd` explains the plan
  lines. On Linux without a screen it needs `xvfb-run` and a software Vulkan driver (Mesa lavapipe).
- Balance: `tools/dev/soak.sh 7` plays 28 simulated accounts. `tests/kill_test.sh` kills the game mid-save and compares.
- Art is generated: `tools/gen_*.py` need Python 3, numpy and Pillow. Edit the scripts, not the PNG files.

## Where things live
- `core/`: the whole game with no scene. `GameSession` holds one account and every command. `GameState` (autoload) wraps it and saves after
  each command. `CombatSimulator` runs a fight in fixed 0.05 s steps.
- `data/*.json`: every number, name and line of event text. `data/names.json` holds the proper nouns.
- `render/`: draws what `core/` says. `ui/`: screens. A rule in either folder is a bug.
- `tests/cases/`: one file per area. `tests/fixtures/`: two saves written by 0.1, which must keep loading.
- `docs/STAGE1_CONTRACT.md`: the 22 gaps against the document, and the names all parts agreed on.

## Traps
- `assets/sprites.png` stores palette numbers, not colours. Never mark that sampler `source_color`.
- All chance in `core/` comes from `DeterministicStream`. Never use `randf()`, `randi()` or `hash()` there. A new kind of chance needs a new tag.
- Whatever changes a fight's outcome must be in `CombatSimulator.to_dict()`, `CombatUnit.FIELDS` or `HeroData.FIELDS`.
- A `--script` main script cannot name autoloads or classes that use them. Load a second script from it, as `tests/Drive.gd` does, or it hangs.
- Full-screen controls need `set_anchors_and_offsets_preset`, not `set_anchors_preset`.
- Upright sprites seen from 50 degrees look squashed. `fit_to_pitch` draws them taller. `docs/upright_compare.png` shows why.
- Morning events arrive through `decision`. Any code that passes time must be ready to answer one.

## Where the document contradicts itself
`GUIDE.md` has the table with what was chosen and which file changes it: beds, sprite tilt, clock, levy, refusal, dispatch.

## Not known
Never run on a phone, a tablet or a Mac. Frame rate unknown. Nobody has listened to the sounds. The names shown are placeholders: a
public release needs its own names and premise.

## Night of 29 December
Done on `lobby-rings`, local only: macOS export preset, one bug-hunt round (`S/BUGS.md`), people and witness systems, dawn choices, visible bonds in
fights, larger text, first-arrival line, art sample (`docs/art/sample`, not adopted), research (`docs/research/novel_systems.md`), name proposals.
New cases: `x_witness`, `x_fight_bonds`. Stage 8: buildings open by mixed conditions and can trade ground (case `x_areas`). Not started: the two
dimension looks. A real second layout means untangling absolute coordinates in `FacilityBuilder`, `TerraceBuilder` and `CitadelCrowd` first.

## Faces from genes
Living portraits are now 3D people put together in the game (`render/portrait/Person*.gd`, library `assets/people`, built by `tools/people`), with a
design tool for us (only when run from the editor, players never see it). Start at `docs/characters/CHARACTER_GENERATION_ARCHITECTURE.md`. New case: `x_dna`. The old painter stays as the fallback.

## The loop
`docs/LOOP_BRIEF.md` holds what is being worked on, in rounds, and the log of each. Missions: a row in `missions` of `data/floors_1_20.json`,
measured with `tests/MissionTrial.gd`, case `x_missions`. Kinds of faces: `data/looks.json` and `core/hero/Looks.gd`, case `x_dna`.
How monsters fight: `way` on each monster in `data/floors_1_20.json`, used in `CombatSimulator._think_monster`. Case `x_ways`.

## Bases from the seed
`core/world/HomeMaker.gd` makes them (version 2 with `HomePlan.gd` and `data/base_archetypes.json`; `own:1:` accounts keep theirs), `data/home_ground.json` holds the parts, `render/citadel/GroundBuilder.gd` and `SceneryBuilder.gd` draw them. **Whatever changes where something stands must raise `HomeMaker.VERSION`** and
keep the old way for older accounts, once a build with it is out. Case `x_dimensions`. Everything in the game on one page: `docs/GAME_OVERVIEW.md`.

## After the pasted briefs (30 December)
- `core/citadel/Wards.gd` (ruins), `House.gd` with `data/decrees.json` (rules), `core/tower/Nemesis.gd`, `core/tower/TowerWorld.gd`. Cases `x_wards`, `x_house`, `x_tower_world`, `x_plans_a` to `e`.
- Figures: every movement is a row in `data/sprite_frames.json`, read by both `tools/art/rig.py` and `ModularSpriteAssembler`. `tools/art/bake.py` draws them again. The sheet is 8192x7312, about 60 MB on the graphics card. The limit is 8192, and no phone has loaded it yet.
- Streams `KIN` 43 and `ELITE` 44 are taken. The next free number stands in `docs/CONTINUE.md`.
