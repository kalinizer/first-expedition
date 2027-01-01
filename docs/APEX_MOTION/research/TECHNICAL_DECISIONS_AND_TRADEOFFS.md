# Decisions, and what they cost

Where the research disagreed with itself or with the present design, and what was chosen.

**1. No motion matching over every frame.** It needs minutes to hours of recorded movement [A01, A02]. We have about 200 poses. Searching so few gives the same answer each time, at the price of a search. What is kept is the idea: at the start of a blow, choose the drawing nearest to how the body stands. *Would change if:* a library of recorded movement is brought in. CMU's allows it [E01]; it means a download of about 181 MB, a retargeting step and editing. Recorded fights also tend to hide their intent, which Tekken's makers correct by hand [C06].

**2. `Motion.stream` stays, instead of inertialization.** Inertialization is cheaper to reason about and everybody uses it. It starts from a known switch of clip, and it can overshoot on fast movement [G12]. Ours has pushes, aim and falls arriving at any moment. Cost: a limit on acceleration rounds off sharp strikes. That is why the weapon arm has more freedom during a strike.

**3. The independent reviewer wanted less smoothness.** Their case: contact must read before anything is smooth, and filters should act only where a clip really jumps [G12]. Taken: contact comes first, and blows now load, hang and strike. Not taken: removing the filter elsewhere. The owner asked for one continuous movement, and a fight without it had 7 to 12 sudden moments a second for each fighter.

**4. Rules decide, pictures follow.** Distance matching would let the picture say when a blow lands [G13]. Refused: fights must come out the same on a server that draws nothing.

**5. Our own leg and arm solver instead of Godot's.** Godot 4.8 has one that works [B09, G11]. Ours is already in the loop with the same springs. Two systems writing the same bones is the larger risk. Cost: it is ours to maintain.

**6. No ragdolls.** They add bodies to the physics for each of the dead and can end in poses nobody drew. Falls are drawn, turned towards the push and staggered by bone. Cost: a body does not drape over a step or another body.

**7. Short hit-stop.** Fighting games hold 180 to 250 ms [C11]. With up to 20 bodies, 50 to 130 ms, and only for the two involved [C01].

**8. The place of a blow is computed, not drawn from the fight's luck.** It comes from the seed, the tick and the two fighters. No old fight changes, and the picture can ask early where a blow will land. Cost: a change to the tick order would change places.

**9. Limits on spiralling come before effects.** Two bad arm wounds add up to 76 % less power today. So: only the worst wound per part counts, each part has its own threshold, and at most one part that hurts defence may give. This is fairer and also less realistic than adding everything up.

**10. No armour for each part.** Clothing that exists will cover certain parts. New slots would mean more to manage, and the owner wants less.

**Licences.** Usable: CMU, and the CC0 libraries Quaternius, KayKit and Mesh2Motion. With credit: 100STYLE, ACCAD. Not usable: LAFAN1, Bandai Namco, SFU, Mixamo, Truebones. Unclear: Rokoko. None is in the project.

## Still not known
- What any of this costs on a phone.
- Whether people notice the place of a blow without being told. Only a playtest can say.
