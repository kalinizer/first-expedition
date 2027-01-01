# Pick Me Up, Infinite Gacha: how its systems work, against our build

Researched 2026-12-29. Extends `research_notes/Pick Me Up game depth/source_world_and_systems.md` and `reports/Pick Me Up game depth.md` (both one level above this project). Spoilers past the early arc are included.

## Read this before using anything here

**Corrected 1 January 2027**, from the officially free chapters 1 to 20 [read] and wiki pages opened this time:
- People remember their ordinary lives on arrival and do not know why they are there; the higher the star, the more they know. They do not "arrive without memories".
- The first death happens in the lobby, before any fight (ch. 7).
- Prices and odds do exist: 500 gems or 10,000 gold a call, 5 stars 0.1% (ch. 1 to 15).
- Composure came from consuming somebody (ch. 12). The rift opens at the Master's level 20, not the lobby's.

- **No official rules source exists for the fiction.** Official and press pages give the premise and credits only.
- **Almost every system claim is wiki-grade and was seen only as a search-engine summary.** Namu Wiki, Fandom, NovelUpdates and Libre Wiki pages were not read directly. Wording is a summary of a summary, and a URL can be one page off on the same wiki.
- **"Novel or webtoon" usually cannot be told** from these wikis. They mix both, and most system detail appears to come from the novel.
- Fan translations of chapters showed up in search results. They are not used as evidence.
- Nothing about our build was run. The "our game" column comes from reading `docs/GAPS.md`, `docs/DEPARTURES.md`, `data/` and parts of `core/` and `render/`.

Certainty tags:

| Tag | Meaning |
|---|---|
| **A** | Official or press page |
| **B** | Wiki, search summary only |
| **C** | Review or blog page fetched through a summarising tool |
| **I** | My inference |

N = novel, W = webtoon, ? = cannot tell.

Short source names used below:

- `FD-main` https://infinite-gacha.fandom.com/wiki/Pick_Me_Up!
- `FD-heroes` https://infinite-gacha.fandom.com/wiki/Pick_Me_Up!/Heroes
- `FD-tower` https://infinite-gacha.fandom.com/wiki/Pick_Me_Up!/Tower
- `FD2-main` https://pick-me-up.fandom.com/wiki/Pick_Me_Up!
- `FD2-lobbies` https://pick-me-up.fandom.com/wiki/Pick_Me_Up!/Lobbies
- `FD2-summon` https://pick-me-up.fandom.com/wiki/Moebius_Summon_System
- `NW-main` https://namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!
- `NW-people` https://namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!/%EB%93%B1%EC%9E%A5%EC%9D%B8%EB%AC%BC
- `NW-set` https://namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!/%EC%84%A4%EC%A0%95
- `NWE-set` https://en.namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!/%EC%84%A4%EC%A0%95

## Premise and publication

- A top-ranked Master wakes as a 1-star hero and must get a novice Master to floor 100 to go home. **A**, N and W. [Financial News](https://www.fnnews.com/news/202510101533107176), [Tapas](https://tapas.io/series/pick-me-up/info), [Ridibooks](https://ridibooks.com/books/2901000777).
- Novel by Hermod, 327 chapters, finished 2018, side stories later (**B**, `NW-main`). Webtoon by 조우네 and 와삭바삭 (**A**).
- The webtoon follows the novel's main line and adds side-character and second-party material (**B**, [Namu webtoon](https://namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!(%EC%9B%B9%ED%88%B0))).

## Systems

### Summoning
- Normal summon uses gold; advanced uses gems, which can be bought with real money, for higher grades. It can bring equipment as well as heroes. **B**, ?. `FD2-summon`.
- One revision says free pulls give 1 to 3 stars and paid pulls 3 to 5 (**B**, N, [Namu r200](https://namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!?uuid=e20557b8-8174-40e4-a6f4-aa1685a50dcc)).
- Advertised as never giving duplicates. The people are real, taken from ruined worlds, and arrive without memories. **B**, N?. `FD2-summon`, `NW-main`, `FD2-main`.
- Some worlds have no 5-star talent at all, so no number of pulls finds one (**B**, `NW-main`).
- **Not found:** odds, prices, pity, or a description of the summoning room.

### Synthesis
- The Master picks heroes; all but one are consumed. The survivor gains a small part of their knowledge and abilities. It can wear down sanity, and Masters use it as punishment. **B**, ?. `FD-main`.
- An early tutorial forces a synthesis: a novice Master feeds one hero (Shay) into the protagonist. **B**, ?. [Eselle chronology](https://pick-me-up.fandom.com/wiki/Eselle/Chronology).
- The top lobby rarely synthesises, and this is unusual (**B**, N?, `NW-people`).
- One MAL reviewer finds the story's morality around synthesis inconsistent (**C**, [MAL](https://myanimelist.net/manga/154587/Pick_Me_Up/reviews)).

### Promotion
- Done in a Promotion Chamber, part of the synthesis area, which the Master cannot see into. Needs rare materials and elemental stones from daily dungeons, and a skill level first. Gives new skills and can return lost memories. **B**, ?. `FD-main`, `FD-heroes`, [FD2 heroes](https://pick-me-up.fandom.com/wiki/Pick_Me_Up!/Heroes).
- Raises ceilings more than current power (**B**, [Belkist](https://pick-me-up.fandom.com/wiki/Belkist)).
- 6 stars comes only by promotion; 7 needs a special book (**B**, N, Namu r200).
- A hero who learns the truth of the world is "contaminated": promotion fails and they cannot be used (**B**, N?, [Namu r254](https://namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!?uuid=3740eb46-322f-4ff0-8d27-eaeb0e048a79)).
- **Unresolved:** whether the chamber is a fight. One forum summary mentions a "chamber of trials" with golems; I could not tie it to promotion. No odds found.

### Skills
- Gained from levels, rank-ups, experience and special conditions: drilling two basics into a fused technique, pain tolerance changing in combat, learning from another person. **B**, ?. [Skills](https://pick-me-up.fandom.com/wiki/Skills), [Han abilities](https://pick-me-up.fandom.com/wiki/Han_Isratte/Abilities).
- Composure keeps a hero rational; Berserk trades reason for power (**B**, [abilities](https://infinite-gacha.fandom.com/wiki/Islat_Han/Abilities)).
- The top lobby has a station for transferring skills (**B**, `FD2-lobbies`).
- **Disagreement:** the wikis give different accounts of how Composure was obtained, and different skill and class names.

### Engravings
- A rare, graded innate or acquired power. High-star heroes can arrive with one, plus advanced skills and exclusive gear. **B**, N?. Namu r254.
- The protagonist's example is dragon blood, +20% all-attribute defence, grade S (**B**, [Namu EN](https://en.namu.wiki/w/%ED%95%9C%EC%84%9C%EC%A7%84(%ED%94%BD%20%EB%AF%B8%20%EC%97%85!))).
- Getting one is dangerous: the best (white dragon blood) is given a 2% success rate, and a character nearly dies of corruption acquiring it. **B**, N?, late story. `NW-people`.
- One server limits engravings to its own lobby and linked tower (**B**, `NW-people`).

### Lobby areas and how they unlock
- Each Master has a waiting room, raised with a fairy's help. Clearing floors and upgrading the room open more content. **B**, N?. `FD-tower`, `NW-main`.
- Lobbies have levels. At level 20 the Crack of Time and Space opens (**B**, ?, `FD2-main`).
- A lobby gets its own name once its Master clears floor 10 (**B**, ?, `FD2-lobbies`).
- A claim that most functions start locked surfaced only from an unlicensed chapter, so it is left out.

### Facilities
- Listed for lobbies in general: restaurant, training centre, smithy, woodworking shop, a metal-processing area that becomes an equipment workshop, and a square. Also a synthesis chamber and lodging. **B**, ?. `FD2-lobbies`. **This corrects the earlier report**, which marked a mess hall, woodworking and a plaza as not found.
- Food and daily supplies restock overnight, and things a Master imagines can appear in a drawer or closet (**B**, `FD2-lobbies`).
- The top lobby: 13 floors of quarters, training ground 22, armoury 18, tactics room at maximum (**B**, `NW-people`). Entertainment rooms relieve stress (**B**, `NW-set`).
- **Disagreement:** quarters capacity is 20,000 in one source and 200,000 in another.
- **Not found:** infirmary, memorial, gift shop, costs, build times.

### Building placement
- Almost all lobbies share the same layout, with few exceptions, so players write guides for it (**B**, ?, `FD2-lobbies`). The Master does not appear to place buildings freely (**I**).
- The top lobby assigns floors by function and by class of resident (**B**, `NW-set`), and uses ranked floors as reward and punishment (**B**, `NW-people`).
- **Not found:** footprints, adjacency rules, or any map.

### Dimensions
- Every hero comes from a real world, and each Master's account carries the fate of one. **B**, ?. [Niflheim](https://pick-me-up.fandom.com/wiki/Niflheim), `NW-main`.
- Each account's tower differs in enemies, maps, people and story (**B**, `FD-main`). The protagonist's is rated S, among the worst (**B**, `NW-main`).
- Late story: the protagonist separates the worlds' dimensions (**B**, `NWE-set`, spoiler).

### Loyalty
- Heroes did not volunteer and have their own minds, so they can resist or rebel (**B**, ?, `NWE-set`).
- The top lobby rewards the proven and punishes the useless, and its heroes swear loyalty to their king (**B**, `NW-people`).
- Heroes close to their Master earn "intervention points" for manipulating the system (**B**, ?, [FD2 heroes](https://pick-me-up.fandom.com/wiki/Pick_Me_Up!/Heroes)). **This is new to our notes.**
- **Not found:** any numeric loyalty or favour meter.

### Death
- Permanent, with no revival. **B**, N and W. `FD-main`; the premise is consistent with this.
- A hero in the first party dies on floor 1 to level 3 goblins, one of the first to enter (**B**, ?, [Lyle](https://pick-me-up.fandom.com/wiki/Lyle)).
- A companion's death leaves lasting trauma on the protagonist (**B**, `FD-main` family). A MangaUpdates commenter calls Iolka's death a major moment and another warns against attachment (**C**, [MangaUpdates](https://www.mangaupdates.com/series/r4ksmo5/pick-me-up)).
- **Not found:** funerals, graves, keepsakes. This is not proof the story has none.

### Tower
- 100 floors with subjugation, survival, defence, escort and mixed missions. **B**, N and W. `FD-tower`, `NW-main`.
- Floor 1 is a tutorial kill-all against goblins at a burning village; floor 5 survival; floor 10 defend a falling city; floor 15 find and escort a princess (**B**, `FD-tower`).
- Floors can carry objectives that the clear condition does not state, often tied to why that world fell (**B**, `FD-tower`).
- Exploration dungeons rotate by weekday and give experience and materials (**B**, `FD-heroes`).
- **Disagreement:** the fan table is partly garbled, and floor 4 is described differently across summaries.

### Masters
- Play a phone app from outside and do not know the heroes are real. Heroes fight on their own, so party choice and training decide results. **B**, N and W. `FD-main`.
- A claim about a hero running the lobby while the Master is away surfaced only from unlicensed chapters, so it is left out.

### Rankings
- A world ranking exists. The protagonist's old lobby is 5th, with 130 wins in 130 server battles (**B**, N?, `NW-people`).
- His new lobby was 2,485,004th during a "Raid Festa" event (**B**, `NW-people`).
- **Not found:** how rank is computed or what it pays.

### Rifts
- The Crack of Time and Space lets Masters talk and move heroes between lobbies for wars and events, and exposes you to invasion. **B**, ?. `FD2-main`.
- This is multiplayer, so it is out of scope for us.

### Servers
- Server 1 is the operator's (company headquarters), 2 a merged global server, 3 Asia, 4 Europe (**B**, late story, `NWE-set`).
- **Disagreement:** another entry calls one lobby the strongest of "formerly server 3" for East Asia, and another the strongest of server 2, so the merge history is unclear.

### Fairy
- After training, a fairy is assigned to each lobby to teach the Master, help it grow and carry out orders. **B**, N?. `NW-main`, [Namu EN people](https://en.namu.wiki/w/%ED%94%BD%20%EB%AF%B8%20%EC%97%85!/%EB%93%B1%EC%9E%A5%EC%9D%B8%EB%AC%BC).
- The protagonist's fairy (Iselle, Isel or Eselle) can open Master-only facilities, hides his outings from logs, and is devoted to him and violent toward others. **B**, ?. [Iselle](https://infinite-gacha.fandom.com/wiki/Iselle).

### Endgame
All **B**, late novel, and the accounts do not fully agree. `NWE-set`, [forum thread](https://www.novelupdatesforum.com/threads/pick-me-up-infinite-gacha.168425/).
- The tower cracks from floor 80 and crumbles by 90 on one account.
- The final enemy at the company is Tel, who has absorbed many gods.
- The protagonist then gathers heroes across worlds as "Valhalla" against a larger threat.
- Readers split on the ending: clean for some, rushed or overextended for others (**C**, [소설넷](https://ssn.so/series/3579/), [Re-View](https://revieworld.co.kr/445), Ridibooks).

## Novel against our game

| System | Novel | Our game | Gap | Worth adding within floors 1 to 3 |
|---|---|---|---|---|
| Summoning | Gold and gem pulls, no duplicates, equipment too | Two banners, exact odds, no clones, seeded | No equipment pulls | No. Weapons with owners and histories do more for attachment |
| Synthesis | Consume others, survivor gains a share, sanity cost, punishment | Forecast, share, habit transfer, childhood memories, friends lose loyalty, fractured minds still talk to the dead | None material | No. Already past what the sources describe |
| Promotion | Unseen chamber, materials, memories return | Blind trial with vital signs, fairy counsel, memories at thresholds | No "contaminated" state | No. A new way to lose someone with no warning would break "every death can be explained" |
| Skills | Behaviour, rank-up, teaching, fusion | Experiential skills and fusions, veterans teach rookies | Skill transfer station | No |
| Engravings | Graded, can cost your life to obtain | Six, dormant, wake near death or on promotion, no downside | No risk | No for now. Waking near death is already a good attachment moment |
| Lobby unlock | Floors and lobby level; lobby named at floor 10 | Buildings bought with gold, ruins to open | No unlock from clearing a floor that I found; no naming | **Maybe, small.** Let the Master name the citadel after the first boss, and have people use the name. Cheap, but it builds attachment to the place more than to a person |
| Facilities | Restaurant, training, smithy, woodwork, equipment workshop, square, synthesis, lodging | Fourteen, covering all of these | None material | No more buildings |
| Building placement | Same layout nearly everywhere; floors by rank | Fixed wards, three terraces, rank by housing | None | No. Free placement is work with no source support |
| Dimensions | Real worlds behind every hero | Home worlds, compatriots, sky, lore pages | None material | No |
| Loyalty | Resistance, reward and punishment, closeness lets heroes bend the system | Loyalty 0 to 100, refusal with reasons, mutiny, desertion; the Anomaly gives orders | Only the Anomaly acts on their own | **Maybe.** One act of initiative from a very loyal person, once per expedition, announced by name (steps in, holds a door). Risk: it looks like the game playing itself |
| Death | Permanent; early, cheap deaths; trauma in survivors | Cause sentence, last words, mourners, funerals, lanterns, relics, grief memories | The Lost page holds the last words; I found no code showing them in the fight, or marking the dead person's bed | **Yes, first.** A two-second dying beat with the line in battle, and their bed left empty and named for a few days. All data already exists |
| Tower objectives | Kill, survive, defend, escort, unstated goals tied to the world | Floors 1 and 2 kill-all, floor 3 boss | One kind of goal before the boss | **Yes.** Make floor 2 able to hold one optional rescue or defence goal, stated before entry. It forces a choice between a stranger and your own people. Costs balancing of a tuned floor |
| Masters and fairy | Outside view, fairy relays and bends rules | Rival Masters, fairy with quirk, advice, warming lines | Fairy never acts on her own | No. A fairy who overrides the player undermines control |
| Rankings | World ranking, server battles | 24 simulated Masters, board, pay | Server battles | No |
| Rifts and servers | Shared lobbies, invasion, four servers | Deliberately left out | Multiplayer and floor 20+ content | No |
| Endgame | Floor 100, the company, Valhalla | Three floors | Out of scope | No. Do not borrow names or plot |

### My recommendation and its weak points

1. **The dying beat and the empty bed.** Lowest cost, serves the confirmed priority. The weakness: a pause in battle grows tiresome if deaths are frequent, so it should be skippable after the first time and short.
2. **One optional objective on floor 2.** This is the best-supported way to add new decisions. The weakness: `DEPARTURES.md` shows the three floors were tuned by simulation, and an objective reopens that.
3. **Initiative from the loyal, then naming the citadel.** Both optional. I would test 1 with real players before building either.

## Where sources disagree

- Names: Han Islat, Isratte or Yslat; Iselle, Isel or Eselle; Master Amkena, Anytng or Wuteva; Velkist or Belkist.
- Quarters capacity: 20,000 or 200,000.
- Server history (above).
- Composure's origin, skill and class names.
- Floor table details.
- Ending details.
- Reviewers: side characters dynamic and moving, or one trope each (**C**, MAL). 소설넷 reviewers praise the early arc and split on the later one.

## What would not open

| Source | Result |
|---|---|
| Libre Wiki article | 403 |
| NovelUpdates series pages (two URLs) | 403 |
| Reddit | Search tool cannot access the domain |
| English and Korean Wikipedia pages at the guessed titles | 404 |
| Kakao Entertainment press release 417 | Loaded with no body text |
| Namu Wiki, Fandom, NovelUpdates forum | Refused direct fetches in the earlier research; not retried. No mirrors used |

Not found anywhere accessible: summon odds and prices, promotion trial rules and odds, loyalty numbers, funerals or graves, building layout maps, ranking formula, an author interview.

The later searches kept returning the same pages, so I stopped. A person reading the Namu 설정 page and the Fandom lobbies page in a normal browser would raise confidence the most.
