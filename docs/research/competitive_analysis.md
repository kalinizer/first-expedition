# Competitive analysis

Six references: what each does, what to take, what to leave. Tags: [V] page read through a summarising tool, [S] search summary only, [I] inference. Game numbers from wikis may be version-dependent.

## Sources

All accessed 2026-12-29.

- Pick Me Up: https://tapas.io/series/pick-me-up/info , https://ssn.so/series/3579/ , https://myanimelist.net/manga/154587/Pick_Me_Up/reviews , https://www.fnnews.com/news/202510101533107176
- Darkest Dungeon: https://gamedeveloper.com/design/game-design-deep-dive-i-darkest-dungeon-s-i-affliction-system , https://darkestdungeon.wiki.gg/wiki/Stress , https://www.rpgfan.com/review/darkest-dungeon/
- RimWorld: https://gamedeveloper.com/design/how-i-rimworld-i-fleshes-out-the-i-dwarf-fortress-i-formula , https://rimworldwiki.com/wiki/Mental_break , https://rimworldwiki.com/wiki/AI_Storytellers
- Lobotomy Corporation: https://lobotomycorporation.wiki.gg/wiki/Employees , https://vaporlens.app/app/568220/lobotomy_corporation_monster_management_simulation
- Majesty: https://en.wikipedia.org/wiki/Majesty:_The_Fantasy_Kingdom_Sim
- Teamfight Manager: https://gideonsgaming.com/team-fight-manager-review-needs-a-little-coaching

## Findings

Verified only. Wiki pages were read through a summarising tool, some partly through summaries, so spot-check numbers.

**Pick Me Up, Infinite Gacha** (novel and webtoon, not a game)
- Inverted viewpoint: the former player becomes a one-star unit. [V]
- Readers praise premise and opening; criticise the middle, and some say the protected core cast lowers stakes. [V]

**Darkest Dungeon**
- Stress is visible; full stress triggers one resolve check, usually an affliction, sometimes a virtue; afflicted heroes act on their own. [V]
- Reviews fault the late-game rebuild grind. [V]

**RimWorld**
- Mood is the sum of named causes with break thresholds; breaks are probabilistic and give a catharsis bonus after. [V]
- The storyteller takes recent deaths and wounds into account; the designer favours wounding over wiping. [V]

**Lobotomy Corporation**
- Panic type follows the highest stat; death is permanent; knowledge of each creature accumulates. [V]
- Criticised for repetition after restarts; still well reviewed. [V, aggregator]

**Majesty**
- No direct orders: the player posts reward flags; classes respond differently. [V]
- No developer source was found; evidence is the thinnest here.

**Teamfight Manager**
- Ban and pick decides most of the match, followed by short automatic fights; management and training are called shallow. [V, one review]

**Not verified:** a Korean press item (fnnews) reportedly describes a fifth-ranked Master waking as a one-star hero who must get a novice Master through floor 100; the notes do not record that the page itself was read.

## Relevant examples

Comparisons, with what moves me and what I doubt.

**Darkest Dungeon against RimWorld for showing minds.** Darkest Dungeon gives one meter and one dramatic roll: instantly readable, tense, and coarse, since two stressed heroes look alike until they break. RimWorld gives a list of dated causes: every person differs and the player can act on the cause, at the price of reading time that a phone punishes. I prefer RimWorld's causes as the explanation and Darkest Dungeon's single moment as the event. My doubt: two layers may be more than a ten minute session absorbs.

**Majesty against Darkest Dungeon for disobedience.** Majesty changes incentives and never gives orders, so refusal is the whole game and feels natural with a large replaceable roster. Darkest Dungeon gives orders and lets a broken mind override them, so disobedience is an exception with a visible cause. This project gives orders and has few permanent people, which moves me toward the second. The cost is losing some of Majesty's sense that people choose.

**Lobotomy Corporation against Darkest Dungeon for hidden knowledge.** Lobotomy hides rules and teaches through loss; it makes dread and also repetition. Darkest Dungeon shows odds and makes risk something you manage. I would be open about your own people and hold back on enemies. Whether discovery survives three floors is unknown.

**Teamfight Manager against this project for watching fights.** Its draft makes a clear prediction that the fight tests; the watching is passive. This game adds orders mid-fight, which can rescue someone and can also reduce the weight of preparation. Keep preparation decisive enough that orders correct a plan instead of replacing it.

## Design implications

| Reference | Take | Leave |
|---|---|---|
| Pick Me Up | Seeing disposable units from below; weak people growing; knowledge over raw stats | Names, cast, places, scenes, lore; a protected core squad |
| Darkest Dungeon | Pre-signals before a break; one visible resolve moment with a chance of virtue | Stacked punishments added late; rebuild grind |
| RimWorld | Named causes with time left; directed opinions; pressure eased after losses | Scaling threat to the player's strength; large sheets on a phone |
| Lobotomy Corporation | Failure mode by dominant attribute; enemy knowledge that persists across deaths | Replaying solved content to learn |
| Majesty | Orders weighted by personality, shown before spending | Unexplained refusal |
| Teamfight Manager | Show enemy traits, then choose people and formation | Random training that loses to recruiting better people |

## Technical considerations

- Cause lists need the sim to keep a reason and expiry with each modifier; `GameSession.gd` and `HeroData.FIELDS` would hold them.
- Persistent scouting knowledge is saved account state; seeds should differ on a new run, or a deterministic fight replays exactly.
- A seeded event schedule that reacts to recent losses fits the existing stream design.

## Recommendations

Opinion.

1. Adopt in this order: visible causes, predictable failure by person, preparation screen with enemy traits, then anything else.
2. Treat Darkest Dungeon as the closest model for tone and RimWorld for information, and neither for scope.
3. Differentiate on what none of the five does here: a small permanent cast, short phone sessions, and a lobby that keeps the dead visible.

## Potential risks

- No source measures which mechanic causes attachment; every "take" is inference.
- None of the five is evidence about short mobile sessions.
- No study of current mobile competitors, pricing or market size was done.
- The closer the combination of borrowed specifics gets to one source, the higher the legal exposure; see `../PUBLIC_RELEASE.md`.
