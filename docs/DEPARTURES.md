# Where the build departs from the document
- Gifts: four small gifts can be bought without the Gifting Pavilion, so favorability is not locked behind 5,000 Gold on day 1.
- Rankings pay 40 Gold a day for every place above last. The document gives renown no use before the rifts, and three floors alone earn too little to build on.
- Spare Attribute Stones can be sold to a rival Master from the start (XV.5 lists the trade, but puts it behind the rifts).
- Night events are told in the morning, because time that runs while the app is closed must not take anyone without a choice.
- Housing stops at 20 beds, the document's starting figure in Part II. The 20 to 50 range is for after launch.
- Stage 1 facilities stop at level 3 to 5 instead of 10 to 20. The later levels need the gold of later floors.

- **Characters are 128 pixel tall webtoon figures** (docs/ART_STYLE.md), not the document's small sprites, because the owner asked for the Korean manhwa look in pixel art and approved the sample. The palette strip stays 16 colours wide, with three strips a person.
- Tactical Post: the document gives it no levels in a fight. Each level above the first takes 1.5 off the 25 CE of an arrow and 1 second off the 15 of a flare, so level 5 gives 19 and 11.
- Evacuation costs no Command Energy (the document: 80). It has a charge of its own, one a fight, so whoever gave orders can still leave. What is lost by leaving is as before.
- The Self-Aware Anomaly passes an arrow on for 72% of its price. At no energy they give one order themselves, then need 12 seconds.
- Formations carry a small rule each (`CombatSimulator.FORMATIONS`). The document only names them, and position alone was worth nothing in simulated fights.
- An ambush needs somebody in plain sight. A squad that hides altogether gets no bonus, because hiding everyone won every fight on Floor 2.
- Berserk has no recipe in the document, only a place in the one for Exceed. Here: Pain Tolerance 4, Combat Instinct 2, and four kills below 35% health.
- Indomitability has no recipe either. Here: Pain Tolerance 3 and two kills with bare hands. It makes bare hands stronger.
- Exceed asks for Pain Tolerance 5 and Focus 3 instead of the maximum, and adds five levels instead of removing the cap. The Promotion Chamber still asks for the old level.
- Intermediate Sword Technique: the ambush need not be survived alone, because Floor 2 never splits the squad.
- Phantom Step asks for Basic Dagger 5, Combat Instinct 4 and 25 blows from behind (the document: 100), without the infiltration floor. Dragon Slayer is left out: there is no dragon within three floors.
- The Combat Shop refuses an item that would do nothing, such as Antidote Craft on a floor without poison, and takes no Gems for it.
- Fatigue above 60 costs up to 18% power and 15% speed in the Tower. The document only uses it in the base, where it stopped nobody from patrolling without pause.
- Rankings pay Gems every seventh day (12 a place, 300 for the first). Without dispatch contracts nothing else gives Gems after Floor 3.
- Renown also comes from stars, buildings and opened ruins, and rivals grow at two thirds of the first pace, because the Tower stops at three floors for now.
- "Everyone came back" is asked at most every second day. The document has a decision after every raid.
- **The base is round walled wards on a floating rock**, not three straight terraces, because the owner chose that reference. The three terraces, their rooms and rules are unchanged; two further wards stand in ruins and open nothing.
- **Character cards and irreversible notices have metal frames.** The document asks for a slate client rather than ornate fantasy. Everything pressed all day stays plain slate (docs/art/UI_SYSTEM.md).
- The Flare button drops the flare at once, on whoever is panicking, else in the middle of the squad. A tap on the ground still places it, as the document says.
- **Party 2 holds the portal and does not fight.** The document only calls it optional. Ten fighters would undo the balance of three tuned floors, and the cards, arrows and marks are made for five. Each keeper can grab one person within 6 m when the portal closes and binds one wound; they come home tired and shaken by every death.
- Homeland hazards (15% less stress in weather like home) are left out: Floors 1 to 3 have none of those hazards, so the rule would never do anything.
- "Facility blueprints" from the seed: the document gives the phrase and no rule. Here two buildings per seed cost 30% less.
- The Assassin's numbers (35% from behind, monsters see them as 2.5 m further away) and the armour's (0.8, 1.6, 2.6 off each blow for 0, 4, 10% speed, at one, two and three times a sword's price) are ours. The document names both and gives none.
- **The interface is black, bone and red**, not the document's slate and cyan, by the owner's choice. Paper is only for the dead.
- **Portraits are painted, the world is pixels.** The owner chose colour over pencil for faces, and later 3D heads with flat shading over painted ones (`docs/characters`). A living person is in colour; a dead one is only the pencil drawing.

## Added on the night of 29 December (not in the document)
- People have a voice, a habit, a favourite spot, a want that can clash with an order, a small unfinished goal and a way of mourning. They follow
  from their id (`core/hero/Nature.gd`, `data/people.json`).
- Each witness keeps their own version of a death or rescue and it changes as it is retold (`core/ai/Witness.gd`). The pencil portrait of the dead
  fades as those who knew them die or, after 30 days, forget.
- Five dawn choices come from real events (`core/ai/Dilemma.gd`).
- Some dawn choices come back days later, changed by the answer and by who is still alive (`core/ai/Chains.gd`, `data/events.json`). The number of
  choices a day stays as it was. People near each other talk about what has happened (`core/ai/Talk.gd`, `data/talk.json`).
- In fights a friend may shield, freeze or go back for a body (`CombatSimulator`). Named beds stay empty for 3 days.
- Settings has "Larger text".
- Bought buildings open by mixed conditions (`opens` in `data/facilities.json`). Each still opens at the floor it used to appear at. A condition
  that was met stays met. What is built is never locked.
- On each upper ward, pairs of buildings can trade ground (`plots`): by the stairs is 15% cheaper, the far side eases stress. Only ground that
  was chosen has an effect, so older accounts are unchanged.
- Siege Defense and Escort (XI.2) are played on Floors 1 and 2 after those are cleared, as a choice beside the plain patrol, not on floors of their own. Floor 9 is a siege of its own. The way-stone gives 30% health back between waves, which the document does not say. Without it four waves killed two people of five even at level 9.
- When the stone or the wagon is lost the way home opens by itself and costs no Command Energy. The document does not say what losing means.
- A carpenter needs Carpentry 40 to mend in a fight, one works at a time, and neither a fallen barricade nor the stone can be mended.
- Infiltration (XI.2) is not built. It needs guards who can fail to see somebody, which the fight does not have yet.
- The document asks for high ground. The floors stay as they are by the owner's word, so ground that matters is the palisade opening (nobody can be flanked) and the mud.
- Enemies can leave the field alive: half a band dead, or their chieftain down, and the rest may run (`WarBand.gd`). They count as beaten.

- Floors 4 to 10 have one idea each and mostly use rules that were there. Enemies of a trade differ in clothes and colour only; what changes a fight is the trade and the elite trait, which is written over their head.
- **The base has no menu bar** (owner's choice of 29 December). Each menu is pinned to its place (`PlacePins.gd`); what concerns everybody (Orders, the Tower, dawn) is one tray at the foot of the screen: three equal cells, and only the Tower's sign is red. A place shows its sign, its name for four seconds after one arrives, and words only when somebody is needed there.
- **There is no top bar across the base** (owner's choice of 29 December). The stores hang from the top in a torn shape of ink round the average sanity of the living, and the living stand down the right side as faces.
- **The title screen has colours of its own**: night, ivory and gilt instead of black, bone and red (owner's brief of 29 December). It stands outside the client. The dark pages it opens are the client's.
- **Synthesis is confirmed by holding the button**, not by a second press. People, Build and Archive are columns, and a person's page opens beside the list.
- **The game will run from a server that owns the account** (owner's choice of 29 December). The design document has a local save and
  time that catches up on the device. Nothing of the server is built yet, so the login screen still says the account is on this device
  (`docs/ONLINE_PLAN.md`).
- **Holding out** is a sixth kind of mission; the document names five. It is offered on Floors 4 and 7 once they are cleared.
- **Something on every floor that no goal mentions** (`core/tower/Trace.gd`) is ours. It says that this world was emptied by summoning, one person at a time, and not conquered.
- **Engravings have a price.** The document gives them grades and lets them wake near death or at a promotion. Here a stronger grade also takes more, for life: health, rest,
  sanity, food, friendships, obedience, or nerve at the edge. The six from 0.1 keep their ids and gifts and have a price now, also for people in older saves.
- An Engraving can be sought at the Bloodline Altar (`core/citadel/AltarDescent.gd`). The document has no such thing. The odds of dying are shown before the choice and are the ones
  rolled, the person may refuse, and a close friend asks you not to.
- **Side doors** (`data/doors.json`, `core/tower/SideDoors.gd`) are the document's Daily Dungeons. It asks for biomes and drops that change by weekday; here each of the six also has one rule of its own in the
  fight. A day runs from dawn to dawn, one squad goes through each open door once, and they open after Floor 2. They pay experience, gold, stones, potions, scrap or elements, never Gems.
- Fire on the floor (the Hot Floor) burns enemies too, but does not finish them. The document's acid and magma only hurt people.
- **One seed is one whole world.** The document draws every account's people from 32 to 64 dying worlds. The owner wants everybody from the seed's own world, and no end to how many worlds there are.
  So a new account has one world of 4 to 6 lands and 34 to 60 towns, put together from the seed (`core/world/OneWorld.gd`, `data/one_world.json`): sounds and names, lands, colouring, trades, arms,
  habits, customs, sides, what is ending it, and the light over the settlement. What the document says about a world of origin is now true of a town: compatriots, old enemies, harmonised synthesis,
  the clock that runs out. The numbers are the same as before because there are as many towns as there were worlds. Other Masters have worlds of their own, made the same way.
  Accounts from before keep their many worlds, also for whoever they summon next.
- **Infiltration is a mission of its own on Floor 2** and not a floor of the climb, because losing it should cost a night and not the way up. The captive is ours: a person from the seed's world, never summoned.
- **Every seed makes its own base** (`core/world/HomeMaker.gd`). The document has one settlement for everybody, and the rooms in the same places. Each base is also a little better at one kind of work and a little worse at another.

## From the pasted briefs, 30 December 2026
Done as written unless it is listed here.

**The base**
- Ward 3 also needs Ward 2. The camera is not kept to the open wards: it hid the ruins one is meant to want.
- Neighbours count by walking distance. "20% less travel time" is a fifth of the meal hour that counts as rest, "craft speed +10%" is a 10% chance of one more and less fatigue.
- Worker hours count the same for everybody. There is no trait "Humble": Loyal and Stoic people are spared the envy.

**Fighting**
- Toppled people get up at 60 footing, a boss feels 35% of footing damage, the plain footing damage of 12, 9 and 45 is ours.
- Both the bulwark and the sword open "hold and backstab", because Stand fast is the Knight's.

**Figures**
- Two views are drawn and two mirrored, so the sword arm changes sides. Four drawn views do not fit in one texture a phone can load.
- 107 drawings a view, not 88, because thrust, chop, shot, cast and ready are movements of their own here. A strike is the brief's own 3+1+2+2.
- Armour does not wear in this game, so wear is shown on steel. Panic is a walk of its own only in the Tower. The palette shader stayed.

**The audit**
- *Potions and barricades* are no longer sold for gems. The Workshop opens later than the first fight, so a new account finds one of each.
- *Seven stars* are not built. Promotion ends at six, and expeditions that run alone would take away the one thing the game is about: that it was your order.
- *Mutiny* already existed, at loyalty below 28 for three people. Below 15 it would never come, because people desert first, at 20.
- *Hometowns:* worked out from the seed alone, so for people who were levied or came through the other banner it is a little less exact.
- *Extra traits for people from hard worlds* are not built: hard worlds already pay more, and a gift on top would make the hardest the easiest.
- *Core memories* (being saved, seeing somebody die, being left behind, a promotion) are never pushed out by ordinary ones. At sixteen the oldest goes after all, so that a save cannot grow without end.

## The living lobby, 30 December 2026
From the master prompt, Phase 1. Done as written unless it is listed here.
- **Rations are eaten by the meal.** The prompt speaks of rations for a shift. This game has always charged half a ration when somebody eats, so there is no shift charge that could be paid twice.
- **Time also waits** behind a page that fills the screen, while there is nobody at home, and while a report or a choice is open. Nobody should lose hours to reading.
- **Out of sight** means minimised or hidden: from then on it is one hour for three outside, as with the game closed. A window that only lost the focus lives on.
- **Refusals are rare on purpose:** only below 30 loyalty or above 85 stress, once a day, for four hours. An order to somebody content is never refused.
- **What people choose is weighted chance** among the best three. It comes from a stream for each person and hour (LIFE), so everybody else's day stays as it was when one more person arrives.
- **Long shifts are not a matter of choice.** Whoever was asked to stay works until they cannot, as before.
- **Supper is laid at 19:00** for whoever is half hungry, and the kitchen is dark at night. Before, everybody ate every fourteen hours, also at two in the morning.

## Those who remember, 30 December 2026
- **Contracts for a hero come only from the three Masters you know.** The checklist lets any Master ask. Somebody lent to a stranger is only a number, and lending should cost a name.
- **Nobody is sent away twice.** Whoever came back has been through it once, and the second time would only be a cheaper version of the same story.
- **Whoever remembers takes somebody's place.** An enemy with a grudge, or somebody left behind, stands in for others of the same worth. As extra people they turned 9 of 40 wins on level 10 into 1 or 2.

## Floors 11 to 20, 30 December 2026
- **Two lands of five floors, not one of ten.** The design names both in one bracket (Sunken Ruin and Dragon's Nest). Each has its own rule and its own boss.
- **Water slows by armour alone** and never hurts. Drowning would be a second clock on top of the time limit.
- **The bell raises the drowned once each,** with 45% of their health. Without an end to it the answer would be to outlast it, and not to find who rings.
- **The dragon is whole.** The design has a half-black dragon that is to be subjugated. Taming one is a story for later.

## Floors 21 to 30, 30 December 2026
- **Two halves again.** The design asks for one Frozen Bastion with a blizzard. The snow is on the road there, and the fortress has ice. In the first half iron is a burden, in the second it is what holds.
- **Not required, only better.** The design says these floors require warm rations and fire mages. A locked door for whoever has no mage would be a wall by luck. Hearths stand on every floor, and food and fire make it easier.
- **Food goes along by itself** and is taken from the larder. A button for it would be pressed every time.
- **Nobody is blind.** Snow shortens how far people shoot, not what the player sees. Hiding the fight from the player would only hide why somebody died.
- **Cold takes breath long before it takes health,** and it is written over whoever has it.

## The other stair, 30 December 2026
- **One squad more, not two.** The checklist asks for a second and a third. A third fight at once means one nobody follows, and deaths nobody saw.
- **Out of sight on purpose.** You hear from them and cannot command them. Two fights to steer would be micromanagement.
- **Not where a boss waits,** and not before Floor 6: nobody has ten people before that.
- **They fall back when fewer than half stand,** which the first squad never does by itself. Nobody is there to call them home.

## High stars, 30 December 2026
- **A condition can be broken.** They come along anyway and hold it against you. A refusal would only be a locked door.
- **No looks of their own yet.** Rank already changes armour and cape. More is on the art side.
- **Nothing exclusive on a banner.** A weapon becomes somebody's by what the two of them did.

## Reputation, the fairy and the company, 30 December 2026
- **The fairy lies on orders, and not to harm.** She reads out what the company asks her to, one line of it about herself. She owns up to that one. What she wants for herself she always says, and what she does on her own
  she announces a day ahead and tells again afterwards (`core/ai/FairyWish.gd`). A no costs her advice about squads for three days: she says so, and it stands where the advice would.
- **The client cracks only in words** (`Company.crack`): the line on the title, the foot of the plaza, one line in the Codex. No false errors, nothing about saves or money, nothing that moves or blocks. Before something has been
  found out in that account there is none.
- **The terms are part of the story**, and the page says so at its foot. There is nothing to agree to.
- **The dead are told loudest and weigh little.** What the Master chose to do weighs more. Otherwise whoever is losing people would be sent worse beginners for it, and losing would feed itself.
- **A reputation fades** (half in twenty days) and is several stories, not one number. Whoever your people carried home has heard nothing: they saw it for themselves.

## The server, 30 December 2026
From `docs/ONLINE_PLAN.md`, steps 2 to 4. Done as planned unless it is listed here.
- **Offline is still there and still the default.** The plan says no server, no game. That holds for an account on a server, not for the one on the device.
- **The device does each command itself as well,** not only the fight, and is corrected if the server comes to something else. Otherwise every tap would wait for the line.
- **Only this computer can be dialled** until the line is encrypted.
- **A fight nobody watches ends after ten minutes of it** even if nothing in it moves any more: whoever stands walks home without a reward.
- **The daily copy stays on the same disk.** The plan wants a second place, and there is none yet.

## The village, 30 December 2026
- **A village instead of hundreds of people.** The checklist asks for a base of hundreds. An hour of a base with 120 people simulated in full took up to 0.4 seconds, and nobody grows fond of 200 names. The people one knows stay about thirty; the rest are houses with a name and a number.
- **Nothing to run there.** No posts, no beds, no buildings. It answers to how the Master is spoken of.
- **Whoever comes out of a house costs nothing,** and that house mourns them. It is not a cheaper banner: at most one asks in nine days, and only when a bed is free.

## Seasons and a real ranking, 30 December 2026
- **A season runs on the account's own calendar,** not on the real one. In the novel's kind of game a season ends on a date and whoever was away has missed it. Here it waits, and playing every day gains nothing. The price: two people on a server are not in the same season at the same time.
- **It begins only with a yes.** Its rules change what is wise, and somebody in the middle of something else should not have that done to them.
- **It pays no gold, gems or renown.** What it leaves is for the people in it: a friend, a new face, a name brought home. Otherwise saying no would be a mistake and the ranking would count seasons.
- **Four, and they come round again.** Each asks for something the rest of the game does not: company, room, everybody's turn, going back.
- **Pay does not follow the real ranking.** Only the invented 24 decide the daily gold. Real people should not cost each other anything by playing.
- **The Crack is only a look.** No raids on people who are asleep, nothing that can be taken, and no contracts between accounts: a person sent to a real stranger needs both sides to be safe against cheating first.

## From the owner's chapter notes, 30 December 2026
See `docs/research/chapter_notes_compared.md` for the whole list.
- **Weekday dungeons** never pay gems, and their enemies are weaker than in the first version (`hard` in `data/doors.json`).
- **A strike** ends with your word or without it. Breaking it stops everybody involved for 36 hours; nobody is killed by a strike.
- **Officers** never summon, sacrifice or send anybody into the Tower. They do small things at dawn (`Officers.gd`) and propose the rest (`Proposals.gd`).
- **A strike and the rebellion** are two things. A strike is about one demand and your word (`Strike.gd`); the rebellion has a leader and sides, and people can leave (`Revolt.gd`). The rebellion does not begin while a strike is open.
- **A goal that changes** comes on Floors 4, 6, 7 and 8 only, four times in ten, when the last band is still to come. Bosses, missions and dungeons keep their goal.
- **Holding back** pulls blows to 72%; whoever is under 30% health gives up. Bosses never do. Vengeful and Cold-Blooded people do not listen. Nobody is captured. Pay is the same, but elites who were let go bring no gems.
- **The second squad** steps in only for somebody who fell, so never more than five fight. It costs 50 energy and a pair of hands at the portal.
- **Watching a fight again** keeps the last expedition only, about 37 KB in the save. After a change to the rules an old fight can come out differently, and the screen says so.

## Two versions of Floors 11 to 20, 30 December 2026
- **Two were built at the same time.** The Drowned Streets and the Nest stayed, because Floors 21 to 30 are balanced on them. The other one, the Sunken Ruin with its Brood Mother, its venom and its Half-Black Dragon, is in commit `e2c1aba` and may come back as a side door.
## Floors 11 to 20, 30 December 2026
- **The land is the Sunken Ruin** (`biomes` in `data/floors_1_20.json`, `core/combat/Depths.gd`). A pool slows people to 80%, and iron counts three times over in it. Whoever bought the riding book during that fight, and everybody who lives there, is not slowed.
- **The drowned get up once**, only if they fall in water, and can be put down for good while they lie there. They never run and never give up, so holding back does nothing with them.
- **Venom and acid lie on the ground for a few seconds.** At most nine patches at once, and they are kept in the save.
- **The half-black dragon** is our own: a dragon the summoning light took hold of and did not get all of. He shows where he will breathe two seconds before he does, and breaking his throat takes 45% of the breath away.
- **Levels asked run from 21 to 39.** From about Floor 17 that means people of four stars, because three stars stop at level 30.

## Touch, 30 December 2026, asked for by the owner
- **One finger that moves looks around**, at home and in a fight, and a throw keeps going for a moment. The document (Part VI, 2) keeps the camera for two fingers. Two fingers still pinch, and either may stay down and go on dragging.
- **An order in a fight** is a drag that starts on the squad, or one that holds still first (250 ms) from anywhere. A quick drag beside the squad costs no Command Energy. After five seconds the view drifts back to the squad.
- **Lifting somebody at home** takes 250 ms of holding still, not 180. Letting go without having moved opens their page.

## Minds that learn, 30 December 2026, asked for by the owner
The document has fixed judgement for everybody in a fight. Now, and only through what happened to them (all of it in `docs/EVOLUTION.md`):
- **People change how they fight.** Bounded, against one sort of enemy at a time, tried before it is kept. Their page says what and why.
- **A squad that stays together** agrees sooner and shares what it trusts. Somebody new makes that weaker until they have been up a few times.
- **The enemy learns** whom to go for from whoever of them got away, floor by floor, and forgets. Never more health, damage or speed. The page before the door says what, from whom, and what helps. Kill everybody and nobody tells.
- **The house has customs**, taught and picked up, never a memory of somebody else's life.
- **People make up techniques**, one sentence of when, then and price, and teach them. What is taught is a school, which can part and die out. `docs/SCHOOLS.md`.
- **Enemies can hear of you from another player's Tower**, by a short code with nothing private in it.
- **A network of 107 numbers** leans squads a little, trained beforehand, no service behind it. `docs/EVOLUTION.md`, 8.
- **Plain floors are open country**, not strips from left to right, because the owner asked for it. Woods, water, crags and fallen towns out of the seed, dark until somebody has laid eyes on it. The document's strips stay for every other kind of floor. `docs/EXPLORING.md`.
- **People grab what lies there** when a fight goes wrong: a fallen friend's weapon, a blade when cornered, something to throw, a flask. The document only replaces broken weapons.
- **The Promotion Chamber can be seen into.** The document has the camera go dark and leaves a heart monitor and a voice. Now one goes along through rooms made of that person's own past and holds the light. The monitor is still there. The trial itself is worked out as before; new is that somebody who lost it comes out alive, without a star, if every room was faced (asked for by the owner).
