"""Builds the three lists from refs_*.jsonl. Change a source there, then run: python3 build_index.py"""
import glob, json

CODE = ("repository",)
rows = [json.loads(line) for name in sorted(glob.glob("refs_*.jsonl")) for line in open(name) if line.strip()]


def cell(text):
    return str(text).replace("|", "/").replace("\n", " ").strip()


def table(heads, lines):
    return "\n".join(["| " + " | ".join(heads) + " |", "|" + "---|" * len(heads)] + ["| " + " | ".join(l) + " |" for l in lines]) + "\n"


def link(r):
    return "[%s](%s)" % (cell(r["title"]).replace("[", "(").replace("]", ")"), r["url"])


def write(name, text):
    open(name, "w").write(text)


order = {"high": 0, "medium": 1, "low": 2}
out = ["# Every source\n",
       "Built by `build_index.py` from `refs_*.jsonl`. %d entries. The letter says who read it: A movement, B procedural, C combat, D damage, E Blender and Godot, G independent.\n" % len(rows),
       "**Known from:** \"read\" means the page or paper was opened and read. \"description\" means only the text beside a video or talk was read. **Nobody watched a video.** \"Seen\" is what a reader noted looking at the page, not at moving pictures. An empty cell means nothing was recorded.\n"]
for cat in sorted({r["category"] for r in rows}):
    out.append("## " + cat[0].upper() + cat[1:])
    out.append(table(["ID", "Title", "Creator", "Format", "Known from", "Timestamp or date", "Findings", "Seen", "Use here", "Fits", "Limits", "Licence", "Priority"],
        [[r["id"], link(r), cell(r["creator"]), r["format"], r["known_from"], cell(r["timestamp"]), cell(r["findings"]), cell(r["seen"]), cell(r["use"]), cell(r["fits"]), cell(r["limits"]), cell(r["license"]), r["priority"]]
         for r in sorted([r for r in rows if r["category"] == cat], key=lambda r: (order[r["priority"]], r["id"]))]))
write("MASTER_RESEARCH_INDEX.md", "\n".join(out))

vids = [r for r in rows if r["format"] == "video"]
write("YOUTUBE_VIDEO_REFERENCE_LIBRARY.md", "\n".join(["# Videos and talks\n",
    "Built by `build_index.py`. **None of these was watched**: agents here read text, they do not see film. What is said of each comes from the text beside it, so there are no timestamps. On 1 January 2027 YouTube's own service confirmed the titles and channels of those on YouTube.\n",
    "For a person who wants to look: start with the ones marked high.\n",
    table(["ID", "Title", "Creator", "What the text beside it says", "What to look for, for us", "Priority"],
        [[r["id"], link(r), cell(r["creator"]), cell(r["findings"]), cell(r["use"]), r["priority"]] for r in sorted(vids, key=lambda r: (order[r["priority"]], r["id"]))])]))

code = [r for r in rows if r["format"] in CODE]
write("OPEN_SOURCE_IMPLEMENTATION_REVIEW.md", "\n".join(["# Open code and data that was looked at\n",
    "Built by `build_index.py`. **No code was copied from any of these.** A licence cell that is empty means none was noted, so treat it as not allowed until checked.\n",
    table(["ID", "What", "Licence", "Findings", "Use here", "Limits"],
        [[r["id"], link(r), cell(r["license"]) or "not noted", cell(r["findings"]), cell(r["use"]), cell(r["limits"])] for r in code]),
    "Motion matching add-ons for Godot and Unity are compared in `MOTION_MATCHING_RESEARCH.md`; movement libraries and their licences in `BLENDER_PIPELINE_RESEARCH.md`.\n"]))
print(len(rows), len(vids), len(code))
