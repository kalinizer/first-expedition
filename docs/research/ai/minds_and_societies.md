# Minds and societies: research for characters, squads and enemy groups

Date of research: 30 December 2026. Scope: planning, utility, memory, emotion, personality, social simulation, cultural learning, tools for Godot. Reinforcement learning, evolution, multi-agent training and squad combat tactics are covered by another document.

How to read this. Numbers in brackets, like [S2], point to the source register in section 7. "Read" means I read the text or the code. "Summary only" means I saw a search summary or abstract, and the claim is weaker. Nothing I fetched was run or built. Lines marked **Our proposal** are my own design suggestions, not findings from a source.

Certainty scale: **high** = read in the primary text or code. **Medium** = one good source, or a sound inference. **Low** = secondary source or summary only.

---

## 1. What this means for us

1. **Keep the utility scorer. Do not replace it with a planner.** Our fights need short decisions that go stale fast. In the Killzone 2 bot study, long plans went invalid quickly, so bots made short local plans and replanned five times a second ([S7], section 3.2.4). The author also says the squad behaviour could have been built without the planner (section 7.1.2). Utility scoring drove the creatures in Guild Wars 2: Heart of Thorns ([S9]). *Certainty: high on the sources, medium on the transfer to us.*

2. **Learning should change a small set of named weights, not the rules.** F.E.A.R. gave soldier, assassin and rat the same goals and got different behaviour from different action sets ([S1], "Case Study"). Heart of Thorns made creature styles by mixing ready-made scoring parts ([S9], 13.3 to 13.5). So: fixed actions and hard rules, personal weights on top. *Certainty: high on the sources. That learned weights will feel good in play is untested.*

3. **Every belief and every weight change needs a cause record.** Three systems already do this. Talk of the Town stores predecessor, parents, evidence, source, place, time and strength for each belief ([S11], 37.3.4 and 37.3.5). Versu stores the explanation next to each opinion ([S13], 8.3). Dwarf Fortress shows the event and the year behind a personality change ([S15]). *Certainty: high for the first two, medium for the third (community wiki).*

4. **Do not copy the Generative Agents retrieval code as it stands.** The paper and the released code disagree in three ways, and one looks like a mistake. By my reading, the code gives the *oldest* accessed memory the highest recency score. See section 3.1. *Certainty: high from reading, but I did not run it, and one search found no public report of it.*

5. **Reflection works as a budget trigger, and that part needs no language model.** Importance adds up, and at a threshold the agent reflects ([S2], 4.2). In the paper's test, removing reflection lowered the believability score from 29.89 to 26.88. The *content* of reflection came from a language model. We must replace it with counted patterns over tagged memories. *Certainty: high on the trigger, low that counted patterns give the same benefit.*

6. **Use a small memory with hard slots and a slow path to permanent change.** Dwarf Fortress uses 8 short-term slots, 8 long-term slots, one slot per theme in short-term memory, a one-year wait, then a 1 in 3 chance to become a core memory that permanently shifts personality ([S15]). This matches our capped list very well. *Certainty: medium.*

7. **Learn only when the choice mattered.** Levitt and March describe "superstitious learning": the lesson feels strong, but the link between action and result is wrong. It happens most when results are very good or very bad whatever you do ([S23]). A fighter in a hopeless fight should not learn that covering is bad. *Certainty: high on the source, medium on our use.*

8. **Tune the spread of shared doctrine to the death rate.** March's model says that refining what works beats exploring in the short run and harms in the long run ([S21], abstract). Fast teaching makes everyone agree too early. But Rodan's rebuild adds a twist ([S22], "Turnover"): with high turnover, *faster* teaching becomes better, because newcomers bring variety and knowledge must be passed on before people leave. A little turnover always helped, with a peak near 1% per period in a stable world. So a camp that rarely loses people needs slow doctrine, and a camp that often loses people can teach faster. *Certainty: medium. These are simulations, and March's full text did not load.*

9. **Mentoring should lose something, and should sometimes improve something.** In Henrich's model, copying the best person loses skill on average, and group size and lucky variation push back ([S19], equation 2). For a camp of 20 this gives a clear tuning rule (section 3.7). The group-size claim is contested ([S20]). *Certainty: high on the formula, medium on realism. For a game, realism matters less.*

10. **Personality drift must be small, bounded, and tied to big events.** A meta-analysis of 44 studies and 121,187 people found real but relatively small effects of life events on traits ([S18]). Keep a fixed birth value and a small drift range around it. *Certainty: medium (abstract only). The exact range is our choice.*

11. **LimboAI is healthy and supports Godot 4.8, but it does not solve our problem.** Version 1.9.0 (12 December 2026) needs Godot 4.8 or later, is MIT licensed, and has Android build targets. It gives behaviour trees and state machines. It has no utility scoring, memory or learning. Its random tasks use the engine's global random functions, which breaks our seeded-stream rule. *Certainty: high from source. I did not open the release zip.*

12. **Leave the Godot planner add-ons alone.** GdPlanningAI 1.0.0 is active and tested, but it plans on background threads with a wall-clock time limit, and its extension file lists no Android library ([S26]). The time at which a plan arrives can then depend on device speed. *Certainty: high from code and docs.*

13. **No language model at runtime is the right call.** One 2026 Android case study measured about 30 to 35 tokens per second on a Pixel 7 Pro, with model files of 0.6 to 2.6 GB. It ended by giving the model as little work as possible, plus a fixed fallback ([S28]). A review found 15 of 35 LLM-agent social simulations were checked only by subjective judgement ([S27]). *Certainty: high on what they report. It is one device and one author.*

14. **Say the reason out loud.** F.E.A.R. used spoken lines to show coordination, and even to explain why a soldier did *not* move ([S1], "Squad Communication"). It had no complex squad behaviours at all: they appeared from simple orders plus individual choices. If a learned weight decides an action, the player should be able to see or hear it. *Certainty: high.*

15. **The Nemesis patents are active and touch the enemy side of this plan.** Three US patents are listed as active, and a fourth application as pending ([S17]). Claim 1 of the first covers changing a *second* enemy's parameters because of an event between the player's avatar and a *first* enemy, and showing that change. Enemy bands that learn from fights sit near that subject. This is a factual note, not legal advice. *Certainty: high on the text and the listed status. Whether it applies to us is a question for a patent lawyer.*

### The shape these findings point to (our proposal)

| Layer | Content | Changes when | Saved as |
|---|---|---|---|
| Nature | Birth traits and birth weights | Never | Integers |
| Drift | Small offset per weight, capped | After a core memory or reflection | Integers, plus a cause id |
| Mood | One or a few decaying values | After events | Value and time stamp |
| Memory | Capped, tagged records | After each fight or camp event | Records with ids |
| Doctrine | Squad and camp habits, with owner and origin | Between expeditions, slowly | Records with parent ids |

The weight used in a fight is nature + drift + mood effect + doctrine. It is frozen when the fight starts. No learning happens inside the 20 Hz tick. That keeps fights repeatable, cheap and explainable.

---

## 2. Source entries

### 2.1 Planning and decision making

**[S1] Three States and a Plan: The A.I. of F.E.A.R.**
- **Authors / Publication:** Jeff Orkin. Game Developers Conference 2006. Talk paper.
- **Research problem:** State machines grew too tangled as behaviours were added.
- **Architecture:** Three states (Goto, Animate, Use Smart Object). A planner picks goals and actions. Shared working memory. A separate squad layer.
- **Main algorithms:** A* over world states. Cost per action. Fixed-size world state array. Extra checks run in code only when needed.
- **Strengths:** Goals are separate from actions. New behaviours need no hand-made transitions. Failed attempts are remembered and change the next plan. Shipped.
- **Limitations:** The world state holds one target and one weapon, so target choice sits outside the planner. Squad logic was ad hoc. No learning across fights.
- **Runtime cost:** No figures in the paper.
- **Integration:** Use the idea of personal action sets, squad orders as one goal among others, and speech that explains.
- **License:** Paper, copyright of the author. Ideas only.
- **Reusability:** Idea only.
- **Relevance:** High for structure, low for the planner itself.

**[S5] Exploring HTN Planners through Example**
- **Authors / Publication:** Troy Humphreys. Game AI Pro, chapter 12, 2013. Practitioner book chapter.
- **Research problem:** Give designers planning with clear priorities.
- **Architecture:** Compound tasks with ordered methods, primitive tasks, world state, plan runner.
- **Main algorithms:** Depth-first total-order decomposition with backtracking. A method traversal record compares plan priority.
- **Strengths:** Used in Transformers: Fall of Cybertron. The author reports it was considerably faster than the GOAP system in the previous game (12.4).
- **Limitations:** Designers must split long plans by hand. Replanning on every state change caused bugs (12.8).
- **Runtime cost:** Relative claim only. No measured numbers.
- **Integration:** Useful if the squad planner grows past press / close / cover / finish. The traversal record is a compact way to log why a plan was picked.
- **License:** Free chapter, copyright Taylor & Francis.
- **Reusability:** Adapt.
- **Relevance:** Medium.

**[S6] HTN Planning in Decima, and Horizon Zero Dawn**
- **Authors / Publication:** Tim Verweij, Guerrilla, AI and Games Conference 2024 (talk page). Tommy Thompson, Game Developer, 2019 (secondary).
- **Research problem:** Drive individuals and herds in an open world.
- **Architecture:** HTN planner compiled to C++. Herds are group agents with no body, with a shared blackboard. A higher layer moves machines between groups.
- **Main algorithms:** HTN with backtracking on preconditions. Role assignment with limits per role.
- **Strengths:** Shipped at large scale. Group knowledge lives in the group, not in each member.
- **Limitations:** I read the talk page, not the slides. The herd details are secondary.
- **Runtime cost:** Not stated on the pages I read.
- **Integration:** Make a band a real object with its own memory and doctrine, separate from its members.
- **License:** Not open.
- **Reusability:** Idea only.
- **Relevance:** High for enemy bands.

**[S7] A hierarchically-layered multiplayer bot system for a first-person shooter (Killzone 2)**
- **Authors / Publication:** Tim Verweij, VU Amsterdam, Master's thesis, 2007.
- **Research problem:** Team play for bots in objective modes.
- **Architecture:** Faction leader, squad leaders, individuals. Orders go down, messages go up.
- **Main algorithms:** HTN for squads and individuals. Plain C++ for the numeric faction layer.
- **Strengths:** Clear update rates: individuals about 5 times a second, squads twice a second, faction every 6⅔ seconds, staggered. Slow top layers also stopped strategy flip-flopping.
- **Limitations:** HTN handled numbers, lists and random picks poorly (7.1.2). The player test was small: 18 replies from 24 participants, mostly studio staff. The thesis could not test whether the new bots were harder than the old ones.
- **Runtime cost:** Rates given, no timing.
- **Integration:** Copy the layered rates. At 20 Hz that is a fighter every 4 ticks, a squad every 10, a band about every 133.
- **License:** Thesis, copyright of the author.
- **Reusability:** Adapt (the rates and layers).
- **Relevance:** High.

**[S8] An Introduction to Utility Theory**
- **Authors / Publication:** David "Rez" Graham. Game AI Pro, chapter 9, 2013. Practitioner book chapter.
- **Research problem:** Score options that cannot be compared directly.
- **Architecture:** Inputs, response curves, combined score, then a choice rule.
- **Main algorithms:** Linear, power, logistic and piecewise-linear curves. Weighted random among the best. Priority buckets. Inertia.
- **Strengths:** Simple, readable formulas. The author describes how The Sims uses custom curves and buckets.
- **Limitations:** Tuning is by hand.
- **Runtime cost:** Not measured. A few arithmetic steps per option.
- **Integration:** Direct fit with our scorer. Piecewise-linear curves avoid `exp`.
- **License:** Free chapter, copyright Taylor & Francis.
- **Reusability:** Direct (standard maths).
- **Relevance:** High.

**[S9] Choosing Effective Utility-Based Considerations, and the Infinite Axis Utility System**
- **Authors / Publication:** Mike Lewis, Game AI Pro 3, chapter 13, 2017. Dave Mark's IAUS page.
- **Research problem:** Let designers build many creature types quickly.
- **Architecture:** Each decision has a list of considerations. Each maps an input to 0..1 through a curve.
- **Main algorithms:** Scores combine so that a single zero rejects the decision and stops the work early. Runtime and cooldown curves stop repetition.
- **Strengths:** Used in Heart of Thorns. Over 100 ready-made patterns were built. Most curves came from a small preset palette.
- **Limitations:** Picking curves is hard, and free-form curves scared users. Line-of-sight checks were costly, so they run last.
- **Runtime cost:** No numbers. Early exit is named as a main saving.
- **Integration:** Add hard zeros for forbidden choices before the weighted sum. Put cheap checks first.
- **License:** Free chapter. IAUS itself is a commercial product.
- **Reusability:** Adapt.
- **Relevance:** High.

**[S10] Modular Tactical Influence Maps**
- **Authors / Publication:** Dave Mark. Game AI Pro 2, chapter 30, 2015.
- **Research problem:** Answer "where is it dangerous, crowded or free?" without pairwise checks.
- **Architecture:** Grid maps per faction for proximity and threat, plus working maps.
- **Main algorithms:** Stamp precomputed templates into the grid and add them.
- **Strengths:** Avoids repeated distance and curve work. Works for groups.
- **Limitations:** Stamps ignore walls. Finer cells raise memory and time quickly.
- **Runtime cost:** No numbers. The author stresses the cost of naive propagation.
- **Integration:** Useful at 10 to 30 fighters only if several scorers share the map. A band could remember where it lost people as a map layer.
- **License:** Free chapter, copyright Taylor & Francis.
- **Reusability:** Adapt.
- **Relevance:** Medium.

**[S30] BDI (belief, desire, intention) agents**
- **Authors / Publication:** Survey of planning in BDI agents, Knowledge Engineering Review. Summary only.
- **Research problem:** Agents that commit to intentions while the world changes.
- **Architecture:** Beliefs, desires, intentions, plan library.
- **Main algorithms:** Choose a plan by context, commit, reconsider.
- **Strengths:** Its words match how people explain behaviour, which later work credits for easier knowledge capture.
- **Limitations:** The base model has no built-in learning from the past (secondary source).
- **Runtime cost:** Not found.
- **Integration:** Use the vocabulary for explanations: "she believed X, wanted Y, chose Z". No engine needed.
- **License:** Papers.
- **Reusability:** Idea only.
- **Relevance:** Low to medium.

### 2.2 Memory and language-model agents

**[S2] Generative Agents: Interactive Simulacra of Human Behavior**
- **Authors / Publication:** Park, O'Brien, Cai, Morris, Liang, Bernstein. UIST 2023, peer-reviewed. Code: Apache-2.0.
- **Research problem:** Believable daily behaviour over time for 25 agents.
- **Architecture:** Memory stream, retrieval, reflection, planning.
- **Main algorithms:** Retrieval by recency + importance + relevance. Reflection when importance adds up. Reflections cite the memories behind them.
- **Strengths:** Ablation shows each part helped: 29.89 full, 26.88 without reflection, 25.64 without reflection and planning, 21.21 with none (section 6.5.1).
- **Limitations:** Agents missed memories, embellished facts, and were too polite and cooperative. Two game days were tested. The full run cost thousands of dollars and took days.
- **Runtime cost:** Unusable for us. A later paper estimates about $25 per agent per human hour ([S29]).
- **Integration:** Take the trigger, the evidence links and the three-part score. Replace all text and embedding steps with tags.
- **Repository check:** Last commit on the main branch 11 August 2023. No releases or tags. 148 open issues and pull requests. No test folder at the top level. Needs an LLM service.
- **License:** Apache-2.0.
- **Reusability:** Adapt (formulas), not code.
- **Relevance:** High.

**[S3] Concordia**
- **Authors / Publication:** Vezhnevets and nine co-authors, Google DeepMind. arXiv 2312.03664, December 2023, preprint. Library is active.
- **Research problem:** Reusable parts for language-based social simulation.
- **Architecture:** An entity is one acting component plus named context components. A game master entity resolves actions.
- **Main algorithms:** Fixed phases in `EntityAgent.act`: pre-act on all components, act, post-act, update (`concordia/agents/entity_agent.py`). Memory search ranks by cosine similarity, or simply by most recent (`basic_associative_memory.py`).
- **Strengths:** Clean parts with `get_state` / `set_state` for checkpoints. Acting is one swappable piece.
- **Limitations:** Needs an LLM. Components run in parallel threads and are collected through a Python set, so order is not fixed.
- **Runtime cost:** Dominated by LLM calls.
- **Integration:** Copy the phase order and the per-part save and load. Run parts in a fixed sequence instead.
- **Repository check:** Release 2.4.0, 6 March 2026. Commits up to 29 December 2026. 102 open issues and pull requests. Many unit tests. Python.
- **License:** Apache-2.0.
- **Reusability:** Idea only.
- **Relevance:** Medium.

**[S12] ACT-R base-level activation and its approximations**
- **Authors / Publication:** Fisher and co-authors, "A Comparison of Approximations for Base-Level Activation in ACT-R", Computational Brain & Behavior 1, 2018, peer-reviewed. Builds on Anderson and Petrov (2006).
- **Research problem:** Compute memory strength cheaply without storing every use.
- **Architecture:** Strength depends on how often and how recently a memory was used.
- **Main algorithms:** Exact sum, standard approximation, hybrid approximation.
- **Strengths:** The hybrid form keeps only the last use exactly, plus a count and an age. The paper finds it as fast as the standard form and more accurate.
- **Limitations:** The standard form is not monotonic in the decay value. All forms need elapsed time above 1. Results depend on the time unit.
- **Runtime cost:** A few operations per memory. Our own estimate, not measured.
- **Integration:** Very good fit: three numbers per memory.
- **License:** Paper. The maths is free to use.
- **Reusability:** Direct.
- **Relevance:** High.

**[S29] Lyfe Agents, and Affordable Generative Agents**
- **Authors / Publication:** arXiv 2310.02172 (2023) and arXiv 2402.02053 (2024). Preprints as read; the second is reported as later published in TMLR.
- **Research problem:** Cut the cost of LLM agents.
- **Architecture:** Slow high-level choices, cheap reuse in between, summarised memory.
- **Main algorithms:** Drop memories too similar to ones already held (Lyfe). Reuse learned routines instead of new calls (Affordable; summary only).
- **Strengths:** Lyfe reports about $0.5 per agent per human hour, against an estimated $25 for Park et al.
- **Limitations:** The $25 figure is their estimate. Still needs an online model.
- **Runtime cost:** See above.
- **Integration:** The similarity rule works with tags: merge a new memory into an old one with the same theme and person.
- **License:** Papers.
- **Reusability:** Idea only.
- **Relevance:** Medium.

**[S27] Do Large Language Models Solve the Problems of Agent-Based Modeling?**
- **Authors / Publication:** Larooij and Törnberg, arXiv 2504.03274, 2025. A related version appeared in Artificial Intelligence Review.
- **Research problem:** Are LLM-based social simulations valid?
- **Architecture:** Systematic review of 35 papers.
- **Main algorithms:** None.
- **Strengths:** Counts what each paper really tested.
- **Limitations:** Early field, and aimed at social science, not games.
- **Runtime cost:** Says LLM simulations cost orders of magnitude more than ordinary agent models.
- **Integration:** A warning: "looks believable" is weak evidence. We should test our own claims with measurable checks.
- **License:** Paper.
- **Reusability:** Idea only.
- **Relevance:** Medium.

**[S28] Less Is More: On-Device Small Language Model Integration in a Mobile Application**
- **Authors / Publication:** William Oliveira, arXiv 2604.24636, 2026, preprint, single author.
- **Research problem:** Can a small model work offline in an Android game?
- **Architecture:** Curated content first, small model for short hints, fixed fallback.
- **Main algorithms:** Strict parsing, retry with feedback, short sessions.
- **Strengths:** Real app, measured on a Pixel 7 Pro.
- **Limitations:** Five days of work on one main device. No battery or heat data that I found.
- **Runtime cost:** Qwen3 0.6B: 614 MB, about 35 tokens/s, about 5 s to start. Gemma 4 E2B: 2.6 GB, about 30 tokens/s, about 10 s to start, aimed at devices with 8 GB or more.
- **Integration:** Do not use. An Arm example ran SmolLM2 360M on the CPU at about 45 tokens/s because graphics used the GPU ([S31], summary only).
- **License:** Paper. Model licences not checked.
- **Reusability:** Idea only.
- **Relevance:** Medium, as support for our rule.

### 2.3 Social simulation, opinion and emotion

**[S11] Simulating Character Knowledge Phenomena in Talk of the Town**
- **Authors / Publication:** James Ryan and Michael Mateas. Game AI Pro 3, chapter 37, 2017. Code: MIT.
- **Research problem:** Who knows what, from whom, and how wrong is it?
- **Architecture:** Each person holds mental models made of belief facets with evidence.
- **Main algorithms:** Observe, tell, lie, overhear, misremember, forget. Salience sets the chance of each. A new belief wins when its evidence is stronger.
- **Strengths:** Full trail of where each belief came from. Loses to stronger evidence but keeps the rival belief. Used in over 100 Bad News performances.
- **Limitations:** The authors call it not very efficient and worry about the number of tuning values. They had to lower one mutation rate because people forgot their parents' address.
- **Runtime cost:** 300 to 500 people, each with about 800 to 1,200 facets. About a minute between turns.
- **Integration:** Our 20 people are far smaller. Use it for camp gossip, mentor lessons and enemy reputation.
- **Repository check:** Last commit 23 September 2024. No releases. 0 open issues. Python. One `test.py`. The public code has relationships and salience, but I found no belief-mutation code in it, so the chapter is the better source.
- **License:** MIT.
- **Reusability:** Adapt.
- **Relevance:** Very high.

**[S13] The AI Architecture of Versu**
- **Authors / Publication:** Richard Evans and Emily Short, 2014. Related to a peer-reviewed article in IEEE TCIAIG 6(2).
- **Research problem:** Independent characters in shared social situations.
- **Architecture:** Social practices offer actions. Each agent picks for itself. The world is a set of logic sentences.
- **Main algorithms:** Try each action for real, score the resulting world by summed desires, then undo it.
- **Strengths:** Whole state can be inspected and saved. Opinions keep their reason. Personalities are open-ended lists of desires.
- **Limitations:** Looks only one step ahead. Needs cheap undo.
- **Runtime cost:** Not measured in the parts I read. Copying the full state was called too expensive.
- **Integration:** Store reasons with opinions. Let a few odd personal wants sit beside trait numbers: this keeps people distinct.
- **License:** Paper. The engine is not open.
- **Reusability:** Idea only.
- **Relevance:** High.

**[S14] Social Story Worlds With Comme il Faut (CiF, Prom Week)**
- **Authors / Publication:** McCoy, Treanor, Samuel, Reed, Mateas, Wardrip-Fruin. IEEE TCIAIG, 2014, peer-reviewed.
- **Research problem:** Write social rules once and reuse them for any pair of characters.
- **Architecture:** Social exchanges, relationship networks, traits, statuses, cultural facts, and a database of past social events.
- **Main algorithms:** Weighted influence rules add up to a "volition" for each pair. Trigger rules run afterwards.
- **Strengths:** Shipped as Prom Week with 18 characters. Past events are facts that rules can use.
- **Limitations:** Heavy writing load. A UCSC news page speaks of about 5,000 rules ([S32], summary only).
- **Runtime cost:** Volition is recalculated after every exchange. No timing found.
- **Integration:** The same summed-rule form as our target scorer. Camp choices could share the scoring code.
- **License:** Paper. Code licence not checked.
- **Reusability:** Adapt.
- **Relevance:** High.

**[S15] Dwarf Fortress memory and personality**
- **Authors / Publication:** Game by Tarn Adams. Mechanics from the community wiki (secondary). Principles from Adams, Game AI Pro 2, chapter 41.
- **Research problem:** Lasting effects of events without endless lists.
- **Architecture:** Short-term, long-term and core memories, grouped by theme.
- **Main algorithms:** Strongest per theme wins. Promotion after a year. Revisiting can make a core memory that changes personality.
- **Strengths:** Commercial game, very close to our need. The change shows its cause and year.
- **Limitations:** The wiki admits gaps: revisit timing, full theme list and exclusions are unknown. Good memories can clog the slots.
- **Runtime cost:** Not found.
- **Integration:** Strong template. Adams also warns against 50 variables where few matter to the player.
- **License:** Closed game.
- **Reusability:** Adapt the idea.
- **Relevance:** Very high.

**[S16] RimWorld and Crusader Kings III**
- **Authors / Publication:** Ludeon Studios, wiki pages (secondary). Paradox, developer diary 31 (summary only: the pages did not load).
- **Research problem:** Readable pressure on characters.
- **Architecture:** RimWorld sums timed "thoughts" into a mood target. CK3 adds stress when a character acts against their traits.
- **Main algorithms:** Mood moves toward the target at limited speed. Repeated thoughts count less.
- **Strengths:** Every point has a label the player can read. CK3 ties personality to the cost of a choice.
- **Limitations:** RimWorld traits are not said to be learned from experience on the pages I read.
- **Runtime cost:** Not found.
- **Integration:** Use labelled, expiring modifiers. Give orders against a person's nature a stress cost.
- **License:** Closed games.
- **Reusability:** Idea only.
- **Relevance:** High for readability.

**[S17] The Nemesis system patents**
- **Authors / Publication:** Warner Bros. Entertainment. US 10,926,179 B2, US 11,660,540 B2, US 12,201,908 B2, and application US 2025/0108303 A1. Read on Google Patents.
- **Research problem:** Enemies that change after meeting the player.
- **Architecture:** Enemy parameters, a ranked faction, events that change both.
- **Main algorithms (claim content, in my words):**
  - *10,926,179, claim 1:* the game runs events with a player-controlled avatar and a first enemy that opposes it. It detects a set event between them. It changes the parameters of a second enemy because of that. It outputs a sign of the change. Dependent claims add death or zone triggers, ranks, looks, personality, ability, dialogue and sharing between players.
  - *11,660,540, claim 1:* similar, but based on outcomes that meet a condition. It ends with controlling the second enemy by the changed values.
  - *12,201,908, claim 1:* a faction with a hierarchy. One member's status changes after an outcome, and this affects a second member's control values.
- **Strengths:** Not applicable.
- **Limitations:** Not applicable.
- **Status:** All three listed as active. Google's estimated expiry dates are 11 August 2036, 11 April 2036 and 25 March 2036. The first shows a fourth-year maintenance fee paid on 7 August 2024. The application is listed as pending.
- **Runtime cost:** Not applicable.
- **Integration:** Get professional advice before building enemy ranks, or enemies that change because of what happened to another enemy.
- **License:** Patented. No licence found or searched for in depth.
- **Reusability:** Idea only, with caution.
- **Relevance:** High as a risk.

**[S24] FAtiMA Toolkit**
- **Authors / Publication:** GAIPS lab, Lisbon. Code: Apache-2.0.
- **Research problem:** Reusable emotional characters for games.
- **Architecture:** Appraisal rules, emotions, mood, autobiographic memory, decision rules.
- **Main algorithms:** OCC-style emotions. Exponential decay by half-life. Mood and emotion push each other.
- **Strengths:** Small, clear defaults in code (section 3.4).
- **Limitations:** C#. Last release 5.0, 6 September 2022. Last commit 31 May 2024. 7 open issues.
- **Runtime cost:** Not measured.
- **Integration:** Port the mood maths only.
- **License:** Apache-2.0.
- **Reusability:** Adapt.
- **Relevance:** Medium.

**[S25] ALMA: A Layered Model of Affect**
- **Authors / Publication:** Patrick Gebhard, AAMAS 2005, peer-reviewed. The paper did not load. I used the project page, a slide summary and a 2025 preprint that restates its values.
- **Research problem:** Combine short emotions, medium moods and long-term personality.
- **Architecture:** Three layers with three time scales.
- **Main algorithms:** Big Five traits set a default mood in pleasure, arousal and dominance. Emotions pull the mood.
- **Strengths:** The three time scales match our nature, mood and event split.
- **Limitations:** Three mood axes are hard to show to a player. The numbers I have are second-hand.
- **Runtime cost:** Not found.
- **Integration:** Take the layering. Skip the 24 emotion types.
- **License:** Paper. Software licence not checked.
- **Reusability:** Idea only.
- **Relevance:** Medium.

**[S18] Life Events and Personality Change**
- **Authors / Publication:** Bühler, Orth, Bleidorn and others, European Journal of Personality 38(3), 2024, peer-reviewed meta-analysis. Abstract only.
- **Research problem:** Do big events change traits?
- **Architecture:** 44 studies, 89 samples, 121,187 people.
- **Main algorithms:** Meta-analysis.
- **Strengths:** Large and preregistered.
- **Limitations:** Everyday life events, not combat. I could not read the exact effect sizes.
- **Runtime cost:** Not applicable.
- **Integration:** Supports small drift and strong identity.
- **License:** Paper.
- **Reusability:** Idea only.
- **Relevance:** Medium.

### 2.4 Culture and organisations

**[S19] Demography and Cultural Evolution (Tasmania)**
- **Authors / Publication:** Joseph Henrich, American Antiquity 69(2), 2004, peer-reviewed. Read as the author's draft PDF.
- **Research problem:** When do groups lose skills?
- **Architecture:** Learners copy the most skilled person, with errors.
- **Main algorithms:** Equation 2, in section 3.7.
- **Strengths:** One short formula with loss, luck and group size.
- **Limitations:** Contested in archaeology and in later experiments.
- **Runtime cost:** One draw per lesson.
- **Integration:** The best base for mentoring.
- **License:** Paper. The draft carries a do-not-cite note, so cite the published version.
- **Reusability:** Direct (maths).
- **Relevance:** Very high.

**[S20] Prestige, conformity and group-size evidence**
- **Authors / Publication:** Boyd and Richerson's conformity model, through Alex Mesoudi's online tutorial, model 5 (read). Jiménez and Mesoudi 2019 on prestige (summary only). Derex and others, Nature 503, 2013 (page opened, details from summary). A critical reply by Andersson and Read, and a critique in Synthese (summary only).
- **Research problem:** Whom do people copy, and does group size matter?
- **Architecture:** Copying rules: the majority, the respected, the successful.
- **Main algorithms:** Conformity formula in section 3.6.
- **Strengths:** Simple rules with known group effects.
- **Limitations:** Evidence for prestige copying is mixed. Prestige may not mean skill.
- **Runtime cost:** Tiny.
- **Integration:** Perfect for camp traditions. Prestige that misleads is good drama.
- **License:** Papers and tutorial.
- **Reusability:** Direct (maths).
- **Relevance:** High.

**[S21] Exploration and Exploitation in Organizational Learning**
- **Authors / Publication:** James G. March, Organization Science 2(1), 1991, peer-reviewed. Abstract only: the full text timed out.
- **Research problem:** Balance between refining and exploring.
- **Architecture:** Members learn from a shared code, and the code learns from members.
- **Main algorithms:** See [S22] for a rebuilt version.
- **Strengths:** The classic model of doctrine against individuals.
- **Limitations:** Abstract beliefs, not actions.
- **Runtime cost:** Tiny.
- **Integration:** The camp doctrine is the code.
- **License:** Paper.
- **Reusability:** Adapt.
- **Relevance:** High.

**[S22] Exploration and Exploitation Revisited**
- **Authors / Publication:** Simon Rodan, Scandinavian Journal of Management 22, dated 2005 on the copy. Read as the San José State University preprint.
- **Research problem:** Extends March with experiments, turnover and promotion.
- **Architecture:** Beliefs of +1, 0 or -1 per topic. An elite sets the code.
- **Main algorithms:** Code update by majority size (section 3.6).
- **Strengths:** States its formula and settings. March shared his original code with the author. Some turnover always beat none: on average 8% better at the best rate in a stable world, and 42% in a changing one.
- **Limitations:** Simulation only. Beliefs are abstract.
- **Runtime cost:** Tiny.
- **Integration:** Doctrine update after an expedition.
- **License:** Paper.
- **Reusability:** Adapt.
- **Relevance:** High.

**[S23] Organizational Learning**
- **Authors / Publication:** Barbara Levitt and James G. March, Annual Review of Sociology 14, 1988, peer-reviewed review.
- **Research problem:** How groups turn history into routines, and how that goes wrong.
- **Architecture:** Routines, experience, interpretation.
- **Main algorithms:** None. Two named failures: competency traps and superstitious learning.
- **Strengths:** Warns about the exact bugs a learning system will have.
- **Limitations:** Words, not formulas.
- **Runtime cost:** Not applicable.
- **Integration:** Credit rules in section 3.5. A competency trap is also a good story: a squad too used to one trick.
- **License:** Paper.
- **Reusability:** Idea only.
- **Relevance:** High.

### 2.5 Tools

**[S4] LimboAI**
- **Authors / Publication:** Serhii Snitsaruk and contributors. Repository and documentation.
- **Research problem:** Behaviour trees and state machines for Godot 4.
- **Architecture:** C++ as an engine module or a GDExtension. Blackboard, tree player, state machine, visual debugger.
- **Main algorithms:** Behaviour tree ticking, event-driven state machine.
- **Strengths:** Active, tested, documented, custom tasks in GDScript. The tree player has a manual update mode, so our own tick could drive it (`bt/bt_player.cpp`).
- **Limitations:** No utility, memory or learning. The extension version lacks some editor features.
- **Version check:** 1.9.0, published 12 December 2026. The README table says 1.9.x needs Godot 4.8 or higher as an extension, and targets Godot 4.8 as a module. `deps.env` pins 4.8-stable.
- **Android check:** `limboai.gdextension` lists arm64, arm32, x86_64 and x86_32 libraries. The build workflow has a job for each. The release has a 21.2 MB extension zip, and separate 201 MB Android library zips for the module version. I did not open the zips, so check that the `.so` files are inside.
- **Determinism check:** Random wait, probability, probability selector, random selector and random sequence use global `randf_range`, `randf` or `shuffle` (`compat/math.h` and `bt/tasks/`). My search of the tree, state machine and blackboard code found no function to save or restore a running tree.
- **Repository check:** 57 open issues and pull requests by the API. Last commit 21 December 2026. About 40 unit test files.
- **Runtime cost:** Not measured by me. The docs say the module is slightly faster than the extension.
- **Integration:** Only if hand-written priority lists become hard to edit. Then avoid all random tasks and rebuild trees on load.
- **License:** MIT. The logo has its own licence.
- **Reusability:** Direct for trees, but not needed now.
- **Relevance:** Medium.

**What a GDExtension means for determinism**
- It is native code built separately for each processor type. Seeded integer randomness is safe if we own the generator.
- Floating-point results may differ between a PC build and an ARM tablet. I found no Godot promise of identical results.
- Godot's docs say its generator is PCG32 today, but that the algorithm must not be relied on ([S33]). For saves that last many versions, our own small generator in GDScript is safer.
- A native add-on ties us to its release schedule at each engine upgrade.

**[S26] Other planners and utility projects**

| Project | Licence | Last release / last commit | Engine | Tests | Open issues + PRs | Verdict for us |
|---|---|---|---|---|---|---|
| [GdPlanningAI](https://github.com/WahahaYes/GdPlanningAI) (GOAP, Rust core) | Apache-2.0 | 1.0.0, 17 Nov 2026 / 28 Dec 2026 | README says 4.2+, project file 4.8 | Yes | 0 | No Android library listed, worker threads, wall-clock slice |
| [goap-godot-4](https://github.com/pixelrogueart/goap-godot-4) (GOAP) | MIT | plugin 1.1.6, no GitHub release / 29 Dec 2026 | project file 4.6 | None found | 0 | Readable example |
| [godot-goap](https://github.com/viniciusgerevini/godot-goap) | MIT | none / 18 Mar 2023 | Godot 4 not confirmed | None found | 2 | Learning example only |
| [Fluid HTN](https://github.com/ptrefall/fluid-hierarchical-task-network) (C#) | MIT | 0.4.1, 25 Feb 2026 / 26 Nov 2026 | C#, Unity packages | README says 160 | 3 | Best HTN code to study |
| [crashkonijn GOAP](https://github.com/crashkonijn/GOAP) (C#) | Apache-2.0 | 3.1.2, 6 Mar 2026 / 21 Oct 2026 | Unity | Not checked | 10 | Wrong engine |
| [Utility AI](https://github.com/JarkkoPar/Utility_AI) (C++) | MIT | 1.6, 23 Jan 2024 / 25 Feb 2025 | Godot 4.1.2+ | Not checked | 2 | Slow activity, we already have a scorer |
| [Beehave](https://github.com/bitbrain/beehave) (GDScript trees) | MIT | 2.9.3, 18 Aug 2026 / 20 Sep 2026 | project file 4.7 | Yes | 30 | Pure GDScript option for trees |
| [Game AI Kit](https://github.com/boscocp/game-ai-kit) | Apache | not checked / 12 Nov 2026 | project file 4.7 | Many files | Not checked | Broad, not studied in depth |

*Relevance: low to medium. Reusability: idea only, except Beehave (direct). Runtime cost: none measured.*

---

## 3. Formulas and constants worth adapting

### 3.1 Memory retrieval score

**Paper [S2], section 4.1:**

    score = a1*recency + a2*importance + a3*relevance      (all a = 1)
    recency = 0.995 ^ (game hours since last retrieved)
    each part is scaled to 0..1 across all memories (min-max)

At 0.995 per hour, recency is about 0.89 after a day and 0.43 after a week (my arithmetic).

**Released code** (`reverie/backend_server/persona/cognitive_modules/retrieve.py`, functions `new_retrieve` and `extract_recency`; `memory_structures/scratch.py`):

    score = 0.5*recency + 3*relevance + 2*importance
    recency = 0.99 ^ rank,   rank = 1, 2, 3, ...
    top 30 memories are returned, and their access time is updated

- **Weights differ.** The paper says all are 1. The code uses 0.5, 3 and 2.
- **Decay differs.** 0.995 per hour in the paper, 0.99 per *position in the list* in the code.
- **Order looks reversed.** The list is sorted from oldest access to newest, and the first item gets the biggest value. So the oldest item gets the most recency. With a weight of 0.5 this is easy to miss.

**Must change for us.** Relevance used text embeddings, and importance came from asking a model for 1 to 10. **Our proposal:**
- *Relevance* = share of matching tags: same person, same enemy type, same place, same kind of act. Use fixed weights per tag.
- *Importance* = a table by event type, raised for a bond or a feud. A friend's death is 10. A normal win is 2.
- *Do not scale by min-max.* One extreme memory then changes every other score, which makes causes hard to explain. Use fixed ranges.
- Break ties by memory id, so the order never depends on sorting.

### 3.2 Activation and forgetting (ACT-R)

From [S12], equations 1, 4 and 7:

    exact:     B = ln( sum over uses of t_j ^ -d )
    standard:  B ≈ ln( N / (1-d) ) - d * ln(L)
    hybrid:    B ≈ ln( t^-d + (N-1) * (L^(1-d) - t^(1-d)) / ((1-d) * (L - t)) )

`t` = time since last use, `L` = age, `N` = number of uses. The usual `d` is 0.5 ([S34], secondary).

Check with uses 2, 5, 9, 20 and 40 days ago: exact 0.63, hybrid 0.55 (my arithmetic).

- Store only `N`, first day and last day. Never store a growing list.
- Keep `t` at 1 or more. Handle `N = 1` and `L = t` as a special case to avoid dividing by zero.
- `ln` and powers are fine at camp time. Round the result to an integer before saving or comparing.
- **Our proposal:** forget the lowest activation when the list is full, but never a core memory.

### 3.3 Reflection trigger

From [S2] (paper 4.2; code `reflect.py` and `perceive.py`):

    counter starts at 150
    counter -= importance of each new event (1..10)
    if counter <= 0: reflect, then reset to 150

It fired two or three times per game day. The model asks 3 questions, retrieves memories for each, and writes 5 insights that cite their evidence. In code, new thoughts get an expiry date 30 days later.

**Must change for us.** We have far fewer events. **Our proposal:**
- Start with a threshold near 20 to 30, so a person reflects about every two or three expeditions. This is a guess to tune.
- Reflection is a count. Example: three or more strong memories with the tags "covered an ally" and "ally lived" add a small step to the cover weight.
- Save the memory ids as evidence. That is the trace the player can read.

### 3.4 Mood decay

Defaults in FAtiMA ([S24], `EmotionalAppraisalConfiguration.cs`, `Mood.cs`, `ConcreteEmotionalState.cs`):

    value(t) = value0 * exp( ln(0.5) / half_life * t )
    emotion half-life = 15 ticks,  mood half-life = 60 ticks
    mood += valence * emotion_intensity * 0.3
    new emotion potential += valence * mood * 0.3

Their time unit is a simulated tick, so only the 1 to 4 ratio carries over.

RimWorld ([S16], wiki): mood moves to a target at most +12 or -8 per game hour. Break lines sit at 35, 20 and 5 percent. Repeated thoughts usually count 0.5 to 0.9 each, and "Colonist died" lasts 6 days and stacks up to 5.

**Our proposal:** use the limited-speed form with integers. It needs no `exp` and reads well: "mood falls because of X, Y, Z".

Big Five to mood, as restated in a 2025 preprint that credits Mehrabian 1996 ([S25]):

    pleasure  = 0.21*E + 0.59*A + 0.19*N
    arousal   = 0.30*A - 0.57*N + 0.15*O
    dominance = 0.60*E - 0.32*A + 0.25*O + 0.17*C

**Caution:** a *positive* effect of neuroticism on pleasure looks wrong. The signs fit better if N means emotional stability. I could not open the originals to check. Do not use these numbers before that.

### 3.5 Weight change from experience (our proposal, built on [S15], [S18], [S23])

    surprise = result - expected_result          (both on a fixed scale, set before the fight)
    change   = step * share * clarity * surprise
    drift    = clamp(drift + change, -limit, +limit)

- `share` is how much this weight added to the chosen action's score. A weight that played no part does not change.
- `surprise` stops an easy win from teaching as much as a hard one.
- `clarity` is 0 when the fight was hopeless or trivial from the start. This guards against superstitious learning.
- `limit` is small compared with the gap between two people's birth values. That keeps them distinct.
- Update at most a few weights per person per expedition.
- For permanent change, follow Dwarf Fortress: a strong memory must last, be recalled, and then pass a seeded 1 in 3 roll.
- Save for each change: weight id, old value, new value, memory ids, day, rule version.

No source gives numbers for this. They must come from our own simulations.

### 3.6 Copying others and shared doctrine

**Conformity** (Boyd and Richerson, from Mesoudi's tutorial, model 5, equation 5.1 [S20]):

    p' = p + D * p * (1-p) * (2p - 1)

In the three-teacher form, a 2-to-1 majority is copied with chance `2/3 + D/3`, and the minority with `1/3 - D/3`. With `D = 0` people copy at random. The three-teacher table suits 20 people better than the smooth formula.

**Doctrine update** (Rodan's form of March's model [S22]):

    chance that doctrine adopts the majority view = 1 - (1 - l) ^ |k|

`k` is the size of the majority among the leaders, `l` the learning rate (default 0.5). Members then copy the doctrine with a set chance, also 0.5 by default. **Our proposal:** start much lower for members, so people stay different. Raise it only if tests show that deaths wipe out the doctrine (finding 8).

**Prestige-biased copying (our proposal).** I found no agreed formula in the sources I read. A simple choice weight:

    teacher weight = skill_seen^a * (1 + b*prestige) * (1 + c*bond) * (0 if feud)

Keep `prestige` separate from skill. Then the camp can follow a famous fool, which fits the doubts in the literature.

### 3.7 Mentoring and lost knowledge

Henrich 2004, equation 2 ([S19]):

    average change per generation = -alpha + beta * (0.577 + ln N)

`alpha` is the average loss in copying. `beta` is the spread of results. `N` is the number of learners in the pool.

| N | 0.577 + ln N | Skill holds if beta/alpha is above |
|---|---|---|
| 3 | 1.68 | 0.60 |
| 5 | 2.19 | 0.46 |
| 20 | 3.57 | 0.28 |

(My arithmetic.) So with one set of values, a camp of 20 can keep a tradition while a camp of 5 slowly loses it. This is a strong effect of losses, and it comes from a published model. Each lesson is one draw: the mentor's level minus `alpha`, plus seeded spread. A seeded table of integers can replace the Gumbel draw.

### 3.8 Utility curves

| Curve | Formula | Source |
|---|---|---|
| Power | `(x/m)^k`; examples k = 2, 3, 5 or 0.333 | [S8], 9.5.2 |
| Logistic | `1/(1+e^-x)`, x in -10..10 | [S8], 9.5.3 |
| Piecewise linear | Points joined by lines | [S8], 9.5.4 |
| Danger | `1-(x-1)^4` | [S9], fig. 13.1 |
| Runtime limit | `1-x^6` | [S9], fig. 13.2 |
| Cooldown | `x^5` | [S9], fig. 13.2 |
| Aggression | `clamp((1-(hp-min)/(max-min))*(1-a)+a, 0, 1)` | [S8], eq. 9.5 |
| Influence | `max - max*(dist/maxdist)`, or the ratio squared | [S10], eq. 30.1 and 30.2 |

- Choose among options within about 10% of the best, by weighted seeded chance ([S8], 9.6). Or take the best, for clearer cause and effect.
- Add a bonus to the current action to stop flip-flopping ([S8], 9.7).
- In equation 9.5, `a` is a personal aggression value. That is exactly the kind of number experience can shift.
- Integer powers are plain multiplication. Avoid `exp` and `pow` inside the tick.
- I could not confirm the often-quoted correction for multiplying many IAUS scores, so I left it out.

### 3.9 Gossip and evidence

From [S11] and the code in `config/salience_config.py` and `social_sim_config.py`:
- Salience: +0.1 per meeting. Friend or enemy 2, best friend +1 more, love interest 3, partner 5.
- Talk about the topics with the highest summed salience for both speakers.
- Evidence strength depends on type, trust in the teller, and the teller's own certainty. It fades with time.
- Retelling a belief makes the teller surer.
- Friendship starts at charge 15, enmity at -10.

---

## 4. Prototype versus production

| Claim | Where shown | Status |
|---|---|---|
| Real-time planning for fighters | F.E.A.R., Transformers, Killzone 2, Horizon | Shipped |
| Utility scoring with curves | The Sims (as described in [S8]), Guild Wars 2: Heart of Thorns | Shipped |
| Layered commander, squad, soldier | Killzone 2, Horizon herds | Shipped. The Killzone 2 player test was small |
| Influence maps in a live game | Heart of Thorns | Shipped |
| Slot memory that changes personality | Dwarf Fortress | Shipped. Details from a wiki |
| Labelled mood and stress | RimWorld, Crusader Kings III | Shipped |
| Social rules for any pair | Prom Week | Released as a free research game |
| Desire-based actors with reasons | Versu | Built as a storytelling platform |
| Belief trails, rumours, false memory | Bad News, a live performance piece | Demonstrated. Talk of the Town itself was unfinished in the chapter |
| Memory stream and reflection | 25 agents, two game days | Research demo only |
| Concordia agents | Research library | Research tool |
| Lyfe cost savings | Research environment | Authors' own figures |
| Small model on a tablet or phone | One word game | Early production case, reduced role |
| Skill loss, conformity, doctrine models | Mathematics, simulations, lab experiments | Not shown as game AI in anything I found |
| Weights learned over a campaign, with readable causes | Nothing found | Open |

---

## 5. Gaps

What none of these sources solves for us:

1. **From memory to weight.** Dwarf Fortress changes traits, but the pages I read do not describe a link to combat scoring. Generative Agents writes text. No source gives a tested rule from "recorded event" to "decision weight".
2. **Fair credit in a team fight.** Levitt and March name the problem. They give no formula.
3. **Staying distinct while sharing.** March and Rodan study it as a group average. They do not measure whether a player can tell people apart.
4. **Groups that learn as groups.** Horizon has group agents with shared knowledge. I found no description of a herd keeping lessons between fights.
5. **Tradition with a family tree.** Talk of the Town tracks where a belief came from. Henrich models skill loss. I found no source that joins the two for playable characters.
6. **Exact saves for learning minds.** Versu and Concordia save state. Neither discusses exact replay, or old saves after the rules change. We need rule versions and migration tests.
7. **Phone-class timing in GDScript.** I found no useful measurements. We must profile on a real tablet.
8. **Player understanding.** Few sources test whether players notice slow character change.

**What I searched.** Queries covered: utility, GOAP and HTN add-ons for Godot; HTN in Killzone, Horizon and Transformers; learned or explainable NPC weights; cultural transmission between NPCs, mentors and squad doctrine; character change in Wildermyth, Darkest Dungeon and Battle Brothers; BDI in games; limits and cost of LLM agents; small models on Android. This was one search for most topics, in English, in one day. So "I found nothing" is weak evidence. It does not show that nobody has done it.

---

## 6. Where sources disagree

- **Generative Agents, paper against code.** Different weights, a different decay, and a recency order that looks reversed (section 3.1).
- **Add or multiply scores.** Versu and CiF add weighted wishes, so many small reasons can win. Heart of Thorns lets one zero veto. Our mix: vetoes first, then a sum.
- **Is a planner worth it?** F.E.A.R. credits planning. The Killzone 2 thesis says the squad part could be done without it. Humphreys prefers HTN over GOAP for speed. These are the authors' own reports.
- **How to predict results.** The Versu paper criticises The Sims and F.E.A.R. for scoring a simplified guess of an action's effects. It runs the real effects and undoes them. That is accurate, but too costly for our tick.
- **Group size and skill.** Derex and others report that larger groups kept more complex knowledge. Andersson and Read reply that the data do not clearly show it.
- **Prestige.** Theory says it is a useful shortcut. A Synthese paper doubts it adds much over simple goal-directed choice.
- **Fast or slow teaching.** March found that fast copying of the code hurts learning. Rodan confirms this at very low turnover, and finds the reverse above about 3% turnover per period in a stable world and 10% in a changing one. Which case we are in depends on how often our people die.
- **Do traits change?** Games make single events change people for ever. The meta-analysis finds small effects. For drama, use rare large events. For daily drift, stay small.
- **Dwarf Fortress wiki.** It says a full short-term list drops the weakest memory even if the new one is weaker still. That is surprising. Pick our own rule on purpose.
- **Nemesis dates.** News pages give 2035 or 2036, and one misprints 3036. Google Patents gives the dates in [S17].

---

## 7. Source register

Status: **full** = text or code read in the parts that matter. **Part** = some pages or an abstract. **Summary** = search summary only.

| No. | Source | Kind | Status |
|---|---|---|---|
| S1 | Orkin 2006, [paper PDF](https://www.gamedevs.org/uploads/three-states-plan-ai-of-fear.pdf); [GDC Vault page](https://gdcvault.com/play/1013459/Three-States-and-a-Plan); [GOAP page](https://static.hlt.bme.hu/semantics/external/pages/GOAP/alumni.media.mit.edu/_jorkin/goap.html) | Talk paper | PDF full. The other two opened, not studied |
| S2 | Park et al. 2023, [arXiv 2304.03442](https://arxiv.org/abs/2304.03442); [code](https://github.com/joonspk-research/generative_agents), [retrieve.py](https://github.com/joonspk-research/generative_agents/blob/main/reverie/backend_server/persona/cognitive_modules/retrieve.py), [reflect.py](https://github.com/joonspk-research/generative_agents/blob/main/reverie/backend_server/persona/cognitive_modules/reflect.py) | Peer-reviewed, code | Main sections and code read |
| S3 | [Concordia code](https://github.com/google-deepmind/concordia); [DeepMind page](https://deepmind.google/research/publications/64717/); [arXiv 2312.03664](https://arxiv.org/abs/2312.03664) | Preprint, code | Agent and memory code read. Paper not read in full |
| S4 | [LimboAI](https://github.com/limbonaut/limboai); [release 1.9.0](https://github.com/limbonaut/limboai/releases/tag/v1.9.0); [docs](https://limboai.readthedocs.io/en/stable/) | Code, documentation | Relevant code read. Zips not opened |
| S5 | Humphreys, [HTN chapter](http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter12_Exploring_HTN_Planners_through_Example.pdf) | Practitioner chapter | Most read |
| S6 | Verweij 2024, [HTN Planning in Decima](https://www.guerrilla-games.com/read/htn-planning-in-decima); Thompson 2019, [Behind the AI of Horizon](https://www.gamedeveloper.com/design/behind-the-ai-of-horizon-zero-dawn-part-1-) | Talk page; secondary | Read through a page summariser. Slides not opened |
| S7 | Verweij 2007, [thesis](https://www.guerrilla-games.com/media/News/Files/VUA07_Verweij_Hierarchically-Layered-MP-Bot_System.pdf) | Master's thesis | Part (3.2.4, 5, 6.1, 7.1) |
| S8 | Graham, [utility chapter](http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter09_An_Introduction_to_Utility_Theory.pdf) | Practitioner chapter | Full from 9.5 |
| S9 | Lewis, [considerations chapter](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf); [IAUS page](https://gameai.com/iaus.php) | Practitioner chapter; vendor page | Chapter mostly read. Talk video not watched |
| S10 | Mark, [influence maps](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter30_Modular_Tactical_Influence_Maps.pdf) | Practitioner chapter | First half read |
| S11 | Ryan and Mateas, [chapter 37](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter37_Simulating_Character_Knowledge_Phenomena_in_Talk_of_the_Town.pdf); [code](https://github.com/james-owen-ryan/talktown) | Practitioner chapter, code | Full from 37.3. Code: part |
| S12 | Fisher et al. 2018, [ACT-R approximations](https://rd.springer.com/content/pdf/10.1007%2Fs42113-018-0015-3.pdf) | Peer-reviewed | Main sections read |
| S13 | Evans and Short, [Versu architecture](https://versublog.files.wordpress.com/2014/05/versu.pdf) | Author's paper | Sections 5 and 8 read |
| S14 | McCoy et al. 2014, [CiF](https://cs.uky.edu/~sgware/reading/papers/mccoy2014cif.pdf) | Peer-reviewed | Part |
| S15 | [Dwarf Fortress wiki, memory](https://dwarffortresswiki.org/index.php/Memory_(thought)); Adams, [chapter 41](http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter41_Simulation_Principles_from_Dwarf_Fortress.pdf) | Secondary; practitioner chapter | Wiki through a page summariser. Chapter full |
| S16 | RimWorld wiki, [mood](https://rimworldwiki.com/wiki/Mood) and [thoughts](https://rimworldwiki.com/wiki/Thoughts); [CK3 diary 31](https://forum.paradoxplaza.com/forum/developer-diary/ck3-dev-diary-31-a-stressful-situation.1399764/) | Secondary; developer post | RimWorld part. CK3 summary only: diary and wiki did not load |
| S17 | [US 10,926,179](https://patents.google.com/patent/US10926179B2/en); [US 11,660,540](https://patents.google.com/patent/US11660540B2/en); [US 12,201,908](https://patents.google.com/patent/US12201908B2/en); [US 2025/0108303](https://patents.google.com/patent/US20250108303A1/en) | Patent documents | Claims read: nearly all of the first, opening claims of the others. USPTO records not checked |
| S18 | Bühler et al. 2024, [record and abstract](https://www.diw.de/de/diw_01.c.1013207.de/s_16206.html), DOI 10.1177/08902070231190219 | Peer-reviewed | Abstract only. Full PDF did not load |
| S19 | Henrich 2004, [author's draft](https://www2.psych.ubc.ca/~henrich/Website/Papers/HenrichTasmania.pdf) | Peer-reviewed (draft copy) | Model section and appendix parts |
| S20 | Mesoudi, [tutorial model 5](https://amesoudi-abmtutorial.share.connect.posit.cloud/model5.html); Derex et al. 2013, [Nature](https://www.nature.com/articles/nature12774); Jiménez and Mesoudi 2019, [review](https://link.springer.com/content/pdf/10.1057/s41599-019-0228-7.pdf); [Synthese critique](https://link.springer.com/article/10.1007/s11229-020-02565-8) | Teaching text; peer-reviewed | Tutorial read. Others summary only |
| S21 | March 1991, [abstract](https://ideas.repec.org/a/inm/ororsc/v2y1991i1p71-87.html), DOI 10.1287/orsc.2.1.71 | Peer-reviewed | Abstract, through search. Full copy timed out |
| S22 | Rodan 2005, [working paper](https://www.sjsu.edu/cob/docs/OM-05-003.pdf) | Preprint of a journal article | Model and results in part |
| S23 | Levitt and March 1988, [copy](https://sjbae.pbworks.com/f/levitt_march_1988.pdf) | Peer-reviewed | Part: the two learning failures |
| S24 | [FAtiMA Toolkit](https://github.com/GAIPS/FAtiMA-Toolkit) | Code | Emotion and mood code read |
| S25 | [ALMA project](https://alma.dfki.de/); values restated in [arXiv 2507.19495](https://arxiv.org/abs/2507.19495), appendix A | Project page; preprint | Original paper did not load |
| S26 | Repositories linked in the table in 2.5; GdPlanningAI [algorithm notes](https://github.com/WahahaYes/GdPlanningAI/blob/main/docs/ALGORITHM.md) | Code | Metadata for all, notes for GdPlanningAI |
| S27 | Larooij and Törnberg 2025, [arXiv 2504.03274](https://arxiv.org/abs/2504.03274); [journal version](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12627210/) | Preprint; peer-reviewed | Preprint part. Journal version not opened |
| S28 | Oliveira 2026, [arXiv 2604.24636](https://arxiv.org/abs/2604.24636) | Preprint | Part: abstract, models, measurements |
| S29 | [Lyfe Agents](https://arxiv.org/abs/2310.02172); [Affordable Generative Agents](https://arxiv.org/abs/2402.02053) | Preprints | First in part, second summary only |
| S30 | [Planning in BDI agents](https://www.cambridge.org/core/services/aop-cambridge-core/content/view/66B76DBDC23B31C14D378C020FF37831/S0269888913000337a.pdf/planning-in-bdi-agents-a-survey-of-the-integration-of-planning-algorithms-and-agent-reasoning.pdf); [BDI overview](https://www.wikipedia.org/wiki/Belief%E2%80%93desire%E2%80%93intention_software_model) | Peer-reviewed; secondary | Summary only |
| S31 | Arm, [LLM bartender on mobile CPU](https://developer.arm.com/community/arm-community-blogs/b/mobile-graphics-and-gaming-blog/posts/space-bartender-using-llms-in-unreal-nne-on-mobile-cpu) | Vendor blog | Summary only |
| S32 | UC Santa Cruz, [Prom Week news](https://news.ucsc.edu/2012/02/prom-week/) | Secondary | Summary only |
| S33 | Godot docs, [RandomNumberGenerator](https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html) | Documentation | Read through a page summariser |
| S34 | Decay default 0.5: [code comment citing Anderson 2007](https://docs.rs/crate/pensyve-core/1.2.0/source/src/activation.rs) | Secondary | Summary only |

**Also not covered well:** OCC theory itself (only as used in FAtiMA and ALMA), Killzone 3, Ensemble (the later name of CiF), and Black & White. I did not find a paper I could open for these in the time used.
