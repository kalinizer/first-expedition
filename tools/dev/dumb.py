"""Adds up what tests/Dumb.gd wrote. dumb.py FOLDER [OTHER FOLDER]: the second one beside it."""
import glob, json, sys, collections

def read(d):
    rows = []
    for f in sorted(glob.glob(d + "/*.txt")):
        for l in open(f):
            if l.startswith("DUMB "): rows.append(json.loads(l[5:]))
            elif "ERROR" in l: print(f.split("/")[-1], l.strip()[:200])
    return rows

def rate(rows, who):
    s = collections.Counter()
    for r in rows: s.update(r[who])
    m = s["man"] / 60 or 1
    out = {k: s[k] / m for k in ("gaze", "limp", "stuck", "turns", "whims", "pressed", "apart", "swarm")}
    out["struck %"] = 100 * s["struck"] / max(1, s["seen"])
    return out

sets = [read(d) for d in sys.argv[1:]]
for who in ("us", "they"):
    cols = [rate(r, who) for r in sets]
    print(who + ", per minute and head: " + "  ".join(k + " " + " > ".join("%.1f" % c[k] for c in cols) for k in cols[0]))
print("fights %s, won %s, dead a fight %s, seconds %s, of them nobody in sight %s" % tuple(" > ".join(x) for x in zip(*[(str(len(r)), "%.2f" % (sum(x["won"] for x in r) / len(r)),
    "%.2f" % (sum(x["dead"] for x in r) / len(r)), "%.0f" % (sum(x["secs"] for x in r) / len(r)), "%.0f" % (sum(x["far"] for x in r) / len(r))) for r in sets])))
why = collections.Counter()
for r in sets[-1]: why.update(r["why"])
for k, v in why.most_common(28): print("   %7.1f  %s" % (v, k))
