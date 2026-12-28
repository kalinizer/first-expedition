# Game design research: attachment and loss

Priority confirmed by the owner: attachment and loss. Tags: [V] page read through a summarising tool, [S] search summary only, [C] checked in code at `a957128`, [A] internal audit of `c705d6a`.

## Sources

All accessed 2026-12-29.

- Tapas series page: https://tapas.io/series/pick-me-up/info
- Novel reader reviews, aggregate: https://ssn.so/series/3579/
- Webtoon reader reviews: https://myanimelist.net/manga/154587/Pick_Me_Up/reviews
- Blog review: https://www.chapterbrief.net/blog/pick-me-up-infinite-gacha-review
- Darkest Dungeon affliction design: https://gamedeveloper.com/design/game-design-deep-dive-i-darkest-dungeon-s-i-affliction-system
- RimWorld design: https://gamedeveloper.com/design/how-i-rimworld-i-fleshes-out-the-i-dwarf-fortress-i-formula
- RimWorld wiki: https://rimworldwiki.com/wiki/Social and https://www.rimworldwiki.com/wiki/Mood
- Lobotomy Corporation employees: https://lobotomycorporation.wiki.gg/wiki/Employees
- Undertale analysis: https://www.gamedeveloper.com/design/how-i-undertale-i-makes-you-think-hard-before-killing-monsters
- Fire Emblem resets: https://kotaku.com/even-the-people-behind-fire-emblem-hit-reset-when-somet-465971876
- XCOM interviews [S]: https://pcgamesn.com/xcom-2/xcom-jake-solomon-interview and https://www.gamespot.com/articles/how-xcom-2s-challenge-goes-deeper-than-just-permad/1100-6432989/
- Project files: `data/`, `core/`, `GUIDE.md`, `docs/GAPS.md`.

## Findings

Verified only.

**The source work**
- Its official description: a player who treated one-star units as throwaway practice becomes one, and must beat the player who controls him. [V, Tapas]
- Readers praise the premise and the tense opening arc. Common complaints: a sagging middle and predictable later hardship. [V, ssn.so, about 1,130 ratings, average 3.85]
- Some webtoon reviewers say death loses force when the dead were never developed, that stakes drop as the main cast is protected, and that side characters are flat. Others find the cast distinct. The sources disagree. [V, MAL]
- Readers also disagree about the ending. [V, ssn.so against a Korean blog]

**Comparable designs**
- Darkest Dungeon's developers show a stress number, signal inner state with barks before behaviour, and leave affliction behaviours partly unlisted so players learn them by watching. [V]
- RimWorld keeps opinions per direction, so two people can see each other differently. [V, wiki]
- Its designer argues the player must be able to perceive the simulation: a small distinct cast and events that persist long enough to overlap. [V]
- In Lobotomy Corporation the highest stat decides how an agent panics. [V, wiki]
- Undertale makes violence optional but tempting and changes the world visibly, without labelling the player. [V]
- Fire Emblem's developers reported resetting after losing units. [V]

**This build [C]**
- Deaths already produce last words, a cause sentence (`data/farewell.json`), grief by closeness (`core/ai/Grief.gd`), a kneeling "Mourn" activity and one touchable lantern per dead person on the plaza.
- A death adds stress and costs loyalty, but the `mourning` state itself changes only lobby behaviour, never a fight. [C, A]
- Floor hazards are defined in code and never filled by `TowerGenerator.gd`, so the Antidote Craft item can never matter.
- Evacuation costs 80 of 100 Command Energy, the same bar as orders (`InterferenceController.gd`). A bot evacuated in 0 of 326 Floor 3 runs. [A] A bot is not a person, so this is a warning sign only.
- Floor 3 clear rate per attempt, measured by that bot: 8% fresh without orders, 22% with, 23% trained without, 78% trained with. [A] `GUIDE.md` still claims 45% for the third case.

### Not verified: search summaries only

- XCOM's lead designer is reported to argue that permadeath builds attachment, and that full player control follows from it. [S]
- Most wiki detail on Pick Me Up (memory loss on summoning, synthesis damaging the survivor's sanity, ranked floor housing) comes from search summaries because Namu and Fandom refused access. Treat it as unconfirmed and do not cite it as canon.

## Relevant examples

- **One-sided loyalty.** RimWorld's directed opinions allow one person to call another a friend who calls them a rival. This project stores bonds and rivalries; a directed value would add grudges at little cost and more screen complexity.
- **A predictable breaking point.** A recruit whose strongest trait is courage and another whose strongest is composure should fail differently, and the player should be able to foresee it.
- **Absence you can walk past.** A lantern records that someone died. An unused bed, a friend who stops training, or a weapon nobody will pick up shows what is missing.

## Design implications

- Recognition has to precede loss. Give each recruit one want, one visible habit and one relationship early, then reveal more through survival, so a death also cuts off unread story. Give plain people quiet details too, or a sudden backstory becomes a death warning.
- A protected squad is the main threat to attachment. Rotation through wounds, fatigue and grudges helps more than stronger enemies, which raise deaths without raising what they mean.
- Sacrifice should be tempting, witnessed and remembered, with a real and costlier alternative. Forced guilt is cheap.
- Reward care and permit cruelty. If either is always optimal, there is no choice.
- With a small permanent roster, a lost investment hurts more than in games that offer replacements, so a loss needs a partial legacy: a keepsake, a trait in a survivor, a taught skill.

## Technical considerations

- New outcome-affecting state (grief in combat, directed opinions) must go in `HeroData.FIELDS`, `CombatUnit.FIELDS` or `CombatSimulator.to_dict()`, or reloads diverge.
- All chance comes from `DeterministicStream` with a new tag per new kind of roll.
- Event text belongs in `data/*.json`; rules belong in `core/`, not `ui/` or `render/`.
- Old saves must load, so new fields need defaults.

## Recommendations

Opinion, in order.

1. **Carry grief into the Tower.** A mourner gets added fear, or for Reckless and Stoic people added power, shown on the dossier and the expedition screen (`GameSession.gd`, `CombatSimulator.gd`, `Grief.gd`). It turns "bench them or take them angry" into a decision.
2. **Make the dead occupy space.** Beside the lantern, leave their bed empty and named for some days and have the closest friend use it (`CitadelCrowd.gd`, `FacilityBuilder.gd`, `data/farewell.json`).
3. **Stop feuds solving themselves.** Route duels through a decision for the player, and let a feud forced into one squad matter in the fight (`LobbyUtilityAI.gd`, `GameSession.gd`). [A] found they settle unprompted.
4. **Let gifts reveal the real `secret`.** At favorability 60 the game appends a random trait instead (`GiftEngine.gd`). [A] Revealing the stored past serves recognition; inventing a trait undermines it.
5. **Give evacuation its own single charge,** or keep the shared bar and draw the 80 reserve on the arc. The first departs from the design document, so it is the owner's call. I lean to drawing the reserve first, because the shared bar is real tension when the player can see it.
6. **Run the friend test** before adding systems: three or four players, then ask who died, why, and what in the lobby changed.

## Potential risks

- Grief penalties can spiral: a death causes fear, which causes deaths. Cap it and give a recovery path.
- Repeated rituals become routine by the tenth funeral.
- Explaining every cause can remove dread. Show the person's state clearly and keep enemy behaviour partly to be discovered.
- Three floors may not carry discovery for long. This is untested.
- Balance figures come from one bot with fixed habits and apply to `c705d6a`.
- No source establishes what Pick Me Up fans consider its emotional core. "Recognition" is my inference.
