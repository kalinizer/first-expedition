# Audit of the whole game, 31 December 2026

Read from the code at commit b1dabb6 (the same rules as 21362d6), asked for by the owner's master directive. "Confirmed" means a small script in a copy of the project showed it, the rest is from reading. Paths are from the project root; a bare `:123` belongs to the file named before it, `GS` is `core/GameSession.gd`. Sections 3, 4, 8 and 10 are what milestone 1 is built from.

**Line numbers are those of that commit** (`git show 21362d6:core/GameSession.gd`). Milestone 1 was started in the working copy while this was written, so lines there have moved. Seen there, not committed and not tested by this audit: bugs 1 to 5 of section 5 are being repaired, and the mesh is saved and fed. Sections 3 and 5 describe the state before.

**The short answer.** The game is real: nearly every part of the directive's list has rules behind its button. What is missing is one record of what happened. Six different places put somebody on the wall, each with its own idea of what a death does, and one death is written down in about ten stores that do not refer to each other. Subjective versions, retelling at supper and disputed accounts exist already (`core/ai/Witness.gd`, `core/ai/Accounts.gd`), so the Chronicle Mesh is mostly a spine for them and not a second system.

**Since then (same day).** Bugs 1 to 8 are fixed; 7 and 8 last, held by `x_fixes`. A grave no longer keeps the mourners' faces, and an old story loses the versions of the dead once nobody needs them. `Nature.opinion` was not unused after all: it is on everybody's page ("On you"). Rifts, the Book, trade and shops, which this audit calls missing, exist now; see the last part of `docs/ROADMAP.md`. The rest of this file is the state of that morning.

## 1. Architecture

| Layer | Where | Rule |
|---|---|---|
| Rules | `core/` | No scene, no node. Static functions over plain data; the state is one `GameSession` (GS, 3,596 lines) |
| Numbers and words | `data/*.json` through `Tables` | Dialogue is picked from tables. No language model anywhere, and none is to come |
| Screens | `ui/`, `render/`, `Main.gd` | Read the session, act only through `core/GameState.gd` |
| Server | `net/` | `net/GameServer.gd`, bound to 127.0.0.1. Runs the same commands and fights again and compares `Wire.digest` (`net/GameServer.gd:292`, `:364`) |

- **Autoloads** (`project.godot`): `SeedManager`, `EventBus`, `GameState`.
- **Main loop**: `GameState._process` runs a replay, or `advance_raid` (`core/GameState.gd:164`, fixed steps of 1/20 s, never more than 0.25 s behind), or `live` (`:54`). Watched hours go `feed_live`, `advance_hour` (GS:2980), and at hour 6 `_dawn` (GS:3302).
- **Clock** (`core/time/DilationClock.gd`): one real hour is three hours in the world, at most one real day is made up for (`:52`). It stands still during an expedition (GS:2957), which then costs a fixed number of hours (GS:2369).
- **Chance**: only `DeterministicStream.derive(root, tag, index)`; the tags are in `core/rng/SeedManager.gd:4`, 82 is the next free one after 81 (86, MESH, was added today). `_next_stream(tag)` (GS:160) counts uses in `cursors`, which are saved. **Adding or moving one use of an existing tag changes every later result of that account.**
- **Save**: `core/save/IronmanSerializer.gd`, two files, checksum, a number that only rises (section 7).
- **EventBus is for screens only.** `hero_died` is sent once (GS:2597) and nothing in the game listens to it, only `tests/cases/node6_combat.gd:222`. The same goes for `hero_summoned`, `engraving_awakened`, `promotion_completed`, `collapse_clock_expired` and `skill_leveled`. There is no event-driven core to extend; there are direct calls.

## 2. The directive's features, checked

W works, P partly, S only shown, M missing. The case is in `tests/cases/`.

### Part III, characters

| Feature | | Proof | Case |
|---|---|---|---|
| Looks, traits, trade, taste, past life | W | `core/hero/HeroData.gd:99`, `Dna.gd`, `Recollection.gd`, `core/ai/Before.gd` | x_dna, x_traits, x_before |
| Voice | P | Way of speaking from the id (`core/hero/Nature.gd:15`), used to choose lines. No sound of their own | x_witness |
| Small habit, favourite spot, want | P | Fixed for life from the id (`Nature.gd:19`, `:23`, `:27`). They cannot be gained or lost | x_witness |
| Ambition | P | One small goal (`Nature.gd:37`), can be inherited (`:66`). Nobody ever changes their own ambition, and there are no plans of several steps | x_witness |
| Beliefs | P | What they expect of the Master (`core/ai/Reading.gd:27`), what they think of a death (`Witness.gd:402`). None about the world, a side or a school | x_reading |
| Fears | W | Out of memories and floors, with the reason in words (`core/hero/Bearing.gd:50`, `:85`) | x_depth, x_remember |
| Mood | W | Stress, sanity, loyalty, composure, mourning. Four numbers, no named feelings, no two feelings at once about one person | x_wounds, node4_lobby |
| Traits that change for a cause | W | `core/hero/Traits.gd:171`, `:219`; at most what `data/traits.json` lists | x_traits |
| Habits learned and given up | W | In fighting only: evidence, trial, judgement (`core/evolve/Habits.gd:113`, `:316`, `:389`) | x_evolve |
| Relationships | P | One tie of a fixed kind for a pair plus hours of closeness (`core/ai/SocialBondManager.gd:10`). No trust, debt or resentment that differs by direction, apart from `mornings.owed` | x_people, x_mornings |
| Deciding for themselves | W | Scores, hour, traits, company, room; a reason for each (`core/ai/LobbyLife.gd:22`, `:62`), refusals (`:207`) | x_lobby, x_life_at_home |
| Acting unasked for a person | P | Four morning plans: unsaid words at the wall, taking turns there, thanks, keeping apart (`core/ai/Mornings.gd:91`). Visiting the hurt, asking a teacher, trying a new building are missing | x_early |

### Part IV, Chronicle Mesh

| Feature | | Proof |
|---|---|---|
| 4.1 One history, many memories | P | `Witness` keeps what is true (`_keep_facts`, `core/ai/Witness.gd:201`) and a version for each person (`:66`). Only for deaths in a fight and rescues |
| 4.2 Events with id, witnesses, results, links | M | Nothing has an id others can refer to, except a story's `kind_person_day` (`Witness.gd:115`), which is overwritten when it happens twice in a day (`:117`) |
| 4.3 Memory of one's own | P | `HeroData.memories` (`HeroData.gd:80`, `:241`): kind, day, person. No event, no "seen or heard", no confidence, no fading, no change of mind |
| 4.4 Rumour | P | One retelling at each supper changes exactly one thing (`Witness.gd:91`, `:163`). A line about one death; nothing about the Tower, the Master or a living person travels. Cannot be denied by anybody but the Master. `core/evolve/Rumour.gd` is something else: a code with what enemies know, from one account to another |
| 4.5 Reconstruction | P | The Master may watch the fight again (`core/combat/Rewatch.gd:42`, the last one only) and then judges an account that is false (`core/ai/Accounts.gd:40`, `:158`). It is one question with buttons. No evidence, no places, no objects |
| 4.6 Knowledge over generations | W | Lessons (`Masters.gd`), schools with founder and branches (`core/school/Schools.gd:141`), house customs (`core/evolve/Custom.gd:50`). The account of where a technique comes from is a name only (`Schools.gd:259`) |
| 4.7 The Tower remembers | W | Each floor's people learn from what they saw and lived to tell, tell the next floor, forget (`core/evolve/Folk.gd:29`, `:79`, `:134`); `Stolen.gd`, `Nemesis.gd`, `Grudge.gd`, `LeftBehind.gd`. Limits are believable already |

Cases: x_witness, x_accounts, x_schools, x_masters, x_evolve, x_stolen, x_remember.

### Part V, Tower

| Feature | | Proof | Case |
|---|---|---|---|
| Different ground, water, cold, dark, hazards | W | `core/combat/Lands.gd:14`, `Winter.gd`, air of the world's ending `core/tower/TowerWorld.gd:30` | x_lands, x_frozen, x_tower_world |
| Weather | P | The air belongs to the world and never changes from day to day | |
| Height | M | Nothing in `core/combat` or `core/tower` knows it | |
| Things to break | W | Walls, grass, ice (`core/combat/Ground.gd:104`), only for that fight | x_ground |
| Sides with a leader, power, floors, pacts, feuds | W | `core/world/Moves.gd:69`, `:133`, `:176`, history `Annals.gd`, standing `Lore.gd:107` | x_moves, x_annals, x_lore |
| Their goods, members, traders, faiths | M | A side's power is one number from 1 to 8 (`Moves.gd:34`) | |
| Creatures with needs, hunting, moving, numbers | M | Bands walk on a floor (`Explore.gd`), and that is all | x_explore |
| A floor that stays changed | P | Kept: supplies and warnings (`core/tower/Cache.gd:62`), who was let go (`GS:36`), who holds it (`Moves.gd:29`), who was paid (`Parley`). The ground comes from the seed again: a wall brought down stands the next time | x_taken, x_mercy |

### Part VI, combat

| Feature | | Proof | Case |
|---|---|---|---|
| Own decisions, squad plans, enemy bands, orders heard or refused | W | `CombatSimulator.gd`, `SquadMind.gd:37`, `WarBand.gd:152`, `Psyche.gd:40`. All four layers exist in files of their own; the first sits in a class of 3,265 lines | x_squad, x_warband, node6_combat |
| Judging by what one knows | P | Fog and hearing on open floors (`core/combat/Explore.gd:113`), guards with sight. A squad shares what one of them knows, at once | x_explore, x_infiltration |
| Enemies that adapt, with limits | W | Seven answers (`data/ways.json`, "folk"), none above 0.8, only when somebody noticed and got away | x_evolve |
| A boss that remembers | M | Elites and common enemies do (`Nemesis.gd:35`, `Grudge.gd:125`). A boss knows no earlier meeting | x_remember |

### Part VII, the Master

| Feature | | Proof | Case |
|---|---|---|---|
| Reputation | W | `core/citadel/Reputation.gd:63`; newcomers have heard it (`:116`) | x_reputation |
| How they read your orders | W | Per person, from what they saw (`Reading.gd:59`, `:104`). Already what the directive asks for | x_reading |
| Rival Masters | P | 24 names whose renown is a function of the day (`core/endgame/RivalMasters.gd:30`): nothing they do depends on you. Three keep a regard for you (`KnownMasters.gd`) | x_remember, x_board |
| Specialization, doctrines, achievements, record of leadership | M | House rules (`core/citadel/House.gd`) are the nearest thing | x_house |

### Part VIII, economy and village

| Feature | | Proof | Case |
|---|---|---|---|
| 14 buildings, upkeep, wages, cooking, neighbours | W | `CitadelState.gd:36`, `GS:3302` on, `Neighbours.gd:14` | node3_citadel, x_base |
| Shortage | P | No wages costs loyalty (GS:3310), hunger costs stress (GS:3143). **When the larder is empty the time away simply stops, and the hours are lost** (GS:2963-2966) | node7_save_time |
| Officers, proposals, revolt, strike | W | `Officers.gd:140`, `Proposals.gd`, `Revolt.gd`, `Strike.gd` | x_officers, x_revolt, x_strike |
| Village round the base | P | Houses with a founder, moving in and out by reputation, food and gold (`core/citadel/Village.gd:47`). Nobody in it is a person before they ask to come in | x_village |
| Retirement | W | `core/ai/Enough.gd:85`, `:100`, `:112` | x_enough |
| Merchants, trade, prices, own shops, crises | M | One good is sold, at a price from the seed and the day (`RivalMasters.gd:47`) | |

**Only stands there**: `Nature.opinion` (`core/hero/Nature.gd:155`), what somebody thinks of the Master out of their memories, is called by nobody. `core/endgame/RiftRaidManager.gd` and `ReverseHeavenQuest.gd` always answer "Not in this prototype" (node10_gates holds them to it). The seven figures of the Archive (`core/world/Codex.gd:81`) can be collected and open nothing. `data/feature_gates.json` still calls floors 4 to 100 shut although 30 are open; only node10_gates asks that gate. `docs/GAPS.md` is out of date (it calls infiltration missing).

## 3. Who calls whom

### A death

| | A fight | B Synthesis | C Chamber | D Altar | E Example | F Taken, too late |
|---|---|---|---|---|---|---|
| Where | `GS:2575` `_bury` | `GS:1509` | `GS:1599` | `AltarDescent.gd:128` | `Revolt.gd:271` | `Taken.gd:153` |
| Row on the wall | 2582 | 1520 | 1605 | 130 | 278 | 156 |
| How, last words | both | neither | how | both | both | both |
| Grief for everybody (`Grief.spread`) | yes | own numbers, 1524 | yes | yes | own numbers, 280 | yes |
| Unfinished goal on the wall | yes | no | no | yes | no | no |
| Goal inherited (`Nature.inherit`) | 2587 | no | **no** | 132 | no | 158 |
| Weapon and armour | if carried home, 2590 | rack | **lost without a word** | rack | rack | **lost without a word** |
| A story (`Witness.death`) | 2544 | no | **no** | no | no | **no** |
| Friends can sit at the wall (`Mornings.buried`) | 2589 | no | no | no | no | no |
| Last wish | 2588 | no | no | no | no | no |
| `EventBus.hero_died` | 2597 | no | no | no | no | no |
| Ties undone (`bonds.forget`) | 2368 | 1533 | 1608 | 140 | 291 | 159 |

B and E may well be meant to be colder (`Masters.gd:444` says so for the Pad). C, D and F are plain gaps.

`_remove` (GS:355) is shared by all of them, and by every way of leaving alive. It tells `Masters.left`, `Officers.left`, `Proposals.left`, `Revolt.left` and `Village.gone`. For F it ran days before, when the person was only gone (`Taken.gd:117`), so a teacher taken and lost is never mourned as a teacher (`Masters.gd:412` needs `dead`).

**What a fight does with its dead, outside `_bury`, in this order.** This is the list the event has to feed:

| Line in GS | Call | What it takes from the death |
|---|---|---|
| (in the fight) | `CombatSimulator.gd:2964` | Shock for all present, `saw`, the timeline row with who was near |
| 1840 | `memorial.lessons()` | What killed yours before, for the next squad |
| 2241 | `Taken.after` | Takes one out of the dead before anybody is counted |
| 2258, 2261 | `Nemesis.after`, `Grudge.after` | Who killed whom; who got away hurt |
| 2264 | `Reading.after` | Counts the dead from the timeline itself |
| 2265 | `Accounts.after` | Who ran, froze, came late: from the timeline |
| 2266 | `Mornings.after` | Who owes a dead person thanks; writes "owed" on the wall |
| 2268 | `LastWish.after` | |
| 2334 | `Reputation.note "home"` | Only when nobody died |
| 2335, 2336 | `_portal_party`, `_after_the_fight` | Stress, blame on who gave a guard away (2404) |
| 2337 | `_learn_from_it` | Habits, schools, squads, enemies, stolen techniques (2472) |
| 2338 | `_mend_feuds` | |
| 2339 | `_remember_the_fight` | Memories saw_die, left, saved, first_kill (2512) |
| 2341 | `_tell_the_fight` | Stories of deaths and rescues (2532) |
| 2342 | `Talk.after_fight` | A row in `recent` |
| 2346 to 2348 | `Seasons`, `Saga`, `Lore` | Seasons count the dead |
| 2364 | `_next_decision` | Relic or lost squad becomes a question |
| later | `hold_funeral` 946 | Grief, stories, memory "funeral" |

Read from the wall again and again: `Reputation.gd:35`, `Revolt.gd:42`, `Talk.gd:54`, `Company.gd:78`, `Depths.gd:51`, `Bearing.gd:165`, `Seasons.gd:171`, `Traits.gd:115`, `Chains.gd:64`.

### The others
- **Leaving alive**: `dismiss` GS:327 (no record at all, the Chronicle says "No name was kept", `ui/overlays/ChroniclePage.gd:86`), `send_away` GS:1436, a decision GS:2871 (nobody grieves), `Revolt._walk` `Revolt.gd:179`, `Taken.after` `Taken.gd:100`.
- **A rescue**: `u.saved_by` in the fight; memory "saved" GS:2522; story GS:2550; thanks `Mornings.gd:56`; relief in `Bearing`. No tie changes, and the rescuer remembers nothing.
- **A lost fight**: Nemesis, Grudge, Taken (`_kept`, `Taken.gd:123`), Folk, Stolen, `Reading`, question "wipe".
- **A won floor**: `floors_cleared` GS:2287, `_reward`, `BaseLevel`, `SideDoors`, `Keepers` 2262, `Saga`, `Lore` and in it `Errands` and `Moves` (`Lore.gd:207`), `Pairs` 2267, page of the Codex 2363.
- **A dawn**: GS:3302-3396, some thirty systems in a fixed order, then at most one question, and the first that asks wins (3371-3395). A system late in that row can be starved for days.

## 4. Every store of what happened

All are saved in GS:3513 and loaded in GS:3536 unless said otherwise.

| Store | Owner | Shape | Cap | Read by |
|---|---|---|---|---|
| `memorial.fallen` | `core/ai/MemorialArchive.gd:14` | One row a grave: who, cause as a sentence, killer, last words, **a copy of the face of every mourner** | none | nine places above, five pages |
| `stories` | `core/ai/Witness.gd:114` | Death or rescue: facts, ties, versions by person | **none** | Bearing, LobbyLife, Dilemma, Accounts, Seasons, LostPage, Chronicle, dossier |
| `HeroData.memories` | `core/hero/HeroData.gd:241` | {kind, day, who, floor} | 16, core ones 18 (`data/memories.json`) | Bearing, Traits, Talk, Witness, Casting, Depths, Codex, Mornings |
| `accounts` | `core/ai/Accounts.gd` | {open, list, last}, what a survivor claims | none (rare) | Accounts, the wall ("told", `:207`) |
| `HeroData.reads` | `core/ai/Reading.gd:104` | habit: [good, bad, day, times] | by habit, fades | Bearing, dossier |
| `deeds`, `called` | `core/citadel/Reputation.gd:18` | deed: days | 40 days each | newcomers, Village, Parley |
| `nemesis`, `grudge`, `left`, `taken` | `core/tower/` | One at a time | 1 | floor pages, next fight |
| `sent_away` | GS:1436 | Whole hero in each row | none | KnownMasters, LeftBehind, Chronicle |
| `evolve.folk`, `.schools`, `.custom` | `core/evolve/`, `core/school/` | floor: ways and why; school; house custom | by floor; schools none | next fight, Archive |
| `HeroData.habits` | `core/evolve/Habits.gd:11` | ways, evidence, log, who beside whom | set in `data/ways.json` | next fight, dossier |
| `mornings` | `core/ai/Mornings.gd` | {plans, owed, quiet} | by days | LobbyLife |
| `wishes`, `pairs` | `LastWish.gd`, `Pairs.gd` | last wish; move of two | small | floor page, fight |
| `threads` | `core/ai/Chains.gd:7` | Choices that come back | 4 | dawn |
| `recent` | `core/ai/Talk.gd:18` | Topics of talk | 40 | Talk |
| `lore`, `saga`, `season` | `core/world/`, `core/endgame/Seasons.gd` | What is known, what sides did, seasons | `lore.log` none | World page, floors |
| `codex`, `traces` | `Codex.gd`, `Trace.gd` | Pages found | fixed | Archive |
| `caches`, `spared`, `parleys` | `core/tower/`, `core/combat/` | By floor or land | by floor | next visit |
| `mourning`, `grief_for`, `haunted` | `Grief.gd`, GS | One grief a person | people | LobbyLife, Chronicle |
| `strike`, `citadel.revolt`, `offer`, `wish` | `Strike`, `Revolt`, `Reading`, `FairyWish` | **Four kinds of word given by the Master** | 1 each | their owner |
| `notes`, `told`, `report`, `last_fight` | GS, `Rewatch.gd` | News; when a line was last used; last fight | 80; none; 1; 1 | HUD, debrief |
| `bonds.ties`, `.closeness` | `SocialBondManager.gd` | Ties; hours for each pair | ties by people; **closeness never forgets** (`:180`) | nearly all |

**The same thing written more than once**
1. One death: the wall, a story (person, killer, floor, day and last words again), `saw_die`, `left` and `funeral` in each head, `report.dead`, mourners on the wall and `grief_for`, `Accounts` (dead, floor, day), `nemesis.of_id`, `wishes.dead`, `recent`, the fight's timeline in `last_fight`.
2. One rescue: a story, memory "saved", `mornings.owed`.
3. Blame on the Master: `versions.blame`, `HeroData.reads`, `deeds`, and in the end `loyalty`.
4. A promise: `strike`, `citadel.revolt.word`, `offer`, `wish.word`, `wishes`, each with its own code for kept and broken.
5. Causes as sentences: the Pad and an execution are found again by the English words of the cause (`Reputation.gd:39`, `:41`, `Revolt.gd:46`, `Talk.gd:54`). Change that text and four systems fail in silence.

`Reputation.days` (`:34`) is the pattern to copy: it counts graves where they are instead of keeping a number of its own.

## 5. Weaknesses

**Real bugs**

| | What | Where | |
|---|---|---|---|
| 1 | When two or more die in one fight, whoever is buried later still counts as living: their name and a line stand on the wall as a mourner of the first | `core/ai/Grief.gd:35`, called in the loop GS:2242 | Confirmed, 40 of 40 seeds |
| 2 | In the same loop the first one's goal can go to a friend who is dead too. The news says they took it up. It is lost unless the second one leaves a free friend as well | `core/hero/Nature.gd:66` | Confirmed. `LastWish.ask` filters exactly this |
| 3 | A death nobody saw is remembered by every survivor as seen with their own eyes | GS:2539-2540 | Confirmed |
| 4 | Everybody still in the fight "saw" a death, however far away, although the same function works out who was within 9 metres. On open floors a squad is spread wide | `CombatSimulator.gd:2981` against `:2972` | From reading |
| 5 | Whoever does not come out of the Promotion Chamber, or is taken and not fetched, takes weapon and armour along; nothing says so | GS:1605, `Taken.gd:153` | From reading |
| 6 | Somebody who has been taken is counted in the Chronicle as "not here. No name was kept" | `ChroniclePage.gd:50` | From reading |
| 7 | Blame for a comrade is a first name, not an id. Two people with one first name share it, and "forgive" and "remember" look for the dead by first name too | `Witness.gd:78`, `:402`; `Dilemma.gd:47`, `:68` | From reading |
| 8 | A save from a newer version is reported as damaged | `core/save/IronmanSerializer.gd:87` | From reading |

**Everybody knows at once.** An account that is settled changes the blame in every version, also of people nobody told (`Accounts.gd:194`). A funeral does it for all with some loyalty (`Witness.gd:195`). Grief, and what the Master is thought to do at home, reach all on the hour of return. The directive forbids this kind of knowledge.

**Coupling.** GS knows every system by name. The order of `finish_expedition` matters and is written nowhere: the ties must still be there for `Accounts`, `Pairs` and the relic, so `bonds.forget` waits until 2367. `Reading` and `Accounts` read the raw timeline, `Reputation` the wall, `Witness` the units: three sources for who died.

**Ties are undone by death.** After `bonds.forget` nobody can ask who the friends of the dead were. Four stores keep a copy for that reason: `stories.ties`, "close" on the wall (`Mornings.gd:79`), `taken.ties`, `grief_for`.

## 6. Performance

Five accounts were played by a script for the trailer; three were measured without a screen on this desktop. A phone will be several times slower. Nothing here was measured on one.

| Account | Size | Biggest parts | `to_dict` | Save, both files | Load | One hour at home, middle (slowest) |
|---|---|---|---|---|---|---|
| Day 20, 24 people, 6 dead | 391 kB | people 131, last fight 77, stories 59, wall 37 | 4 ms | 22 ms | 13 ms | 27 ms (95) |
| Day 45, 20 people, 35 dead | 834 kB | **wall 260, stories 248**, people 115, last fight 84 | 7 ms | 38 ms | 19 ms | 16 ms (48) |
| Day 45, 25 people, 23 dead | 731 kB | wall 199, stories 152, people 150, last fight 97 | 8 ms | 31 ms | 16 ms | 21 ms (57) |

1. **The past grows without end.** A grave costs 6 to 9 kB, and nearly nine tenths of the last one was the mourners' faces. In the second account 415 of 846 versions belong to people who are not there any more. The size is written twice an hour lived.
2. **Every hour lived writes both files on the main thread** (`GameState.gd:54`, `:108`), at speed 1 every ten seconds, at higher speed more often. During a fight one file a second, two at each death (`:176`).
3. **An hour in the yard costs 1.5 to 2.7 ms a person, other work about 0.05.** It is `SkillFusionGraph.practise` (`core/combat/SkillFusionGraph.gd:40`): `try_fuse` asks for effects and roads for every fusion there is before it looks at the deed that rules most of them out. Fights call it too. Putting the cheap test first is a few lines.
4. A day away is 72 hours at once, 1.2 to 2 seconds here, on the main thread, before the first picture.
5. `Wire.digest` takes 10 to 12 ms for each command with a server.
6. `Witness.supper` looks at all stories ever (0.5 ms now); `blames_master`, `parts` and `Accounts._blame` do as well, for each person.

## 7. Saves

- **Safe against a crash**: written beside and renamed, checksum, a second file, a number that only rises. x_fixes, node7_save_time, `tests/kill_test.sh`.
- **Old saves**: missing fields take their default (`HeroData.gd:120`, GS:3548). Two real saves of version 0.1 are kept in `tests/fixtures/` and loaded in s1_systems, s1_combat and others. Only `root`, `difficulty`, `clock`, `citadel`, `bonds`, `memorial`, `heroes`, `floors_cleared`, `renown`, `notes`, `raid` and `raid_squad` must be there.
- **Unknown fields are dropped** at the next save (confirmed). Going back to an older build and saving loses whatever was new. A new store must therefore never be the only place of something an older build needs.
- **No migration**: `VERSION` is 1 and has to stay 1, because of bug 8. Changes have worked by "a missing key means the old way" (`one_world`, `tower_air`, `maps`, `lived`), and that is enough.
- **Checked on loading**: only `evolve`, habits and `forming` (their `sound()` functions). The others are taken as they come. Fine for one's own file, worth remembering for a server that takes accounts in.
- **Running fights** are saved with their state and go on (GS:3585 on). Milestone 1 touches nothing a fight reads, so they end as they would have.

## 8. Chronicle Mesh: the smallest one that holds

**One spine, and ids in the old stores.** While this was being written the work began: `core/mesh/Deeds.gd` (what happened), `core/mesh/Minds.gd` (what each of them makes of it) and `data/mesh.json`, kept in `GameSession.mesh = {next, deeds, minds}`, stream MESH 86. Its shape is right and is taken over here, so this section says what it needs from the rest.

```
deed = {id: int, kind, day, hour, floor (0 is the base), who: [ids], to: [ids], by, what, names, saw: [ids],
  facts: {numbers}, of: the deed it belongs to, story: the story in Witness that has the versions}
mind = {saw, from, day, last, take, sure 0..1, grown 0..3, old: [{take, day, why}]}      # for one person and one deed
```

**Five things to settle before anything is built on it**
1. `Deeds.after` takes `saw` for a death out of the versions in `stories`: what is true is read from what is told. That is only right as long as bugs 3 and 4 stay repaired. Better straight from the timeline's `near` (`CombatSimulator.gd:2972`), with whoever was there and did not see it kept apart (`there`).
2. `_tidy` drops the lightest first, and "won" weighs 2: the expedition a death points to with `of` goes long before the death. Never drop a deed that a kept one, a grave or a story points to.
3. `know: "all"` tells the whole base at once, for most kinds (20 of 28 when last read). Right for what is cried out in the yard, wrong for "lost" or "came_late", which somebody has to come home and tell.
4. In a version, `from` is a first name (`Witness.gd:94`), in a mind it is an id. Give versions `from_id`, or the same person looks like two.
5. The deed needs a word for how somebody died (`fight, pad, chamber, altar, example, taken`), so that nobody reads the English cause again.

- **The event is what is true.** It is written once by the code that made it happen and never changed. Lines are put together from it, so no line can add a fact.
- **No second copy.** The wall keeps name, face, last words and sentence, and gets `deed`. The world id of the directive is `root`, once for the session.
- **The subjective layer is what is there.** `Witness` versions are the minds for deaths and rescues, `Minds` those for everything else, `HeroData.memories` what it did to somebody, `Accounts` a claim that is disputed. Each gets `deed: id`.
- **Knowing** is one question for all, `Minds.of(s, deed, hero_id)`, empty for whoever does not know. Every line and every judgement about the past should ask it.
- **Chance** only in retelling, from MESH. Ids are counted. `_next_stream("STORY")` keeps its uses and their order.
- **Bounded**: 360 deeds, 28 minds a person (`data/mesh.json`). `stories` needs a cap as well: versions of people who are gone can go once the story no longer spreads.
- **Consequences**: a list in one place, not signals. `Deeds.note` records; `GameSession._lose` below calls the systems in a written order. Signals give no order, and the order decides results here. `EventBus` may tell the screens afterwards.

| Deed | Where to write it |
|---|---|
| Death, all six | `_lose`, out of GS:2575, GS:1520, GS:1605, `AltarDescent.gd:130`, `Revolt.gd:278`, `Taken.gd:156` |
| Rescue | GS:2550, beside `Witness.rescue` |
| Expedition won, lost, given up | After GS:2341, once the stories stand (`Deeds.after`), before `raid = null` at 2359 |
| Taken, fetched | `Taken.gd:110`, `:187` |
| Left, sent away, out of the gate | GS:327, GS:1436, GS:2871, `Revolt.gd:192` |
| Enemy keeps a weapon, gets away, is beaten | `Nemesis.gd:35`, `:18`; `Grudge.gd:125`, `:93`, `:94` |
| Promise given, kept, broken | `Strike.gd:42`, `:83`, `:98`; `LastWish.gd:62`, `:99`; `Revolt.gd:232`; `CourtyardEvents.gd:259` |
| Account settled | `Accounts.gd:158` |
| Technique found, school founded, over | `Schools.gd:53`, `:132`, `:221` |
| Stopped going up | `Enough.gd:112` |
| Funeral | GS:946 |
| Boss beaten | GS:2287, from the timeline's `boss_kill` |

**What it makes possible**: supper can pass on any event and not only deaths; the wall can list who saw, who was told and by whom; a second death can point to the first; an investigation compares versions with `saw`, `there` and things carried home.

## 9. Order of work

| | Directive | What | Why now |
|---|---|---|---|
| **M1** | 1 and 2 | Events, one path for a death, bugs 1 to 6, ids in the stores, a page for developers, growth of the wall | All later stages stand on it |
| M2 | 2 and 3 | `sure`, `from_id`, change of mind; blame by id; knowledge travels by telling, also grief at home and settled accounts; rumours about the living and the Master | Ends "everybody knows at once" |
| M3 | 3 | Investigation: witnesses, versions, the place, the weapon. A hidden tie, a lost technique or an enemy's weakness as the find | Needs M2 |
| M4 | 3 and 4 | Ties with two directions; boss that remembers; floors that stay changed; sides that keep books; creatures | |
| M5 | 4 and 5 | Trade, prices, shortage that is lived through; schools of command for the Master, grown from `Reading` and `Reputation` | |
| M6 | 6 | Echoes of bosses, lost schools, Reverse Heaven, rifts, floors above 30 | Built from events by then |

Beside M1, small and safe: the test order in `try_fuse`, and saving the lived hour with one file instead of two.

## 10. Milestone 1, file by file

| File | Change |
|---|---|
| `core/mesh/Deeds.gd`, `core/mesh/Minds.gd` (begun) | The five points of section 8; `about(hero_id)`; `from_old` |
| `data/mesh.json` (begun) | Who may know at once; the ways of dying; funeral, technique, promise given and account settled as kinds |
| `core/GameSession.gd` | `var mesh`; in `to_dict` 3513 and the list at 3548. `Deeds.after` before 2359, `Minds.supper` beside 3060, `Minds.dawn` in `_dawn`. **new** `_lose(h, how, facts)`: deed, wall, grief, goal, belongings, story, seat at the wall, `_remove`, `hero_died`, in the order of `_bury` today. A row in the table says which of them a kind of death skips. `_bury` 2575, `commit_synthesis` 1509 and `_out_of_the_dark` 1599 call it. `_tell_the_fight` 2532: `saw` from who was near, the rest `there` |
| `core/ai/Grief.gd:35`, `core/hero/Nature.gd:66` | Leave out everybody who fell in the same fight (bugs 1, 2) |
| `core/citadel/AltarDescent.gd:128`, `core/citadel/Revolt.gd:271`, `core/tower/Taken.gd:153` | Call `_lose`; what was theirs goes to the rack; Taken tells `Masters` that it is a death now |
| `core/ai/Witness.gd:114`, `:126`, `:156` | `deed` and `from_id` in a story; a third way to hold one, "there": was in the fight, did not see it |
| `core/ai/MemorialArchive.gd:14` | `deed` and `how_kind` in the row; mourners without the face when their owner can still be found, the closest three with it |
| `core/citadel/Reputation.gd:34`, `core/citadel/Revolt.gd:42`, `core/ai/Talk.gd:50` | Ask for `how_kind`, and for the old sentence only when it is missing |
| `core/hero/HeroData.gd:241` and its callers in GS:2512, `LastWish.gd:106`, `Taken.gd:186` | Optional `deed` in a memory |
| `core/tower/Nemesis.gd`, `Grudge.gd`, `core/ai/Strike.gd`, `Enough.gd`, `core/school/Schools.gd` | One `Deeds.note` each, where the table in section 8 says |
| `core/ai/SocialBondManager.gd:180` | `forget` clears closeness too. Not for somebody taken: they may come back |
| `ui/overlays/ChroniclePage.gd` | Name whoever is taken; a tap on somebody dead shows the deed, who saw it, who was told by whom |
| `ui/Report.gd` | The last deeds as plain text in a report, for developers |
| **new** `tests/cases/x_mesh.gd`, and its name in `tests/HeadlessSuite.gd:14` | See below |
| `docs/CONTINUE.md`, `docs/ROADMAP.md`, `docs/GAPS.md` | Say what is there |

**Old saves**: `from_old` makes one deed for each grave, marked as taken over, with day and floor as they stand and nobody in `saw` unless a story says so. Without the key everything reads as before.

**Tests that have to hold**
1. Two die in one fight: neither mourns the other, neither inherits. Fails today.
2. All six ways to die write exactly one deed, one grave, one id in both, and nothing of theirs is lost without a word.
3. Nobody `saw` who was further than the 9 metres; a death without a witness has none.
4. `Minds.of` is empty for somebody who neither saw it nor was told. A deed never changes after it is written.
5. Both saves in `tests/fixtures/` and an account of day 45 load, save and load again the same.
6. A fight saved in the middle before the change ends as it did: `tests/ReplayFights.gd`, `tests/FloorPrints.gd`.
7. Cap: 2,000 deeds in, 360 left, every grave still finds its own and no `of` points to nothing.
8. `Rewatch`, x_server and x_witness, x_accounts, x_taken, x_remember, x_depths, x_revolt, x_chronicle stay green.

**What will differ, and should be said**: after a fight with several dead the grief numbers change a little, because the dead no longer grieve. Fewer people carry "saw_die", and with it that fear, on open floors. The weapon of somebody lost in the chamber comes back. To be measured with `tests/Climb.gd` before and after.

**Not part of it**: new figures or faces (Phase 2 is somebody else's), new dialogue by a model, a new library, a new save version.
