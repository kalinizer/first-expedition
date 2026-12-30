#!/usr/bin/env python3
"""Breeds ways of fighting by simulation, offline. MAP-Elites after Mouret and Clune (2015), for a noisy game: see docs/EVOLUTION.md.

  GODOT=... python3 tools/dev/breed.py [--rounds 12] [--jobs 8] [--project .] [--state breed_state.json] [--check 160] [--out data/schools.json]

A candidate is a table of bounded numbers (data/ways.json), never code. The archive has a place for each KIND of fighting (how
close they stand to each other, how close to the enemy), so that it keeps different answers and not just the best one. Every
candidate of a round meets the same dice, and every round new ones. A quarter of the work goes into testing old winners again,
because the best of many lucky results is mostly lucky. What is written out has been checked on dice nobody was bred on.
Stops and goes on where it was: everything is in the state file."""
import argparse, json, math, os, random, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

P = argparse.ArgumentParser()
P.add_argument("--sense", action="store_true", help="only work out, from everything judged so far, which single ways help against which sort")
for k, v in dict(rounds=12, jobs=8, children=24, project=".", state="breed_state.json", check=160, out="", seed=1, only="", fresh=900000).items():
    P.add_argument("--" + k, type=type(v), default=v)
A = P.parse_args()
T = json.load(open(os.path.join(A.project, "data/ways.json")))
WAYS = {w: r["ends"] for w, r in T["heroes"].items()}
SORTS = list(T["sorts"])
# floor, level, stars: even fights, where about as much is won as lost. Two more are kept back for the check.
PLACES = [(4, 9, 2), (7, 16, 3), (14, 30, 4), (18, 38, 5)]
UNSEEN = PLACES + [(6, 14, 3), (16, 35, 4)]
NEAR = [1.6, 1.9, 2.3]          # metres to the nearest friend: the edges between the kinds
FAR = [2.6, 3.4, 4.4]           # and to the nearest enemy
rng = random.Random(A.seed)


def judge(jobs):
    """jobs: [(id, ways, fights)] -> {id: [result per fight]}"""
    parts = [jobs[i::A.jobs] for i in range(A.jobs)]

    def one(part):
        if not part:
            return {}
        with tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False) as f:
            for i, w, fights in part:
                f.write(json.dumps({"id": i, "ways": w, "fights": fights}) + "\n")
        r = subprocess.run(["nice", "-n", "5", os.environ.get("GODOT", "godot"), "--headless", "--path", A.project, "--script", "res://tests/Breed.gd", "--", f.name], capture_output=True, text=True)
        os.unlink(f.name)
        got = {}
        for line in r.stdout.splitlines():
            if line.startswith("BRED "):
                d = json.loads(line[5:])
                got[d["id"]] = d["fights"]
        if len(got) != len(part):
            sys.exit("a worker failed:\n" + r.stderr[-2000:])
        return got
    out = {}
    with ThreadPoolExecutor(A.jobs) as ex:
        for g in ex.map(one, parts):
            out.update(g)
    return out


def tidy(g):
    return {s: {w: v for w, v in sorted(r.items()) if v} for s, r in g.items() if any(r.values())}


def value(way, v):
    lo, hi = WAYS[way]
    return max(lo, min(hi, round(v * 4) / 4))


def child(p, q=None):
    g = {s: dict(p.get(s, {})) for s in SORTS}
    if q and rng.random() < 0.3:                      # from two parents: one sort of enemy at a time
        for s in SORTS:
            if rng.random() < 0.5:
                g[s] = dict(q.get(s, {}))
    for _ in range(rng.choice([1, 1, 2, 3])):
        w = rng.choice(list(WAYS))
        step = rng.choice([-0.75, -0.5, -0.25, 0.25, 0.5, 0.75])
        for s in (SORTS if rng.random() < 0.5 else [rng.choice(SORTS)]):
            g[s][w] = value(w, g[s].get(w, 0.0) + step)
    return tidy(g)


def cell(c):
    n = len(c["got"])
    a, b = sum(f[3] for f in c["got"]) / n, sum(f[4] for f in c["got"]) / n
    return "%d/%d" % (sum(a > e for e in NEAR), sum(b > e for e in FAR))


def mean(c):
    return sum(f[0] for f in c["got"]) / len(c["got"])


def better(c, base):
    """How much better than nobody knowing anything, on the same dice, less one standard error."""
    d = [f[0] - base[tuple(k)][0] for f, k in zip(c["got"], c["at"])]
    m = sum(d) / len(d)
    e = math.sqrt(sum((x - m) ** 2 for x in d) / max(1, len(d) - 1) / len(d)) if len(d) > 1 else 1.0
    return m, max(e, 0.35 / math.sqrt(len(d)) * 0.5)


S = json.load(open(A.state)) if os.path.exists(A.state) else {"round": 0, "next": 1, "pool": [], "base": [], "log": []}
rng.seed(A.seed * 1000 + S["round"])
base = {tuple(k): v for k, v in S["base"]}


def archive():
    cells = {}
    for c in S["pool"]:
        cells.setdefault(cell(c), []).append(c)
    for k in cells:
        cells[k].sort(key=lambda c: -(better(c, base)[0] - better(c, base)[1]))
    return cells


def sense():
    """One number for each way against each sort: what a full step of it is worth, by ridge regression over everything judged. Uncertain ones shrink."""
    keys = [(s, w) for s in SORTS for w in WAYS]

    def fit(rows, soft=6.0):
        n = len(keys)
        m = [[soft if i == j else 0.0 for j in range(n)] + [0.0] for i in range(n)]
        for g, y in rows:
            x = [g.get(s, {}).get(w, 0.0) for s, w in keys]
            for i in range(n):
                if x[i]:
                    for j in range(n):
                        m[i][j] += x[i] * x[j]
                    m[i][n] += x[i] * y
        for i in range(n):
            for k in range(i + 1, n):
                f = m[k][i] / m[i][i]
                if f:
                    for j in range(i, n + 1):
                        m[k][j] -= f * m[i][j]
        b = [0.0] * n
        for i in reversed(range(n)):
            b[i] = (m[i][n] - sum(m[i][j] * b[j] for j in range(i + 1, n))) / m[i][i]
        return b
    rows = S.get("seen", [])
    best = fit(rows)
    r = random.Random(7)
    again = [fit([r.choice(rows) for _ in rows]) for _ in range(40)]
    out = {s: {} for s in SORTS}
    for i, (s, w) in enumerate(keys):
        e = math.sqrt(sum((a[i] - best[i]) ** 2 for a in again) / len(again)) or 1.0
        sure = min(1.0, abs(best[i]) / (2.0 * e))
        v = round(max(-0.5, min(0.5, best[i] / 0.1 * 0.5)) * sure, 2)
        print("%-7s %-9s %+.3f+-%.3f -> %+.2f" % (s, w, best[i], e, v))
        if abs(v) >= 0.1:
            out[s][w] = v
    print(len(rows), "judgements"); print(json.dumps(out))


if A.sense:
    sense()
    sys.exit()

for _ in range(A.rounds):
    fights = [[*p, 50000 + S["round"] * 1000 + i * 37] for i in range(2) for p in PLACES]
    cells = archive()
    jobs, new = [(0, {}, fights)], []
    for i in range(A.children):
        if not cells:
            w = rng.choice(list(WAYS))
            g = tidy({s: {w: rng.choice([e for e in (WAYS[w][0], WAYS[w][1]) if e])} for s in SORTS}) if i < 12 else child({})
        else:
            tops = [v[0] for v in cells.values()]
            g = child(rng.choice(tops)["ways"], rng.choice(tops)["ways"])
        c = {"id": S["next"], "ways": g, "got": [], "at": [], "born": S["round"]}
        S["next"] += 1
        new.append(c)
    old = sorted((c for v in cells.values() for c in v[:2]), key=lambda c: len(c["got"]))[:max(1, A.children // 3)] if cells else []
    jobs += [(c["id"], c["ways"], fights) for c in new + old]
    got = judge(jobs)
    for k, r in zip(fights, got[0]):
        base[tuple(k)] = r
    for c in new + old:
        c["got"] += got[c["id"]]
        c["at"] += fights
    # every judgement is written down, the bad ones too: what fails says as much as what works, see --sense
    S.setdefault("seen", []).extend([c["ways"], round(sum(f[0] - base[tuple(k)][0] for f, k in zip(got[c["id"]], fights)) / len(fights), 4)] for c in new + old)
    S["pool"] += new
    S["round"] += 1
    S["pool"] = [c for v in archive().values() for c in v[:4]]             # four to a place: a lucky one does not push out a proven one for good
    S["base"] = [[list(k), v] for k, v in base.items()]
    best = sorted(((better(v[0], base), k, v[0]) for k, v in archive().items()), key=lambda x: -(x[0][0] - x[0][1]))
    line = "round %d: %d kinds, best %+.3f+-%.3f over %d fights in %s, nobody trained %.3f" % (S["round"], len(best), *best[0][0], len(best[0][2]["got"]), best[0][1], sum(v[0] for v in base.values()) / len(base))
    S["log"].append(line)
    print(line, flush=True)
    json.dump(S, open(A.state, "w"))

if A.check:
    tops = [v[0] for v in archive().values()]
    tops.sort(key=lambda c: -(better(c, base)[0] - better(c, base)[1]))
    tops = [c for c in tops if str(c["id"]) in A.only.split(",")] if A.only else tops[:8]       # --only 12,40 --fresh 1700000: the best of a check, once more on new dice
    fights = [[*UNSEEN[i % len(UNSEEN)], A.fresh + i * 41] for i in range(A.check)]
    jobs = []                                         # cut into pieces, so that no worker waits for another
    for c in [{"id": 0, "ways": {}}] + tops:
        for j in range(0, len(fights), 8):
            jobs.append((c["id"] * 10000 + j, c["ways"], fights[j:j + 8]))
    got = judge(jobs)
    all_ = {c: sum((got[c * 10000 + j] for j in range(0, len(fights), 8)), []) for c in [0] + [t["id"] for t in tops]}
    rows = []
    for c in tops:
        d = [a[0] - b[0] for a, b in zip(all_[c["id"]], all_[0])]
        m = sum(d) / len(d)
        e = math.sqrt(sum((x - m) ** 2 for x in d) / (len(d) - 1) / len(d))
        rows.append({"id": c["id"], "kind": cell(c), "ways": c["ways"], "gain": round(m, 4), "error": round(e, 4), "bred": round(better(c, base)[0], 4),
                     "won": sum(f[1] for f in all_[c["id"]]), "won_before": sum(f[1] for f in all_[0]), "fights": len(d)})
        print("check %(id)d %(kind)s: %(gain)+.3f+-%(error).3f (bred at %(bred)+.3f), won %(won)d against %(won_before)d of %(fights)d %(ways)s" % rows[-1], flush=True)
    if A.out:
        json.dump(rows, open(A.out, "w"), indent=1)
