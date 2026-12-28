"""python3 build.py [look]  -> docs/art/sample: sheets, frame strips, GIFs, side-by-side, meta.json"""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
import hero

OUT = HERE.parents[1] / "docs" / "art" / "sample"
BG = (192, 192, 192, 255)


def on_bg(im, k=1, bg=BG):
    o = Image.new("RGBA", im.size, bg)
    o.alpha_composite(im)
    return o.resize((im.width * k, im.height * k), Image.NEAREST)


def look(mods, path, k=4):
    rows = []
    for mod in mods:
        for name in mod.ANIMS:
            rows.append([on_bg(f) for f in mod.frames(name)])
    w = max(len(r) for r in rows) * mod.W
    o = Image.new("RGBA", (w, mod.H * len(rows)), BG)
    for y, r in enumerate(rows):
        for x, f in enumerate(r):
            o.paste(f, (x * mod.W, y * mod.H))
    o.resize((o.width * k, o.height * k), Image.NEAREST).save(path)


def export(mod, who):
    OUT.mkdir(parents=True, exist_ok=True)
    meta = {"w": mod.W, "h": mod.H, "ground": mod.GROUND, "anims": {}}
    allf = {n: mod.frames(n) for n in mod.ANIMS}
    cols = max(len(v) for v in allf.values())
    sheet = Image.new("RGBA", (cols * mod.W, len(allf) * mod.H), (0, 0, 0, 0))
    for y, (name, fs) in enumerate(allf.items()):
        _, ms, loop = mod.ANIMS[name]
        meta["anims"][name] = {"row": y, "ms": ms, "loop": loop}
        for x, f in enumerate(fs):
            sheet.paste(f, (x * mod.W, y * mod.H))
        strip = Image.new("RGBA", (len(fs) * mod.W, mod.H), BG)
        for x, f in enumerate(fs):
            strip.alpha_composite(f, (x * mod.W, 0))
        strip.resize((strip.width * 4, strip.height * 4), Image.NEAREST).save(OUT / ("%s_%s_strip.png" % (who, name)))
        big = [on_bg(f, 4).convert("RGB") for f in fs]
        dur = list(ms)
        if not loop:
            dur[-1] += 600
        big[0].save(OUT / ("%s_%s.gif" % (who, name)), save_all=True, append_images=big[1:], duration=dur, loop=0, disposal=1)
    sheet.save(OUT / (who + "_sheet.png"))
    meta["sheet"] = who + "_sheet.png"
    (OUT / (who + ".json")).write_text(json.dumps(meta, indent=1))


if __name__ == "__main__":
    mods = [hero]
    try:
        import goblin
        mods.append(goblin)
    except ImportError:
        pass
    if len(sys.argv) > 1:
        for m in mods:
            look([m], "%s_%s.png" % (sys.argv[1], m.__name__), 3)
    else:
        for m in mods:
            export(m, m.__name__)
