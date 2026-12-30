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
- Of two techniques the one fewer people know is taught first.

## Word from another Tower
- What the enemies of one player have learned (Folk, in EVOLUTION.md) can be copied as a code of at most 43 letters and told in another player's Tower. No server.
- In it: a number the Tower is called by, up to five floors, how sure they are of each thing. **No name, nothing typed, nothing about the house or the player.** The number cannot be turned back into the seed.
- A fifth is lost on the way, it fades like everything they know, and one code a day is heard. Scouts say it before anybody goes up, with what helps against it.
- A code can hold nothing the enemies could not have learned by themselves, and cannot make them afraid. One wrong letter and it is refused; a wrong one changes nothing.
- There is no reward for hearing one but the harder fight, and the Archive remembering that you cleared it anyway.

## Where it is
| What | File | Saved in |
|---|---|---|
| Techniques: parts, making one, what it does in a fight | `core/school/Forms.gd`, `data/forms.json` | `HeroData.fused_skills` |
| Schools: teaching, changing, branching, ending | `core/school/Schools.gd` | `GameSession.evolve.schools`, `HeroData.forming` |
| Codes | `core/evolve/Rumour.gd`, `data/rumours.json` | `GameSession.evolve.towers` |
| Measuring | `tests/FormTrial.gd`, `tests/Climb.gd` | |
| Checks | `tests/cases/x_schools.gd`, `tests/cases/x_rumour.gd` | |

## What was measured
@@MEASURED@@

## Found by a review that tried to break it, and fixed
A technique reached across the floor and through walls; one goblin could die twice in a sweep; techniques went off on a quiet watch; a lesson nobody could finish kept somebody from ever making their own; a new school could take the place of an old one after a damaged save; a branch forgot its parent after one generation; a code could make enemies cowardly; a founder's second technique was never taught.

## Not known
- Nobody has played with it. Whether anybody notices or likes it is open.
- Not measured on a tablet or phone.
- Enemies have no schools.
