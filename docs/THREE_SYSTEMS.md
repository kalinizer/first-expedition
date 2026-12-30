# Three systems: the sides, being read, and witnesses

Asked for on 31 December 2026. Built in this order, each tested and committed before the next.

1. **The sides act by themselves** (`core/world/Moves.gd`). A side says or shows what it means to do on a floor. Win that floor in time and it does not happen; otherwise it does, or fails by itself. One at a time, no new window.
2. **They read you.** Everybody keeps count of what the Master does in a kind of situation and acts on what they expect, before the Master decides. Every such act has a reason that can be read. Being wrong about the Master weighs more than being right, so nobody is judged for ever.
3. **Only witnesses** (`core/ai/Accounts.gd`). The Master sees every fight; the people at home only have what the survivors say. Now and then somebody tells it otherwise than it was, and only the Master can say so. Numbers the player needs to play (who is dead, who is hurt, what was won) are never hidden or wrong.

For all three: old saves load, chance only from `DeterministicStream`, nothing that has to be managed every day.

## 1. The sides
- Ten kinds of move in `data/moves.json`: take, burn, silence, cut, truce, betray, speak, help, heir, gather. About 20 things in 120 days, from Floor 2 on.
- A few are announced and stand on a floor with a sign for four or five days. Winning that floor stops them.
- The World page shows what is under way and how strong each side is.
- Needs an account with a history. Tests: `x_moves`.

## 2. They read you
- Five habits are counted (`data/reading.json`): whether you pull people out, whether you wait at the portal, how you treat the wounded, whether you keep your word, and the pad.
- What somebody is sure of changes how they fight, through the one list of reasons in `Bearing.parts`. The Tower page says it in one line at the door, their page says it in full with where they have it from.
- Some act first: they pack, or hide a wound because they expect to be sent anyway. The card says why.
- Proving somebody wrong weighs more than proving them right, old impressions fade, and nobody is so sure that they cannot be turned.
- Newcomers hear a weak version of it from the others. Tests: `x_reading`.

## 3. Only witnesses
- There was a small version before: `Witness.gd`, where the story of a death changes from mouth to mouth. That stays. New is that the teller can have a reason, and that you know better.
- Six untruths (`data/accounts.json`): they ran, they did not listen, they stood close and unhurt, they claim a kill, they spare a friend, they blame you for the portal. **Each comes from something the fight wrote down**, and the card gives the time. Nobody is accused of anything that did not happen; `x_accounts` checks that against real fights.
- Three answers: say it, speak to them alone, or let it stand. What is left alone is not over: they confess, somebody else who was there says so, or it stays and only you know.
- At most one every four days. In 40 test fights 16 left something to tell; most of those were "I was too far away".
- If nobody comes back there is nothing to tell, and no card.

## Measured
The same eight accounts (seeds 501 to 508, Standard, up to 70 trips, played by the simulated player), with the three systems and without:

| | trips | dead | dead per trip | highest floor of each |
|---|---|---|---|---|
| without | 516 | 250 | 0.48 | 30 30 27 20 18 19 24 30 |
| with | 497 | 243 | 0.49 | 24 30 24 29 30 21 29 29 |

Not harsher on average. Single accounts swing far more than that both ways, so eight can not show a small difference.

The first run showed a rule that was not fair: one death in a fight that was won counted as "you do not call us back", and nearly everybody ended up sure of it. Now it counts only if the fight was lost or at least two died. The simulated player always says what it saw, so what comes of the other two answers is tested, but not measured over whole accounts.

## Pictures
`docs/visual/living_world/`: `move.jpg`, `read_door.jpg`, `read_offer.jpg`, `expects.jpg`, `account.jpg`.

## Not known
- No person has played any of it. Whether being read feels fair, and whether the cards come too often, only people can say.
- All text is by hand and in English: six untruths with one wording each. Somebody who plays long will meet the same card again.
- "Late" is worked out from distance and health. Somebody may have been busy with an enemy of their own; the card says where they stood, not why.
