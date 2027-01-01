# Master prompt: see them, know them, lose them

For a coding agent in this repository. Written 1 January 2027 from build 24 (`48de99e`), from research by four models and from measurements. Paste everything from "The task" down, or say: *Read docs/MASTER_PROMPT.md and take the first phase that is not ticked.*

Marks: **[M]** measured or read in this repository. **[S]** from a source that was opened, see the end. **[T]** a starting value that has to be tried.

## The task

Make First Expedition a game in which a stranger can point at one small figure after twenty minutes and say who that is, what they went through, and what it would mean to lose them.

There are already more systems than anybody has seen [M]. So this is not a list of new ones. It has one idea and four phases that carry it.

### The idea: the game notices the stories its people are living
Every deed that matters is already written down once, with who did it, who saw it and what each of them believes (`core/mesh/Deeds.gd`, `Minds.gd`) [M]. **Arcs** read that record and look for shapes a person would retell:

> She pulled him out on Floor 4. He told it the other way round, and you let it stand. Today he carries her sword to the floor where she fell.

An arc changes no number and rolls no dice. It only decides **what is shown, where and when**: at the door, in the fight, in the morning, on the body, at the grave. In research this is called story sifting [S]. RimWorld's designer calls the reason for it the player model: only what the player notices exists [S].

Whether any shipped game does exactly this is not known. Never claim that nobody has.

## Rules that hold in every phase
1. Read `docs/CONTINUE.md`, `AGENTS.md`, `HANDOFF.md`, `docs/ART_STYLE.md` and the code you will touch. Build on what is there.
2. Attachment and loss first. Little to manage. At most one decision a day.
3. Chance only from `DeterministicStream`, with a new tag for anything new. Old saves load. What changes a fight is saved with it.
4. `core/` decides, `render/` and `ui/` only show.
5. Never change a test to make it pass. Every new rule gets a check that fails without it.
6. Adult, drawn, ink lines, hard shadow, manhwa proportions. Not soft, doll-like or Sims-like, no large eyes. Original designs. No AI images and no AI models. Only recorded sounds.
7. Measure before and after, look at the pictures yourself, and say what got worse. A number that is met by an ugly picture is not met.
8. Names of parts in `assets/live` and the order of genes never change: every saved person depends on them.
9. 8 GB of memory: one Blender and two Godot processes at most. Nothing is pushed, published or bought without the owner's yes.

## Phase 1: see them
**Why first:** three models looked at build 24 independently and all named this. In one fight on Floor 1 the middle brightness of a fighter was 27 to 40 of 255 and that of the ground 104 [M]. People share one stance, one pair of legs and one pair of boots [M].

**Measure with** `tests/SeeThem.gd` (real fights) and `tools/dev/see.py`.

1. **Value.** The dark steps of cloth, leather and hair are the cause; the shader already starts at step 1, so a higher minimum there does nothing [M]. Lift them where figures get their colours (`render/hero/Palettes.gd`), keep the order of dark and light people, leave portraits alone. Chest and head lighter than legs and feet.
2. **Edge.** One hard step of light along the upper outline (`live_figure.gdshader`). No extra pass.
3. **Ground.** Calmer under a fight, and no dark patches the size of a person (`world_ground.gdshader`). Rain thinner and fainter (`rain.gdshader`, `FloorWeather.gd`).
4. **Outline.** Filled in black and without weapons, five people must be told apart: stances by temper and trade, at least three kinds of boots, tapered calves, one thing on each outfit that is not the same left and right.
5. **Weapons** wide enough to be seen at 100 pixels.
6. **The screen.** Small orders are small. Speech never lies on a fighter.

**Done when:** in six fights on six lands fighters and the ground differ by at least 30 [T] and never less than in build 24; the ground swings less than in build 24; any two of five outlines differ by at least 15 % [T]; no step of a fight got more than 5 % slower; the owner likes the pictures.

## Phase 2: their body remembers
Portraits show scars and the menus name a weapon's first owner. The figures on the field show neither [M].
1. Wounds that never healed (`lasting_marks`) on the live figure: scar, burn, patch, limp, a bound arm.
2. A weapon or armour that was somebody's carries a strip of cloth in **their** colour. It is the same colour on the grave.
3. The place of a death is kept (`MemorialArchive.record_death`): floor and spot. Going back, something small stands there. Whoever was close to them pauses, and it is one line in `Bearing.parts`, never a second bonus.

**Done when:** each is on screen in a real fight, survives saving, and a save without it loads. Nobody has more than two such marks at once.

## Phase 3: arcs
`core/mesh/Arcs.gd`, `data/arcs.json`. An arc is a pattern over deeds: who, what has to have happened in what order, what must not have happened since, how much it weighs, and which ending each next deed would be.

Begin with eight, all from things that are recorded already: a life owed, a dead friend's weapon, a lie that stands, the only one who came back, a word you broke, a pupil who outgrew the teacher, two enemies who needed each other, back to where it happened.

- One arc a person, three in the house at once, the heaviest first. An arc ends, or fades after some days. What was told once does not come back in the same words.
- **Where it shows, one place at a time:** the door (who goes, and what this floor is to them) · the fight (one thin line between two people and at most two words, and never more than one every 20 seconds) · the morning page · their own page, as three sentences at most · the grave.
- The player can follow one person. That one's arc comes first. Nothing else to manage.
- Every sentence is true: it names the deeds it comes from, and they can be opened.

**The known way to fail:** Darkest Dungeon II's makers wrote that frequent interruptions clogged their fights and that they wanted relationships to be less of a spectator sport [S]. So: never stop a fight for an arc, never take a decision away, and if testers skip it, show less.

**Done when:** `x_arcs` proves for each of the eight that it is found, is not found when one deed is missing, ends, and survives saving; a fight with arcs shown is blow for blow the same as without; and over ten simulated accounts of 40 days each sees between 3 and 12 arcs [T].

## Phase 4: less at once
1. **One morning page:** one decision, one thing about a person, one thing about the world. Everything else waits in the list.
2. One account per death: what the survivor says and what went round become one card with one answer (`Accounts.gd`, `Witness.gd`).
3. Until Floor 10: no schools, seasons, rival boards or word between Towers in the menus. They go on working.
4. Salin stays off until people have played without it.
5. **The first 20 minutes:** summon, house, send, watch, come home, in that order, with real play from the first minute. Somebody is waiting at home at the end.
6. Same five again: one tap. A text size setting.

**Done when:** a new account shows at most one card a morning for ten days, and nothing that the tests reach has become unreachable.

### Where it stands (1 January 2027)
- **Phase 1:** outlines: done, the two most alike differ by 31 to 34 %. Feet clear the cards on the six floors. The 30 steps of brightness are **not** reached on Floors 7 and 17, and lighter clothes would be the wrong way: ours are already darker than the ground. Instead a pale line stands outside the ink (`live_edge.gdshader`). Fog lies thinner over people.
- **Phase 2:** done. At fight size a scar cannot be seen and linen only as a light patch: they are for the camera close up, the page and the base.
- **Phase 3:** done. Eight accounts of 40 days: 3 to 7 arcs each, 23 of 37 a life owed. Seen in real play: six of eight kinds. `broken_word` and `needed` are proved by tests only, because the test player settles every feud and seldom gives its word.
- **Phase 4:** `core/citadel/Today.gd`, `tests/cases/x_today.gd`. In the first ten days at most one card a day (before: two). "Everyone came back" never asks in those days and every fifth day after. A dawn says two things and the rest is in the log; there is no extra morning page, because a page is one more thing to close. One question for one death. Three notes at the door and the rest behind a button. The Masters' board from Floor 10. The five who went last stand ready. Larger text was there already (Settings). Seasons are still offered from Floor 3: they ask before they begin.
- **Open:** one body under all the clothes: limbs, boots and crouch are alike. That takes new bodies, not new colours.

## Phase 5: people
Three to five friends, in rounds, 20 minutes each. Say nothing while they play. Then ask: Who do you remember? What happened to them? Who would you not send? Point at them on this picture.

**The whole design has failed if they cannot name anybody.** Then go back to phase 1, not on to new features.

## Afterwards, only if phase 5 asks for it
A promise at the door to pull somebody out. Silent scenes at home. Signs of what a side plans, standing on the floor itself. More bodies and ears for goblins. Grave lines made of facts. Monsters by size: swarm, fighter, elite, boss.

## Tools
| Use | For | Terms |
|---|---|---|
| Godot itself, in a window | Pictures of real fights, the same each time | here |
| Blender in the background, `tools/figures` | Every model. Two at a time at most | here |
| Pillow and NumPy | Brightness, outlines, overlap | here |
| [MPFB](https://static.makehumancommunity.org/about/license.html) | Bodies | here; core assets CC0, asset packs differ one by one |
| [Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library) | Movements to learn from or retarget | CC0, 15 MB, free |
| [Krita](https://krita.org/en/download/) | The owner paints corrections over a picture, the agent builds them | free |
| An Android phone with Godot's profiler | The only true answer on speed | free |

**Not these:** Mixamo (its files may not be given away, and this repository is public) · VRoid's own parts (not CC0) · Cascadeur's free plan (not for commercial use) · Blender or Godot servers that let a model run any code, without a need · AI model makers: the free plans and licences are awkward, Hunyuan3D's excludes the EU, UK and South Korea, the local ones need far more memory than this Mac has, and what comes out fits neither our skeleton nor our palette.

Write down source, licence and date of every file that comes in, in `docs/licenses.md`.

**An open legal question:** whether US patent 10,926,179 touches enemies who remember, see section 6 of `docs/EVOLUTION.md`. Phases 1 to 4 add nothing to it.

## Report after each phase
What changed and where · before and after, in numbers and pictures · tests, as they came out · what got worse · what nobody knows yet · one question at most. Then tick the phase here.

- [ ] 1 see them
- [ ] 2 their body remembers
- [ ] 3 arcs
- [ ] 4 less at once
- [ ] 5 people

## Sources
Opened and checked: [The Simulation Dream, Tynan Sylvester](https://tynansylvester.com/2013/06/the-simulation-dream/) · [Felt: A Simple Story Sifter](https://mkremins.github.io/publications/Felt_SimpleStorySifter) · [Red Hook on relationships in Darkest Dungeon II](https://www.gamebanshee.com/news/126434-darkest-dungeon-ii-community-update.html) · [Wildermyth interview](https://turnbasedlovers.com/10-turns-interview/with-wildermyth-developer/) (dead heroes stay, everybody keeps a colour of their own) · [XCOM and attachment](https://www.gamedeveloper.com/design/why-do-we-get-so-attached-to-our-soldiers-in-xcom-) (an essay, not research).

A hint, not proof: [one mobile game](https://www.linkedin.com/pulse/optimizing-first-time-user-experience-yannik-hellmich-xuicc) went from 21 % to 49 % finishing its tutorial after cutting it to 30 seconds, but changed its advertising at the same time.

Found by one of the models and not checked again: players of [Teamfight Tactics](https://www.reddit.com/r/CompetitiveTFT/comments/xfg092/its_often_difficult_to_understand_why_a_loss_is_a/), [Mechabellum](https://www.reddit.com/r/Mechabellum/comments/1jnvvxd/imo_the_biggest_issue_with_this_game_is/) and [Underlords](https://www.reddit.com/r/underlords/comments/d7k7q2/suggestion_implement_dotas_combat_log_in/) say they cannot tell why they lost. [Dota 2's art guide](https://support.steampowered.com/kb/9334-YDXV-8590/dota-2-workshop-character-art-guide) is said to ask for dark feet and a light head; the page did not show its text to us.
