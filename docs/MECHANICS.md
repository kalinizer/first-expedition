# Seven things to decide on a floor

Asked for by the owner on 31 December 2026. This is the design; what is built is ticked at the end.

## What other games taught

From one round of searching the web on 31 December 2026. These are reports and players' posts, mostly not studies, and no designer's talk on them was found.

| Seen in | What went wrong or right there | Rule here |
|---|---|---|
| Darkest Dungeon, camping | A player [did not know that camping can bring an attack](https://steamcommunity.com/app/262060/discussions/0/1694923613859603814). | What may come, and how likely, is written on the button before the fire is lit. |
| Darkest Dungeon 2, affinity | The studio [reworked it](https://www.pcgamesn.com/darkest-dungeon-2/update-relationship-system): fewer big moments, and clearer what annoys whom. | A pair has one move, it comes at most once a fight, and their page says what sets it off. |
| XCOM 2, captured soldiers | Players [could not tell whether a rescue would ever come](https://steamcommunity.com/app/268500/discussions/0/1700542332315433520). | The way to them is open the next morning. The last day is written down. |
| Divinity: Original Sin | [The ground is a tool](https://larian.com/support/faqs/what-is-environment-interaction_35): one thing done to it hits everybody who stands there. | Few kinds of ground, each with one clear use, for both sides. |
| Shin Megami Tensei, talking to demons | [Random answers, and payment lost for nothing](https://www.cbr.com/shin-megami-tensei-v-demon-negotiation-improvements-tips/). The voices are what people like. | The reasons for the chance are listed. Nothing is paid unless they accept. |
| Death Stranding, what others built | [Things left behind help whoever comes later](https://pcgamer.com/quiet-co-operation-with-other-players-makes-death-stranding-special). | What a squad leaves has the name of whoever left it. |

## What is there already and is used, not built again

`Turn` (a goal that changes in the middle), `LeftBehind` (somebody of another Master with the enemy), `Mercy` (holding back, giving up), `Errands`, `Winter`
(fires), `Explore` (parts of the land, bands, finds), `Grab`, `Trace`, `Witness` (who saw what), the bonds.

## The seven

1. **Camp.** On open land, once half of it is seen and nobody is near, the squad can light a fire. It takes a while. Everybody gets back health, breath and
   warmth, and one thing happens between two of them: somebody patches a wound, teaches, makes up, or tells of a dead friend. Whoever is most awake keeps
   watch. The fire is seen: a band that is still out there may come. The watch decides how early it is heard. Once a floor.
2. **Left behind.** A squad on its way out can leave one thing on that floor: supplies or a warning. The next squad there finds it with the
   name on it. What lies there for long, the enemy finds first.
3. **Taken, not dead.** Somebody who goes down while the others have to leave may be dragged off. Nobody is told they are dead. There is a last day and a
   floor. Bring them back and they are changed by it. Too late, and they are dead for good. Never more than one at a time, and death stays the rule.
4. **The land as a weapon.** Ice breaks under the heavy ones, dry grass burns, a cracked wall comes down. People use it when it is worth it, the player can
   point at it, and the enemy may do the same.
5. **Moves for two.** Two who trust each other far enough find one move, made out of how both of them fight. Once a fight. It is gone when one of them is.
6. **Something else up there.** A village on fire, a deserter, two sides of the enemy at each other's throats. The squad says what it sees, the player
   chooses, and not choosing is a choice.
7. **Words first.** A band that has not attacked yet can be paid, scared or talked round. What speaks for it and against it is listed.

## Rules for all of them

- `core/` decides, chance comes from a stream of its own, numbers and lines are in `data/mechanics.json`. Old saves load, a fight under way ends as it would have.
- Nothing that happens to a person is hidden from the player, and nothing undoes a choice in secret.
- Each has a switch, a test of its own, and is measured against the same fights without it before it stays.

## Built

- [x] Camp. The simulated player lights one when the squad is worn out for what it risks. No person has played it.
- [x] Left behind: `core/tower/Cache.gd`. Supplies cost 8 rations at home. A marked way was dropped: they already know the direction of the goal, so it would have said nothing.
- [x] Taken: `core/tower/Taken.gd`. With the portal open and somebody else out, far from all the others, or when nobody came back at all; one at a time; seven days. The first version had only the first of the three, and in 477 simulated trips it never happened once. `x_taken`.
- [x] The land as a weapon: `core/combat/Ground.gd`. Walls, dry grass, thin ice. Goblins with fire use the grass. `x_ground`.
- [x] Moves for two: `core/combat/Pairs.gd`. Found by friends after a won fight, made of how both of them fight. `x_ground`.
- [x] Something else up there: `core/combat/Surprise.gd`, on open land; the strips have `Turn` already. The hint on every button says what it does, and `x_surprise` checks that it does. Told nothing, the one who leads decides.
- [x] Words first: `core/combat/Parley.gd`. Goblins and hobgoblins only, at most one band a floor, nine seconds for an answer. 120 fights with and without it, same seeds, on Floors 2, 4, 7 and 8, the simulated player answering: won 4.2 points more often (standard error 2.5), 0.09 fewer dead a fight (0.11), so a small help at most. A band that was paid took 414 gold on average. No person has played it. `x_parley`.

## After the seven

- [x] The road to a star: `core/citadel/StarRoad.gd`. Promotion costs stones that grow with the star (2, 5, 10, 20, 35) and says beforehand what it depends on; lining the walls with stones makes them steadier, lamp oil forgives one dark room, and an Unlit Star takes somebody one star past the most they had in them. Writs: Floor 5 gives one for a three star, Floors 10, 20 and 30 one for a four star, and a three star comes within 40 calls at the latest. The hard climb, from Floor 2: enemies 15% stronger for 1.5 times the experience and stones and 1.25 times the gold; the first win of a floor brings lamp oil. The simulated player taking it every time, four seeds: Floor 20 on day 44, 37, 23 and 31, against 18, 40, 22 and 2 without. At 25% it was too steep. No person has played it. `x_star_road`.
- [x] Last wishes: `core/ai/LastWish.gd`. A friend who saw it is asked for one thing: win that floor, see that somebody comes home, or stay away from the place. It stands on their page and at the door of that floor, with its last day. `x_wish`.
- [x] What goes into the pot: `core/combat/Pot.gd`. At a camp the best cook tries what was killed on the way. The first time it can go wrong; what has worked once is known at home for good. Nobody eats anything that can talk. `x_pot`.
- [x] Vows: `core/ai/Vows.gd`. Somebody who has a reason swears one of four things before a trip: not to step back while the friend stands who once pulled them out, that nobody is killed who gives up, no draught and no warm meal until a floor is won, or to bring everybody home. It makes them stronger and binds them, the Master can ask them not to, and kept or broken it stays with them and lies between them and the others. 120 pairs of fights for each, Floors 4, 7 and 12, the same fight with and without the vow, difference ± standard error: to stand, won 5.8 ± 3.6 points more often, 0.12 ± 0.12 fewer dead; to spare, won 5.0 ± 3.7 points less often, they do 241 ± 83 less damage; dry, won 0.0 ± 3.6, 0.00 ± 0.14 dead, 203 ± 75 more damage; to bring everybody home, won 6.7 ± 3.9 points more often, 0.04 ± 0.14 more dead, and broken in 33 of the 93 that were decided. Going dry first cost 0.26 ± 0.14 more dead a trip, because they ran after the worst enemy alone; it was softened and measured again on other seeds, which is the number above. No person has played it. `x_vow`.
- [x] A way back that hurts: `core/combat/WayBack.gd`. On open land from Floor 4 on, about one won trip in five has a way home of its own: the weather has turned, somebody has walked in on their tracks, or one of them has to be carried. Go now, wait, or leave half of the gold, rations and scrap and take the portal here. How likely it is that somebody is in the way stands under each button with what it is made of. Leaving the loot is always safe, and so is calling them back on the way: the floor stays won. 120 pairs of trips for each on Floors 4, 7 and 12, with such a way home and without, the simulated player choosing by the number; it came to a question in 81% (carried: 45%, for somebody has to be that badly hurt). Dead a trip, ± standard error: tracks +0.16 ± 0.05, carried +0.08 ± 0.04, weather +0.06 ± 0.04. Gold a trip: -440 ± 103, -334 ± 70, -130 ± 61. The first version sent four tired enemies, and nobody ever died of it even when they always went at once, so there was nothing to choose; now it is the largest band of the floor. Five of the trips were cut off by the 300 seconds of the measurement and count as not paid. No person has played it. `x_wayback`.
- [x] Echoes of bosses: `core/tower/Echo.gd`. Every won boss fight leaves a record: who struck last, in which order the squad stood at the end, how much of it went through the weak point, and which weapons were hardly tried. From six days later on, an echo of it can stand on that floor for a week, once per boss in fourteen days (seasons only run after a yes, so it counts days). It takes 40% less from the hand that struck last, hits a squad in the order it remembers 20% harder, and holds the old gap shut and another open, but only if the old one was really used. All of it stands at the door, with the prize. It has 12% more health than the boss of a patrol. 120 pairs of patrols each on Floors 3, 10 and 20, ± standard error: the same people in the same order won 20 ± 4 points less often (0.53 ± 0.19 more dead); in another order, against an ordinary boss met in that same order, 5 ± 4 points less often (0.03 ± 0.16 more dead). Twelve of those fights were cut off by the 300 seconds of the measurement and count as not won, eleven of them with an echo. No person has played it. `x_echo`.
- [x] Side rooms: `core/tower/TestRooms.gd`, screen `ui/overlays/TestRoomOverlay.gd`. Now and then a door is open for three days on a floor that is won, with nobody to fight behind it: hold a slab while somebody crawls under it, stay behind a locked door, wait in the dark, go without the only cup. The Master names who does what. Traits, past, strength, nerves, what they saw die on that floor and what lies between them are listed with their numbers, and the sum is the chance. A trait the Master does not know yet counts too, and the page says that it cannot be sure. One try, nobody dies, and the prize or the strain stays. Nothing is fought in there, so there is no pair of fights to measure. In 200 houses of 14 people each, ± standard error, the simulated player's choice stood at 59 to 64% on average for the four rooms (±0.8 at most) and people picked at random at 26 to 43% (±1.0 at most). No person has played it. `x_testroom`.

## Building the base your own way (section O of the list)

- **Moving buildings** (`core/citadel/Layout.gd`, `LayoutOverlay`): anything can stand anywhere on its ward that has room, turned up to 35 degrees.
- **Looks** (`Dress.gd`): wall, roof, colour and sign of each building. Never a bonus.
- **Paths and garden** (`Garden.gd`, `GardenOverlay`): paths, fences, lamps, benches, trees, trophies. People walk the paths, sit on the benches, and go round the fences. "Clear ground" marks what is to go: somebody with a shovel needs 4 hours a spot, 2 scrap come out of it, and nothing grows there again.
- **Place** (`Place.gd`): what stands beside what counts, and is said in words when it is put down.
- **More land** (`Outland.gd`, `LandOverlay`): after Floors 5, 10, 20 and 30 the wall of the courtyard can be moved out on one side. It costs 900, 2,200, 4,800 and 8,500 Gold and 18, 26, 36 and 48 hours of work. On it: a field (3 rations at dawn), a graveyard (grief passes a fifth sooner), or planks out over the edge, a jetty where there is water and a lookout where there is a drop. One of each.
- **Take a picture** (`HousePicture.gd`): the whole house as a file.
- **The year** (`core/world/Year.gd`): spring, summer, autumn, winter, seven days each, beginning somewhere in it by the seed. Looks and a word at dawn, no rule. Lands with palms, cactus or caps have none.
- **Furniture** (`Inside.gd`, `InsideOverlay`): beds, tables, shelves and tools in the Barracks, Mess Hall, Smithy, Workshop and Quarters are moved and turned on a drawing of the floor. Seats and workplaces go with them. Refused only where there is a wall, something else, or no way in any more.

## Floors with one clear problem (section F)
- **`core/tower/Twists.gd`, `data/twists.json`, `render/arena/TwistView.gd`**: nineteen kinds, among them a bell that calls, one lamp, a bridge for three, rising water, a plate somebody has to stand on, fog, a merchant in the middle of a fight, a floor where nobody is. Floors 2 to 10 always have one while they are explored, later ones in seven of ten, dealt so that none returns soon. It is said at the door once that kind has been met. Floor 1, sieges and bosses have none.

## A home that lives, and the Master (sections G and H)
- Evenings at the fire, rain on roofs, a watch, a tub, a dog, washing, things that break, guests at supper, trodden ways. Drawings of the Master, one sentence a week, orders with a reason, one apology, absence, a hero in command.

## Reasons to open it again (section I)
- A week at home (`core/citadel/Week.gd`), the floor of the week, codes of houses, far lights, small works, holding still, and a house that can be closed for good. Nothing is lost by staying away.

## People and loss (sections A and B)
- **`core/ai/Selves.gd`, `core/hero/Quirks.gd`, `core/hero/Called.gd`, `core/Lullaby.gd`**: haircuts by a friend, left hands, diaries, noises that grate, a question to the Master, a word taught and called in a fight, one thing from every floor on the sill, patches, laughter, a lullaby finished by somebody else.
- A death at home, with time to say goodbye.

## Blows with weight (section D)
- **`core/combat/Mishaps.gd`**: a blade stuck in a shield, open after a miss, a foot on a body, the last enemy runs, two friends collide, a weapon caught, up off one knee. In the picture: notches, dents, cuts, dirty boots, a last blow on a great one that differs.

## Sound and comfort (sections J and K)
- Blows sound of weapon and surface, dull behind a wall; no more than eight at once; music thins as the squad falls. Without sound, captions come by themselves.
- Every page is headed by its question, unknown words can be tapped, people are found by what they did and compared side by side, and the day's arrangements can be undone.

## Bosses with a way of their own (section E)
- **`core/tower/BossWays.gd`, `data/boss_ways.json`, `render/arena/BossView.gd`**, compared with `tests/BossTrial.gd`. From Floor 5 on every account has its own kind for each boss, none twice in thirty floors; the boss of Floor 3 stays plain. First half: one that does not want to fight, a couple, one that guards a bed, one that opens only when somebody stands under its blow, one that sheds its iron, one with bare hands, one that copies your orders, one that cannot be beaten the first time. Second half: it throws the furniture, hunts one person, puts out the lamps, or closes up in front. It is not simply quicker any more.
- For all of them: looked at first and without music, a voice, its room, a leader it singles out, a knee for breath when it charged at nothing, now and then a duel, people who run or stay when it falls, a slow death, and the prize on its belt (a trophy for the yard).
- Before it: what it did to others lies on the last two floors one walks about on. At home three people talk about it and one is wrong. Its name is known to whoever let somebody go, or talked with a band, on the floors before. What was broken of it stays broken (`BossMemory`).

## Weapons and styles (section M)
- **`core/combat/Strings.gd`, `data/strings.json`**: blows come in strings by weapon, road and trait. A quick one takes .72 of the time and has .72 of the strength, a slow one 1.3 of both, so a string changes the rhythm and hardly the outcome. 24 fights on Floors 4, 8 and 10: 17 won without, 19 with; 19 dead without, 23 with (`tests/StringTrial.gd`). Under skill level 2 there is one plain blow.
- **`render/motion/Stances.gd`, `data/stances.json`**: 98 moves written as where hands, blade, hips and feet are at a few moments, and worked out for each body the first time somebody needs them. To look at them: `tests/StanceSheet.gd`.
- **`render/arena/Wielding.gd`**: stance, drawing and putting away, the miss that turns an axe bearer round, loading, rest, and how it ends between two. Only to be seen; the rules know nothing of it. A flag is always carried upright.

## Weight and steps (section N)
- **`render/motion/Footwork.gd`**: near a foe people walk sideways and backwards and keep looking at them; standing, the weight goes from one leg to the other; the chest breathes, held during a blow; a free hand finds the wall somebody badly hurt stands by, or the shoulder of whoever is next to them. Only to be seen.
- **`Strings.turns`** in the rules: when whoever was meant falls before the blow comes, it goes on to somebody else within reach, once. Both sides do it, bosses do not.

## Map and floors (section P)
- **`core/tower/Trodden.gd`, `data/trodden.json`** keep what stays of a visit: the way the squad went (a point every 1.4 m), who fell where, the fireplace, notes and up to five marks. It goes into a fight as `mood["trodden"]`, so a replay sees the floor as it was then. Only won floors are changed by it; a first climb is as it always was.
- **Short ways**: between about half the floors there is a barred door that only opens from the upper one. Afterwards a visit to the lower floor can begin right behind its last band, for 70% of the pay.
- **Camps** stay where the fire was and take four things: fence, beds, kettle, a line with tins. Left alone for ten days (24 with a fence), one thing goes, in the end the place.
- **Lands over weeks**: hunted empty, they know you, grown over. One step every seven days, from how many were killed or spared and how long nobody came. It changes one band, one find, the light and what is said at the door.
- **Pages**: `TowerRound` (drag to turn and climb), `GroundSheet` with `GroundSketch` (the map, notes, marks, short way, camp).

## What is still open (items 14, 15, 16, 21)
- **`core/world/OpenEnds.gd`, `data/open_ends.json`** read two or three goals out of what is there: somebody taken, a word given to the dead, what was asked for, a story, what somebody wants for themselves. The same place asks one question when somebody leaves at a good moment, never the one from last time.
- **`ReturnCard`** after four hours away: three lines, that question, and what to do first. **`KeepCard`** paints a picture of a death or a won boss into the folder for pictures; nothing is sent.

## What stays on people and places (items 26, 27, 28, 30, 31)
- **`core/hero/Toll.gd`** ("toll" in `data/loss.json`) reads grey hair (0 to 4) and lines out of what somebody remembers and what never healed. Nothing is saved for it. It reaches pictures as the last field of `StarLook.FIELDS` ("grey") and as the second argument of `Palettes.hero_row`.
- **Blood**: `h.boots` is "blood" after a kill from close by and "bloody" from the third in one expedition; then it is on the clothes too (alpha above 1 in the `boots` colour of both figure shaders). Gone the next morning.
- **`render/arena/Graves.gd`**: stones where somebody fell on an earlier visit (`trodden["fell"]`); the first one near says the name.
- **`render/citadel/NamePlates.gd`**: who sleeps in the barracks and the Quarters, on boards. A dead one's stays as long as their bed.
- **The last moment**: `Rewatch.end` keeps who fell, when, and which friend was near. `GameState.skip_replay` runs the fight up to three seconds before without drawing it.

## What friends who test it get (items 6, 19, 96, 234, 235, 236, 289, 303)
- **`core/combat/Above.gd`**: once, on the very first climb and between two fights, something heavy walks overhead and everybody stops. Its state lies in `sim.mind`, never in `sim.tour` (whose keys mean exploring).
- **`Carriage.odd`**: one odd thing for life (scarf, roll, plume, sash, sleeve) in a colour of its own, unless they carry something of a dead friend.
- **`core/ai/LifeStory.gd`, `ui/overlays/LifeFilm.gd`**: the scenes of a life are kept with the dead and shown at the places where they were. `CitadelCrowd.shade` is who stands there.
- **`ui/parts/LastBlow.gd`**: when somebody falls a second camera takes one picture from near, without the HUD. It is kept small beside the save (60 at most) and drawn as pencil by `pencil.gdshader`.
- **`GameSession.fight_from`**: on from any moment of a fight that is being watched, as practice. Not on a server, which counts a fight from its first step.
- **`ui/overlays/FourQuestions.gd`** after twenty minutes at home, once, kept on the device. **`core/world/DayTwelve.gd`**: a start with eight people, offered only where no save exists.
- **Build number**: `config/version` in `project.godot` is what a report and the server's greeting say. Raise it together with `version/code` in the export presets (`x_testers` checks it).

## What the light is, and a house without it (items 288, 290, 291, 292, 298, 299, 302)
- **`data/why.json`, "light"**: once the ten finds (or somebody's memory) have said what the light is, calling, the Pad and the Chamber each say what they have to do with it, the Archive says how the end, the lie and the light belong together, and the door of Floor 30 answers the last question.
- **`core/world/Unlit.gd`**: a week without a call and somebody comes on foot, then one every five days while there is a bed. They trust the house sooner, and so does everybody else.
- **`Tune.light()`**: three notes before everybody's own at arrival, the other way round at a grave, and again when the ten finds are laid out and at the last door.
- **Theories in the body** (`WhyUs.believes`, `HomeFeelings`): whoever thinks they are dead eats late and lets the bowl stand; whoever thinks that the Master knows looks up.

## The house heard (items 56, 75, 304)
- `Soundscape.rooms`: bowls and chairs at the mess, pages at the tactics table, coughing in the infirmary, by what people really do there. A laugh across the yard at most once a minute.
- For a week after a death the flute does not play (`base_day_gone`, written by `tools/sound/music.py`). The music also rests by itself: 138 seconds on, 95 off, and then there is only wind and people.

## Feet while hands are busy, and what armour covers (items 245, 247, 248, 295)
- **`core/combat/Onward.gd`**: a dagger goes round to the back of whoever looks elsewhere; an archer walks backwards while drawing and shoots at .85; a crossbow is loaded behind a friend's shield, where .55 of an arrow arrives.
- **`Anatomy.covered`**, "covers" in `data/heroes.json`: armour takes more off a blow to the chest and little or nothing off one to the head. Over a fight it is worth what it was.

## Places, hands and monsters up close (items 287, 293, 294, 301)
- **Landmarks**: every kind of place has one tall thing of its own (`landmarks` in `data/places.json`, drawn by `render/arena/Landmark.gd`), always where nobody walks (`Places.landmark`), named on the map in the fight when it is large.
- **Hands at home**: moves that begin with `do_` in `data/stances.json` change only arms and hands, so the legs stay as they sit or kneel. `CitadelCrowd.busy_with` says who eats, drinks, mends, whets or washes; `HandThings` puts the bowl, cup, shirt, stone or rag into the palm. Nobody in mourning does any of it.
- **Monsters**: each is a little larger or smaller than the next of its kind (0.90 to 1.12, only in the picture), and carries its own blood the more it is hurt. Stone and eggs do not bleed.
- **A shield goes by the blade** (`ArenaView._by_the_blade`): in the last tenth of a second it meets the steel that is really there, not the one in the drawing.
- **Arcs in play**: `tests/Days.gd` counts them. The sixth argument lets its accounts climb above Floor 3, where people die; without that most arcs cannot begin.

## Several floors in one trip (item 296)
- **`core/tower/Trip.gd`, `data/trip.json`**: after a won floor without a boss, siege, mission or side door, the same squad may go up if the next floor is as plain. At most five in a row. Health gets back what a fire gives (`Camp`, half as much again with straw on that floor); wounds, stress, torn limbs and broken weapons stay. Each floor in a row pays 15% more. Whoever is badly hurt or afraid asks to go home, and it is remembered either way. A choice waiting at home waits until they are back. Test `x_trip`.

