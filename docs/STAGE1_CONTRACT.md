# Stage 1 contract

Names and shapes that the parts agree on while they are built side by side. Whoever owns a file may add to it. Nobody renames what is here.

## Gaps found against the design document (after the 0.1 gate)
| Area | Document | Build 0.1 | Stage |
|---|---|---|---|
| Fight readability | silhouettes and panic always readable (V.1) | people cover each other in a melee | 1 |
| Lighting | torches and spells light the sprites (XII), sky tint from Stream 0 (XV.1) | flat daylight | 1 |
| Star promotions | armour silhouette, cape, pauldrons, glowing runes (V.2, XV.3) | small changes | 1 |
| Gifts and favorability | II.1, X Gifting Pavilion, tags Scholarly, Martial, Glutton, Pragmatic | missing | 1 |
| Stone composition | II.4, X Composition Altar, 87% | missing, stones only drop | 1 |
| Woodworking and Alchemy | X: bows, shields, barricades, calming potions | missing | 1 |
| Forging minigame | 5 s bar, +10 to +25% | built, needs maker's marks, blueprints, feel | 1 |
| Tactical Post | II.5, VIII: draw paths, group circles, ambush points, formation, aggro | missing | 1 |
| Mock battle | II.5 two-sided wargame | missing | 1 |
| Ruins | II.7: Bloodline Altar, Lost Forge, Stasis Crypt | rubble is decoration | 1 |
| Scavenged weapons | II.7 | a broken weapon only gets weaker | 1 |
| Combat shop | IX, XI.3 | missing | 1 |
| Boss body parts | XVII top bar | one shield | 1 |
| Rankings | II.7, XV.5: 24 rivals with doctrines | renown is a number | 1 |
| Vanguard Quarters, Sparring Arena, terrace assignment | X, I.4 | missing | 1 |
| Housing growth | 8 to 20+ | fixed 8 | 1 |
| Morning and night events | VIII phases 1 and 4: bullying, desertion, mutiny | only post-raid decisions | 1 |
| Home world | XV Stream 0: dimension number, sky, fairy quirk | name only | 1 |
| Audio triggers | XII: anvil when forging, wind chimes, muffled trial, slow-mo heart, static on refusal, chime on fusion | partly | 1 |
| Floors 4 to 10, five mission modes, daily dungeons, bosses 5 and 10 | XI | missing | 2 |
| Floors 11 to 100, rifts, dispatch, codex, Reverse Heaven, all skill recipes | XI, XV, I.6 | missing | 3 |

## Rules that hold for every part
- Old saves load. `tests/fixtures/save_0_1_base.sav` and `save_0_1_raid.sav` were written by the 0.1 build. A field missing from an old save takes its default.
- All chance in `core/` comes from a stream. New tags in `SeedManager.STREAMS`: GIFT 13, COMPOSE 14, DIG 15, EVENT 16, SHOP 17, MOCK 18. RIVALS and HOME_WORLD exist already.
- Commands return `{ok, reason, ...}`. `GameState` has a wrapper with the same name for each command, and saves after it.
- Plain sentences in the interface, sentence case, no dashes as punctuation.
- Numbers in the document win over taste. A departure goes in `docs/DEPARTURES.md`, one line with the reason.

## Facilities (`data/facilities.json`)
New rows, all start at level 0 (not built) in new and old accounts: `workshop` (Woodworking and Alchemy, terrace 2, 3,500), `altar` (Composition Altar, 2, 4,000), `quarters` (Vanguard Quarters, 3, 8,000), `arena` (Sparring Arena, 3, 6,000), `tactics` (Tactical Post, 3, 7,500), `gifts` (Gifting Pavilion, 3, 5,000).
Each row gains `"build_cost"`. `barracks` upgrades raise the beds 8, 12, 16, 20. `citadel.built(id) -> bool`. `upgrade_facility(id)` also builds from level 0. `CitadelState.housing_cap()` becomes an instance method with the same name.
New work stations for `assign_hero_to_station`: `workshop` (activity "Build"), `altar` ("Compose"), `dig` ("Dig"), `tactics` ("Study"), `arena` ("Spar").

## Session commands and queries (`core/GameSession.gd`)
- `gift_catalog() -> Array[Dictionary]` `{id, name, icon, currency, cost, tag, text}`. `give_gift(hero_id, gift_id) -> {reaction: "loved"|"liked"|"cold", loyalty, unlocked}`. HeroData gains `favorability` 0..100, `taste` (one tag), `taste_known`, `last_gift_day`.
- `citadel.elements: Dictionary` `{"fire": n, "water": n, "wind": n}`. `composition_chance() -> float`. `compose_stone() -> {success, chance}` uses one of each and makes one Attribute Stone (`citadel.stones`).
- `workshop_catalog() -> Array` `{id, name, icon, gold, scrap, text}`. `craft_item(id)`. Items land in `citadel.stock: Dictionary` id -> count: `calming_potion`, `healing_potion`, `barricade`. Bows and shields go to the armory. `use_item(hero_id, item_id)`.
- `ruin_sites() -> Array` `{id: "bloodline_altar"|"lost_forge"|"stasis_crypt", name, terrace, state: "buried"|"digging"|"open", progress 0..1, cost, text}`. `start_dig(id)`. Heroes at station `dig` do the work. `use_ruin(id, hero_id := "")`.
- `floor_preview(floor_num) -> FloorBlueprint` for the Tactics screen. Ambush waves are only marked when the Self-Aware Anomaly leads.
- `start_expedition(floor_num, squad, leader_id, plan := {})`. `start_mock(floor_num, squad, leader_id, plan := {}, side := "heroes"|"monsters")` runs in `raid` with `raid.mock == true`, on copies, with nothing lost. `finish_expedition()` ends both.
- Plan: `{"formation": "loose"|"line"|"wedge"|"column", "groups": [{"heroes": [id], "path": [Vector2], "ambush": bool}], "aggro": {hero_id: "nearest"|"ranged"|"weakest"|"boss"|"guard"}}`. It needs the Tactical Post. Without it the plan must be `{}`.
- `combat_shop() -> Array` `{id, name, icon, gems, text, needs_target}`. `buy_in_raid(item_id, at: Vector2)`: `healing_draught`, `nerve_draught`, `spare_weapons`, `field_barricade`, `torch_mastery`, `antidote_craft`, `basic_riding`.
- `rankings() -> Array` sorted, `{rank, name, doctrine, emblem: int, renown, you: bool}`.
- `assign_terrace(hero_id, terrace: 1|2|3)`. HeroData gains `terrace` (default 1). Terrace 3 needs Vanguard Quarters, 5 beds a level.
- `spar(a_id, b_id)` in the Sparring Arena: any two people, reveals hidden growth.
- `home: Dictionary` `{dimension, sky: "dawn_rose"|"pale_gold"|"storm_green"|"cold_blue"|"ash_violet", seal, fairy_quirk, fairy_lines: Dictionary}` from Stream 0, rebuilt, never saved.
- `decision` may now also come from a morning or a night. The same `DecisionOverlay` shows it.

## Combat (`core/combat/`)
- `CombatSimulator.setup(..., plan := {}, mock_side := "")`. Fields `mock`, `plan`, `structures: Array[Dictionary]` `{id, kind: "barricade"|"gate"|"crystal"|"wagon"|"altar"|"bell", pos, hp, max_hp, radius}`, `ground_weapons: Array[Dictionary]` `{kind, look, pos}`, `boss_parts: Array[Dictionary]` `{id, name, hp, max_hp, broken, effect}`.
- New unit fields: `slot` (place around its target), `scavenged` (look name or "").
- New events: `scavenge {uid, look}`, `shop {id, at}`, `part_break {uid, id, name}`, `barricade {at}`, `structure_hit {id, amount}`, `structure_down {id}`, `ambush_sprung {uids}`, `hazard {kind, at}`.
- Melee fighters take places around a target, spread sideways more than in depth, so that at most two bodies overlap on screen.

## Drawing
- `ModularSpriteAssembler.add(...)` keeps its arguments and gains `opts: Dictionary` at the end: `{outline: Color, xray: bool, tint: Color, light: float}`. The sprite owner writes it, the arena and base use it.
- World draw calls stay at 30 or below with 40 people.
- `ThreeTerraceCitadel.PADS` keys are the station and facility ids above, plus `dig`. `set_hour(hour)`, `set_sky(id)`, `show_built(levels: Dictionary)`, `show_ruins(sites: Array)`.
- Sprite layers for scavenged weapons: `main_club`, `main_axe`, `main_bow`, `main_staff`, `main_cleaver`.

## Sound
`Sound.play(name, db)`, `Sound.loop(name, on, db)` for `base_day`, `base_night`, `anvil_far`, `chimes`, `fight`, `boss`, `heartbeat_slow`.
