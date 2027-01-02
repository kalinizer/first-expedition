#!/usr/bin/env python3
"""Aggregate ECON JSON lines from tests/EconomyMeasure.gd into Markdown tables."""
import json
import statistics
import sys
from collections import Counter, defaultdict

SAMPLE_DAYS = [5, 15, 30, 45, 50, 60, 75, 90]


def mean(xs):
    return sum(xs) / len(xs) if xs else 0.0


def fmt(v, nd=1):
    return f"{v:.{nd}f}" if nd > 0 else f"{round(v):,}"


def load_runs(paths):
    runs = []
    for p in paths:
        with open(p, encoding="utf-8", errors="replace") as f:
            for line in f:
                if line.startswith("ECON "):
                    runs.append(json.loads(line[5:]))
    return runs


def print_difficulty_table(label, runs):
    print(f"### {label} (n={len(runs)}, seeds={[r['seed'] for r in runs]})")
    print()
    print("| Day | Gold | dGold(5d) | Gems | Stones | Scrap | Rat | People | Beds | Deaths | Floor | DaysSinceNew | AvgLvl | AvgStar | Capped | BuildLeft(unlk/all) | TopStall |")
    print("|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|")
    by_day = defaultdict(list)
    for r in runs:
        for snap in r["snapshots"]:
            by_day[snap["day"]].append(snap)
    for d in SAMPLE_DAYS:
        sn = by_day.get(d, [])
        if not sn:
            continue
        stalls = Counter(x["stall"] for x in sn).most_common(2)
        stall_s = ", ".join(f"{k}({v})" for k, v in stalls)
        print(
            f"| {d} "
            f"| {round(mean([x['gold'] for x in sn])):,} "
            f"| {round(mean([x['gold_delta_5d'] for x in sn])):+,} "
            f"| {round(mean([x['gems'] for x in sn])):,} "
            f"| {mean([x['stones'] for x in sn]):.1f} "
            f"| {mean([x['scrap'] for x in sn]):.1f} "
            f"| {round(mean([x['rations'] for x in sn]))} "
            f"| {mean([x['people'] for x in sn]):.1f} "
            f"| {mean([x['beds'] for x in sn]):.1f} "
            f"| {mean([x['deaths'] for x in sn]):.1f} "
            f"| {mean([x['floor'] for x in sn]):.1f} "
            f"| {mean([x['days_since_new'] for x in sn]):.1f} "
            f"| {mean([x['avg_lvl'] for x in sn]):.1f} "
            f"| {mean([x['avg_star'] for x in sn]):.2f} "
            f"| {mean([x['capped'] for x in sn]):.1f} "
            f"| {round(mean([x['build_left_unlocked'] for x in sn])):,}/{round(mean([x['build_left_all'] for x in sn])):,} "
            f"| {stall_s} |"
        )
    print()

    # Gold flow summary
    keys = set()
    for r in runs:
        keys.update(r["flow"].keys())
    print("**Avg gold flow (day 1-90):**")
    for k in sorted(keys, key=lambda x: -abs(mean([r["flow"].get(x, 0.0) for r in runs]))):
        val = mean([r["flow"].get(k, 0.0) for r in runs])
        if abs(val) >= 1.0:
            print(f"- `{k}`: {val:+,.0f}")
    print()

    # Stats summary
    st_keys = [
        "raids", "first_tries", "first_wins", "first_wipes", "first_evacs",
        "patrols", "patrol_wins", "patrol_wipes", "patrol_dead",
        "promo_ok", "promo_fail", "rest_days", "low_roster_days",
        "stones_earned", "stones_composed", "stones_spent",
        "gems_earned", "gems_spent", "summon_normal", "summon_adv",
    ]
    print("**Run totals (avg):**")
    parts = [f"{k}={mean([r['stats'].get(k, 0) for r in runs]):.1f}" for k in st_keys]
    print("- " + ", ".join(parts))

    # Landmarks
    for lm in ["first_above_10k", "first_above_25k", "first_above_50k", "hired_teacher_day", "gold_peak", "gold_min"]:
        vals = [r["stats"].get(lm, -1) for r in runs]
        valid = [v for v in vals if v >= 0] if "day" in lm or "above" in lm else vals
        if valid:
            print(f"- `{lm}`: avg={mean(valid):.1f}, min={min(valid)}, max={max(valid)} (hit {len(valid)}/{len(runs)})")
    print()

    # Per-seed floor clear milestones
    print("**Per-seed milestones (day cleared F5/F10/F15/F20/F25/F30, final floor, final gold, deaths):**")
    for r in runs:
        fcd = r["floor_clear_day"]
        ms = " / ".join(f"F{f}:{fcd.get(str(f), '-')}" for f in [5, 10, 15, 20, 25, 30])
        last = r["snapshots"][-1]
        print(f"- seed {r['seed']}: {ms} | end F{last['floor']} (stale {last['days_since_new']}d), gold={last['gold']:,}, gems={last['gems']:,}, stones={last['stones']}, deaths={last['deaths']}, wards={r['ward_open']}, outland={r['outland_count']}")
    print()


def main():
    if len(sys.argv) < 2:
        print("usage: economy_report.py <log1> [log2 ...]")
        sys.exit(1)
    runs = load_runs(sys.argv[1:])
    groups = defaultdict(list)
    for r in runs:
        groups[(r["label"], r["diff"])].append(r)
    for (label, diff), rs in sorted(groups.items()):
        print_difficulty_table(f"{label} / {diff}", rs)


if __name__ == "__main__":
    main()
