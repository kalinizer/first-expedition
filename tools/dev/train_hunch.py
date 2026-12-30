#!/usr/bin/env python3
"""Trains the small network of core/evolve/Hunch.gd by playing, offline: evolution strategies with mirrored samples and shared dice
(Salimans et al. 2017), Adam on top. Standard library only.
  GODOT=... python3 tools/dev/train_hunch.py --project . --state hunch.json --rounds 20
  ... --check 360 --fresh 2000000        the network against nobody having one, on dice it was not trained on"""
import argparse, json, math, os, random, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
P = argparse.ArgumentParser()
for k, v in dict(rounds=0, jobs=8, pairs=14, project=".", state="hunch_state.json", check=0, fresh=2000000, seed=3, sigma=0.35, rate=0.12).items():
    P.add_argument("--" + k, type=type(v), default=v)
A = P.parse_args()
SIZE = 13 * 5 + 6 * 7
PLACES = [(4, 9, 2), (14, 26, 4), (18, 34, 4), (22, 42, 4)]
UNSEEN = PLACES + [(7, 15, 3), (24, 45, 5)]


def judge(jobs):
    parts = [jobs[i::A.jobs] for i in range(A.jobs)]

    def one(part):
        if not part:
            return {}
        with tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False) as f:
            for i, net, fights in part:
                f.write(json.dumps({"id": i, "net": net, "fights": fights}) + "\n")
        r = subprocess.run(["nice", "-n", "5", os.environ.get("GODOT", "godot"), "--headless", "--path", A.project, "--script", "res://tests/Breed.gd", "--", f.name], capture_output=True, text=True)
        os.unlink(f.name)
        got = {d["id"]: d["fights"] for d in (json.loads(l[5:]) for l in r.stdout.splitlines() if l.startswith("BRED "))}
        if len(got) != len(part) or "SCRIPT ERROR" in r.stderr:
            sys.exit("a worker failed:\n" + r.stderr[-2000:])
        return got
    out = {}
    with ThreadPoolExecutor(A.jobs) as ex:
        for g in ex.map(one, parts):
            out.update(g)
    return out


S = json.load(open(A.state)) if os.path.exists(A.state) else {"round": 0, "w": [0.0] * SIZE, "m": [0.0] * SIZE, "v": [0.0] * SIZE, "log": []}
if S["round"] == 0:                                   # the way in starts at random, the way out at nothing: the first network leans nobody
    r = random.Random(A.seed)
    S["w"] = [r.gauss(0, 0.5) if i < 65 else 0.0 for i in range(SIZE)]
for _ in range(A.rounds):
    r = random.Random(A.seed * 7919 + S["round"])
    eps = [[r.gauss(0, 1) for _ in range(SIZE)] for _ in range(A.pairs)]
    jobs, dice = [], []
    for p in range(A.pairs):                          # both of a pair meet the same dice, every pair its own
        f = [[*x, 3000000 + S["round"] * 5000 + p * 40 + i * 7] for i, x in enumerate(PLACES)]
        dice.append(f)
        for s in (1, -1):
            jobs.append((p * 2 + (s < 0), [round(w + s * A.sigma * e, 4) for w, e in zip(S["w"], eps[p])], f))
    jobs.append((9999, [round(w, 4) for w in S["w"]], sum(dice[:4], [])))
    got = judge(jobs)
    mean = lambda i: sum(f[0] for f in got[i]) / len(got[i])
    d = [mean(p * 2) - mean(p * 2 + 1) for p in range(A.pairs)]
    sd = math.sqrt(sum(x * x for x in d) / len(d)) or 1.0
    g = [sum(d[p] * eps[p][i] for p in range(A.pairs)) / A.pairs / sd for i in range(SIZE)]
    S["round"] += 1
    t = S["round"]
    for i in range(SIZE):
        S["m"][i] = 0.8 * S["m"][i] + 0.2 * g[i]
        S["v"][i] = 0.95 * S["v"][i] + 0.05 * g[i] * g[i]
        S["w"][i] = 0.998 * S["w"][i] + A.rate * (S["m"][i] / (1 - 0.8 ** t)) / (math.sqrt(S["v"][i] / (1 - 0.95 ** t)) + 0.05)
    line = "round %d: now %.3f, all tried %.3f" % (t, mean(9999), sum(mean(j[0]) for j in jobs[:-1]) / (len(jobs) - 1))
    S["log"].append(line)
    print(line, flush=True)
    json.dump(S, open(A.state, "w"))
if A.check:
    f = [[*UNSEEN[i % len(UNSEEN)], A.fresh + i * 43] for i in range(A.check)]
    net = [round(w, 4) for w in S["w"]]
    jobs = [(k * 100000 + j, n, f[j:j + 8]) for k, n in enumerate([[], net]) for j in range(0, len(f), 8)]
    got = judge(jobs)
    a, b = ([x for j in range(0, len(f), 8) for x in got[k * 100000 + j]] for k in (0, 1))
    d = [y[0] - x[0] for x, y in zip(a, b)]
    m = sum(d) / len(d)
    print("check after round %d: %+.3f+-%.3f, won %d against %d of %d" % (S["round"], m, math.sqrt(sum((x - m) ** 2 for x in d) / (len(d) - 1) / len(d)), sum(x[1] for x in b), sum(x[1] for x in a), len(d)))
