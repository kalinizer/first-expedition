# The owner's chapter notes against the game

30 December 2026. The owner passed on notes about the novel's systems with chapter numbers. Nobody here has checked the chapters. They are better evidence than the wiki
summaries in `novel_systems.md`, but where this page says "the notes say", that is all it knows. Mechanics may be shared; names, people, plot and wording may not.
"In the game" was looked up in the code or in `../GAPS.md`.

## The game already does it
Autonomous people who refuse, leaders and orders in a fight, slow motion and drawn arrows, facilities that need workers, beds that limit the roster, forging with blueprints, synthesis that removes the donor,
promotion as a separate and dangerous step, dormant engravings, bonds and feuds, fear and stress, survival, escort and siege floors, an archive of the dead with limited places, continuous fights without a grid.

## It differs, and may stay as it is
| The notes say | The game | Advice |
|---|---|---|
| Promotion at levels 10, 20, 40, 55, 70 | Caps 10, 25, 45, 70, 90, 99 | Keep. The balance was measured on these |
| Lobby healing restores even lost limbs (ch. 8, 21) | Wounds and scars last | Keep. Loss that stays is what this game is about |
| Fear, panic and despair cost 30, 50 and 80% (ch. 2-3) | Fear and panic change what people do, not one number | Keep |
| Engines and entities in C# (the notes' own design section) | GDScript, `core/` apart from `render/` already | Ignore |

## Missing, best first
| # | What | Where in the notes | Size | Checklist |
|---|---|---|---|---|
| 1 | **Mark somebody as protected**, so that they cannot be put into synthesis by mistake | ch. 5, 15, 172 | S | **Done 30 December 2026**, on the hero's page under Person |
| 2 | **Weekday dungeons.** | ch. 23-25 | M | **Done.** Merged and made easier: 0 to 0.2 deaths a visit |
| 3 | **People refusing together**, with somebody who speaks for them and demands that can be met | ch. 48-49 | M | **Done.** `Strike.gd`: you give your word and have three days to keep it |
| 4 | **Officers** who run a part of the base while you are away, never summons or sacrifice, with proposals that wait for you | ch. 98, 156-158, 203 | M | **Done.** `Officers.gd`: quartermaster, drill, second |
| 5 | **Goals that change after the squad has gone in** | ch. 18-19, 141 | M | **Done.** `Turn.gd`, `data/turns.json`: hold until the bell, everybody to the gate, bring down the one giving orders |
| 6 | **Watching a fight again** | ch. 13, 57 | M | **Done.** `Rewatch.gd`: the last expedition, from the debrief and the chronicle |
| 7 | **Orders to hold back**: drive off or capture instead of kill | ch. 276 | M | **Done, without capture.** `Mercy.gd`, `data/mercy.json` |
| 8 | A second squad that fights | ch. 7, 18, 141 | L | **Half done.** `Reserve.gd`: those at the portal can be sent in for whoever fell. Two fights at the same time are not built |
| 9 | Airships, war between Masters, seasons | ch. 88, 124-128, 180 | XL | 21-23. Needs a server |

The owner said yes to all of it on 30 December 2026.

## Left out, with the reason
- **Capturing enemies:** the only prisoners here are goblins, and there is nothing they could do at home. The mission on Floor 2 already frees a captive.
- **Two fights at once:** the second would have to fight without your orders, and that every loss was your order is what this game is about.
- **9:** needs other players and a server. Nothing was started.
