# Squad AI that looks and acts smart: research notes

Read = page or PDF opened. Snippet = search summary only, treat as unverified. Numbers marked "proposal" are mine and need tuning.

**Check first:** "low health but they keep coming" may mean the goblins, not the heroes. Hurt-hero step-back already exists, so behaviours 1 and 2 target goblins. Ask the player.

## Findings

**Morale and retreat**
- Days Gone (read): http://www.gameaipro.com/GameAIProOnlineEdition2021/GameAIProOnlineEdition2021_Chapter12_Squad_Coordination_in_Days_Gone.pdf
  - Five confidence levels from a strength ratio (health, weapons, wounds, kills, losses); squad value is the average, rounded toward neutral.
  - Worried or lower: disengage. Confident or higher: press. Half move while half cover, in short hops, alternating.
  - Kill/loss memory survives the fight and fades slowly.
  - Flankers leave the rear open so the enemy can flee.
- Battle Brothers (read): https://battlebrothersgame.com/dev-blog-44-retreating-enemies . Only the last survivors flee, when they cannot win; the player can intercept them. The post concedes chasing archers stays a problem.
- Last of Us (read, partly): http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter34_Human_Enemy_AI_in_The_Last_of_Us.pdf . A coordinator hands out roles (flanker, approacher, etc.); only one NPC needs to be attacking at a time, freeing others to manoeuvre.

**Focus and attacker limits**
- Kingdoms of Amalur (read): http://www.gameaipro.com/GameAIPro/GameAIPro_Chapter28_Beyond_the_Kung-Fu_Circle_A_Flexible_System_for_Managing_NPC_Attacks.pdf . Each target has a capacity (example 12); each attacker a weight (soldier 4, troll 8). Attacks have a second budget. Those without a slot wait outside, visibly.

**Dithering**
- Utility considerations (read): http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf . Commitment bonus, cooldowns, run-time limits. It warns these move the oscillation point rather than remove it.
- Dual utility (read): http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter03_Dual-Utility_Reasoning.pdf . Rank picks the category (survival beats damage), weight picks within it.
- Days Gone: move the frontline only past a change threshold, cap its rate of change, speed up for large changes.

**Readability**
- F.E.A.R. (read): http://www.gameaipro.com/GameAIPro2/GameAIPro2_Chapter02_Combat_Dialogue_in_FEAR_The_Illusion_of_Communication.pdf . Orkin: "If the AI didn't say it, it didn't happen." Use two- or three-line exchanges, explain inaction ("nowhere to go"), and announce casualties.
- Halo (read, via fetch summary): https://www.halo.bungie.org/misc/gdc.2002.haloai/talk.html?page=19 . Playtests with 25-35 newcomers; subtle reactions were missed, and even exaggerated grunt panic was linked to its cause by a minority.
- Reactions (read): http://www.gameaipro.com/GameAIProOnlineEdition2021/GameAIProOnlineEdition2021_Chapter11_You_had_me_at_AAAAHHH_On_the_importance_of_reactions_in_game_AI.pdf . Stagger group reactions (human range 0.2-0.4 s), add bark cooldowns, show state changes.

**Memory and adaptation**
- F.E.A.R. (read, same chapter): squads avoided places where they had seen comrades shot or killed, for a while.
- Days Gone: decaying kill/loss tally, above.
- MGSV (snippet): helmets after repeated headshots, night vision after night raids. https://metalgear.fandom.com/wiki/Revenge_System_(enemy_preparedness) (fetch refused)
- Shadow of Mordor (snippet): individual enemies remember encounters. https://www.pcgamer.com/shadow-of-mordors-nemesis-system-inspired-by-multiplayer-sports

**Player-set tactics** (snippet): Dragon Age Origins conditions such as potion below 50% health. https://dragonage.fandom.com/wiki/Combat_Tactics

**Not verified:** XCOM, Total War thresholds, Darkest Dungeon, Pillars, TFT, Teamfight/Football Manager AI rules, Battle Brothers rotation. I found nothing usable or did not get that far.

**Limits of transfer:** Days Gone and F.E.A.R. are cover shooters. In melee, backing away gives free hits and can look like fleeing for no reason.

## Evaluating without survivorship bias
Wald's point (read, https://en.wikipedia.org/wiki/Survivorship_bias): data from returners misses what killed the rest. Here (proposal):
- Run the same seeds with each behaviour on and off; keep every run, including early wipes. Never average only over runs that reached wave N.
- Log a death record for every hero: last 5 s of damage sources, state, order, whether an escape or helper existed, ticks since last decision change.
- Also log near-deaths that survived, so the same trigger can be compared across both outcomes.
- Classify deaths: never tried to leave / tried too late / blocked / helper died too / player order.
- Autoplay with both sensible and careless order policies (idea from http://www.gameaipro.com/GameAIProOnlineEdition2021/GameAIProOnlineEdition2021_Chapter10_AI-Driven_Autoplay_Agents_for_Prelaunch_Game_Tuning.pdf, read partly).
- Ask players "why did that unit do that?"; win rate cannot measure readability.

## Ranked: 8 to add next (all thresholds are proposals)

1. **Goblin morale with visible break.** Score from health, nearby allies vs heroes, recent deaths; steady / shaken / broken, with separate enter and exit values and a 2 s minimum. Why: answers the likely complaint directly. Risk: chasing stragglers drags out waves; let broken goblins leave the map. Measure: share of low-health goblins still advancing; wave end time.
2. **Panic spreads from a leader or a burst of deaths.** Two deaths within 3 s, or the shaman's death, lowers nearby morale with 0.2-0.4 s staggered reactions. Why: cause and effect the player can see. Risk: snowballing makes waves trivial. Measure: routs per wave; hero damage taken.
3. **Intent barks and icons.** On each plan or state change show one icon and a short two-unit exchange, including "can't get out"; global cooldown 4 s, per line 20 s. Why: existing smarts are wasted if unseen. Risk: noise, or lines claiming things that do not happen. Measure: player explains the action correctly.
4. **Melee attacker slots and waiting ring.** Capacity per hero by size weight; surplus goblins circle or seek the backline. Why: fewer dogpiles and clearer fronts. Risk: deliberately weaker goblins; tune capacity upward. Measure: peak attackers per hero, burst deaths.
5. **Fighting withdrawal in pairs.** When the squad is losing, half step back a short distance while half hold; swap on a fixed tick interval; stop on recovery or a wall. Why: regroup instead of trickling. Risk: free hits while moving, endless retreat. Measure: deaths during withdrawal vs holding, same seeds.
6. **Peel.** If a goblin reaches a ranged or hurt hero, the nearest healthy melee hero takes it, committed for 2 s; one peeler per threat. Why: obvious teamwork. Risk: abandoning the front. Measure: backline damage, frontline deaths.
7. **Decaying fight memory, both sides.** Keep per enemy kind (and per goblin side, per hero tactic) a small tally of losses; it raises caution or changes approach and halves each wave. Show it ("they remember the bombs"). Why: the requested learning. Risk: hidden, unfair-feeling difficulty; runaway timidity; cap it. Measure: repeat deaths to the same cause.
8. **Commitment rule across all decisions.** Survival rank above damage rank; switch within a rank only if the new score is 15% higher, except on emergencies. Why: protects 1-7 from jitter. Risk: sluggish response. Measure: decision flips per unit per 10 s; A-B-A reversals under 2 s should be near zero.

Implement timers as tick counts and draw stagger from the seeded RNG. Build order I would use: 8, 1, 3 first, then re-test before adding more.
