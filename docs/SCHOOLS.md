# Techniques nobody wrote down, the schools that carry them, and word between Towers

Asked for by the owner on 30 December 2026. People learning how to fight is in [EVOLUTION.md](EVOLUTION.md); this is what they make of it.

## Techniques of their own
- Somebody with 5 expeditions and level 5 in their weapon may come home with a technique they made up. A second one from level 8. Never more than two with one weapon.
- It is one sentence out of three parts: **when** something happens, **then** they do that, at a **price**. "Quiet Knock. From the side or behind, the enemy reels and loses their swing. They are slow to swing again after it."
- What sets it off comes from what they have done most (dodges, blocks, first blows ...). What they do, and what they pay, comes from who they are. The dice only choose among what fits.
- 12 moments, 14 answers, 8 prices, 14 weapons; not everything goes with everything. Dearer is stronger, stronger comes less often.
- It reaches as far as the weapon does, never through a wall, never on a quiet watch, and never sets off another one.
- The name of it holds all of it: `form:sword:behind:stagger:slow:1`. That is all a save needs, and why nothing else had to change to carry it. Anything that is not a possible technique is thrown away on loading.

## Schools
- Whoever is taught by somebody with a technique (the lessons there already were) learns it after eight hours together. That day it is a **school**: a name, a founder, and the three things the founder does most.
- Some pupils do it their own way: more often the proud, less often the loyal. If they teach that, their school has **parted** from the old one.
- Whoever belongs to one comes to fight a little more like its founder, never all the way.
- When nobody alive knows any of its techniques it is **over**, and stays in the Archive with the day.
- What is shown with a sword can be learned with an axe, wherever the parts make sense: blades and poles, bows, staffs, and those who tend are four kinds of hands.
- Lessons are one way. The other is practising together of a morning: one pair a day for each kind of hands, with whoever they get on with.
- Somebody with a technique of their own can still learn a second one.
- Of two techniques the one fewer people know is taught first.

## Word from another Tower
- What the enemies of one player have learned (Folk, in EVOLUTION.md) can be copied as a code of at most 43 letters and told in another player's Tower. No server.
- In it: a number the Tower is called by, up to five floors, how sure they are of each thing. **No name, nothing typed, nothing about the house or the player.** The number cannot be turned back into the seed.
- A fifth is lost on the way, it fades like everything they know, and one code a day is heard. Scouts say it before anybody goes up, with what helps against it.
- A code can hold nothing the enemies could not have learned by themselves, and cannot make them afraid. One wrong letter and it is refused; a wrong one changes nothing.
- There is no reward for hearing one but the harder fight, and the Archive remembering that you cleared it anyway.

## Stolen
- An enemy who gets away having seen a technique twice takes it along. On that floor **one** of them has it from then on: the first who lands a blow, never a chieftain.
- It carries your name for it, is weaker than yours and comes every 11 seconds at most. Six of the fourteen answers can be copied.
- The page before the door says what it is and whose. **Kill the one who has it and the floor has lost it.** It is also forgotten when they forget you.

## Where it is
| What | File | Saved in |
|---|---|---|
| Techniques: parts, making one, what it does in a fight | `core/school/Forms.gd`, `data/forms.json` | `HeroData.fused_skills` |
| Schools: teaching, changing, branching, ending | `core/school/Schools.gd` | `GameSession.evolve.schools`, `HeroData.forming` |
| What they copy | `core/evolve/Stolen.gd`, "stolen" in `data/forms.json` | `GameSession.evolve.folk`, `CombatSimulator.mind` |
| Codes | `core/evolve/Rumour.gd`, `data/rumours.json` | `GameSession.evolve.towers` |
| Measuring | `tests/FormTrial.gd`, `tests/Climb.gd` | |
| Checks | `tests/cases/x_schools.gd`, `tests/cases/x_rumour.gd` | |

## What was measured
On a computer, 30 December 2026. The figure after +- is one standard error.

**Are techniques too strong?** The same fights with and without one each, 360 pairs on floors 4, 14, 18 and 22: worth +0.012 +- 0.015, 247 won against 239. They are used about once in 80 seconds by each person. They change how a fight looks, not who wins it.

**Does a stolen one make a floor harder?** 288 pairs, one enemy with one against none: worth -0.004 +- 0.016, 185 won against 190. It is something to watch out for, not a wall.

**Do schools happen by themselves?** Whole accounts of a simulated player, 60 climbs each:

| | 12 accounts, lessons only | 16 accounts, as it is now |
|---|---|---|
| schools an account | 1.2 | 4.4 |
| pupils a school | 1.1 | 2.3 |
| parted from another | 0 of 15 | 12 of 71 |
| over by the end | 4 of 15 | 17 of 71 |
| accounts without any | 3 | 0 |
| floors reached, buried | 24.1, 34.9 | 22.6, 31.1 |

With 14 weapons among 27 people a school of one weapon ran out of pupils at once. That is why techniques go from one weapon to another, and why people practise together. Of 203 techniques held at the end, 126 were different. The floors differ by no more than luck does between so few accounts (one account is off by about 4.5).


## Found by a review that tried to break it, and fixed
A technique reached across the floor and through walls; one goblin could die twice in a sweep; techniques went off on a quiet watch; a lesson nobody could finish kept somebody from ever making their own; a new school could take the place of an old one after a damaged save; a branch forgot its parent after one generation; a code could make enemies cowardly; a founder's second technique was never taught.

## Not known
- Nobody has played with it. Whether anybody notices or likes it is open.
- Not measured on a tablet or phone.
- Enemies copy one technique a floor. They have no schools of their own.
