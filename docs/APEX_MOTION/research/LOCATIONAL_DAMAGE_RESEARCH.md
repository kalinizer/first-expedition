# Locational damage, armour, injuries and reactions (researcher D, 1 January 2027)

Source ids are in `refs_D.jsonl`. "Confirmed" means a developer text or a wiki page I read. "I conclude" is mine. Arithmetic on our rules is my own side calculation; the game was not run.

## 0. Found in our own code first

These were read in the code, not researched (working copy of 1 January, which has uncommitted changes in `core/` and `render/`).

1. **A stopped blow charges the arm that stopped it.** In `_hurt`, a block cuts damage to 0.3, moves `part` to `Anatomy.stopped_by(t)` and still calls `Anatomy.take`. Only shield carriers can block (`u.block` is 0 without one), so a good blocker fills their own shield arm. Once parts "give", this is the spiral: block well, block worse, get hit more.
2. **The shield arm cannot be wounded.** `Wounds.roll` cuts `arm_l` to `arm`, and `parts_of` maps `arm` to `arm_r`. Somebody whose shield arm took most can come home with a "Maimed Sword-Arm" and 30% less power. This is the lie `APEX_BODY.md` item 2 sets out to remove.
3. **Wounds on one part add up.** `HeroData` sums effects over all injuries. Grave `maimed_arm` plus grave `broken_arm` is (0.30 + 0.26) × 1.35 = 76% less power.
4. **`fire` has no leg wound, and no arm wound except with a staff.** `Wounds.roll` then falls back to a fire wound elsewhere. The same happens when the fitting wound is already carried.
5. **Promised in `APEX_BODY.md`, not in the code yet:** a shield covering `arm_l` and `body` from the front, `factor()`, and any effect of a part giving. (The contract says nothing is built until marked, so this is only a checklist.)
6. **Wound part and wound kind come from different things:** kind from `worst_by` (who brought them lowest), part from the whole fight's total. A wolf can be credited with an arrow-riddled leg.

## 1. Spiralling: what others do

| Game | How it works (confirmed) | What limits the spiral |
|---|---|---|
| Darkest Dungeon (D06) | At 0 HP a hero is on Death's Door: -10 accuracy, -25% damage, -5 speed. Further damage triggers a death roll: 67% base resist, capped at 87%. | Any healing of 1 HP ends the state. A lighter penalty (-2, -5%, -1) lasts until the quest ends. Survival is a separate roll, not more HP loss. |
| Battle Brothers (D08) | One hit above a share of max HP causes an injury. Developers say fighters now "progressively get weaker". | They accept the spiral inside a fight. The limits are the threshold (tough characters are injured less), a reserve roster, and temples for faster healing. Surviving a downing with a permanent injury "cushion[s] the impact" of losing important people. |
| RimWorld (D01, D02, D03) | Pain = damage × type factor; above 10% it lowers consciousness. At the pain shock threshold (80% for most) the pawn goes down. A part's efficiency is its remaining HP share. | Going down removes the pawn from the fight, and most enemies stop attacking the downed. The spiral ends in a rescue, not more hits. |
| Wildermyth (D09) | At 0 HP the player picks: die, be maimed, be scarred, lose an eye and so on. Survivors withdraw and heal in town. | The first choice always offers survival. A second in the same chapter does not. |
| Dwarf Fortress (D04, D05) | Pain from tissue damage, 150+ knocks out; broken bone is the worst; a useless arm drops what it holds. | Very little. It is a simulation that accepts the spiral. |
| XCOM (D10) | Critically wounded soldiers who are saved keep a permanent Will penalty. | Solomon says this creates a surprisingly strong bond. No limit was described. |

**What I conclude.** Two separate spirals need separate brakes. Inside a fight: cap the effects and get the hurt one out of the way. Between fights: let resting be a choice and keep penalties from stacking. We already have good brakes between fights (wound only below 34% health, one roll per fight, healing by hours, optional bracing). The weak points are items 0.1 to 0.3.

**Changes**
- `CombatSimulator._hurt`: record blocked damage on the arm at a much smaller share, or not at all. *Measure:* over 40 seeds, how often `arm_l` is `Anatomy.worst` for shield carriers, before and after.
- `data/anatomy.json`, new `most_guard_lost`: at most one of the two gives may be defensive (shield arm, head, leg). The other may only cost offence or breath. *Measure:* deaths within 10 s of a second give; Floors 1 to 30 win rate (contract: within 2 points).
- `HeroData` effect sum: per part, count only the worst wound (`parts_of` already takes the maximum). *Measure:* lowest power and speed any hero reaches in a long campaign run.

**The threshold of 0.30.** My estimate, with 9 hits of 10% health each (90% lost), flat aim weights and no side or armour multipliers:

| Aim | any limb gives | body gives | head gives |
|---|---|---|---|
| sword | 33% | 73% | 12% |
| blow | 21% | 80% | 21% |
| bite | 75% | 26% | 1% |

The part that gives most often against weapons is the body, whose effect (slower breath) is the one nobody can see. With 0.20 for head and limbs and 0.40 for body, sword becomes 82 / 47 / 36. That may be too much; the point is that one flat `gives` is the wrong shape. Make `gives` per part and tune from real fights. *Measure:* share of fights in which each part gives, per side.

## 2. Armour by region

**What others do (confirmed)**
- Battle Brothers: helmet and body armour are separate pools that wear down (developer blog describes the location-dependent injuries; the pool details I saw only in search excerpts, so treat them as unchecked).
- RimWorld (D01 and its Apparel page): items cover body part groups in layers, applied outermost first.
- Kingdom Come: many slots per body. Wikipedia says 16, the wiki says 20 (D15), with separate stab, slash and blunt defence.
- BattleTech (D11): 11 locations, each with armour and structure. Weisman in 2016 said damaged locations were "not being communicated well": players did not connect a weapon that stopped working with the arm being blown off.

**What one number cannot do:** decide *which* wound comes home, make two armours different in kind, and produce "the helmet saved them". **Where it costs:** slots to fill, sets to repair and a screen to read. I have no developer statement calling it busywork; that part is my judgement from the slot counts and from the owner's wish.

**Least worth having (my recommendation):** no new slots and no new items. Each existing clothing gets a coverage row over the six parts, which `factor(part, clothes)` reads, normalised as the contract says. Add one line when it matters ("Mail turned the bite"). Without that line the player cannot know coverage exists.
- Note that normalising to an expected 1 means armour choice changes *where* people get hurt and how uneven hits are, not how much over time. Say so in the item text, or players will assume "more armour, less damage".
- *Measure:* spread of wound parts by clothing over 40 seeds; total damage taken unchanged within noise.
- A separate helmet slot is the first thing I would add later, and only if players ask.

## 3. Telling the player

- **Words:** the contract's single line is right. Make it name cause and result together ("The warg gets Vekevi's sword arm. It hangs."), and put the part in the dossier text. This is the direct answer to BattleTech's problem.
- **Pictures:** at 90 to 250 pixels, carried arm, limp, dropped guard and stoop will read; face and fingers will not. Fallout New Vegas (D12) has a crippled target pause to clutch or reel, and limp when both its legs are gone (that last part is for the player character in third person). A short flinch at the moment of giving is what marks the change; the lasting posture alone is easy to miss.
- **Sound:** a distinct sound for a give, unlike hit and block. I found no source to lean on here.
- **Which wounds are remembered:** I found **no source that measures this**. What the sources do support: Overhype says permanent injuries feed "the emergent story" and names a missing nose as making a character distinct (D08); Wildermyth makes eye and limb loss a chosen moment (D09); Solomon ties lasting wounds to bond (D10). My inference: people retell wounds that are permanent, visible and tied to a moment and an attacker. A "-12% health" line is none of those.
- **Worth considering:** a choice at the moment of a grave wound, as in Wildermyth. It costs one tap, once in a long while. Against it: squads fight by themselves, and a pause mid-fight breaks that; put it in the after-fight screen if at all.

## 4. How others react

**Confirmed:** most RimWorld enemies stop attacking a downed pawn; hungry predators and murderous rage are exceptions, and downed pawns crawl away (D03). Dwarf Fortress's wiki says the AI goes for helmet then head on an unconscious target (D05), which players of a colony game get no say in. Bushido Blade (D13) lets leg hits force a fighter to crawl.

**Ours, already there:** `_choose_for_hero` peels toward anyone under `SHIELD_PERIL`; monsters whose way is `cull` lean to the lowest health; `SquadMind` has covering.

**Recommended**
- Friends (`_choose_for_hero`, `SquadMind`): treat a given shield arm or leg like being in peril: step between, peel whoever is on them. The hurt one steps back behind them. *Measure:* deaths after a give, with and without.
- Enemies: only `cull` kinds (wolves and the like) add a small pull toward a given leg or shield arm. Others ignore it. It is readable ("they smell it") and does not make every fight a pile-on. *Measure:* share of deaths that were somebody with a given part; win rate.
- Do not add finishing blows on the fallen. We have no downed state here, and adding one is a design question of its own.

## 5. Weights and injuries

**`data/anatomy.json`**
- The aim rows are reasonable and I found no source that would justify other numbers. No game gives us "true" weights.
- Splitting arm and leg into halves makes any single limb about 5 to 20% of hits, which is why limbs rarely give (section 1). Fix the thresholds, not the weights.
- The shield term promised by the contract is the most important missing weight.
- Large attackers have no "high" table to mirror `low`. Low priority.

**`data/injuries.json`** (16 wounds)

| Missing or wrong | Why | Suggestion |
|---|---|---|
| Shield-arm wound | item 0.2 | `"part": "shield_arm"` or keep the side in `parts_of`; effect on block and dodge, not power |
| Fire on leg and arm | item 0.4 | one "Seared Leg", one "Seared Hand" |
| Fallback can change part | item 0.4 | fall back to any wound on the **same part** before any wound of the same kind |
| Eye | memorable and visible (Fallout, Wildermyth) | grave-only head wound with its own mark |
| Hand | a common real target; drops or weakens grip | light or serious arm wound |
| Legs only slow | a bad leg should also dodge worse | small `dodge` on leg wounds |
| No short, minor ones | every wound is 36 to 90 hours before grade | one or two quick ones (winded, turned ankle) so a scrape is not a week |

Keep the number of draws unchanged, as the contract asks. Adding rows changes what `rng.pick` returns for old seeds, so check the server's honest copy agrees across versions.

## Ranked by gain for cost

1. Fix blocked damage and the shield-arm mapping (small; removes a spiral and a lie).
2. Count only the worst wound per part (a few lines).
3. Per-part `gives`, and one defensive give at most (data plus a few lines).
4. Cause-and-result line, plus a flinch when a part gives (small).
5. Friends cover the hurt one; `cull` monsters notice (moderate; needs win-rate runs).
6. Fill the injury gaps and the fallback (data).
7. Coverage rows on clothing, with a line when it matters (moderate).

**Leave alone:** pain, bleeding and organ models (RimWorld, Dwarf Fortress: they need a health screen and a doctor loop); limb loss (new figures, clips and gear rules for every case); armour slots per region; physics dismemberment and driven sword arms (Die by the Sword needs a player steering); Euphoria-style simulation (out of budget).

**Not covered:** Kenshi (its wiki refused automated reading, so nothing here rests on it); Red Dead Redemption 2 and GTA internals (D14 confirms only that injured enemies have more reactions); no talk or video was watched.

## Five findings that should change our rules

1. **Blocking currently wounds the blocker, on the wrong arm.** Blocked damage fills the blocking arm and `arm_l` becomes a sword-arm wound. Source: our `_hurt`, `Wounds.roll`, `parts_of`; Battle Brothers ties the disability to the place hit (D08).
2. **Put a floor under the spiral.** Worst wound per part only; at most one defensive give; survival stays separate from penalties. Sources: Death's Door (D06), RimWorld downed (D03).
3. **One threshold for all parts hides the visible injuries.** Make `gives` per part. Source: my calculation from `data/anatomy.json`.
4. **Tie every consequence to its cause on screen.** Source: Weisman on BattleTech (D11).
5. **Have friends cover the hurt one, and only some monsters hunt them.** Sources: RimWorld enemies mostly leave the downed (D03), Dwarf Fortress targets the helpless (D05); the recommendation itself is mine.
