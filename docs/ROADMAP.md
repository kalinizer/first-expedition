# Roadmap: everything on the checklist, round by round

The owner's words, 29 December 2026: "add everything from the checklist do a feedback loop until everything's implemented", and before that
"every sfx i want good". The items and their numbers are in `NOVEL_CHECKLIST.md`. The rules for every round, and when one is done, are in
`LOOP_BRIEF.md`: measured before, a check for every rule, seen in the real client, the whole suite, numbers after, one commit.

Each pass takes the first round that is not ticked. A round too large for one pass is split here first. A floor is no reason to skip a round:
"Floors 1 to 3 stay as they are" now means on Standard.

**Needs the owner, never done alone:** downloads, pushing, publishing, accounts with any service, anything reachable from the internet, money, final names.
**Left out on purpose** (section C of the checklist): real money, free placement, losses nobody can explain, names and scenes from the novel.

## Rounds
- [x] 1. Balance: whole climbs on three difficulties. Prepared squads win 70 to 95% of first tries on Standard, and somebody dies now and then
- [x] 2. Items 6 and 8: difficulty from the seed; a level for the whole base; naming it
- [x] 3. The three screens: loading, after the expedition, floor map
- [x] 4. Sound (S): variations, layers, no sound twice in a row
- [x] 4b. Every sound cut from CC0 recordings (`docs/licenses.md`), 30 December. The owner still has to listen
- [x] 5. Item 27: 25 traits and more, pairs that clash, traits that change
- [x] 6. Items 26 and 28: more skills and weapons, two roads for each weapon
- [x] 7. Item 29: support as a road from day one
- [x] 8. Items 3 and 2: survival floors; goals that tell why a world fell
- [x] 9. Item 4: infiltration, from branch `s-sight`
- [x] 10. Item 5: weekday dungeons, from branch `round-10`
- [x] 11. Items 17 and 18: master and pupil, from branch `s-life`; what is passed on
- [x] 12. Items 30 and 31: events in chains, people who talk to each other
- [x] 13. Items 32 and 33: a story for each person; somebody who knows somebody
- [x] 14. Items 34 and 35: ageing in the job; the dead who stay with people
- [x] 15. Items 11 and 12: officers and the rules of the house
- [x] 16. Items 13, 14 and 15: rebellion with a leader, truth as a danger, execution
- [x] 17. Item 16: engravings with grades and a price
- [x] 18. Items 36 and 39: enemies who remember; three rivals you know
- [x] 19. Items 37, 38 and 24: a reputation, a fairy with an interest of her own, a client that cracks
- [x] 20. Item 1, first part: Floors 11 to 20, their land, enemies and two bosses
- [x] 21. Item 9: a second squad who really fight
- [x] 22. Items 19 and 20: what five and six stars are; exclusive arms
- [x] 23. Item 40: the economy along the whole climb
- [x] 24. Item 10: a base of hundreds
- [ ] 25. Item 1, the rest: Floors 21 to 100, one land a round. **Floors 21 to 30 are done. 31 to 100 wait: the owner put them on hold on 30 December 2026**
- [x] 26. Item 25: an ending of our own (`LastDoor`, after Floor 30; the account goes on)
- [x] 27. Item 23: a base that moves (`Course`)
- [x] 28. Item 7: the server on this computer only
- [x] 29. Items 22 and 21: seasons, a real ranking, the Crack (the Crack only as a look at another base)

## Log

### Round 1, 29 December 2026: balance
Measured with `tests/Climb.gd`: whole accounts from Floor 1, played by a bot that patrols until it is ready, builds, promotes and gives orders.
| | Reached 10 before | after | People buried before | after |
|---|---|---|---|---|
| Standard | 9 of 9 | 7 of 7 | 4.3 | 13.1 |
| Hardcore | 8 of 8 | 4 of 5 | 30.2 | 48.0 |
| Unmeasurable | 1 of 3 | 2 of 3 | 103 | 92 |

- Floors 4 to 9 are stronger, Floor 10 a little. Floors 3 to 10 have an "eased" share on the harder modes, because those had a wall at Floor 3.
- **The goal is only half met.** A careful player on Standard still wins the first try on 7 of 10 floors every time, and 86% on 6 and 7. The bot never plays badly, and
  each number comes from 3 to 7 accounts, so a difference of one account means little. A player who never trains was measured before the change only (6 of 7 reached the top).
- Unmeasurable is a grind: about 83 patrols for ten floors. Round 23 looks at that.
- Found on the way: in 3 of 12 worlds two weeks made friends of everybody. That was so before this round, and the check for it passed only because its three seeds were lucky.
  A friend now makes the next one slower to come: 0 of 12.
- Found on the way: the red danger edge was sometimes drawn before it had a size, which the engine reports as an error.

### Round 2, 29 December 2026: the world's rank, the base's level and its name
- A seed decides how hard its world is: 60% Standard, 30% Hardcore, 10% Unmeasurable. The same seed is the same world for everybody. An account that lets the world decide sees
  "???" until Floor 1 is cleared. The first account on a device gets an ordinary world unless a seed is typed. Choosing a difficulty is still possible.
  The summoning odds stay visible, so somebody who reads them can work the rank out early. Hiding odds from a player would be worse.
- A harder world pays 25% or 50% more gold and gems for each new floor. **Weak:** more of the same, nothing a harder world alone has. Round 19 could give it that.
- The base has ten levels, from floors and buildings only. Nobody's death lowers it. Older saves have the level they earned, without announcements.
- The base can be named once Floor 3 is cleared, until the next dawn. A name with somebody dead in it moves everyone who knew them; somebody living likes to see theirs.
- One person in four keeps to themselves and takes twice as long to make a friend. Reason: Round 1's slower second friendships were measured on 12 worlds and were not enough on 36.
  Everybody in a friendship after two weeks: now 1 of 26 worlds with four people or more.
- One check changed because the rule did: beds of the Barracks are counted without the beds the base's level adds.
- Not measured: whole climbs with the new pay, beds and discounts. They make the game a little easier. Round 23 measures the economy.

### Round 3, 29 December 2026: before the door, after the fight, the map
- **Loading.** Building the Tower took 0.9 to 1.0 seconds on a frozen base page (measured on the owner's Mac). Now one of those going stands there with how often they have been
  up and what they left unfinished at home. It stays 2.2 seconds, a touch ends it sooner, and the fight does not run behind it. Coming home takes 0.13 seconds and has no screen.
- **After the fight.** One paper page for each dead person first, turned by hand: how, last words, what they left. Then everybody on one page, what came back, and at most
  five moments that mattered. The strip with the whole timeline is gone from here; the mock battle still has it.
- **The map.** The floor's name on the expedition page opens the Tower cut open: who died where, who was met there, floors nobody has seen. It replaces the Up and Down
  buttons. **Trade-off:** the next floor is still chosen from the start, so a normal climb costs no extra press, but going one floor down now takes three instead of one.
- **Weak:** the map shows four open floors and three closed ones at once on a small screen, the rest scrolls. Missions are still shown only on the expedition page.
  2.2 seconds before every fight may be long for patrols; that needs a player's opinion.
- Seen in the real client at 1280x720 and 740x360. 41 cases, 2,008 passed, 0 failed (40 and 1,969 before).

### Round 4, 29 December 2026: sound
- Measured first: 37 files, one version each, at 22 kHz. A phone plays next to nothing under 300 Hz, and 99% of the sound of a hero's death lay there, 91% of the slam, all
  of the heartbeat. An ordinary hit was as quiet as the tap of a button. Monsters died without a sound, and a miss had none either.
- `tools/gen_effects.py` is new and makes every short sound at 44.1 kHz: 48 sounds in 124 files. A blow has a transient, a body, weight and a little room. The low part may be only so much
  louder than what a phone can play. `tools/gen_audio.py` keeps the music and ambience, which did not change.
- Each weapon lands with its own sound: sword, spear and dagger, axe and club, arrow, fire, bare hands. New: wood, a miss, a body meeting the ground, a goblin's cry (larger ones lower), a weapon
  that shatters, healing.
- Versions come in a shuffled order, all of them once before any returns, never one twice running. When one of ours dies, everything else steps back 9 dB for 1.6 seconds.
- Through a phone's range (loudest 50 ms, 300 Hz high-pass): hit -25 to -19 dB, death -25 to -17, slam -22 to -18, heartbeat -32 to -25.
- Two fights of 32 seconds recorded in the real client: typical moments -29 to -30 dB, loud ones -20 to -18, at the ceiling 0.0% and 0.3% of the time.
- (Round 4 sounds were replaced by recordings later on 30 December, see `tools/sound/`.)
- **Not known: whether it sounds good.** Nobody has listened yet; only numbers were checked. Voices (goblin, roar) are the likeliest to sound artificial. The owner has a before-and-after file.
- One check changed because the rule did: a name now counts as existing when it has versions, not only a file of that exact name. 42 cases, 2,023 passed, 0 failed (41 and 2,008 before).
- The sounds take 6.6 MB in the repository, 1.7 before.

### Round 5, 29 December 2026: who somebody is
- 39 traits instead of 8, in `data/traits.json`: 35 people arrive with, 4 only a life gives. The first eight work as they did. Each of the others changes a number in a fight,
  at work or at home, and a check fails if one does not. All have their own last words and way of mourning. Opposites cannot be held together.
- 14 pairs clash and 13 suit each other: fear in one squad, how long a friendship takes, and strain at work. Capped, so four people who disagree with you are not four times as bad.
  The door names the quarrel; until both are known it only says there is something.
- 14 ways a life changes a trait (holding at the edge three times, burying a friend, being hauled out). One person a day in the base, ten days between two for one person.
  It is the first thing said that morning, and the dossier keeps who they were. **Measured:** 20 changes in 18 whole accounts, 7 of the 14 kinds seen. The other 7 have only been
  made to happen in a check.
- The dossier no longer shows a trait nobody has discovered. It used to, which made the discovery pointless.
- **Fights, same worlds before and after** (109 pairs): Floor 2 0.46 and 0.38 dead, Floor 4 4.56 and 4.58, Floor 6 4.53 and 4.53. All inside the error (0.16 to 0.21). Won: 100 and 100%,
  17 and 14%, 17 and 22%. Length within 3%. The squads for 4 and 6 were untrained in the kit they need, so those say little about a fair fight.
- Whole Standard climbs swing from 6 to 62 dead between accounts: 22.9 buried before (7), 23.2 after (6), 12.4 with 14 more. Too noisy to call it harder or easier.
- One check in `node6_combat` relied on a block happening in one particular world. It now looks for a fight with a block, and asks the same of it. Blocks: 20% of blows before, 19% after.
- **Weak:** most people have one trait, so many pairs are never met in a small base. "Something about them: steadier" is a hint, and may read as a missing word.
  Nobody has judged the sizes of the effects by playing.
- Sounds of round 4: the owner has listened and finds them ok. Recordings (4b) stay an option.
- Seen in the real client at 1280x720 and 740x360. 43 cases, 2,057 passed, 0 failed (42 and 2,023 before).

### Round 6, 29 December 2026: what somebody does with a weapon
- 11 kinds of weapon instead of 6: hammer, paired sabres, crossbow, wand and wrapped fists are new. Each has its own drawing, icon, class, order, plate in the ruins, and people who
  arrive with it (12 new trades). Two new blow sounds for hammer and fists, one for the wand. Every older picture in the sheet was compared and is unchanged.
- Two roads for each weapon, in `data/roads.json`: 22 roads, 44 techniques. With the 3 general techniques and 15 basic skills that makes 62. A road gives a little at once and its two techniques
  later. From level 2 of the weapon skill the Master may point; at level 4 they choose for themselves, by character first, then deeds, build and a bent of their own.
  The first technique settles it. Pointing against their leaning costs loyalty. Older saves: whoever knows a technique is put on its road.
- New in a fight: bleeding, slowing, reeling, pushing back, answering a missed blow, covering and lifting the people beside you, and being better alone, in a crowd, first, last, near or far.
- **Two older faults found and fixed.** In a column with three fighters and two shooters, the last two started almost inside each other (27 of 60 worlds, 0 now). Two people with weapons
  of different length could take the same place round a target.
- **Tuned after measuring:** the hammer and the open blade were weak, the near arrow did nothing because archers still stood 7 m away (they now go near), and staffs never took the pyre
  (17 to 0) because composure is counted to 100 and the other stats are not.
- **Fights, same worlds before and after** (28 to 29 pairs a floor): dead on Floor 2 0.38 and 0.45, Floor 4 4.48 and 4.76, Floor 6 4.54 and 4.00. All inside the error (0.32 to 0.63), which is wide.
- **Whole accounts:** in the last 9, all 22 roads were taken by somebody still there at the end, and 29 techniques learned. All 9 reached the top.
- **Weak:** shooters still do more than fighters (about 30 to 40% of a squad's damage against 15 to 25%, 9 to 12 fights each), and the long shot is the best of all. That was so before this round.
  Nobody has judged by playing whether the two roads feel different.
- Seen in the real client at 1280x720 and 740x360: the choice, the forge with 11 kinds, and hammer, crossbow, wand and fists in a fight. The sabres only in the preview of the art.
- 44 cases, 2,149 passed, 0 failed (43 and 2,057 before). The formation check now also looks at twelve other worlds.

### Round 7, 29 December 2026: the ones who look after the others
- Three more things to carry, so support needs no menu of its own: the field satchel (walks to the wounded and binds them), the tower shield (whoever stands beside takes less) and the
  war banner (friends hit harder and fear less). 14 kinds of weapon, 28 roads, 56 techniques on them, 7 new trades. New drawings for the bottle, bag and banner; every older picture is unchanged.
- **From day one:** if none of the first four people summoned can support, the fifth can. Checked on 60 seeds. The badly hurt also fall back to whoever has the bag.
- The report after a fight says "helped 138" in place of kills for somebody whose help came to more than 40% of their damage: health given back, blows kept off, and what others hit harder for them.
- **Tuned after measuring** (one person swapped, same squads, Floor 6). The first satchel was far too strong: 1.6 dead with it against 4.0 with a sword, close to none once trained.
  Now, untrained: satchel 3.1, tower shield 3.8, sword 3.9, banner 4.5 (21 to 24 fights each). With both techniques: satchel 1.3, shield 2.0 and 3.9, sword 2.9, banner 3.3 and 4.4
  (9 to 12 each). The roof road of the shield was raised once more after that and not measured again.
- That test takes fear out of the fight, so it says nothing about what the banner does for courage.
- **Whole Standard accounts:** 5.8 buried in 16 days, against 9.3 in 23 before (6 accounts each). That points to an easier game, but accounts differ too much to be sure with 6. Look again in round 23.
- **Older fault found and fixed:** somebody frozen where a friend died was shoved along by people walking past, nearly a metre. Now they stay where they stopped.
- Two checks (`x_ways`, `x_doors`) relied on who happened to be in one squad; their setup now says what it means. What they ask is the same.
- Seen in the real client at 1280x720 and 740x360: satchel and banner in a fight, the forge with 14 kinds, the choice of road, and the report (that one at 1280x720 only).
  The tower shield was not in the squad of that fight; it uses a drawing the game already had.
- 45 cases, 2,195 passed, 0 failed (44 and 2,149 before).

### Round 8, 29 December 2026: the ground says something
- **One thing on every floor that no goal mentions** (`data/traces.json`, `core/tower/Trace.gd`): a packed handcart, a contract, three bedrolls, a cairn with bells. Whoever comes near says a line;
  an arrow to it sends one of them there. Some can only be read in peace, some only while the enemy still stands, one wants everybody there, two or three have more than one place.
  A Cautious person goes by themselves once it is quiet. A won fight waits 4 seconds after something was noticed, and as long as 22 while somebody is on the way.
- Each one is a page in the Archive, 20 renown, 30 gems and a memory for whoever read it. The ten together say why this world fell, and an eleventh page says it outright.
  The floor map says when something on a cleared floor was passed by. Older saves can find all of them on patrols.
- **Holding out:** Floor 4 (two minutes) and Floor 7 (two and a half) can be gone back to and are won by still standing when the time is up. Waves come by the clock, from both sides.
- **Measured** with trained squads and no orders: Floor 4 won 97% with 0.7 dead (30 fights), Floor 7 86% with 1.4 dead (28). Before easing the first one had 2.2 dead (10 fights).
  Something was noticed in 80 to 100% of ordinary fights (9 or 10 a floor), and read without any order in 0 to 20%. The distance for noticing is the same in those numbers as in the game now.
- Seen in the real client at 1280x720 and 740x360: the handcart on Floor 1, the line, the report with the page, the choice of mission and the fight on Floor 4.
  The chest, cairn and boards on Floors 3, 6 and 7 as well; the bedrolls on Floor 5 were hidden behind people. The holding mission on Floor 7 has not been looked at.
- 46 cases, 2,266 passed, 0 failed (45 and 2,195 before).

### Round 11, 29 December 2026: learning from a person
- Two people with the same weapon or post, one well ahead, become master and pupil by themselves (one pair a dawn at most), or because the Master asks once in the dossier. They can say no
  (`core/ai/Masters.gd`, `data/masters.json`). Lessons are at 8 and 9 in the morning. One technique of the master's road can be handed on in 10 hours.
- **What is lost:** if the master dies with less than half shown, it is gone; with half or more the pupil finishes it alone by drill, or drops it after 8 days without any. A technique nobody
  living knows takes twice the usual deeds to find again. Not locked for good: one early death would close it for the whole account. `found_again` makes it harsher.
- A master who buries a pupil may refuse another for 25 days. The pupil keeps the master's saying. The page of the dead says what was passed on and what died with them.
- **Weak:** many pairs last only 3 to 7 days because skills rise fast. Seen at 1280x720 only; trade lessons, a refusal and two pairs at once not seen on screen.

### Round 17, 29 December 2026 (out of turn, beside round 11): engravings with a price
- 23 engravings in four grades (was 6, all good). C costs nothing, B one lasting thing, A two, S three or more: health, rest, sanity, friendships, obedience, nerve. **The six old ones have a
  price now too, also for people in older saves.** Which one sleeps in somebody leans on who they are. Every gift and price is measured in `x_engravings`.
- They can be sought at the Bloodline Altar (`core/citadel/AltarDescent.gd`): halfway (about 12% die) or to the bottom (about 32%). The odds shown are the ones rolled. The person can refuse,
  a close friend asks you not to, and it costs their trust if you go on.
- **Weak:** odds and prices are judged, not measured over whole accounts. One engraving a person for life, so a weak one that woke cannot be exchanged.

### After the three: the climb had become too easy
- Whole Standard accounts buried 9.3 before round 7, 5.8 after it, and 2.7 with these three rounds, every floor won on the first try. The aim is 70 to 95%, and deaths now and then.
- Monsters on Floors 4 to 10 are 6% stronger, 4% on Floor 5 (10% was too much: 15.2 buried, mostly Floor 5). Now 7.8 buried in 19 days over 9 accounts, all at the top; Floor 6 first try 67%, Floor 10 89%,
  the others 100%. A few percent move this a lot, so round 23 should use more accounts. The holding missions keep the strength they were measured with.
- 48 cases, 2,415 passed, 0 failed.

### Before round 9, 29 December 2026: one seed is one world (asked for by the owner)
- Everybody an account summons comes from the seed's own world. `OneWorld` builds it: a language of its own that every name is made from, 4 to 6 lands, 34 to 60 towns, 14 kinds of ending, magic, customs,
  two sides of its last quarrel. Three habits, two weapons and the trades of each land are commoner there, so accounts feel different. The light over the settlement is turned a little by the seed as well.
- **The end walks across the map:** towns fall one by one, land by land, from day 20 to day 400. When a land's last town goes everybody hears it. The Archive's World page shows what stands and who is from where.
  After an expedition with a death the custom of their world for the dead is kept, once.
- Older saves are untouched: `one_world` is false for them and `worlds.json` must not change, since their worlds are rebuilt from it.
- **Fixed on the way:** a four-star as fifth arrival could leave the first squad without anybody who looks after the others.
- 49 cases, 2,447 passed, 0 failed.
- **Changed tests:** the notice of closure comes when a whole land is lost, so `x_craft` loses one; a sleeper from the crypt is now from the world's first city, not from a place called like the settlement (`s1_systems`).
- **Measured:** 12 whole Standard accounts, 7.6 buried in 19 days, all at the top (7.8 before, 9 accounts). 600 seeds: no two worlds alike. 20,000 seeds in a row: 20,000 worlds. There is no list of worlds and there are 2^64 seeds; what can come back is a theme (14 kinds of ending with 20 ways it went on, 18 kinds of land with 25 things they are known for). A world takes about 2 ms to build.
- **Weak:** names come from rules and some are clumsy. The land has no picture of its own: it is words, colouring and light. The tower's floors are the same in every world until rounds 20 and 25.
- Seen at 1280x720 and 740x360: summon card, dossier, World page, ranking.

### Round 9, 29 December 2026: the cage behind the wall
- **Infiltration on Floor 2** once it is cleared, beside the patrol and the siege (`core/combat/NightWatch.gd`, `render/arena/NightView.gd`). The same ground at night, four guards on fixed rounds, a cage at the far
  side. One goes in, whoever loves them follows, the others wait at the wall. Armour, haste and fear are heard. A guard wonders, goes to look, and only then shouts, and he can still be stopped.
- The light on the ground is exactly what a guard sees: it is drawn from the rule itself. A ring fills as he becomes sure. A thin ring round a loud person is how far they carry.
- Until the alarm nobody fights. After it the squad holds the gap and whoever has the captive runs. Dawn is an alarm too. Unseen pays more, and renown 45 instead of 20.
- **Who is in the cage** is a person of this seed's world. The first one freed stays when there is a bed; the later ones go to look for their town.
- **Measured** without any orders, squads of level 5: 31 of 36 brought the captive out, 16 of them unseen, 0.3 dead a night, 5 alarms in the first 15 seconds (11 before the outer guard was moved).
- **Changed test setups:** `x_infiltration` gives its guard a post (he walked off before he could see); `x_doors` makes sure that the two who should die do.
- Seen at 1280x720 and 740x360: the choice, the sneaking, the captive on the way out, the alarm and the fight after it. Not seen: the report with the freed person's line. Never played by hand, so arrows in the
  dark are only tested by the rules.
- 50 cases, 2,491 passed, 0 failed.

### Round 12, 29 December 2026: mornings that come back, and talk
- 163 events, 133 of them new. What comes later depends on the answer, on who was in it and on whether they are alive, dead or gone. At most four stories are open at once (`core/ai/Casting.gd`, `core/ai/Chains.gd`).
- 119 exchanges of two to four lines between people who stand near each other, about things that happened (`core/ai/Talk.gd`, `data/talk.json`).
- Decisions a day as before: 0.35. With the new worlds, 24 accounts of 50 days: 41 kinds of event, 40 before the merge.
- **Changed test:** `x_mornings` asks eight accounts for 30 kinds instead of four for 25. Four gave 16 to 29 by luck alone, on both branches.
- Not seen since the merge: the talk on screen. Nobody has read all the writing yet.
- 51 cases, 2,525 passed, 0 failed.

### A stranger's first seconds, looked at the same day
- On a fresh install the registration panel covers half of the hero's face on the title screen.
- The base starts dark and empty. The name on the Summoning Plaza fades after some seconds, and the three rings at the lower left show 0 without a word.
- There is no Windows build, and nothing in the game to report a fault with.

### Build 14, 29 December 2026: for three to five friends
- The owner's order: a small test with friends first, Reddit after it. New rounds wait until then.
- **First minute:** somebody new sees Begin, Choose a world, News and Settings; the form is one press further and no longer stands on a face. The first morning is shown in full light (the clock still says six). The Summoning
  Plaza keeps its name until five people are there, and the map of the wards comes with the tray.
- **Report a problem** in the settings (`ui/Report.gd`): one zip with the save, the log, a picture and a page of facts. Nothing is sent by the game, and the name of the home folder is cut out of the log.
- **Windows** has an export preset. The .exe was never started on Windows; its data were run with the Mac engine.
- Round 10 (side doors) is merged, with easier enemies: 0 to 0.2 deaths a visit in 20 fights a door, a patrol 0.1.
- **Changed tests:** three cases press Begin instead of Register, because that is the first button now.
- Seen at 1280x720 and 740x360: title, form, base, settings, report, first expedition. The talk between two people is seen on screen too.
- 52 cases, 2,540 passed, 0 failed.

### Every seed its own base, 29 December 2026 (asked for by the owner)
- **The old limit:** `dimensions.json` had two rows, so every new account got one of two bases. Now `core/world/HomeMaker.gd` puts one together from the seed and the world its people come from: where the three wards lie,
  their outline, where each building stands, stairs and roads, floor, walls, small houses, plants, what holds it up, what is underneath, a landmark, air, light, name. Parts are in `data/home_ground.json`.
- Drawn by `GroundBuilder` (wards) and `SceneryBuilder` (everything outside them). The account keeps `own:<version of the maker>:<seed>`, so a later maker cannot move an old base. Accounts from before keep theirs.
- **The ground matters:** good at one thing (the land), bad at another (the ending), 8 to 25% each way. The first morning and the Archive's World page say so.
- **Checked:** 1,200 seeds, no two with the same look, floor plan or name; the same seed gives the same base; 250 layouts without overlaps and with every building reachable. 24 seeds side by side in the real client.
  Over 1,000 seeds no kind of underneath is commoner than 16%, no landmark than 12%, no way of standing than 23%.
- **Cost** on the owner's Mac at 1280x720, whole island in view: 65,000 to 73,000 triangles (59,000 for the first base), 17 draw calls (16), 60 pictures a second. Phones not measured.
- Fixed after looking at night: cloud, snow, grass and ice stayed as bright as by day. Pale roads glared.
- **Balance:** nine whole Standard accounts, all at the top, 9.6 buried in 20 days (7.6 in 19 before, 12 accounts). Single accounts went from 0 to 17, so that shows neither harder nor easier.
- **Weak:** always three wards at three fixed heights, so no fort under ground or straight up. Buildings face the camera and are the same models in local materials. Everybody starts with the same stores. The tower's floors do not follow the seed yet.
- **Changed test:** `x_dimensions` looks for the name of the base in the first of two messages, because a second one about the ground follows now.
- 52 cases, 2,577 passed, 0 failed.

### The pasted briefs, 30 December 2026: base, fighting, figures, audit
- **Base:** six ways to lie, eight open plots, neighbours that matter, wards that are won back from ruins.
- **Fighting:** parts one can aim at, stepping in front, quivers, footing, chains of two, formations.
- **Figures:** 107 drawings a view, limping, panic, worn steel, techniques.
- **Audit:** two traits, hometowns, lessons in the yard, gems from elites, five and six stars, house rules, the one that got away, three mornings for each past, core memories, a test that every name in the tables stands for something (`x_house`).
- **Economy** (`tests/Days.gd`, players who stay on Floor 2): 20, 50 and 100 days on 4, 3 and 2 accounts. Gold stays between 3,200 and 7,900, gems between 140 and 660, with no trend before day 65 and a slow rise after it, when little is left to build.
- **Balance** (16 whole Standard accounts, same seeds): 94% of first tries won before and after the audit rules, 11.1 buried before, 11.6 after, median 5 and 7.5. All reach Floor 10. Too few accounts to call that harder.
- What was done differently, and why: `docs/DEPARTURES.md`.
- 62 cases, 2,983 passed, 0 failed.

**Put off, with the reason**
- *Floors 11 to 30, second and third squad, meetings with other Masters in the Tower:* each is a round of its own. Floors 11 to 20 first.
- *A deputy who runs a ward, small games in the Workshop and at the Altar:* the first takes decisions away, the second adds handwork. The owner wants little of either.
- *Colour-blind marks, vibration, subtitles:* worth doing before a public release. Subtitles matter little, as nobody speaks aloud. Larger text, quiet menus and sound switches exist.

**Needs the owner**
- Distance from the novel: what the client is, what the fairy wants, the recruit who has done this before, the name of promotion. The names are the owner's to choose, and it has to happen before a public release.

### Build 15, 30 December 2026: for the owner to play
- Mac only, not published. The code of the last entry with a new number.
- Checked: signature, a first start from a freshly unpacked zip, a new account through its first expedition at 1280x720, and an older save of 29 December opened at Day 15.
- Not played by hand.

### Round 10, 30 December 2026: weekday dungeons
- Six side doors beside the stairs, open from Floor 2 on, each on its own days and with one rule of its own (`data/doors.json`, `core/tower/SideDoors.gd`). One squad through each, once a day. No gems.
- **The scare was a small sample.** Six accounts had buried 64 with the doors and 29 without. Sixteen Standard accounts, same seeds, once with and once without (`tests/Climb.gd -- 2 Standard <seed> doors`):

| | Without | With |
|---|---|---|
| Buried, mean and median | 13.6 and 8.5 | 12.2 and 11 |
| First tries won | 96% | 96% |
| Level on Floor 10 | 21.0 | 24.2 |
| Days until Floor 10 | 21.8 | 15.6 |

- 12 of the 16 buried fewer with the doors, 4 more. All reach Floor 10. All 218 visits were won, 33 people stayed there: about one in seven visits costs somebody.
- **Weak:** the climb is six days shorter, because the doors give experience. Whether that is too fast is for round 23, the economy along the whole climb. The bot never lost a door, so a door may be too safe to win and still not safe to enter.
- Seen in the real client at 1280x720: the button on the expedition page, the door's page with its rule, its pay and the week. The fights inside were not looked at again after the merge.
- 63 cases, 3,251 passed, 0 failed.

### Round 13, 30 December 2026: somebody who knows somebody
- Somebody new can turn out to have grown up in the same house as one of yours, to have been promised to them, taught by them, hidden by them, or left outside a gate by them. Seven ways, by their ages and their sides (`data/before.json`, `core/ai/Before.gd`). A family has one family name. Their page keeps the sentence.
- They can also come too late. Then they ask you for somebody who is on your wall. You take them to the name, tell all of it, or say that person is up the Tower. Told a lie they are braver, until they read the wall. If they die first, somebody else asks where the name goes.
- A death in the family weighs more than any other, also between two who had not spoken for years.
- **Found by measuring: item 32 existed on paper.** Of 56 people in fifty days, 3 had their own story begin and 2 saw its end. They now have a chance of their own: 24 and 19.
- **Found on the way:** all events drew from one row of dice, so every new event changed all mornings after it, and checks failed by luck. Each event has its own now. Sixteen accounts of fifty days give 58 kinds of mornings, before 35. Mornings in accounts already running will differ from what they would have been; nothing saved is lost.
- How common: in 12 accounts of 14 people, 8 had somebody who knew somebody, 11 pairs in all.
- One check in `x_mornings` was changed: 16 accounts in place of 8 and at least 45 kinds in place of 30, plus a new one that stories reach their end.
- **Weak:** a morning asks something on 40 days in 100, before 27. If that is too much, `STORY` in `CourtyardEvents.gd` is the number. Somebody whose past says they are the last of their village can still meet somebody from it.
- Seen in the real client at 1280x720: the person page, and the question on Day 5 of an account where only the death was set up. The two mornings that follow the lie were checked, not looked at.
- 64 cases, 3,291 passed, 0 failed.

### Round 14, 30 December 2026: enough
- **The job wears people down** (`core/ai/Enough.gd`, `data/veterans.json`): every expedition, every wound, lasting marks most. Scars alone would never have worked: six whole accounts had not one, while those who live reach 11 to 28 expeditions. From 20 on they hit less hard, up to 12%.
- Most of them bring you their boots. The proud, reckless, ambitious, hot-blooded and loyal do not; somebody else tells you. You take the boots, ask for one last time, or send them on. Asked once, and again only after eight more. No new daily work.
- **One last time:** steadier and stronger, once. Whoever comes home has stopped. If they do not, the wall says it was to be the last.
- **Whoever stops** brings somebody up to it first (their pupil, else a friend, else the nearest), who makes up half the levels between them. They stay, hold the portal, and newcomers are less afraid for having asked them. From their page you can ask them up once more; it costs trust.
- **The dead (item 35)** were mostly there. New: somebody says aloud that you had sent a worn-out person; the last words of the dead are said again, and weeks later by people who take them for a proverb; everything that breaks is blamed on somebody who is not there.
- **Found on the way:** mornings about a fresh death took 80 in 100, so where people died daily nobody worn out was ever heard. They come first now.
- **What it does to an account:** same seeds with and without, 14 accounts finished in both: buried mean 19.0 against 16.5, median 14.0 against 14.5. The mean is one account (63 against 29). Three people had stopped by Floor 10. **Weak:** accounts drift apart after one difference, so 14 are too few to call it harmless; two long accounts ran out of time and are missing. The bot always takes the boots and never asks for a last time.
- Seen in the real client at 1280x720: the boots, the person page of somebody who stopped, the button to ask them back. A last expedition was checked, not watched. The new mornings about the dead were checked, not looked at.
- 65 cases, 3,336 passed, 0 failed.

### Round 15, 30 December 2026: officers, and how you run the house
- **Three offices** (`core/citadel/Officers.gd`, `data/officers.json`), held by your own people: a second in command who finds a post for whoever has none, a quartermaster who sends a cook to the kitchen in time and has the two worst blades mended, a head trainer who sends the worn-out to bed. Every dawn, one line says what was done.
- **Measured, the same base left alone for seven days:** empty posts 42 without officers, 1 with them. Food at the end 0 against 61. That is a made-up base with 5,000 Gold and no expeditions, not a played account.
- They take chores, never decisions. Whoever you send to the cots by hand stays there. The last three days of wages are not touched. Nobody above 60 stress is put to work. A hurt officer does nothing.
- **It is about people:** being asked pleases them once, losing the job hurts more. An ambitious person with a higher level minds being passed over, once in a life. How they do the job follows from their nature, and is not told before you know it. When one dies the office stands empty, the wall says what they did, and the next one is told whose list it was.
- **How you run the house:** a hard or an easy hand, the best first or even shares, it costs them or it is talked over. One of each, from the first day, changed at most once a day. The three rules of the High Keep stay as they were. All rules moved from the beds page to one page under Orders.
- **Found on the way:** with larger text two names on the new page were cut off. They wrap now. And a check that failed now and then under load was a real fault of the map: a place that came into view in the last moment of the camera's glide never got its pin. It does now.
- **Weak:** the climbing bot does not use officers or rules, so their effect on a whole account is not measured. The numbers of the six new rules are my judgement. Nobody has played with them.
- Seen in the real client at 1280x720: both pages, before and after choosing. An officer's death was checked, not watched.
- 66 cases, 3,404 passed, 0 failed.

### Sounds, 30 December 2026: recordings instead of a script's tones (asked for by the owner)
- All 154 files in `assets/audio` were cut from real recordings, all CC0. **Replaced the same day** by the set from the owner's `visual-overhaul`, also recordings (`tools/sound/`, `docs/licenses.md`).
- Each one has the loudness of the one it replaced, so the balance in a fight has not moved. File names are the same.
- **Weak:** loudness, clipping, length and silence were measured. Nobody has listened to them in the game yet; the owner has a reel.
- 66 cases, 3,404 passed, 0 failed.

### Round 16, 30 December 2026: rebellion, truth, and an example
- **Rebellion (item 13, `core/citadel/Revolt.gd`, `data/revolt.json`).** Three or more people, and three in ten, who no longer trust you: one of them talks at night, and you are told two days ahead. Then they are at your door. What they want follows from what happened: dead in the last week, somebody on the Pad, else money.
- You grant it, sit down with them (it holds if as many stand with you), say no, or make an example of the one who speaks. After a no they strike for three days: no work, no expeditions. Then the leader and two more leave. Win the leader back and it is over at any point.
- **A promise is a promise:** no expedition for three days, or nobody on the Pad for ten. The door still opens. Everybody sees it.
- **Truth (item 14, `core/citadel/Truth.gd`).** Somebody with all three recollections back works out what the Tower is. That is what they say, not a confirmed fact of the story. It steadies them. It ended their promotions until 1 January 2027; the user took that out. Keep it quiet (holds while they trust you), tell everybody, or have the chamber take it back.
- **An example (item 15).** A leader, a caught deserter or somebody who knows, on the Pad in front of everybody. Nobody gets stronger by it. A week of quiet, and trust you do not get back. Barred by your own rule against synthesis, and for levies.
- **Found on the way:** the question after an expedition was drawn from every row that is not a morning's, so rebels made demands in a content house with nobody dead, every three to six days. Only counting it over whole accounts showed it. Fixed, with a check.
- **Measured:** a careful player, 5 accounts that finished in time: no rebellion, and the same account as without the feature. A cruel one (goes up unready, somebody on the Pad every third day), 4 accounts of 11 to 126 days: one to five each.
- Eleven rules were broken on purpose; the checks noticed all eleven.
- **Weak:** the numbers are my judgement and nobody has played it. The strikers stay by the bunks; they are not drawn sitting in the yard. Four of nine careful accounts and two of six cruel ones ran out of time and are missing.
- Seen in the real client at 1280x720: the talk, the demand, the strike, the truth. The leaving and the example were checked, not watched.
- **Open:** once in two whole runs, with the computer busy, the map drew the ruin's pin partly over the panel at the left edge (`x_screens`, ward 0 at 1280x720). Alone it passes. It has to do with timing and is not found yet.
- 67 cases, 3,495 checks. In the last whole run 2 failed: that pin, and a mistake in this round's own test data. Both cases were run again alone and passed.

### The living lobby, 30 December 2026: Phase 1 of the master prompt, on the branch `living-citadel`
Waiting at Checkpoint 1 for the owner. The diary, pictures and test output are in `docs/checkpoint1/`.
- Pause and 1x to 5x, an hour is ten seconds at 1x. The same hours whether watched, skipped or away. Slows down for bad news.
- People choose by need, hour, nature, company and room, stay with it, say why, and may refuse. What they did last is on their page.
- Against the rules before, 24 accounts of ten days: work at the posts within 6%, skill gained within 3%, 3% fewer meals.
- On the owner's PC (RX 470, 1280x720): a frame takes 1.1 ms, one in which an hour turns about 20 ms, a save about 1 ms. Not tested on a phone.
- 64 cases, 3,088 passed, 0 failed. `s1_systems` looks at 240 accounts for its mornings instead of 120, with the owner's yes: homesick comes to about one account in seventy (7 of 480 now, 5 of 480 before),
  and none of the first 120 gets there any more.
- `x_screens` starts in a random world each time. In 80 fixed worlds pins touch in 3 of 480 views (7 before) and one is missing in 14 (14 before), so it can fail now and then without a change.

### Phases 3 to 5 of the master prompt, 30 December 2026, on the branch `visual-overhaul`
- Phase 1 accepted by the owner and merged here. Phase 2, human characters, is done by a friend of the owner and was left alone; so was "Heroes" in Phase 4.
- Phase 3: `docs/visual/` with the audit, three directions with mock-ups, the benchmark and the tools. Direction A, storybook.
- Phase 4: home, buildings, worlds and floors in that direction; gear on plates whose shape and stuff tell its quality.
- Phase 5: 12 accounts of 30 days show no drift, so no number changed. 20 people at home cost what 8 do. A reason that is a trait names the trait; news has a third line.
- Not done: no phone was measured, and texture memory is far over the first target (`docs/DEVICE_PROFILING.md`).

### The owner's chapter notes, 30 December 2026, on the branch `visual-overhaul`
- In: protection from synthesis, weekday dungeons, strikes, officers, goals that change, holding back, the second squad, watching a fight again. `docs/research/chapter_notes_compared.md` has the list and what was left out.
- 8 simulated accounts with dungeons buried 119 people, the same 8 without 131. Six reached Floor 10 with them and seven without. Before the enemies were eased it was 64 against 29 in six accounts.
- `tests/TurnTrial.gd` compares a floor with each changed goal, with holding back and plain. 8 to 12 fights a line, so differences under about 25 points mean little.
- 74 cases, 3,617 checks, 0 failed. Officers, strikes, the second squad and holding back are not used by the simulated player.
### Joined, 30 December 2026: `visual-overhaul` and `lobby-rings`
- The living lobby, the new worlds and sounds, rounds 10 to 17 and the 3D cast are one version now. 72 cases, 3,690 passed, 0 failed.
- Both sides had taken random stream 45: `BEFORE` keeps it, because pasts are saved from it, and `LIFE` is 46. Hours at home in accounts played on `visual-overhaul` go differently from here on; nothing saved is lost.
- Of the two sets of recorded sounds the one from `visual-overhaul` stayed.
- Fixed: sleepers lay beside their pillows wherever a house was turned.
- New: an Android preset, 64-bit ARM. It needs the Android SDK, a Java 17 and a signing key on the machine that builds; none of them is in the repository.
- Seen in the real client at 1280x720: home by day and night, the beds, the boss of Floor 3. No phone was measured.

### Round 18, 30 December 2026: those who remember
- **Three Masters you know (item 39, `core/endgame/KnownMasters.gd`, `data/known.json`).** One each of three doctrines, picked by the seed, twelve people to pick from. They write once to introduce themselves, and only they send contracts and letters. How you answer is kept (seven steps, in words on the Ranking page) and moves what they pay and ask, a tenth a step.
- **Whoever you send away is kept whole** and met again after six days, at your gate, with the friend they left. An hour in the yard, a shut gate, or you pay and the same person comes home, two or three levels on. If the friend died meanwhile, they ask for them first. Whoever went to a Grinder is not met again; their champion is, and turns round at the name.
- **Somebody your people do not want to kill (item 36, `core/tower/LeftBehind.gd`).** A Master leaves too early and somebody stays up there, by preference somebody you sent away. The floor's page says who and for how long. In the fight your people go for the others first and hold back, and at half their health the person puts the weapon down. Then you decide: a bed, a cart back, or food and the road. Only Cold-Blooded and Hollow people kill them.
- **An enemy who remembers (item 36, `core/tower/Grudge.gd`).** One that ran away hurt gets a name and comes back for the person who hurt it, higher up, and only if they come. Three times in vain and it gives up. If it wins, it walks off with their weapon and is the nemesis from then on.
- **Measured, 40 fights each on Floor 4 (`tests/RememberTrial.gd`), won and dead a fight:** level 12: 37 and 1.10 as usual, 35 and 1.55 with somebody left behind, 30 and 2.35 with a grudge. Level 14: 39 and 0.68, 39 and 0.78, 39 and 1.00. As first built each was one enemy more, and at level 10 won fights fell from 9 to 1 and 2. Now they take the place of others. A grudge is still harder; you are told, and can leave that person at home.
- **Found on the way:** a nemesis whose floor was a chieftain's never came, because nobody follows the first wave there, and no second one could form. It goes one floor higher now, also in older saves. And sending somebody away and buying them back would have been a way to turn Gold into Gems: nobody is sent twice, and coming back costs more than anybody pays.
- **Whole accounts, the same 12 on Standard before and after:** all reach Floor 10. Buried 179 before and 201 after, days 316 and 335. Single accounts swing by more than that both ways, so 12 cannot tell it from chance. Every account met a grudge, nine of them somebody left behind. 73 cases, 0 failed.
- **Weak:** the numbers of regard are my judgement. Nobody has played it. The bot of the whole accounts never sends anybody away, so meeting them again is only checked, not measured.

### Round 19, 30 December 2026: what they say about you, what she wants, and the small print
- **The Master (item 37, `core/citadel/Reputation.gd`, `data/reputation.json`).** Twelve stories, each from something that really happened: the dead, whoever was sent away, the Pad, examples, promises kept and broken, people taken in, how a rebellion ended. A newcomer has heard the loudest and one other, says so at the gate, and comes in trusting or afraid because of it. Stories fade by half in twenty days. Whoever your people carried home has heard nothing.
- **The fairy (item 38, `core/ai/FairyWish.gd`, `data/fairy.json`).** She wants things of her own, and always says so. Yes, no, or do it yourself: then she says what she will do, does it the next morning, and tells you. After a no she keeps her worries about squads to herself for three days, and that stands where the advice would.
- **The company (item 24, `core/world/Company.gd`, `data/company.json`).** News, terms and fairy make seven claims. Each turns out false only once it has happened in your account, and somebody writes it in the margin. After the first find a line on the title, the plaza or in the Codex is now and then not the company's. Never a false error, nothing about saves or money.
- **What it does to an account:** six seeds with and without, all to Floor 10: buried mean 18.8 against 12.8, median 12.5 against 13.5. The mean is one account (61 against 19), and the reason is not known.
- 20 rules broken on purpose, 20 noticed. Seen in the real client at 1280x720 and partly at 740x360.
- **Weak:** six accounts are too few to call it harmless. A cruel Master was not measured. The company's story and her wishes are invented on placeholder names; the owner reads them before a release. Nobody has played it.

### Round 20, 30 December 2026: Floors 11 to 20
- **Ten floors, twelve new enemies, two bosses**, water and nest grounds with rules of their own (`core/combat/Lands.gd`, numbers in `data/floors_1_20.json`), ten things to find and a second closing page. Known floors keep their scenery: Floors 1 to 10 came out identical for 40 accounts before and after.
- **Measured with whole accounts, not with test squads.** Real accounts have forged gear, engravings and more stars, and the first numbers were far too easy: 0 to 3 dead in 58 first clears. Levels and strength went up and experience came down. After that, seeds 7, 9, 11 and 13: all reached Floor 20, 11 dead in 40 first clears of Floors 11 to 20, every first try won, nobody dead on 17 to 20. Floors 17 to 20 were then made 12% stronger.
- **Checks whose expectation changed, because floors were added and not to make them pass:** `x_frontier`, `x_live_cast`, `node5_tower`, `x_house` (figures with only a 3D body), `x_traces` (a second page).
- **Weak:** Hardcore and Unmeasurable are not measured up here. Nobody has played it.

### Round 21, 30 December 2026: the other stair
- **A second squad that really fights (item 9, `core/combat/OtherStair.gd`, `data/other_stair.json`).** From Floor 6, on Annihilation and Siege floors with three waves or more, the second party goes up the other stair or holds the portal. They have a whole fight of their own, are in the save, and can die there. Below half standing they fall back. Held, half of the floor's last wave never reaches the first squad. A quarter more pay. The page warns when fewer than four go.
- **Measured, 24 fights each on Floor 7 (`tests/StairTrial.gd`), won and dead a fight, one squad and then two:** level 15: 2 and 4.62, 4 and 4.21. Level 18: 6 and 3.96, 10 and 3.17. As first built the whole last wave went away, and level 15 won 12 and level 18 won 15: no choice at all, only the right answer.
- **Weak:** squads in these fights have plain gear and no plan, so only the comparison counts. The bot of the whole accounts does not use the other stair.

### Round 22, 30 December 2026: high stars, and a weapon that is somebody's
- **At five stars somebody names one condition (item 19, `core/hero/HighStars.gd`, `data/high_stars.json`)**, picked by who they are, and it never changes. The page says it and who breaks it today. Kept, they have one act of their own, once a fight. Broken, they still go, but the act sleeps, and it costs loyalty and strain.
- **A weapon becomes somebody's (item 20)** after three bosses in the same hand: a name, 6% power and 3% critical, in that hand only.
- **Measured, 30 fights each on Floor 7 at level 17 (`tests/StarTrial.gd`), won and dead a fight:** no high star 8 and 4.17, condition kept 13 and 3.27, broken 11 and 3.77. Good to have, not needed.
- **Weak:** measured on Floor 7 only. The plan said Floor 20.

### Round 28, 30 December 2026: a game server on this computer
- **The server plays every account along (item 7, `net/`, `docs/SERVER.md`).** A device does a command at once and sends it up. The server does the same with the same rules and compares a fingerprint of the whole account. If they differ, the server is right. Fights are sent as orders with their tick and fought again. A cut line stops the game and is tried again; in the Tower the server waits a minute and then plays the fight to its end. News is signed and arrives without a new app. Playing offline is as before.
- **On 127.0.0.1 only,** and the app refuses any other address: the line is not encrypted.
- **Found on the way:** honest fights were thrown out after a cut line, because the device reported its last order and not the end of the fight, and caught up in steps larger than the server takes. Fixed in the device, no limit loosened. When the branches were joined, the server did not know the other stair and refused every fight with two squads; now it does, and one is fought over the line in `x_server`.
- **Weak:** only this Mac was tested, so whether a phone or Windows fights to the same last number is not known. A lost code cannot be replaced. How many can play at once is not measured. What friends need before they can join is listed in `docs/SERVER.md`.

### Round 25, first part, 30 December 2026: Floors 21 to 30
- **Ten floors, twelve new enemies, two bosses, eight new bodies.** The White Road (21 to 25): snow in gusts that shortens how far people shoot, and cold that takes breath first. The Frozen Bastion (26 to 30): ice, where iron holds (`core/combat/Winter.gd`, `render/arena/WinterView.gd`, numbers in `data/floors_1_20.json`). Hearths, staffs and hot food are the answer, and people use them by themselves. Ten things to find and a third closing page.
- **Known floors did not move:** 100 fingerprints of Floors 1 to 20 are identical before and after, and so are the diaries of three whole accounts up to Floor 20.
- **Measured with whole accounts, Standard:** seeds 40, 41 and 42 cleared Floor 30 on days 87, 119 and 142, in 11, 15 and 11 tries, with 7, 14 and 10 dead on these ten floors. 25 of 30 first tries won. Seed 45 lost four strong people on 21 and 22 and was not ready for 22 again by day 134, when it was stopped.
- **Weak:** getting back up after losing the best people can take more than fifty days. Floors 25, 26 and 28 cost nobody. Hardcore and Unmeasurable are not measured. Floors 22, 24, 26 and 29 have not been looked at in the client. Speed on a phone is not measured.

### Round 24, 30 December 2026: a village
- **Whoever stops going up founds a house,** and others move in, up to twelve a house and 25 houses. A house is a name and a number: nothing to post, feed or build. It gives a tenth of a meal and one gold a day for each of them.
- **It answers to how the Master is spoken of.** Whoever puts people out and breaks their word sees it empty.
- **Now and then somebody of a house asks to come in,** at most one in nine days and only when a bed is free. They cost nothing, carry the name of the house and know its founder. When one dies, the house sends nobody for 20 days.
- **Seen in the base:** a lamp and a few things of a day in front of the small houses at the edge that somebody lives in. The page of all people has a line for each house.
- **Why not hundreds of people in full:** an hour of base life took 20 ms with 25 people, 41 with 60 and 136 with 120, and the longest 388 ms.
- **Weak:** the lamps are small beside the big buildings. What the village does to a whole account is not measured yet. The first settlement and hand-made bases have no small houses, so there it is only on the page.

### Round 29, 30 December 2026: seasons, and a ranking with real people on it
- **Four seasons** of fourteen days in the account's own calendar: The Long Dark, The Open Road, The Roll Call, The Low Bell. Each has two rules and a goal, begins only with a yes, and comes round again after a no. Keeping one pays no gold, gems or renown.
- **The ranking on a server** has the real accounts beside the invented Masters, by what the server worked out. Never an id, a seed or a code. The daily gold still goes by the invented ones.
- **The Crack, a first look:** a small drawing of another account's base. Nothing can be done to anybody from there. No contracts, trade or raids: those need both sides to be safe against cheating first.
- **The line speaks version 2:** server and app have to be renewed together.
- **Weak:** three automatic accounts that ignore seasons kept none of five; whether somebody who tries can keep one is not measured. No filter for rude base names, and nobody can report one.

### Round 23, 30 December 2026: what gold is for, and accounts that never got up again
- **Found with a diary of whole accounts** (`tests/ClimbRun.gd diary`): one account sat on Floor 18 for 170 days with 20 strong people and 160,000 gold. All of them had stopped going up, every bed was theirs, and only pairs of beginners went out and died. Gold was short until about day 75 and had no use at all after that.
- **Whoever stops gives up their bed** and stays, in a house of their own. By itself that was not enough: two of three accounts still stuck.
- **A patrol wears half as much as a new floor,** and whoever has stopped teaches: a quarter faster for each of them, at most double, for people under 60% of the best teacher's level.
- **Hired teachers** (The house, Rules): a level a night for whoever is far behind, for gold, up to 60% of what the next floor asks, eight people at most, never the last 4,000. One switch.
- **Whole accounts on Standard to Floor 20, before the teachers and after:** seed 1 never (84 dead by day 193) and day 73 with 53 dead; 11 day 64 and 41, day 55 and 20; 15 day 109 and 53, day 50 and 22. Seed 3 was last played before patrols changed: day 62, then day 35 and 9. Round 19 was joined in between, so not all of it is the teachers.
- **The harder two:** Hardcore day 91 with 53 dead and day 196 with 169. Unmeasurable day 31 with 8 dead, and one that lost five on Floor 20 on day 152 and had not come back by day 243, with 161 dead.
- **Weak:** two accounts a difficulty. An account that loses its best squad late can still need a hundred days. The bot always lets people stop, and turns the teachers on at 12,000 gold.

### Round 24, the plan (not built yet)
- **Measured first (`tests/CrowdTrial.gd`, this Mac, busy with other runs):** an hour of the base takes 20 ms with 25 people, 41 with 60, 136 with 120, the longest single hour 43, 111 and 388. The save grows from 133 to 567 KB. Hundreds of people simulated in full would stutter, on a phone more so.
- **It would also be the wrong hundreds.** Nobody is attached to 200 names, and nobody wants to look after them. So: the people one knows stay as they are, around thirty, and a village grows round them.
- **The village.** Whoever stops going up founds a house. Settlers join it because of who lives there and what is told of the Master (`Reputation`). A house is one line: who leads it, how many live there, what it gives. No beds, no posts, nothing to assign.
- **What it is for.** A little food and gold, and now and then somebody of a house steps forward with a name, a face and somebody they come from. When they die, that house loses somebody and says so.
- **Loss.** When the founder dies or is sent away the house goes on under somebody else, or empties. A cruel Master has an empty village.
- Seen in the base as lights and people further out, not as a list.

### Round 20, a second time: the Sunken Ruin, 30 December 2026
- Built on `main` while this one was built on `lobby-rings`. Not in the game, see `docs/DEPARTURES.md`. Its general parts are in: strikes, proposals of the officers, holding back, goals that change, sending in the second squad, protection from synthesis, watching a fight again.

### The stories of a world, 30 December 2026 (`core/world/Saga.gd`, `data/saga.json`, `tests/cases/x_saga.gd`)
- **Every world has a truth of its own**, from the seed alone: who brought its end on, why, what it cost, and who told it otherwise. What everybody believes is wrong. 300 seeds gave 300 truths.
- **Quests come out of it:** one long story of five steps and a short one for every land, carried by somebody of yours. Steps are done by playing on; only the end asks a question. If the carrier dies, whoever was closest takes it over.
- Seen on the World page, with a line on the Tower screen for what is done up there.
- **Limits:** 8 long and 10 short outlines, so two worlds can share an outline with other names, culprits and reasons. The truth does not yet change floors or enemies.

### The truth of a world in the Tower, 30 December 2026 (`core/tower/Keepers.gd`, `tests/cases/x_keepers.gd`)
- **Keepers:** whoever lied about the end pays nine people to stand on nine floors, the same ones for the whole account. Each comes by name instead of others worth as much, and leaves a page of the truth. Never on a boss floor, on a mission, or beside a Nemesis, a grudge or somebody left behind.
- **Marks:** two of the six kinds of elite carry the end of the world in name and numbers (Glass-Handed, Bark-Skinned, Hollow ...), fourteen in all.
- **How the long story ends counts:** said aloud, the keepers go home. Kept quiet, they stay.
- 24 squads with and without a keeper: 17 and 18 floors won, 36 and 32 dead.
- Only for accounts of one world whose Tower has its air. The fixed finds on the floors ("Why it fell") are the same in every world: they tell what the summoning did, not this world's own secret.

### Living worlds, 30 December 2026 (`docs/LIVING_WORLD.md`)
- **Every new world has a history** of 10 to 14 events with causes, five sides, liars and proof (`Annals.gd`). It decides what each floor was, who holds it, which marks and bosses are there, what the keepers guard and what the long story is about.
- **Told is not proven.** The World page keeps the two apart, and shows the gaps (`Lore.gd`).
- **Ten kinds of errand** come out of what is known (`Errands.gd`), at most two at a time, never sooner than three days apart. What you do with a page changes how five sides stand to you, and that changes their floors.
- **28 marks do something** instead of only having more health. Bosses have names, a side and a habit of their own.
- Fixed on the way: the map pins could overlap at 1280x720, and whole-account runs printed nothing since the last join.
- Accounts from before play as they did.
- Not there: sides that act without the player, and new maps, goals or bodies. The document says so.

### On a real tablet, 30 December 2026, on the branch `visual-overhaul`
- 28 to 60 pictures a second at home and in fights, measured on one tablet: `docs/DEVICE_PROFILING.md` has the numbers and what helped.
- One finger looks around; orders start on the squad or with holding still (`docs/DEPARTURES.md`, checks in `x_touch.gd`). Menus are no longer torn on an Adreno 825.
- Fixed before anybody met it: clothes still being made when the game closed kept it from closing.
- Touched in the friend's area, for speed only: `LiveFigures.gd`, `PortraitStudio.gd`, `TitleCast.gd`. Five portraits fetched the new way are the same to the last byte.
- 81 cases, 4,074 passed, 0 failed. No old check was changed.


### Minds that learn, 30 December 2026 (asked for by the owner), on the branch `visual-overhaul`
- People, squads, the house and the enemy change from what happens to them: `core/evolve/`, numbers and words in `data/ways.json` and `data/schools.json`, design and every measurement in `docs/EVOLUTION.md`, research in `docs/research/ai/`.
- Measured: one bred way of fighting won 228 of 360 unseen fights against 197. Learning alone: a small gain, probably real, not proven.
- `tests/Minds.gd` prints why anybody fights the way they do, out of a save. `tests/LifeTrial.gd`, `tests/WayTrial.gd` and `tools/dev/breed.py` measure and breed.
- A step of a fight takes about half of what it did; 18 fights on nine floors come out the same to the last decimal when nobody has learned anything.
- A question about patents for the owner: `docs/EVOLUTION.md`, 6.
- 82 cases, 4,164 passed, 0 failed. No old check was changed.

### Techniques, schools and word between Towers, 30 December 2026 (asked for by the owner), on the branch `visual-overhaul`
- People make up techniques out of what they have done, teach them, and what is taught is a school that can part and die out: `core/school/`, `data/forms.json`, `docs/SCHOOLS.md`.
- What enemies know can be given to another player as a code of 43 letters: `core/evolve/Rumour.gd`. No server needed; on a server it is a command like any other (`hear`).
- A trained network of 107 numbers leans squads a little: `core/evolve/Hunch.gd`, measured in `docs/EVOLUTION.md`, 8.
- `tests/Climb.gd` had been broken by a join earlier that day. It runs again, and `x_tools` now loads every trial and report.
- An enemy who saw a technique twice and got away brings it to that floor: `core/evolve/Stolen.gd`.
- **The crossbow hits harder** (attack 14, was 12). The same squads with only one weapon changed (`tests/ArmsTrial.gd`): it was the weakest of fourteen in 72 squads, and again in 144 new ones, 62 won against 85 with a bow and 94 with a sword. Now 76. The staff looked weak too, but the test gives it to people with no head for magic, so it was left alone.
- 100 cases, 5,428 passed, 0 failed, joined with the living worlds. No old check was changed for it.

### Floors to explore, 30 December 2026 (asked for by the owner), on the branch `visual-overhaul`
- 18 of the first 30 floors are open country, grown from (seed, floor): woods, crags, water, tracks, towns and what is left of them. Fog by eyesight, bands that live there, things to find, a map in the corner to point at. `docs/EXPLORING.md`.
- People snatch up what lies there when a fight goes wrong: `core/combat/Grab.gd`.
- **One fight in a hundred hung until its time was up.** Three causes were found by replaying the fights it happened in, and fixed; 432 new fights had none. A later batch showed a fourth, two people who took turns at being nearest to a chest behind a wall, and a fifth, somebody who froze a step from the fire with a corner in between; both fixed. `x_standstill` watches for it.
- Smaller faults from the same review: nobody starts a fight or ends a rush inside a wall; a place they are done with no longer holds the squad when it is pointed at; whoever found something is named even if they died; a page tells of the floor it lay on; a floor has one name, not two; a fight saved before the country was drawn anew still loads.
- Old checks changed: `x_lore` (an old account gets maps from its next door on, so it is compared with its own), `x_reserve` (grabbing now saves somebody who used to fall there, so it looks for a fight where somebody does).

### Promotion through their own past, 30 December 2026 (asked for by the owner), on the branch `visual-overhaul`
- One goes into the chamber through rooms out of their own past, and the Master holds the light: `core/hero/Depths.gd`, `data/depths.json`, `render/depths/DepthsView.gd`, `ui/overlays/DepthsPlay.gd`, checks in `x_depths`. What the rules are stands in `docs/GAME_OVERVIEW.md`, what departs from the document in `docs/DEPARTURES.md`.
- Whether the minigame is too easy or too hard was only tried by a scripted hand. **The owner has to play it.**
- Old checks changed: `node3_citadel` (somebody who fails is dead when the doors open, not when they close), `node8_9_client` (two new commands in the list).

### The teaser, 30 December 2026 (asked for by the owner)
- `tools/teaser/teaser.py` films real fights out of the game from a list of shots (`tools/teaser/teaser.json`), partly with a third-person camera close to one moment (`render/teaser/CloseUp.gd`), and joins them with sound. `film.gd -- find FLOOR SEED 1 STAR` lists moments worth filming. The camera changes nothing: every filmed fight is the real one tick for tick.
- The film itself is not in the repository.

### Three systems, 31 December 2026 (`docs/THREE_SYSTEMS.md`)
- **The sides act by themselves**, **people read the Master**, and **survivors tell a fight otherwise than it was**: `Moves.gd`, `Reading.gd`, `Accounts.gd`, with their words and numbers in `data/`.
- Eight accounts with and without: 0.49 and 0.48 dead per trip.
- Fixed on the way: `tests/Climb.gd` had not started since the last join. `tools/dev/cases.sh` now loads every script before the whole suite.
- 98 cases, 5,282 passed, 0 failed.

### Mornings with a reason, 31 December 2026 (`core/ai/Mornings.gd`, `data/mornings.json`, `tests/cases/x_early.gd`)
- Out of an unfinished draft of 29 December (`s-life`), built again on what is there now. Its lessons were left out: `Masters.gd` does that.
- Somebody goes to thank whoever got them out; if that person died of it, they say it to the lantern, and the wall says so. Whoever was hurt while another ran keeps away from them until they win a floor together. Every 14 days since a death people go to the lantern, fewer each time.
- Two hours of a morning, nothing to decide. In 42 test days it came four times, all of them thanks.

### Joined with main, and seven things to decide on a floor, 31 December 2026 (asked for by the owner), on the branch `visual-overhaul`
- The three systems and the mornings from `main` are in. Both sides had given out stream numbers 69 and 70; those on `main` stay, techniques and word between Towers moved to 73 and 74.
- One check from `main` changed (`x_early` was put right there in the meantime): `x_accounts` waits as long as a fight can last, because open country takes longer to cross.
- The design of the seven, with what was read for it: `docs/MECHANICS.md`.
- **Camp**: `core/combat/Camp.gd`, numbers and lines in `data/mechanics.json`, checks in `x_camp`. In 144 fights each with and without: lit in 39 of 100, wins +0.01 +- 0.01, deaths -0.02 +- 0.04, 3 seconds longer.
- **Left behind** (`Cache`): supplies or a warning for the next squad on that floor. **Taken, not dead** (`Taken`): seven days to fetch somebody who was dragged off. In 477 simulated trips the first version never happened once, because it needed an open portal. Now it also happens far from all the others and to one of a squad nobody came back from: 6 in 300 trips, all fetched, before the odds were raised once more.
- **The land as a weapon** (`Ground`) and **moves for two** (`Pairs`). In whole playthroughs with six seeds, both together with the three above changed nothing one could measure: deaths per trip -0.01 +- 0.07, highest floor -0.5 +- 1.7.
- **Something else up there** (`Surprise`): 72 fights each way, wins +0.02 +- 0.03, deaths -0.19 +- 0.12.
- **Words first** (`Parley`): 120 fights each way, wins +4.2 +- 2.5 points, deaths -0.09 +- 0.11. The simulated player nearly always pays, so scaring and talking are hardly measured.
- Beyond the seven: **last wishes** (`LastWish`) and **what goes into the pot** (`Pot`). Neither has been measured on its own.
- All of it looked at in the running game on a computer screen. Not on a phone, and no person has played it.
- Random streams given out: MOVE 69, ACCOUNT 70, MAP 71, PLACE 72, FORM 73, RUMOUR 74, CACHE 75, GROUND 76, PAIR 77, PARLEY 78, SURPRISE 79, WISH 80, TAKEN 81. The next free one is 82.
- Open country against the strips, eight accounts each, the same seeds, 40 trips: highest floor +1.5 +- 2.7, deaths per trip -0.04 +- 0.06, level after 30 trips +2.6 +- 6.2. An earlier note that open country is easier came from too few runs. Nothing was changed for it.
- After a second round of measuring (480 single fights with squads too weak for the floor, 82 taken): being dragged off away from the others is rarer again (0.45), a floor that is won always gives back whoever was held there, and switching a mechanic off no longer strands somebody. Left supplies last longer, because in 27 cases the next squad found 2 whole and 3 robbed.
- Not begun: vows, trouble at home after a breakthrough and a way back that hurts.

## The Chronicle Mesh, first part (31 December 2026)

What happened is written down once (`core/mesh/Deeds.gd`), what each person holds of it lies beside it (`core/mesh/Minds.gd`), words and numbers in `data/mesh.json`, checked by `x_mesh`. Deaths and rescues keep their versions in `Witness`, so nothing is kept twice. Stream MESH 86. The audit it rests on is `docs/AUDIT.md`.

- Written down: fights won and lost, deaths, rescues, bosses, refusals, people taken and fetched or too late, killers that got away and were beaten, last wishes, the Master's word, synthesis, chamber, altar, examples, everybody who leaves, retirement, promotion, revolts, moves for two, schools.
- Mended on the way: two who fall in one fight no longer mourn each other or take up each other's goals; only those within nine metres saw a death; what somebody had on them comes back from the chamber.
- Not there yet: a page for it, views that move loyalty and ties, investigations.
- Floors 31 to 100 are planned by the owner. Nothing here is to need them.

## The rest of the directive, without new floors (31 December 2026)

Each line: what it is, where, and the test that holds it. Numbers and words are always in the data file named after it.

- **Asking and putting right** (`core/mesh/Inquiry.gd`, page `ui/overlays/MeshPage.gd`): people are asked what they hold of a deed, and a wrong belief can be answered with a piece of evidence. `x_mesh`.
- **Where a technique comes from, and lost schools** (`core/school/Origins.gd`): `x_origins`.
- **Living floors and their weather** (`core/tower/Wild.gd`, `render/arena/FloorWeather.gd`): what is hunted gets fewer, what is left alone comes back. `x_wild`.
- **Market** (`core/citadel/Market.gd`): prices, stalls and shops of the village, opened from the list of people. `x_market`.
- **What the Master gets good at** (`core/citadel/Mastery.gd`): seven crafts, each grown by doing it, no classes. `x_mastery`.
- **Chieftains that remember** (`core/tower/BossMemory.gd`), **what everybody wants** (`core/hero/Ambition.gd`), **trouble after a star** (`core/ai/AfterStar.gd`), **those who look on** (`core/tower/Watchers.gd`): `x_bosses`, `x_wants`.
- **A crack to another Master's yard** (`core/endgame/RiftRaidManager.gd`): a side door for one day, with people behind it. All of it comes from the seed, no other player is touched. `x_rifts`. 72 raids without orders: 68 won, 42 dead.
- **The Book of Reverse Heaven** (`core/endgame/ReverseHeavenQuest.gd`) and **the door on Floor 30** (`core/endgame/LastDoor.gd`): `x_ending`.
- **The island moves** (`core/citadel/Course.gd`): `x_course`.
- **Vows, the way back, echoes of bosses, side rooms**: `docs/MECHANICS.md`.
- **An old test that changed**: `node10_gates` held rifts and the Book to being locked. They are in the game now, so it holds them to being out of reach of a new base.
- **The server** did not know seven of the newer commands, so they would have been turned away online. `net/CommandGate.gd` has them now.
- **Measured**, eight accounts, 40 trips each, the same seeds, everything from the market to the rifts against the version with only the living floors: trips won .97 against .95 (+.03 +- .01), highest floor +3.6 +- 1.75, deaths a trip -.08 +- .06. A little easier, about what the living floors had cost, and left as it is. An earlier run of this comparison was thrown away: all eight accounts had been given the same seed.
- **Measured again** with the moving island, vows, the way back, echoes and side rooms, the same eight accounts: highest floor -5.3 +- 2.1, deaths a trip +.08 +- .05, trips won -.02 +- .02, five more patrols in 40 trips. That takes back what the round before had made easier; left as it is. Which of the five does it has not been measured apart.
- **Found by that run**: a band that walks and was joined by animals of the living floor could never appear, and threw an error each time the squad came near. In one account of eight. No test had met it; `x_explore` holds it now.
- **Not known**: how the Book, the ending, the moving island and the side rooms feel. Nobody has played them. How often watchers and trouble after a star really come up has not been counted. Nothing was run on a phone.
- Random streams given out: VOW 82, WAYBACK 83, ECHO 84, TESTROOM 85, MESH 86, LOST 87, WEATHER 88, WATCH 89, RIFT 90, COURSE 91. The next free one is 92.

## Fewer stupid moments (31 December 2026)

The owner said the AI was stupid, in everything. So it is counted now: `tools/dev/dumb.sh OUT` plays 48 fights on eight floors and adds up what looks stupid (`tests/DumbRun.gd` says what each word means), and `tests/LobbyLog.gd` writes down people's days at home. `x_wits` fails when it gets as bad again.

- **In a fight** (`core/combat/CombatSimulator.gd`, `SquadMind.gd`): people stand their ground between blows, get out of a marked place and stay out, back off in one go instead of half steps, go round a fire on one side, share out ordinary enemies, stay with the one they began, hit whoever is in reach on the way, and archers come round the corner to see. What the Master ordered comes before all of it.
- **At home** (`core/ai/LobbyLife.gd`, `LobbyUtilityAI.gd`, `core/hero/Nature.gd`): three new things to do, something of their own, a hand for whoever works, and a look round. Everybody tires of one thing for the day. Whoever finishes something starts the next, and nobody finishes a carving asleep. Two enemies and a finished goal are told about in more than one way.
- **Measured**, 48 fights that were not looked at while working on it, build 18 against this, our people, a minute and head: sudden turns 12.5 > 4.1, seconds against a wall 2.4 > 0.7, seconds in a crowd on one enemy 24.2 > 12.0, jumping to another enemy 5.0 > 4.1, heavy blows taken though they could be seen coming 29.5 % > 20.5 %. Not better: seconds idle with an enemy near 0.6 > 0.9 (in the 48 it was worked on with, 1.5 > 0.8), archers with somebody on their toes 0.9 > 1.3. Won .92 and .92, dead a fight .62 > .48.
- **Difficulty**, eight accounts, 40 trips each: highest floor +0.1 +- 2.1, trips won .95 and .95, deaths a trip -.10 +- .06. No harder, no clearly easier.
- **At home over 14 days**, 16 accounts: friendships 4.9 > 4.4, hours of practice 682 > 634.
- **Found on the way**: a trace of a lost school and a tablet found on a floor were written under the same name in the report, so the page after a fight could stop half way when there was the one and not the other. Build 18 has that. They have a name each now, and `x_origins` asks for the new one. People on strike could still go and drill for themselves; they do not any more.
- Not known: how it feels. That takes somebody playing it.

## After build 19 (31 December 2026)

- **Archers** back away from whoever stands next to them, not only from whoever they are shooting at, and they go towards a friend with a blade, who takes the enemy off them. Seconds with somebody on their toes, a minute and head: 1.3 > 0.8 on one set of 48 fights, 1.1 > 0.8 on the other. Won .94 and .83, as before.
- **The truth travels** (`core/ai/Witness.gd`, `Accounts.gd`): when it comes out that a death was not the Master's fault, only whoever was in on it knows. At supper each of them tells one other, friends first, and nobody takes it from somebody they cannot stand. Until then the rest go on blaming the Master, and tell it wrong to others. Before, everybody knew within the hour. `x_accounts`. How often it comes up in a normal game has not been counted.
- **Sides are made of people** (`core/world/Holdings.gd`, numbers under "keep" in `data/moves.json`): each has people and stores. Its home and the floors it holds feed it, people eat, and how strong it is is how many it has. Taking a floor costs both sides people and takes a third of the loser's stores. Between harvests a home feeds less than half, not everywhere at once. Whoever has signed with the hungry shares; otherwise some leave for where there is bread; and the hungry take floors, rob carts and sign things sooner. Fights on a side's floor cost it a few people. The World page says how they are doing, and the Master can send food (`send_food`), which the hungry remember best. Older saves go on from the strength a side had. `x_holdings`.
- **Measured**, twelve worlds, 200 days: 102 people on day 1, 128 on day 100, 128 on day 200; hungry on 4.3 % of the days, nine on end at most, in eleven of twelve worlds at some time; no side ever has more than four fifths of everybody. The sides do about as many things as before (22 in 120 days, 23 in build 18).
- **Found by an old test**: in the moment a squad came in sight of a band, it could still light its one fire of the floor, and the band put it out at once. Now it is told that somebody is near. `x_camp`, whose quiet moment had such a band standing in it and is really quiet now.
- **High and low ground** (`core/combat/Heights.gd`, `Wilds.raise`, numbers under "heights" in `data/floor_maps.json`): the open floors have hills up to two metres, from a stream of their own, so nothing else about a floor moved. Water lies lowest and houses stand level. A blow or arrow from above does up to 12 % more and from below 12 % less, for both sides, uphill is up to a quarter slower, and archers and casters go up a rise close by between two shots, when they keep their shot and no blade is near. Slopes are darker and barer, the maps are lighter where it is high, warnings and rings lie on the slope, and a tap finds the hill it lands on. A fight that began before this goes on without it, and is watched again without it. The strips and the boss floors are level. `x_heights`; `ArenaShots ... slope` takes a picture of a wide warning on the steepest place.
- **Measured**, 48 fights with and without hills: won 96 % and 94 %, dead a fight .56 and .54, 129 and 130 seconds; 19 % of the open ground lies above 0.8 m, the steepest slope rises 1.1 m a metre.
- **Over whole accounts**, eight of them, forty trips, with and without hills: highest floor +1.8 ± 2.0, won 97 % and 96 %, deaths a trip −.07 ± .05. The hills make it no harder.
- **Seen for the first time**: the side room, the echo at the door and the way home were photographed. The question on the way home stood over one of the buttons and let the speech behind it through; the small orders now make room for it. Dust was white in the dark and takes the colour of the ground now, a little darker.

### How often things happen, 31 December 2026

Fifteen Standard accounts played by the computer, forty trips each, 580 trips in all (`tests/Climb.gd`, which counts everything now).

- **In every account:** ambushes, refusals, bonded strikes, watchers, rifts, stories, the travelling truth, parleys, side rooms, the way home, surprises. An echo at the door came in 6 of the 7 accounts it was counted in.
- **Rare, and meant to be:** a revolt or a mutiny once each, a last door once, somebody taken about once an account.
- **Vows were lopsided:** 21 in 263 trips, 18 of them the same one, because a gentle nature is a reason every single morning and a death or a rescue only for some days. What has happened to somebody goes first now, and is sworn on more mornings (`fresh` in `data/mechanics.json`).
- **Dead outside a fight:** friends sit at the wall for whoever stayed in the chamber, at the altar or up there with those who took them, and what they left undone stands on it. The Pad and the example stay as cold as they were meant to be.
- The wall keeps by whose hand somebody ended beside the words, so nothing hangs on an English sentence any more. Old saves are still read by their words.
- Whoever goes into the burning house is remembered for it: the deed had its words and was never written down.
- `x_standstill` counted a question to the Master and a camp fire as standing about. It leaves both out now.

### The other Masters feel it, 31 December 2026

Their renown was a function of the day and nothing else (`core/endgame/RivalLife.gd`, words and numbers in `data/rivals.json`, "life", case `x_rivals`).

- A rift won against them costs them renown, more for every one of their people who died in it; one they hold gives them some. Whoever you send away makes them stronger, and is missed when they come home.
- Whoever you pass on the board sleeps on it and does what somebody like them does: the Tyrant opens the purse, the Grinder has fewer people in the morning, the Tactician asks for diagrams, the Purist sends a basket. Once in three weeks for each, and it only ever moves their own renown.
- What the others did was worked out all along and shown nowhere. It stands on the ranking page now ("Lately"), what concerns you in gold.
- Everything is worth so many of their own ordinary days, so that it weighs the same for the first and the last. Kept in the save; an old one has a board as before.
- **Vows, counted again** on the same seven accounts: 14 of the gentle kind, 13 to stand by somebody and 1 to bring everybody home in 280 trips, where it was 18, 3 and 0. The one against draughts was not seen. A rescue older than twenty days is no reason any more, which is not in that count.

### Somebody sits with the hurt, 31 December 2026

A friend, or whoever the hurt one once pulled out, gets up early and sits with whoever lies there badly hurt ("sit" in `data/mornings.json`, case `x_early`). Nobody sends them. It eases both, brings them closer and takes about two hours off the wound. Two such visits a morning at most, and for the same person every third day. Strangers do not come.

### Three more things nobody sent them to do, 31 December 2026

Also mornings (`data/mornings.json`, `core/ai/Mornings.gd`, case `x_early`), each out of something that happened the day before, and once.

- Two who found out something together ("found" in the Chronicle Mesh) try it again in the yard.
- Whoever lost a floor, or won one that cost somebody, asks their teacher or a friend with three trips more what should have gone differently. One of them a morning.
- When something new has been built, whoever has been here longest goes to look at it.
- **Counted before these three were in**, seven accounts, 280 trips: friends sat with the hurt 12 times, in 6 of 7 accounts; vows 15, 13 and 0 of the three kinds seen before.
- **Counted with them in**, seven other accounts, 273 trips: practised 31 times, looked at a building 10, asked for advice 8 (in 5 of the 7), sat with the hurt 7. Advice was never asked for at first, because only a lost floor counted and nearly all are won; then once, because whoever had been there could not be asked and the most seasoned nearly always had.
