# First Expedition: the whole game in one document

State of 29 December 2026: version 0.2, build 14, plus the unpublished base generator (marked **new, not published yet**).
Tables marked ▸ were written by a script straight from the game's data files, so the numbers are what the game uses. The rest was written from the code and the project's documents.

**How to read the marks.** No mark: built, with tests. **Planned**: decided or wanted, not built. **Weak**: built, and known to be thin or unproven.

## Contents
1. What the game is · 2. A day of play · 3. The world and its seed · 4. The base · 5. Summoning · 6. A person · 7. Feelings and refusal · 8. Life in the base · 9. Skills, weapons and roads · 10. Growing stronger, and what it costs · 11. The Tower · 12. Fighting · 13. Enemies · 14. Wounds, death and memory · 15. Economy · 16. Other Masters · 17. Screens and controls · 18. Art direction · 19. Sound · 20. Technology · 21. What is missing or weak · 22. Numbers at a glance

## 1. What the game is

| | |
|---|---|
| Name | First Expedition (a placeholder, like every name in it: the client "Hearth & Daughters", the fairy "Wick", the settlement "Lamptown") |
| Kind | Colony management and autobattler, seen from above at an angle (2.5D) |
| Platforms | Made for phones in landscape. Test builds exist for macOS, Windows and Linux. Never run on a phone |
| Engine | Godot 4.8, typed GDScript, Mobile renderer, no add-ons |
| Players | One. Later on a server that owns the account (planned) |
| Money | No real-money purchases, on purpose |

**Premise.** You are the Master behind a phone client. You summon people out of a dying world. They are not collectible cards: each of them exists once, had a life before, and has an opinion of you. You house them, train them and send five at a time into a Tower. You give orders; they decide whether to obey. The dead stay dead.

**The feeling it is built for is attachment and loss.** When two solutions are equally good, the one that makes a person easier to recognise or harder to forget wins.

**Pillars**
1. People before units. No two alike in face, past, habits or temper, and no duplicates to merge.
2. Orders are requests. Refusal always comes with a reason you can read.
3. Loss is permanent, and always explainable. The game never kills somebody for a reason the player cannot see.
4. No cheating chance. Everything is decided by the seed; closing the app changes nothing.
5. Little micromanagement. People run their own day; you decide the things that matter.
6. The client is cool and exact, the world is warm and worn. The distance between the two is the story.

## 2. A day of play

1. **Dawn.** One in-world day is 8 real hours (1 real hour = 3 in-world hours). At 6:00 the bills are paid, promises come due and, on some mornings, there is one decision to make.
2. **The base.** Summon, place people at posts, build, forge, give gifts, look after the wounded.
3. **The expedition.** Choose a floor or mission, five people, a leader, a formation. Whoever refuses says so here.
4. **The Tower.** The fight runs by itself in real time. You spend Command Energy on orders.
5. **Coming home.** A page of paper for each dead person first, then everybody else and what came back.
6. **Afterwards.** Funeral or a few words or nothing. Wounds, grief, stories that go round, friendships.

Time goes on while the app is closed, up to 24 real hours (three in-world days). Nothing irreversible happens to anybody without you: what went on at night is told in the morning.

**The first minutes.** The title screen offers a newcomer Begin, Choose a world, News and Settings. Then the first person is summoned, and the fairy introduces the buildings one at a time as they become useful. If none of the first four people can support others, the fifth can.

## 3. The world and its seed

**One seed is one whole world.** Everybody an account ever summons comes from that world. There is no list of worlds: each is put together from the seed, and there are 2^64 seeds. 20,000 seeds in a row gave 20,000 different worlds.

A world consists of:
- a language of its own, from which every name of a person, town and land is made;
- 14 kinds of ending with 20 ways it went on: abyssal rift, dragon civil war, eternal blizzard, clockwork plague, mana drought, celestial harvest, rising tide, long night, glass sickness, walking woods, forgetting, returned dead, hollow king, ash rain;
- 4 to 6 lands out of 18 kinds (Coast, Uplands, Plain, Forest, Fens, Marches, Crownlands, Isles, Valley, Steps, Lakes, Moors, Gorge, Ruins, Orchards, Frontier, Harbours, Barrens), each with one of 25 things it is known for;
- 34 to 60 towns. People from the same town are compatriots;
- magic and its price, a greeting, a custom for the dead, a thing nobody does, a crown, and two sides of its last quarrel;
- leanings: some habits, trades and weapons are commoner there.

**The end walks across the map.** Between day 20 and day 400 the towns fall one after another, land by land. People hear when their town is gone. The Archive's World page shows what still stands and who is from where.

**What cannot come back and what can:** no two worlds were alike in 600 compared in detail. Themes do repeat, because there are 14 endings and 18 kinds of land.

### What happened to a world (new, not published yet)
Every new world has a history of 10 to 14 events that lead to its end: who found something, who took it, who died of it, who hid it. Five sides took part, and some of them lie about it. Each floor of the Tower was a place in that history, so the history decides who holds it, which marked enemies and bosses wait there and what lies along its edge. People at the base ask for things because of it, and what you do with the truth changes whose floors get harder or easier. All of it: `docs/LIVING_WORLD.md`.

The five sides also act by themselves: they take a floor, burn a place, make peace, break it, or send help. A few of these stand on the map for some days, and winning that floor stops them.

### The Master is watched too (new, not published yet)
- **They read you.** People keep count of what you do: whether you pull them out, wait at the portal, look after the wounded, keep your word. What they are sure of changes how they fight, and some act on it before you decide. You can prove them wrong.
- **Only witnesses.** You see every fight, they do not. Now and then a survivor tells it otherwise than it was. You can say so, speak to them alone, or let it stand and carry it with them.

All of it: `docs/THREE_SYSTEMS.md`.

### How hard a world is ▸
The seed decides it. An account that lets the world decide sees "???" until Floor 1 is cleared. A player may also choose.

| Rank | Share of seeds | Pay for first clears | What the client says |
|---|---|---|---|
| Standard | 60% | x1 | It is an ordinary world. That is what the client calls it. |
| Hardcore | 30% | x1.25 | Things are stronger here than the client let on. It pays a quarter more for every new floor, and does not say why. |
| Unmeasurable | 10% | x1.5 | The needle went round and did not stop. It pays half as much again for every new floor. Somebody expects you to need it. |

Enemies are 25% stronger on Hardcore and Unmeasurable. On Hardcore the fairy says only the first thing she knows about a floor, on Unmeasurable she keeps it to herself.

## 4. The base

### 4.1 The place itself
Three round wards, each higher and better kept than the one below, joined by stairs. The people see who lives where, and so do you.

**The original base** is a floating rock with five round walled wards: three lived in, two in ruins. Two further fixed bases followed, "Stillwater" (a lake) and "Cinder" (a volcano). Published build 14 gives new accounts one of those two, which is why it always looked like the same two places.

**New, not published yet: every seed makes its own base.** It is put together from the seed and from the world its people come from, so a place of drowned harbours has piles, planks and roofs in the water, and one of the endless winter has drifts and pines.

| What varies | Out of what ▸ |
|---|---|
| Where the wards lie | one of six plans: terraced cliff, archipelago, spiral crater, split ridge, sunken bastion, outworks. A step up is 2.5 to 5.5 m |
| Shape of a ward | eight, lobed, round, six, torn, twelve (torn and lobed are irregular outlines) |
| Where each building stands | computed and turned by up to 35 degrees, with eight open plots; every plan is checked for overlap, stairs, edges and a way 2 m wide to each door |
| What is underneath | water, cracks, cloud, drift, stars, meadow, streets, plates |
| What holds the wards up | piles, rock, legs, stack, column, trunk |
| Land it is made of (floor, wall, plants, houses) | Coast, Uplands, Plain, Forest, Fens, Marches, Crownlands, Isles, Valley, Steps, Lakes, Moors, Gorge, Ruins, Orchards, Frontier, Harbours, Barrens |
| Middle of a ward | fire, garden, mosaic, pool, runes, sand; cistern, crystal, pit, planter, statue; bell, crystals, dome, fire, statue, stone, tree |
| Small houses | gable, round, tent, tower |
| What stands around it | caps, crystals, graves, pines, reeds, ribs, roofs, shards, spires, stacks, towers, trees |
| One landmark seen from everywhere | arch, bell, door, hands, lighthouse, moon, obelisk, ribcage, ship, statue, tree, wheel |
| Air | ash, dust, embers, leaves, motes, petals, snow, steam |
| Light | sky, wash, saturation and lamp colour from the seed (10 lamp colours) |
| Name | from the world's own language and what the place stands on |

**The ground matters.** Each base is good at one thing and bad at another. The land decides the first, the ending the second. ▸

| Kind | Good ground | Bad ground |
|---|---|---|
| food | x1.2: The soil still grows things: cooks make a fifth more. | x0.87: Little grows here now: cooks make an eighth less. |
| build | x0.85: There is good timber and stone at hand: building costs 15% less. | x1.12: Everything to build with has to be hauled in: building costs an eighth more. |
| dig | x1.25: The ground is loose and full of old walls: digging goes a quarter faster. | x0.87: The ground fights back: digging goes an eighth slower. |
| heal | x1.2: The right herbs grow wild: wounds close a fifth faster. | x0.87: The air is bad for the sick: wounds close an eighth slower. |
| rest | x1.12: Nights are quiet: people sleep off more. | x0.92: Nobody sleeps well here: people sleep off less. |
| learn | x1.15: People drilled here for generations: the yard teaches 15% more. | x0.9: Lessons do not stay in the head here: the yard teaches a tenth less. |
| mend | x1.25: There is ore under the floor: the smithy mends a quarter faster. | x0.85: Metal does not last here: the smithy mends 15% slower. |

Some places have a rule as well: "Here, people who grieve for the same one find each other at supper", or "Nothing stays hidden here past one night" (what somebody hides comes out by morning).

Checked so far: 500 seeds in a row, every plan valid and all six kinds among them. **Limits:** always three wards, no forts underground or built straight up; inside, the buildings are the same models in local materials. Nine automatic accounts on such bases all reached Floor 10 and buried 9.6 people each on average, against 7.6 before; that difference is within luck.

Accounts from before keep the base they have.

### 4.2 The three wards ▸

| Ward | Beds | Rest | Loyalty a day | Extra upkeep a day |
|---|---|---|---|---|
| Lower Courtyard | 20 | x1 | +0 | 0 gold |
| Middle Terrace | 6 | x1.1 | +0.5 | 10 gold |
| High Keep | 5 | x1.2 | +2 | 30 gold |

Who sleeps where is seen by everybody. The better ward heals and pleases more, and those below notice.

**Won back, not given.** In a base with a plan of its own the two upper wards start as ruins, and somebody has to be sent to work there.

| Ward | Needs | Costs | Work |
|---|---|---|---|
| Middle Terrace | base level 3 | 2,500 gold, 6 scrap | 24 hours of one person |
| High Keep | base level 6 and the Middle Terrace | 6,000 gold, 14 scrap | 48 hours of one person |

Proud, ambitious, quarrelsome and grumbling people lose a point of loyalty a day while somebody with fewer stars sleeps above them. Loyal and stoic ones do not.

### 4.3 Buildings ▸

| Building | Ward | Levels | Build | Upgrades | What it does | Opens |
|---|---|---|---|---|---|---|
| Barracks | 1 | 4 | free | 3000, 6000, 9000 | A bed for everyone, as long as you stop at the number of beds. Each level adds four. | there from the start |
| Summoning Plaza | 1 | 3 | free | 4000, 8000 | Where recruits arrive. Level 2 tells you one thing about them that they would rather keep. Each level takes 5% off a summon. | there from the start |
| Training Yard | 1 | 5 | free | 1500, 3000, 4500, 6000 | Weapon practice and duels. A 3-star or better doubles what rookies learn. | there from the start |
| Memorial Archive | 1 | 3 | free | 2000, 4000 | Each enshrined weapon cuts grief by 5%. Each level adds five places on the wall. | there from the start |
| Mess Hall | 2 | 5 | free | 2500, 4000, 5500, 7000 | Cooks turn gold into rations. The cots at the back heal the injured faster. | there from the start |
| Smithy | 2 | 5 | free | 3500, 5000, 6500, 8000 | Forges, repairs, and makes braces for broken limbs. | there from the start |
| Synthesis Pad | 2 | 1 | free | none | Feeds one hero to another. It cannot be undone. | there from the start |
| Promotion Chamber | 3 | 1 | free | none | One goes in, through their own past. You hold the light. | there from the start |
| Woodworking and Alchemy | 2 | 5 | 3500 | 3500, 5000, 6500, 8000 | Bows, shield sets, barricades and potions. It needs a pair of hands in it. | 5 people or Floor 2 cleared |
| Composition Altar | 2 | 5 | 4000 | 4000, 5500, 7000, 8500 | Fire, water and wind go in. An Attribute Stone comes out, most of the time. | 1 thing found or Floor 2 cleared |
| Vanguard Quarters | 3 | 3 | 8000 | 9000, 12000 | Five private rooms a level. Better sleep, and two more points of loyalty a day. Everyone below can see the windows. | 1 person of three stars and 8 people or Floor 3 cleared |
| Sparring Arena | 3 | 5 | 6000 | 5000, 6500, 8000, 9500 | Formal one on one bouts. They settle quarrels and show what someone has been hiding. | 1 person of three stars or Floor 3 cleared |
| Tactical Post | 3 | 5 | 7500 | 6000, 7500, 9000, 10500 | Draw the plan before the door opens, and practise it against a floor that cannot kill anyone. | 1 person lost and Floor 1 cleared or Floor 3 cleared |
| Gifting Pavilion | 3 | 3 | 5000 | 5000, 7500 | The full gift catalogue. Small gifts can be bought without it. | 1 person lost or Floor 3 cleared |

- Buildings are drawn in three states: staked-out ground, built, and improved (each level adds something you can see).
- What is bought goes on one of eight open plots, chosen by number. In older bases, pairs of plots can trade places instead.
- **Neighbours ▸**, by the way one walks: Smithy and Workshop (repairs 15% quicker, 10% more made); Mess Hall and Barracks or Quarters (a fifth of the meal hour is rest); Memorial and Plaza (new arrivals +5 composure, grief 10% shorter); Yard and Arena (15% more learned from bouts and lessons).
- Two buildings in each seed cost 30% less, because their plans were found.
- A condition that was once met stays met; what is built is never locked again.

### 4.4 Ruins under the wards ▸

| Ruin | Ward | Cost | Work | What is known |
|---|---|---|---|---|
| Bloodline Altar | 1 | 1500 | 48 hours of one able person | Something under the courtyard hums when certain people walk over it. |
| Lost Guild Forge | 2 | 2500 | 72 hours of one able person | There is a chimney under the Middle Terrace, and it is older than the terrace. |
| Stasis Crypt | 1 | 4000 | 110 hours of one able person | Two doors, frosted from the inside. |

Up to three people can dig at once. The **Bloodline Altar** wakes or cuts Engravings (section 10). The **Lost Guild Forge** holds plates that teach the smithy a better version of a weapon. The **Stasis Crypt** holds two pods with people asleep since before; each needs 2 stones to open.

**House rules.** Once the High Keep stands, up to two hold at a time, each at least until the next dawn: *Strict rationing* (plates a quarter smaller, loyalty -1 a day), *No synthesis* (loyalty +2 a day, the Pad is closed), *Night watch* (no theft, desertion or duels after dark, sleep gives back a tenth less). They are on the back of "Who sleeps where".

### 4.5 The level of the base ▸
Counted only from what cannot be lost again: 3 points for a floor, 1 for a building level. Nobody's death lowers it.

| Level | Points | Gives |
|---|---|---|
| 1 | 0 | start |
| 2 | 4 | One more bed |
| 3 | 8 | Wages and coal cost 5% less |
| 4 | 13 | Two more places in the Memorial |
| 5 | 19 | The second patrol of a day pays a quarter more |
| 6 | 26 | One more bed |
| 7 | 34 | Summons cost 5% less |
| 8 | 43 | Wages and coal cost another 5% less |
| 9 | 53 | Two more beds |
| 10 | 64 | Three more places in the Memorial |

After Floor 3 the base can be named, until the next dawn. A name with somebody dead in it moves everybody who knew them.

## 5. Summoning
Two banners. The chances are always visible, to the hundredth of a percent. ▸

| World | Banner | Price | 1 star | 2 stars | 3 stars | 4 stars |
|---|---|---|---|---|---|---|
| Standard | Normal Summon | 1000 gold | 84% | 14.9% | 1% | 0.1% |
| Standard | Advanced Summon | 500 gems | 55% | 32% | 11% | 2% |
| Hardcore | Normal Summon | 1000 gold | 88% | 11.4% | 0.58% | 0.02% |
| Hardcore | Advanced Summon | 500 gems | 65% | 28% | 6.5% | 0.5% |
| Unmeasurable | Normal Summon | 1000 gold | 94% | 5.89% | 0.1% | 0.01% |
| Unmeasurable | Advanced Summon | 500 gems | 78% | 19.5% | 2.45% | 0.05% |

- The person is worked out from seed, banner and the number of the summon. What you did in between changes nothing.
- There are no duplicates and no pity counter: nobody comes twice.
- Fifteen in a hundred come from the town of one of the last dozen before them.
- The arrival is a moment of its own: the screen darkens, the light climbs one star at a time, and stops.
- **Desperate Levy:** when fewer than three people can fight and you cannot pay for a summon, one comes for free, so an account cannot get stuck.
- **One person in an account** has done this before and knows what a Master is. They can pass your orders on for 72% of the price, and give one themselves when you have no energy left (then 12 seconds of rest). **Weak:** too close to the novel that inspired the design; has to be reworked before a public release.
- Trades people arrive with ▸: 1 star: Farmer, Carpenter, Tavern Cook, Herbalist, Shepherd, Miner, Potter, Fisher, Quarryman, Reed Cutter, Poacher, Fairground Conjurer, Dock Hand, Pickpocket, Midwife, Doorkeeper, Bell Ringer; 2 stars: Frontier Hunter, Caravan Guard, Militia Spear, Hedge Mage, Pit Fighter, Sword Dancer, Wall Sentry, Night Courier, Barber-Surgeon, Gate Sergeant, Colour Bearer; 3 stars: Order Knight, Battle Mage, Siege Engineer, Guild Marksman, Court Enchanter, Blade Master, Court Physician; 4 stars: Knight Commander, Archmage.

## 6. A person

**Numbers.** Four abilities (strength, dexterity, intelligence, stamina) that grow with levels, and state: loyalty, stress, sanity, composure, fatigue, hunger, breath, health.

**Stars.** Rank from one to six (a seventh is planned). Level caps by star ▸: 10, 25, 45, 70, 90, 99, 99. Everybody has a hidden ceiling that nobody tells them, or you, about.

**What nobody rolls dice for later, because it follows from who they are:** a way of talking (blunt, careful, warm, dry), a habit, a favourite spot, a want that can clash with an order, a small thing they mean to finish, and their own way of mourning. One in four keeps to themselves and makes friends half as fast.

**A past.** ▸ One of these: **Orphaned** (lost everyone before the light came); **Mentor** (taught children who did not get out); **Deserter** (ran once, and has not forgiven it); **Buried** (spent two days under rubble); **Sole Survivor** (is the last of their village); **Oathbroken** (swore to hold a gate that fell); **Plague-marked** (nursed a town that died anyway). Some also have a secret, which is told once they trust you.

**Each past is a story of three mornings**, with two or three answers each (`past_...` in `data/events.json`).

**Memory of before.** It is sealed. As it opens they remember the place, then a person, then which side they were on. People who remember more ask more questions, so they obey a little less.

**What you know about somebody** is found out by watching: 20 hours in the yard show what they are like, 8 hours at a trade show how good their hands are. Undiscovered things are not shown; "something about them: steadier" is all you get.

### 6.1 Traits ▸
39 traits. 4 are only ever given by life. Everybody arrives with two that do not contradict each other: one for how they are in a fight, one for how they are at home.

| Trait | What it means |
|---|---|
| Protective | Stays with a wounded friend, even against orders. |
| Reckless | Feels less fear and takes more damage. |
| Cautious | Dodges well, and doubts risky orders. |
| Proud | Strong at full loyalty. Hates being shouted at. |
| Timid | Flees when panicked. |
| Stoic | Slow to stress. |
| Loyal | Gives the Master the benefit of the doubt. |
| Quick Study | Learns 25% faster. |
| Hot-Blooded | Hits harder, and everything gets under their skin. |
| Patient | Waits for the opening. Lands more critical hits, moves a little slower. |
| Light-Footed | Quick on their feet, and there is not much of them to hit twice. |
| Thick-Skinned | Takes less from every blow. Gets there last. |
| Tender-Hearted | Every kill costs them something. Makes friends quickly. |
| Cold-Blooded | Killing calms them. Few people sit next to them at supper. |
| Quarrelsome | Answers a blow with a blow, and an order with a question. |
| Competitive | Hits harder beside somebody stronger than they are. |
| Lone Wolf | Fights best when nobody dear to them is there to look after. |
| Needs Company | Steady beside a friend, uneasy without one. |
| Superstitious | Afraid of any floor where one of yours has died. Easy on the others. |
| Vengeful | In grief they go for the worst thing in the room. |
| Gallows Humour | Makes the others laugh at the door. The whole squad is steadier. |
| Grumbler | Complains about every order, and is hard to wear down. |
| Devout | Prays before the door and after it. Less afraid, and keeps their mind longer. |
| Homesick | Would rather be home. Much steadier beside somebody from the same town. |
| Ambitious | Obeys gladly as the leader, and less gladly behind one. Learns a little faster. |
| Tireless | Work tires them a quarter less. |
| Heavy Sleeper | Rests a third better, and is slow at everything before noon. |
| Night Owl | Works on after dark. Sleeps a little worse for it. |
| Big Eater | Hungry a third sooner, and has the body to show for it. |
| Small Eater | Needs a third less from the kitchen. |
| Perfectionist | Better work than anybody's, and it eats at them. |
| Storyteller | Supper is easier on everybody when they are there. |
| Gentle Hands | Wounds close a fifth sooner while they look after the cots. |
| Grateful | Remembers every kindness half as much again. |
| Grudge-Bearer | Remembers every wrong half as much again. |
| Unbowed | Was afraid once. It is hard to find what still frightens them. |
| Hardened | Has stopped counting. Killing costs them nothing now, and they hit accordingly. |
| Hollow | Lost too many. Very little reaches them any more, good or bad. |
| Disillusioned | Believed in you once. |

**14 pairs clash** (fear in one squad, slower friendship, strain at work): Reckless and Cautious; Cold-Blooded and Tender-Hearted; Grumbler and Loyal; Proud and Competitive; Quarrelsome and Proud; Hot-Blooded and Patient; Lone Wolf and Needs Company; Night Owl and Heavy Sleeper; Devout and Gallows Humour; Perfectionist and Reckless; Ambitious and Proud; Disillusioned and Loyal; Big Eater and Grudge-Bearer; Hollow and Storyteller.

**13 pairs suit each other:** Protective and Timid; Gallows Humour and Stoic; Gallows Humour and Grumbler; Storyteller and Homesick; Devout and Superstitious; Competitive and Ambitious; Tireless and Perfectionist; Grateful and Protective; Patient and Quick Study; Tender-Hearted and Gentle Hands; Loyal and Protective; Big Eater and Small Eater; Unbowed and Timid.

**14 ways a life changes somebody** ▸ (one person a day at most, ten days between two changes for one person):

| From | To | After |
|---|---|---|
| Timid | Unbowed | held x3 |
| Reckless | Cautious | wounds x4 |
| Tender-Hearted | Hardened | kills x40 |
| Gallows Humour | Stoic | friend died x1 |
| Stoic | Hollow | saw die x3 |
| Needs Company | Lone Wolf | friend died x2 |
| Lone Wolf | Protective | friends x2 |
| Proud | Grateful | saved x1 |
| Loyal | Disillusioned | loyalty under x25 |
| Disillusioned | Loyal | loyalty over x85 |
| Homesick | Loyal | loyalty over x85 |
| Quarrelsome | Patient | peace x1 |
| Superstitious | Devout | faced x1 |
| Vengeful | Cold-Blooded | kills x60 |

### 6.2 What they look like
A face is 50 genes, numbers from 0 to 255, worked out from the person's own seed. The same person always has the same face, also from an old save. A gene code is a short text that can be copied. Kinds of faces keep people from looking random: three grades (striking 30%, pleasant 50%, plain 20%) and several types for women and men. Hair has 14 cuts with variants. The figure in the field has the same hair, colours, scars and clothes as the portrait. **Players cannot design faces;** the tool for that is only for making the game.

## 7. Feelings and refusal

**Fear** (0 to 100) is worked out whenever it is asked for: more from stress, lost health, deaths seen and how terrible the enemy is; less from composure, focus and sanity. A friend within 4 metres takes 8 off.

**Obedience** starts at loyalty. Loyal people get 12 more, Cautious 8 less, Proud 10 more when they fully trust you and 8 less when not, and remembering the old life costs up to 18.

An order is judged like this:

| When | Answer |
|---|---|
| Fear at 70 or more and trust under 80 | Panicked |
| Fear above loyalty | Panicked, or Distrusts Master if composed |
| Somebody dear, or for Protective people anybody, is in need | Protecting Ally |
| The danger is more than 22 above their trust | Distrusts Master |
| Otherwise | They go |

Other reasons that appear over a head: Winded, Falls back, Sworn Enemy, Broken. At 95 stress or under 12 loyalty somebody will not go into the Tower at all.

**What they carry in with them** is listed before every fight in words: mourning, a debt to somebody who saved them, the floor where a friend died, a quarrel. The fight uses exactly the numbers behind those words.

**Memories.** Up to 8 per person, of 17 kinds, the lightest forgotten first.

## 8. Life in the base

**They run their own day.** Every in-world hour each person weighs what they could do and does the best: train, craft, cook, eat, rest, heal, talk, mourn, duel, brood, bring you a complaint, build, compose, dig, study, spar. A post makes its work more attractive but forces nobody: a starving smith leaves the anvil. You can give one order to everybody (train or rest), and overtime, which wears people out.

**Friendship** grows from working side by side (40 hours for a first friend, longer for each one after), from the same town, from pasts that fit together. **Rivals** carry the same weapon and make each other better; three formal bouts make friends of them. **Sworn enemies** are more afraid in one squad, and settle it by a duel, by your word or by holding together through two hard fights.

**Mornings.** 163 events ▸. At most one decision a day, about one in three days. Many belong to chains: what you decide on day 3 comes back on day 12, and it depends on your answer and on who is still alive. At most four stories are open at once. They cover refusals, mutiny, desertion, brawls, night duels, nightmares, homesickness, loans, letters, bread that goes missing, a stray animal, chalk marks for the dead, letters from other Masters. For three days after a death nothing light is brought up.

**Talk.** 119 short conversations ▸ of two to four lines between people who stand near each other, about things that really happened, in the way of their traits. 22 subjects, from a fresh death to supper.

**Master and pupil.** Somebody well ahead with the same weapon or trade starts to teach, on their own or because you ask. Lessons are at 8 and 9 in the morning. One technique can be handed on in 10 hours. If the teacher dies before half is shown it is lost; after half, the pupil can finish it alone or give up. A teacher who buries a pupil may refuse the next.

**Stories go round.** Everyone who saw a death or a rescue has their own version. It is passed on at supper and at funerals, changes a little each time, and what people believe changes how they take your orders.

**The fairy.** She advises, warns and comments. She has one of 5 quirks (counts everything, apologises for you, quotes the manual, keeps the gossip, hopes too much) and 5 sets of lines. She works for the client at first; after three floors or three weeks, some of what she says stops sounding like it.

**Gifts ▸.** Everybody has one of four tastes (Scholarly, Martial, Glutton, Pragmatic). Nobody says what they like; you find out by getting it right. The right gift gives its full loyalty, a near one half, any other a tenth.

| Gift | Price | Taste | Loyalty if loved | Pavilion level | Text |
|---|---|---|---|---|---|
| Honey Cakes | 250 gold | Glutton | 6 | none needed | Still warm. They will be gone before you have finished watching. |
| River Whetstone | 350 gold | Martial | 6 | none needed | Fine grained, and older than the sword. |
| Ink and Paper | 300 gold | Scholarly | 6 | none needed | Somewhere to put it all down. |
| Good Boots | 400 gold | Pragmatic | 7 | none needed | No holes. It is a longer list of virtues than it sounds. |
| Smoked Ham | 1200 gold | Glutton | 11 | 1 | A whole one. |
| Duelling Gloves | 1400 gold | Martial | 11 | 1 | Made for a hand that means it. |
| Star Chart | 1300 gold | Scholarly | 11 | 1 | Not their stars. They will notice that first. |
| Oiled Tool Roll | 1200 gold | Pragmatic | 11 | 1 | Everything in its place, and nothing missing. |
| Warhorse Statue | 5000 gold | Martial | 20 | 2 | Bronze, life size, and impossible to carry upstairs. They carried it upstairs. |
| Table for One | 150 gems | Glutton | 16 | 2 | Nine courses, and nobody asks them to share. |
| Sealed Library | 200 gems | Scholarly | 18 | 2 | Forty books from a world that no longer exists. |
| Deed to a Room | 150 gems | Pragmatic | 16 | 2 | Their name, a lock, and one key. |

## 9. Skills, weapons and roads
Skills grow by use; there is no skill menu. 18 basic skills with 10 levels. 14 kinds of weapon, each with two roads, and two techniques on each road. ▸

| Weapon | Who carries it | Attack | Seconds a blow | Reach | What they can do beyond hitting |
|---|---|---|---|---|---|
| sword | Warrior | 7 | 1.6 | 1.5 m | **Stand fast** (every 20 s): Calls every monster near them onto their shield for four seconds. |
| spear | Lancer | 8 | 1.9 | 2.3 m | **Sweep** (every 18 s): Throws back everything in front of them. In mud they stay down longer. |
| dagger | Cutpurse | 5 | 1.15 | 1.3 m | **Slip behind** (every 15 s): Gets behind an enemy who is busy with somebody else. |
| axe | Berserker | 12 | 2.35 | 1.6 m | **Crush** (every 18 s): One great blow that leaves the enemy reeling and breaks off whatever they were about to do. |
| bow | Archer | 7 | 2.0 | 8 m | **Pin down** (every 18 s): Nails an enemy to the spot and breaks off a heavy blow. |
| staff | Mage | 8 | 2.8 | 6.5 m | **Great fire** (every 20 s): Fire over a whole group of enemies. |
| hammer | Breaker | 16 | 2.6 | 1.6 m | **Ground blow** (every 20 s): Brings the hammer down on the floor. Everybody around loses their footing. |
| twin | Duellist | 5 | 1.45 | 1.4 m | **Flurry** (every 16 s): Four cuts before anybody has counted the first. |
| crossbow | Arbalist | 14 | 2.9 | 7 m | **Heavy bolt** (every 20 s): One bolt, through everything that stands in the line. |
| wand | Conjurer | 6 | 1.95 | 5.5 m | **Hold still** (every 18 s): A group of enemies stops where it stands. |
| fists | Brawler | 3 | 1.3 | 1.2 m | **Take hold** (every 16 s): Gets an arm round one enemy, who does nothing at all for a while. |
| satchel | Bandager | 4 | 2.1 | 4.5 m | **Everybody, here** (every 24 s): Something for everybody wounded within reach. |
| bulwark | Shieldbearer | 4 | 1.95 | 1.4 m | **Get behind me** (every 20 s): For four seconds everybody beside them takes 30% less. |
| banner | Bannerman | 7 | 2.1 | 2.1 m | **To me** (every 24 s): Everybody close hits 20% harder for a while, and whoever had lost their head finds it. |

**Classes of their own ▸** (they ask for a second skill and an ability):

| Class | Needs | What it does |
|---|---|---|
| Assassin | a dagger, Combat Instinct 4, dexterity 16 | Monsters look past them. Hits 35% harder on anything busy with somebody else. |
| Knight | a sword, Basic Shield 6, stamina 16 | Draws monsters to them and takes 8% less damage. |
| Priest | a staff, Focus 4, composure 60 | Mends the worst wounded person near them. |

**Roads ▸.** From level 2 of the weapon skill you may point somebody to a road; at level 4 they choose for themselves, by character first. The first technique settles it. Pointing against their leaning costs loyalty.

| Weapon | Road | Idea | Gives | First technique | Second technique |
|---|---|---|---|---|---|
| sword | The Wall | Behind the shield, and whoever needs it behind them. | Takes 4% less damage, and so do friends close by. | Sword-Shield Technique: Blocks can turn into an instant counter-slash. | Intermediate Sword Technique: One swing in three lands twice. |
| sword | The Open Blade | One opponent at a time, looked in the eye. | Hits 15% harder when only one enemy is close. | Answering Cut: What misses them is answered before it has gone by. | One Breath: The first cut at anybody fresh is a third harder. |
| spear | The Long Line | Nothing gets past the point, and nothing gets close. | Some thrusts push enemies back. | Braced Haft: Thrusts drive people back a step. The shaft takes some of what comes. | No Further: Whoever stands beside them takes 10% less. |
| spear | The Point | There is always a gap. It only has to be found once. | Ignores 8% of armor. | Pierce-Point Mastery: Thrusts ignore 40% of armor. | Through and Through: Hits 30% harder on anything already failing, and 10% on what leads them. |
| dagger | The Blind Side | Where nobody is looking. | Hits harder from the side and behind. | Phantom Step: Steps through the gap before it closes. Strikes from behind hit another 25% harder. | Nobody There: A quarter more from the side or behind, and more of it critical. |
| dagger | The Slow Cut | It does not have to look like much. | Cuts bleed for a little more. | Opened Vein: Cuts go on bleeding, for a third of what they did. | By Degrees: They bleed for more, and fall faster once they are failing. |
| axe | The Reaper | The more of them, the better it goes. | Hits 4% harder for each extra enemy close by. | Reaping Arc: Axe swings hit everything in front. | Harvest: Harder for every enemy close by, and a kill puts some breath back. |
| axe | The Feller | Big things first. The rest usually leave. | Hits bosses 8% harder. | Split the Grain: Ignores a quarter of armor, and shields give way 40% sooner. | Timber: Whatever is already leaning goes down a third faster. |
| bow | The Long Shot | From where it does not know there is a bow. | Hits 5% harder from far away. | Gale Sniping: Arrows pass through the first target. | Held Breath: More shots go where it matters, above all the first one. |
| bow | The Near Arrow | Close enough to see what it is thinking. | Stands close, and hits 20% harder there. | Quick Hands: One shot in four has a second right behind it. | Point Blank: A quarter harder up close, and it often stops them. |
| staff | The Pyre | All of it. At once. | Fire bursts a little wider. | Advanced Magical Formula: Fire bursts wider and hits harder. | Burnt Ground: What was on fire stays on fire, and a crowd burns better. |
| staff | The Lantern | A fire is also something to stand around. | Friends close by hit 4% harder. | Shared Flame: Everybody close to them hits 8% harder. | Nobody in the Dark: Those close to them fear less and take 8% less. |
| hammer | The Anvil | Let it come. Let it stop. | Takes 5% less damage. | Shake the Ground: Far more blows leave somebody reeling. | Not One Step: Takes 10% less. Everybody beside them takes 8% less. |
| hammer | The Breaker | Everything has been put together by somebody. It comes apart the same way. | Guards break a quarter faster. | Crack the Shell: Ignores a third of armor. Guards break half again as fast. | One Is Enough: 12% more power, and a quarter more on anything failing. |
| twin | The Storm | No beginning and no end to it. | Hits 4% harder for each extra enemy close by. | Both at Once: Three in ten swings land with both blades. | Whirl: Swings hit everything in front. |
| twin | The Mirror | One blade to catch it. One to give it back. | Dodges 4% more. | Catch and Return: Nearly half of what misses them is paid back at once. | Not There: Harder still to hit, and the answer is sharper. |
| crossbow | The Siege Bolt | Made for doors. Works on most things. | Hits bosses 8% harder. | Through Plate: The bolt ignores another 30% of armor and goes on into the next one. | Wall-Breaker: 10% more power. Guards break half again as fast. |
| crossbow | The Waiting Bolt | It has been loaded since this morning. | The first bolt into anybody is 15% harder. | First Word: The first bolt into anybody fresh is another third harder. | Reload on the Run: Quicker on their feet, and one bolt in four has a second behind it. |
| wand | The Cold Hand | Slower. Slower. There. | Slows more of what it touches. | Rime: A third more of what they touch is slowed. | Black Ice: Those already failing take a quarter more, and some just stop. |
| wand | The Spark | It wants to go somewhere. They only point. | 5% more critical hits. | Forked Light: One charm in four splits and strikes twice. | Storm-Glass: 10% more power and 10% more of it critical. |
| fists | The Iron Fist | Forward. | Hits 5% harder. | Body Blow: Nearly one blow in five takes the wind out of somebody. | Break the Stance: Guards break half again as fast. 12% harder on what leads them. |
| fists | The River | Be somewhere else, and take them with you. | Dodges 5% more. | Give Way: Half of what misses them is used against whoever threw it. | Current: Blows send people stumbling, and a kill puts some breath back. |
| satchel | The Needle | Slow hands, close work, and it holds. | Mends 15% more. | Steady Stitch: Whoever they have just bound takes 20% less for five seconds. | Not Today: Mends half as much again for somebody about to fall. |
| satchel | The Thrown Roll | There is never time to get there. | Reaches 2 m further. | Two at Once: Whoever stands beside the wounded gets half as much. | Quick Roll: Ready again a fifth sooner. |
| bulwark | The Roof | Room for one more under here. | Friends close by take 4% less damage. | Shield Over: Friends close by take another 10% less. | Wide Wall: Covers people 1.5 m further away, and takes 6% less themselves. |
| bulwark | The Door | They will have to come through here. | Enemies go for them more often. | Shut: Enemies who hit the shield are often left reeling. | Still Here: Takes 10% less, and what they stop is sometimes answered. |
| banner | The Song | As long as it is up, nobody is alone. | Friends close by are less afraid. | Low Voice: Their call also takes the edge off: 4 stress less for everybody who hears it. | Nobody Runs: Far less fear, and the banner reaches 1.5 m further. |
| banner | The Charge | Forward is also a direction to be safe in. | Friends close by hit 3% harder. | Behind the Colours: Friends close by hit another 6% harder. | One More Push: Their call lasts half as long again, and what is failing falls faster to them. |

**Techniques anybody can find ▸:** **Berserk** (Below half health: 35% more power, and wounds stop being frightening); **Indomitability** (Bare hands hit 80% harder, and a broken weapon is only a broken weapon); **Exceed** (Five levels past the limit. Watching a friend die no longer costs them their mind).

A technique needs its skills at a level and a deed, for example 40 blocks or 15 kills. It wakes in the yard or in the middle of a fight.

## 10. Growing stronger, and what it costs

**Synthesis.** One person is spent on another, for good. The host gets 35 to 60% of half the other's abilities, experience, part of a skill, and in 40% of cases a habit. The price is sanity (12, plus 4 per star of the one spent, 6 more if they come from different towns, 20 more if they were friends), stress, and panic in the whole base. From the same town it can end in Inherited Will, otherwise sometimes in Ego Fracture. The forecast is never a lie. It is confirmed by holding the button. The base remembers.

**Promotion.** To rise a star somebody needs the level, weapon skill 5 and 2 Attribute Stones, and goes into the chamber. Inside is black water without end, and on it, drawn in chalk, the places of their own past: the town they come from on an evening before it fell, what broke them (a ward with forty beds, a schoolroom, the gate they should have held), and what the Tower added since, with the real people in it. Whoever they watched die stands there as they looked. The last room holds only themselves.

You go along, and you hold the only light. In every room one thing was really there. Find it and keep the light on it before they have to move on. Shades walk to the light and put it out for a moment, more of them in every room. In the last room you may say one thing: *Keep walking*, *Look at it* or *Come back to us*. Each leaves something in whoever comes out.

How the trial goes was decided and saved when the doors closed, and closing the game changes nothing. A won trial brings the star, and less stress for every room you faced. **A lost trial empties the room, unless you faced every single one: then they follow the light out, alive and without a star.** A room that was missed cannot be tried again. The fairy's advice is honest, but she does not know the hidden ceiling. 

**Engravings ▸.** Something cut into a person. It sleeps in some (22%, 30%, 55% and 100% of 1 to 4 stars) and can wake near death or at a promotion. One each, for life. Better grades also take something, for life.

| Grade | Name | Gives | Takes |
|---|---|---|---|
| C | Door Sense | 5% more blows miss them. | nothing |
| C | Long Breath | Everything tires them a fifth less. | nothing |
| C | Plain Bread | Hungry a quarter later, and rests 15% better. | nothing |
| C | Closing Hand | Their wounds close 20% sooner. So do those of anybody they tend in the cots. | nothing |
| C | Salt Skin | Takes 5% less from every blow. | nothing |
| B | Ember Heart | +25% power below half health. | Everything gets to them: 15% more stress. |
| B | Still Water | +25 composure in battle. | Hard to reach: friendships take half as long again. |
| B | Second Shadow | +30% power from the side or behind. | Whoever fights near them is a little more afraid. |
| B | Kiln Hand | Works 15% faster at any post. 10% more likely to forge something remarkable. | Burns through food: hungry a third sooner. |
| B | Wolf Count | +8% power for each enemy close by after the first, up to three. | Never quite asleep: rests a fifth worse. |
| B | First Frost | One blow in five slows whoever it hits. | Their own blood is slow too: wounds take longer to close. |
| B | Carried Flame | The friend beside them hits 7% harder. | They carry it for everybody: tires a quarter sooner. |
| A | Wind-Read | +15% dodge, +15% speed. | There is less of them: 12% less health, and wounds take longer to close. |
| A | Iron Oath | Takes 20% less damage. Allies nearby fear less. | Slower on their feet. A broken word costs you half as much trust again. |
| A | Hunter's Mark | +18% critical chance. | Watches people the same way: friendships take twice as long, and they rest a quarter worse. |
| A | Red Tithe | Wounds they deal bleed for a third more. +8% power. | Each kill adds stress instead of easing it. Hungry a third sooner. |
| A | Grave Patience | +20% power on the first blow, +30% on anybody nearly down. | Loses a little sanity every day. Friendships take half as long again. |
| A | Open Hand | Friends beside them take 12% less. If they bind wounds, they bind 30% more. | What the others are spared finds them: takes 12% more damage, and tires a quarter sooner. |
| S | Last Harvest | Heals 12% health on a kill. +10% power. | Loses sanity every day. Hungry far sooner, whatever they are fed. Whoever fights near them is more afraid. |
| S | Glass Crown | +35% power. | A quarter less health. Below half of it, terror. 20% more stress from everything. |
| S | The Quiet House | Stress barely reaches them. +35 composure in battle. Seeing somebody die no longer costs them sanity. | Neither does anything else: kindness counts for less than half, friendships take three times as long, and they obey you less. |
| S | Borrowed Storm | A third of their blows land twice. One in six leaves somebody reeling. | The body was not built for it: tires half as fast again, rests a third worse, and wounds take much longer to close. |
| S | Last Door | +70% power below half health. Takes 10% less damage. | They stop coming when you call them back: obeys far less. 40% more stress, and a tenth less health. |

At six stars an Engraving stops taking and goes on giving. A leader with five stars makes every arrow 3 energy cheaper.

It can also be **sought at the Bloodline Altar**. For an ordinary person:

| How deep | Grades | Dies | Gets something |
|---|---|---|---|
| Down to the shelf | B 75%, A 25% | 12% | 50% |
| Down to the bottom | A 65%, S 35% | 32% | 45% |

Composure, sanity, stress and wounds move those odds, and the numbers on the screen are the ones that are rolled. The person can say no. A close friend asks you not to.

**The smithy.** Forging takes five seconds and one strike by you: hitting the middle of the bar adds 10 to 25%, the smith's skill sets the rest. 500 gold and 2 scrap. A masterwork is rarer and better, and every weapon carries its maker's mark. Weapons wear out, can be repaired, and break in the middle of a fight; then people fight with bare hands or pick something up. **A weapon that kills a boss gets a name of its own** ▸ (Gate-Opener, the Last Word, Tusk-Taker, Debt Collector, Bell-Ringer, the Long Way Home, Quiet Hour, Toll Paid, Nobody's Friend, the Second Chance) and is handed on after a death. Found plates teach better versions ▸: Oathkeeper (takes 8% less damage), Long Verdict (ignores 15% of armor), Woodsman's Answer (8% more power), Quiet Bow (8% more critical hits), Lantern Staff (fire bursts wider), Kind Lie (8% more critical hits), Last Argument (more blows leave somebody reeling), Two of a Mind (8% more swings land with both blades), Patient Sister (ignores another 15% of armor), Winter Reed (slows more of what it touches), Borrowed Hands (8% more power), Mother's Bag (mends 15% more), Last Gate (friends close by take another 5% less), Torn Sun (friends close by are less afraid).

| Armour ▸ | Price | Takes off each blow | Slower by |
|---|---|---|---|
| Stitched Jerkin | x1 of a weapon | 0.8 | 0% |
| Riveted Mail | x2 of a weapon | 1.6 | 4% |
| Fitted Plate | x3 of a weapon | 2.6 | 10% |

**Workshop ▸** (needs a carpenter or an alchemist)

| Item | Gold | Scrap | Skill | Text |
|---|---|---|---|---|
| Hunting Bow | 450 | 1 | carpentry | Yew, if the carpenter found any. |
| Sword and Oak Shield | 550 | 2 | carpentry | A plain sword behind a very good shield. Takes 8% less damage. |
| Field Barricade | 250 | 2 | carpentry | Folds flat. A squad can set it up in the Tower once. |
| Calming Potion | 220 | 0 | alchemy | Takes away 25 stress, and a little of the evening. |
| Healing Potion | 260 | 0 | alchemy | Takes a day and a half off every injury, or closes a wound in the Tower. |

**Composition Altar.** Fire, water and wind make one Attribute Stone, 87% of the time, up to 98% with help.

## 11. The Tower
Thirty floors exist, in five lands: the Goblin Frontier (1 to 10), the Drowned Streets (11 to 15), the Nest (16 to 20), the White Road (21 to 25) and the Frozen Bastion (26 to 30). The plan is 100. The seed shifts details, so two accounts meet different versions of a floor and one account always the same. ▸

**Floors to explore.** From Floor 2 on, the plain floors (Annihilation) are open country instead of a strip: woods, crags, lakes, rivers with fords, and what is left of a town, a mine, an abbey or one of thirteen other places, each with a way it ended. No two are alike, and the goal can lie in any direction. It is dark until one of the squad has laid eyes on it, and nothing says how large it is. Bands live there. Off the way lie chests, old camps, pages about this world, weapons and flasks. The squad looks around by itself, further or less far by who they are, how hurt and how late it is; a tap on the map in the corner points them somewhere. `docs/EXPLORING.md`

| Floor | Name | Kind | Time | Waves | Who is there | Told before the door | First clear pays |
|---|---|---|---|---|---|---|---|
| 1 | The Mud Road | Annihilation | 180 s | 3 | Goblin, Goblin Bowman, Goblin Raider | Two scouts and a handful of friends. A gentle start, as these things go. | 1500 gold, 100 gems, 0 stones |
| 2 | The Palisade | Annihilation | 180 s | 4 | Goblin, Goblin Bowman, Goblin Raider, Goblin Shaman | One gap in the wall, bows on the far side. Goblins like a queue. | 2200 gold, 150 gems, 1 stones |
| 3 | The Chieftain's Pit | Boss | 300 s | 1 | Hobgoblin Chieftain, Goblin | The Chieftain carries a town gate as a shield. Someone used to live behind it. | 4000 gold, 500 gems, 2 stones |
| 4 | The Toll Gate | Annihilation | 240 s | 4 | Goblin Shieldbearer, Goblin, Goblin Bowman, Goblin Spearman, Goblin Firebrand, Goblin Cutpurse, Goblin Raider | They charge at the gate now. Nobody hits a plank shield from the front twice: go round it. | 3000 gold, 150 gems, 4 stones |
| 5 | The Night Camp | Boss | 330 s | 1 | Hobgoblin Warlord, Warg, Goblin Spearman, Goblin Cutpurse, Goblin Shieldbearer | The Warlord does not fight alone. He has a horn, and a camp full of people who come when it sounds. | 5500 gold, 500 gems, 6 stones |
| 6 | The Gorge | Annihilation | 240 s | 4 | Warg, Goblin Cutpurse, Goblin Bowman, Goblin Firebrand, Warg Rider | One road, and too many places to stand above it. Something has been dragging sheep through here. Large sheep. | 3800 gold, 200 gems, 4 stones |
| 7 | The Long Trench | Annihilation | 270 s | 4 | Mire Toad, Goblin, Goblin Spearman, Goblin Bowman, Goblin Firebrand, Goblin Shieldbearer, Hobgoblin Sergeant, Goblin Shaman | Two weeks of rain and a war. The mud has started to have opinions, and a tongue. | 4200 gold, 200 gems, 4 stones |
| 8 | The Second Palisade | Annihilation | 300 s | 4 | Goblin Spearman, Goblin Standard-Bearer, Goblin, Goblin Cutpurse, Warg, Goblin Shieldbearer, Goblin Firebrand, Hobgoblin Sergeant, Goblin Shaman, Goblin Raider | Two walls and a flag. While the flag is up they hit harder, and when it falls they forget what they were doing. | 4800 gold, 250 gems, 5 stones |
| 9 | The Warlord's Gate | Siege | 330 s | 4 | Warg, Goblin Shieldbearer, Goblin Bowman, Warg Rider, Goblin Cutpurse, Goblin Firebrand, Goblin Raider, Hobgoblin Sergeant, Goblin Standard-Bearer, Goblin Spearman | We took their gate, and now they want it back. The stone behind you is the only way home, so stand in front of it. | 5400 gold, 300 gems, 5 stones |
| 10 | The Hall of Stolen Crowns | Boss | 420 s | 1 | Hobgoblin Overlord, Hobgoblin Sergeant, Goblin Shieldbearer, Goblin Raider, Goblin Shaman | Every crown on his head had a town under it once. He keeps the ceiling loose for guests. | 10000 gold, 1000 gems, 8 stones |
| 11 | The Drowned Stair | Annihilation | 270 s | 3 | Drowned Watchman, Drowned Crossbowman, Drowned Gatekeeper | The steps go down, and the Tower goes up, and nobody can say how both are true. Iron is heavy in water. Leave some of it at home. | 5600 gold, 200 gems, 5 stones |
| 12 | The Counting House | Annihilation | 270 s | 3 | Drowned Watchman, Drowned Crossbowman, Bell-Ringer | They came back for what they had saved, and the water came with them. If somebody rings a bell, find out who. | 6000 gold, 200 gems, 5 stones |
| 13 | The Long Arcade | Annihilation | 300 s | 4 | Hatchling, Drowned Crossbowman, Drowned Watchman, Drowned Gatekeeper, Bell-Ringer, Spitting Drake | Arches on both sides, and something small swims between them. It did not drown here. It came down from somewhere warmer to eat. | 6500 gold, 250 gems, 5 stones |
| 14 | The Bell Cistern | Siege | 330 s | 4 | Drowned Watchman, Drowned Crossbowman, Bell-Ringer, Drowned Gatekeeper | A whole town answers to this bell. The stone behind you is the only way home. Keep them off it, and mind who holds the rope. | 7000 gold, 300 gems, 6 stones |
| 15 | The Quay of Last Orders | Boss | 420 s | 1 | The Harbourmaster, Drowned Watchman, Drowned Gatekeeper, Drowned Crossbowman | He closed the gates so that the ships would be safe, and the town was on the wrong side of them. He is still waiting to be told he did right. | 11000 gold, 900 gems, 8 stones |
| 16 | The Warm Steps | Annihilation | 270 s | 3 | Hatchling, Egg, Shell Spearman, Spitting Drake, Grown Drake | It is warm here, and dry, and something has swept the floor. An egg left alone does not stay an egg. | 7600 gold, 250 gems, 6 stones |
| 17 | The Shed Skin | Annihilation | 270 s | 4 | Shell Spearman, Hatchling, Spitting Drake, Egg, Nest Warden, Grown Drake | One skin, laid along the whole gorge like a carpet. It is this year's. People live in the end of it, and they have spears. | 8000 gold, 250 gems, 6 stones |
| 18 | The Burnt Choir | Annihilation | 300 s | 4 | Shell Spearman, Nest Warden, Hatchling, Grown Drake, Spitting Drake | They used to sing to her here. Then she answered. The ones who are left still keep the hours. | 8500 gold, 300 gems, 7 stones |
| 19 | The Cradle | Annihilation | 300 s | 4 | Hatchling, Egg, Shell Spearman, Nest Warden, Grown Drake, Spitting Drake | So many, and all of them warm. Nobody here has done anything to you yet. Somebody in the squad will say so. | 9000 gold, 350 gems, 7 stones |
| 20 | The Shelf Above the Ash | Boss | 480 s | 1 | The Old One, Hatchling, Shell Spearman, Nest Warden, Egg | Ten floors of water and ash, and all of it was her doorstep. She has seen squads like yours. She kept the buttons. | 18000 gold, 1500 gems, 12 stones |
| 21 | The Last Milestone | Annihilation | 300 s | 3 | Rime Wolf, White Archer, Drift Stag | The stone says how far it is, and somebody has scratched the number out. There are fires along the way. Whoever lit them wanted people to arrive. | 9500 gold, 250 gems, 7 stones |
| 22 | The Lantern Poles | Annihilation | 300 s | 4 | White Archer, Lamp-Moth, Rime Wolf, False Lamp, Drift Stag | Every hundred steps a pole with a lamp, so that nobody loses the road. One of the lamps is not on a pole. | 10000 gold, 250 gems, 7 stones |
| 23 | The Village Up to Its Roofs | Annihilation | 300 s | 4 | Drift Worm, White Archer, Wind-Caller, Rime Wolf, Drift Stag, Lamp-Moth | You are walking on the roofs. The chimneys that still smoke are not smoke. And something under you turns over every time somebody stops. | 10500 gold, 300 gems, 8 stones |
| 24 | The Caravan That Stayed | Siege | 360 s | 4 | Rime Wolf, Lamp-Moth, White Archer, False Lamp, Drift Worm, Wind-Caller, Drift Stag | They put the wagons in a ring and the fire in the middle, as one should. The fire is still burning. Hold it, and the way-stone with it. | 11000 gold, 350 gems, 8 stones |
| 25 | The Hollow Hill | Boss | 480 s | 1 | The White Hart, Rime Wolf, White Archer, Lamp-Moth | There was a king who hunted here until nothing was left to hunt. Then he took off his crown, and it grew back. Stay by the fires. | 20000 gold, 1600 gems, 12 stones |
| 26 | The Postern | Annihilation | 300 s | 3 | Rime Guard, Skater, White Archer, Ice Mason, Frost-Belly | The small door at the back, for bread and for bad news. It was never locked. The floor inside has been washed, and then it froze. | 12000 gold, 350 gems, 9 stones |
| 27 | The Drill Yard | Annihilation | 300 s | 4 | Skater, Rime Guard, White Archer, Frost-Belly, Ice Mason | They drilled here every morning until the morning they could not stop. The marks of their boots are still in the ice, all of them turning left. | 12500 gold, 350 gems, 9 stones |
| 28 | The Gallery of Commanders | Annihilation | 300 s | 4 | Hall Statue, Skater, Ice Mason, Rime Guard, White Archer | One for every man who ever held this place, in ice, as large as he thought he was. Do not all look the same way at once. | 13000 gold, 400 gems, 10 stones |
| 29 | The Kitchen That Went Out | Siege | 360 s | 4 | Rime Guard, Skater, Lamp-Moth, Frost-Belly, Hall Statue, Ice Mason | Forty ovens, and one of them kept warm for the way-stone. Everything in this house that is cold would like to come in. | 13500 gold, 450 gems, 10 stones |
| 30 | The Keep Without a Door | Boss | 520 s | 1 | The Castellan, Rime Guard, Hall Statue, Skater, Ice Mason | He was told to hold until he was relieved, and he shut the winter in with him so that nobody could come and say it was over. He will hear you out. Then he will hold. | 26000 gold, 2000 gems, 16 stones |

**Something on every floor that no goal mentions ▸.** Somebody who comes near says so; an arrow sends them there. The first ten together tell why this world fell, the second ten who stayed, the third ten who did as they were told.

| Floor | What it is | First words |
|---|---|---|
| 1 | The Packed Handcart | That cart was packed by somebody. |
| 2 | The Watch Post | There are names cut into that post. |
| 3 | The Chieftain's Contract | He keeps looking back at that box. |
| 4 | The Toll Book | They left the toll box open. |
| 5 | Three Cold Bedrolls | Nobody has slept in that for years. |
| 6 | The Bell Cairn | Somebody is buried here. We should all stop. |
| 7 | The Name Plank | There is writing down there, on the boards. |
| 8 | The School Slate | Those are children's things. |
| 9 | The Gate Order | There is an order nailed up out there. |
| 10 | The Last Receipt | That chest came from somewhere else entirely. |
| 11 | The Tide Marks | Somebody has been measuring the water. |
| 12 | The Second Ledger | Two books. Nobody keeps two honest ones. |
| 13 | The Lamplighter's Bed | Somebody slept out here. |
| 14 | The Rope Roster | That is a list. The last name is fresh. |
| 15 | The Order to Close | He keeps between us and that box. |
| 16 | The Swept Step | Those stones were put there with care. |
| 17 | The Skin Tithe | That cart is full of scales. They are sorted. |
| 18 | The Hours | This one is burnt, but only at the edges. |
| 19 | The Warm Stones | Stop. All of us. Look at how they are laid. |
| 20 | The Buttons | She has not taken her eyes off that box. |
| 21 | The Scratched Milestone | Somebody took a chisel to the number. |
| 22 | The Lamplighter's Round | There is a book under that pole, wrapped in oilcloth. |
| 23 | The Chimney | That is not a cairn. That is somebody's chimney. |
| 24 | The Fifth Wagon | They made a bed in there, a small one. |
| 25 | The Crown | He keeps coming back to that post. |
| 26 | The Bread Hatch | There is a hatch down there, at the height of a child. |
| 27 | The Left Turn | All the boots go the same way. |
| 28 | The Empty Plinth | This one has nobody on it. Come and read it, all of you. |
| 29 | The Last Order of Coal | There is paper in the coal box, and no coal. |
| 30 | The Relief | He has never opened that letter. |

**What the ground does from Floor 11**
- *Water (11 to 15):* everybody who does not belong there wades, slower by their armour: a little in cloth, up to 40% in plate. The stone slabs are dry.
- *The bell:* while a Bell-Ringer lives, the drowned who fall get up once more, with 45% of their health.
- *Eggs (16 to 20):* an egg with nobody near it hatches after 26 seconds.
- *Spit:* what the spitting drakes and the dragon throw stays on the ground for a few seconds and burns.

**What the ground does from Floor 21** (`core/combat/Winter.gd`)
- *Cold (21 to 30):* it takes breath first and, at the very end, health. Iron lets it in faster. A burning hearth takes it away, and people go to one by themselves.
- *Fires go out,* by moths and by the Castellan's shout. Whoever stands by a dead one undisturbed lights it again, and somebody with a staff does it from a distance.
- *Hot food:* with a Mess Hall and enough in the larder, 2 rations each go along by themselves and cold comes 30 to 50% slower. The page says so before the door.
- *Gusts (21 to 25):* clear for 12 to 16 seconds, then snow for 8. Nobody shoots further than 4.2 m in it, unless they stand by a fire.
- *Ice (26 to 30):* a blow on it pushes people and shakes their footing. Here armour is what holds. Fire melts it.

**Missions on cleared floors ▸** (a plain patrol is always possible as well, at 45% of the gold):

| Mission | Floor | Kind | Pays | Told before |
|---|---|---|---|---|
| The Last Wagon | 1 | Escort | x1.5 of a patrol | Somebody got a wagon of wounded this far and no further. It rolls while one of ours walks beside it. |
| Until the Carts Are Through | 4 | Survival | x1.6 of a patrol | Behind the hill, people with carts need two minutes to get clear. Killing everything is not the point. Still being there is. |
| Before the Rain | 7 | Survival | x1.7 of a patrol | The trench is on fire and the sky is about to open. Hold the dry ground until it does. |
| Hold the Way-Stone | 2 | Siege | x1.6 of a patrol | The stone behind them is the way home, and it warms whoever stands by it between attacks. If it breaks, the door opens early and does not stay open long. |
| The Cage Behind the Wall | 2 | Infiltration | x1.5 of a patrol | Night at the same wall. Somebody is in the cage on the far side. One goes in, the others wait at the gap. A guard who is sure wakes the whole camp. |

**The night on Floor 2 (infiltration).** The same ground in the dark: four guards on fixed rounds, a cage on the far side. One goes in, the others wait. Armour, haste and fear are heard. The light on the ground is exactly what a guard sees. A guard wonders first, then goes to look, and only then shouts. In the cage is a person of your world, who may stay.

**The second squad** holds the portal, or goes up the other stair. At the portal they do not fight: they can grab one person each when it closes, and bind one wound. **The other stair** is there from Floor 6 on Annihilation and Siege floors with three waves or more. They fight a whole fight of their own out of sight, can die there, and fall back when fewer than half stand. If they hold it, half of the last wave never reaches the first squad. A quarter more pay.

**High stars.** At five stars somebody names one condition, by who they are, and it never changes. Kept, they have one act of their own once a fight. Broken, they still go, but the act sleeps and they hold it against you. After three bosses in the same hand a weapon becomes somebody's.

**Enough.** The job wears people down: a new floor more than a patrol. Whoever stops goes on living in the base, in a small house of their own instead of a bed, and those who stopped teach the new ones (each a quarter faster, at most double).

**Hired teachers** (The house, Rules): every night one level for whoever is far behind, for gold, up to 60% of the level the next floor asks, never with your last 4,000.

## 12. Fighting

The fight runs in fixed steps of 0.05 seconds. The same people, floor, seed and orders give the same fight, every time.

**What you can do ▸**

| Order | Price | What it does |
|---|---|---|
| Arrow | 25 Command Energy (19 with the best Tactical Post) | Sends those near its tail to a place or an enemy. Aiming slows time to a quarter |
| Flare | 40, and 15 seconds of rest | Calms panic within 4 metres and makes everybody there use what they can do |
| Evacuation | 80 | Opens the way home for 4 seconds |
| Slow motion | 5, then 8 a second | Time to think |
| Shop | Gems | See below |

Energy goes up to 100 and comes back at 2.4 a second.

**Combat Shop ▸**

| Item | Gems | What it does |
|---|---|---|
| Healing draught | from the shelf | Heals people near the drop for 40% of their health. |
| Nerve draught | 40 | Ends every panic. Nobody panics for 8 seconds. |
| Spare weapons | 50 | Broken weapons are replaced with plain ones at 60% durability. |
| Field barricade | from the shelf | Drops a barricade. Monsters must break it or walk round it. |
| Skill book: Torch Mastery | 80 | Fire hits 25% harder, and torchlight keeps fear down for the rest of this raid. |
| Skill book: Antidote Craft | 80 | Poison and acid do nothing for the rest of this raid. |
| Skill book: Basic Horse Riding | 70 | Everyone moves 30% faster for the rest of this raid, and mud does not slow them. |

**Formations ▸:** Loose (more people step out of a big swing), Line (18% less damage beside a friend), Wedge (25% more damage in the first 7 seconds of a wave), Column (30% less from arrows and fire, 20% faster).

Changing it in a fight costs 15 energy. It is free every 18 seconds for a squad with a banner or a Gate Sergeant.

**Before the door** the Tactical Post lets you draw paths, set who stands where, whom to go for and where to lie in ambush, and practise the plan against a floor that kills nobody.

**What the squad does by itself**
- It has one shared plan at a time (press, close up, cover, finish), and needs somebody calm to give it.
- The badly hurt step back behind someone fresher, who takes the enemy over, and bind a wound once a fight.
- Friends shield each other, freeze where somebody fell, go back for a body.
- **Footing ▸:** every body has 100 of it. A heavy blow takes 45, a hammer, an axe or a fist more than a sword. At zero they are down for 1.8 seconds and take 35% more from close by.
- **In the way:** sword, spear and shield people stop whoever rushes past within 1.8 m in front of them.
- **Quivers:** 18 arrows or 12 bolts, then 2.2 seconds to fetch more. Shield bearers stop half of what flies at them.
- **Chains between two:** one opens (a broken guard, somebody held), the other finishes within a moment, by weapon.
- **An arrow at a part of the boss** sends everybody after that part for 12 seconds.
- Everybody has breath. Swinging, blocking and parrying use it up; the winded are slow.
- Blows from the side or behind do 15% more. An opening in a wall protects against that.
- People learn: they step back earlier from a kind of enemy that has killed yours.
- **What lies on the ground gets used when it has to be ▸** (`core/combat/Grab.gd`): empty hands take up a fallen friend's weapon, or a goblin's. An archer or mage with a blade in their face grabs one and drops it again when there is room. A fighter too far from a friend about to die throws whatever lies at their feet. Whoever is badly hurt goes for a flask; elites drop one.
- Bleeding, slowing, reeling, pushing back and covering come from techniques.
- Mud slows; acid, fire, poison and frost hurt and wear weapons down.

**What the enemies do by themselves:** each trade fights in its own way (next section), some hunt the hurt, and half a band dead or a dead chief can make the rest run.

### What a fight leaves behind in people

Nobody starts with a tactic they have not earned. A fight writes down what happened to each person, and everybody who comes back reads one thing into it, by who they are: a friend falls, and one learns to guard, another to finish faster.

- **One fight changes nobody.** Two with the same lesson, both close enough to mean something, and they try one thing against that sort of enemy (packs, whoever shoots, heavy ones, bosses). After three more fights it is kept, halved or given up. Their page says what, why and how it went.
- **Eight things can move:** how early they step back, going for whoever is on a friend, running after somebody, finishing the wounded, staying together, going round behind, waiting for breath, keeping distance. Each has fixed ends.
- **A squad** that has been up together often agrees sooner, and likes or distrusts plans it has tried. One new face makes that weaker until they belong.
- **The enemy** learns only from somebody who got away or was left standing, floor by floor, and forgets again. It learns whom to go for, never to hit harder. The page before the door says what they know, who told it and what helps.
- **The house:** a teacher passes on part of how they fight, and what two people are sure of becomes a custom that outlives whoever began it. Nobody ever remembers what happened to somebody else.

- **Techniques of their own:** somebody with enough climbs and skill makes one up: when this happens, they do that, at a price. What it is comes from what they have done most and who they are.
- **Schools:** the day it is taught it has a name and a founder. Pupils may do it differently, and part from it. When nobody knows it any more it is over. The Archive keeps them all.
- **Other Towers:** what your enemies know can be given to another player as a short code, and theirs told here.
- **A hunch:** a very small network, trained beforehand, leans the squad a little by how the whole fight looks. The reckless hardly listen.

How it works and what was measured: [EVOLUTION.md](EVOLUTION.md) and [SCHOOLS.md](SCHOOLS.md).

## 13. Enemies ▸
42 kinds. Within a kind, clothes, colours and weapons differ.

| Name | Health | Power | Armour | Reach | How it fights |
|---|---|---|---|---|---|
| Goblin | 235 | 6.2 | 1 | 1.4 m | Goes in with others, dislikes standing alone |
| Goblin Bowman | 160 | 5.4 | 0 | 7.5 m | Keeps its distance between shots |
| Goblin Raider | 430 | 8.6 | 3 | 1.5 m | Hunts whoever is badly hurt; heavy blow you can see coming |
| Goblin Shaman | 320 | 7.6 | 0 | 6.5 m | Stays behind the others; heals others |
| Goblin Spearman | 260 | 6.8 | 1 | 2.4 m | Goes in with others, dislikes standing alone |
| Goblin Shieldbearer | 300 | 6.4 | 2 | 1.4 m | has a shield to break |
| Goblin Cutpurse | 200 | 7.0 | 0 | 1.3 m | Goes for the people at the back |
| Goblin Standard-Bearer | 330 | 5.0 | 1 | 1.8 m | Stays behind the others; makes others stronger |
| Goblin Firebrand | 210 | 5.6 | 0 | 6.5 m | Keeps its distance between shots; heavy blow you can see coming |
| Warg | 250 | 7.0 | 0 | 1.6 m | Goes in with others, dislikes standing alone; charges |
| Warg Rider | 470 | 8.4 | 2 | 2.2 m | Hunts whoever is badly hurt; charges |
| Mire Toad | 420 | 6.4 | 1 | 6 m | pins people down |
| Hobgoblin Sergeant | 760 | 10.5 | 4 | 1.9 m | heavy blow you can see coming |
| **Hobgoblin Warlord** (boss) | 7600 | 11 | 5 | 2.4 m | heavy blow you can see coming; charges; roars; calls others |
| **Hobgoblin Overlord** (boss) | 11000 | 12 | 6 | 2.5 m | heavy blow you can see coming; charges; has a shield to break; roars; calls others; rains blows from above |
| **Hobgoblin Chieftain** (boss) | 6400 | 10 | 5 | 2.3 m | heavy blow you can see coming; charges; has a shield to break; roars |
| Drowned Watchman | 300 | 7.4 | 2 | 1.6 m | Not slowed by the water. Gets up again if a bell rings. |
| Drowned Crossbowman | 210 | 7.0 | 0 | 7.5 m | The same, from a distance. Keeps away from blades. |
| Drowned Gatekeeper | 420 | 7.8 | 5 | 1.6 m | A plank gate for a shield; go round it. |
| Bell-Ringer | 330 | 6.4 | 0 | 6.0 m | Stays behind the others and rings. Kill this one first. |
| Hatchling | 190 | 5.8 | 1 | 1.5 m | Small and fast, in packs. |
| Spitting Drake | 300 | 6.2 | 2 | 6.5 m | Spits from afar, and the spit stays. |
| Grown Drake | 640 | 9.4 | 4 | 2.2 m | Goes for the hurt, and rushes in a straight line. |
| Egg | 170 | 0.0 | 1 | 0.5 m | Does nothing, until it hatches. |
| Nest Warden | 360 | 6.6 | 1 | 6.0 m | Hides, and makes everybody near hit harder. |
| Shell Spearman | 380 | 8.4 | 3 | 2.4 m | People in shell armour, who keep together. |
| The Harbourmaster | 10500 | 11.5 | 6 | 2.5 m | Boss of 15. Great blows, a charge, and a voice people run from. |
| The Old One | 15000 | 12.5 | 7 | 3.0 m | Boss of 20. A charge that leaves fire, and a roar the whole shelf hears. |
| Rime Wolf | 330 | 8.6 | 1 | 1.6 m | Circles while the air is clear. Comes in with the snow, or when somebody stands alone. |
| Lamp-Moth | 170 | 4.6 | 0 | 1.5 m | Flies to the nearest fire and puts it out. Its touch is cold. |
| Drift Worm | 560 | 8.8 | 2 | 2.0 m | Goes under the snow, where nothing reaches it, and comes up under somebody. The ground shows where. |
| Drift Stag | 520 | 8.4 | 2 | 1.9 m | Runs right through and turns for another run. |
| White Archer | 270 | 8.0 | 0 | 7.5 m | Sees through the snow when nobody else does. |
| Wind-Caller | 380 | 7.4 | 0 | 6.0 m | While this one stands the snow never stops. Kill first. |
| False Lamp | 400 | 7.0 | 0 | 5.5 m | Looks like a fire. Cold people walk to it, once. |
| Hall Statue | 700 | 12.0 | 6 | 1.9 m | Moves only when nobody looks at it. |
| Rime Guard | 520 | 9.0 | 5 | 2.3 m | Two side by side grow the ice on their shields back. Fire stops that. |
| Ice Mason | 460 | 8.0 | 1 | 5.5 m | Puts a shell of ice on the others, once each. |
| Skater | 340 | 9.6 | 1 | 1.6 m | Cuts, glides through and is gone. |
| Frost-Belly | 860 | 10.0 | 4 | 2.0 m | Bursts when it dies and leaves ice. |
| The White Hart | 16500 | 13.0 | 6 | 2.8 m | Boss of 25. Steps out of sight and comes back at a run. Not near a fire. |
| The Castellan | 19000 | 14.0 | 7 | 2.8 m | Boss of 30. The ice on him grows back away from a fire, and his shout puts fires out. |

**Elites ▸:** Iron-Hided, Quick, Cruel, Reeking, Bloated, Much-Scarred. The trait is written over their head.

**Bosses** change at half health or near it, have parts that can be broken, and one weak point the seed decides ▸ (sword: a split seam under the left arm; spear: a gap at the throat; axe: a cracked knee; bow: one good eye; staff: oil-soaked furs). Their names come from the seed too.

| Boss | Part | What breaking it does |
|---|---|---|
| Hobgoblin Warlord | War horn | Without it nobody comes when he calls. |
| Hobgoblin Warlord | Bad knee | Without it he puts less behind everything. |
| Hobgoblin Overlord | Barn door | Soaks blows from the front. |
| Hobgoblin Overlord | Stolen crowns | Without them the hall stops listening to him. |
| Hobgoblin Overlord | Hammer arm | Without it the slam is weak, so he charges more often. |
| Hobgoblin Chieftain | Gate shield | Soaks blows from the front. |
| Hobgoblin Chieftain | Horned helm | Without it his roar frightens half as much, and arrows and fire hurt more. |
| Hobgoblin Chieftain | Cleaver arm | Without it the slam is weak, so he charges more often. |
| The White Hart | Left antler | Without it there is half as much coming at you out of the snow. |
| The White Hart | Old trap wound | Without that leg he cannot rear. |
| The Castellan | Ice on him | Soaks blows from the front, and grows back away from a fire. |
| The Castellan | Ring of keys | Without them nothing in this house stands up for him. |
| The Castellan | Cracked knee | Without it the hammer comes down light. |

## 14. Wounds, death and memory
A wound comes from what caused it: clubs break, blades cut, wargs bite, fire burns. Three grades ▸: light, serious (x1) and grave (x1.35, and 60% longer).

| Wound ▸ | From | Hours to heal | Costs |
|---|---|---|---|
| Deep Gash | cut | 36 | 12% less health |
| Maimed Sword-Arm | cut | 84 | 30% less power |
| Fractured Rib | blow | 60 | 20% less health |
| Broken Arm | blow | 90 | 26% less power |
| Concussion | blow | 48 | 18 less composure |
| Torn Leg | cut | 72 | 28% slower |
| Arrow Wound | arrow | 48 | 12% less power |
| Mauled Leg | bite | 84 | 24% slower |
| Burn | fire | 54 | 10% less health |
| Mana Burn | fire | 60 | 30% less power |

Three cots at the Mess Hall heal twice as fast. Working with a wound can make it worse. **For good ▸:** Old scar (4% less health, and a little harder to frighten); Weak grip (7% less power, for good); Short of breath (8% less health, for good); Limp (8% slower, for good); Lost nerve (10 less composure, for good); Burn scars (4% less health and 4 less composure, for good); Dimmed spark (6% less power, for good). That comes from an untreated grave wound, the third of one kind, or a torn one.

**When somebody dies**
1. Last words, by their nature or their past. The fight stands still for a moment and every other sound steps back.
2. A page of paper: how, their last words, what they left.
3. You choose: a funeral (4 rations, everybody stops), a few words, or nothing.
4. Everybody mourns in their own way: friend, rival, compatriot, teacher, pupil, squad. In the Tower the mourning are shaken, angry or steady.
5. The bed stays empty for three days, with the name on it. A lantern for them hangs in the plaza.
6. Their weapon can be enshrined (5% less grief each) or carried on. A friend may take up what they left unfinished.
7. The Archive keeps them in pencil on paper. The drawing fades as those who knew them die or forget. Somebody whom nobody alive remembers keeps only a name.

**The one that got away.** An elite that kills somebody and survives keeps the weapon, unless a friend picked it up, and waits two floors higher with a fifth more health. Killing it brings the weapon home. One at a time.

**A weapon in new hands** gives whoever carries it next a quarter of a technique its owner knew.

Losing people is part of the plan: automatic players on an ordinary world bury about 12 people in 22 days on the way to Floor 10 (half of them 7 or fewer).

## 15. Economy ▸

| What | How much |
|---|---|
| Start | 6000 gold, 500 gems, 24 rations, 4 scrap, one healing potion, one barricade |
| Upkeep | 20 gold a day for each person, 10 for each building, more for the upper wards |
| Cooking | 1.6 rations an hour for a cook, 10 gold a batch |
| Forging, repair | 500 gold and 2 scrap, 120 gold |
| Brace, tonic | 200 gold and 1 scrap, 180 gold |
| Repeating a floor on one day | 100%, then 50%, then 25% |
| Ranking | 40 gold a day for each place above the last |
| Dispatching a trained person | 500 gems |
| A slain elite, on a cleared floor | 10 to 25 gems |
| Healing draught, field barricade | never for gems: from the shelf, made in the Workshop |

Gold keeps the base running, gems bring people and help in a fight, rations feed, scrap makes weapons, stones raise stars. **Weak:** never measured beyond Floor 10. Automatic players who stay on Floor 2 hold 3,000 to 8,000 gold from day 5 to day 100: it neither runs out nor piles up.

## 16. Other Masters
24 other Masters stand on a ranking. Their names, coats of arms and way of doing things come from the seed ▸:

| Kind | In one line |
|---|---|
| P2W Tyrant | Buys what others raise. |
| Synthesis Grinder | One very strong hero, and nobody left to talk to. |
| One-star Purist | Never pulled above one star on purpose. |
| Tactician | Loses nobody, and will tell you so. |

Once an in-world week one of them offers a contract for a trained person (level 15, two stars): 500 gems, and they are gone. Who the Master is matters to everybody at home. Letters come back, or they do not. Spare stones can be sold. These Masters are invented.

**On a server** the real accounts on it stand in the same ranking, by what the server worked out: a name if they put one over their gate, renown, floor, day, how many live there and how many are on the wall. Press one for a small drawing of their base. Nothing can be done to anybody from there. The daily gold still goes by the place among the invented ones.

### 16.1 Seasons
From day 9 and after Floor 3, some mornings begin with a question: a season is coming, does it begin here? It lasts fourteen days of the account's own calendar, never the real one. A no costs nothing, and it comes round again. Being kept pays no gold, gems or renown.

| Season | What is different | What is asked for |
|---|---|---|
| The Long Dark | Hours together count double. Whoever has nobody sleeps badly, whoever has somebody sleeps better | Nobody is alone on the last morning |
| The Open Road | Two to five people knock every night and need a free bed and a ration | Twenty-four nights given. One of them stays |
| The Roll Call | Patrols and side doors pay more for people who have not been up, less for those who have been twice | Everybody goes up once and comes home |
| The Low Bell | Only patrols on floors where somebody died pay in full | Bring their names home, with somebody who knew them |

How it ended stands in the chronicle and in the memory of everybody who was there.

## 17. Screens and controls

| Screen | What is on it |
|---|---|
| Title | Three of your people look out at the Tower; the name on the left, the choices on the right |
| Base | The place itself. Stores hang from the top round the state of people's minds; the living stand down the right side, whoever is worst off first; one tray at the foot (Orders, Tower, Dawn) |
| Place signs | Each menu is pinned to its place. The name fades after four seconds and only stays where somebody is needed |
| A person | Opens on the right over 38% of the screen: who they are, needs, skills as rings, wounds, bonds, memories, teacher and pupil |
| People, Build, Archive | Columns: list on the left, one thing beside it |
| Expedition, floor map | Squad, leader, formation, mission. The map is the Tower cut open: who died where |
| Door | While the Tower is built: one of those going, how often they have been up, what they left unfinished |
| Fight | Five cards, energy, orders, shop, boss bar. More than three quarters of the picture stay free |
| Homecoming | Pages for the dead, then the report |
| Smithy, workshop, altar, synthesis, promotion, quarters, arena, gifts, tactics, Bloodline Altar | One screen each |
| Archive | The dead, relics, the world, the chronicle, pages about the client and its Architects, ranking |
| Settings | Sound, motion, larger text, picture quality (low, medium, high), report a problem (a zip; nothing is sent by itself) |

**Touch.** Tap to choose; two fingers move and zoom the camera; one finger draws an order. Everything to touch is at least 48 units large. Smallest supported screen 640x360, checked mostly at 740x360 and 1280x720. Android's back button is handled everywhere. What cannot be undone asks twice or has to be held.

## 18. Art direction

**Direction.** Korean fantasy manhwa as an influence, original designs only: adult proportions, ink lines, hard shadows, serious faces, worn clothes. Not wanted: soft or doll-like people, very large eyes, glossy skin, glow everywhere, everybody pretty.

**Two worlds that never mix.** The settlement and the Tower are warm, worn and full of people. The client is black, bone and one red.

### 18.1 People in the field
Pixel art, 128 pixels for a grown man (seven and a quarter heads), 56 pixels to a metre, 107 drawings from the front and as many from the back, mirrored for the other two directions (`data/sprite_frames.json`). A strike is 3 drawings of wind-up, 1 of smear, 2 held, 2 of recovery. Below 40% health people limp, in panic they stumble, and steel below half its durability is drawn dull and nicked. They are stacked from layers (cape, body, armour, head, off hand, main hand), and 48 materials in ramps of five colours are swapped per person, so forty people are one draw call. Light from the upper left, two or three large shadow shapes, no dithering. Test for every design: filled black, can you still tell them apart?

### 18.2 Portraits
Made in the game, by no image generator: a small 3D bust with 121 shapes and 152 parts, 50 genes, two-tone shading and an ink line. Eight moods that always show a true state from the rules (neutral, happy, angry, sad, afraid, exhausted, hurt, determined). About 18 ms each on an M2 Mac. **The living are in colour. The dead are pencil on paper. Nothing else in the game uses paper.**

### 18.3 Places
Low-poly models with 32x32 pixel textures at 25 pixels a metre, in very few draw calls, seen from 50 degrees above through a 30 degree lens. Walls are high at the back and low in front, so nobody stands behind one. Day and night follow the clock, lamps are lit in the evening, there are smoke, embers, leaves, birds, fireflies, snow and ash. Pen lines and a common colour grade hold it together. Eight looks for floors: road, palisade, pit, siege_gate, night_camp, canyon, trench, warlord_hall.

### 18.4 Colours

| Use | Values |
|---|---|
| Client: page, card, raised, line | 0b090c, 151114, 1f191c, 43363a |
| Client: text, softer, faint | ede2cb, bdae95, 998b76 |
| The one main action | cf4429 |
| Value; health; danger; magic; water | dfb050; a3bd8a; ff6a50; a893ea; 86b4cc |
| Only the dead: paper, ink | ece0c8, 2b1c18 |
| Only the title screen: night, dusk, ivory, gilt | 121829, 8a90ab, f1e8d4, cda566 |

Star ranks have fixed colours: grey, grey, blue, violet, gold, orange, rose, white.

### 18.5 Interface rules
Barlow for sentences, Barlow Condensed for labels and names. Sizes 13 to 40, nothing smaller. Gaps 4, 8, 12, 16. Metal frames only around people and around what cannot be undone. One red button on a screen at most, and it says what will happen: "Open the door", not "OK". A disabled button says why. Colour is never the only sign.

### 18.6 Movement
Idle 5 pictures a second, walking 11, striking 12, dying 10. A blow has a wind-up, one smeared picture and a held end. No bouncing. A death gets a still frame, not an explosion.

## 19. Sound
All cut from recordings of real things: weapons, wood, iron, animals, a heart, weather. The music is our own score played by recorded instruments. 147 files of short sounds at 44.1 kHz, plus music and ambience for day, night, fights and a boss. Each kind of weapon lands with its own sound. Versions are shuffled and never repeat directly. Levels are set for what a phone can play (over 300 Hz). When one of yours dies, everything else is 9 dB quieter for 1.6 seconds. The heart you hear during a promotion beats at the rate on the screen. The anvil only rings when somebody is forging. It rains out loud when it rains. Who recorded what: `docs/licenses.md`.

## 20. Technology

- **The rules live without a picture** (`core/`), the drawing only reads them (`render/`), the screens only send commands (`ui/`). What is tested is what is played.
- **Every number and line of text is in `data/*.json`.** A new row is a new floor, gift, trait or event.
- **Chance** comes from separate streams (SplitMix64), each worked out from the seed, so nothing you do can shift another roll.
- **Saving** happens after every command and every second in a fight. A file is written whole and swapped in, so a crash leaves the old or the new one, never half. A second copy, the seal, is written at everything final, so putting an old file back does not undo a death. This checks that a save is whole. It is not protection against cheating: whoever owns the device can get round it.
- **Old saves load,** back to 0.1. The version of the base generator is stored with the account.
- **Tests.** 98 cases, 5,282 checks, none failed (31 December 2026). Automatic players climb whole accounts for balance. The game is also driven by real touch events and photographed.
- **Size.** About 54,800 lines of GDScript, tests included.
- **Builds.** macOS, Windows, Linux, unsigned. The Windows build was never started on Windows by us.
- **Server.** Runs on this computer only (`docs/SERVER.md`). It owns the account and plays every fight along from its orders.

## 21. What is missing or weak

**Missing**
- Floors 31 to 100, their lands and enemies.
- Side dungeons (done, held back), a second fighting squad, a deputy who runs a ward, rebellion with a leader, people who learn what the Tower is, growing old in the job, rivals with a face, a fairy with her own interest, an ending.
- Seven stars.
- A server other people can reach. Trade, contracts and war between real players.

**Weak or unknown**
- Almost everything was judged by tests and automatic players. Hardly anybody has played it by hand.
- Whole accounts swing a lot by luck, so balance numbers are rough. Hardcore and Unmeasurable are the least certain.
- Frame rate on phones is unknown.
- Archers and crossbows do more than fighters.
- Many teacher pairs last only a few days.
- The new bases were checked at night, close up, on a small screen and for speed on one Mac, but nobody has played on one yet.

**Before a public release**
- Final names, checked against existing ones.
- Distance from the novel that inspired it: people summoned by a phone game, the Master and the fairy, the one who has done this before, the sealed chamber. Renaming alone is probably not enough.
- Signed builds.

## 22. Numbers at a glance ▸

| What | How many |
|---|---|
| Worlds and bases | 2^64 seeds |
| Kinds of ending and land | 14 and 18 |
| Trades people arrive with | 37 |
| Traits, changes a life makes | 39, 14 |
| Weapons, roads, techniques | 14, 28, 59 |
| Engravings | 23 |
| Buildings, ruins | 14, 3 |
| Floors, missions | 10, 5 |
| Enemies, elites | 16, 6 |
| Morning events | 163 |
| Conversations | 119 |
| Gifts | 12 |
| Kinds of memory | 17 |
