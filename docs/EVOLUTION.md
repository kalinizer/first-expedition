# Minds that learn: how people, squads, the house and the enemy change from what happens

What this is, why it is built this way, what was measured, and what was not. The research behind it is in
[research/ai/MATRIX.md](research/ai/MATRIX.md) (79 sources side by side), [research/ai/minds_and_societies.md](research/ai/minds_and_societies.md)
and [research/ai/learning_and_combat.md](research/ai/learning_and_combat.md). Source numbers below are theirs: M is the first, L the second.

Labels: **[E]** established in shipped games or repeated studies. **[X]** experimental, shown in papers or prototypes. **[A]** our adaptation of
something published. **[O]** our own, with no published test we know of. **[?]** not verified.

## 1. In one page

- The fight is still decided by the same scorer: hard rules in order, then a sum of named reasons. Learning moves a few of the
  reasons by a bounded amount. Nothing in the game writes or runs new code.
- A fight writes down what happened to each person. Nothing reads that during the fight, so watching cannot change it.
- Afterwards each survivor reads one thing into each of those moments. Which one follows from their traits, a bent of their own, and what
  they believe already. Readings are evidence. Evidence from one fight is never enough.
- With enough of it they try one thing. After three more fights with that sort of enemy it is kept, halved or given up.
- A squad is not an object. What it can do together is what its members carry about each other.
- The enemy learns only if one of them got away or was left standing. It learns whom to go for, never to be stronger.
- A way of fighting can be taught, and becomes a custom of the house when several people hold it. Memories are never passed on.
- New combinations are bred offline. The result is a small table of numbers, and nobody is handed one.

| What | File | Saved in |
|---|---|---|
| The numbers a fight reads | `core/evolve/Ways.gd` | `CombatUnit.sway.ways`, `CombatSimulator.mind.folk` |
| What a fight writes down | `core/evolve/Lived.gd` | `CombatUnit.lived` |
| People: evidence, trial, verdict | `core/evolve/Habits.gd` | `HeroData.habits` |
| Squads: how well they know each other, which plans they trust | `core/evolve/Drill.gd` | `HeroData.habits.with`, `.plans` |
| The other side | `core/evolve/Folk.gd` | `GameSession.evolve.folk` |
| Teachers and customs | `core/evolve/Custom.gd` | `GameSession.evolve.custom` |
| A hunch about the whole fight | `core/evolve/Hunch.gd`, `data/hunch.json` | `CombatUnit.sway.now` |
| Techniques, schools, word between Towers | [SCHOOLS.md](SCHOOLS.md) | |
| Every rate, limit and sentence | `data/ways.json`, `data/schools.json` | |
| Breeding | `tools/dev/breed.py`, `tests/Breed.gd` | |
| Trials and the report for whoever works on this | `tests/WayTrial.gd`, `tests/LifeTrial.gd`, `tests/Minds.gd` | |
| Checks | `tests/cases/x_evolve.gd` | |

## 2. What was adopted, and what was not

| Candidate | Verdict | Why |
|---|---|---|
| Utility scoring with personal weights (Killzone L:S40, XCOM L:S44, Guild Wars 2 M:S9) | **Kept, extended** [E] | It is what the game already had, shipped games got distinct characters from weights alone, and every number has a name |
| GOAP and HTN planners (F.E.A.R. M:S1, M:S5, M:S6) | Not adopted | Plans in a fast squad fight go stale (M:S7). Taken over: squad orders as one reason among others, and saying the reason aloud |
| LimboAI 1.9.0 (M:S4) | Not adopted | Healthy, MIT, needs Godot 4.8. But it has no scoring, memory or learning, and its random tasks use the engine's global chance, which would break our seeds |
| Generative Agents, Concordia (M:S2, M:S3) | Two ideas only | Kept: small events add up until something is concluded, and every conclusion names its evidence. Not kept: a language model. The published retrieval code also gives the *oldest* memory the most recency; we checked that in its source |
| Dynamic scripting (L:S30) | **Adapted** [A] | Weights change after a fight around a break-even point, and stay readable. Too slow alone: 12 to 137 fights on average |
| Evolution first, learning after (L:S32) | **Adapted** [A] | Shortened learning in a strategy game. It is why the start is hand-made judgement and not zero knowledge |
| Few-sample shrinkage and fading (L:S14, L:S15) | **Adapted** [A] | Fading evidence, and bounded steps from a strong start |
| MAP-Elites with re-testing (L:S16, L:S19, L:S20) | **Adapted** [A], offline | Keeps many good answers instead of one, and does not trust a lucky one |
| NEAT-Python, EvoTorch, pyribs (L:S6, L:S5, L:S17) | Not used | Sound, but for 32 numbers with a Godot process as the judge, 200 lines of our own are lighter than their dependencies |
| Godot RL Agents, RLlib, PettingZoo (L:S3, L:S7, L:S1) | Not adopted | Needs C# and ONNX on Android, millions of steps, and cannot say why. Taken over: the test that runs two copies with one seed |
| OpenSpiel (L:S2) | Idea only | Both sides are judged against more than the newest rival |
| Organisational learning (M:S21 to M:S23) | **Adapted** [A] | Fights that were trivial or hopeless teach little: a lesson can feel strong and be wrong |
| Cultural transmission (M:S19, M:S20) | **Adapted** [A] | Teaching loses something, and a custom needs living people who do it |

No code from any of them is in the game. Ideas and formulas only, so no licence applies to us. `docs/licenses.md` needs no new line.

## 3. Three layers

**During a fight.** Numbers are read and not changed. They are worked out before the door opens and saved with the fight, so a
fight can be saved, resumed and watched again exactly. There is no learning at 20 steps a second.

**Between fights.** `GameSession._learn_from_it` runs once after a fight, `Custom.dawn` and `Folk.dawn` once a day. No chance is used, so no
new stream of `SeedManager` was needed: the same life gives the same person.

**Offline.** `tools/dev/breed.py` on a computer. Its result is data that has been checked on fights it was not bred on.

### How each part works, and what else was possible

**Reading a moment [O].** Problem: with 5 to 40 fights in a life nobody can learn from winning and losing alone. Ten tries tell a 60% option from
a 40% one only three times in four (L, finding 5). So the evidence is what happened to them: caught alone, hit with no breath left, a
friend saved. Alternatives were a bandit over stances (too few samples) and a network (cannot explain itself). Limit: what a moment
can mean was written by us. The table is in `data/ways.json`, and the trial that follows is there because a reading can be wrong.

**On trial [A].** A lesson that felt right can be wrong. Everything new is judged against what this person was used to with that sort of
enemy, allowing for a worse start (`mind.edge0`). Limit: three fights are a weak test. It catches what is clearly bad, not what is a
little worse. That is why a step is small and the ends are fixed.

**Squads without a squad [O].** Problem: a squad bonus that belongs to a squad id is a fixed tree with another name. Here two people know
each other by the fights they shared, the lower count of the two. The plans of `SquadMind` are liked or not by each person. What five people
agree on counts only as far as they know each other. Replace one, and it is weaker at once. The newcomer learns it by being there.

**The other side [O].** Problem: enemies that know what they cannot know feel like cheating. Here a witness is needed. Knowledge belongs to
a floor, reaches its neighbours a day later and weaker, and fades. All answers together have a ceiling, so each one costs them another. The page
before the door says what they have learned, who saw it, and what can be done about it. No stat is ever touched; a check holds that.

**Customs [A].** Two people sure of the same way make it a custom, named after whoever had it first. Everybody who lives here drifts to
part of it, except in what they tried themselves and gave up or see the other way. When nobody does it any more it fades.

**Falling into place [O].** Whoever has found two parts of a bred way of fighting may try the third. The table never gives anybody a
first step.

## 4. Safe

- Every value has fixed ends in `data/ways.json`. `Habits.sound`, `Folk.sound` and `Custom.sound` bring a loaded file back inside them and drop
  what they do not understand: not-a-number, unknown names, broken rows. One bad row does not cost the rest.
- An old save has none of this and opens as people who have learned nothing, which is exactly the old game: 18 fights on nine floors are
  the same to the last decimal as before.
- Rolling back: each change holds the value it came from, and giving up restores it. `"on": false` in `data/ways.json` puts everybody back
  on the starting judgement without losing what they learned.
- `version` is written into every save, so a later change of rules can tell what it is looking at.
- Chance: none. No clock, no `randi()`, no network, no language model.

## 5. Gaps

What we looked for and did not find. One search a topic in English is weak evidence, so this is not a claim to be the first.

- A tested rule from "recorded event" to "decision weight" for a person who may die after ten fights.
- A light way to share out the credit for a squad fight between its members. Ours scores what happened to each and is not proven better.
- Group learning that is limited to what surviving witnesses saw.
- Whether players notice, or like, a person whose judgement shifts by a tenth. **We have not tested that either.**

## 6. A legal question for the owner

US patent 10,926,179 ("Nemesis") is listed as active until August 2036, with two more like it. We checked the status and a summary of
claim 1: an event between a character controlled by the player and a first enemy changes the parameters of a second enemy, and the game shows
that change. Here the player controls no figure in the fight, floors learn and not enemies, and there are no ranks. **Whether that is enough
is for a patent lawyer and not for us.** The game already had an elite who keeps a dead hero's weapon (`Nemesis.gd`), and the same question
applies to it. Before a release in the US, ask. To leave the enemy side out, empty `folk_learn.seen` in `data/ways.json`.

## 7. The training place

Godot itself, headless, on a normal computer: `tests/Breed.gd` fights, `tools/dev/breed.py` breeds. No Python library, no network.

- **Side by side:** one process a thread. Eight on a four-core machine judge 2 to 3 whole fights a second. A graphics card cannot help: the fight is rules in GDScript.
- **Exact:** a fight is its seed, floor and people. The same line gives the same result on every run of the same build. Between a computer and a tablet that is not promised, so nothing is bred on one and replayed on the other.
- **The score** is one number: won, how many came home, how much the enemy had left, how long it took (`WayTrialRun.judged`). Strength is never part of it.
- **The places** are floors 4, 7, 14 and 18 with people who win about half. There learning can show. An easy or hopeless floor says nothing. Floors 6 and 16 are only in the check.
- **Same dice** for everybody in a round, new dice every round, a quarter of the work on testing old winners again.
- **Stops and goes on:** everything is in one state file.
- **Into the game:** by hand, as rows of `data/schools.json`. `x_evolve` refuses a row that did not help by twice its error on at least 120 fights it was not bred on.

## 8. What was measured

All on a computer with four cores, 30 December 2026. Worth is the score above, from 0 to 1. Every comparison is between the same fights with the same dice; the figure after +- is one standard error. About two of them are needed before anything is worth believing.

**One habit alone, all the way, against everybody (72 fights each).** Nearly all of it is inside the noise. Nobody has to fear one best way that everybody ends up with.

| | worth | | worth |
|---|---|---|---|
| finish the wounded less | **-0.183 +- 0.044** | step back earlier | -0.031 +- 0.041 |
| finish the wounded first | +0.021 +- 0.038 | step back later | -0.034 +- 0.039 |
| go for whoever is on a friend | +0.010 +- 0.040 | stay together | -0.010 +- 0.037 |
| run after them | +0.019 +- 0.031 | go round behind | -0.024 +- 0.044 |
| let them run | +0.018 +- 0.041 | wait for breath | -0.007 +- 0.031 |

Because of the first one, that habit can now only fall to -0.25.

**What the enemy can learn, all the way (72 fights each):** going for the wounded -0.080 +- 0.033, no longer afraid -0.071 +- 0.029, shields to the front -0.047 +- 0.037, all others under 0.03. So the worst that knowledge alone does is about a tenth of a fight, and they cannot have all of it.

**Breeding: 288 candidates, 12 rounds.**

| Round | the best so far | tested on |
|---|---|---|
| 1 | +0.382 | 8 fights |
| 5 | +0.160 | 24 |
| 7 | +0.116 | 40 |

The fall is the point: early winners are lucky ones. Four were checked on 120 fights nobody was bred on (+0.074, +0.055, +0.022, -0.030), and the best two again on 360 new ones: **+0.054 +- 0.017, 228 won against 197**, and +0.029 +- 0.019. The first is in the game. The second is not.

What it does was not written by anybody: against packs and whoever shoots it steps back early. Against heavy ones it stays together, does not run after them, leaves a friend to manage, and ends it quickly. Each part alone did nothing that could be measured.

**Does a habit cure the trouble it is for? (48 fights each, everybody has it all the way)**
- Waiting for breath: hit with no breath left **87% +- 20% less often**. It wins no more fights.
- Drifting apart (the bad way): caught alone 71% +- 35% more often, near death 23% +- 7% more, deaths 34% +- 14% more.
- For most others nothing could be told from 48 fights.

This changed the design. One person's three fights cannot tell a small habit from luck by who won. They can tell whether the trouble stopped. So a trial is now judged by both, and the page may say "It has not happened since", where that is true.

**Do people who learn fight better?** The same five people go up the same floor 14 times; body, skills and wounds are put back each time, so only learning can change. 96 careers for each group, on floors 4, 7, 14 and 18.

| | first third | last third | deaths a fight, last third |
|---|---|---|---|
| learners against nobody learning | +0.018 +- 0.014 | **+0.029 +- 0.014** | -0.20 +- 0.08, of 2.1 |
| five who start with a bad habit, learning against never learning | +0.007 +- 0.013 | **+0.035 +- 0.016** | -0.10 +- 0.09 |

**Read this carefully.** The first 32 careers suggested it, so the last third was fixed as the question and asked again on 64 new ones. Those alone gave +0.020 +- 0.017 and +0.024 +- 0.018: the same direction, about half as large, and not enough by themselves. So: a small gain, probably real, not proven. Two earlier versions gave nothing at all (-0.017 +- 0.033 over 10 careers, -0.002 +- 0.014 over 47).

Why it is small: the judgement everybody starts from is already near its best, so there is little left to find one step at a time. What learning surely does is make people different: of 960 pairs in the same squad, 8 fought alike after 14 fights.

**What it costs.** One millisecond after a fight, half of one each morning, about 2.8 KB in the save for somebody with a long career. With learning in it a step of the fight takes about 18% longer than without, and still only about half of what it took before this work began, because the same work was used to make the simulation faster. On a computer; **not measured on the tablet.**

**Whole accounts** (36 seeds, up to 60 climbs each, a simulated player, with learning on both sides and without): floors reached -0.3 +- 0.7 of 16.0, buried +0.4 +- 2.9 of 37.1. The first 12 seeds had shown six more buried; 24 new ones showed that this was luck. Learning does not move the balance of the game by anything that can be measured.

**A hunch: the tiny network** (`core/evolve/Hunch.gd`, 107 numbers in `data/hunch.json`, trained offline by `tools/dev/train_hunch.py`). Twice a second it looks at the whole fight (health, breath, how many, how far apart) and leans the ways of the squad a little, inside their ends. What somebody has learned stays under it, and who they are decides how much they listen: the reckless hardly, the lone and the proud less. It gives no orders and learns nothing while you play. The rule for keeping it was fixed before each test.

| Asked | Answer |
|---|---|
| More wins on fights it was not trained on? (720 pairs, two of the six places never trained on) | worth **+0.045 +- 0.012**, 488 won against 443 |
| Also for squads that learn? (48 careers of 12 fights, new floors) | worth **+0.063 +- 0.018**, 64% won against 54%, deaths a fight -0.20 +- 0.07 |
| Does everybody play the same now? (128 pairs: distance, company, breath, health, dodges, blocks) | people of one squad differ by 2.67 instead of 2.78, -0.108 +- 0.067. At most 9% less; the limit was 15%. What they go by differs more than before |
| What does it cost? | 0.13 ms a look, about 3% of a step, on a computer |

An earlier exam on 240 fights gave +0.040 +- 0.021, too little to believe, which is why the 720 were fought. `"on": false` in the file takes it out.

Whole accounts, 12 seeds with it and the same 12 without: 24.1 floors against 22.3, 35 buried against 37. That is within luck, so it is not shown to make the game easier, nor that it does not.

**Learning on the new floors** (the same 48 careers, against nobody learning): worth +0.005 +- 0.011, last six fights +0.029 +- 0.021. The same small gain as before, again not proven by itself.

**Joined with Floors 11 to 30 of `main`, 30 December 2026.** Every number above was measured before that, on the older Floors 11 to 20. Learning has been measured again since, see above; the single habits have not. The people of Floors 16 to 30 (nest, road, bastion) learn by the same rules.

**A review that tried to break it found and fixed:** veterans whose friends were dead never got to know anybody new; a trial nobody could finish (a boss) stopped all other learning, it lapses after ten fights now; a custom lived on when everybody did the opposite; a bow habit was judged with a sword in hand; whoever stepped in from the portal fought without what they had learned; enemies left standing after a floor was held told nobody; a reason could say the opposite of what it explained. Checks: `_found_by_review` in `x_evolve.gd`.

## 9. Not done, and not known
- Nobody has played with it. Whether anybody notices or likes it is open.
- Nothing here was measured on a tablet or phone.
- The enemy's ways were not bred against ours; only ours were bred, and against enemies who know nothing.
- One set of bred ways, from one seed. Another run would find others.
- The simulated player never teaches on purpose and never keeps a squad together for its own sake.
- The tiny network was trained on floors 4, 14, 18 and 22 only, once, for 20 rounds. Another training would find other weights.
- What it costs on a phone or tablet.
