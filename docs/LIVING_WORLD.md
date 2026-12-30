# Living worlds: how a world's history runs through the game

A new account's seed gives its world 10 to 14 events before the player arrives. Everything below comes from them. Old accounts keep playing exactly as they did (`GameSession.lived` is false for them).

```
seed ─ Annals ── who, what, why, who knows, who lies ──┬─ Remnants ── floors: whose, what it was, enemies, marks, bosses
                                                       ├─ Keepers ─── who stands in front of which page
                                                       ├─ Saga ────── the long story, its truth and its endings
player ─ Lore ── told, proven, public, standing ───────┤
                                                       └─ Errands ─── what people ask, and what comes of it ─┐
          ▲──────────────────────────────────────────────────────────────────────────────────────────────────┘
```

## The parts
| File | What it does |
|---|---|
| `core/world/Annals.gd`, `data/history.json` | The history. 5 sides of 11 kinds, each with a want and a nature. 30 acts with conditions and effects on facts. An act can only happen if its facts are there and somebody has a reason. Every event keeps its causes, who did it, to whom, who knows, the truth, the lie, the proof and what is left. `faults()` refuses a world where a cause comes later than its effect, a dead person acts or the end has no reason; then the next try is made |
| `core/world/Lore.gd` | What this account knows. Being **told** is not **proof**. Said in the yard it is **public**, and whoever did it turns on you. Standing per side from -6 to 6: at -3 hostile, at +3 friendly. A grudge shrinks by one every fifth day, and a request nobody answered costs goodwill but never makes an enemy |
| `core/world/Errands.gd`, `data/errands.json` | Ten kinds of errand, each made from a situation: something said and not proven, somebody who was there and lives, a known culprit, a keeper who ran, unburied dead, two sides after the same page. Four kinds end in a choice of three |
| `core/tower/Remnants.gd` | Which event each floor was. The band that suits its holder, marks of that side or of what it made, six twists (a quarrel, somebody behind you, a barricade, a store, the made ones, nothing), names and habits for bosses |
| `core/combat/Marks.gd` | 28 marks that do something: get up again, mend, give blows back, drink, frighten, chill, strike first, grow stronger near death, burst, make others braver |
| `core/tower/Keepers.gd`, `core/world/Saga.gd` | Keepers guard the proof of a real event. One who runs comes back and knows you. The long story names the people the history names, and has a fourth ending for whoever proved at least 60% |
| `ui/` | The door and the floor map say what the place was and who holds it. The report opens with what was found out. Archive, World shows the history with its gaps, the sides, and what changed since you came |
| `render/arena/ArenaSet.gd` | Crates, tents, stakes, graves, cages or burnt posts along the far edge, after what happened there |

Changed besides: `GameSession`, `CombatSimulator`, `TowerGenerator`, `FloorBlueprint`, `MonsterFactory`, `Rewatch`, `HomeDimension`, `SeedManager` (streams 67 and 68), `data/events.json`, `data/saga.json`. No new dependency.

## What is saved
`lived`, and `lore`: `told`, `proof`, `public`, `lost`, `stand`, `log`, `loose`, `dead`, `relics`, `errands`. The history itself is not saved, the seed makes it again. **So the acts in `data/history.json` must not change for accounts that already play**, or their past changes under them. A raid keeps the `mood` it began with, so that a saved or rewatched fight stays the same.

## Measured
- 300 worlds: none with a fault, at most 3 tries, about 14 events and 20 causes each, about 12 ms per world on this Mac. No two went the same way. Two worlds share 6% of what happened on average (same act by the same kind of side) and 67% at most.
- 60 Towers: all different. Over 380 different people as bosses.
- The same 36 squads, one level range, Floors 2 to 24:

| | won | dead of 180 |
|---|---|---|
| no history | 14 | 124 |
| history, nobody minds you | 13 | 128 |
| the holder hates you | 13 | 134 |
| the holder likes you | 17 | 108 |

Whole accounts, eight worlds played by the test player with and without their history (seven minutes each at most, so not all reached the top):

| | trips | dead for each trip | highest floor, average |
|---|---|---|---|
| without | 777 | 0.58 | 26.6 |
| with | 747 | 0.49 | 26.5 |

An earlier version was worse (0.58 against 0.43 over four worlds), because grudges never faded. Single accounts differ far more than this, so read it as "no harder", not as "easier".

36 fights show the direction, not the exact size. Run again with `tests/LoreBalanceRun.gd`.

## What it does not do
- **The sides act by themselves since 31 December 2026** (`core/world/Moves.gd`, `docs/THREE_SYSTEMS.md`): they take floors, burn, make peace and break it. They do not fight wars that can be watched; what happens is told, and seen on the floors.
- The maps, the goals and the bodies of enemies and bosses are the ones that exist. History chooses, marks, names and dresses them.
- All text is by hand and in English: two or three ways to say each thing. Somebody who plays many accounts will meet a sentence again.
- No person has played it yet. It was tested by programs and looked at in pictures.
- Accounts from before have no history.

## Tests
`tests/cases/x_annals.gd` (the history), `tests/cases/x_lore.gd` (knowledge, all ten errands, fights, marks, endings, saves, old accounts), and `x_saga`, `x_keepers`, `x_rewatch`, `x_server` for what it touches.

## Pictures
From the real client, 30 December 2026, in `docs/visual/living_world/`: [World page](visual/living_world/world.jpg), [an errand](visual/living_world/errand.jpg), [a door](visual/living_world/door.jpg), [the ending with four choices](visual/living_world/ending.jpg), [the truth](visual/living_world/truth.jpg), [somebody from an errand](visual/living_world/witness.jpg), [the map](visual/living_world/map.jpg), [a report](visual/living_world/result.jpg), [a floor that was a depot](visual/living_world/old_depot.jpg).
