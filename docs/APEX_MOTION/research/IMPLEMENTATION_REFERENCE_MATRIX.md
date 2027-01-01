# From what was read to what was built

State on 1 January 2027, branch `see-them`. "Built" means it is in the game and a test or a measurement covers it.

| What | Sources | Where | State | How it is checked |
|---|---|---|---|---|
| Springs solved exactly, the same at any frame rate | B01 | `Motion._spring` | Built | `x_motion`: same push at 20, 30, 60 |
| Feet take real steps into and out of a blow | A07, A08 | `Motion._step` | Built | `x_motion`: the front foot stands at contact |
| Load, hang, short strike | C06, C08, C19 | `ArenaView.swing_time` | Built | `FightReport`: land, sudden |
| A stopped blow runs back | C07, C09 | `ArenaView._stopped` | Built | By film only |
| Both fighters stop at a blow | C01 | `ArenaView._react` | Built; length by hardness only partly | By film only |
| Weapon goes to the part that is struck | G05, C02 | `ArenaView._goes_for`, `Motion` | Built | `FightReport`: miss |
| A blow has a place, and the wound comes from it | D08 | `Anatomy`, `Wounds.roll` | Built | `x_anatomy`, `x_wounds` |
| Collapse from the top down, staggered | B03, C03 | `LiveFigures.LATE` | Built | By film only |
| Clips shown one frame early | E18 | `LiveFigures.FIRST` | Fixed | `FightReport`: land |
| Different blows per weapon, falls by direction | C04, C06 | `tools/figures/moves.py` | Built | Sheets from the game camera |
| Choosing a blow by pose and aim | A01 to A03 | `render/motion/Blows.gd` | Built | `x_blows` |
| A part that has taken enough gives | D03, D06, D08 | `Anatomy`, `CombatSimulator` | Built | 40 equal fights with it off, win rate with it on |
| Worst wound per part only | D03 | `HeroData` | Built | `x_wounds` |
| Friends cover the hurt one | D03, D05 | `SquadMind` | Built | Win rate |
| Follow-through per person | C04, C05 | `Carriage`, `Motion` | Built | `x_blows`: same place at the blow, over 1 m apart a fifth of a second later |
| A script that finds bad clips | E | `tools/figures` | Planned | - |
| Slower joints for far bodies on phones | G07, G02 | `LiveFigures` | Partly, from before | Never measured on a phone |
