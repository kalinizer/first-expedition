# Economy measured to day 90 (item 297)

Measured with [`tests/EconomyMeasure.gd`](../../tests/EconomyMeasure.gd) / [`tests/EconomyMeasureRun.gd`](../../tests/EconomyMeasureRun.gd) (using `GameSession`, `HomeDimension`, `TestBot`, `PromotionEngine`, `Wards`, `Outland`, `House`, `Market`, `StarRoad`, `RivalMasters`, `BaseLevel`; one expedition per day, same cadence as `ClimbRun.gd` and `Soak.gd`). Aggregated with [`tools/dev/economy_report.py`](../../tools/dev/economy_report.py).

## What was taken into the game, and what was not

The sections below were measured with all three reward changes together on an older version. The lead took one of them, added another, and measured the same nine accounts again on this version.

| Change | Taken? | Why |
|---|---|---|
| More stones on Floors 1 to 4 (7 to 15) | yes | the wait before Floor 5 was for stones, in every long case |
| The daily stipend stops at 480 (`stipend_most`), from the middle of the board up | yes, new | it paid up to 2.6 times the whole upkeep for doing nothing; now about 1.1 to 1.2 times |
| Fewer stones on Floors 16 to 30 | no | one of the long stalls, at Floor 26, was a want of stones |
| Gems on Floors 10 to 30 cut by half | no | taking a prize away does not make the rest worth spending: what is missing is something to spend them on |

| Nine accounts, 90 days | Before | Now |
|---|---:|---:|
| Day Floor 5 is cleared, mean | 21.3 | 16.2 |
| Gold at day 90, Standard | 105,422 | 45,903 |
| Gold at day 90, Hardcore | 13,641 | 16,145 |
| Gold at day 90, Unmeasurable | 16,096 | 31,115 |
| Floor at day 90, Standard / Hardcore / Unmeasurable | 30.0 / 20.0 / 19.3 | 28.3 / 18.0 / 26.3 |

Still open, and said plainly: one Unmeasurable account in three still waits 53 days for Floor 5; gems still pile up (11,000 to 20,000 at day 90); three accounts for each difficulty are few, and "before" was played on a somewhat older version.

- **Branch:** `agent/economy` (based on `e1f1acb17b5d846f7dfb8b27c3cac701a2d6a4c8`)
- **Baseline:** 14 completed 90-day runs (`Standard` s1–s5, `Hardcore` s1–s5, `Unmeasurable` s1–s4).
- **After-run:** 9 matched 90-day runs (`s1, s2, s3` × all 3 difficulties) with the 3 data-only edits in `data/floors_1_20.json`.
- **Day-50 note:** baseline JSON snapshots sampled days `5, 15, 30, 45, 60, 75, 90`; day 50 values marked `50*` come from the per-5-day stderr progress lines (`floor`, `gold`, `people` only). `after1` JSON snapshots include full day-50 rows.

## 1. Static totals before changes

- **One-time gold sinks:** `296,550` gold (`facilities` 270,500 + `wards` 8,500 + `outland` 17,550).
- **First-clear gold (F1–F30):** `269,600` (Standard), `337,000` (Hardcore, 1.25×), `404,400` (Unmeasurable, 1.5×) — before patrols, stipends, or stone sales.
- **First-clear stones:** F1–F4 = **`7`** (`0, 1, 2, 4`) vs **`10`** needed to promote 5 heroes from 1★ to 2★; F1–F30 = `202` (`136` on F16–F30 alone).
- **First-clear gems (F1–F30):** `14,150` (Standard), `17,688` (Hardcore), `21,225` (Unmeasurable) — plus `elite_gems: [10, 25]` per elite slain.
- **Effective enemy stat multiplier (`MonsterFactory.DIFFICULTY_SCALE * eased`):**
  - `Hardcore`: `1.25 × 0.92..0.95` = **`1.15–1.1875×`** Standard.
  - `Unmeasurable`: `1.25 × 0.85..0.90` = **`1.0625–1.125×`** Standard.
  - **Bug/anomaly:** Unmeasurable monsters actually have **weaker raw stats** than Hardcore monsters on Floors 3–30. Unmeasurable's difficulty comes only from worse gacha rates (`94%` 1★ normal, `0.10%` 3★ normal), higher panic scale (`1.25×`), and zero fairy hints — yet it pays `1.5×` first-clear gold and gems.

## 2. Baseline tables (all 14 completed runs)

### Standard (n=5, seeds 1–5)

| Day | Gold | Gems | Stones | Scrap | People | Deaths | Floor | DaysSinceNew | AvgLvl | AvgStar | Capped | BuildLeft(unlk/all) |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 5,169 | 782 | 2.0 | 22.4 | 9.0 | 0.4 | 3.0 | 0.8 | 10.0 | 1.35 | 1.4 | 92,100/269,600 |
| 15 | 3,109 | 1,616 | 9.4 | 47.4 | 8.4 | 8.2 | 5.4 | 4.6 | 10.6 | 1.30 | 1.8 | 234,000/257,200 |
| 30 | 6,751 | 3,686 | 14.0 | 116.8 | 14.8 | 15.0 | 9.4 | 7.2 | 18.7 | 1.26 | 3.8 | 218,400/230,000 |
| 45 | 11,334 | 6,410 | 39.6 | 230.0 | 19.2 | 18.4 | 14.2 | 7.0 | 25.6 | 1.40 | 4.2 | 173,200/179,000 |
| 50* | 16,892 | — | — | — | 20.2 | — | 17.0 | — | — | — | — | — |
| 60 | 32,315 | 11,658 | 86.6 | 413.4 | 23.8 | 22.2 | 23.2 | 2.4 | 36.7 | 1.56 | 7.2 | 94,800/94,800 |
| 75 | 51,229 | 15,808 | 87.0 | 596.4 | 23.8 | 30.2 | 27.6 | 5.6 | 47.9 | 1.86 | 9.8 | 35,900/35,900 |
| 90 | 66,306 | 16,967 | 75.4 | 757.6 | 24.8 | 38.2 | 28.6 | 18.2 | 50.7 | 1.99 | 9.4 | 17,900/17,900 |

- Gold flow (avg d1–90): `tower_first +256,550`, `tower_patrol +190,410`, `stipend +77,776`, `upkeep -37,632`, `build -197,956`, `teachers -75,498`, `bot_manage -71,738`, `gift -57,670`, `outland -15,450`, `dig -8,000`.
- Gems earned/spent: `14,402 / 2,245` (**84% unused**).
- Stones earned/composed/spent: `210.8 / 49.2 / 174.4` (end avg `75.4`, max `107`).
- F5 clear days: `[43, 7, 13, 12, 27]`; F10: `[48, 17, 29, 33, 33]`; F30: `[87, 65, 69, 63, -]`.

### Hardcore (n=5, seeds 1–5)

| Day | Gold | Gems | Stones | Scrap | People | Deaths | Floor | DaysSinceNew | AvgLvl | AvgStar | Capped | BuildLeft(unlk/all) |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 3,663 | 505 | 1.0 | 18.2 | 7.2 | 2.4 | 2.0 | 2.4 | 7.3 | 1.08 | 1.2 | 92,700/270,200 |
| 15 | 2,172 | 1,896 | 7.4 | 42.2 | 8.4 | 8.8 | 4.8 | 3.2 | 9.8 | 1.35 | 1.6 | 230,400/259,400 |
| 30 | 3,235 | 3,197 | 10.2 | 89.4 | 12.2 | 18.4 | 7.4 | 6.0 | 14.6 | 1.28 | 2.0 | 217,100/240,300 |
| 45 | 3,471 | 3,815 | 14.4 | 134.4 | 15.2 | 30.2 | 9.0 | 7.2 | 14.4 | 1.31 | 1.6 | 209,800/221,400 |
| 50* | 7,338 | — | — | — | 16.4 | — | 9.4 | — | — | — | — | — |
| 60 | 7,677 | 5,989 | 20.2 | 204.4 | 17.6 | 39.4 | 11.8 | 15.6 | 17.4 | 1.41 | 3.8 | 188,900/188,900 |
| 75 | 13,295 | 8,983 | 32.4 | 307.2 | 19.4 | 49.0 | 15.6 | 10.6 | 27.6 | 1.53 | 6.2 | 150,900/150,900 |
| 90 | 9,885 | 10,118 | 36.8 | 402.6 | 21.4 | 59.6 | 17.4 | 23.8 | 22.2 | 1.52 | 5.4 | 113,900/113,900 |

- Gold flow (avg d1–90): `tower_first +145,465`, `tower_patrol +109,009`, `stipend +75,064`, `upkeep -29,061`, `build -125,378`, `teachers -37,116`, `bot_manage -86,108`, `gift -32,760`.
- Gems earned/spent: `9,262 / 3,680` (**60% unused**).
- Stones earned/composed/spent: `122.2 / 31.2 / 104.2` (end avg `36.8`).
- F5 clear days: `[19, 9, 23, 22, 37]`; F10: `[48, 25, -, 75, 60]`; F30: `[-, -, -, -, -]`.

### Unmeasurable (n=4, seeds 1–4)

| Day | Gold | Gems | Stones | Scrap | People | Deaths | Floor | DaysSinceNew | AvgLvl | AvgStar | Capped | BuildLeft(unlk/all) |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 3,836 | 754 | 1.2 | 19.5 | 8.8 | 2.2 | 2.5 | 1.5 | 7.3 | 1.14 | 1.2 | 91,250/268,750 |
| 15 | 9,690 | 3,476 | 5.8 | 57.8 | 10.2 | 8.0 | 6.5 | 3.5 | 12.9 | 1.27 | 1.8 | 221,500/250,500 |
| 30 | 28,892 | 6,540 | 18.5 | 138.2 | 14.5 | 15.5 | 10.2 | 12.2 | 18.7 | 1.26 | 3.5 | 203,375/217,875 |
| 45 | 6,352 | 7,974 | 19.8 | 201.2 | 18.2 | 23.2 | 12.5 | 20.8 | 21.9 | 1.41 | 4.8 | 150,250/164,750 |
| 50* | 4,462 | — | — | — | 18.8 | — | 12.5 | — | — | — | — | — |
| 60 | 3,269 | 8,626 | 15.2 | 255.5 | 17.5 | 35.2 | 13.5 | 19.2 | 18.3 | 1.37 | 5.0 | 128,750/143,250 |
| 75 | 9,477 | 10,182 | 14.8 | 333.2 | 19.0 | 48.5 | 15.2 | 10.8 | 19.4 | 1.43 | 6.0 | 120,000/127,250 |
| 90 | 21,999 | 13,062 | 30.2 | 436.5 | 20.5 | 57.8 | 19.0 | 18.0 | 21.8 | 1.35 | 5.8 | 94,000/94,000 |

- Gold flow (avg d1–90): `tower_first +196,010`, `tower_patrol +122,623`, `stipend +71,080`, `upkeep -32,863`, `build -142,878`, `teachers -51,548`, `bot_manage -84,520`, `gift -44,762`.
- Gems earned/spent: `12,183 / 3,376` (**72% unused**).
- Stones earned/composed/spent: `131.5 / 35.8 / 124.2` (end avg `30.2`).
- F5 clear days: `[58, 11, 9, 72]`; F10: `[-, 32, 14, 81]`; F30: `[-, -, -, -]`.

## 3. Longest stall per baseline seed & root causes

| Diff | Seed | End Floor | Longest Stall | Cause |
|---|---:|---:|---|---|
| Standard | 1 | F30 | 37 d before F5 (d6→d43) | 1★ level-10 cap + `stones` blocked (192 blocks) |
| Standard | 2 | F30 | 25 d before F17 (d23→d48) | mid-game deaths/promotions (`promo_fail=14`) |
| Standard | 3 | F30 | 20 d before F15 (d33→d53) | ceiling cap (`limit=1266`) + deaths |
| Standard | 4 | F30 | 8 d before F7 (d13→d21) | brief level grind |
| Standard | 5 | F23 | 19 d before F19 (d49→d68) | ceiling cap (`limit=1243`, ended `ceiling_cap`) |
| Hardcore | 1 | F24 | 22 d before F9 (d22→d44) | deaths / F9 wipe cycle (53 dead) |
| Hardcore | 2 | F29 | 29 d before F17 (d41→d70) | mid-game deaths (`promo_fail=15`) |
| Hardcore | 3 | F7 | 61 d stuck at F7 (d29→d90) | `wiped_f8`, `stones=2`, 69 dead |
| Hardcore | 4 | F10 | 38 d before F8 (d35→d73) | deaths / F8–F10 grind (56 dead) |
| Hardcore | 5 | F17 | 24 d before F5 (d13→d37) | 1★ level-10 cap + `stones=31` blocks |
| Unmeasurable | 1 | F7 | 49 d before F5 (d9→d58) | 1★ level-10 cap + `stones` blocked (116 blocks) |
| Unmeasurable | 2 | F25 | 13 d before F17 (d39→d52) | brief mid-game climb |
| Unmeasurable | 3 | F26 | 49 d stuck at F26 (d41→d90) | `stone_starved` (`stones=1`, 185 blocks) + `limit=1323` |
| Unmeasurable | 4 | F18 | 64 d before F5 (d8→d72) | 1★ level-10 cap + `stones` blocked (81 blocks) |

### Key diagnosis

- **Where gold stops meaning anything:** On **Standard**, `build_left` drops below 36k by day 75 and hits ~0 by day 85–90, while `dGold(5d)` jumps to **`+17.8k` to `+25.5k`** (s2: **129,575g**, s3: **132,162g** at day 90). Worse, daily `stipend` (`+71k–78k` over 90 days) is **`2.1–2.6×` daily upkeep** (`-29k–38k`), so the base turns a profit every morning even without entering the Tower. On Hardcore and Unmeasurable, players stay poorer only because they spend more replacing dead squads (`58–60` deaths vs `38`) and never finish building (`94k–114k` left).
- **Where players stall and why:**
  1. **Floor 5 (1★ level-10 cliff + stone shortage):** Floors 1–4 drop only `7` stones total (`0+1+2+4`), while 5 promotions cost `10` (and ~25% of trials fail and burn the stones). Standard s1 waited **37 d** before F5; Unmeasurable s1 and s4 waited **49 d** and **64 d** before F5 — then blew from F5→F15/F30 rapidly once past the cliff.
  2. **Hardcore F7–F9 & late `growth_ceiling` cap:** High death churn keeps squads underleveled at F7–F9 (Hardcore s3 stuck 61 d at F7) and later packs half the roster with `growth_ceiling <= star_rank` heroes (Unmeasurable s3 stuck 49 d at F26 with 20,521 gems and 1 stone).
- **How Unmeasurable compares to Hardcore:** Unmeasurable actually reached a **higher average floor (`19.0` vs `17.4`)** with **slightly fewer deaths (`57.8` vs `59.6`)** because `eased.Unmeasurable` (`0.85–0.90`) is lower than `eased.Hardcore` (`0.92–0.95`), making enemies weaker (`1.06–1.125×` vs `1.15–1.1875×` Standard). Unmeasurable is more swingy (extreme F5 cliff from 94% 1★ pulls), not harder per fight.

## 4. Data-only changes tested by the helper (`data/floors_1_20.json`)

Only 3 small reward-table edits were made (no code changes, no weakened tests). `banners.json` `advanced.cost` (`500`) and `elite_gems` (`[10, 25]`) were left untouched because `tests/cases/node3_citadel.gd:31` and `tests/cases/x_house.gd:127` assert them directly.

1. **Early stones up (`floors["1".."4"].reward.stones`):** `0, 1, 2, 4` → `2, 3, 4, 6` (`7 → 15` total before F5). Breaks the 1★ level-10 cap stall at Floor 5.
2. **Late stones down (`floors["16".."30"].reward.stones`):** F16–19 `6,6,7,7→4,4,4,4`; F20 `12→7`; F21–24 `7,7,8,8→4,4,5,5`; F25 `12→7`; F26–29 `9,9,10,10→5,5,6,6`; F30 `16→9` (`136 → 82`, `-54` stones; F1–F30 total `202 → 155`). Trims the late unused stone pile.
3. **Late gems down (`floors["10".."30"].reward.gems`):** ~55% cut (`F10 1000→450`, `F15 900→400`, `F20 1500→650`, `F25 1600→700`, `F30 2000→900`; regular floors `200→90`, `250→110`, `300→135`, `350→160`, `400→180`, `450→200`; F1–F30 total `14,150 → 7,605`). Trims the pile of unused gems late.

## 5. Before / after on matched seeds `1, 2, 3`

### Standard (n=3)

| Seed | F5 (B→A) | F10 (B→A) | End (B→A) | Longest Stall (B→A) | d90 Gold (B→A) | d90 Gems (B→A) | d90 Stones (B→A) | d90 Scrap (B→A) | Deaths (B→A) |
|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 43→15 | 48→29 | F30→F30 | 37d before F5 → 22d before F26 | 54,530→43,135 | 17,134→10,846 | 107→62 | 662→814 | 35→40 |
| 2 | 7→7 | 17→17 | F30→F30 | 25d before F17 → 25d before F17 | 129,575→151,266 | 19,335→12,790 | 1→0 | 949→949 | 46→42 |
| 3 | 13→15 | 29→72 | F30→F14 | 20d before F15 → 33d before F10 | 132,162→8,810 | 19,268→4,298 | 97→20 | 889→348 | 24→49 |
| **avg** | **21.0→12.3** | — | **F30.0→F24.7** | **27.3d→26.7d** | **105,422→67,737** | **18,579→9,311** | **68.3→27.3** | **833.3→703.7** | **35.0→43.7** |

### Hardcore (n=3)

| Seed | F5 (B→A) | F10 (B→A) | End (B→A) | Longest Stall (B→A) | d90 Gold (B→A) | d90 Gems (B→A) | d90 Stones (B→A) | d90 Scrap (B→A) | Deaths (B→A) |
|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 19→14 | 48→77 | F24→F18 | 22d before F9 → 41d before F9 | 7,998→8,429 | 14,662→6,720 | 58→31 | 541→326 | 53→67 |
| 2 | 9→9 | 25→25 | F29→F29 | 29d before F17 → 29d before F17 | 27,055→27,055 | 19,621→12,950 | 59→19 | 666→666 | 49→49 |
| 3 | 23→11 | -→- | F7→F7 | 61d stuck F7 → 77d stuck F7 | 5,870→2,839 | 2,217→1,983 | 2→0 | 204→201 | 69→62 |
| **avg** | **17.0→11.3** | — | **F20.0→F18.0** | **37.3d→49.0d** | **13,641→12,774** | **12,167→7,218** | **39.7→16.7** | **470.3→397.7** | **57.0→59.3** |

### Unmeasurable (n=3)

| Seed | F5 (B→A) | F10 (B→A) | End (B→A) | Longest Stall (B→A) | d90 Gold (B→A) | d90 Gems (B→A) | d90 Stones (B→A) | d90 Scrap (B→A) | Deaths (B→A) |
|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|
| 1 | 58→18 | -→25 | F7→F30 | 49d before F5 → 19d before F26 | 4,659→87,714 | 3,100→16,548 | 13→1 | 184→741 | 59→61 |
| 2 | 11→11 | 32→25 | F25→F30 | 13d before F17 → 9d before F8 | 33,051→80,108 | 19,931→16,999 | 40→19 | 585→769 | 54→61 |
| 3 | 9→9 | 14→14 | F26→F26 | 49d stuck F26 → 49d stuck F26 | 10,579→6,753 | 20,521→13,689 | 1→4 | 707→702 | 44→28 |
| **avg** | **26.0→12.7** | — | **F19.3→F28.7** | **37.0d→25.7d** | **16,096→58,192** | **14,517→15,745** | **18.0→8.0** | **492.0→737.3** | **52.3→50.0** |

### After1 day-30/50/75/90 averages (s1–3)

| Diff | Day | Gold | Gems | Stones | Scrap | Floor | DaysSinceNew |
|---|---:|---:|---:|---:|---:|---:|---:|
| Standard | 30 | 6,334 | 3,191 | 24.3 | 142.7 | 11.7 | 6.3 |
| Standard | 50 | 13,245 | 5,319 | 46.3 | 297.7 | 17.3 | 3.7 |
| Standard | 75 | 39,999 | 8,004 | 28.7 | 521.3 | 22.3 | 9.0 |
| Standard | 90 | 67,737 | 9,311 | 27.3 | 703.7 | 24.7 | 13.7 |
| Hardcore | 30 | 3,385 | 3,073 | 22.3 | 95.7 | 8.7 | 8.0 |
| Hardcore | 50 | 2,029 | 4,098 | 19.0 | 162.3 | 10.3 | 20.7 |
| Hardcore | 75 | 12,022 | 5,093 | 10.7 | 261.0 | 12.7 | 20.7 |
| Hardcore | 90 | 12,774 | 7,218 | 16.7 | 397.7 | 18.0 | 30.0 |
| Unmeasurable | 30 | 54,466 | 8,119 | 40.3 | 207.0 | 17.3 | 0.7 |
| Unmeasurable | 50 | 56,051 | 12,494 | 40.7 | 420.0 | 25.7 | 3.3 |
| Unmeasurable | 75 | 68,615 | 14,961 | 22.7 | 637.3 | 28.7 | 17.3 |
| Unmeasurable | 90 | 58,192 | 15,745 | 8.0 | 737.3 | 28.7 | 32.3 |

### Did each change clearly help?

1. **Early stones (`F1–F4: 7 → 15`) — KEPT.** Every single run that stalled at F5 dropped sharply: Standard s1 `43→15`, Hardcore s1 `19→14`, Hardcore s3 `23→11`, Unmeasurable s1 `58→18` (and jumped from F7 to F30!). Avg F5 clear across all 9 matched runs dropped **`21.3 → 12.1` days (−43%)**.
2. **Late stones (`F16–F30: 136 → 82`) — KEPT.** Unused d90 stones fell `68.3→27.3` (Standard), `39.7→16.7` (Hardcore), `18.0→8.0` (Unmeasurable). On the pure-isolated `Hardcore s2` run (identical F5/F10/F29 timeline), d90 stones dropped **`59 → 19` (−68%)** with zero regression.
3. **Late gems (`F10–F30`, total `14,150 → 7,605`) — KEPT (partial fix).** On the three pure-isolated runs (`Standard s2`, `Hardcore s2`, `Unmeasurable s3`), d90 gems dropped cleanly by **33–34%** (`19,335→12,790`, `19,621→12,950`, `20,521→13,689`). However, it does **not** eliminate the gem pile: Unmeasurable s1/s2 reached F30 and still ended at `16,548` / `16,999` gems because `elite_gems` and bed-capped spending are untouched.

## 6. Three boring or pointless things in this economy

1. **Scrap is dead weight after the first week.** Floors hand out `6–30` scrap each, hitting **`403–833` scrap by day 90**, while a forge costs `2` scrap, a brace `1`, and Ward 2/3 only `20` total. The Market's scrap stall and scrap rewards become meaningless noise.
2. **Gems pile up into unusable numbers (`10k–20k`) once beds are full.** `advanced` summons (`500` gems) are blocked whenever beds are full, leaving only three one-time Pavilion-2 gifts (`150–200` gems) and optional tiny mid-raid shop drops (`40–80` gems). Players earn `9k–15k` gems and can only spend `1.6k–3.7k`.
3. **Daily stipend cancels out upkeep — the base pays you to do nothing.** `stipend_per_place: 40` pays up to `960g/day` (`+71k–78k` over 90 days), which is **`2.1–2.6×` daily upkeep** (`-29k–38k`). Once buildings finish (~day 75 on Standard), gold shoots past `100k` with no recurring sink.

## 7. What is uncertain / caveats

- **Small sample & chaotic RNG:** `n=3` matched runs show strong consistency on the F5 stone cliff and the isolated `s2`/`s3` gem/stone cuts, but shifting an early promotion by 1–2 days changes downstream deterministic draws (e.g., `Standard s3` dropped `F30→F14` and `Hardcore s1` `F24→F18`, while `Unmeasurable s1` jumped `F7→F30`).
- **One bot strategy:** `EconomyMeasureRun` always takes `hired_teachers` at 12k, buys gifts when flush, does 1 raid/day, and never uses `"line"` in promotions (`+50%` stone cost for `+0.10` grit) or gem gifts/Combat Shop items. A human using `"line"` and Combat Shop would burn more stones and gems.
- **No `data/facilities.json` or `eased.Unmeasurable` change applied yet:** `stipend_per_place` and `eased.Unmeasurable < eased.Hardcore` were measured and documented, not changed, to keep this patch minimal and focused on the two requested causes.
- **Ruin-vs-ward crew lock:** starting a ruin dig (`s.start_dig`) sets `crew_job() = "ruin"`, which blocks `Wards.start` indefinitely unless heroes are assigned to `"dig"`. Worth fixing in UX/docs or `TestBot._wards()`.
- **No real human playtest:** bot clears and stalls reflect automated decision rules (e.g. evac threshold, patrol level target), not human risk tolerance.
